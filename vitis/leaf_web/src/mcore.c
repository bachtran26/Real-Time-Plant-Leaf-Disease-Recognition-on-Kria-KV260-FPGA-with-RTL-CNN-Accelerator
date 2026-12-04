#include <string.h>

#include "xil_io.h"
#include "xil_cache.h"
#include "xil_printf.h"
#include "xiltimer.h"
#include "sleep.h"
#include "cam.h"
#include "jpeg.h"
#include "mcore.h"

#define APU_CONFIG0     0xFD5C0020U
#define APU_RVBAR_L(n)  (0xFD5C0040U + 8U * (n))
#define APU_RVBAR_H(n)  (0xFD5C0044U + 8U * (n))
#define RST_FPD_APU     0xFD1A0104U
#define PMU_PWR_STATE   0xFFD80100U
#define PMU_PWRUP_STAT  0xFFD80110U
#define PMU_PWRUP_EN    0xFFD80118U
#define PMU_PWRUP_TRIG  0xFFD80120U
#define JPG_QUALITY     75

struct job {
	volatile u32 req;
	volatile u32 ack;
	volatile u64 src;
	volatile int len;
	volatile u32 alive;
	u8 pad[40];
};

static struct job jobs[MC_NW] __attribute__((aligned(64)));
static u8 wsmall[MC_NW][MC_W * MC_H * 3] __attribute__((aligned(64)));
static u8 wout[MC_NW][MC_ROOM + MC_JPG_MAX + 2] __attribute__((aligned(64)));
u8 mcore_stack[MC_NW][MC_STACK] __attribute__((aligned(16)));

static int ok[MC_NW], st[MC_NW];
static u32 seqs[MC_NW];
static XTime t0[MC_NW];

int mc_alive;
u32 mc_us, mc_bytes, mc_jobs;

extern void mcore_entry(void);
void mcore_main(u32 core);

/* thu nho khung bgr 1920x1080 thanh 1280x720: diem dich (x, y) lay diem nguon (1,5x, 1,5y), cu 2 diem dich chep 2 diem lien nhau roi bo 1 */
void frame_shrink(const u8 *fb, u8 *dst)
{
	int x, y;

	for (y = 0; y < MC_H; y++) {
		const u8 *s = fb + (u32)(y + y / 2) * FB_STRIDE;
		u8 *d = dst + y * MC_W * 3;

		for (x = 0; x < MC_W; x += 2, s += 9, d += 6) {
			d[0] = s[0];
			d[1] = s[1];
			d[2] = s[2];
			d[3] = s[3];
			d[4] = s[4];
			d[5] = s[5];
		}
	}
}

/* vong lap cua loi phu: cho viec, doc khung moi tu ddr, thu nho, ma hoa jpeg vao bo dem rieng roi bao xong */
void mcore_main(u32 core)
{
	int k = (int)core - 1;
	struct job *j;

	if (k < 0 || k >= MC_NW)
		for (;;)
			__asm__ volatile("wfe");
	j = &jobs[k];
	j->alive = 1;
	__asm__ volatile("dsb ish" ::: "memory");
	for (;;) {
		u32 r;

		while ((r = j->req) == j->ack)
			__asm__ volatile("wfe");
		__asm__ volatile("dmb ish" ::: "memory");
		Xil_DCacheInvalidateRange((INTPTR)j->src, FB_STRIDE * CAM_H);
		frame_shrink((const u8 *)(UINTPTR)j->src, wsmall[k]);
		j->len = jpeg_encode(wsmall[k], MC_W, MC_H, MC_W * 3, JPG_QUALITY,
				     wout[k] + MC_ROOM, MC_JPG_MAX, NULL);
		__asm__ volatile("dmb ish" ::: "memory");
		j->ack = r;
		__asm__ volatile("dsb ish\n\tsev" ::: "memory");
	}
}

/* bat nguon (neu dang tat), dat dia chi reset, nha reset cho loi a53 so 1..3 roi cho chung bao song */
void mcore_start(void)
{
	UINTPTR e = (UINTPTR)mcore_entry;
	u32 n, m, t;
	int k;

	Xil_DCacheFlush();
	for (n = 1; n <= MC_NW; n++) {
		m = 1U << n;
		if (!(Xil_In32(PMU_PWR_STATE) & m)) {
			Xil_Out32(PMU_PWRUP_EN, m);
			Xil_Out32(PMU_PWRUP_TRIG, m);
			for (t = 0; t < 1000 && (Xil_In32(PMU_PWRUP_STAT) & m); t++)
				usleep(10);
		}
		Xil_Out32(APU_RVBAR_L(n), (u32)e);
		Xil_Out32(APU_RVBAR_H(n), (u32)((u64)e >> 32));
		Xil_Out32(APU_CONFIG0, Xil_In32(APU_CONFIG0) | m);
		Xil_Out32(RST_FPD_APU, Xil_In32(RST_FPD_APU) & ~(m | (m << 10)));
	}
	for (t = 0; t < 500; t++) {
		for (mc_alive = 0, k = 0; k < MC_NW; k++)
			mc_alive += ok[k] = jobs[k].alive != 0;
		if (mc_alive == MC_NW)
			break;
		usleep(1000);
	}
	xil_printf("[mc] %d/%d loi phu ma hoa jpeg da chay, rst_fpd_apu 0x%08x, pwr 0x%08x\r\n",
		   mc_alive, MC_NW, Xil_In32(RST_FPD_APU), Xil_In32(PMU_PWR_STATE));
}

/* giao khung src (so thu tu seq) cho mot loi phu dang ranh, tra so viec hoac -1 neu ban het */
int mc_submit(UINTPTR src, u32 seq)
{
	int k;

	for (k = 0; k < MC_NW; k++) {
		if (!ok[k] || st[k] != 0)
			continue;
		jobs[k].src = src;
		seqs[k] = seq;
		XTime_GetTime(&t0[k]);
		st[k] = 1;
		__asm__ volatile("dmb ish" ::: "memory");
		jobs[k].req = jobs[k].req + 1;
		__asm__ volatile("dsb ish\n\tsev" ::: "memory");
		return k;
	}
	return -1;
}

/* tim viec dang giu khung so seq, -1 neu khong co */
int mc_find(u32 seq)
{
	int k;

	for (k = 0; k < MC_NW; k++)
		if (st[k] != 0 && seqs[k] == seq)
			return k;
	return -1;
}

/* tra 1 neu viec k da ma hoa xong; lan dau thay xong thi ghi thoi gian va so byte */
int mc_done(int k)
{
	XTime now;

	if (st[k] == 1 && jobs[k].ack == jobs[k].req) {
		__asm__ volatile("dmb ish" ::: "memory");
		XTime_GetTime(&now);
		mc_us = (u32)((now - t0[k]) * 1000000ULL / COUNTS_PER_SECOND);
		mc_bytes = jobs[k].len > 0 ? (u32)jobs[k].len : 0;
		mc_jobs++;
		st[k] = 2;
	}
	return st[k] == 2;
}

/* con tro toi anh jpeg cua viec k (truoc no con MC_ROOM byte, sau no con 2 byte trong) va do dai */
u8 *mc_jpeg(int k, int *len)
{
	*len = jobs[k].len;
	return wout[k] + MC_ROOM;
}

/* tra viec k ve trang thai ranh */
void mc_release(int k)
{
	st[k] = 0;
}

/* bo moi viec da ma hoa xong (khi khong con ai xem) */
void mc_drop(void)
{
	int k;

	for (k = 0; k < MC_NW; k++)
		if (mc_done(k))
			st[k] = 0;
}

/* so thu tu nho nhat cua cac viec chua tra, none neu khong co viec nao */
u32 mc_min_seq(u32 none)
{
	u32 s = none;
	int k;

	for (k = 0; k < MC_NW; k++)
		if (st[k] != 0 && (int)(seqs[k] - s) < 0)
			s = seqs[k];
	return s;
}

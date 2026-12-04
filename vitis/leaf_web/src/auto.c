#include "xil_cache.h"
#include "xil_printf.h"
#include "cam.h"
#include "cnn.h"
#include "auto.h"

#define A_OFF        0
#define A_AE         1
#define A_AWB        2
#define A_AE2        3
#define A_AF         4
#define A_DONE       5

#define AE_TARGET    90.0f
#define AE_BAND      0.07f
#define AE_LIMIT     4.0f
#define AE_ROUNDS    8
#define AE_MAXLINES  1148.0f
#define AE_MAXGAIN   16.0f
#define BLACK        16.0f
#define AWB_ROUNDS   4
#define SETTLE       3
#define AF_STEP      256
#define AF_SKIP      2
#define AF_AVG       2
#define AF_MAXPOS    32

int auto_state = A_OFF;
u32 auto_mean_g, auto_sharp_x100;

static float ae_total;
static int rounds, wait_n;
static u32 focus_old;

static int af_pos[AF_MAXPOS];
static float af_val[AF_MAXPOS];
static int af_n, af_todo[AF_MAXPOS], af_ntodo, af_fine, af_cur, af_acc_n;
static float af_acc;

/* ten trang thai de hien tren web */
const char *auto_state_text(void)
{
	static const char *t[] = { "tat", "phoi sang", "can bang trang", "phoi sang lai", "lay net", "xong" };

	return t[auto_state];
}

/* trung binh b, g, r trong o nhan dang (bo 10% vien de tranh khung va chu do pl ve) */
static void roi_mean(const u8 *fb, float m[3])
{
	u32 s = roi_size, mg = s / 10, x, y, n = 0;
	u32 sum[3] = { 0, 0, 0 };

	for (y = roi_y0 + mg; y < roi_y0 + s - mg; y += 4)
		for (x = roi_x0 + mg; x < roi_x0 + s - mg; x += 4) {
			const u8 *p = fb + y * FB_STRIDE + 3 * x;

			sum[0] += p[0];
			sum[1] += p[1];
			sum[2] += p[2];
			n++;
		}
	for (x = 0; x < 3; x++)
		m[x] = n ? (float)sum[x] / n : 0;
}

/* trung binh b, g, r ca khung cho can bang trang: bo diem toi, diem chay sang va diem xanh la ro */
static int wb_mean(const u8 *fb, float m[3])
{
	u32 x, y, n = 0;
	float sum[3] = { 0, 0, 0 };

	for (y = 0; y < CAM_H; y += 8)
		for (x = 0; x < CAM_W; x += 8) {
			const u8 *p = fb + y * FB_STRIDE + 3 * x;
			int b = p[0], g = p[1], r = p[2], s = b + g + r;

			if (g < 30 || b > 235 || g > 235 || r > 235)
				continue;
			if (10 * (2 * g - r - b) > 2 * s)
				continue;
			sum[0] += b;
			sum[1] += g;
			sum[2] += r;
			n++;
		}
	for (x = 0; x < 3; x++)
		m[x] = n ? sum[x] / n : 0;
	return (int)n;
}

/* do net: kenh g gop 2x2 trong 60% giua o, trung binh |dx| + |dy| (nhu sharpness() ban python) */
static float sharpness(const u8 *fb)
{
	u32 s = roi_size, mg = s / 5, x0 = roi_x0 + mg, y0 = roi_y0 + mg, w = (s - 2 * mg) / 2, x, y;
	float sx = 0, sy = 0;
	u32 nx = 0, ny = 0;
	static u16 prev[600];

	for (y = 0; y < w; y++) {
		const u8 *r0 = fb + (y0 + 2 * y) * FB_STRIDE + 3 * x0 + 1;
		const u8 *r1 = r0 + FB_STRIDE;
		u16 last = 0;

		for (x = 0; x < w && x < 600; x++) {
			u16 v = r0[6 * x] + r0[6 * x + 3] + r1[6 * x] + r1[6 * x + 3];

			if (x) {
				sx += v > last ? v - last : last - v;
				nx++;
			}
			if (y) {
				sy += v > prev[x] ? v - prev[x] : prev[x] - v;
				ny++;
			}
			prev[x] = v;
			last = v;
		}
	}
	return (nx ? sx / nx : 0) / 4.0f + (ny ? sy / ny : 0) / 4.0f;
}

/* doi tong do phoi thanh so dong + ma gain roi ghi xuong cam bien (nhu AutoExposure.apply) */
static void ae_apply(void)
{
	float lines = ae_total < AE_MAXLINES ? ae_total : AE_MAXLINES;
	float k = ae_total / lines;

	k = k < 1.0f ? 1.0f : (k > AE_MAXGAIN ? AE_MAXGAIN : k);
	cam_set_exposure((u32)lines);
	cam_set_gain((u32)(1024.0f - 1024.0f / k));
}

/* mot buoc tu chinh sang theo do sang kenh g, tra 1 neu con phai chinh */
static int ae_step(float g)
{
	float ratio = (AE_TARGET - BLACK) / (g - BLACK > 1.0f ? g - BLACK : 1.0f), nt;

	if (ratio > 1.0f - AE_BAND && ratio < 1.0f + AE_BAND)
		return 0;
	ratio = ratio < 1.0f / AE_LIMIT ? 1.0f / AE_LIMIT : (ratio > AE_LIMIT ? AE_LIMIT : ratio);
	nt = ae_total * ratio;
	nt = nt < 20.0f ? 20.0f : (nt > AE_MAXLINES * AE_MAXGAIN ? AE_MAXLINES * AE_MAXGAIN : nt);
	if (nt - ae_total < 0.5f && ae_total - nt < 0.5f)
		return 0;
	ae_total = nt;
	ae_apply();
	return 1;
}

/* mot buoc can bang trang: dua trung binh r va b ve bang g (sau khi tru muc den) */
static int awb_step(const u8 *fb)
{
	float m[3], g, r, b;
	u32 wr, wb;

	if (wb_mean(fb, m) < 500)
		return 0;
	g = m[1] - BLACK;
	if (g < 20.0f)
		return 0;
	r = cam_wb_r * g / (m[2] - BLACK > 1.0f ? m[2] - BLACK : 1.0f);
	b = cam_wb_b * g / (m[0] - BLACK > 1.0f ? m[0] - BLACK : 1.0f);
	wr = r < 256.0f ? 256 : (r > 1024.0f ? 1024 : (u32)r);
	wb = b < 256.0f ? 256 : (b > 1024.0f ? 1024 : (u32)b);
	if (wr + 4 > cam_wb_r && cam_wb_r + 4 > wr && wb + 4 > cam_wb_b && cam_wb_b + 4 > wb)
		return 0;
	cam_set_wb(wr, wb);
	xil_printf("[auto] awb R %d G %d B %d -> wb %d / %d\r\n", (int)m[2], (int)m[1], (int)m[0], wr, wb);
	return 1;
}

/* dat lens o vi tri ke tiep trong danh sach can do */
static void af_next(void)
{
	af_cur = af_todo[--af_ntodo];
	cam_set_focus((u32)af_cur);
	wait_n = AF_SKIP;
	af_acc = 0;
	af_acc_n = 0;
}

/* tim vi tri do net lon nhat da do */
static int af_best(float *top, float *low)
{
	int i, b = 0;

	*top = af_val[0];
	*low = af_val[0];
	for (i = 1; i < af_n; i++) {
		if (af_val[i] > *top) {
			*top = af_val[i];
			b = i;
		}
		if (af_val[i] < *low)
			*low = af_val[i];
	}
	return b;
}

/* tra do net da do o vi tri p, -1 neu chua do */
static float af_get(int p)
{
	int i;

	for (i = 0; i < af_n; i++)
		if (af_pos[i] == p)
			return af_val[i];
	return -1.0f;
}

/* noi suy parabol qua 3 diem quanh dinh (nhu AutoFocus._peak) */
static int af_peak(int best, int f)
{
	float y0 = af_get(best - f), y1 = af_get(best), y2 = af_get(best + f), d, off;

	if (y0 < 0 || y2 < 0)
		return best;
	d = y0 - 2 * y1 + y2;
	if (d >= 0)
		return best;
	off = 0.5f * (y0 - y2) / d * f;
	off = off < -f ? -f : (off > f ? f : off);
	return best + (int)(off < 0 ? off - 0.5f : off + 0.5f);
}

/* bat dau quet lens: tho 0..3840 buoc 256 */
static void af_begin(void)
{
	int p;

	af_n = 0;
	af_fine = 0;
	af_ntodo = 0;
	for (p = 4096 - AF_STEP; p >= 0; p -= AF_STEP)
		af_todo[af_ntodo++] = p;
	af_next();
}

/* nhan do net mot khung; het diem tho thi quet min quanh dinh, xong thi dat lens tai dinh noi suy */
static void af_step(float sharp)
{
	int i, best, f = AF_STEP * 3 / 16, p;
	float top, low;

	af_acc += sharp;
	if (++af_acc_n < AF_AVG)
		return;
	if (af_n < AF_MAXPOS) {
		af_pos[af_n] = af_cur;
		af_val[af_n++] = af_acc / af_acc_n;
	}
	if (af_ntodo > 0) {
		af_next();
		return;
	}
	best = af_best(&top, &low);
	if (!af_fine) {
		if (top - low < 0.1f * low + 1e-3f) {
			cam_set_focus(focus_old);
			xil_printf("[auto] af: do net khong doi theo lens, giu lens %d\r\n", focus_old);
			auto_state = A_DONE;
			return;
		}
		af_fine = 1;
		for (i = 4; i >= -4; i--) {
			p = af_pos[best] + i * f;
			if (p >= 0 && p <= 4095 && af_get(p) < 0 && af_ntodo < AF_MAXPOS)
				af_todo[af_ntodo++] = p;
		}
		if (af_ntodo > 0) {
			af_next();
			return;
		}
	}
	p = af_peak(af_pos[best], f);
	cam_set_focus((u32)p);
	xil_printf("[auto] af: lens %d (dinh do %d, do net %d/100)\r\n", p, af_pos[best], (int)(top * 100));
	auto_state = A_DONE;
}

/* bat dau tu chinh: phoi sang -> can bang trang -> phoi sang lai -> lay net */
void auto_start(void)
{
	float k = 1024.0f / (1024.0f - (float)cam_gain);

	ae_total = (float)cam_exp * k;
	focus_old = cam_focus;
	rounds = 0;
	wait_n = SETTLE;
	auto_state = A_AE;
	xil_printf("[auto] bat dau (exp %d gain %d focus %d)\r\n", cam_exp, cam_gain, cam_focus);
}

/* goi trong vong lap chinh: khi dang tu chinh thi chup mot khung, do va chinh mot buoc */
void auto_poll(void)
{
	const u8 *fb;
	float m[3];

	if (auto_state == A_OFF || auto_state == A_DONE)
		return;
	fb = (const u8 *)cam_grab(100);
	Xil_DCacheInvalidateRange((INTPTR)fb, FB_STRIDE * CAM_H);
	roi_mean(fb, m);
	auto_mean_g = (u32)m[1];
	if (wait_n > 0) {
		wait_n--;
		return;
	}
	switch (auto_state) {
	case A_AE:
	case A_AE2:
		if (ae_step(m[1]) && ++rounds < AE_ROUNDS) {
			wait_n = SETTLE;
			break;
		}
		xil_printf("[auto] ae: exp %d gain %d, sang %d\r\n", cam_exp, cam_gain, (int)m[1]);
		rounds = 0;
		wait_n = SETTLE;
		if (auto_state == A_AE) {
			auto_state = A_AWB;
		} else {
			auto_state = A_AF;
			af_begin();
		}
		break;
	case A_AWB:
		if (awb_step(fb) && ++rounds < AWB_ROUNDS) {
			wait_n = SETTLE;
			break;
		}
		rounds = 0;
		wait_n = SETTLE;
		auto_state = A_AE2;
		break;
	case A_AF:
		auto_sharp_x100 = (u32)(sharpness(fb) * 100);
		af_step(auto_sharp_x100 / 100.0f);
		if (auto_state == A_DONE)
			xil_printf("[auto] xong: exp %d gain %d wb %d/%d focus %d\r\n",
				   cam_exp, cam_gain, cam_wb_r, cam_wb_b, cam_focus);
		break;
	default:
		break;
	}
}

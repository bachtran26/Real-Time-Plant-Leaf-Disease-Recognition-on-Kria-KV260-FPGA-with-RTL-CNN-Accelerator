#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "xil_io.h"
#include "xil_cache.h"
#include "xiltimer.h"
#include "lwip/mem.h"
#include "lwip/apps/fs.h"
#include "lwip/apps/httpd.h"
#include "cam.h"
#include "jpeg.h"
#include "stream.h"
#include "cnn.h"
#include "auto.h"
#include "hdmi.h"
#include "track.h"
#include "mcore.h"


#define JSON_MAX     3072

#define SNAP_W       MC_W
#define SNAP_H       MC_H
#define SNAP_ROW     (SNAP_W * 3)
#define BMP_HDR      54
#define BMP_SIZE     (BMP_HDR + SNAP_ROW * SNAP_H)
#define HTTP_ROOM    128
#define JPG_MAX      MC_JPG_MAX
#define JPG_QUALITY  75

static const char *cam_state_text[16] = {
	"IDLE", "PWR_OFF", "PWR_ON", "MUX", "ID", "ROM_ADDR", "ROM_WR", "VCM_EN",
	"VCM_POS", "READY", "STREAM", "RETRY", "ERROR", "REGWR", "?", "?"
};

static u32 status_count;
static XTime fps_t0;
static u32 fps_f0;
static u32 fps_x10;

struct snap {
	u8 *buf;
	int len;
	int users;
	const char *mime;
};

static u8 small[SNAP_ROW * SNAP_H] __attribute__((aligned(64)));
static u8 bmp_buf[HTTP_ROOM + BMP_SIZE] __attribute__((aligned(64)));
static u8 jpg_buf[HTTP_ROOM + JPG_MAX] __attribute__((aligned(64)));
static struct snap snaps[2] = {
	{ bmp_buf, 0, 0, "image/bmp" },
	{ jpg_buf, 0, 0, "image/jpeg" }
};
static u32 snap_count, jpg_bytes, jpg_us;

/* tinh fps x10 tu so khung overlay giua hai lan hoi */
static void fps_update(XTime now, u32 frames)
{
	if (fps_t0 != 0 && now > fps_t0)
		fps_x10 = (u32)((u64)(frames - fps_f0) * COUNTS_PER_SECOND * 10 / (now - fps_t0));
	fps_t0 = now;
	fps_f0 = frames;
}

/* ghi phan json ket qua nhan dang: lop, ten, do tin cay, logit, trang thai nap cnn, o nhan dang */
static int result_json(char *buf, int max)
{
	struct cnn_res r;
	int i, n;

	cnn_result(&r);
	n = snprintf(buf, max,
		"\"load\":{\"rc\":%ld,\"cycles\":%lu,\"us\":%lu},"
		"\"roi\":{\"x0\":%lu,\"y0\":%lu,\"size\":%lu},"
		"\"res\":{\"runs\":%lu,\"cls\":%d,\"name\":\"%s\",\"conf\":%d,\"logits\":[",
		(long)(int)cnn_load_rc, (unsigned long)cnn_load_cycles, (unsigned long)cnn_load_us,
		(unsigned long)roi_x0, (unsigned long)roi_y0, (unsigned long)roi_size,
		(unsigned long)r.runs, r.cls, r.cls < CNN_NCLASS ? cnn_names[r.cls] : "?", r.conf_x1000);
	for (i = 0; i < CNN_NCLASS && n < max; i++)
		n += snprintf(buf + n, max - n, i ? ",%d" : "%d", r.logits[i]);
	if (n < max)
		n += snprintf(buf + n, max - n, "]}}");
	return n;
}

/* doc thanh ghi pl va ghi chuoi json vao buf, tra ve so byte */
static int status_json(char *buf, int max)
{
	u32 cam = Xil_In32(CAM_BASE + 0x08);
	u32 info1 = Xil_In32(CSI_BASE + 0x60);
	u32 ovl_frames = Xil_In32(OVL_BASE + 0x30);
	XTime now;
	int n;

	XTime_GetTime(&now);
	fps_update(now, ovl_frames);
	status_count++;
	n = snprintf(buf, max,
		"{\"count\":%lu,\"ms\":%lu,\"fps\":%lu.%lu,\"snaps\":%lu,\"jpg_bytes\":%lu,\"jpg_us\":%lu,"
		"\"stream\":{\"clients\":%lu,\"frames\":%lu},"
		"\"auto\":{\"state\":\"%s\",\"g\":%lu,\"sharp\":%lu},"
		"\"hdmi\":{\"conn\":%d,\"ok\":%d,\"lanes\":%d,\"rate\":%d,\"sink\":%d},"
		"\"track\":{\"leaf\":%d,\"x\":%lu,\"y\":%lu,\"w\":%lu,\"h\":%lu},"
		"\"mc\":{\"cores\":%d,\"us\":%lu,\"bytes\":%lu,\"jobs\":%lu},"
		"\"set\":{\"exp\":%lu,\"gain\":%lu,\"wb_r\":%lu,\"wb_b\":%lu,\"focus\":%lu},"
		"\"csi\":{\"pkts\":%lu,\"isr\":\"0x%08lx\",\"lines\":%lu,\"bytes\":%lu,\"dt\":\"0x%02lx\"},"
		"\"frmbuf\":{\"ctrl\":\"0x%02lx\",\"isr\":\"0x%lx\",\"addr\":\"0x%08lx\"},",
		(unsigned long)status_count, (unsigned long)(now / (COUNTS_PER_SECOND / 1000)),
		(unsigned long)(fps_x10 / 10), (unsigned long)(fps_x10 % 10), (unsigned long)snap_count,
		(unsigned long)jpg_bytes, (unsigned long)jpg_us,
		(unsigned long)stream_clients(), (unsigned long)stream_frames,
		auto_state_text(), (unsigned long)auto_mean_g, (unsigned long)auto_sharp_x100,
		hdmi_conn, hdmi_ok, hdmi_lanes, hdmi_rate, hdmi_sink,
		track_leaf, (unsigned long)track_x, (unsigned long)track_y, (unsigned long)track_w, (unsigned long)track_h,
		mc_alive, (unsigned long)mc_us, (unsigned long)mc_bytes, (unsigned long)mc_jobs,
		(unsigned long)cam_exp, (unsigned long)cam_gain, (unsigned long)cam_wb_r,
		(unsigned long)cam_wb_b, (unsigned long)cam_focus,
		(unsigned long)(Xil_In32(CSI_BASE + 0x10) >> 16), (unsigned long)Xil_In32(CSI_BASE + 0x24),
		(unsigned long)(info1 >> 16), (unsigned long)(info1 & 0xFFFF),
		(unsigned long)(Xil_In32(CSI_BASE + 0x64) & 0x3F),
		(unsigned long)Xil_In32(FB_BASE + 0x00), (unsigned long)Xil_In32(FB_BASE + 0x0C),
		(unsigned long)Xil_In32(FB_BASE + 0x30));
	n += snprintf(buf + n, max - n,
		"\"cam\":{\"raw\":\"0x%08lx\",\"state\":\"%s\",\"init_done\":%lu,\"streaming\":%lu,"
		"\"error\":%lu,\"err_code\":%lu,\"chip_id\":\"0x%04lx\"},"
		"\"leaf_pp\":{\"frames\":%lu,\"runs\":%lu,\"drops\":%lu,\"result\":%lu,\"err\":\"0x%08lx\"},"
		"\"overlay\":{\"status\":\"0x%08lx\",\"frames\":%lu},"
		"\"cnn\":{\"info\":\"0x%08lx\",\"status\":\"0x%08lx\"},",
		(unsigned long)cam, cam_state_text[(cam >> 12) & 0xF],
		(unsigned long)((cam >> 1) & 1), (unsigned long)((cam >> 2) & 1),
		(unsigned long)((cam >> 3) & 1), (unsigned long)((cam >> 8) & 0xF),
		(unsigned long)((cam >> 16) & 0xFFFF),
		(unsigned long)Xil_In32(LEAFPP_BASE + 0x20), (unsigned long)Xil_In32(LEAFPP_BASE + 0x24),
		(unsigned long)Xil_In32(LEAFPP_BASE + 0x28), (unsigned long)(Xil_In32(LEAFPP_BASE + 0x2C) & 0xFF),
		(unsigned long)Xil_In32(LEAFPP_BASE + 0x38),
		(unsigned long)Xil_In32(OVL_BASE + 0x2C), (unsigned long)ovl_frames,
		(unsigned long)Xil_In32(CNN_BASE + 0x60), (unsigned long)Xil_In32(CNN_BASE + 0x64));
	return n + result_json(buf + n, max - n);
}

/* ghi so nguyen little-endian n byte vao p */
static void put_le(u8 *p, u32 v, int n)
{
	int i;

	for (i = 0; i < n; i++)
		p[i] = (u8)(v >> (8 * i));
}

/* chup mot khung, thu nho thanh anh bgr 1280x720 (dong tu tren xuong) trong small */
static void small_make(void)
{
	const u8 *fb = (const u8 *)cam_grab(100);

	Xil_DCacheInvalidateRange((INTPTR)fb, FB_STRIDE * CAM_H);
	frame_shrink(fb, small);
	snap_count++;
}

/* dong goi small thanh bmp 24 bit (dong tu duoi len) sau vung header http */
static int bmp_make(void)
{
	u8 *bmp = bmp_buf + HTTP_ROOM;
	int y;

	memset(bmp, 0, BMP_HDR);
	bmp[0] = 'B';
	bmp[1] = 'M';
	put_le(bmp + 2, BMP_SIZE, 4);
	put_le(bmp + 10, BMP_HDR, 4);
	put_le(bmp + 14, 40, 4);
	put_le(bmp + 18, SNAP_W, 4);
	put_le(bmp + 22, SNAP_H, 4);
	put_le(bmp + 26, 1, 2);
	put_le(bmp + 28, 24, 2);
	put_le(bmp + 34, SNAP_ROW * SNAP_H, 4);
	for (y = 0; y < SNAP_H; y++)
		memcpy(bmp + BMP_HDR + y * SNAP_ROW, small + (SNAP_H - 1 - y) * SNAP_ROW, SNAP_ROW);
	return BMP_SIZE;
}

/* chup mot khung va ma hoa jpeg 1280x720 ngay tren loi 0 vao out (giua chung van doi khung hdmi), do thoi gian ma hoa, tra so byte */
int snap_jpeg(u8 *out, int max)
{
	XTime t0, t1;
	int n;

	small_make();
	XTime_GetTime(&t0);
	n = jpeg_encode(small, SNAP_W, SNAP_H, SNAP_ROW, JPG_QUALITY, out, max, vid_poll);
	XTime_GetTime(&t1);
	jpg_bytes = n;
	jpg_us = (u32)((t1 - t0) * 1000000ULL / COUNTS_PER_SECOND);
	return n;
}

/* tra anh k (0 bmp, 1 jpeg): chup moi neu khong ai dang tai, them header http truoc anh */
static int open_snap(struct fs_file *file, int k)
{
	struct snap *s = &snaps[k];
	char hdr[HTTP_ROOM];
	int nh;

	if (s->users == 0) {
		if (k) {
			s->len = snap_jpeg(jpg_buf + HTTP_ROOM, JPG_MAX);
		} else {
			small_make();
			s->len = bmp_make();
		}
	}
	if (s->len <= 0)
		return 0;
	s->users++;
	nh = snprintf(hdr, sizeof(hdr),
		"HTTP/1.0 200 OK\r\nContent-Type: %s\r\n"
		"Cache-Control: no-store\r\nContent-Length: %d\r\n\r\n", s->mime, s->len);
	memcpy(s->buf + HTTP_ROOM - nh, hdr, nh);
	memset(file, 0, sizeof(*file));
	file->data = (const char *)(s->buf + HTTP_ROOM - nh);
	file->len = nh + s->len;
	file->index = file->len;
	file->flags = FS_FILE_FLAGS_HEADER_INCLUDED;
	return 1;
}

/* tra /status.json: sinh json vao bo dem lay tu heap lwip */
static int open_status(struct fs_file *file)
{
	char body[JSON_MAX];
	char *buf;
	int nb, nh;

	nb = status_json(body, sizeof(body));
	if (nb >= (int)sizeof(body))
		nb = sizeof(body) - 1;
	buf = (char *)mem_malloc(JSON_MAX + 160);
	if (buf == NULL)
		return 0;
	nh = snprintf(buf, 160,
		"HTTP/1.0 200 OK\r\nContent-Type: application/json\r\n"
		"Cache-Control: no-store\r\nContent-Length: %d\r\n\r\n", nb);
	memcpy(buf + nh, body, nb);
	memset(file, 0, sizeof(*file));
	file->data = buf;
	file->len = nh + nb;
	file->index = file->len;
	file->flags = FS_FILE_FLAGS_HEADER_INCLUDED;
	return 1;
}

/* httpd goi khi mo file: sinh file dong, file khac tra 0 de tim trong fsdata */
int fs_open_custom(struct fs_file *file, const char *name)
{
	if (strcmp(name, "/status.json") == 0)
		return open_status(file);
	if (strncmp(name, "/snap.bmp", 9) == 0)
		return open_snap(file, 0);
	if (strncmp(name, "/snap.jpg", 9) == 0)
		return open_snap(file, 1);
	return 0;
}

/* httpd goi khi gui xong: nha bo dem anh hoac tra bo nho status */
void fs_close_custom(struct fs_file *file)
{
	const u8 *p = (const u8 *)file->data;

	if (p >= bmp_buf && p < bmp_buf + sizeof(bmp_buf))
		snaps[0].users--;
	else if (p >= jpg_buf && p < jpg_buf + sizeof(jpg_buf))
		snaps[1].users--;
	else if (p != NULL)
		mem_free((void *)file->data);
	file->data = NULL;
}

/* lay so nguyen tu chuoi tham so, sai dinh dang thi tra -1 */
static long param_num(const char *s)
{
	char *end;
	long v = strtol(s, &end, 10);

	return (end == s || *end != '\0' || v < 0) ? -1 : v;
}

/* cgi /set.cgi?exp=&gain=&focus=&wb_r=&wb_b=&k= : ghi thanh ghi roi tra status.json moi */
static const char *cgi_set(int idx, int n, char *names[], char *vals[])
{
	int i;

	(void)idx;
	for (i = 0; i < n; i++) {
		long v = param_num(vals[i]);

		if (v < 0)
			continue;
		if (strcmp(names[i], "exp") == 0)
			cam_set_exposure((u32)v);
		else if (strcmp(names[i], "gain") == 0)
			cam_set_gain((u32)v);
		else if (strcmp(names[i], "focus") == 0)
			cam_set_focus((u32)v);
		else if (strcmp(names[i], "wb_r") == 0)
			cam_set_wb((u32)v, cam_wb_b);
		else if (strcmp(names[i], "wb_b") == 0)
			cam_set_wb(cam_wb_r, (u32)v);
		else if (strcmp(names[i], "k") == 0)
			leaf_pp_set_k((u32)v);
		else if (strcmp(names[i], "auto") == 0 && v == 1)
			auto_start();
	}
	return "/status.json";
}

static const tCGI cgis[] = {
	{ "/set.cgi", cgi_set },
};

/* dang ky cgi voi httpd, goi sau httpd_init */
void web_init(void)
{
	http_set_cgi_handlers(cgis, sizeof(cgis) / sizeof(cgis[0]));
}

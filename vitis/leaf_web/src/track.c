#include <stdlib.h>
#include <string.h>

#include "xil_cache.h"
#include "xiltimer.h"
#include "cam.h"
#include "cnn.h"
#include "auto.h"
#include "track.h"

#define TRACK_STEP   (CAM_W / TRACK_W)
#define TRACK_N      (TRACK_W * TRACK_H)
#define TRACK_MS     300
#define BLACK        16
#define SHOW_HITS    3
#define HIDE_MISS    3
#define MIN_SUM      30
#define CLIP         250
#define LV_MIN       42
#define BLOB_EXG     0.15f
#define FILL_MAX     88
#define ASPECT_X2    5

int track_leaf;
u32 track_x, track_y, track_w, track_h;

static float exg[TRACK_N];
static u8 lv[TRACK_N], mask[TRACK_N], tmp[TRACK_N];
static u16 queue[TRACK_N];
static XTime t_next;
static int hits, miss, pend;
static u32 pend_x, pend_y, pend_s;

/* tinh do xanh (2g-r-b)/(r+g+b+8) cho moi o 12x12 (trung binh 4 diem, da tru muc den) va doi ra muc 0..255; o qua toi, chay sang hoac g khong troi hon r, b thi muc 0 */
static void exg_make(const u8 *fb, u32 stride)
{
	static const int off[2] = { TRACK_STEP / 4, 3 * TRACK_STEP / 4 };
	int cx, cy, i, j, c;

	for (cy = 0; cy < TRACK_H; cy++)
		for (cx = 0; cx < TRACK_W; cx++) {
			int s[3] = { 0, 0, 0 }, top = 0;
			float b, g, r, e;

			for (i = 0; i < 2; i++)
				for (j = 0; j < 2; j++) {
					const u8 *p = fb + (u32)(cy * TRACK_STEP + off[i]) * stride + 3 * (cx * TRACK_STEP + off[j]);

					for (c = 0; c < 3; c++) {
						s[c] += p[c] > BLACK ? p[c] - BLACK : 0;
						top = p[c] > top ? p[c] : top;
					}
				}
			b = s[0] / 4.0f;
			g = s[1] / 4.0f;
			r = s[2] / 4.0f;
			e = (2 * g - r - b) / (r + g + b + 8.0f);
			exg[cy * TRACK_W + cx] = e;
			if (r + g + b < MIN_SUM || top >= CLIP || g * 100 < r * 105 || g <= b)
				e = 0;
			e = e < 0 ? 0 : (e > 0.6f ? 0.6f : e);
			lv[cy * TRACK_W + cx] = (u8)(e * 425.0f);
		}
}

/* nguong otsu tren muc 0..255: chon t lam cuc dai phuong sai giua hai lop (<= t va > t) */
static int otsu(void)
{
	u32 hist[256];
	double sum = 0, sum0 = 0, w0 = 0, best = -1, m0, m1, v;
	int i, t = 0;

	memset(hist, 0, sizeof(hist));
	for (i = 0; i < TRACK_N; i++)
		hist[lv[i]]++;
	for (i = 0; i < 256; i++)
		sum += (double)i * hist[i];
	for (i = 0; i < 256; i++) {
		w0 += hist[i];
		if (w0 == 0 || w0 == TRACK_N)
			continue;
		sum0 += (double)i * hist[i];
		m0 = sum0 / w0;
		m1 = (sum - sum0) / (TRACK_N - w0);
		v = w0 * (TRACK_N - w0) * (m0 - m1) * (m0 - m1);
		if (v > best) {
			best = v;
			t = i;
		}
	}
	return t;
}

/* co (grow = 0) hoac gian (grow = 1) mat na voi o vuong canh 2r+1, diem ngoai khung bo qua */
static void morph(const u8 *src, u8 *dst, int r, int grow)
{
	int x, y, i, j;

	for (y = 0; y < TRACK_H; y++)
		for (x = 0; x < TRACK_W; x++) {
			int v = !grow;

			for (j = y - r; j <= y + r && v == !grow; j++)
				for (i = x - r; i <= x + r; i++) {
					if (i < 0 || j < 0 || i >= TRACK_W || j >= TRACK_H)
						continue;
					if (src[j * TRACK_W + i] == grow) {
						v = grow;
						break;
					}
				}
			dst[y * TRACK_W + x] = (u8)v;
		}
}

/* tra 1 neu vung (dien tich, hop bao don vi o, tong do xanh) giong la: khong cham mep khung, du xanh, khong vuong vuc nhu hop, khong dai manh */
static int blob_ok(int area, int x0, int y0, int x1, int y1, float esum)
{
	int w = x1 - x0 + 1, h = y1 - y0 + 1, lo = w < h ? w : h, hi = w < h ? h : w;

	if (x0 == 0 || y0 == 0 || x1 == TRACK_W - 1 || y1 == TRACK_H - 1)
		return 0;
	if (area * 200 < TRACK_N || area * 10 > TRACK_N * 7)
		return 0;
	if (esum < BLOB_EXG * area || area * 100 > FILL_MAX * w * h || 2 * hi > ASPECT_X2 * lo)
		return 0;
	return 1;
}

/* tim vung lien thong 8 huong lon nhat trong mask ma giong la, tra dien tich (0 neu khong co) va hop bao (don vi o) */
static int biggest(int *bx, int *by, int *bw, int *bh)
{
	static const int dx[8] = { -1, 0, 1, -1, 1, -1, 0, 1 };
	static const int dy[8] = { -1, -1, -1, 0, 0, 1, 1, 1 };
	int i, k, best = 0;

	for (i = 0; i < TRACK_N; i++) {
		int head = 0, tail = 0, x0, y0, x1, y1;
		float esum = 0;

		if (mask[i] != 1)
			continue;
		mask[i] = 2;
		queue[tail++] = (u16)i;
		x0 = x1 = i % TRACK_W;
		y0 = y1 = i / TRACK_W;
		while (head < tail) {
			int p = queue[head++], x = p % TRACK_W, y = p / TRACK_W;

			esum += exg[p];
			x0 = x < x0 ? x : x0;
			x1 = x > x1 ? x : x1;
			y0 = y < y0 ? y : y0;
			y1 = y > y1 ? y : y1;
			for (k = 0; k < 8; k++) {
				int nx = x + dx[k], ny = y + dy[k];

				if (nx < 0 || ny < 0 || nx >= TRACK_W || ny >= TRACK_H || mask[ny * TRACK_W + nx] != 1)
					continue;
				mask[ny * TRACK_W + nx] = 2;
				queue[tail++] = (u16)(ny * TRACK_W + nx);
			}
		}
		if (tail > best && blob_ok(tail, x0, y0, x1, y1, esum)) {
			best = tail;
			*bx = x0;
			*by = y0;
			*bw = x1 - x0 + 1;
			*bh = y1 - y0 + 1;
		}
	}
	return best;
}

/* tim la lon nhat tren khung bgr 1920x1080: do xanh, nguong otsu (it nhat muc 0,1), mo 3x3, dong 5x5, vung giong la lon nhat; tra 1 va hop bao (toa do khung) neu thay */
int leaf_find(const u8 *fb, u32 stride, u32 *bx, u32 *by, u32 *bw, u32 *bh)
{
	double e1 = 0, e0 = 0;
	int i, t, n1 = 0, x = 0, y = 0, w = 0, h = 0;

	exg_make(fb, stride);
	t = otsu();
	t = t < LV_MIN ? LV_MIN : t;
	for (i = 0; i < TRACK_N; i++) {
		mask[i] = lv[i] > t;
		if (mask[i]) {
			e1 += exg[i];
			n1++;
		} else {
			e0 += exg[i];
		}
	}
	if (n1 == 0 || n1 == TRACK_N || e1 / n1 - e0 / (TRACK_N - n1) < 0.08)
		return 0;
	morph(mask, tmp, 1, 0);
	morph(tmp, mask, 1, 1);
	morph(mask, tmp, 2, 1);
	morph(tmp, mask, 2, 0);
	if (biggest(&x, &y, &w, &h) == 0)
		return 0;
	*bx = x * TRACK_STEP;
	*by = y * TRACK_STEP;
	*bw = w * TRACK_STEP < 32 ? 32 : w * TRACK_STEP;
	*bh = h * TRACK_STEP < 32 ? 32 : h * TRACK_STEP;
	return 1;
}

/* doi hop bao la thanh o vuong 96k bao quanh la, giu o cu neu la chi xe dich it (vung tre chong rung) */
static void target(u32 bx, u32 by, u32 bw, u32 bh, u32 *nx, u32 *ny, u32 *ns)
{
	int big = bw > bh ? bw : bh, cx = bx + bw / 2, cy = by + bh / 2;
	int s = roi_size, k = s / 96, x, y;

	if (!(big * 105 <= s * 100 && s * 100 <= big * 145))
		k = (big * 12 + 959) / 960;
	k = k < 3 ? 3 : (k > 11 ? 11 : k);
	s = 96 * k;
	x = cx - s / 2;
	y = cy - s / 2;
	x = x < 0 ? 0 : (x > CAM_W - s ? CAM_W - s : x);
	y = y < 0 ? 0 : (y > CAM_H - s ? CAM_H - s : y);
	if ((u32)s == roi_size && (u32)abs(x - (int)roi_x0) * 100 < (u32)s * 8 && (u32)abs(y - (int)roi_y0) * 100 < (u32)s * 8) {
		x = roi_x0;
		y = roi_y0;
	}
	*nx = x;
	*ny = y;
	*ns = s;
}

/* tra 1 neu hai o vuong lech nhau qua 8% canh */
static int far_box(u32 x0, u32 y0, u32 s0, u32 x1, u32 y1, u32 s1)
{
	u32 lim = s1 * 8;

	return (u32)abs((int)x0 - (int)x1) * 100 > lim || (u32)abs((int)y0 - (int)y1) * 100 > lim ||
	       (u32)abs((int)s0 - (int)s1) * 100 > lim;
}

/* moi 0,3 giay tim la tren khung moi nhat: thay 3 lan lien tiep thi hien khung, o moi giu qua 2 lan thi doi leaf_pp + overlay, mat 3 lan thi an khung */
void track_poll(void)
{
	XTime now;
	u32 bx, by, bw, bh, nx, ny, ns;
	const u8 *fb;
	const char *st = auto_state_text();

	XTime_GetTime(&now);
	if (now < t_next || vid_frames == 0)
		return;
	t_next = now + COUNTS_PER_SECOND / 1000 * TRACK_MS;
	if (strcmp(st, "tat") != 0 && strcmp(st, "xong") != 0)
		return;
	fb = (const u8 *)cam_grab(0);
	Xil_DCacheInvalidateRange((INTPTR)fb, FB_STRIDE * CAM_H);
	if (!leaf_find(fb, FB_STRIDE, &bx, &by, &bw, &bh)) {
		hits = 0;
		pend = 0;
		if (++miss >= HIDE_MISS && track_leaf) {
			track_leaf = 0;
			overlay_show(0);
		}
		return;
	}
	miss = 0;
	hits = hits < SHOW_HITS ? hits + 1 : hits;
	track_x = bx;
	track_y = by;
	track_w = bw;
	track_h = bh;
	target(bx, by, bw, bh, &nx, &ny, &ns);
	if (nx == roi_x0 && ny == roi_y0 && ns == roi_size) {
		pend = 0;
	} else if (!pend || far_box(nx, ny, ns, pend_x, pend_y, pend_s)) {
		pend = 1;
		pend_x = nx;
		pend_y = ny;
		pend_s = ns;
	} else {
		pend = 0;
		leaf_pp_set_roi(nx, ny, ns / 96);
	}
	if (hits >= SHOW_HITS && !pend && !track_leaf) {
		track_leaf = 1;
		overlay_show(1);
	}
}

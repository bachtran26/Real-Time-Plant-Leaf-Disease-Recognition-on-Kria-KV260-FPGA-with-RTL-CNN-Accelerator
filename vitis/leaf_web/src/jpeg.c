#pragma GCC optimize("O3")
#include <string.h>
#include "jpeg.h"

static const unsigned char zz[64] = {
	0, 1, 8, 16, 9, 2, 3, 10, 17, 24, 32, 25, 18, 11, 4, 5,
	12, 19, 26, 33, 40, 48, 41, 34, 27, 20, 13, 6, 7, 14, 21, 28,
	35, 42, 49, 56, 57, 50, 43, 36, 29, 22, 15, 23, 30, 37, 44, 51,
	58, 59, 52, 45, 38, 31, 39, 46, 53, 60, 61, 54, 47, 55, 62, 63
};

static const unsigned char q_luma[64] = {
	16, 11, 10, 16, 24, 40, 51, 61, 12, 12, 14, 19, 26, 58, 60, 55,
	14, 13, 16, 24, 40, 57, 69, 56, 14, 17, 22, 29, 51, 87, 80, 62,
	18, 22, 37, 56, 68, 109, 103, 77, 24, 35, 55, 64, 81, 104, 113, 92,
	49, 64, 78, 87, 103, 121, 120, 101, 72, 92, 95, 98, 112, 100, 103, 99
};

static const unsigned char q_chroma[64] = {
	17, 18, 24, 47, 99, 99, 99, 99, 18, 21, 26, 66, 99, 99, 99, 99,
	24, 26, 56, 99, 99, 99, 99, 99, 47, 66, 99, 99, 99, 99, 99, 99,
	99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99,
	99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99
};

static const unsigned char dc_luma_bits[16] = { 0, 1, 5, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0 };
static const unsigned char dc_chroma_bits[16] = { 0, 3, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0 };
static const unsigned char dc_vals[12] = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 };

static const unsigned char ac_luma_bits[16] = { 0, 2, 1, 3, 3, 2, 4, 3, 5, 5, 4, 4, 0, 0, 1, 0x7d };
static const unsigned char ac_luma_vals[162] = {
	0x01, 0x02, 0x03, 0x00, 0x04, 0x11, 0x05, 0x12, 0x21, 0x31, 0x41, 0x06, 0x13, 0x51, 0x61, 0x07,
	0x22, 0x71, 0x14, 0x32, 0x81, 0x91, 0xa1, 0x08, 0x23, 0x42, 0xb1, 0xc1, 0x15, 0x52, 0xd1, 0xf0,
	0x24, 0x33, 0x62, 0x72, 0x82, 0x09, 0x0a, 0x16, 0x17, 0x18, 0x19, 0x1a, 0x25, 0x26, 0x27, 0x28,
	0x29, 0x2a, 0x34, 0x35, 0x36, 0x37, 0x38, 0x39, 0x3a, 0x43, 0x44, 0x45, 0x46, 0x47, 0x48, 0x49,
	0x4a, 0x53, 0x54, 0x55, 0x56, 0x57, 0x58, 0x59, 0x5a, 0x63, 0x64, 0x65, 0x66, 0x67, 0x68, 0x69,
	0x6a, 0x73, 0x74, 0x75, 0x76, 0x77, 0x78, 0x79, 0x7a, 0x83, 0x84, 0x85, 0x86, 0x87, 0x88, 0x89,
	0x8a, 0x92, 0x93, 0x94, 0x95, 0x96, 0x97, 0x98, 0x99, 0x9a, 0xa2, 0xa3, 0xa4, 0xa5, 0xa6, 0xa7,
	0xa8, 0xa9, 0xaa, 0xb2, 0xb3, 0xb4, 0xb5, 0xb6, 0xb7, 0xb8, 0xb9, 0xba, 0xc2, 0xc3, 0xc4, 0xc5,
	0xc6, 0xc7, 0xc8, 0xc9, 0xca, 0xd2, 0xd3, 0xd4, 0xd5, 0xd6, 0xd7, 0xd8, 0xd9, 0xda, 0xe1, 0xe2,
	0xe3, 0xe4, 0xe5, 0xe6, 0xe7, 0xe8, 0xe9, 0xea, 0xf1, 0xf2, 0xf3, 0xf4, 0xf5, 0xf6, 0xf7, 0xf8,
	0xf9, 0xfa
};

static const unsigned char ac_chroma_bits[16] = { 0, 2, 1, 2, 4, 4, 3, 4, 7, 5, 4, 4, 0, 1, 2, 0x77 };
static const unsigned char ac_chroma_vals[162] = {
	0x00, 0x01, 0x02, 0x03, 0x11, 0x04, 0x05, 0x21, 0x31, 0x06, 0x12, 0x41, 0x51, 0x07, 0x61, 0x71,
	0x13, 0x22, 0x32, 0x81, 0x08, 0x14, 0x42, 0x91, 0xa1, 0xb1, 0xc1, 0x09, 0x23, 0x33, 0x52, 0xf0,
	0x15, 0x62, 0x72, 0xd1, 0x0a, 0x16, 0x24, 0x34, 0xe1, 0x25, 0xf1, 0x17, 0x18, 0x19, 0x1a, 0x26,
	0x27, 0x28, 0x29, 0x2a, 0x35, 0x36, 0x37, 0x38, 0x39, 0x3a, 0x43, 0x44, 0x45, 0x46, 0x47, 0x48,
	0x49, 0x4a, 0x53, 0x54, 0x55, 0x56, 0x57, 0x58, 0x59, 0x5a, 0x63, 0x64, 0x65, 0x66, 0x67, 0x68,
	0x69, 0x6a, 0x73, 0x74, 0x75, 0x76, 0x77, 0x78, 0x79, 0x7a, 0x82, 0x83, 0x84, 0x85, 0x86, 0x87,
	0x88, 0x89, 0x8a, 0x92, 0x93, 0x94, 0x95, 0x96, 0x97, 0x98, 0x99, 0x9a, 0xa2, 0xa3, 0xa4, 0xa5,
	0xa6, 0xa7, 0xa8, 0xa9, 0xaa, 0xb2, 0xb3, 0xb4, 0xb5, 0xb6, 0xb7, 0xb8, 0xb9, 0xba, 0xc2, 0xc3,
	0xc4, 0xc5, 0xc6, 0xc7, 0xc8, 0xc9, 0xca, 0xd2, 0xd3, 0xd4, 0xd5, 0xd6, 0xd7, 0xd8, 0xd9, 0xda,
	0xe2, 0xe3, 0xe4, 0xe5, 0xe6, 0xe7, 0xe8, 0xe9, 0xea, 0xf2, 0xf3, 0xf4, 0xf5, 0xf6, 0xf7, 0xf8,
	0xf9, 0xfa
};

static const float aan[8] = {
	1.0f, 1.387039845f, 1.306562965f, 1.175875602f,
	1.0f, 0.785694958f, 0.541196100f, 0.275899379f
};

struct huff {
	unsigned short code[256];
	unsigned char len[256];
};

struct jenc {
	unsigned char *out;
	int pos, max;
	unsigned int acc;
	int nbits;
	unsigned char qt[2][64];
	float qdiv[2][64];
	struct huff dc[2], ac[2];
};

/* ghi mot byte ra bo dem dau ra, bo qua neu het cho */
static void put8(struct jenc *e, int b)
{
	if (e->pos < e->max)
		e->out[e->pos] = (unsigned char)b;
	e->pos++;
}

/* ghi hai byte big-endian */
static void put16(struct jenc *e, int v)
{
	put8(e, v >> 8);
	put8(e, v & 0xFF);
}

/* day n bit vao dong du lieu, chen 0x00 sau moi byte 0xFF */
static void put_bits(struct jenc *e, unsigned int v, int n)
{
	e->acc = (e->acc << n) | (v & ((1U << n) - 1));
	e->nbits += n;
	while (e->nbits >= 8) {
		int b = (e->acc >> (e->nbits - 8)) & 0xFF;

		put8(e, b);
		if (b == 0xFF)
			put8(e, 0);
		e->nbits -= 8;
	}
}

/* dung bang ma huffman (do dai, ma) tu bits va vals chuan */
static void huff_build(struct huff *h, const unsigned char *bits, const unsigned char *vals)
{
	int l, i, k = 0;
	unsigned int code = 0;

	for (l = 1; l <= 16; l++) {
		for (i = 0; i < bits[l - 1]; i++) {
			h->code[vals[k]] = (unsigned short)code;
			h->len[vals[k]] = (unsigned char)l;
			k++;
			code++;
		}
		code <<= 1;
	}
}

/* tinh bang luong tu theo chat luong kieu ijg */
static void quant_build(struct jenc *e, int quality)
{
	int i, t, s;

	quality = quality < 1 ? 1 : (quality > 100 ? 100 : quality);
	s = quality < 50 ? 5000 / quality : 200 - 2 * quality;
	for (t = 0; t < 2; t++) {
		for (i = 0; i < 64; i++) {
			int v = ((t ? q_chroma[i] : q_luma[i]) * s + 50) / 100;

			v = v < 1 ? 1 : (v > 255 ? 255 : v);
			e->qt[t][i] = (unsigned char)v;
			e->qdiv[t][i] = 1.0f / ((float)v * aan[i >> 3] * aan[i & 7] * 8.0f);
		}
	}
}

/* dct 1 chieu 8 diem kieu aan (ket qua nhan them he so aan, bu o bang luong tu), buoc nhay st */
static void dct8(float *d, int st)
{
	float t0 = d[0] + d[7 * st], t7 = d[0] - d[7 * st], t1 = d[st] + d[6 * st], t6 = d[st] - d[6 * st];
	float t2 = d[2 * st] + d[5 * st], t5 = d[2 * st] - d[5 * st], t3 = d[3 * st] + d[4 * st], t4 = d[3 * st] - d[4 * st];
	float t10 = t0 + t3, t13 = t0 - t3, t11 = t1 + t2, t12 = t1 - t2, z1, z2, z3, z4, z5, z11, z13;

	d[0] = t10 + t11;
	d[4 * st] = t10 - t11;
	z1 = (t12 + t13) * 0.707106781f;
	d[2 * st] = t13 + z1;
	d[6 * st] = t13 - z1;
	t10 = t4 + t5;
	t11 = t5 + t6;
	t12 = t6 + t7;
	z5 = (t10 - t12) * 0.382683433f;
	z2 = 0.541196100f * t10 + z5;
	z4 = 1.306562965f * t12 + z5;
	z3 = t11 * 0.707106781f;
	z11 = t7 + z3;
	z13 = t7 - z3;
	d[5 * st] = z13 + z2;
	d[3 * st] = z13 - z2;
	d[st] = z11 + z4;
	d[7 * st] = z11 - z4;
}

/* ghi cac marker dau file: soi, app0, dqt, sof0, dht, sos */
static void write_headers(struct jenc *e, int w, int h)
{
	static const char jfif[] = { 'J', 'F', 'I', 'F', 0, 1, 1, 0, 0, 1, 0, 1, 0, 0 };
	const unsigned char *bits[4] = { dc_luma_bits, ac_luma_bits, dc_chroma_bits, ac_chroma_bits };
	const unsigned char *vals[4] = { dc_vals, ac_luma_vals, dc_vals, ac_chroma_vals };
	static const unsigned char tc_th[4] = { 0x00, 0x10, 0x01, 0x11 };
	int i, t, n;

	put16(e, 0xFFD8);
	put16(e, 0xFFE0);
	put16(e, 16);
	for (i = 0; i < 14; i++)
		put8(e, jfif[i]);
	put16(e, 0xFFDB);
	put16(e, 2 + 2 * 65);
	for (t = 0; t < 2; t++) {
		put8(e, t);
		for (i = 0; i < 64; i++)
			put8(e, e->qt[t][zz[i]]);
	}
	put16(e, 0xFFC0);
	put16(e, 17);
	put8(e, 8);
	put16(e, h);
	put16(e, w);
	put8(e, 3);
	put8(e, 1); put8(e, 0x22); put8(e, 0);
	put8(e, 2); put8(e, 0x11); put8(e, 1);
	put8(e, 3); put8(e, 0x11); put8(e, 1);
	for (t = 0; t < 4; t++) {
		for (n = 0, i = 0; i < 16; i++)
			n += bits[t][i];
		put16(e, 0xFFC4);
		put16(e, 2 + 1 + 16 + n);
		put8(e, tc_th[t]);
		for (i = 0; i < 16; i++)
			put8(e, bits[t][i]);
		for (i = 0; i < n; i++)
			put8(e, vals[t][i]);
	}
	put16(e, 0xFFDA);
	put16(e, 12);
	put8(e, 3);
	put8(e, 1); put8(e, 0x00);
	put8(e, 2); put8(e, 0x11);
	put8(e, 3); put8(e, 0x11);
	put8(e, 0); put8(e, 63); put8(e, 0);
}

/* so bit can de bieu dien |v| (category cua jpeg) */
static int nbits_of(int v)
{
	v = v < 0 ? -v : v;
	return v ? 32 - __builtin_clz((unsigned int)v) : 0;
}

/* dct, luong tu va ma hoa huffman mot khoi 8x8, tra dc moi */
static int encode_block(struct jenc *e, float blk[8][8], int t, int dc_prev)
{
	float *d = &blk[0][0];
	int q[64], i, run, dc, diff, n;

	for (i = 0; i < 8; i++)
		dct8(d + 8 * i, 1);
	for (i = 0; i < 8; i++)
		dct8(d + i, 8);
	for (i = 0; i < 64; i++) {
		float s = d[i] * e->qdiv[t][i];

		q[i] = (int)(s + __builtin_copysignf(0.5f, s));
	}
	dc = q[0];
	diff = dc - dc_prev;
	n = nbits_of(diff);
	put_bits(e, e->dc[t].code[n], e->dc[t].len[n]);
	if (n)
		put_bits(e, diff < 0 ? diff - 1 : diff, n);
	for (run = 0, i = 1; i < 64; i++) {
		int a = q[zz[i]];

		if (a == 0) {
			run++;
			continue;
		}
		while (run > 15) {
			put_bits(e, e->ac[t].code[0xF0], e->ac[t].len[0xF0]);
			run -= 16;
		}
		n = nbits_of(a);
		put_bits(e, e->ac[t].code[(run << 4) | n], e->ac[t].len[(run << 4) | n]);
		put_bits(e, a < 0 ? a - 1 : a, n);
		run = 0;
	}
	if (run)
		put_bits(e, e->ac[t].code[0x00], e->ac[t].len[0x00]);
	return dc;
}

/* ma hoa anh bgr (byte 0 = b) thanh jpeg baseline 4:2:0 (an toan khi nhieu loi goi cung luc), goi hook (neu co) sau moi hang 16 dong, tra so byte (0 neu thieu cho) */
int jpeg_encode(const unsigned char *bgr, int w, int h, int stride, int quality,
		unsigned char *out, int out_max, void (*hook)(void))
{
	struct jenc e;
	float yb[4][8][8], cb[8][8], cr[8][8], sr[8][8], sg[8][8], sb[8][8];
	int mx, my, x, y, k, dcy = 0, dcb = 0, dcr = 0;

	memset(&e, 0, sizeof(e));
	e.out = out;
	e.max = out_max;
	quant_build(&e, quality);
	huff_build(&e.dc[0], dc_luma_bits, dc_vals);
	huff_build(&e.ac[0], ac_luma_bits, ac_luma_vals);
	huff_build(&e.dc[1], dc_chroma_bits, dc_vals);
	huff_build(&e.ac[1], ac_chroma_bits, ac_chroma_vals);
	write_headers(&e, w, h);
	for (my = 0; my < h; my += 16) {
		for (mx = 0; mx < w; mx += 16) {
			memset(sr, 0, sizeof(sr));
			memset(sg, 0, sizeof(sg));
			memset(sb, 0, sizeof(sb));
			for (y = 0; y < 16; y++) {
				int sy = my + y < h ? my + y : h - 1;
				const unsigned char *row = bgr + sy * stride;

				for (x = 0; x < 16; x++) {
					int sx = mx + x < w ? mx + x : w - 1;
					const unsigned char *p = row + 3 * sx;
					float b = p[0], g = p[1], r = p[2];

					yb[(y >> 3) * 2 + (x >> 3)][y & 7][x & 7] = 0.299f * r + 0.587f * g + 0.114f * b - 128.0f;
					sr[y >> 1][x >> 1] += r;
					sg[y >> 1][x >> 1] += g;
					sb[y >> 1][x >> 1] += b;
				}
			}
			for (y = 0; y < 8; y++)
				for (x = 0; x < 8; x++) {
					cb[y][x] = 0.25f * (-0.168736f * sr[y][x] - 0.331264f * sg[y][x] + 0.5f * sb[y][x]);
					cr[y][x] = 0.25f * (0.5f * sr[y][x] - 0.418688f * sg[y][x] - 0.081312f * sb[y][x]);
				}
			for (k = 0; k < 4; k++)
				dcy = encode_block(&e, yb[k], 0, dcy);
			dcb = encode_block(&e, cb, 1, dcb);
			dcr = encode_block(&e, cr, 1, dcr);
		}
		if (hook)
			hook();
	}
	if (e.nbits)
		put_bits(&e, 0x7F, 8 - e.nbits);
	put16(&e, 0xFFD9);
	return e.pos <= e.max ? e.pos : 0;
}

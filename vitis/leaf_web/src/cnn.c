#include "xil_io.h"
#include "xil_cache.h"
#include "xil_printf.h"
#include "xiltimer.h"
#include "sleep.h"
#include "cam.h"
#include "cnn.h"

#define CNN_CTRL       0x00
#define CNN_RETURN     0x10
#define CNN_MODE       0x18
#define CNN_MODEL      0x20
#define CNN_DBG        0x28
#define CNN_WTS        0x30
#define CNN_CHP        0x3C
#define CNN_IMG        0x48
#define CNN_OUT        0x54
#define CNN_INFO       0x60
#define CNN_STATUS     0x64
#define CNN_CYCLES     0x68
#define AP_START       0x1
#define AP_DONE        0x2
#define AP_IDLE        0x4
#define MODE_LOAD      0
#define MODEL_HASH     0xD5BE70EFU

#define PP_CTRL        0x00
#define PP_X0          0x04
#define PP_Y0          0x08
#define PP_K           0x0C
#define PP_MODEL       0x10
#define PP_NOUT        0x14
#define PP_RUNS        0x24
#define PP_RESULT      0x2C
#define PP_LOGITS      0x40

#define OVL_CTRL       0x00
#define OVL_X0         0x04
#define OVL_Y0         0x08
#define OVL_SIZE       0x0C
#define OVL_TX         0x1C
#define OVL_TY         0x20
#define OVL_SCALE      0x28
#define OVL_TEXT_SCALE 4

#define OUT_SCALE      0.25819868817413355f

extern const unsigned int cnn_blob_size;
extern const unsigned char cnn_blob[];

static u8 cnn_scratch[64 * 1024] __attribute__((aligned(64)));

const char *cnn_names[CNN_NCLASS] = {
	"Pepper bell - Bacterial spot", "Pepper bell - healthy",
	"Potato - Early blight", "Potato - Late blight", "Potato - healthy",
	"Tomato - Bacterial spot", "Tomato - Early blight", "Tomato - Late blight",
	"Tomato - Leaf Mold", "Tomato - Septoria leaf spot",
	"Tomato - Spider mites", "Tomato - Target Spot",
	"Tomato - Yellow Leaf Curl Virus", "Tomato - mosaic virus", "Tomato - healthy"
};

u32 cnn_load_rc = 0xFFFFFFFFU, cnn_load_cycles, cnn_load_us;
u32 roi_x0, roi_y0, roi_size;
int ovl_on;

/* ghi dia chi 64 bit vao cap thanh ghi thap/cao cua cnn_0 */
static void cnn_wr_addr(u32 off, UINTPTR a)
{
	Xil_Out32(CNN_BASE + off, (u32)(a & 0xFFFFFFFFU));
	Xil_Out32(CNN_BASE + off + 4, (u32)((u64)a >> 32));
}

/* flush blob, chay mode_load cua cnn_0, kiem hash, tra 0 neu dat */
int cnn_load_blob(void)
{
	XTime t0, t1;
	u32 t, st, h;

	Xil_DCacheFlushRange((INTPTR)cnn_blob, cnn_blob_size);
	Xil_DCacheFlushRange((INTPTR)cnn_scratch, sizeof(cnn_scratch));
	Xil_Out32(CNN_BASE + CNN_MODE, MODE_LOAD);
	Xil_Out32(CNN_BASE + CNN_MODEL, 0);
	Xil_Out32(CNN_BASE + CNN_DBG, 0);
	cnn_wr_addr(CNN_WTS, (UINTPTR)cnn_blob);
	cnn_wr_addr(CNN_CHP, (UINTPTR)cnn_scratch);
	cnn_wr_addr(CNN_IMG, (UINTPTR)cnn_scratch);
	cnn_wr_addr(CNN_OUT, (UINTPTR)cnn_scratch);
	XTime_GetTime(&t0);
	Xil_Out32(CNN_BASE + CNN_CTRL, AP_START);
	for (t = 0; t < 20000 && !(Xil_In32(CNN_BASE + CNN_CTRL) & (AP_DONE | AP_IDLE)); t++)
		usleep(100);
	XTime_GetTime(&t1);
	cnn_load_us = (u32)((t1 - t0) * 1000000ULL / COUNTS_PER_SECOND);
	cnn_load_cycles = Xil_In32(CNN_BASE + CNN_CYCLES);
	st = Xil_In32(CNN_BASE + CNN_STATUS);
	h = Xil_In32(CNN_BASE + CNN_RETURN);
	if (t >= 20000)
		cnn_load_rc = 1;
	else if (h != MODEL_HASH)
		cnn_load_rc = 2;
	else
		cnn_load_rc = 0;
	xil_printf("[cnn] blob %d B @0x%08x, hash 0x%08x, status 0x%08x, %d chu ky, %d us -> %s\r\n",
		   cnn_blob_size, (u32)(UINTPTR)cnn_blob, h, st, cnn_load_cycles, cnn_load_us,
		   cnn_load_rc == 0 ? "ok" : (cnn_load_rc == 1 ? "qua thoi gian" : "sai hash"));
	return (int)cnn_load_rc;
}

/* dat o nhan dang vuong 96*k o giua khung, model 0, 15 lop, bat leaf_pp tu kich cnn */
void leaf_pp_cfg(u32 k)
{
	k = k < 3 ? 3 : (k > 11 ? 11 : k);
	roi_size = 96 * k;
	roi_x0 = (CAM_W - roi_size) / 2;
	roi_y0 = (CAM_H - roi_size) / 2;
	Xil_Out32(LEAFPP_BASE + PP_X0, roi_x0);
	Xil_Out32(LEAFPP_BASE + PP_Y0, roi_y0);
	Xil_Out32(LEAFPP_BASE + PP_K, k);
	Xil_Out32(LEAFPP_BASE + PP_MODEL, 0);
	Xil_Out32(LEAFPP_BASE + PP_NOUT, CNN_NCLASS);
	Xil_Out32(LEAFPP_BASE + PP_CTRL, 0x3);
	xil_printf("[pp] o x0 %d y0 %d canh %d (k %d)\r\n", roi_x0, roi_y0, roi_size, k);
}

/* doi co o ve giua khung khi dang chay */
void leaf_pp_set_k(u32 k)
{
	k = k < 3 ? 3 : (k > 11 ? 11 : k);
	leaf_pp_set_roi((CAM_W - 96 * k) / 2, (CAM_H - 96 * k) / 2, k);
}

/* dat o (x0, y0, canh 96k) khi dang chay: thu nho thi ghi k truoc, phong to thi ghi k sau de o luon nam trong khung */
void leaf_pp_set_roi(u32 x0, u32 y0, u32 k)
{
	u32 size;

	k = k < 3 ? 3 : (k > 11 ? 11 : k);
	size = 96 * k;
	x0 = x0 + size > CAM_W ? CAM_W - size : x0;
	y0 = y0 + size > CAM_H ? CAM_H - size : y0;
	if (size <= roi_size)
		Xil_Out32(LEAFPP_BASE + PP_K, k);
	Xil_Out32(LEAFPP_BASE + PP_X0, x0);
	Xil_Out32(LEAFPP_BASE + PP_Y0, y0);
	if (size > roi_size)
		Xil_Out32(LEAFPP_BASE + PP_K, k);
	roi_x0 = x0;
	roi_y0 = y0;
	roi_size = size;
	overlay_cfg();
}

/* ve khung trung o nhan dang, chu ten benh sat phia tren khung */
void overlay_cfg(void)
{
	u32 ty = roi_y0 > 16 * OVL_TEXT_SCALE ? roi_y0 - 16 * OVL_TEXT_SCALE : 0;

	Xil_Out32(OVL_BASE + OVL_X0, roi_x0);
	Xil_Out32(OVL_BASE + OVL_Y0, roi_y0);
	Xil_Out32(OVL_BASE + OVL_SIZE, roi_size);
	Xil_Out32(OVL_BASE + OVL_SCALE, OVL_TEXT_SCALE);
	Xil_Out32(OVL_BASE + OVL_TX, roi_x0);
	Xil_Out32(OVL_BASE + OVL_TY, ty);
	Xil_Out32(OVL_BASE + OVL_CTRL, ovl_on ? 0xF : 0x0);
}

/* bat (on = 1) hoac tat khung + chu ma overlay_0 ve */
void overlay_show(int on)
{
	ovl_on = on;
	Xil_Out32(OVL_BASE + OVL_CTRL, on ? 0xF : 0x0);
}

/* e mu x voi x <= 0 bang (1 + x/1024)^1024, du chinh xac cho softmax hien thi */
static float exp_neg(float x)
{
	float y;
	int i;

	if (x < -30.0f)
		return 0.0f;
	y = 1.0f + x / 1024.0f;
	for (i = 0; i < 10; i++)
		y *= y;
	return y;
}

/* doc lop, logit cua lan cnn gan nhat (doc lai neu runs doi giua chung), tinh do tin cay */
void cnn_result(struct cnn_res *r)
{
	u32 w[4], res = 0;
	int i, tries;
	float zmax, sum;

	for (tries = 0; tries < 5; tries++) {
		r->runs = Xil_In32(LEAFPP_BASE + PP_RUNS);
		res = Xil_In32(LEAFPP_BASE + PP_RESULT);
		for (i = 0; i < 4; i++)
			w[i] = Xil_In32(LEAFPP_BASE + PP_LOGITS + 4 * i);
		if (Xil_In32(LEAFPP_BASE + PP_RUNS) == r->runs)
			break;
	}
	r->cls = (int)(res & 0xFF);
	for (i = 0; i < CNN_NCLASS; i++)
		r->logits[i] = (int)(signed char)(w[i >> 2] >> (8 * (i & 3)));
	zmax = r->logits[0];
	for (i = 1; i < CNN_NCLASS; i++)
		if (r->logits[i] > zmax)
			zmax = r->logits[i];
	for (sum = 0, i = 0; i < CNN_NCLASS; i++)
		sum += exp_neg((r->logits[i] - zmax) * OUT_SCALE);
	r->conf_x1000 = r->cls < CNN_NCLASS && sum > 0 ?
		(int)(1000.0f * exp_neg((r->logits[r->cls] - zmax) * OUT_SCALE) / sum + 0.5f) : 0;
}

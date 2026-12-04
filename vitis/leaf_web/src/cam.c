#include "xil_io.h"
#include "xil_printf.h"
#include "sleep.h"
#include "cam.h"
#include "hdmi.h"

#define GPIO_DATA1      0x00
#define GPIO_DATA2      0x08
#define B_STREAM        1
#define B_FOCUS_V       3
#define B_REGWR_V       4

#define ST_INIT_DONE    (1U << 1)
#define ST_ERROR        (1U << 3)
#define ST_CMD_READY    (1U << 5)

#define CSI_CCR         0x00
#define CSI_HS_SETTLE0  0x1030
#define CSI_HS_SETTLE1  0x1048
#define HS_SETTLE_NS    110

#define AP_CTRL         0x00
#define AP_START_AUTO   0x81
#define DEM_WIDTH       0x10
#define DEM_HEIGHT      0x18
#define DEM_BAYER       0x28
#define BAYER_RGGB      0

#define FB_IER          0x08
#define FB_ISR          0x0C
#define FB_WIDTH        0x10
#define FB_HEIGHT       0x18
#define FB_STRIDE_REG   0x20
#define FB_FORMAT       0x28
#define FB_ADDR_LO      0x30
#define FB_ADDR_HI      0x34
#define FMT_BGR8        29

static u32 cam_cmd;
static int vid_on, vid_wr, vid_nx, vid_last;

u32 cam_exp, cam_gain, cam_focus, cam_wb_r, cam_wb_b;
u32 vid_frames, vid_nofree;

/* doc thanh ghi trang thai cam_ctrl (gpio kenh 2) */
u32 cam_status(void)
{
	return Xil_In32(CAM_BASE + GPIO_DATA2);
}

/* cho cam_ctrl tu khoi tao xong (auto_start), in chip id va ma loi */
int cam_wait_init(u32 timeout_ms)
{
	u32 s = cam_status();
	u32 t;

	for (t = 0; t < timeout_ms && !(s & (ST_INIT_DONE | ST_ERROR)); t++) {
		usleep(1000);
		s = cam_status();
	}
	xil_printf("[cam] status 0x%08x chip_id 0x%04x err_code %d sau %d ms\r\n",
		   s, s >> 16, (s >> 8) & 0xF, t);
	return (s & ST_INIT_DONE) && !(s & ST_ERROR) ? 0 : -1;
}

/* cho cam_ctrl ve cmd_ready, toi da 2 giay */
static int cam_wait_ready(void)
{
	u32 t;

	for (t = 0; t < 2000; t++) {
		if (cam_status() & ST_CMD_READY)
			return 0;
		usleep(1000);
	}
	return -1;
}

/* ghi thanh ghi lenh gpio kenh 1 va giu ban sao */
static void cam_wr_cmd(u32 v)
{
	cam_cmd = v;
	Xil_Out32(CAM_BASE + GPIO_DATA1, cam_cmd);
}

/* tao xung mot bit lenh (rtl bat canh len) */
static void cam_pulse(int b)
{
	cam_wr_cmd(cam_cmd & ~(1U << b));
	cam_wr_cmd(cam_cmd | (1U << b));
	cam_wr_cmd(cam_cmd & ~(1U << b));
}

/* bat tat bit stream trong thanh ghi lenh, cho cam_ctrl xu ly xong */
int cam_stream(int on)
{
	cam_wr_cmd(on ? (cam_cmd | (1U << B_STREAM)) : (cam_cmd & ~(1U << B_STREAM)));
	usleep(1000);
	return cam_wait_ready();
}

/* ghi 1 byte vao thanh ghi cam bien qua lenh reg_wr cua cam_ctrl */
int cam_write_reg(u16 addr, u8 val)
{
	if (cam_wait_ready() != 0)
		return -1;
	cam_wr_cmd((cam_cmd & 0xEFU) | ((u32)addr << 16) | ((u32)val << 8));
	cam_pulse(B_REGWR_V);
	if (cam_wait_ready() != 0)
		return -1;
	return ((cam_status() >> 8) & 0xF) == 6 ? -1 : 0;
}

/* ghi thanh ghi 16 bit (byte cao truoc) */
static int cam_write_reg16(u16 addr, u16 val)
{
	return cam_write_reg(addr, val >> 8) | cam_write_reg(addr + 1, val & 0xFF);
}

/* dat line_length cho cam bien chay 30 khung/giay nhu ban python */
int cam_set_30fps(void)
{
	return cam_write_reg16(0x0342, LINE_LENGTH);
}

/* dat thoi gian phoi sang theo so dong, giu nhom thanh ghi khi ghi */
int cam_set_exposure(u32 lines)
{
	int r;

	lines = lines < 20 ? 20 : (lines > 1148 ? 1148 : lines);
	r = cam_write_reg(0x0104, 1) | cam_write_reg16(0x0202, lines) | cam_write_reg(0x0104, 0);
	if (r == 0)
		cam_exp = lines;
	return r;
}

/* dat analog gain 0..960 */
int cam_set_gain(u32 again)
{
	int r;

	again = again > 960 ? 960 : again;
	r = cam_write_reg(0x0104, 1) | cam_write_reg16(0x0204, again) | cam_write_reg(0x0104, 0);
	if (r == 0)
		cam_gain = again;
	return r;
}

/* dat digital gain kenh r va b (0x100 = 1 lan), kenh g giu 1 lan */
int cam_set_wb(u32 r_x256, u32 b_x256)
{
	int r;

	r_x256 = r_x256 < 0x100 ? 0x100 : (r_x256 > 0xFFF ? 0xFFF : r_x256);
	b_x256 = b_x256 < 0x100 ? 0x100 : (b_x256 > 0xFFF ? 0xFFF : b_x256);
	r = cam_write_reg(0x0104, 1) | cam_write_reg(0x3FF9, 0);
	r |= cam_write_reg16(0x020E, 0x100) | cam_write_reg16(0x0210, r_x256);
	r |= cam_write_reg16(0x0212, b_x256) | cam_write_reg16(0x0214, 0x100);
	r |= cam_write_reg(0x0104, 0);
	if (r == 0) {
		cam_wb_r = r_x256;
		cam_wb_b = b_x256;
	}
	return r;
}

/* dat vi tri lens ak7375 0..4095 qua lenh focus cua cam_ctrl */
int cam_set_focus(u32 pos)
{
	if (cam_wait_ready() != 0)
		return -1;
	pos &= 0xFFF;
	cam_wr_cmd((cam_cmd & 0xEFU) | (pos << 16));
	cam_pulse(B_FOCUS_V);
	if (cam_wait_ready() != 0)
		return -1;
	cam_focus = pos;
	return 0;
}

/* ghi dia chi bo dem khung 64 bit cho frmbuf_wr */
static void fb_set_addr(UINTPTR buf)
{
	Xil_Out32(FB_BASE + FB_ADDR_LO, (u32)(buf & 0xFFFFFFFFU));
	Xil_Out32(FB_BASE + FB_ADDR_HI, (u32)((u64)buf >> 32));
}

/* dia chi bo dem thu i trong vong xoay */
static UINTPTR vid_addr(int i)
{
	return VID_BUF0 + (UINTPTR)i * VID_STEP;
}

/* tim bo dem frmbuf khong ghi, khong phai khung moi nhat va hdmi khong giu; het thi tra -1 */
static int vid_free(void)
{
	int i;

	for (i = 0; i < VID_NBUF; i++)
		if (i != vid_wr && i != vid_last && !hdmi_busy(vid_addr(i)))
			return i;
	return -1;
}

/* goi trong vong lap chinh: frmbuf xong mot khung thi dua khung do len hdmi va hen bo dem trong cho khung sau nua */
void vid_poll(void)
{
	int f;

	if (!vid_on || !(Xil_In32(FB_BASE + FB_ISR) & 0x1))
		return;
	Xil_Out32(FB_BASE + FB_ISR, 0x1);
	vid_last = vid_wr;
	vid_wr = vid_nx;
	vid_frames++;
	hdmi_show(vid_addr(vid_last));
	if (vid_frames == 1)
		xil_printf("[vid] khung camera dau tien 0x%08x -> hdmi\r\n", (u32)vid_addr(vid_last));
	f = vid_free();
	if (f < 0) {
		vid_nofree++;
		return;
	}
	vid_nx = f;
	fb_set_addr(vid_addr(f));
}

/* cho frmbuf xong mot khung moi (toi da timeout_ms) roi tra dia chi khung moi nhat, khung nay khong bi ghi de cho toi lan vid_poll sau */
UINTPTR cam_grab(u32 timeout_ms)
{
	u32 n = vid_frames, t;

	for (t = 0; t < timeout_ms * 10 && vid_frames == n; t++) {
		vid_poll();
		if (vid_frames == n)
			usleep(100);
	}
	return vid_addr(vid_last);
}

/* cau hinh csi-2 rx, demosaic, frmbuf_wr (khung dau vao bo dem 0, khung sau vao bo dem 1) roi bat stream, dung thu tu nhu ban python */
void video_start(void)
{
	Xil_Out32(CSI_BASE + CSI_CCR, 0x2);
	usleep(1000);
	Xil_Out32(CSI_BASE + CSI_CCR, 0x1);
	Xil_Out32(CSI_BASE + CSI_HS_SETTLE0, HS_SETTLE_NS);
	Xil_Out32(CSI_BASE + CSI_HS_SETTLE1, HS_SETTLE_NS);

	Xil_Out32(DEM_BASE + DEM_WIDTH, CAM_W);
	Xil_Out32(DEM_BASE + DEM_HEIGHT, CAM_H);
	Xil_Out32(DEM_BASE + DEM_BAYER, BAYER_RGGB);
	Xil_Out32(DEM_BASE + AP_CTRL, AP_START_AUTO);

	Xil_Out32(FB_BASE + FB_WIDTH, CAM_W);
	Xil_Out32(FB_BASE + FB_HEIGHT, CAM_H);
	Xil_Out32(FB_BASE + FB_STRIDE_REG, FB_STRIDE);
	Xil_Out32(FB_BASE + FB_FORMAT, FMT_BGR8);
	vid_wr = 0;
	vid_nx = 1;
	vid_last = VID_NBUF - 1;
	fb_set_addr(vid_addr(vid_wr));
	Xil_Out32(FB_BASE + FB_IER, 0x1);
	Xil_Out32(FB_BASE + FB_ISR, 0x3);
	Xil_Out32(FB_BASE + AP_CTRL, AP_START_AUTO);
	fb_set_addr(vid_addr(vid_nx));
	vid_on = 1;

	xil_printf("[cam] stream %s\r\n", cam_stream(1) == 0 ? "ok" : "loi (cmd_ready khong ve)");
}

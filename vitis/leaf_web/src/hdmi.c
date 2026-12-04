#include <string.h>
#include "xil_cache.h"
#include "xil_mmu.h"
#include "xil_io.h"
#include "xil_assert.h"
#include "xil_exception.h"
#include "xpseudo_asm.h"
#include "bspconfig.h"
#include "xil_printf.h"
#include "sleep.h"
#include "xparameters.h"
#include "xinterrupt_wrap.h"
#include "xdppsu.h"
#include "xavbuf.h"
#include "xavbuf_clk.h"
#include "xdpdma.h"
#include "xiltimer.h"
#include "cam.h"
#include "hdmi.h"

#define DP_LINE_SIZE   (CAM_W * 3)
#define DP_DESC_ADDR   (HDMI_DMA_ADDR + 0x10000)
#define DP_DESC_STEP   0x100
#define DP_ISR_ERR     0x07FFF000U
#define SINK_MS        1000

static XDpPsu dp;
static XAVBuf avbuf;
static XDpDma *dpdma;
static XDpDma_FrameBuffer fbuf;
static volatile int hpd_event, hpd_pulse, vsync_cnt, flip_cnt, pend;
static volatile u32 isr_acc;
static volatile int live, err_cnt;
static volatile UINTPTR shown_cur, shown_old;
static int di, started;
static UINTPTR show_addr;
static int inited;

int hdmi_conn, hdmi_ok, hdmi_lanes, hdmi_rate;
int hdmi_sink = -1;
static XTime sink_t;

/* assert cua driver that bai: in ten file va dong (sau do driver tu dung) */
static void assert_cb(const char8 *file, s32 line)
{
	xil_printf("[assert] %s:%d\r\n", file, (int)line);
}

/* exception dong bo (data abort, lenh sai): in dia chi lenh, ma loi, dia chi du lieu roi dung han */
static void sync_exc(void *data)
{
	u64 elr = mfelrel3(), esr = mfesrel3(), far = mffarel3();

	(void)data;
	xil_printf("[exc] ELR 0x%08x%08x ESR 0x%08x FAR 0x%08x%08x\r\n",
		   (u32)(elr >> 32), (u32)elr, (u32)esr, (u32)(far >> 32), (u32)far);
	while (1)
		;
}

/* gan bay assert va exception de loi im lang cung hien ra uart */
void hdmi_debug_hooks(void)
{
	Xil_AssertSetCallback(assert_cb);
	Xil_ExceptionRegisterHandler(XIL_EXCEPTION_ID_SYNC_INT, (Xil_ExceptionHandler)sync_exc, NULL);
}

/* ngat hpd cam/rut man hinh: chi danh dau, viec train link lam o vong lap chinh */
static void hpd_cb(void *ref)
{
	(void)ref;
	hpd_event = 1;
}

/* xung hpd ngan (dau thu bao trang thai link doi): danh dau de kiem lai link */
static void hpd_pulse_cb(void *ref)
{
	(void)ref;
	hpd_pulse = 1;
}

/* viet descriptor moi (luan phien 2 cai, moi cai canh 256 byte) cho khung fbuf, nap vao kenh 3; lan dau bat kenh + trigger, sau do retrigger */
static void dp_flip(void)
{
	UINTPTR m = dpdma->Config.BaseAddr;
	XDpDma_Descriptor *d = (XDpDma_Descriptor *)(DP_DESC_ADDR + di * DP_DESC_STEP);
	u64 a = (UINTPTR)d;
	u32 c;

	di ^= 1;
	XDpDma_InitVideoDescriptor(d, &fbuf);
	dsb();
	Xil_Out32(m + XDPDMA_CH3_DSCR_STRT_ADDRE, UPPER_32_BITS(a));
	Xil_Out32(m + XDPDMA_CH3_DSCR_STRT_ADDR, LOWER_32_BITS(a));
	c = Xil_In32(m + XDPDMA_CH3_CNTL);
	Xil_Out32(m + XDPDMA_CH3_CNTL, (c & ~XDPDMA_CH_CNTL_PAUSE_MASK) | XDPDMA_CH_CNTL_EN_MASK);
	Xil_Out32(m + XDPDMA_GBL, started ? XDPDMA_GBL_RTRG_CH3_MASK : XDPDMA_GBL_TRG_CH3_MASK);
	started = 1;
	shown_old = shown_cur;
	shown_cur = fbuf.Address;
	flip_cnt++;
}

/* dung kenh 3: pause, cho het giao dich dang do, tat en va pause; lan bat sau phai trigger lai tu dau */
static void dp_ch3_stop(void)
{
	UINTPTR m = dpdma->Config.BaseAddr;
	u32 c = Xil_In32(m + XDPDMA_CH3_CNTL);
	int i;

	Xil_Out32(m + XDPDMA_CH3_CNTL, c | XDPDMA_CH_CNTL_PAUSE_MASK);
	for (i = 0; i < 10000 && (Xil_In32(m + XDPDMA_CH3_STATUS) & XDPDMA_CH_STATUS_OTRAN_CNT_MASK); i++)
		;
	Xil_Out32(m + XDPDMA_CH3_CNTL, c & ~(XDPDMA_CH_CNTL_EN_MASK | XDPDMA_CH_CNTL_PAUSE_MASK));
	started = 0;
}

/* ngat dpdma: xoa co, gom bit isr; loi kenh 3 thi dung va trigger lai o vsync sau; co khung cho thi doi khung tai vsync, khong thi nha khung cu (dpdma da thoi doc) */
static void dpdma_isr(void *ref)
{
	UINTPTR m = ((XDpDma *)ref)->Config.BaseAddr;
	u32 isr = Xil_In32(m + XDPDMA_ISR);

	Xil_Out32(m + XDPDMA_ISR, isr);
	isr_acc |= isr;
	if (isr & (XDPDMA_ISR_DSCR_ERR3_MASK | XDPDMA_ISR_DATA_AXI_ERR3_MASK)) {
		err_cnt++;
		dp_ch3_stop();
		pend = live;
		return;
	}
	if (!(isr & XDPDMA_ISR_VSYNC_INT_MASK) || !live)
		return;
	vsync_cnt++;
	if (pend) {
		pend = 0;
		dp_flip();
	} else {
		shown_old = 0;
	}
}

/* khung fb con bi hdmi giu khong: dang cho doi, vua doi (hieu luc tu vsync sau) hoac dpdma dang doc */
int hdmi_busy(UINTPTR fb)
{
	return (pend && fbuf.Address == fb) || shown_cur == fb || shown_old == fb;
}

/* khoi tao dp tx, avbuf (lop graphics bgr888 24 bit giong khung frmbuf_wr, alpha toan cuc 255), dpdma, xung dieu tu ps */
static int dp_subsys_init(void)
{
	XDpPsu_Config *dcfg = XDpPsu_LookupConfig(XPAR_XDPPSU_0_BASEADDR);
	XDpDma_Config *mcfg = XDpDma_LookupConfig(XPAR_XDPDMA_0_BASEADDR);

	if (dcfg == NULL || mcfg == NULL)
		return -1;
	Xil_SetTlbAttributes(HDMI_DMA_ADDR, NORM_NONCACHE);
	dpdma = (XDpDma *)HDMI_DMA_ADDR;
	memset(dpdma, 0, sizeof(*dpdma));
	memset((void *)DP_DESC_ADDR, 0, 2 * DP_DESC_STEP);
	XDpPsu_CfgInitialize(&dp, dcfg, dcfg->BaseAddr);
	XAVBuf_CfgInitialize(&avbuf, dp.Config.BaseAddr);
	XDpDma_CfgInitialize(dpdma, mcfg);
	xil_printf("[hdmi] cfg xong, khoi tao dp tx (phy)\r\n");
	if (XDpPsu_InitializeTx(&dp) != XST_SUCCESS)
		return -2;
	xil_printf("[hdmi] dp tx san sang, dat dinh dang\r\n");
	if (XDpDma_SetGraphicsFormat(dpdma, BGR888) != XST_SUCCESS)
		return -3;
	if (XAVBuf_SetInputNonLiveGraphicsFormat(&avbuf, BGR888) != XST_SUCCESS)
		return -4;
	XDpDma_SetQOS(dpdma, 11);
	XAVBuf_EnableGraphicsBuffers(&avbuf, 1);
	XAVBuf_SetOutputVideoFormat(&avbuf, RGB_8BPC);
	XAVBuf_InputVideoSelect(&avbuf, XAVBUF_VIDSTREAM1_NONE, XAVBUF_VIDSTREAM2_NONLIVE_GFX);
	XAVBuf_ConfigureGraphicsPipeline(&avbuf);
	XAVBuf_ConfigureOutputVideo(&avbuf);
	XAVBuf_SetBlenderAlpha(&avbuf, 255, 1);
	XDpPsu_CfgMsaEnSynchClkMode(&dp, 0);
	XAVBuf_SetAudioVideoClkSrc(&avbuf, XAVBUF_PS_CLK, XAVBUF_PS_CLK);
	XAVBuf_SoftReset(&avbuf);
	return 0;
}

/* doc kha nang cua dau thu, chon so lane va toc do toi da, train link */
static int dp_train(void)
{
	XDpPsu_LinkConfig *lc = &dp.LinkConfig;
	u8 one = 1;

	XDpPsu_AuxWrite(&dp, XDPPSU_DPCD_SET_POWER_DP_PWR_VOLTAGE, 1, &one);
	XDpPsu_AuxWrite(&dp, XDPPSU_DPCD_SET_POWER_DP_PWR_VOLTAGE, 1, &one);
	if (XDpPsu_GetRxCapabilities(&dp) != XST_SUCCESS)
		return -1;
	XDpPsu_SetEnhancedFrameMode(&dp, lc->SupportEnhancedFramingMode ? 1 : 0);
	XDpPsu_SetLaneCount(&dp, lc->MaxLaneCount);
	XDpPsu_SetLinkRate(&dp, lc->MaxLinkRate);
	XDpPsu_SetDownspread(&dp, lc->SupportDownspreadControl);
	hdmi_lanes = lc->LaneCount;
	hdmi_rate = lc->LinkRate;
	return XDpPsu_EstablishLink(&dp) == XST_SUCCESS ? 0 : -2;
}

/* dat che do 1920x1080 60 hz rgb 8 bit, xung diem anh, msa, bat main link */
static void dp_video_on(void)
{
	XDpPsu_SetColorEncode(&dp, XDPPSU_CENC_RGB);
	XDpPsu_CfgMsaSetBpc(&dp, XVIDC_BPC_8);
	XDpPsu_CfgMsaUseStandardVideoMode(&dp, XVIDC_VM_1920x1080_60_P);
	XAVBuf_SetPixelClock(dp.MsaConfig.PixelClockHz);
	XDpPsu_WriteReg(dp.Config.BaseAddr, XDPPSU_SOFT_RESET, 0x1);
	usleep(10);
	XDpPsu_WriteReg(dp.Config.BaseAddr, XDPPSU_SOFT_RESET, 0x0);
	XDpPsu_SetMsaValues(&dp);
	XDpPsu_WriteReg(dp.Config.BaseAddr, 0xB124, 0x3);
	usleep(10);
	XDpPsu_WriteReg(dp.Config.BaseAddr, 0xB124, 0x0);
	XDpPsu_EnableMainLink(&dp, 1);
}

/* in mot dong trang thai: so vsync trong 0.1 s, so lan doi khung, cntl kenh 3, bit loi isr da gom, so lan tu phuc hoi */
static void dp_diag(void)
{
	UINTPTR m = dpdma->Config.BaseAddr;

	vsync_cnt = 0;
	usleep(100000);
	xil_printf("[hdmi] vsync %d / 0.1 s, doi khung %d, ch3 cntl 0x%08x, loi isr 0x%08x, tu phuc hoi %d lan\r\n",
		   vsync_cnt, flip_cnt, Xil_In32(m + XDPDMA_CH3_CNTL), isr_acc & DP_ISR_ERR, err_cnt);
}

/* dung kenh 3, kiem ket noi, train link (thu 2 lan), bat video roi trigger lai kenh 3 tu dau voi anh dang chon */
static void dp_bringup(void)
{
	int i, r = -1;

	hdmi_ok = 0;
	live = 0;
	pend = 0;
	dp_ch3_stop();
	XDpPsu_EnableMainLink(&dp, 0);
	hdmi_conn = XDpPsu_IsConnected(&dp) ? 1 : 0;
	if (!hdmi_conn) {
		xil_printf("[hdmi] chua cam man hinh\r\n");
		return;
	}
	for (i = 0; i < 2 && r != 0; i++) {
		usleep(100000);
		r = dp_train();
	}
	if (r != 0) {
		xil_printf("[hdmi] train link loi %d\r\n", r);
		return;
	}
	dp_video_on();
	live = 1;
	if (show_addr)
		hdmi_show(show_addr);
	hdmi_ok = XDpPsu_CheckLinkStatus(&dp, dp.LinkConfig.LaneCount) == XST_SUCCESS;
	xil_printf("[hdmi] link %d lane, toc do %d (x 0.27 Gbps), 1920x1080@60 -> %s\r\n",
		   hdmi_lanes, hdmi_rate, hdmi_ok ? "ok" : "link chua on");
	dp_diag();
}

/* khoi tao toan bo duong dp, ngat hpd va vsync dpdma, bat hinh neu da cam man hinh */
int hdmi_init(void)
{
	int r = dp_subsys_init();

	if (r != 0) {
		xil_printf("[hdmi] khoi tao dp loi %d\r\n", r);
		return r;
	}
	xil_printf("[hdmi] dp tx, avbuf, dpdma da khoi tao\r\n");
	XDpPsu_WriteReg(dp.Config.BaseAddr, XDPPSU_INTR_DIS, 0xFFFFFFFF);
	XDpPsu_WriteReg(dp.Config.BaseAddr, XDPPSU_INTR_MASK, 0xFFFFFFFF);
	XDpPsu_SetHpdEventHandler(&dp, hpd_cb, &dp);
	XDpPsu_SetHpdPulseHandler(&dp, hpd_pulse_cb, &dp);
	XSetupInterruptSystem(&dp, &XDpPsu_HpdInterruptHandler, dp.Config.IntrId,
			      dp.Config.IntrParent, XINTERRUPT_DEFAULT_PRIORITY);
	XDpPsu_WriteReg(dp.Config.BaseAddr, XDPPSU_INTR_EN, XDPPSU_INTR_HPD_EVENT_MASK);
	Xil_Out32(dpdma->Config.BaseAddr + XDPDMA_CH3_CNTL,
		  Xil_In32(dpdma->Config.BaseAddr + XDPDMA_CH3_CNTL) & ~(XDPDMA_CH_CNTL_EN_MASK | XDPDMA_CH_CNTL_PAUSE_MASK));
	Xil_Out32(dpdma->Config.BaseAddr + XDPDMA_ISR, 0xFFFFFFFF);
	XSetupInterruptSystem(dpdma, &dpdma_isr, dpdma->Config.IntrId,
			      dpdma->Config.IntrParent, XINTERRUPT_DEFAULT_PRIORITY);
	XDpDma_InterruptEnable(dpdma, XDPDMA_IEN_VSYNC_INT_MASK);
	xil_printf("[hdmi] da bat ngat hpd va vsync\r\n");
	inited = 1;
	dp_bringup();
	return 0;
}

/* moi giay doc dpcd sink_count (0x200) qua aux: bo chuyen dp->hdmi tren kv260 luon giu hpd, chi so nay cho biet co man hinh hdmi; vua cam lai thi train lai link */
static void sink_poll(void)
{
	XTime now;
	u8 v = 0;
	int s;

	XTime_GetTime(&now);
	if (!inited || now < sink_t)
		return;
	sink_t = now + COUNTS_PER_SECOND / 1000 * SINK_MS;
	if (!hdmi_conn)
		s = 0;
	else if (XDpPsu_AuxRead(&dp, 0x200, 1, &v) != XST_SUCCESS)
		s = -1;
	else
		s = (v & 0x3F) | ((v & 0x80) >> 1);
	if (s != hdmi_sink)
		xil_printf("[hdmi] sink_count %d (dpcd 0x200 = 0x%02x)\r\n", s, v);
	if (hdmi_sink == 0 && s > 0) {
		hdmi_sink = s;
		dp_bringup();
		return;
	}
	hdmi_sink = s;
}

/* goi trong vong lap chinh: cam / rut man hinh thi bat lai hinh, xung hpd chi train lai khi link hong, moi giay kiem man hinh hdmi */
void hdmi_poll(void)
{
	sink_poll();
	if (hpd_event) {
		hpd_event = 0;
		hpd_pulse = 0;
		dp_bringup();
	} else if (hpd_pulse) {
		hpd_pulse = 0;
		if (!hdmi_ok || XDpPsu_CheckLinkStatus(&dp, dp.LinkConfig.LaneCount) != XST_SUCCESS) {
			xil_printf("[hdmi] xung hpd, link hong -> train lai\r\n");
			dp_bringup();
		}
	}
}

/* cho dpdma doc khung bgr8 1920x1080 stride 5888 tai fb, doi o vsync ke tiep (chua khoi tao thi chi nho dia chi) */
void hdmi_show(UINTPTR fb)
{
	show_addr = fb;
	if (!inited)
		return;
	pend = 0;
	fbuf.Address = fb;
	fbuf.Stride = FB_STRIDE;
	fbuf.LineSize = DP_LINE_SIZE;
	fbuf.Size = DP_LINE_SIZE * CAM_H;
	dsb();
	pend = 1;
}

/* ve 8 soc mau (byte 0 = b, 1 = g, 2 = r) va o caro trang den o goc, flush ra ddr */
void hdmi_test_pattern(UINTPTR fb)
{
	static const u8 bars[8][3] = {
		{ 255, 255, 255 }, { 0, 255, 255 }, { 255, 255, 0 }, { 0, 255, 0 },
		{ 255, 0, 255 }, { 0, 0, 255 }, { 255, 0, 0 }, { 0, 0, 0 }
	};
	u8 *p = (u8 *)fb;
	u32 x, y;

	xil_printf("[hdmi] ve hinh kiem tra tai 0x%08x\r\n", (u32)fb);

	for (y = 0; y < CAM_H; y++)
		for (x = 0; x < CAM_W; x++) {
			u8 *q = p + y * FB_STRIDE + 3 * x;
			const u8 *c = bars[x / (CAM_W / 8)];

			if (y < 120 && x < 160) {
				u8 v = ((x / 20) + (y / 20)) & 1 ? 255 : 0;

				q[0] = q[1] = q[2] = v;
			} else {
				q[0] = c[0];
				q[1] = c[1];
				q[2] = c[2];
			}
		}
	Xil_DCacheFlushRange((INTPTR)fb, FB_STRIDE * CAM_H);
	xil_printf("[hdmi] ve xong\r\n");
}

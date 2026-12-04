#include <stdio.h>

#include "xparameters.h"
#include "xil_printf.h"
#include "xil_cache.h"

#include "netif/xadapter.h"
#include "platform.h"
#include "platform_config.h"
#include "cam.h"
#include "stream.h"
#include "cnn.h"
#include "auto.h"
#include "hdmi.h"
#include "track.h"

#include "lwip/init.h"
#include "lwip/tcp.h"
#include "lwip/apps/httpd.h"
#if LWIP_DHCP == 1
#include "lwip/dhcp.h"
#endif

void tcp_fasttmr(void);
void tcp_slowtmr(void);

#if LWIP_DHCP == 1
extern volatile int dhcp_timoutcntr;
#endif

extern volatile int TcpFastTmrFlag;
extern volatile int TcpSlowTmrFlag;

static struct netif server_netif;
struct netif *echo_netif;

/* in dia chi ip ra uart */
static void print_ip(const char *msg, const ip_addr_t *ip)
{
	xil_printf("%s%d.%d.%d.%d\r\n", msg, ip4_addr1(ip), ip4_addr2(ip),
		   ip4_addr3(ip), ip4_addr4(ip));
}

/* khoi tao lwip, lay ip bang dhcp, chay httpd cong 80 */
int main(void)
{
	ip_addr_t ipaddr, netmask, gw;

	unsigned char mac_ethernet_address[] = { 0x00, 0x0a, 0x35, 0x00, 0x01, 0x02 };

	echo_netif = &server_netif;

	init_platform();
	hdmi_debug_hooks();

	xil_printf("\r\n=== lwIP Web Server Demo ===\r\n");

	if (cam_wait_init(3000) == 0) {
		int r_fps = cam_set_30fps();
		int r_exp = cam_set_exposure(CAM_EXP0);
		int r_gain = cam_set_gain(CAM_GAIN0);
		int r_wb = cam_set_wb(CAM_WB_R0, CAM_WB_B0);
		int r_focus = cam_set_focus(CAM_FOCUS0);

		xil_printf("[cam] 30fps %d exp %d gain %d wb %d focus %d (0 = ok)\r\n",
			   r_fps, r_exp, r_gain, r_wb, r_focus);
		video_start();
		cnn_load_blob();
		leaf_pp_cfg(ROI_K);
		overlay_cfg();
	} else {
		xil_printf("[cam] khoi tao camera loi, bo qua video\r\n");
	}
	hdmi_test_pattern(HDMI_TEST_ADDR);
	hdmi_show(HDMI_TEST_ADDR);
	hdmi_init();

#if LWIP_DHCP == 1
	ipaddr.addr = 0;
	netmask.addr = 0;
	gw.addr = 0;
#else
	IP4_ADDR(&ipaddr,  192, 168,   1,  7);
	IP4_ADDR(&netmask, 255, 255, 255,  0);
	IP4_ADDR(&gw,      192, 168,   1,  1);
#endif

	lwip_init();

	if (!xemac_add(echo_netif, &ipaddr, &netmask, &gw,
		       mac_ethernet_address, PLATFORM_EMAC_BASEADDR)) {
		xil_printf("Error adding N/W interface\r\n");
		return -1;
	}

	netif_set_default(echo_netif);

#ifndef SDT
	platform_enable_interrupts();
#endif

	netif_set_up(echo_netif);

#if LWIP_DHCP == 1
	xil_printf("Waiting for DHCP...\r\n");
	dhcp_start(echo_netif);
	dhcp_timoutcntr = 240;

	while ((echo_netif->ip_addr.addr == 0) && (dhcp_timoutcntr > 0)) {
		xemacif_input(echo_netif);
	}

	if (echo_netif->ip_addr.addr == 0) {
		xil_printf("DHCP timeout -> using static IP 192.168.1.7\r\n");
		dhcp_stop(echo_netif);
		IP4_ADDR(&ipaddr,  192, 168,   1,  7);
		IP4_ADDR(&netmask, 255, 255, 255,  0);
		IP4_ADDR(&gw,      192, 168,   1,  1);
		netif_set_addr(echo_netif, &ipaddr, &netmask, &gw);
	}
#endif

	print_ip("Board IP: ", &echo_netif->ip_addr);
	print_ip("Netmask : ", &echo_netif->netmask);
	print_ip("Gateway : ", &echo_netif->gw);

	httpd_init();
	stream_init();
	web_init();
	xil_printf("Web server started -> open http://");
	xil_printf("%d.%d.%d.%d/ in a browser\r\n",
		   ip4_addr1(&echo_netif->ip_addr), ip4_addr2(&echo_netif->ip_addr),
		   ip4_addr3(&echo_netif->ip_addr), ip4_addr4(&echo_netif->ip_addr));

	while (1) {
		if (TcpFastTmrFlag) {
			tcp_fasttmr();
			TcpFastTmrFlag = 0;
		}
		if (TcpSlowTmrFlag) {
			tcp_slowtmr();
			TcpSlowTmrFlag = 0;
		}
		xemacif_input(echo_netif);
		vid_poll();
		stream_poll();
		auto_poll();
		track_poll();
		hdmi_poll();
	}

	cleanup_platform();
	return 0;
}

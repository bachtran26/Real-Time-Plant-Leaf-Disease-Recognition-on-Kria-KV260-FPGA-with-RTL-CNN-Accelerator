#ifndef HDMI_H_INCLUDED
#define HDMI_H_INCLUDED

#include "xil_types.h"

#define HDMI_TEST_ADDR  0x41800000UL
#define HDMI_DMA_ADDR   0x42000000UL

extern int hdmi_conn, hdmi_ok, hdmi_lanes, hdmi_rate, hdmi_sink;

void hdmi_debug_hooks(void);
int hdmi_init(void);
void hdmi_poll(void);
void hdmi_show(UINTPTR fb);
int hdmi_busy(UINTPTR fb);
void hdmi_test_pattern(UINTPTR fb);

#endif

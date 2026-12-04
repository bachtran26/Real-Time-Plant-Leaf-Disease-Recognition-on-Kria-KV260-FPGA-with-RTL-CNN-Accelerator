#ifndef CAM_H_INCLUDED
#define CAM_H_INCLUDED

#include "xil_types.h"

#define CAM_BASE     0xA0100000U
#define CSI_BASE     0xA0110000U
#define DEM_BASE     0xA0120000U
#define FB_BASE      0xA0130000U

#define CAM_W        1920
#define CAM_H        1080
#define FB_STRIDE    5888
#define VID_BUF0     0x43000000UL
#define VID_STEP     0x00800000UL
#define VID_NBUF     6

#define LINE_LENGTH  12054
#define CAM_EXP0     1100
#define CAM_GAIN0    720
#define CAM_WB_R0    625
#define CAM_WB_B0    417
#define CAM_FOCUS0   1800

extern u32 cam_exp, cam_gain, cam_focus, cam_wb_r, cam_wb_b;
extern u32 vid_frames, vid_nofree;

u32 cam_status(void);
int cam_write_reg(u16 addr, u8 val);
int cam_set_30fps(void);
int cam_set_exposure(u32 lines);
int cam_set_gain(u32 again);
int cam_set_wb(u32 r_x256, u32 b_x256);
int cam_set_focus(u32 pos);
int cam_wait_init(u32 timeout_ms);
int cam_stream(int on);
void video_start(void);
void vid_poll(void);
UINTPTR cam_grab(u32 timeout_ms);

#endif

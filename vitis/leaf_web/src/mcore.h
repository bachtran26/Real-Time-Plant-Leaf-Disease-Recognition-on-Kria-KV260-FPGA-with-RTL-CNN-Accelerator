#ifndef MCORE_H_INCLUDED
#define MCORE_H_INCLUDED

#include "xil_types.h"

#define MC_W         1280
#define MC_H         720
#define MC_NW        3
#define MC_ROOM      128
#define MC_JPG_MAX   (512 * 1024)
#define MC_STACK     0x10000

extern int mc_alive;
extern u32 mc_us, mc_bytes, mc_jobs;

void frame_shrink(const u8 *fb, u8 *dst);
void mcore_start(void);
int mc_submit(UINTPTR src, u32 seq);
int mc_find(u32 seq);
int mc_done(int k);
u8 *mc_jpeg(int k, int *len);
void mc_release(int k);
void mc_drop(void);
u32 mc_min_seq(u32 none);

#endif

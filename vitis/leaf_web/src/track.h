#ifndef TRACK_H_INCLUDED
#define TRACK_H_INCLUDED

#include "xil_types.h"

#define TRACK_W      160
#define TRACK_H      90

extern int track_leaf;
extern u32 track_x, track_y, track_w, track_h;

int leaf_find(const u8 *fb, u32 stride, u32 *bx, u32 *by, u32 *bw, u32 *bh);
void track_poll(void);

#endif

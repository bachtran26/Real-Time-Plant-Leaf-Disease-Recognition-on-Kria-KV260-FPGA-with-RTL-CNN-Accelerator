#ifndef STREAM_H_INCLUDED
#define STREAM_H_INCLUDED

#include "xil_types.h"

#define STREAM_PORT  8080

extern u32 stream_frames;

int snap_jpeg(u8 *out, int max);
void stream_init(void);
void stream_poll(void);
int stream_clients(void);
void web_init(void);

#endif

#ifndef AUTO_H_INCLUDED
#define AUTO_H_INCLUDED

#include "xil_types.h"

extern int auto_state;
extern u32 auto_mean_g, auto_sharp_x100;

void auto_start(void);
void auto_poll(void);
const char *auto_state_text(void);

#endif

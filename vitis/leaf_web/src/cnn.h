#ifndef CNN_H_INCLUDED
#define CNN_H_INCLUDED

#include "xil_types.h"

#define CNN_BASE      0xA0000000U
#define LEAFPP_BASE   0xA0140000U
#define OVL_BASE      0xA0150000U

#define CNN_NCLASS    15
#define ROI_K         9

struct cnn_res {
	u32 runs;
	int cls;
	int conf_x1000;
	int logits[CNN_NCLASS];
};

extern const char *cnn_names[CNN_NCLASS];
extern u32 cnn_load_rc, cnn_load_cycles, cnn_load_us;
extern u32 roi_x0, roi_y0, roi_size;
extern int ovl_on;

int cnn_load_blob(void);
void leaf_pp_cfg(u32 k);
void leaf_pp_set_k(u32 k);
void leaf_pp_set_roi(u32 x0, u32 y0, u32 k);
void overlay_cfg(void);
void overlay_show(int on);
void cnn_result(struct cnn_res *r);

#endif

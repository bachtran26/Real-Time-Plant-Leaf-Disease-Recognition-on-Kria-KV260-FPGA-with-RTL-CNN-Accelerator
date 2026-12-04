#ifndef JPEG_H_INCLUDED
#define JPEG_H_INCLUDED

int jpeg_encode(const unsigned char *bgr, int w, int h, int stride, int quality,
		unsigned char *out, int out_max, void (*hook)(void));

#endif

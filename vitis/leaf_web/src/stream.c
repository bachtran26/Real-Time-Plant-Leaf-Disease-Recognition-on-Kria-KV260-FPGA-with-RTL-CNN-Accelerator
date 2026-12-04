#include <stdio.h>
#include <string.h>

#include "lwip/tcp.h"
#include "cam.h"
#include "mcore.h"
#include "stream.h"

#define STREAM_JPG_MAX  MC_JPG_MAX
#define PART_ROOM       MC_ROOM
#define STREAM_ROOM     40000

static struct tcp_pcb *cli;
static int need_hdr;
static const u8 *s_ptr;
static int s_len, s_job = -1;
static u32 next_seq, send_seq, last_vf;
static u8 sbuf[PART_ROOM + STREAM_JPG_MAX + 2] __attribute__((aligned(64)));

u32 stream_frames;

/* bo khung dang gui do dang, tra viec cua loi phu (neu co) */
static void send_reset(void)
{
	s_len = 0;
	if (s_job >= 0)
		mc_release(s_job);
	s_job = -1;
}

/* dong ket noi client hien tai neu con */
static void cli_close(void)
{
	if (cli == NULL)
		return;
	tcp_arg(cli, NULL);
	tcp_recv(cli, NULL);
	tcp_err(cli, NULL);
	if (tcp_close(cli) != ERR_OK)
		tcp_abort(cli);
	cli = NULL;
	send_reset();
}

/* nhan du lieu tu trinh duyet: bo qua noi dung, client dong thi dong theo */
static err_t on_recv(void *arg, struct tcp_pcb *pcb, struct pbuf *p, err_t err)
{
	(void)arg;
	(void)err;
	if (p == NULL) {
		if (pcb == cli)
			cli_close();
		else
			tcp_close(pcb);
		return ERR_OK;
	}
	tcp_recved(pcb, p->tot_len);
	pbuf_free(p);
	return ERR_OK;
}

/* lwip bao ket noi loi (pcb da bi giai phong) */
static void on_err(void *arg, err_t err)
{
	(void)arg;
	(void)err;
	cli = NULL;
	send_reset();
}

/* chap nhan client moi, thay client cu (chi phuc vu mot luong) */
static err_t on_accept(void *arg, struct tcp_pcb *pcb, err_t err)
{
	(void)arg;
	if (err != ERR_OK || pcb == NULL)
		return ERR_VAL;
	cli_close();
	cli = pcb;
	tcp_recv(pcb, on_recv);
	tcp_err(pcb, on_err);
	tcp_nagle_disable(pcb);
	need_hdr = 1;
	send_reset();
	return ERR_OK;
}

/* danh thuc cac loi phu ma hoa jpeg, mo cong 8080 cho luong mjpeg */
void stream_init(void)
{
	struct tcp_pcb *pcb;

	mcore_start();
	pcb = tcp_new_ip_type(IPADDR_TYPE_ANY);
	if (pcb == NULL || tcp_bind(pcb, IP_ANY_TYPE, STREAM_PORT) != ERR_OK)
		return;
	pcb = tcp_listen(pcb);
	tcp_accept(pcb, on_accept);
}

/* so client dang xem luong (0 hoac 1) */
int stream_clients(void)
{
	return cli != NULL;
}

/* gui tiep phan con lai cua khung dang gui theo cho trong bo dem gui tcp, tra 1 khi da gui het */
static int send_part(void)
{
	int k = tcp_sndbuf(cli);

	k = k < s_len ? k : s_len;
	if (k <= 0 || tcp_write(cli, s_ptr, (u16_t)k, TCP_WRITE_FLAG_COPY) != ERR_OK)
		return 0;
	tcp_output(cli);
	s_ptr += k;
	s_len -= k;
	return s_len == 0;
}

/* them dau phan multipart truoc anh jpeg p (dai n, truoc p con PART_ROOM byte trong) va \r\n sau anh, dat lam khung dang gui */
static void send_set(u8 *p, int n)
{
	char part[PART_ROOM];
	int np = snprintf(part, sizeof(part),
		"--frame\r\nContent-Type: image/jpeg\r\nContent-Length: %d\r\n\r\n", n);

	memcpy(p - np, part, np);
	p[n] = '\r';
	p[n + 1] = '\n';
	s_ptr = p - np;
	s_len = np + n + 2;
}

/* luong mot loi (khi khong co loi phu): chup, ma hoa ngay tren loi 0 roi gui */
static void poll_single(void)
{
	int n;

	if (s_len == 0) {
		if (tcp_sndbuf(cli) < STREAM_ROOM)
			return;
		n = snap_jpeg(sbuf + PART_ROOM, STREAM_JPG_MAX);
		if (n <= 0 || cli == NULL)
			return;
		send_set(sbuf + PART_ROOM, n);
	}
	if (send_part())
		stream_frames++;
}

/* luong nhieu loi: co khung camera moi thi giao cho loi phu ranh, gui cac khung da ma hoa xong theo dung thu tu */
static void poll_multi(void)
{
	int k, n;
	u8 *p;

	if (vid_frames != last_vf && mc_submit(cam_grab(0), next_seq) >= 0) {
		last_vf = vid_frames;
		next_seq++;
	}
	if (s_len == 0) {
		k = mc_find(send_seq);
		if (k < 0) {
			if (send_seq != next_seq)
				send_seq++;
			return;
		}
		if (!mc_done(k))
			return;
		send_seq++;
		p = mc_jpeg(k, &n);
		if (n <= 0) {
			mc_release(k);
			return;
		}
		send_set(p, n);
		s_job = k;
	}
	if (send_part()) {
		mc_release(s_job);
		s_job = -1;
		stream_frames++;
	}
}

/* goi trong vong lap chinh: khong ai xem thi bo cac khung da ma hoa, co nguoi xem thi gui header roi chay luong nhieu loi (hoac mot loi neu loi phu khong chay) */
void stream_poll(void)
{
	static const char hdr[] =
		"HTTP/1.0 200 OK\r\nContent-Type: multipart/x-mixed-replace; boundary=frame\r\n"
		"Cache-Control: no-store\r\nConnection: close\r\n\r\n";

	if (cli == NULL) {
		send_reset();
		mc_drop();
		send_seq = mc_min_seq(next_seq);
		return;
	}
	if (need_hdr) {
		if (tcp_write(cli, hdr, sizeof(hdr) - 1, TCP_WRITE_FLAG_COPY) != ERR_OK)
			return;
		tcp_output(cli);
		need_hdr = 0;
	}
	if (mc_alive > 0)
		poll_multi();
	else
		poll_single();
}

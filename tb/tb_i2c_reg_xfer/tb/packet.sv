// Goi giao dich: yeu cau gui DUT, cau hinh slave gia (NACK, byte doc) va ket qua monitor quan sat duoc
class packet;
  int             id;
  rand bit [6:0]  dev;
  rand bit [2:0]  wr_len;
  rand bit [31:0] wr_data;
  rand bit [1:0]  rd_len;
  rand bit [7:0]  rd_bytes [2];
  int             nack_idx = -1;

  cmd_t           cmd_q [$];
  bit             rsp_nack_q [$];
  bit [7:0]       rsp_rdata_q [$];
  bit             done_err;
  bit [15:0]      rd_data;
  longint         t_acc;
  longint         t_done;

  constraint c_len { wr_len <= 3'd4; rd_len <= 2'd2; }

  function new();
  endfunction

  // Doi byte thanh chuoi: [S W 34] [W 05 P] [R A] [R N P] [P]
  static function string c2s(cmd_t c);
    string s;
    s = "[";
    if (c[12]) s = {s, "S "};
    if (c[11]) s = {s, "W ", $sformatf("%02h", c[7:0])};
    if (c[10]) begin
      if (c[8]) s = {s, "R N"};
      else      s = {s, "R A"};
    end
    if (c[9]) begin
      if (c[12:10] == 3'b000) s = {s, "P"};
      else                    s = {s, " P"};
    end
    return {s, "]"};
  endfunction

  // Ghep hang doi lenh thanh chuoi
  static function string q2s(cmd_t q [$]);
    string s;
    s = "";
    foreach (q[i]) s = {s, c2s(q[i])};
    return s;
  endfunction

  function string req2s();
    return $sformatf("dev=0x%02h wr_len=%0d wr_data=0x%08h rd_len=%0d", dev, wr_len, wr_data, rd_len);
  endfunction
endclass
class scoreboard;
  mailbox #(packet) m2s_mb;
  int    err_cnt;
  int    n_checked;
  packet hist [$];
  event  checked_ev;

  function new(mailbox #(packet) m2s_mb);
    this.m2s_mb = m2s_mb;
  endfunction

  // In ket qua cuoi cung
  function void err_report(int err_cnt);
    int total_err;
    total_err = this.err_cnt + err_cnt;

    $display("------------------------------------------------------");
    if (total_err == 0) begin
      $display("%0t [SCOREBOARD]: TEST PASSED (%0d transactions checked)", $time, n_checked);
    end else begin
      $display("%0t [SCOREBOARD]: TEST FAILED, number of error %0d", $time, total_err);
    end
    $display("------------------------------------------------------");
  endfunction

  // Slave co NACK lenh thu i khong
  function bit nk(packet p, int i);
    if (i < p.rsp_nack_q.size()) return p.rsp_nack_q[i];
    return 1'b0;
  endfunction

  // Byte slave tra ve cho lenh thu i
  function bit [7:0] rdat(packet p, int i);
    if (i < p.rsp_rdata_q.size()) return p.rsp_rdata_q[i];
    return 8'h00;
  endfunction

  // Mo hinh tham chieu cua i2c_reg_xfer
  function void predict(packet p, ref cmd_t q [$], output bit e_err, output bit [15:0] e_rd);
    int        i, wl;
    bit        last;
    bit [31:0] d;
    q.delete(); e_err = 1'b0; e_rd = '0; i = 0; d = p.wr_data;
    if (p.wr_len > 4) wl = 4;
    else              wl = p.wr_len;

    q.push_back(mk(1, 1, 0, 0, 0, {p.dev, 1'b0}));
    if (nk(p, i)) begin q.push_back(CMD_STOP); e_err = 1'b1; return; end

    for (int k = 0; k < wl; k++) begin
      i++;
      last = (k == wl - 1) && (p.rd_len == 0);
      q.push_back(mk(0, 1, 0, last, 0, d[31:24]));
      d = d << 8;
      if (nk(p, i)) begin
        e_err = 1'b1;
        if (!last) q.push_back(CMD_STOP);
        return;
      end
    end

    if (p.rd_len != 0) begin
      i++;
      q.push_back(mk(1, 1, 0, 0, 0, {p.dev, 1'b1}));
      if (nk(p, i)) begin q.push_back(CMD_STOP); e_err = 1'b1; return; end
      for (int k = 0; k < p.rd_len; k++) begin
        i++;
        q.push_back(mk(0, 0, 1, k == p.rd_len - 1, k == p.rd_len - 1, 8'h00));
        e_rd = {e_rd[7:0], rdat(p, i)};
      end
    end

    if (wl == 0 && p.rd_len == 0) q.push_back(CMD_STOP);
  endfunction

  // So mot giao dich voi mo hinh
  function void check(packet p);
    cmd_t      q [$];
    bit        e_err, ok;
    bit [15:0] e_rd;
    predict(p, q, e_err, e_rd);
    ok = (p.cmd_q.size() == q.size()) && (p.done_err == e_err) && (p.rd_data == e_rd);
    if (ok) foreach (q[i]) if (p.cmd_q[i] !== q[i]) ok = 1'b0;
    hist.push_back(p);
    n_checked++;
    if (ok) begin
      $display("%0t [SCOREBOARD]: PASS #%0d %s -> %s done_err=%0d rd_data=0x%04h",
              $time, p.id, p.req2s(), packet::q2s(p.cmd_q), p.done_err, p.rd_data);
    end else begin
      err_cnt++;
      $display("%0t [SCOREBOARD]: FAIL #%0d %s", $time, p.id, p.req2s());
      $display("      got %s done_err=%0d rd_data=0x%04h", packet::q2s(p.cmd_q), p.done_err, p.rd_data);
      $display("      exp %s done_err=%0d rd_data=0x%04h", packet::q2s(q), e_err, e_rd);
    end
  endfunction

  // Nhan goi tu monitor va kiem
  task run();
    packet p;
    forever begin
      m2s_mb.get(p);
      check(p);
      -> checked_ev;
    end
  endtask
endclass
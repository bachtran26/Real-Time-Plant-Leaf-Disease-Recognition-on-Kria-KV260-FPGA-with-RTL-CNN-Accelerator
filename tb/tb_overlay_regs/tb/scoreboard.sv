class scoreboard;
  mailbox #(packet) m2s_mb;
  int        err_cnt;
  int        n_checked;
  packet     hist [$];
  event      checked_ev;
  bit [31:0] mirror [N_CFG];

  function new(mailbox #(packet) m2s_mb);
    this.m2s_mb = m2s_mb;
    foreach (mirror[i]) mirror[i] = reg_rst(i);
  endfunction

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

  // Gia tri doc mong doi theo mo hinh: thanh ghi cau hinh, STATUS, FRAMES hoac 0
  function bit [31:0] exp_rdata(packet p);
    int i;
    i = p.addr[7:2];
    if (i < N_CFG) return mirror[i];
    if (i == 11)   return {15'd0, p.sts_have, p.sts_logit, p.sts_class};
    if (i == 12)   return p.sts_frames;
    return 32'h0;
  endfunction

  // So cong cfg_* voi mo hinh, tra ve so thanh ghi lech
  function int cmp_cfg(packet p);
    int bad;
    bad = 0;
    foreach (mirror[i]) begin
      if (p.cfg[i] !== mirror[i]) begin
        $display("      cfg %s = 0x%0h, expected 0x%0h", reg_name(i), p.cfg[i], mirror[i]);
        bad++;
      end
    end
    return bad;
  endfunction

  // Cap nhat mo hinh voi giao dich ghi roi so phan hoi va cong cfg_*; giao dich doc so rdata
  function void check(packet p);
    int        i;
    bit        ok;
    bit [31:0] e;
    i  = p.addr[7:2];
    ok = (p.resp == 2'b00);
    if (p.kind == AXI_WR) begin
      if (p.wstrb[0] && i < N_CFG) mirror[i] = reg_wr_val(i, p.data);
      if (cmp_cfg(p) != 0) ok = 1'b0;
      if (ok) $display("%0t [SCOREBOARD]: PASS #%0d %s -> cfg %s = 0x%0h", $time, p.id, p.req2s(), reg_name(i),
                      (i < N_CFG) ? mirror[i] : 32'h0);
    end else begin
      e = exp_rdata(p);
      if (p.rdata !== e) ok = 1'b0;
      if (cmp_cfg(p) != 0) ok = 1'b0;
      if (ok) $display("%0t [SCOREBOARD]: PASS #%0d %s -> 0x%08h", $time, p.id, p.req2s(), p.rdata);
      else    $display("      rdata 0x%08h, expected 0x%08h", p.rdata, e);
    end
    if (!ok) begin
      err_cnt++;
      $display("%0t [SCOREBOARD]: FAIL #%0d %s resp=%0d", $time, p.id, p.req2s(), p.resp);
    end
    hist.push_back(p);
    n_checked++;
  endfunction

  task run();
    packet p;
    forever begin
      m2s_mb.get(p);
      check(p);
      -> checked_ev;
    end
  endtask
endclass
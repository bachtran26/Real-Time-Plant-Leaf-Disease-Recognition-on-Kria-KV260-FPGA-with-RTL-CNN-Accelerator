class base_test;
  virtual overlay_regs_if vif;
  environment env;
  int err_cnt;
  int n_sent;

  function new();
  endfunction

  function void env_build();
    env = new(vif);
  endfunction

  virtual task run_scenario();
  endtask

  function void send(packet p);
    env.sti.send_pkt(p);
    n_sent++;
  endfunction

  task wait_all();
    while (env.sco.n_checked < n_sent) @(env.sco.checked_ev);
  endtask

  task send_wait(packet p);
    send(p);
    wait_all();
  endtask

  function packet last();
    return env.sco.hist[env.sco.hist.size() - 1];
  endfunction

  function void check(bit c, string m);
    if (!c) begin
      err_cnt++;
      $display("%0t [TEST]: FAIL: %s", $time, m);
    end else $display("%0t [TEST]: PASS: %s", $time, m);
  endfunction

  // Ghi 1 thanh ghi qua AXI-Lite (do tre kenh ngau nhien) va cho scoreboard kiem xong
  task write(bit [11:0] a, bit [31:0] d, bit [3:0] s = 4'hF);
    packet p = new();
    if (!p.randomize() with { kind == AXI_WR; addr == a; data == d; wstrb == s; })
      $display("%0t [TEST]: randomize loi", $time);
    send_wait(p);
  endtask

  // Doc 1 thanh ghi qua AXI-Lite, tra ve rdata
  task read(bit [11:0] a, output bit [31:0] d);
    packet p = new();
    if (!p.randomize() with { kind == AXI_RD; addr == a; })
      $display("%0t [TEST]: randomize loi", $time);
    send_wait(p);
    d = last().rdata;
  endtask

  // Dat cac ngo vao trang thai sts_* tai canh clock
  task set_sts(bit have, bit [7:0] cls, bit [7:0] logit, bit [31:0] frames);
    @(posedge vif.clk);
    vif.sts_have   <= have;
    vif.sts_class  <= cls;
    vif.sts_logit  <= logit;
    vif.sts_frames <= frames;
    @(posedge vif.clk);
  endtask

  // Gia tri hien tai cua cong cfg_* theo chi so thanh ghi
  function bit [31:0] cfg_port(int i);
    case (i)
      0:  return vif.cfg_ctrl;
      1:  return vif.cfg_box_x0;
      2:  return vif.cfg_box_y0;
      3:  return vif.cfg_box_size;
      4:  return vif.cfg_thick;
      5:  return vif.cfg_color_ok;
      6:  return vif.cfg_color_bad;
      7:  return vif.cfg_text_x;
      8:  return vif.cfg_text_y;
      9:  return vif.cfg_conf_th;
      10: return vif.cfg_scale;
      default: return 32'h0;
    endcase
  endfunction

  virtual task run_test();
    wait(vif.rst_n == 1);
    run_scenario();
    wait_all();
    #100ns;
  endtask

  task run();
    env_build();

    fork
      env.run();
      run_test();
    join_any

    #1us;
    $display("%0t [BASE_TEST]: End Simulation", $time);
    check(env.sco.n_checked == n_sent, $sformatf("so giao dich hoan tat %0d / da gui %0d (khong mat giao dich)", env.sco.n_checked, n_sent));
    check(env.mon.err_cnt == 0, $sformatf("monitor giao thuc AXI-Lite: %0d loi", env.mon.err_cnt));
    env.sco.err_report(err_cnt);
    $finish;
  endtask

endclass
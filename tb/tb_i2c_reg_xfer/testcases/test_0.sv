// TC-00: kiem gia tri mac dinh sau reset
class test_0 extends base_test;

  function new();
    super.new();
  endfunction

  // So mot ngo ra voi gia tri mong doi (so 4 trang thai, bat ca X/Z)
  function int cmp(string name, logic [15:0] got, logic [15:0] exp);
    if (got !== exp) begin
      $display("%0t [TEST]:   %s = 0x%0h, expected 0x%0h", $time, name, got, exp);
      return 1;
    end
    return 0;
  endfunction

  // Kiem tat ca ngo ra cua DUT o gia tri mac dinh (FSM o X_IDLE)
  function int defaults();
    int bad;
    bad = 0;
    bad += cmp("req_ready",   vif.req_ready,   16'h1);
    bad += cmp("done",        vif.done,        16'h0);
    bad += cmp("done_err",    vif.done_err,    16'h0);
    bad += cmp("rd_data",     vif.rd_data,     16'h0);
    bad += cmp("m_cmd_valid", vif.m_cmd_valid, 16'h0);
    bad += cmp("m_cmd_start", vif.m_cmd_start, 16'h0);
    bad += cmp("m_cmd_write", vif.m_cmd_write, 16'h0);
    bad += cmp("m_cmd_read",  vif.m_cmd_read,  16'h0);
    bad += cmp("m_cmd_stop",  vif.m_cmd_stop,  16'h0);
    bad += cmp("m_cmd_nack",  vif.m_cmd_nack,  16'h0);
    bad += cmp("m_cmd_wdata", vif.m_cmd_wdata, 16'h0);
    return bad;
  endfunction

  // Kich ban TC-00: lay mau truoc canh clock dau, trong reset, va 20 chu ky sau reset
  virtual task run_test();
    int bad;

    #1ns;
    bad = defaults();
    check(vif.rst_n === 1'b0 && bad == 0,
          "TC-00 reset bat dong bo: tai 1 ns (truoc canh clock dau) moi ngo ra da ve mac dinh");

    bad = 0;
    repeat (5) begin
      @(posedge vif.clk); #1ns;
      if (vif.rst_n !== 1'b0) break;
      bad += defaults();
    end
    check(bad == 0, "TC-00 trong reset: req_ready = 1, done = 0, done_err = 0, rd_data = 0, m_cmd_* = 0");

    wait(vif.rst_n == 1'b1);
    bad = 0;
    repeat (20) begin
      @(posedge vif.clk); #1ns;
      bad += defaults();
    end
    check(bad == 0, "TC-00 sau reset 20 chu ky, req_valid = 0: giu nguyen mac dinh, khong phat lenh byte, khong done");
    #100ns;
  endtask

endclass
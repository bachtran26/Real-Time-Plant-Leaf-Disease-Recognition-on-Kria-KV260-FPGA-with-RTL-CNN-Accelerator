// TC-01: gia tri sau reset cua cong AXI-Lite, cong cfg_* va doc lai 13 thanh ghi
class test_1 extends base_test;

  function new();
    super.new();
  endfunction

  // So mot ngo ra voi gia tri mong doi (so 4 trang thai, bat ca X/Z)
  function int cmp(string name, logic [31:0] got, logic [31:0] exp);
    if (got !== exp) begin
      $display("%0t [TEST]:   %s = 0x%0h, expected 0x%0h", $time, name, got, exp);
      return 1;
    end
    return 0;
  endfunction

  // Kiem cong AXI-Lite o trang thai nghi va 11 cong cfg_* bang gia tri reset
  function int defaults();
    int bad;
    bad = 0;
    bad += cmp("s_axi_awready", vif.s_axi_awready, 1);
    bad += cmp("s_axi_wready",  vif.s_axi_wready,  1);
    bad += cmp("s_axi_arready", vif.s_axi_arready, 1);
    bad += cmp("s_axi_bvalid",  vif.s_axi_bvalid,  0);
    bad += cmp("s_axi_rvalid",  vif.s_axi_rvalid,  0);
    bad += cmp("s_axi_bresp",   vif.s_axi_bresp,   0);
    bad += cmp("s_axi_rresp",   vif.s_axi_rresp,   0);
    bad += cmp("s_axi_rdata",   vif.s_axi_rdata,   0);
    for (int i = 0; i < N_CFG; i++) bad += cmp({"cfg ", reg_name(i)}, cfg_port(i), reg_rst(i));
    return bad;
  endfunction

  // Kich ban TC-01: kiem trong reset, sau reset, roi doc lai tung thanh ghi qua AXI-Lite
  virtual task run_test();
    int        bad;
    bit [31:0] v;

    #1ns;
    bad = defaults();
    check(vif.rst_n === 1'b0 && bad == 0, "TC-01 reset bat dong bo: tai 1 ns moi ngo ra da ve gia tri reset");

    wait(vif.rst_n == 1'b1);
    bad = 0;
    repeat (10) begin
      @(posedge vif.clk); #1ns;
      bad += defaults();
    end
    check(bad == 0, "TC-01 10 chu ky sau reset, chua co giao dich: giu nguyen gia tri reset");
    check(vif.cfg_ctrl == 4'hF && vif.cfg_box_x0 == 528 && vif.cfg_box_y0 == 108 && vif.cfg_box_size == 864,
          "TC-01 CTRL = 0xF, khung x0 = 528, y0 = 108, size = 864");

    bad = 0;
    for (int i = 0; i < N_REG; i++) begin
      read(i * 4, v);
      if (v !== reg_rst(i)) begin
        $display("%0t [TEST]:   doc %s = 0x%08h, expected 0x%08h", $time, reg_name(i), v, reg_rst(i));
        bad++;
      end
    end
    check(bad == 0, "TC-01 doc qua AXI-Lite 13 thanh ghi dung gia tri reset (STATUS = FRAMES = 0)");
    wait_all();
    #100ns;
  endtask

endclass
`timescale 1ns/1ps

module testbench;
  import overlay_regs_pkg::*;
  import test_pkg::*;

  int usr_timeout_ms = 5;
  overlay_regs_if dut_if();

  overlay_regs dut (
    .clk(dut_if.clk),
    .rst_n(dut_if.rst_n),

    .s_axi_awaddr(dut_if.s_axi_awaddr),
    .s_axi_awvalid(dut_if.s_axi_awvalid),
    .s_axi_awready(dut_if.s_axi_awready),
    .s_axi_wdata(dut_if.s_axi_wdata),
    .s_axi_wstrb(dut_if.s_axi_wstrb),
    .s_axi_wvalid(dut_if.s_axi_wvalid),
    .s_axi_wready(dut_if.s_axi_wready),
    .s_axi_bresp(dut_if.s_axi_bresp),
    .s_axi_bvalid(dut_if.s_axi_bvalid),
    .s_axi_bready(dut_if.s_axi_bready),
    .s_axi_araddr(dut_if.s_axi_araddr),
    .s_axi_arvalid(dut_if.s_axi_arvalid),
    .s_axi_arready(dut_if.s_axi_arready),
    .s_axi_rdata(dut_if.s_axi_rdata),
    .s_axi_rresp(dut_if.s_axi_rresp),
    .s_axi_rvalid(dut_if.s_axi_rvalid),
    .s_axi_rready(dut_if.s_axi_rready),

    .cfg_ctrl(dut_if.cfg_ctrl),
    .cfg_box_x0(dut_if.cfg_box_x0),
    .cfg_box_y0(dut_if.cfg_box_y0),
    .cfg_box_size(dut_if.cfg_box_size),
    .cfg_thick(dut_if.cfg_thick),
    .cfg_color_ok(dut_if.cfg_color_ok),
    .cfg_color_bad(dut_if.cfg_color_bad),
    .cfg_text_x(dut_if.cfg_text_x),
    .cfg_text_y(dut_if.cfg_text_y),
    .cfg_conf_th(dut_if.cfg_conf_th),
    .cfg_scale(dut_if.cfg_scale),

    .sts_have(dut_if.sts_have),
    .sts_class(dut_if.sts_class),
    .sts_logit(dut_if.sts_logit),
    .sts_frames(dut_if.sts_frames)
  );

  // System clock 100 MHz
  initial begin
    dut_if.clk = 1'b0;
    forever #5ns dut_if.clk = ~dut_if.clk;
  end

  // System reset
  initial begin
    dut_if.rst_n = 1'b0;
    #100ns dut_if.rst_n = 1'b1;
  end

  // Testbench timeout
  initial begin
    #(usr_timeout_ms * 1ms);
    $display("[TESTBENCH] Time out...");
    $finish;
  end

  // Dynamic portion
  base_test base  = new();
  test_1    test1 = new();
  test_2    test2 = new();
  test_3    test3 = new();
  test_4    test4 = new();

  // Testcase with test plusargs by polymorphism
  initial begin
    if ($test$plusargs("test_1")) begin
      $display("%0t [TESTBENCH]: Test 1 (TC-01) - Default value after reset", $time);
      base = test1;
    end else if ($test$plusargs("test_2")) begin
      $display("%0t [TESTBENCH]: Test 2 (TC-02) - Write and read back every register", $time);
      base = test2;
    end else if ($test$plusargs("test_3")) begin
      $display("%0t [TESTBENCH]: Test 3 (TC-03) - SCALE clamp to 1..8", $time);
      base = test3;
    end else if ($test$plusargs("test_4")) begin
      $display("%0t [TESTBENCH]: Test 4 (TC-04) - Read STATUS and FRAMES", $time);
      base = test4;
    end else begin
      $display("[TESTBENCH] Error test name args");
      $finish;
    end

    base.vif = dut_if;
    base.run();
  end

endmodule
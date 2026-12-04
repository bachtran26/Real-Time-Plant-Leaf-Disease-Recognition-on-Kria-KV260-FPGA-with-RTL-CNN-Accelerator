`timescale 1ns/1ps

module testbench;
  import i2c_reg_xfer_tb_pkg::*;
  import test_pkg::*;

  int usr_timeout_ms = 5;
  i2c_reg_xfer_if dut_if();

  i2c_reg_xfer dut (
    .clk(dut_if.clk),
    .rst_n(dut_if.rst_n),

    .req_valid(dut_if.req_valid),
    .req_ready(dut_if.req_ready),
    .req_dev(dut_if.req_dev),
    .req_wr_len(dut_if.req_wr_len),
    .req_wr_data(dut_if.req_wr_data),
    .req_rd_len(dut_if.req_rd_len),

    .done(dut_if.done),
    .done_err(dut_if.done_err),
    .rd_data(dut_if.rd_data),

    .m_cmd_valid(dut_if.m_cmd_valid),
    .m_cmd_ready(dut_if.m_cmd_ready),
    .m_cmd_start(dut_if.m_cmd_start),
    .m_cmd_write(dut_if.m_cmd_write),
    .m_cmd_read(dut_if.m_cmd_read),
    .m_cmd_stop(dut_if.m_cmd_stop),
    .m_cmd_nack(dut_if.m_cmd_nack),
    .m_cmd_wdata(dut_if.m_cmd_wdata),
    .m_rsp_valid(dut_if.m_rsp_valid),
    .m_rsp_rdata(dut_if.m_rsp_rdata),
    .m_rsp_nack(dut_if.m_rsp_nack)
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
  test_0    test0 = new();
  test_1    test1 = new();
  test_2    test2 = new();
  test_3    test3 = new();
  test_4    test4 = new();
  test_5    test5 = new();

  // Testcase with test plusargs by polymorphism
  initial begin
    if ($test$plusargs("test_0")) begin
      $display("%0t [TESTBENCH]: Test 0 (TC-00) - Check default value after reset", $time);
      base = test0;
    end else if ($test$plusargs("test_1")) begin
      $display("%0t [TESTBENCH]: Test 1 (TC-01) - Write 1-4 bytes", $time);
      base = test2;
    end else if ($test$plusargs("test_2")) begin
      $display("%0t [TESTBENCH]: Test 2 (TC-02) - Write then read 2 bytes (RESTART)", $time);
      base = test2;
    end else if ($test$plusargs("test_3")) begin
      $display("%0t [TESTBENCH]: Test 3 (TC-03) - NACK on address byte", $time);
      base = test3;
    end else if ($test$plusargs("test_4")) begin
      $display("%0t [TESTBENCH]: Test 4 (TC-04) - NACK on write byte k", $time);
      base = test4;
    end else if ($test$plusargs("test_5")) begin
      $display("%0t [TESTBENCH]: Test 5 (TC-05) - Back-to-back requests", $time);
      base = test5;
    end else begin
      $display("[TESTBENCH] Error test name args");
      $finish;
    end

    base.vif = dut_if;
    base.run();
  end

endmodule
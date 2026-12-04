`timescale 1ns/1ps
module testbench;
  import i2c_master_tb_pkg::*;
  import test_pkg::*;

  int   usr_timeout_ms = 10;
  logic clk;
  i2c_master_byte_if dut_if(clk);

  // Scale sys_clk-20MHz, i2c_clk-400kHz, Q = 13 (tham so dat trong i2c_master_tb_pkg)
  i2c_master_byte #(
    .CLK_HZ(CLK_HZ),
    .I2C_HZ(I2C_HZ),
    .STRETCH_TO_US(STRETCH_TO_US)
  ) dut (
    .clk(clk),
    .rst_n(dut_if.rst_n),

    .cmd_valid(dut_if.cmd_valid),
    .cmd_ready(dut_if.cmd_ready),
    .cmd_start(dut_if.cmd_start),
    .cmd_write(dut_if.cmd_write),
    .cmd_read(dut_if.cmd_read),
    .cmd_stop(dut_if.cmd_stop),
    .cmd_nack(dut_if.cmd_nack),
    .cmd_wdata(dut_if.cmd_wdata),

    .rsp_valid(dut_if.rsp_valid),
    .rsp_rdata(dut_if.rsp_rdata),
    .rsp_nack(dut_if.rsp_nack),

    .scl_i(dut_if.scl_i),
    .sda_i(dut_if.sda_i),
    .scl_drv(dut_if.scl_drv),
    .sda_drv(dut_if.sda_drv),
    .bus_active(dut_if.bus_active)
  );

  // Slave 0x1A binh thuong, slave 0x1B keo gian SCL 3 us sau moi ACK
  i2c_slave_model #(
    .ADDR(7'h1A), 
    .ABYTES(1), 
    .NAME("S1A")
  ) u_slave (
    .scl(dut_if.scl), 
    .sda(dut_if.sda), 
    .en(1'b1)
  );

  i2c_slave_model #(
    .ADDR(7'h1B), 
    .ABYTES(1), 
    .STRETCH_NS(3000), 
    .NAME("S1B")
    ) u_slave_st (
    .scl(dut_if.scl), 
    .sda(dut_if.sda), 
    .en(1'b1)
  );

  // System clock 20MHz
  initial begin
    clk = 0;
    forever #(TCLK_NS / 2.0) clk = ~clk;
  end

  // System reset
  initial begin
    dut_if.rst_n = 0;
    #100ns dut_if.rst_n = 1;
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
  test_5    test5 = new();
  test_6    test6 = new();
  test_7    test7 = new();

  // Testcase with test plusargs by polymorphism
  initial begin
    if($test$plusargs("test_1")) begin
      $display("%0t [TESTBENCH]: Test 1 - Default value test", $time);
      base = test1;
    end else if($test$plusargs("test_2")) begin
      $display("%0t [TESTBENCH]: Test 2 - Write transfer", $time);
      base = test2;
    end else if($test$plusargs("test_3")) begin
      $display("%0t [TESTBENCH]: Test 3 - Read with ACK and NACK", $time);
      base = test3;
    end else if($test$plusargs("test_4")) begin
      $display("%0t [TESTBENCH]: Test 4 - Slave NACK", $time);
      base = test4;
    end else if($test$plusargs("test_5")) begin
      $display("%0t [TESTBENCH]: Test 5 - Clock stretching", $time);
      base = test5;
    end else if($test$plusargs("test_6")) begin
      $display("%0t [TESTBENCH]: Test 6 - Clock stretching timeout", $time);
      base = test6;
    end else if($test$plusargs("test_7")) begin
      $display("%0t [TESTBENCH]: Test 7 - Glitch on SDA and SCL", $time);
      base = test7;
    end else begin
      $display("[TESTBENCH] Error test name args");
      $finish;
    end

    base.vif = dut_if;
    base.run();
  end

endmodule
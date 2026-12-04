`timescale 1ns/1ps
// Top testbench: clock/reset, DUT imx519_cam_ctrl_top, model PCA9546 / IMX519 / AK7375, chon testcase bang plusargs
module testbench;
  import imx519_cam_ctrl_pkg::*;
  import test_pkg::*;

  int   usr_timeout_ms = 150;
  logic clk;
  imx519_cam_ctrl_if dut_if(clk);

  // DUT
  imx519_cam_ctrl_top #(
    .CLK_HZ      (CLK_HZ),
    .I2C_HZ      (I2C_HZ),
    .I2C_TO_US   (I2C_TO_US),
    .MEM_FILE    (MEM_FILE),
    .ROM_WORDS   (ROM_WORDS),
    .PWR_OFF_US  (PWR_OFF_US),
    .PWR_ON_US   (PWR_ON_US),
    .RETRY_US    (RETRY_US),
    .MAX_RETRY   (MAX_RETRY),
    .EN_VCM      (1),
    .VCM_INIT_POS(VCM_INIT_POS)
  ) dut (
    .clk         (clk),
    .rst_n       (dut_if.rst_n),
    .start       (dut_if.start),
    .stream_en   (dut_if.stream_en),
    .focus_valid (dut_if.focus_valid),
    .focus_pos   (dut_if.focus_pos),
    .reg_wr_valid(dut_if.reg_wr_valid),
    .reg_wr_addr (dut_if.reg_wr_addr),
    .reg_wr_data (dut_if.reg_wr_data),
    .cmd_ready   (dut_if.cmd_ready),
    .cam_en      (dut_if.cam_en),
    .busy        (dut_if.busy),
    .init_done   (dut_if.init_done),
    .streaming   (dut_if.streaming),
    .error       (dut_if.error),
    .vcm_err     (dut_if.vcm_err),
    .err_code    (dut_if.err_code),
    .chip_id     (dut_if.chip_id),
    .dbg_state   (dut_if.dbg_state),
    .iic_scl_i   (dut_if.scl),
    .iic_scl_o   (dut_if.scl_o),
    .iic_scl_t   (dut_if.scl_t),
    .iic_sda_i   (dut_if.sda),
    .iic_sda_o   (dut_if.sda_o),
    .iic_sda_t   (dut_if.sda_t)
  );

  // Sensor chi tra loi khi cam_en da bat du T_PWR_REQ_NS
  logic    cam_pwr_ok = 1'b0;
  realtime t_cam_on;
  always @(dut_if.cam_en) begin
    if (dut_if.cam_en) begin
      t_cam_on = $realtime;
      #(T_PWR_REQ_NS);
      if (dut_if.cam_en && ($realtime - t_cam_on >= T_PWR_REQ_NS)) cam_pwr_ok = 1'b1;
    end else cam_pwr_ok = 1'b0;
  end

  // Sensor va VCM nam sau kenh 2 cua PCA9546; VCM co the duoc rut ra bang tb_vcm_present
  wire mux_ch2   = u_mux.reg0[2];
  wire sensor_en = cam_pwr_ok && mux_ch2;
  wire vcm_en    = sensor_en && dut_if.tb_vcm_present;

  // Model PCA9546, IMX519 (keo gian SCL 3 us), AK7375
  i2c_slave_model #(
    .ADDR(MUX_ADDR),    
    .ABYTES(0), 
    .NAME("PCA9546")
    ) u_mux (
      .scl(dut_if.scl), 
      .sda(dut_if.sda), 
      .en(1'b1)
    );
  
  i2c_slave_model #(
    .ADDR(SENSOR_ADDR), 
    .ABYTES(2), 
    .STRETCH_NS(3000), 
    .NAME("IMX519")
  ) u_imx (
    .scl(dut_if.scl), 
    .sda(dut_if.sda), 
    .en(sensor_en)
  );
  
  i2c_slave_model #(
    .ADDR(VCM_ADDR),    
    .ABYTES(1), 
    .NAME("AK7375")
  ) u_vcm (
    .scl(dut_if.scl), 
    .sda(dut_if.sda), 
    .en(vcm_en)
  );

  // Nap chip ID vao thanh ghi 0x0016/0x0017 cua model sensor, cap nhat khi test doi tb_chip_id
  initial begin
    #0;
    forever begin
      u_imx.mem[16'h0016] = dut_if.tb_chip_id[15:8];
      u_imx.mem[16'h0017] = dut_if.tb_chip_id[7:0];
      @(dut_if.tb_chip_id);
    end
  end

  // System clock 20MHz
  initial begin
    clk = 0;
    forever #(TCLK_NS / 2.0) clk = ~clk;
  end

  // System reset 1 us
  initial begin
    dut_if.rst_n = 0;
    #1us dut_if.rst_n = 1;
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
  test_6    test6 = new();
  test_7    test7 = new();

  // Testcase with test plusargs by polymorphism
  initial begin
    if($test$plusargs("test_0")) begin
      $display("%0t [TESTBENCH]: Test 0 - Default value after reset", $time);
      base = test0;
    end else if($test$plusargs("test_1")) begin
      $display("%0t [TESTBENCH]: Test 1 - Full initialisation (TC-01)", $time);
      base = test1;
    end else if($test$plusargs("test_2")) begin
      $display("%0t [TESTBENCH]: Test 2 - Stream on/off (TC-02)", $time);
      base = test2;
    end else if($test$plusargs("test_3")) begin
      $display("%0t [TESTBENCH]: Test 3 - Lens position (TC-03)", $time);
      base = test3;
    end else if($test$plusargs("test_4")) begin
      $display("%0t [TESTBENCH]: Test 4 - Register write while busy (TC-04)", $time);
      base = test4;
    end else if($test$plusargs("test_5")) begin
      $display("%0t [TESTBENCH]: Test 5 - Wrong chip ID (TC-05)", $time);
      base = test5;
    end else if($test$plusargs("test_6")) begin
      $display("%0t [TESTBENCH]: Test 6 - No AK7375 (TC-06)", $time);
      base = test6;
    end else if($test$plusargs("test_7")) begin
      $display("%0t [TESTBENCH]: Test 7 - I2C bus check (TC-07)", $time);
      base = test7;
    end else begin
      $display("[TESTBENCH] Error test name args");
      $finish;
    end

    base.vif = dut_if;
    base.run();
  end

endmodule
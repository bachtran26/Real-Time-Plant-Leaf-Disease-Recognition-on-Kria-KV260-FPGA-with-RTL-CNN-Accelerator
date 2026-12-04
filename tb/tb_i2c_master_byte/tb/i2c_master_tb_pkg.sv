package i2c_master_tb_pkg;
  localparam int  CLK_HZ        = 20_000_000;
  localparam int  I2C_HZ        = 400_000;
  localparam int  STRETCH_TO_US = 20;
  localparam int  QDIV          = (CLK_HZ + 4*I2C_HZ - 1) / (4*I2C_HZ);
  localparam real TCLK_NS       = 1.0e9 / CLK_HZ;
  localparam real TQ_NS         = TCLK_NS * QDIV;

  `include "packet.sv"
  `include "stimulus.sv"
  `include "driver.sv"
  `include "monitor.sv"
  `include "scoreboard.sv"
  `include "environment.sv"
endpackage
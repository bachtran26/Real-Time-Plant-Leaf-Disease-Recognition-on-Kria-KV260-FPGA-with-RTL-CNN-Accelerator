package imx519_cam_ctrl_pkg;
  localparam int         CLK_HZ       = 20_000_000;
  localparam int         I2C_HZ       = 400_000;
  localparam int         I2C_TO_US    = 25_000;
  localparam string      MEM_FILE     = "imx519_init_1080p.mem";
  localparam int         ROM_WORDS    = 367;
  localparam int         PWR_OFF_US   = 5;
  localparam int         PWR_ON_US    = 20;
  localparam int         RETRY_US     = 10;
  localparam int         MAX_RETRY    = 1;
  localparam int         VCM_INIT_POS = 1024;
  localparam bit [6:0]   MUX_ADDR     = 7'h74;
  localparam bit [6:0]   SENSOR_ADDR  = 7'h1A;
  localparam bit [6:0]   VCM_ADDR     = 7'h0C;
  localparam real        TCLK_NS      = 1.0e9 / CLK_HZ;
  localparam real        T_PWR_REQ_NS = 15_000.0;

  `include "packet.sv"
  `include "i2c_trans.sv"
  `include "stimulus.sv"
  `include "driver.sv"
  `include "monitor.sv"
  `include "scoreboard.sv"
  `include "environment.sv"
endpackage
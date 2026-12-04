interface i2c_master_byte_if (input logic clk);
  logic       rst_n;

  logic       cmd_valid;
  logic       cmd_ready;
  logic       cmd_start;
  logic       cmd_write;
  logic       cmd_read;
  logic       cmd_stop;
  logic       cmd_nack;
  logic [7:0] cmd_wdata;

  logic       rsp_valid;
  logic [7:0] rsp_rdata;
  logic       rsp_nack;

  logic       scl_i;
  logic       sda_i;
  logic       scl_drv;
  logic       sda_drv;
  logic       bus_active;

  logic       tb_scl_low    = 1'b0;
  logic       tb_sda_low    = 1'b0;
  logic       tb_scl_glitch = 1'b0;

  tri1        scl, sda;
  
  assign scl   = (scl_drv || tb_scl_low) ? 1'b0 : 1'bz;
  assign sda   = (sda_drv || tb_sda_low) ? 1'b0 : 1'bz;
  assign scl_i = tb_scl_glitch ? 1'b1 : scl;
  assign sda_i = sda;

  clocking drv_cb @(posedge clk);
    default input #1step output #1;
    output cmd_valid, cmd_start, cmd_write, cmd_read, cmd_stop, cmd_nack, cmd_wdata;
    input  cmd_ready, rsp_valid, rsp_rdata, rsp_nack;
  endclocking

  clocking mon_cb @(posedge clk);
    default input #1step;
    input cmd_valid, cmd_ready, cmd_start, cmd_write, cmd_read, cmd_stop, cmd_nack, cmd_wdata;
    input rsp_valid, rsp_rdata, rsp_nack, bus_active;
  endclocking
endinterface
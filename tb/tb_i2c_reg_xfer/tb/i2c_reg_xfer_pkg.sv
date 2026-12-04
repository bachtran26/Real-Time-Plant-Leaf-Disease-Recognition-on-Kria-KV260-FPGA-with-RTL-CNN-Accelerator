package i2c_reg_xfer_tb_pkg;
  // Byte dong goi 13 bit: {start, write, read, stop, nack, wdata}
  typedef bit [12:0] cmd_t;
  localparam cmd_t CMD_STOP = 13'h0200;

  function automatic cmd_t mk(bit st, bit w, bit r, bit sp, bit nk, bit [7:0] d);
    return {st, w, r, sp, nk, d};
  endfunction

  `include "packet.sv"
  `include "stimulus.sv"
  `include "driver.sv"
  `include "responder.sv"
  `include "monitor.sv"
  `include "scoreboard.sv"
  `include "environment.sv"
endpackage
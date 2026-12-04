// Interface noi testbench voi imx519_cam_ctrl_top: cong lenh, cong trang thai, bus I2C va dieu khien model
interface imx519_cam_ctrl_if (input logic clk);
  logic        rst_n;

  logic        start;
  logic        stream_en;
  logic        focus_valid;
  logic [11:0] focus_pos;
  logic        reg_wr_valid;
  logic [15:0] reg_wr_addr;
  logic [7:0]  reg_wr_data;
  logic        cmd_ready;

  logic        cam_en;
  logic        busy;
  logic        init_done;
  logic        streaming;
  logic        error;
  logic        vcm_err;
  logic [3:0]  err_code;
  logic [15:0] chip_id;
  logic [3:0]  dbg_state;

  logic        scl_o, scl_t, sda_o, sda_t;
  tri1         scl, sda;
  assign scl = scl_t ? 1'bz : scl_o;
  assign sda = sda_t ? 1'bz : sda_o;

  logic [15:0] tb_chip_id     = 16'h0519;
  logic        tb_vcm_present = 1'b1;

  clocking drv_cb @(posedge clk);
    default input #1step output #1;
    output start, stream_en, focus_valid, focus_pos, reg_wr_valid, reg_wr_addr, reg_wr_data;
    input  cmd_ready, busy;
  endclocking
endinterface
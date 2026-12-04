package overlay_regs_pkg;
  localparam bit [11:0] A_CTRL      = 12'h00;
  localparam bit [11:0] A_BOX_X0    = 12'h04;
  localparam bit [11:0] A_BOX_Y0    = 12'h08;
  localparam bit [11:0] A_BOX_SIZE  = 12'h0C;
  localparam bit [11:0] A_THICK     = 12'h10;
  localparam bit [11:0] A_COLOR_OK  = 12'h14;
  localparam bit [11:0] A_COLOR_BAD = 12'h18;
  localparam bit [11:0] A_TEXT_X    = 12'h1C;
  localparam bit [11:0] A_TEXT_Y    = 12'h20;
  localparam bit [11:0] A_CONF_TH   = 12'h24;
  localparam bit [11:0] A_SCALE     = 12'h28;
  localparam bit [11:0] A_STATUS    = 12'h2C;
  localparam bit [11:0] A_FRAMES    = 12'h30;
  localparam int        N_CFG       = 11;
  localparam int        N_REG       = 13;

  typedef enum {AXI_WR, AXI_RD} axi_kind_e;

  function automatic string reg_name(int i);
    case (i)
      0:  return "CTRL";
      1:  return "BOX_X0";
      2:  return "BOX_Y0";
      3:  return "BOX_SIZE";
      4:  return "THICK";
      5:  return "COLOR_OK";
      6:  return "COLOR_BAD";
      7:  return "TEXT_X";
      8:  return "TEXT_Y";
      9:  return "CONF_TH";
      10: return "SCALE";
      11: return "STATUS";
      12: return "FRAMES";
      default: return "UNUSED";
    endcase
  endfunction

  // Cac bit hop le cua thanh ghi cau hinh
  function automatic bit [31:0] reg_mask(int i);
    case (i)
      0, 10:   return 32'h0000_000F;
      1, 2, 3: return 32'h0000_0FFF;
      7, 8:    return 32'h0000_0FFF;
      4, 9:    return 32'h0000_00FF;
      5, 6:    return 32'h00FF_FFFF;
      default: return 32'h0;
    endcase
  endfunction

  // Gia tri sau reset theo dac ta
  function automatic bit [31:0] reg_rst(int i);
    case (i)
      0:  return 32'hF;
      1:  return 528;
      2:  return 108;
      3:  return 864;
      4:  return 4;
      5:  return 32'h00FF00;
      6:  return 32'hFF0000;
      7:  return 528;
      8:  return 60;
      9:  return 32'h80;
      10: return 3;
      default: return 32'h0;
    endcase
  endfunction

  // Gia tri thanh ghi sau khi ghi data: cat theo do rong, SCALE kep ve 1..8
  function automatic bit [31:0] reg_wr_val(int i, bit [31:0] data);
    bit [31:0] v;
    v = data & reg_mask(i);
    if (i == 10) begin
      if (v == 0)     v = 1;
      else if (v > 8) v = 8;
    end
    return v;
  endfunction

  `include "packet.sv"
  `include "stimulus.sv"
  `include "driver.sv"
  `include "monitor.sv"
  `include "scoreboard.sv"
  `include "environment.sv"
endpackage
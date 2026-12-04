class packet;
  int             id;
  rand axi_kind_e kind;
  rand bit [11:0] addr;
  rand bit [31:0] data;
  rand bit [3:0]  wstrb;
  rand int        aw_dly, w_dly, b_dly, r_dly;

  bit [31:0]      rdata;
  bit [1:0]       resp;
  bit [31:0]      cfg [N_CFG];
  bit             sts_have;
  bit [7:0]       sts_class;
  bit [7:0]       sts_logit;
  bit [31:0]      sts_frames;

  constraint c_addr  { addr[1:0] == 2'b00; addr < 12'h100; }
  constraint c_dly   { aw_dly inside {[0:3]}; w_dly inside {[0:3]}; b_dly inside {[0:2]}; r_dly inside {[0:2]}; }
  constraint c_wstrb { soft wstrb == 4'hF; }

  function new();
  endfunction

  function string req2s();
    if (kind == AXI_WR)
      return $sformatf("WR 0x%02h(%s) data=0x%08h wstrb=%04b", addr, reg_name(addr[7:2]), data, wstrb);
    return $sformatf("RD 0x%02h(%s)", addr, reg_name(addr[7:2]));
  endfunction
endclass
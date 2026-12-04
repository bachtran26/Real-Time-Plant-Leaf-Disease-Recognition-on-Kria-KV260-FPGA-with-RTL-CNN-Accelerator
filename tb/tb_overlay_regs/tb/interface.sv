interface overlay_regs_if;
  logic        clk;
  logic        rst_n;

  logic [11:0] s_axi_awaddr;
  logic        s_axi_awvalid;
  logic        s_axi_awready;
  logic [31:0] s_axi_wdata;
  logic [3:0]  s_axi_wstrb;
  logic        s_axi_wvalid;
  logic        s_axi_wready;
  logic [1:0]  s_axi_bresp;
  logic        s_axi_bvalid;
  logic        s_axi_bready;
  logic [11:0] s_axi_araddr;
  logic        s_axi_arvalid;
  logic        s_axi_arready;
  logic [31:0] s_axi_rdata;
  logic [1:0]  s_axi_rresp;
  logic        s_axi_rvalid;
  logic        s_axi_rready;

  logic [3:0]  cfg_ctrl;
  logic [11:0] cfg_box_x0;
  logic [11:0] cfg_box_y0;
  logic [11:0] cfg_box_size;
  logic [7:0]  cfg_thick;
  logic [23:0] cfg_color_ok;
  logic [23:0] cfg_color_bad;
  logic [11:0] cfg_text_x;
  logic [11:0] cfg_text_y;
  logic [7:0]  cfg_conf_th;
  logic [3:0]  cfg_scale;

  logic        sts_have   = 1'b0;
  logic [7:0]  sts_class  = 8'h00;
  logic [7:0]  sts_logit  = 8'h00;
  logic [31:0] sts_frames = 32'h0;
endinterface
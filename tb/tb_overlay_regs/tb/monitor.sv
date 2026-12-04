class monitor;
  virtual overlay_regs_if vif;
  mailbox #(packet) m2s_mb;
  int err_cnt;
  int n_seen;

  function new(virtual overlay_regs_if vif, mailbox #(packet) m2s_mb);
    this.vif = vif;
    this.m2s_mb = m2s_mb;
  endfunction

  // Bao loi giao thuc AXI-Lite
  function void perr(string m);
    err_cnt++;
    $display("%0t [MONITOR]: PROTOCOL ERROR: %s", $time, m);
  endfunction

  function void snap_cfg(packet p);
    p.cfg[0]  = vif.cfg_ctrl;
    p.cfg[1]  = vif.cfg_box_x0;
    p.cfg[2]  = vif.cfg_box_y0;
    p.cfg[3]  = vif.cfg_box_size;
    p.cfg[4]  = vif.cfg_thick;
    p.cfg[5]  = vif.cfg_color_ok;
    p.cfg[6]  = vif.cfg_color_bad;
    p.cfg[7]  = vif.cfg_text_x;
    p.cfg[8]  = vif.cfg_text_y;
    p.cfg[9]  = vif.cfg_conf_th;
    p.cfg[10] = vif.cfg_scale;
  endfunction

  // Quan sat 5 kenh AXI-Lite moi canh clock, ghep giao dich ghi (AW + W + B) va doc (AR + R)
  task run();
    packet     wp, rp;
    bit        aw_got, w_got;
    bit [11:0] aw_addr;
    bit [31:0] w_data;
    bit [3:0]  w_strb;
    bit        b_wait, r_wait;
    bit [31:0] r_hold;
    forever begin
      @(posedge vif.clk);
      if (vif.rst_n !== 1'b1) continue;

      if (b_wait && !vif.s_axi_bvalid) perr("bvalid ha xuong truoc khi co bready");
      if (r_wait && (!vif.s_axi_rvalid || vif.s_axi_rdata !== r_hold)) perr("rvalid/rdata doi truoc khi co rready");
      b_wait = vif.s_axi_bvalid && !vif.s_axi_bready;
      r_wait = vif.s_axi_rvalid && !vif.s_axi_rready;
      r_hold = vif.s_axi_rdata;

      if (vif.s_axi_awvalid && vif.s_axi_awready) begin
        if (aw_got) perr("nhan AW moi khi AW truoc chua co B");
        aw_got = 1'b1; aw_addr = vif.s_axi_awaddr;
      end
      if (vif.s_axi_wvalid && vif.s_axi_wready) begin
        if (w_got) perr("nhan W moi khi W truoc chua co B");
        w_got = 1'b1; w_data = vif.s_axi_wdata; w_strb = vif.s_axi_wstrb;
      end
      if (vif.s_axi_bvalid && vif.s_axi_bready) begin
        if (!(aw_got && w_got)) perr("co B khi chua nhan du AW va W");
        wp = new();
        wp.id    = n_seen++;
        wp.kind  = AXI_WR;
        wp.addr  = aw_addr;
        wp.data  = w_data;
        wp.wstrb = w_strb;
        wp.resp  = vif.s_axi_bresp;
        snap_cfg(wp);
        aw_got = 1'b0; w_got = 1'b0;
        m2s_mb.put(wp);
      end

      if (vif.s_axi_arvalid && vif.s_axi_arready) begin
        if (rp != null) perr("nhan AR moi khi R truoc chua xong");
        rp = new();
        rp.id         = n_seen++;
        rp.kind       = AXI_RD;
        rp.addr       = vif.s_axi_araddr;
        rp.sts_have   = vif.sts_have;
        rp.sts_class  = vif.sts_class;
        rp.sts_logit  = vif.sts_logit;
        rp.sts_frames = vif.sts_frames;
      end
      if (vif.s_axi_rvalid && vif.s_axi_rready) begin
        if (rp == null) perr("co R khi khong co AR");
        else begin
          rp.rdata = vif.s_axi_rdata;
          rp.resp  = vif.s_axi_rresp;
          snap_cfg(rp);
          m2s_mb.put(rp);
          rp = null;
        end
      end
    end
  endtask
endclass
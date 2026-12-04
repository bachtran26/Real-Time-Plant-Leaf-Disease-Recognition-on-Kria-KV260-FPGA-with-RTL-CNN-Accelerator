class driver;
  virtual overlay_regs_if vif;
  mailbox #(packet) s2d_mb;

  function new(virtual overlay_regs_if vif, mailbox #(packet) s2d_mb);
    this.vif = vif;
    this.s2d_mb = s2d_mb;
  endfunction

  // Dua cac tin hieu master AXI-Lite ve muc nghi
  task reset();
    vif.s_axi_awaddr  <= '0;
    vif.s_axi_awvalid <= 1'b0;
    vif.s_axi_wdata   <= '0;
    vif.s_axi_wstrb   <= '0;
    vif.s_axi_wvalid  <= 1'b0;
    vif.s_axi_bready  <= 1'b0;
    vif.s_axi_araddr  <= '0;
    vif.s_axi_arvalid <= 1'b0;
    vif.s_axi_rready  <= 1'b0;
  endtask

  // Kenh AW: cho aw_dly chu ky, dat dia chi, giu valid toi khi bat tay
  task drive_aw(packet p);
    repeat (p.aw_dly) @(posedge vif.clk);
    vif.s_axi_awaddr  <= p.addr;
    vif.s_axi_awvalid <= 1'b1;
    do @(posedge vif.clk); while (!(vif.s_axi_awvalid && vif.s_axi_awready));
    vif.s_axi_awvalid <= 1'b0;
  endtask

  // Kenh W: cho w_dly chu ky, dat du lieu va wstrb, giu valid toi khi bat tay
  task drive_w(packet p);
    repeat (p.w_dly) @(posedge vif.clk);
    vif.s_axi_wdata  <= p.data;
    vif.s_axi_wstrb  <= p.wstrb;
    vif.s_axi_wvalid <= 1'b1;
    do @(posedge vif.clk); while (!(vif.s_axi_wvalid && vif.s_axi_wready));
    vif.s_axi_wvalid <= 1'b0;
  endtask

  // Giao dich ghi: AW va W chay song song, sau do nhan phan hoi B
  task drive_write(packet p);
    fork
      drive_aw(p);
      drive_w(p);
    join
    repeat (p.b_dly) @(posedge vif.clk);
    vif.s_axi_bready <= 1'b1;
    do @(posedge vif.clk); while (!(vif.s_axi_bvalid && vif.s_axi_bready));
    vif.s_axi_bready <= 1'b0;
  endtask

  // Giao dich doc: kenh AR roi nhan du lieu R
  task drive_read(packet p);
    repeat (p.aw_dly) @(posedge vif.clk);
    vif.s_axi_araddr  <= p.addr;
    vif.s_axi_arvalid <= 1'b1;
    do @(posedge vif.clk); while (!(vif.s_axi_arvalid && vif.s_axi_arready));
    vif.s_axi_arvalid <= 1'b0;
    repeat (p.r_dly) @(posedge vif.clk);
    vif.s_axi_rready <= 1'b1;
    do @(posedge vif.clk); while (!(vif.s_axi_rvalid && vif.s_axi_rready));
    vif.s_axi_rready <= 1'b0;
  endtask

  // Lay goi tu stimulus va thuc hien tung giao dich
  task run();
    packet pkt;
    reset();
    wait(vif.rst_n == 1'b1);
    @(posedge vif.clk);
    forever begin
      s2d_mb.get(pkt);
      if (pkt.kind == AXI_WR) drive_write(pkt);
      else                    drive_read(pkt);
      $display("%0t [DRIVER]: Done %s", $time, pkt.req2s());
    end
  endtask
endclass
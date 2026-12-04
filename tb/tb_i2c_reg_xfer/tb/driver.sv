class driver;
  virtual i2c_reg_xfer_if vif;
  mailbox #(packet) s2d_mb;
  mailbox #(packet) d2r_mb;

  function new(virtual i2c_reg_xfer_if vif, mailbox #(packet) s2d_mb, mailbox #(packet) d2r_mb);
    this.vif = vif;
    this.s2d_mb = s2d_mb;
    this.d2r_mb = d2r_mb;
  endfunction

  task reset();
    vif.req_valid   <= 1'b0;
    vif.req_dev     <= '0;
    vif.req_wr_len  <= '0;
    vif.req_wr_data <= '0;
    vif.req_rd_len  <= '0;
  endtask

  // Lay goi, dat len cong, cho bat tay tai canh clock, bao goi cho responder
  task run();
    packet pkt;
    reset();
    wait(vif.rst_n == 1'b1);
    forever begin
      s2d_mb.get(pkt);
      vif.req_valid   <= 1'b1;
      vif.req_dev     <= pkt.dev;
      vif.req_wr_len  <= pkt.wr_len;
      vif.req_wr_data <= pkt.wr_data;
      vif.req_rd_len  <= pkt.rd_len;
      
      do @(posedge vif.clk); while (!(vif.req_valid && vif.req_ready));
      d2r_mb.put(pkt);
      
      $display("%0t [DRIVER]: Request accepted: %s", $time, pkt.req2s());
      if (s2d_mb.num() == 0) vif.req_valid <= 1'b0;
    end
  endtask
endclass
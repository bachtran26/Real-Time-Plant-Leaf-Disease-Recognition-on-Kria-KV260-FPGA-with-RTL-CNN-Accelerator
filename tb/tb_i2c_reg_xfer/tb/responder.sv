// Responder: dong vai i2c_master_byte gia, ready ngau nhien, tra loi sau 1..lat_max chu ky, NACK theo nack_idx cua goi
class responder;
  virtual i2c_reg_xfer_if vif;
  mailbox #(packet) d2r_mb;
  int rdy_pct = 60;
  int lat_max = 10;

  function new(virtual i2c_reg_xfer_if vif, mailbox #(packet) d2r_mb);
    this.vif = vif;
    this.d2r_mb = d2r_mb;
  endfunction

  task reset();
    vif.m_cmd_ready <= 1'b0;
    vif.m_rsp_valid <= 1'b0;
    vif.m_rsp_nack  <= 1'b0;
    vif.m_rsp_rdata <= '0;
  endtask

  task run();
    packet cur;
    bit    pend, is_rd;
    int    cnt, idx, n_rd;
    reset();
    wait(vif.rst_n == 1'b1);
    forever begin
      @(posedge vif.clk);
      vif.m_rsp_valid <= 1'b0;
      if (pend) begin
        if (cnt == 0) begin
          vif.m_rsp_valid <= 1'b1;
          vif.m_rsp_nack  <= (cur != null) && (idx == cur.nack_idx);
          if (is_rd && cur != null && n_rd < 2) begin
            vif.m_rsp_rdata <= cur.rd_bytes[n_rd];
            n_rd++;
          end else vif.m_rsp_rdata <= 8'h00;
          pend = 1'b0;
        end else cnt--;
      end
      if (vif.m_cmd_valid && vif.m_cmd_ready) begin
        if (vif.m_cmd_start && !vif.m_cmd_wdata[0]) begin
          if (!d2r_mb.try_get(cur)) cur = null;
          idx = 0; n_rd = 0;
        end else idx++;
        pend  = 1'b1;
        is_rd = vif.m_cmd_read;
        cnt   = $urandom_range(0, lat_max - 1);
      end
      vif.m_cmd_ready <= ($urandom_range(99) < rdy_pct);
    end
  endtask
endclass
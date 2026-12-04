class monitor;
  virtual i2c_reg_xfer_if vif;
  mailbox #(packet) m2s_mb;
  int err_cnt;
  int n_seen;

  function new(virtual i2c_reg_xfer_if vif, mailbox #(packet) m2s_mb);
    this.vif = vif;
    this.m2s_mb = m2s_mb;
  endfunction

  function void perr(string m);
    err_cnt++;
    $display("%0t [MONITOR]: PROTOCOL ERROR: %s", $time, m);
  endfunction

  task run();
    packet  p;
    cmd_t   cur, held;
    bit     held_v, done_d, outstanding;
    longint cyc;
    forever begin
      @(posedge vif.clk);
      cyc++;
      if (vif.rst_n !== 1'b1) continue;
      cur = {vif.m_cmd_start, vif.m_cmd_write, vif.m_cmd_read, vif.m_cmd_stop, vif.m_cmd_nack, vif.m_cmd_wdata};

      if (held_v && (!vif.m_cmd_valid || cur !== held)) perr("lenh byte doi khi chua co m_cmd_ready");
      held_v = vif.m_cmd_valid && !vif.m_cmd_ready;
      held   = cur;
      if (vif.done && done_d) perr("done dai hon 1 chu ky");
      done_d = vif.done;
      if (vif.req_ready && (vif.m_cmd_valid || vif.done)) perr("req_ready = 1 khi dang ban");

      if (vif.req_valid && vif.req_ready) begin
        if (p != null) perr("nhan yeu cau moi khi giao dich cu chua done");
        p = new();
        p.id      = n_seen++;
        p.dev     = vif.req_dev;
        p.wr_len  = vif.req_wr_len;
        p.wr_data = vif.req_wr_data;
        p.rd_len  = vif.req_rd_len;
        p.t_acc   = cyc;
      end
      if (vif.m_cmd_valid && vif.m_cmd_ready) begin
        if (outstanding) perr("gui lenh moi khi lenh truoc chua co phan hoi (chong lenh)");
        outstanding = 1'b1;
        if (p == null) perr("gui lenh byte khi khong co giao dich");
        else           p.cmd_q.push_back(cur);
      end
      if (vif.m_rsp_valid) begin
        outstanding = 1'b0;
        if (p != null) begin
          p.rsp_nack_q.push_back(vif.m_rsp_nack);
          p.rsp_rdata_q.push_back(vif.m_rsp_rdata);
        end
      end
      if (vif.done) begin
        if (p == null) perr("done khi khong co giao dich");
        else begin
          p.done_err = vif.done_err;
          p.rd_data  = vif.rd_data;
          p.t_done   = cyc;
          m2s_mb.put(p);
          p = null;
        end
      end
    end
  endtask
endclass
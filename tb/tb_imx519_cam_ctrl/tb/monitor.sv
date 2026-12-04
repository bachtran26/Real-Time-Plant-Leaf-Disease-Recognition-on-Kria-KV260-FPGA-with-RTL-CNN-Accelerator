class monitor;
  virtual imx519_cam_ctrl_if vif;
  mailbox #(i2c_trans) m2s_mb;

  function new(virtual imx519_cam_ctrl_if vif, mailbox #(i2c_trans) m2s_mb);
    this.vif = vif;
    this.m2s_mb = m2s_mb;
  endfunction

  // Doc lien tiep cac byte 9 bit tren canh len cua SCL; byte dau sau START/RESTART la byte dia chi
  task read_bytes(i2c_trans tr);
    bit       first = 1'b1;
    bit [7:0] b;
    forever begin
      for (int i = 0; i < 8; i++) begin
        @(posedge vif.scl);
        b = {b[6:0], (vif.sda === 1'b0) ? 1'b0 : 1'b1};
      end
      @(posedge vif.scl);
      tr.data.push_back(b);
      tr.ack.push_back(vif.sda === 1'b0);
      tr.is_addr.push_back(first);
      first = 1'b0;
    end
  endtask

  task run();
    i2c_trans tr;
    bit       got_stop;
    forever begin
      @(negedge vif.sda iff vif.scl === 1'b1);
      tr = new();
      tr.t_start = $realtime;
      got_stop = 1'b0;
      while (!got_stop) begin
        fork
          read_bytes(tr);
          begin @(posedge vif.sda iff vif.scl === 1'b1); got_stop = 1'b1; end
          begin @(negedge vif.sda iff vif.scl === 1'b1); end
        join_any
        disable fork;
      end
      tr.t_stop = $realtime;
      $display("%0t [MONITOR]: dev 0x%02h:%s", $time, tr.dev(), tr.sprint());
      m2s_mb.put(tr);
    end
  endtask
endclass
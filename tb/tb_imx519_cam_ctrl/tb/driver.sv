class driver;
  virtual imx519_cam_ctrl_if vif;
  mailbox #(packet) s2d_mb;
  int n_drv;

  function new(virtual imx519_cam_ctrl_if vif, mailbox #(packet) s2d_mb);
    this.vif = vif;
    this.s2d_mb = s2d_mb;
  endfunction

  // Dua cac tin hieu lenh ve muc nghi
  task reset_sig();
    vif.start        = 1'b0;
    vif.stream_en    = 1'b0;
    vif.focus_valid  = 1'b0;
    vif.focus_pos    = 12'd0;
    vif.reg_wr_valid = 1'b0;
    vif.reg_wr_addr  = 16'h0;
    vif.reg_wr_data  = 8'h0;
  endtask

  task drive(packet pkt);
    @(vif.drv_cb);
    case (pkt.kind)
      CMD_START: begin
        vif.drv_cb.start <= 1'b1;
        repeat (pkt.hold) @(vif.drv_cb);
        vif.drv_cb.start <= 1'b0;
      end
      CMD_STREAM: begin
        vif.drv_cb.stream_en <= pkt.stream_en;
      end
      CMD_FOCUS: begin
        vif.drv_cb.focus_pos   <= pkt.focus_pos;
        vif.drv_cb.focus_valid <= 1'b1;
        repeat (pkt.hold) @(vif.drv_cb);
        vif.drv_cb.focus_valid <= 1'b0;
      end
      CMD_REGWR: begin
        vif.drv_cb.reg_wr_addr  <= pkt.reg_addr;
        vif.drv_cb.reg_wr_data  <= pkt.reg_data;
        vif.drv_cb.reg_wr_valid <= 1'b1;
        repeat (pkt.hold) @(vif.drv_cb);
        vif.drv_cb.reg_wr_valid <= 1'b0;
      end
      default: repeat (pkt.hold) @(vif.drv_cb);
    endcase
    @(vif.drv_cb);
  endtask

  task run();
    packet pkt;
    reset_sig();
    forever begin
      s2d_mb.get(pkt);
      pkt.display("DRIVER");
      drive(pkt);
      n_drv++;
    end
  endtask
endclass
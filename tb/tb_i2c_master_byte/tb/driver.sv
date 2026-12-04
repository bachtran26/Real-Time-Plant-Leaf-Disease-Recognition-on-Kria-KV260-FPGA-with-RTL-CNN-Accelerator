// Driver: lay goi tu stimulus va dua len cong lenh cua DUT theo bat tay valid/ready
class driver;
  virtual i2c_master_byte_if vif;
  mailbox #(packet) s2d_mb;

  function new(virtual i2c_master_byte_if vif, mailbox #(packet) s2d_mb);
    this.vif = vif;
    this.s2d_mb = s2d_mb;
  endfunction

  task reset_sig();
    vif.cmd_valid = 1'b0;
    vif.cmd_start = 1'b0;
    vif.cmd_write = 1'b0;
    vif.cmd_read  = 1'b0;
    vif.cmd_stop  = 1'b0;
    vif.cmd_nack  = 1'b0;
    vif.cmd_wdata = 8'h00;
  endtask

  task drive(packet pkt);
    @(vif.drv_cb);
    while (!vif.drv_cb.cmd_ready) @(vif.drv_cb);
    vif.drv_cb.cmd_valid <= 1'b1;
    vif.drv_cb.cmd_start <= pkt.start;
    vif.drv_cb.cmd_write <= pkt.write;
    vif.drv_cb.cmd_read  <= pkt.read;
    vif.drv_cb.cmd_stop  <= pkt.stop;
    vif.drv_cb.cmd_nack  <= pkt.nack;
    vif.drv_cb.cmd_wdata <= pkt.wdata;
    @(vif.drv_cb);
    vif.drv_cb.cmd_valid <= 1'b0;
    do @(vif.drv_cb); while (!vif.drv_cb.rsp_valid);
  endtask

  task run();
    packet pkt;
    reset_sig();
    forever begin
      s2d_mb.get(pkt);
      pkt.display("DRIVER");
      drive(pkt);
    end
  endtask
endclass
// Monitor: bat lenh luc bat tay, giai ma byte tren bus I2C va lay phan hoi rsp cua DUT
class monitor;
  virtual i2c_master_byte_if vif;
  mailbox #(packet) m2s_mb;

  function new(virtual i2c_master_byte_if vif, mailbox #(packet) m2s_mb);
    this.vif = vif;
    this.m2s_mb = m2s_mb;
  endfunction

  // Doc 8 bit du lieu va bit thu 9 tren cac canh len cua SCL, dem so bit da doc
  task read_bus(packet pkt);
    for (int i = 0; i < 8; i++) begin
      @(posedge vif.scl);
      pkt.bus_data = {pkt.bus_data[6:0], (vif.sda === 1'b0) ? 1'b0 : 1'b1};
      pkt.bus_nbit++;
    end
    @(posedge vif.scl);
    pkt.bus_ack = (vif.sda === 1'b0);
    pkt.bus_nbit++;
  endtask

  task run();
    packet pkt;
    forever begin
      @(vif.mon_cb iff (vif.mon_cb.cmd_valid && vif.mon_cb.cmd_ready));
      pkt = new(vif.mon_cb.cmd_start, 
                vif.mon_cb.cmd_write, 
                vif.mon_cb.cmd_read,
                vif.mon_cb.cmd_stop, 
                vif.mon_cb.cmd_nack, 
                vif.mon_cb.cmd_wdata);
      
      fork: READ_I2C_BUS
        begin
          if (pkt.start) @(negedge vif.sda iff vif.scl === 1'b1);
          if (pkt.write || pkt.read) read_bus(pkt);
        end
      join_none

      @(vif.mon_cb iff vif.mon_cb.rsp_valid);
      
      disable READ_I2C_BUS;
      
      pkt.rdata    = vif.mon_cb.rsp_rdata;
      pkt.rsp_nack = vif.mon_cb.rsp_nack;
      pkt.display("MONITOR");
      m2s_mb.put(pkt);
    end
  endtask
endclass
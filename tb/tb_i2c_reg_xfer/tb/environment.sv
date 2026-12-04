class environment;
  virtual i2c_reg_xfer_if vif;
  stimulus   sti;
  driver     drv;
  responder  rsp;
  monitor    mon;
  scoreboard sco;

  mailbox #(packet) s2d_mb;
  mailbox #(packet) d2r_mb;
  mailbox #(packet) m2s_mb;

  function new(virtual i2c_reg_xfer_if vif);
    this.vif = vif;

    s2d_mb = new();
    d2r_mb = new();
    m2s_mb = new();

    sti = new(s2d_mb);
    drv = new(this.vif, s2d_mb, d2r_mb);
    rsp = new(this.vif, d2r_mb);
    mon = new(this.vif, m2s_mb);
    sco = new(m2s_mb);
  endfunction

  task run();
    fork
      sti.run();
      drv.run();
      rsp.run();
      mon.run();
      sco.run();
    join
  endtask
endclass
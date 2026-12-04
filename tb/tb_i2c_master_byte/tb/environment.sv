class environment;
  virtual i2c_master_byte_if vif;
  stimulus   sti;
  driver     drv;
  monitor    mon;
  scoreboard sco;

  mailbox #(packet) s2d_mb;
  mailbox #(packet) m2s_mb;

  function new(virtual i2c_master_byte_if vif);
    this.vif = vif;

    s2d_mb = new();
    m2s_mb = new();

    sti = new(s2d_mb);
    drv = new(this.vif,s2d_mb);
    mon = new(this.vif,m2s_mb);
    sco = new(m2s_mb);
  endfunction

  task run();
    fork
      sti.run();
      drv.run();
      mon.run();
      sco.run();
    join
  endtask
endclass
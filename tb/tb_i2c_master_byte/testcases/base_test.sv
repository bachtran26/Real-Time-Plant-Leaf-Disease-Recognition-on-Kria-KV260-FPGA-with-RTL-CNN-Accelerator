class base_test;
  virtual i2c_master_byte_if vif;
  environment env;
  int err_cnt;
  int n_sent;

  int      n_start, n_stop;
  realtime t_edge, min_low, max_low, min_high;

  function new();
  endfunction

  function void env_build();
    env = new(vif);
  endfunction

  // Kiem mot dieu kien, sai thi tang err_cnt
  function void check(bit c, string msg);
    if (!c) begin 
      err_cnt++; 
      $display("%0t [TEST]: FAIL %s", $time, msg); 
    end
    else begin
      $display("%0t [TEST]: PASS %s", $time, msg);
    end
  endfunction

  // Tao mot goi lenh va day vao stimulus
  function void send(bit start, bit write, bit read, bit stop, bit nack, bit [7:0] wdata);
    packet pkt = new(start, write, read, stop, nack, wdata);
    env.sti.send_pkt(pkt);
    n_sent++;
  endfunction

  // Cho scoreboard nhan du tat ca goi da gui
  task wait_done();
    wait (env.sco.n_pkt == n_sent);
  endtask

  // Do tLOW, tHIGH cua SCL va dem START/STOP tren bus
  task bus_watch();
    t_edge = 0; min_low = 1.0e12; max_low = 0; min_high = 1.0e12; n_start = 0; n_stop = 0;
    fork
      forever begin
        @(vif.scl);
        if (t_edge > 0) begin
          if (vif.scl === 1'b1 && ($realtime - t_edge) < min_low)  min_low  = $realtime - t_edge;
          if (vif.scl === 1'b1 && ($realtime - t_edge) > max_low)  max_low  = $realtime - t_edge;
          if (vif.scl === 1'b0 && ($realtime - t_edge) < min_high) min_high = $realtime - t_edge;
        end
        t_edge = $realtime;
      end
      forever begin
        @(vif.sda);
        if (vif.scl === 1'b1 && !vif.tb_sda_low) begin
          if (vif.sda === 1'b0) n_start++;
          else                  n_stop++;
        end
      end
    join_none
  endtask

  // Check bus free, master release SCL/SDA, bus_active = 0
  function bit bus_free();
    return !vif.bus_active && vif.scl === 1'b1 && vif.sda === 1'b1 && !vif.scl_drv && !vif.sda_drv;
  endfunction

  // Sub testcase override this
  virtual task run_scenario();
  endtask

  task run_test();
    wait(vif.rst_n == 1);
    run_scenario();
    #100ns;
  endtask

  task run();
    env_build();
    
    fork
      env.run();
      run_test();
    join_any

    #1us;
    $display("%0t [BASE_TEST]: End Simulation",$time);
    env.sco.err_report(err_cnt);
    $finish;
  endtask;

endclass
class base_test;
  virtual i2c_reg_xfer_if vif;
  environment env;
  int err_cnt;
  int n_sent;

  function new();
  endfunction

  function void env_build();
    env = new(vif);
  endfunction

  virtual task run_scenario();
  endtask

  function void send(packet p);
    env.sti.send_pkt(p);
    n_sent++;
  endfunction

  task wait_all();
    while (env.sco.n_checked < n_sent) @(env.sco.checked_ev);
  endtask

  task send_wait(packet p);
    send(p);
    wait_all();
  endtask

  function packet last();
    return env.sco.hist[env.sco.hist.size() - 1];
  endfunction

  function void check(bit c, string m);
    if (!c) begin
      err_cnt++;
      $display("%0t [TEST]: FAIL: %s", $time, m);
    end else $display("%0t [TEST]: PASS: %s", $time, m);
  endfunction

  // Cho reset, chay kich ban, cho het giao dich
  task run_test();
    wait(vif.rst_n == 1);
    run_scenario();
    wait_all();
    #100ns;
  endtask

  task run();
    env_build();

    fork
      env.run();
      run_test();
    join_any

    #1us;
    $display("%0t [BASE_TEST]: End Simulation", $time);
    check(env.sco.n_checked == n_sent, $sformatf("so giao dich hoan tat %0d / da gui %0d (khong mat yeu cau)", env.sco.n_checked, n_sent));
    check(env.mon.err_cnt == 0, $sformatf("monitor giao thuc: %0d loi", env.mon.err_cnt));
    env.sco.err_report(err_cnt);
    $finish;
  endtask

endclass
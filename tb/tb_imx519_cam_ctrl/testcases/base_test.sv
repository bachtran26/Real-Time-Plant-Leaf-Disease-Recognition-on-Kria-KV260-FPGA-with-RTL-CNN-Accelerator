class base_test;
  virtual imx519_cam_ctrl_if vif;
  environment env;
  int err_cnt;
  int n_sent;

  int      n_start, n_stop;
  realtime t_edge, min_low, max_low, min_high;
  logic [23:0] gold [0:ROM_WORDS-1];

  function new();
  endfunction

  function void env_build();
    env = new(vif);
  endfunction

  // Kiem mot dieu kien, sai thi tang err_cnt
  function void check(bit c, string msg);
    if (!c) begin err_cnt++; $display("%0t [TEST]: FAIL %s", $time, msg); end
    else              $display("%0t [TEST]: PASS %s", $time, msg);
  endfunction

  // Day mot goi lenh vao stimulus
  function void send(packet pkt);
    env.sti.send_pkt(pkt);
    n_sent++;
  endfunction

  // Xung start giu hold chu ky
  function void send_start(int hold = 2000);
    packet pkt = new(CMD_START, hold);
    send(pkt);
  endfunction

  // Dat muc stream_en
  function void send_stream(bit en);
    packet pkt = new(CMD_STREAM);
    pkt.stream_en = en;
    send(pkt);
  endfunction

  // Gui vi tri lens, giu focus_valid hold chu ky
  function void send_focus(bit [11:0] pos, int hold = 1);
    packet pkt = new(CMD_FOCUS, hold);
    pkt.focus_pos = pos;
    send(pkt);
  endfunction

  // Gui lenh ghi thanh ghi sensor, giu reg_wr_valid hold chu ky
  function void send_regwr(bit [15:0] addr, bit [7:0] data, int hold = 1);
    packet pkt = new(CMD_REGWR, hold);
    pkt.reg_addr = addr;
    pkt.reg_data = data;
    send(pkt);
  endfunction

  // Cho driver dua het cac goi da gui
  task wait_driven();
    wait (env.drv.n_drv == n_sent);
  endtask

  // Cho FSM bat dau va ket thuc khoi tao (init_done hoac error)
  task wait_init();
    wait (vif.busy);
    wait (!vif.busy && (vif.init_done || vif.error));
    repeat (5) @(posedge vif.clk);
  endtask

  // Cho cac lenh da gui chay xong va DUT san sang nhan lenh moi
  task wait_ready();
    wait_driven();
    repeat (5) @(posedge vif.clk);
    while (!vif.cmd_ready) @(posedge vif.clk);
    repeat (5) @(posedge vif.clk);
  endtask

  // Nap ROM chuan tu file .mem de so sanh
  function void load_gold();
    $readmemh(MEM_FILE, gold);
  endfunction

  // Do tLOW, tHIGH cua SCL va dem START (ca RESTART) / STOP tren bus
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
        if (vif.scl === 1'b1) begin
          if (vif.sda === 1'b0) n_start++;
          else                  n_stop++;
        end
      end
    join_none
  endtask

  // Bus ranh: SCL = SDA = 1 va DUT tha ca hai chan
  function bit bus_free();
    return vif.scl === 1'b1 && vif.sda === 1'b1 && vif.scl_t === 1'b1 && vif.sda_t === 1'b1;
  endfunction

  // Chay truoc khi tha reset: test con dung de cau hinh model hoac kiem gia tri trong reset
  virtual task pre_reset();
  endtask

  // Sub testcase override this
  virtual task run_scenario();
  endtask

  task run_test();
    pre_reset();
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
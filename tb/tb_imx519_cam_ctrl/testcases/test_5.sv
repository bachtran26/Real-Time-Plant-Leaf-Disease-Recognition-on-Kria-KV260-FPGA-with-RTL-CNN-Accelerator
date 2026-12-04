// Test 5 (TC-05): sensor tra chip ID sai 0x0577 -> err_code = 3, thu lai MAX_RETRY lan, cam_en tat roi bat, cuoi cung ERROR
class test_5 extends base_test;

  int      n_cam_on;
  realtime t_cam_off, t_off_max;

  function new();
    super.new();
  endfunction

  // Truoc reset: doi chip ID cua model sensor
  virtual task pre_reset();
    vif.tb_chip_id = 16'h0577;
  endtask

  // Kich ban: dem so lan cam_en bat, do thoi gian tat giua hai lan, kiem ERROR, sua chip ID roi start lai
  virtual task run_scenario();
    n_cam_on = 0; t_off_max = 0;
    fork
      forever begin
        @(posedge vif.cam_en);
        n_cam_on++;
        if (t_cam_off > 0 && $realtime - t_cam_off > t_off_max) t_off_max = $realtime - t_cam_off;
        @(negedge vif.cam_en);
        t_cam_off = $realtime;
      end
    join_none
    wait_init();

    check(vif.error && !vif.init_done && vif.err_code == 4'd3 && vif.dbg_state == 4'd12,
          $sformatf("TC-05 error = 1, err_code = %0d (mong doi 3 = sai chip ID), dbg_state = ERROR", vif.err_code));
    check(vif.chip_id == 16'h0577, $sformatf("TC-05 chip_id doc duoc = 0x%04h", vif.chip_id));
    check(env.sco.n_dev(MUX_ADDR) == MAX_RETRY + 1,
          $sformatf("TC-05 thu lai %0d lan: PCA9546 duoc ghi %0d lan", MAX_RETRY, env.sco.n_dev(MUX_ADDR)));
    check(env.sco.n_dev(SENSOR_ADDR) == MAX_RETRY + 1, "TC-05 chi doc chip ID, khong ghi ROM xuong sensor");
    check(n_cam_on == MAX_RETRY + 1 && !vif.cam_en, $sformatf("TC-05 cam_en bat %0d lan, cuoi cung tat", n_cam_on));
    check(t_off_max >= (RETRY_US + PWR_OFF_US) * 1000.0,
          $sformatf("TC-05 cam_en tat %0.0f ns giua hai lan thu (>= RETRY_US + PWR_OFF_US)", t_off_max));
    check(!vif.cmd_ready && !vif.busy, "TC-05 o ERROR: khong nhan lenh, busy = 0");

    vif.tb_chip_id = 16'h0519;
    send_start(20);
    wait_init();
    check(vif.init_done && !vif.error && vif.err_code == 4'd0 && vif.chip_id == 16'h0519,
          "TC-05 sua chip ID roi xung start: khoi tao lai thanh cong, err_code ve 0");
  endtask

endclass
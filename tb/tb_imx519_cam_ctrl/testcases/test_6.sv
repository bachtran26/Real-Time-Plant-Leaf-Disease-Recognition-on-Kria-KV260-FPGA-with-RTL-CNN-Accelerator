// Test 6 (TC-06): khong co AK7375 -> vcm_err = 1 nhung van vao READY, lenh focus bi bo qua, stream van chay
class test_6 extends base_test;

  function new();
    super.new();
  endfunction

  // Truoc reset: rut AK7375 khoi bus
  virtual task pre_reset();
    vif.tb_vcm_present = 1'b0;
  endtask

  // Kich ban: cho khoi tao, kiem NACK o AK7375, gui focus va stream roi kiem phan ung
  virtual task run_scenario();
    bit [7:0] exp[$];
    int       n0;
    i2c_trans last;
    wait_init();

    check(vif.init_done && !vif.error && vif.vcm_err && vif.err_code == 4'd0,
          "TC-06 init_done = 1, error = 0, vcm_err = 1, err_code = 0");
    check(vif.dbg_state == 4'd9 && vif.cmd_ready, "TC-06 van vao READY, cmd_ready = 1");
    check(env.sco.rcv_q.size() == ROM_WORDS + 3,
          $sformatf("TC-06 %0d giao dich: khong gui POSITION sau khi AK7375 NACK", env.sco.rcv_q.size()));
    last = env.sco.rcv_q[env.sco.rcv_q.size() - 1];
    exp = {{VCM_ADDR, 1'b0}};
    check(last.match(exp) && !last.ack[0], $sformatf("TC-06 dia chi AK7375 bi NACK roi STOP:%s", last.sprint()));

    n0 = env.sco.rcv_q.size();
    send_focus(12'd2000, 1);
    wait_ready();
    check(env.sco.rcv_q.size() == n0 && vif.cmd_ready, "TC-06 lenh focus bi bo qua, khong co giao dich, van READY");

    send_stream(1'b1);
    wait_ready();
    exp = {{SENSOR_ADDR, 1'b0}, 8'h01, 8'h00, 8'h01};
    check(env.sco.rcv_q.size() == n0 + 1 && env.sco.rcv_q[n0].match(exp) && vif.streaming,
          "TC-06 stream van bat duoc: 0x0100 = 0x01, streaming = 1");
  endtask

endclass
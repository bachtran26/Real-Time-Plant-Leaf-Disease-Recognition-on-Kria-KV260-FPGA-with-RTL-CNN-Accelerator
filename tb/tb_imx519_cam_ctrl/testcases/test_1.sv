// Test 1 (TC-01): khoi tao day du - PCA9546 = 0x04, doc chip ID, 367 lenh khop ROM, bat AK7375, init_done = 1
class test_1 extends base_test;

  function new();
    super.new();
  endfunction

  // Kich ban: cho khoi tao xong roi so tung giao dich tren bus voi thu tu mong doi
  virtual task run_scenario();
    bit [7:0] exp[$];
    int       mism = 0;
    load_gold();
    wait_init();

    check(vif.init_done && !vif.error && vif.err_code == 4'd0 && !vif.vcm_err,
          "TC-01 init_done = 1, error = 0, err_code = 0, vcm_err = 0");
    check(vif.chip_id == 16'h0519, $sformatf("TC-01 chip_id = 0x%04h (mong doi 0x0519)", vif.chip_id));
    check(env.sco.rcv_q.size() == ROM_WORDS + 4,
          $sformatf("TC-01 so giao dich I2C = %0d (mong doi %0d)", env.sco.rcv_q.size(), ROM_WORDS + 4));
    if (env.sco.rcv_q.size() != ROM_WORDS + 4) return;

    exp = {{MUX_ADDR, 1'b0}, 8'h04};
    check(env.sco.rcv_q[0].match(exp) && env.sco.rcv_q[0].all_ack(), "TC-01 PCA9546 duoc ghi 0x04 (kenh 2)");

    exp = {{SENSOR_ADDR, 1'b0}, 8'h00, 8'h16, {SENSOR_ADDR, 1'b1}, 8'h05, 8'h19};
    check(env.sco.rcv_q[1].match(exp) && env.sco.rcv_q[1].n_addr() == 2 &&
          env.sco.rcv_q[1].ack[4] == 1'b1 && env.sco.rcv_q[1].ack[5] == 1'b0,
          $sformatf("TC-01 doc chip ID 0x0016 bang RESTART, byte cuoi NACK:%s", env.sco.rcv_q[1].sprint()));

    for (int i = 0; i < ROM_WORDS; i++) begin
      exp = {{SENSOR_ADDR, 1'b0}, gold[i][23:16], gold[i][15:8], gold[i][7:0]};
      if (!(env.sco.rcv_q[2 + i].match(exp) && env.sco.rcv_q[2 + i].all_ack())) begin
        if (mism < 5) $display("   lech #%0d: nhan%s, mong doi %04h=%02h", i, env.sco.rcv_q[2 + i].sprint(),
                              gold[i][23:8], gold[i][7:0]);
        mism++;
      end
    end
    check(mism == 0, $sformatf("TC-01 %0d lenh ghi sensor khop ROM ca thu tu lan gia tri (%0d lech)", ROM_WORDS, mism));

    exp = {{VCM_ADDR, 1'b0}, 8'h02, 8'h00};
    check(env.sco.rcv_q[ROM_WORDS + 2].match(exp) && env.sco.rcv_q[ROM_WORDS + 2].all_ack(),
          "TC-01 AK7375 CONT (0x02) = 0x00: bat VCM");
    exp = {{VCM_ADDR, 1'b0}, 8'h00, 8'(VCM_INIT_POS >> 4), 8'((VCM_INIT_POS & 15) << 4)};
    check(env.sco.rcv_q[ROM_WORDS + 3].match(exp) && env.sco.rcv_q[ROM_WORDS + 3].all_ack(),
          $sformatf("TC-01 AK7375 POSITION = %0d << 4", VCM_INIT_POS));

    check(env.sco.reg_val(SENSOR_ADDR, 16'h0100) == 8'h00, "TC-01 sensor van standby (0x0100 = 0x00)");
    check(vif.cmd_ready && !vif.busy && vif.cam_en && !vif.streaming && vif.dbg_state == 4'd9,
          "TC-01 vao READY: cmd_ready = 1, busy = 0, cam_en = 1, streaming = 0");
  endtask

endclass
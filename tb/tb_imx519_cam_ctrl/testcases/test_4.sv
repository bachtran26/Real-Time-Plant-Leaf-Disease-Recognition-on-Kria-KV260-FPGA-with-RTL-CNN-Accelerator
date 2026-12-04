// Test 4 (TC-04): ghi thanh ghi 0x0601 luc chay; lenh focus toi khi dang ghi, lenh ghi toi khi dang focus deu duoc thuc hien
class test_4 extends base_test;

  function new();
    super.new();
  endfunction

  // Kich ban: ghi 0x0601 = 0x02 (focus 200 toi luc ban), roi focus 500 (ghi 0x0601 = 0x00 toi luc ban)
  virtual task run_scenario();
    bit [7:0] exp[$];
    int       n0;
    bit       focus_busy, regwr_busy;
    wait_init();

    n0 = env.sco.rcv_q.size();
    fork
      begin
        @(posedge vif.focus_valid); focus_busy = !vif.cmd_ready && vif.dbg_state == 4'd13;
        @(posedge vif.reg_wr_valid); regwr_busy = !vif.cmd_ready && vif.dbg_state == 4'd8;
      end
    join_none
    send_regwr(16'h0601, 8'h02, 300);
    send_focus(12'd200, 1);
    wait_ready();
    send_focus(12'd500, 300);
    send_regwr(16'h0601, 8'h00, 1);
    wait_ready();

    check(focus_busy, "TC-04 lenh focus 200 toi trong luc DUT dang ghi thanh ghi (C_REGWR)");
    check(regwr_busy, "TC-04 lenh ghi 0x0601 = 0x00 toi trong luc DUT dang gui focus (C_VCM_POS)");
    check(env.sco.rcv_q.size() == n0 + 4,
          $sformatf("TC-04 %0d giao dich (mong doi 4: ghi, focus, focus, ghi)", env.sco.rcv_q.size() - n0));
    if (env.sco.rcv_q.size() < n0 + 4) return;
    exp = {{SENSOR_ADDR, 1'b0}, 8'h06, 8'h01, 8'h02};
    check(env.sco.rcv_q[n0].match(exp) && env.sco.rcv_q[n0].all_ack(), "TC-04 sensor nhan 0x0601 = 0x02 (colour bars)");
    exp = {{VCM_ADDR, 1'b0}, 8'h00, 8'h0C, 8'h80};
    check(env.sco.rcv_q[n0 + 1].match(exp), "TC-04 lenh focus 200 den luc ban van duoc thuc hien sau do");
    exp = {{VCM_ADDR, 1'b0}, 8'h00, 8'h1F, 8'h40};
    check(env.sco.rcv_q[n0 + 2].match(exp), "TC-04 focus 500 duoc gui");
    exp = {{SENSOR_ADDR, 1'b0}, 8'h06, 8'h01, 8'h00};
    check(env.sco.rcv_q[n0 + 3].match(exp) && env.sco.rcv_q[n0 + 3].all_ack(),
          "TC-04 lenh ghi den luc ban van duoc thuc hien: 0x0601 = 0x00");
    check(vif.err_code == 4'd0 && vif.cmd_ready, "TC-04 err_code = 0, quay ve READY");
  endtask

endclass
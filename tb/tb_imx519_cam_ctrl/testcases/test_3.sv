// Test 3 (TC-03): dat vi tri lens 3000, giu focus_valid lau hon ca giao dich I2C nhung chi sinh 1 lenh AK7375
class test_3 extends base_test;

  function new();
    super.new();
  endfunction

  // Kich ban: giu focus_valid 4000 clk (200 us) roi kiem so giao dich va gia tri POSITION
  virtual task run_scenario();
    bit [7:0] exp[$];
    int       n0;
    wait_init();

    n0 = env.sco.rcv_q.size();
    send_focus(12'd3000, 4000);
    wait_ready();
    exp = {{VCM_ADDR, 1'b0}, 8'h00, 8'hBB, 8'h80};
    check(env.sco.rcv_q.size() == n0 + 1,
          $sformatf("TC-03 giu focus_valid 200 us: %0d giao dich AK7375 (mong doi 1)", env.sco.rcv_q.size() - n0));
    if (env.sco.rcv_q.size() > n0)
      check(env.sco.rcv_q[n0].match(exp) && env.sco.rcv_q[n0].all_ack(),
            $sformatf("TC-03 AK7375 POSITION = 3000 << 4:%s", env.sco.rcv_q[n0].sprint()));
    check({env.sco.reg_val(VCM_ADDR, 16'h0), env.sco.reg_val(VCM_ADDR, 16'h1)} == 16'(3000 << 4),
          "TC-03 thanh ghi 0x00/0x01 cua AK7375 = 0xBB80");
    check(vif.cmd_ready && vif.err_code == 4'd0, "TC-03 quay ve READY, err_code = 0");
  endtask

endclass
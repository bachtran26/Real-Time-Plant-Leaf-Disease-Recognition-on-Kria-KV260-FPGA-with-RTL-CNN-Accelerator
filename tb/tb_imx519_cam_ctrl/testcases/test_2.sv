// Test 2 (TC-02): bat stream roi tat, sensor nhan 0x0100 = 1 roi 0, moi lan dung 1 giao dich
class test_2 extends base_test;

  function new();
    super.new();
  endfunction

  // Kich ban: sau khoi tao, doi stream_en 0 -> 1 -> 0 va kiem giao dich ghi 0x0100
  virtual task run_scenario();
    bit [7:0] exp[$];
    int       n0;
    wait_init();

    n0 = env.sco.rcv_q.size();
    send_stream(1'b1);
    wait_ready();
    exp = {{SENSOR_ADDR, 1'b0}, 8'h01, 8'h00, 8'h01};
    check(env.sco.rcv_q.size() == n0 + 1 && env.sco.rcv_q[n0].match(exp) && env.sco.rcv_q[n0].all_ack(),
          "TC-02 stream on: dung 1 giao dich ghi 0x0100 = 0x01");
    check(vif.streaming && env.sco.reg_val(SENSOR_ADDR, 16'h0100) == 8'h01, "TC-02 streaming = 1, sensor 0x0100 = 0x01");

    n0 = env.sco.rcv_q.size();
    send_stream(1'b0);
    wait_ready();
    exp = {{SENSOR_ADDR, 1'b0}, 8'h01, 8'h00, 8'h00};
    check(env.sco.rcv_q.size() == n0 + 1 && env.sco.rcv_q[n0].match(exp) && env.sco.rcv_q[n0].all_ack(),
          "TC-02 stream off: dung 1 giao dich ghi 0x0100 = 0x00");
    check(!vif.streaming && env.sco.reg_val(SENSOR_ADDR, 16'h0100) == 8'h00, "TC-02 streaming = 0, sensor 0x0100 = 0x00");
    check(vif.err_code == 4'd0 && vif.cmd_ready, "TC-02 err_code = 0, quay ve READY");
  endtask

endclass
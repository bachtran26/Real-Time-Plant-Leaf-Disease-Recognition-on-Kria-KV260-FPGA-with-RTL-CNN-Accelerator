// Test 4 (TC-04): gui dia chi 0x50 khong co slave, DUT phai bao rsp_nack = 1 roi phat STOP
class test_4 extends base_test;

  function new();
    super.new();
  endfunction

  // Kich ban: dia chi sai, kiem NACK, giu bus cho lenh STOP, sau STOP bus ranh
  virtual task run_scenario();
    send(1, 1, 0, 0, 0, {7'h50, 1'b0});
    wait_done();
    check(env.sco.rcv_q[0].rsp_nack == 1'b1, "TC-04 dia chi 0x50 khong co slave: rsp_nack = 1");
    check(vif.bus_active == 1'b1, "TC-04 sau NACK master van giu bus, cho lenh STOP");
    send(0, 0, 0, 1, 0, 8'h00);
    wait_done();
    repeat (20) @(posedge vif.clk);
    check(bus_free(), "TC-04 phat STOP, bus ranh");
    send(1, 1, 0, 0, 0, {7'h1A, 1'b0});
    send(0, 1, 0, 1, 0, 8'h01);
    wait_done();
    check(env.sco.n_nack == 1, "TC-04 lenh sau do toi slave 0x1A van ACK binh thuong");
  endtask

endclass
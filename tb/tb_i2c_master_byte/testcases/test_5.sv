// Test 5 (TC-05): slave 0x1B keo gian SCL 3 us sau moi ACK, master phai cho SCL len moi dem tiep
class test_5 extends base_test;

  function new();
    super.new();
  endfunction

  // Kich ban: ghi 0x77 vao 0x02 cua slave keo gian, doc lai, kiem thoi gian SCL bi giu va tHIGH
  virtual task run_scenario();
    bus_watch();
    send(1, 1, 0, 0, 0, {7'h1B, 1'b0});
    send(0, 1, 0, 0, 0, 8'h02);
    send(0, 1, 0, 1, 0, 8'h77);
    send(1, 1, 0, 0, 0, {7'h1B, 1'b0});
    send(0, 1, 0, 0, 0, 8'h02);
    send(1, 1, 0, 0, 0, {7'h1B, 1'b1});
    send(0, 0, 1, 1, 1, 8'h00);
    wait_done();
    check(env.sco.n_nack == 0 && env.sco.n_abort == 0, "TC-05 qua slave keo gian: khong NACK, khong huy lenh");
    check(env.sco.rcv_q[6].rdata == 8'h77, $sformatf("TC-05 doc lai 0x%02h (mong doi 0x77)", env.sco.rcv_q[6].rdata));
    check(max_low >= 3000.0, $sformatf("TC-05 SCL bi slave giu thap %0.0f ns >= 3000 ns", max_low));
    check(min_high >= 2.0 * TQ_NS - TCLK_NS, $sformatf("TC-05 sau khi tha van du tHIGH = %0.1f ns", min_high));
  endtask

endclass
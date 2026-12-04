// Test 2 (TC-02): START, ghi dia chi 0x1A, con tro 0x05, du lieu 0xA5, STOP; kiem dang song SCL/SDA
class test_2 extends base_test;

  function new();
    super.new();
  endfunction

  // Kich ban: ghi 3 byte, kiem ACK, so START/STOP, tLOW/tHIGH va bus ranh sau STOP
  virtual task run_scenario();
    bus_watch();
    send(1, 1, 0, 0, 0, {7'h1A, 1'b0});
    send(0, 1, 0, 0, 0, 8'h05);
    send(0, 1, 0, 1, 0, 8'hA5);
    wait_done();
    repeat (20) @(posedge vif.clk);
    check(env.sco.n_nack == 0, "TC-02 slave ACK ca 3 byte");
    check(n_start == 1 && n_stop == 1, "TC-02 dung 1 START, 1 STOP, SDA chi doi khi SCL thap");
    check(min_low >= 2.0 * TQ_NS - TCLK_NS && min_high >= 2.0 * TQ_NS - TCLK_NS,
          $sformatf("TC-02 tLOW min = %0.1f ns, tHIGH min = %0.1f ns >= 2/4 chu ky SCL", min_low, min_high));
    check(bus_free(), "TC-02 bus ranh sau STOP");
  endtask

endclass
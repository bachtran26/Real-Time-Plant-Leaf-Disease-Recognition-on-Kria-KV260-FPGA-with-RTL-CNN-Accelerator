// Test 3 (TC-03): ghi 0xA5, 0x3C vao 0x05, 0x06 roi RESTART doc lai 2 byte, byte dau ACK, byte cuoi NACK
class test_3 extends base_test;

  function new();
    super.new();
  endfunction

  // Kich ban: ghi du lieu, dat con tro, RESTART doc, kiem rdata va bit thu 9
  virtual task run_scenario();
    packet r0, r1;
    send(1, 1, 0, 0, 0, {7'h1A, 1'b0});
    send(0, 1, 0, 0, 0, 8'h05);
    send(0, 1, 0, 0, 0, 8'hA5);
    send(0, 1, 0, 1, 0, 8'h3C);
    send(1, 1, 0, 0, 0, {7'h1A, 1'b0});
    send(0, 1, 0, 0, 0, 8'h05);
    send(1, 1, 0, 0, 0, {7'h1A, 1'b1});
    send(0, 0, 1, 0, 0, 8'h00);
    send(0, 0, 1, 1, 1, 8'h00);
    wait_done();
    r0 = env.sco.rcv_q[7];
    r1 = env.sco.rcv_q[8];
    check(env.sco.n_nack == 0, "TC-03 slave ACK moi byte ghi va dia chi doc");
    check(r0.rdata == 8'hA5 && r1.rdata == 8'h3C,
          $sformatf("TC-03 doc duoc 0x%02h, 0x%02h (mong doi 0xA5, 0x3C)", r0.rdata, r1.rdata));
    check(r0.bus_ack == 1'b1 && r1.bus_ack == 1'b0, "TC-03 bit thu 9: byte dau ACK, byte cuoi NACK theo cmd_nack");
    repeat (20) @(posedge vif.clk);
    check(bus_free(), "TC-03 bus ranh sau STOP");
  endtask

endclass
// Test 7 (TC-07): nhieu 3 ns tren SDA khi SCL thap va xung SCL ngan nam giua hai canh clk
class test_7 extends base_test;

  function new();
    super.new();
  endfunction

  // Kich ban: ghi co nhieu vao 2 slave, doc lai khong nhieu, kiem du lieu va so START/STOP
  virtual task run_scenario();
    bus_watch();
    send(1, 1, 0, 0, 0, {7'h1A, 1'b0});
    send(0, 1, 0, 0, 0, 8'h09);
    send(0, 1, 0, 1, 0, 8'h5A);
    fork
      wait_done();
      repeat (20) begin
        @(negedge vif.scl);
        #(TQ_NS * 0.5 * 1ns);
        vif.tb_sda_low = 1'b1;
        #3ns;
        vif.tb_sda_low = 1'b0;
      end
    join

    send(1, 1, 0, 0, 0, {7'h1B, 1'b0});
    send(0, 1, 0, 0, 0, 8'h03);
    send(0, 1, 0, 1, 0, 8'h66);
    fork
      wait_done();
      while (env.sco.n_pkt < n_sent) begin
        @(posedge vif.clk);
        #(TCLK_NS * 0.3 * 1ns);
        vif.tb_scl_glitch = 1'b1;
        #(TCLK_NS * 0.3 * 1ns);
        vif.tb_scl_glitch = 1'b0;
        #300ns;
      end
    join

    send(1, 1, 0, 0, 0, {7'h1A, 1'b0});
    send(0, 1, 0, 0, 0, 8'h09);
    send(1, 1, 0, 0, 0, {7'h1A, 1'b1});
    send(0, 0, 1, 1, 1, 8'h00);
    send(1, 1, 0, 0, 0, {7'h1B, 1'b0});
    send(0, 1, 0, 0, 0, 8'h03);
    send(1, 1, 0, 0, 0, {7'h1B, 1'b1});
    send(0, 0, 1, 1, 1, 8'h00);
    wait_done();
    repeat (20) @(posedge vif.clk);

    check(env.sco.n_nack == 0 && env.sco.n_abort == 0, "TC-07 co nhieu: khong NACK, khong huy lenh");
    check(env.sco.rcv_q[9].rdata == 8'h5A && env.sco.rcv_q[13].rdata == 8'h66,
          $sformatf("TC-07 doc lai 0x%02h, 0x%02h (mong doi 0x5A, 0x66)", env.sco.rcv_q[9].rdata, env.sco.rcv_q[13].rdata));
    check(n_start == 6 && n_stop == 4, $sformatf("TC-07 %0d START, %0d STOP (mong doi 6, 4): khong co START/STOP gia", n_start, n_stop));
    check(bus_free(), "TC-07 bus ranh sau STOP cuoi");
  endtask

endclass
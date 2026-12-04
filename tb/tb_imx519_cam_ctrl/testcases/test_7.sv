// Test 7 (TC-07): kiem bus I2C qua khoi tao va cac lenh luc chay: START/STOP hop le, tLOW/tHIGH dat chuan Fast-mode, bus ranh
class test_7 extends base_test;

  function new();
    super.new();
  endfunction

  // Kich ban: do bus tu sau reset, chay khoi tao, stream, focus, ghi thanh ghi roi kiem so lieu do
  virtual task run_scenario();
    int n_addr_tot = 0;
    bus_watch();
    wait_init();
    send_stream(1'b1);
    send_focus(12'd2500, 1);
    send_regwr(16'h0601, 8'h01, 1);
    send_stream(1'b0);
    wait_ready();
    repeat (50) @(posedge vif.clk);

    foreach (env.sco.rcv_q[i]) n_addr_tot += env.sco.rcv_q[i].n_addr();
    check(n_start == n_addr_tot && n_stop == env.sco.n_trans,
          $sformatf("TC-07 %0d START (ca RESTART), %0d STOP cho %0d giao dich: khong co START/STOP thua",
                    n_start, n_stop, env.sco.n_trans));
    check(env.sco.err_cnt == 0, "TC-07 moi giao dich ket thuc bang STOP, master khong gui tiep sau NACK");
    check(min_low >= 1300.0 - 1.0, $sformatf("TC-07 tLOW min = %0.1f ns >= 1300 ns (Fast-mode)", min_low));
    check(min_high >= 600.0, $sformatf("TC-07 tHIGH min = %0.1f ns >= 600 ns (Fast-mode)", min_high));
    check(min_low + min_high >= 1.0e9 / I2C_HZ, $sformatf("TC-07 chu ky SCL ngan nhat %0.1f ns >= %0.1f ns (<= 400 kHz)",
          min_low + min_high, 1.0e9 / I2C_HZ));
    check(max_low >= 3000.0, $sformatf("TC-07 sensor keo gian SCL %0.0f ns, master cho dung", max_low));
    check(bus_free(), "TC-07 bus ranh khi ket thuc: SCL = SDA = 1, DUT tha ca hai chan");
  endtask

endclass
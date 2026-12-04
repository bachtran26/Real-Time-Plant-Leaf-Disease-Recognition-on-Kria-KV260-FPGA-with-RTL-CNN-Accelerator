// Test 6 (TC-06): testbench giu SCL thap 35 us > STRETCH_TO_US, DUT phai huy lenh, tha bus, bao NACK
class test_6 extends base_test;

  function new();
    super.new();
  endfunction

  // Kich ban: dang ghi byte thi giu SCL, kiem thoi diem huy, bus duoc tha, sau do bus dung lai binh thuong
  virtual task run_scenario();
    realtime t_hold, t_abort;
    send(1, 1, 0, 0, 0, {7'h1A, 1'b0});
    wait_done();
    fork
      begin
        @(negedge vif.scl);
        #(TQ_NS * 1.5 * 1ns);
        vif.tb_scl_low = 1'b1;
        t_hold = $realtime;
        #((STRETCH_TO_US * 1000.0 + 15000.0) * 1ns);
        vif.tb_scl_low = 1'b0;
      end
    join_none
    send(0, 1, 0, 0, 0, 8'h11);
    wait_done();
    t_abort = $realtime;
    check(env.sco.rcv_q[1].rsp_nack == 1'b1 && env.sco.n_abort == 1, "TC-06 lenh bi huy, rsp_nack = 1");
    check(vif.tb_scl_low && (t_abort - t_hold) >= STRETCH_TO_US * 1000.0 && (t_abort - t_hold) <= STRETCH_TO_US * 1000.0 + 1000.0,
          $sformatf("TC-06 huy sau %0.0f ns, trong luc SCL van bi giu (gioi han %0d us)", t_abort - t_hold, STRETCH_TO_US));
    repeat (5) @(posedge vif.clk);
    check(!vif.scl_drv && !vif.sda_drv && !vif.bus_active, "TC-06 master tha ca SCL va SDA, bus_active = 0");
    wait (!vif.tb_scl_low);
    repeat (20) @(posedge vif.clk);
    send(1, 0, 0, 1, 0, 8'h00);
    send(1, 1, 0, 0, 0, {7'h1A, 1'b0});
    send(0, 1, 0, 1, 0, 8'h01);
    wait_done();
    repeat (20) @(posedge vif.clk);
    check(env.sco.n_nack == 1 && bus_free(), "TC-06 sau khi SCL duoc tha, lenh moi toi 0x1A ACK, bus ranh");
  endtask

endclass
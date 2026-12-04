// Test 0: gia tri mac dinh cua moi cong ra trong reset, sau reset tu khoi dong (AUTO_START) voi cam_en = 0
class test_0 extends base_test;

  function new();
    super.new();
  endfunction

  // Kiem mot tin hieu bang gia tri mong doi
  function void chk(string name, logic [15:0] act, logic [15:0] exp);
    check(act === exp, $sformatf("TC-00 %s = 0x%0h (mong doi 0x%0h)", name, act, exp));
  endfunction

  // Trong reset: tat ca co trang thai = 0, khong keo SCL/SDA, bus ranh
  virtual task pre_reset();
    repeat (10) @(posedge vif.clk);
    check(vif.rst_n === 1'b0, "TC-00 dang trong reset");
    chk("cmd_ready", vif.cmd_ready, 1'b0);
    chk("cam_en",    vif.cam_en,    1'b0);
    chk("busy",      vif.busy,      1'b0);
    chk("init_done", vif.init_done, 1'b0);
    chk("streaming", vif.streaming, 1'b0);
    chk("error",     vif.error,     1'b0);
    chk("vcm_err",   vif.vcm_err,   1'b0);
    chk("err_code",  vif.err_code,  4'd0);
    chk("chip_id",   vif.chip_id,   16'h0000);
    chk("dbg_state", vif.dbg_state, 4'd0);
    chk("iic_scl_t", vif.scl_t,     1'b1);
    chk("iic_sda_t", vif.sda_t,     1'b1);
    chk("iic_scl_o", vif.scl_o,     1'b0);
    chk("iic_sda_o", vif.sda_o,     1'b0);
    chk("scl",       vif.scl,       1'b1);
    chk("sda",       vif.sda,       1'b1);
  endtask

  // Sau reset: FSM tu vao PWR_OFF, cam_en giu 0 du PWR_OFF_US roi moi bat
  virtual task run_scenario();
    realtime t_rst;
    t_rst = $realtime;
    repeat (3) @(posedge vif.clk);
    check(vif.busy === 1'b1 && vif.dbg_state === 4'd1 && vif.cam_en === 1'b0,
          "TC-00 sau reset tu khoi dong: busy = 1, dbg_state = PWR_OFF, cam_en = 0");
    wait (vif.cam_en === 1'b1);
    check($realtime - t_rst >= PWR_OFF_US * 1000.0,
          $sformatf("TC-00 cam_en bat sau %0.0f ns >= PWR_OFF_US = %0d us", $realtime - t_rst, PWR_OFF_US));
    check(env.sco.n_trans == 0 && bus_free(), "TC-00 chua co giao dich I2C nao truoc khi cap nguon camera");
  endtask

endclass
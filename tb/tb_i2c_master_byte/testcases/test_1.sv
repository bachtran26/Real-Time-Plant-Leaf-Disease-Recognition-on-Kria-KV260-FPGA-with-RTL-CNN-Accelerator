// Test 1: kiem gia tri mac dinh cua cac cong ra sau reset khi chua co lenh
class test_1 extends base_test;
  function new();
    super.new();
  endfunction

  function void check(string name, logic [7:0] act, logic [7:0] exp);
    if (act !== exp) begin
      err_cnt++; $display("%0t [TEST]: ERROR %s = 0x%02h, EXPECT 0x%02h", $time, name, act, exp);
    end else
      $display("%0t [TEST]: OK %s = 0x%02h", $time, name, act);
  endfunction

  virtual task run_scenario();
    repeat (10) @(posedge vif.clk);
    check("cmd_ready",  vif.cmd_ready,  1'b1);
    check("rsp_valid",  vif.rsp_valid,  1'b0);
    check("rsp_nack",   vif.rsp_nack,   1'b0);
    check("rsp_rdata",  vif.rsp_rdata,  8'h00);
    check("scl_drv",    vif.scl_drv,    1'b0);
    check("sda_drv",    vif.sda_drv,    1'b0);
    check("bus_active", vif.bus_active, 1'b0);
    check("scl",        vif.scl,        1'b1);
    check("sda",        vif.sda,        1'b1);
  endtask
endclass
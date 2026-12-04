// TC-03: SCALE chi nhan 1..8: ghi 0 kep ve 1, ghi lon hon 8 kep ve 8, chi xet 4 bit thap
class test_3 extends base_test;

  function new();
    super.new();
  endfunction

  // Kich ban TC-03: ghi tung gia tri, doc lai va kiem cong cfg_scale
  virtual task run_scenario();
    bit [31:0] wv [] = '{32'h0, 32'hF, 32'h9, 32'h8, 32'h1, 32'h5, 32'hFFFF_FFF0, 32'h0000_0013};
    bit [3:0]  ev [] = '{4'd1,  4'd8,  4'd8,  4'd8,  4'd1,  4'd5,  4'd1,         4'd3};
    bit [31:0] v;
    int        bad;

    write(A_SCALE, 32'h0);
    read(A_SCALE, v);
    check(v == 1 && vif.cfg_scale == 4'd1, $sformatf("TC-03 SCALE = 0 -> doc %0d, cfg_scale = %0d (mong doi 1)", v, vif.cfg_scale));

    write(A_SCALE, 32'hF);
    read(A_SCALE, v);
    check(v == 8 && vif.cfg_scale == 4'd8, $sformatf("TC-03 SCALE = 15 -> doc %0d, cfg_scale = %0d (mong doi 8)", v, vif.cfg_scale));

    bad = 0;
    foreach (wv[k]) begin
      write(A_SCALE, wv[k]);
      read(A_SCALE, v);
      if (v != ev[k] || vif.cfg_scale != ev[k]) begin
        $display("%0t [TEST]:   ghi 0x%08h: doc %0d, cfg_scale = %0d, expected %0d", $time, wv[k], v, vif.cfg_scale, ev[k]);
        bad++;
      end
    end
    check(bad == 0, "TC-03 bang gia tri 0, 15, 9, 8, 1, 5, 0xFFFFFFF0, 0x13 -> 1, 8, 8, 8, 1, 5, 1, 3");

    bad = 0;
    for (int s = 0; s < 16; s++) begin
      write(A_SCALE, s);
      read(A_SCALE, v);
      if (v != reg_wr_val(10, s) || v < 1 || v > 8) bad++;
    end
    check(bad == 0, "TC-03 quet du 16 gia tri 4 bit: SCALE luon nam trong 1..8");
  endtask

endclass
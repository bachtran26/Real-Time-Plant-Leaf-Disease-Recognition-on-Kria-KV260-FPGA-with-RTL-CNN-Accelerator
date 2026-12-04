// TC-02: ghi roi doc lai tung thanh ghi cau hinh, wstrb[0] = 0, ghi vao thanh ghi chi doc / dia chi trong, giao dich ngau nhien
class test_2 extends base_test;

  function new();
    super.new();
  endfunction

  // Kich ban TC-02
  virtual task run_scenario();
    bit [31:0] d, v, expv [N_CFG];
    int        bad;
    packet     p;

    for (int i = 0; i < N_CFG; i++) expv[i] = reg_rst(i);

    bad = 0;
    for (int i = 0; i < N_CFG; i++) begin
      d = $urandom();
      if (i == 10) d = ($urandom() & 32'hFFFF_FFF0) | $urandom_range(1, 8);
      write(i * 4, d);
      expv[i] = reg_wr_val(i, d);
      read(i * 4, v);
      if (v !== expv[i] || cfg_port(i) !== expv[i]) begin
        $display("%0t [TEST]:   %s ghi 0x%08h: doc 0x%08h, cong 0x%0h, expected 0x%0h", $time, reg_name(i), d, v, cfg_port(i), expv[i]);
        bad++;
      end
    end
    check(bad == 0, "TC-02 ghi 32 bit ngau nhien vao 11 thanh ghi: doc lai va cong cfg_* dung, bit thua bi cat");

    bad = 0;
    for (int i = 0; i < N_CFG; i++) begin
      read(i * 4, v);
      if (v !== expv[i]) bad++;
    end
    check(bad == 0, "TC-02 doc lai ca 11 thanh ghi sau khi ghi het: khong thanh ghi nao bi ghi de nham");

    bad = 0;
    for (int i = 0; i < N_CFG; i++) begin
      write(i * 4, 32'h0);
      read(i * 4, v);
      if (v !== reg_wr_val(i, 32'h0)) bad++;
      write(i * 4, 32'hFFFF_FFFF);
      read(i * 4, v);
      if (v !== reg_wr_val(i, 32'hFFFF_FFFF)) bad++;
      expv[i] = reg_wr_val(i, 32'hFFFF_FFFF);
    end
    check(bad == 0, "TC-02 ghi toan 0 roi toan 1: moi bit hop le deu ghi duoc ca hai muc");

    write(A_BOX_X0, 32'h0000_0123, 4'b1110);
    read(A_BOX_X0, v);
    check(v == expv[1] && vif.cfg_box_x0 == expv[1], "TC-02 wstrb[0] = 0: lenh ghi bi bo qua, BOX_X0 giu gia tri cu");

    write(A_STATUS, 32'hFFFF_FFFF);
    write(A_FRAMES, 32'hFFFF_FFFF);
    write(12'h34, 32'hFFFF_FFFF);
    write(12'hFC, 32'hFFFF_FFFF);
    bad = 0;
    for (int i = 0; i < N_CFG; i++) if (cfg_port(i) !== expv[i]) bad++;
    read(12'h34, v);
    check(bad == 0 && v == 32'h0 && env.sco.err_cnt == 0,
          "TC-02 ghi vao STATUS, FRAMES va dia chi trong: khong doi thanh ghi nao, BRESP = OKAY, doc dia chi trong = 0");

    for (int k = 0; k < 200; k++) begin
      p = new();
      if (!p.randomize() with { addr < 12'h40; wstrb dist {4'hF := 8, [4'h0:4'hE] := 2}; })
        $display("%0t [TEST]: randomize loi", $time);
      send(p);
    end
    wait_all();
    check(env.sco.err_cnt == 0, "TC-02 200 giao dich ghi/doc ngau nhien, do tre kenh AW/W/B/AR/R ngau nhien: khop mo hinh");
  endtask

endclass
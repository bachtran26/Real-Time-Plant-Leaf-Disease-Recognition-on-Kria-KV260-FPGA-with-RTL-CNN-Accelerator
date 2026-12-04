// TC-01: ghi 1-4 byte du lieu ngau nhien, them bien wr_len = 0 (chi do dia chi) va 5..7 (cat con 4 byte)
class test_1 extends base_test;

  function new();
    super.new();
  endfunction

  // Kich ban TC-01
  virtual task run_scenario();
    packet p;
    int bad;
    bad = 0;
    for (int rep = 0; rep < 3; rep++) begin
      for (int n = 1; n <= 4; n++) begin
        p = new();
        if (!p.randomize() with { wr_len == n; rd_len == 0; }) $fatal(1, "randomize failed");
        send_wait(p);
        if (last().cmd_q.size() != n + 1 || last().done_err || !last().cmd_q[n][9]) bad++;
      end
    end
    check(bad == 0, "TC-01 ghi 1..4 byte: START + dia chi, n byte tu MSB, STOP o byte cuoi, done = 1, done_err = 0");

    bad = 0;
    p = new();
    void'(p.randomize());
    p.wr_len = 0; p.rd_len = 0;
    send_wait(p);
    if (packet::q2s(last().cmd_q) != {"[S W ", $sformatf("%02h", {p.dev, 1'b0}), "][P]"}) bad++;
    for (int n = 5; n <= 7; n++) begin
      p = new();
      void'(p.randomize());
      p.wr_len = n; p.rd_len = 0;
      send_wait(p);
      if (last().cmd_q.size() != 5) bad++;
    end
    check(bad == 0, "TC-01 bien: wr_len = 0 -> [S W addr][P]; wr_len = 5..7 -> chi ghi 4 byte");
  endtask

endclass
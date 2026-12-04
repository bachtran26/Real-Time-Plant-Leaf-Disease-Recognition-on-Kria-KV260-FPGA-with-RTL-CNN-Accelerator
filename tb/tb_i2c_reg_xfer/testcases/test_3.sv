// TC-03: NACK o byte dia chi ghi va o byte dia chi doc sau RESTART: phat STOP, done_err = 1
class test_3 extends base_test;

  function new();
    super.new();
  endfunction

  // Kich ban TC-03
  virtual task run_scenario();
    packet p;
    int bad;
    bad = 0;
    for (int n = 0; n <= 4; n++) begin
      p = new();
      if (!p.randomize() with { wr_len == n; }) $fatal(1, "randomize failed");
      p.nack_idx = 0;
      send_wait(p);
      if (last().cmd_q.size() != 2 || last().cmd_q[1] != CMD_STOP || !last().done_err) bad++;
    end
    check(bad == 0, "TC-03 NACK dia chi ghi (wr_len 0..4): chi [S W addr][P], khong gui byte ghi, done_err = 1");

    bad = 0;
    p = new();
    if (!p.randomize() with { wr_len == 2; rd_len == 2; }) $fatal(1, "randomize failed");
    p.nack_idx = 3;
    send_wait(p);
    if (last().cmd_q.size() != 5 || last().cmd_q[4] != CMD_STOP || !last().done_err) bad++;
    check(bad == 0, "TC-03 NACK dia chi doc sau RESTART: khong doc, phat STOP, done_err = 1");

    p = new();
    if (!p.randomize() with { wr_len == 1; rd_len == 0; }) $fatal(1, "randomize failed");
    send_wait(p);
    check(!last().done_err, "TC-03 giao dich OK ngay sau giao dich loi: done_err ve 0");
  endtask

endclass
// TC-04: NACK o byte ghi thu k: dung ngay, khong gui byte sau, STOP rieng neu byte do chua mang STOP
class test_4 extends base_test;

  function new();
    super.new();
  endfunction

  // Kich ban TC-04
  virtual task run_scenario();
    packet p;
    int bad;
    bad = 0;
    for (int k = 1; k <= 3; k++) begin
      p = new();
      if (!p.randomize() with { wr_len == 4; rd_len == 0; }) $fatal(1, "randomize failed");
      p.nack_idx = k;
      send_wait(p);
      if (last().cmd_q.size() != k + 2 || last().cmd_q[k + 1] != CMD_STOP || !last().done_err) bad++;
    end
    check(bad == 0, "TC-04 NACK o byte ghi 1, 2, 3 trong 4: dung ngay, khong gui byte sau, phat STOP, done_err = 1");

    bad = 0;
    p = new();
    if (!p.randomize() with { wr_len == 4; rd_len == 0; }) $fatal(1, "randomize failed");
    p.nack_idx = 4;
    send_wait(p);
    if (last().cmd_q.size() != 5 || !last().cmd_q[4][9] || !last().done_err) bad++;
    p = new();
    if (!p.randomize() with { wr_len == 2; rd_len == 2; }) $fatal(1, "randomize failed");
    p.nack_idx = 2;
    send_wait(p);
    if (last().cmd_q.size() != 4 || last().cmd_q[3] != CMD_STOP || !last().done_err) bad++;
    check(bad == 0, "TC-04 NACK o byte ghi cuoi: da co STOP thi ket thuc; neu con doc thi khong RESTART, phat STOP, done_err = 1");
  endtask

endclass
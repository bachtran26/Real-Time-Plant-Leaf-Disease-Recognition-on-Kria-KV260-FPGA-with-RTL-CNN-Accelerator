// TC-02: ghi 2 byte con tro roi doc 2 byte; kiem RESTART khong co STOP truoc va rd_data dung byte slave tra
class test_2 extends base_test;

  function new();
    super.new();
  endfunction

  // Kich ban TC-02
  virtual task run_scenario();
    packet p, h;
    int bad;
    bad = 0;
    for (int rep = 0; rep < 4; rep++) begin
      p = new();
      if (!p.randomize() with { wr_len == 2; rd_len == 2; }) $fatal(1, "randomize failed");
      send_wait(p);
      h = last();
      if (h.cmd_q.size() != 6)                                  bad++;
      else if (!h.cmd_q[3][12] || h.cmd_q[3][7:0] != {p.dev, 1'b1}) bad++;
      else if (h.cmd_q[0][9] || h.cmd_q[1][9] || h.cmd_q[2][9])  bad++;
      else if (h.cmd_q[4][8] || !h.cmd_q[5][8] || !h.cmd_q[5][9]) bad++;
      if (h.rd_data != {p.rd_bytes[0], p.rd_bytes[1]} || h.done_err) bad++;
    end
    check(bad == 0, "TC-02 ghi 2 + doc 2: RESTART (S W addr|1) khong STOP truoc, byte dau ACK, byte cuoi NACK + STOP, rd_data = {byte0, byte1}");

    bad = 0;
    p = new();
    if (!p.randomize() with { wr_len == 2; rd_len == 1; }) $fatal(1, "randomize failed");
    send_wait(p);
    if (last().rd_data != {8'h00, p.rd_bytes[0]}) bad++;
    p = new();
    if (!p.randomize() with { wr_len == 0; rd_len == 2; }) $fatal(1, "randomize failed");
    send_wait(p);
    if (last().cmd_q.size() != 4 || last().rd_data != {p.rd_bytes[0], p.rd_bytes[1]}) bad++;
    check(bad == 0, "TC-02 bien: doc 1 byte -> rd_data = {00, byte0}; wr_len = 0 doc 2 -> [S W addr][S W addr|1][R A][R N P]");
  endtask

endclass
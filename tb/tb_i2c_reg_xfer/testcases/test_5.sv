// TC-05: yeu cau moi ngay khi xong: giu req_valid lien tuc, khong mat yeu cau, khong chong giao dich
class test_5 extends base_test;

  function new();
    super.new();
  endfunction

  // Kich ban TC-05
  virtual task run_scenario();
    packet p [3];
    packet h [$];
    int    n0, bad;

    env.rsp.rdy_pct = 100;
    env.rsp.lat_max = 3;
    n0 = env.sco.n_checked;
    foreach (p[i]) begin
      p[i] = new();
      if (!p[i].randomize() with { wr_len == 1; rd_len == 0; }) $fatal(1, "randomize failed");
    end
    p[1].nack_idx = 0;
    p[2].rd_len   = 1;
    foreach (p[i]) send(p[i]);
    wait_all();
    h = env.sco.hist[n0 : n0 + 2];
    check(h[1].t_acc - h[0].t_done == 1 && h[2].t_acc - h[1].t_done == 1,
          "TC-05 yeu cau ke tiep duoc nhan ngay chu ky IDLE sau done (khong mat, khong cho them)");
    check(h[0].done_err == 0 && h[1].done_err == 1 && h[2].done_err == 0 && h[2].rd_data == {8'h00, p[2].rd_bytes[0]},
          "TC-05 done_err 0 / 1 / 0: co loi xoa khi nhan yeu cau moi, rd_data dung");

    env.rsp.rdy_pct = 60;
    env.rsp.lat_max = 10;
    n0 = env.sco.n_checked;
    for (int i = 0; i < 8; i++) begin
      packet q;
      q = new();
      if (!q.randomize()) $fatal(1, "randomize failed");
      if ($urandom_range(2) == 0) q.nack_idx = $urandom_range(q.wr_len);
      send(q);
    end
    wait_all();
    bad = 0;
    for (int i = n0 + 1; i < env.sco.n_checked; i++)
      if (env.sco.hist[i].t_acc - env.sco.hist[i - 1].t_done != 1) bad++;
    check(bad == 0 && env.sco.n_checked - n0 == 8, "TC-05 8 yeu cau ngau nhien noi nhau (co NACK): du 8 done, moi yeu cau nhan ngay sau done truoc");
  endtask

endclass
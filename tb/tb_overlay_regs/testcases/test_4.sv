// TC-04: doc STATUS = {15'd0, have, logit, class} va FRAMES dung voi sts_* dua vao, ghi khong lam doi
class test_4 extends base_test;

  function new();
    super.new();
  endfunction

  // Dat sts_*, doc STATUS va FRAMES, so voi gia tri ghep mong doi
  task chk_sts(bit have, bit [7:0] cls, bit [7:0] logit, bit [31:0] frames, ref int bad);
    bit [31:0] st, fr, e;
    set_sts(have, cls, logit, frames);
    read(A_STATUS, st);
    read(A_FRAMES, fr);
    e = {15'd0, have, logit, cls};
    if (st !== e || fr !== frames) begin
      $display("%0t [TEST]:   have=%0b class=0x%02h logit=0x%02h frames=0x%08h: STATUS 0x%08h (exp 0x%08h), FRAMES 0x%08h",
              $time, have, cls, logit, frames, st, e, fr);
      bad++;
    end
  endtask

  // Kich ban TC-04
  virtual task run_scenario();
    int        bad;
    bit [31:0] st, fr;

    bad = 0;
    chk_sts(1'b0, 8'h00, 8'h00, 32'h0000_0000, bad);
    check(bad == 0, "TC-04 sts_* = 0: STATUS = 0, FRAMES = 0");

    bad = 0;
    chk_sts(1'b1, 8'h0E, 8'h7F, 32'hDEAD_BEEF, bad);
    read(A_STATUS, st);
    check(bad == 0 && st == 32'h0001_7F0E,
          $sformatf("TC-04 have = 1, class = 14, logit = 0x7F, frames = 0xDEADBEEF: STATUS = 0x%08h (mong doi 0x00017F0E)", st));

    bad = 0;
    chk_sts(1'b1, 8'hFF, 8'hFF, 32'hFFFF_FFFF, bad);
    chk_sts(1'b0, 8'hA5, 8'h5A, 32'h0000_0001, bad);
    chk_sts(1'b1, 8'h01, 8'h80, 32'h8000_0000, bad);
    check(bad == 0, "TC-04 cac gia tri bien: STATUS[31:17] luon = 0, tung truong dung vi tri, FRAMES du 32 bit");

    set_sts(1'b1, 8'h03, 8'h44, 32'h0000_1234);
    write(A_STATUS, 32'h0000_0000);
    write(A_FRAMES, 32'h0000_0000);
    read(A_STATUS, st);
    read(A_FRAMES, fr);
    check(st == 32'h0001_4403 && fr == 32'h0000_1234, "TC-04 ghi vao STATUS / FRAMES khong doi gia tri doc (thanh ghi chi doc)");

    bad = 0;
    repeat (30) chk_sts($urandom_range(0, 1), $urandom(), $urandom(), $urandom(), bad);
    check(bad == 0, "TC-04 30 bo sts_* ngau nhien: STATUS va FRAMES luon theo ngo vao hien tai");
  endtask

endclass
class scoreboard;
  mailbox #(i2c_trans) m2s_mb;
  i2c_trans rcv_q[$];
  bit [7:0] regs[int];
  int err_cnt;
  int n_trans;
  int n_nack;

  function new(mailbox #(i2c_trans) m2s_mb);
    this.m2s_mb = m2s_mb;
  endfunction

  function void err_report(int err_cnt);
    int total_err;
    total_err = this.err_cnt + err_cnt;

    $display("------------------------------------------------------");
    if (total_err == 0) begin
      $display("%0t [SCOREBOARD]: TEST PASSED",$time);
    end else begin
      $display("%0t [SCOREBOARD]: TEST FAILED, number of error %0d",$time,total_err);
    end
    $display("------------------------------------------------------");
  endfunction

  // So byte con tro thanh ghi cua tung slave
  function int abytes(bit [6:0] dev);
    if (dev == SENSOR_ADDR) return 2;
    if (dev == VCM_ADDR)    return 1;
    return 0;
  endfunction

  // Khoa cua ban do thanh ghi: {dia chi slave, dia chi thanh ghi}
  function int key(bit [6:0] dev, bit [15:0] addr);
    return {dev, addr};
  endfunction

  // Doc gia tri thanh ghi da ghi, chua ghi tra ve 0xFF
  function bit [7:0] reg_val(bit [6:0] dev, bit [15:0] addr);
    if (regs.exists(key(dev, addr))) return regs[key(dev, addr)];
    return 8'hFF;
  endfunction

  // Dem so giao dich toi mot slave
  function int n_dev(bit [6:0] dev);
    int n = 0;
    foreach (rcv_q[i]) if (rcv_q[i].dev() == dev) n++;
    return n;
  endfunction

  // Kiem mot giao dich: NACK chi duoc o byte cuoi, ket thuc bang STOP; cap nhat ban do thanh ghi
  function void check(i2c_trans tr);
    bit [6:0]  dev;
    bit        rd;
    int        idx;
    bit [15:0] ptr;
    if (tr.data.size() == 0) begin
      err_cnt++; $display("%0t [SCOREBOARD]: ERROR giao dich rong (START roi STOP ngay)", $time);
    end
    for (int i = 0; i < tr.data.size() - 1; i++) begin
      if (!tr.ack[i]) begin
        err_cnt++; $display("%0t [SCOREBOARD]: ERROR master van gui tiep sau NACK o byte %0d", $time, i);
      end
    end
    if (!tr.all_ack()) n_nack++;
    foreach (tr.data[i]) begin
      if (tr.is_addr[i]) begin
        dev = tr.data[i][7:1];
        rd  = tr.data[i][0];
        idx = 0;
      end else if (!rd) begin
        if (idx < abytes(dev)) ptr = (idx == 0) ? {8'h00, tr.data[i]} : {ptr[7:0], tr.data[i]};
        else if (tr.ack[i]) begin
          regs[key(dev, ptr)] = tr.data[i];
          if (abytes(dev) > 0) ptr++;
        end
        idx++;
      end
    end
  endfunction

  task run();
    i2c_trans tr;
    forever begin
      m2s_mb.get(tr);
      check(tr);
      rcv_q.push_back(tr);
      n_trans++;
    end
  endtask
endclass
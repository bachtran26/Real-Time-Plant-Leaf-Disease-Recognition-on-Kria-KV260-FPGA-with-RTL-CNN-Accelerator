// Scoreboard: so phia lenh/phan hoi cua DUT voi nhung gi thuc su xuat hien tren bus I2C
class scoreboard;
  mailbox #(packet) m2s_mb;
  packet rcv_q[$];
  int err_cnt;
  int n_pkt;
  int n_nack;
  int n_abort;

  function new(mailbox #(packet) m2s_mb);
    this.m2s_mb = m2s_mb;
  endfunction

  // Bao cao tong so loi cuoi mo phong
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

  // Kiem mot goi: ghi thi byte tren bus = wdata, doc thi rdata = byte tren bus, bit 9 dung
  function void check(packet pkt);
    if ((pkt.write || pkt.read) && pkt.bus_nbit != 9) begin
      n_abort++;
      $display("%0t [SCOREBOARD]: lenh bi huy sau %0d bit, bo qua so du lieu", $time, pkt.bus_nbit);
    end else begin
      if (pkt.write) begin
        if (pkt.bus_data != pkt.wdata) begin
          err_cnt++; 
          $display("%0t [SCOREBOARD]: ERROR bus 0x%02h != wdata 0x%02h", $time, pkt.bus_data, pkt.wdata);
        end
        if (pkt.rsp_nack != !pkt.bus_ack) begin
          err_cnt++; 
          $display("%0t [SCOREBOARD]: ERROR rsp_nack %0b khong khop bit ACK tren bus", $time, pkt.rsp_nack);
        end
      end
      if (pkt.read) begin
        if (pkt.rdata != pkt.bus_data) begin
          err_cnt++; 
          $display("%0t [SCOREBOARD]: ERROR rdata 0x%02h != bus 0x%02h", $time, pkt.rdata, pkt.bus_data);
        end
        if (pkt.bus_ack != !pkt.nack) begin
          err_cnt++; 
          $display("%0t [SCOREBOARD]: ERROR bit 9 tren bus khong theo cmd_nack = %0b", $time, pkt.nack);
        end
      end
    end
    if (pkt.rsp_nack) n_nack++;
  endfunction

  task run();
    packet pkt;
    forever begin
      m2s_mb.get(pkt);
      check(pkt);
      rcv_q.push_back(pkt);
      n_pkt++;
    end
  endtask
endclass
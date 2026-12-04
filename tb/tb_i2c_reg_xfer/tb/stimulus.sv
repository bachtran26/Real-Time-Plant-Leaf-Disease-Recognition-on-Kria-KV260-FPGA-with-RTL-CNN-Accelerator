class stimulus;
  packet pkt_q[$];
  mailbox #(packet) s2d_mb;

  function new(mailbox #(packet) s2d_mb);
    this.s2d_mb = s2d_mb;
  endfunction

  function void send_pkt(packet pkt);
    pkt_q.push_back(pkt);
  endfunction

  task run();
    packet pkt;
    forever begin
      wait(pkt_q.size() > 0);
      pkt = pkt_q.pop_front();
      s2d_mb.put(pkt);
      $display("%0t [STIMULUS]: Send packet to driver: %s nack_idx=%0d", $time, pkt.req2s(), pkt.nack_idx);
    end
  endtask
endclass
// Giao dich I2C thu tren bus: tu START den STOP, moi byte kem bit ACK va co danh dau byte dia chi
class i2c_trans;
  bit [7:0] data[$];
  bit       ack[$];
  bit       is_addr[$];
  realtime  t_start, t_stop;

  // Dia chi 7 bit cua byte dia chi dau tien
  function bit [6:0] dev();
    if (data.size() == 0) return 7'h00;
    return data[0][7:1];
  endfunction

  // So byte dia chi (1 + so lan RESTART)
  function int n_addr();
    int n = 0;
    foreach (is_addr[i]) if (is_addr[i]) n++;
    return n;
  endfunction

  // So sanh chuoi byte voi chuoi mong doi
  function bit match(bit [7:0] exp[$]);
    if (data.size() != exp.size()) return 0;
    foreach (exp[i]) if (data[i] != exp[i]) return 0;
    return 1;
  endfunction

  // Tat ca byte deu duoc ACK
  function bit all_ack();
    foreach (ack[i]) if (!ack[i]) return 0;
    return 1;
  endfunction

  // Chuoi mo ta giao dich: S, byte, A/N, Sr, P
  function string sprint();
    string s = "";
    foreach (data[i]) begin
      if (is_addr[i]) begin
        if (i == 0) s = {s, "S"};
        else        s = {s, " Sr"};
      end
      s = {s, $sformatf(" %02h", data[i])};
      if (ack[i]) s = {s, "A"};
      else        s = {s, "N"};
    end
    s = {s, " P"};
    return s;
  endfunction
endclass
class packet;
  rand bit       start;
  rand bit       write;
  rand bit       read;
  rand bit       stop;
  rand bit       nack;
  rand bit [7:0] wdata;

  bit      [7:0] rdata;
  bit            rsp_nack;
  bit      [7:0] bus_data;
  bit            bus_ack;
  int            bus_nbit;

  constraint c_op { !(write && read); }

  // Tao goi voi cac truong lenh cho truoc
  function new(bit start = 0, bit write = 0, bit read = 0, bit stop = 0, bit nack = 0, bit [7:0] wdata = 8'h00);
    this.start = start;
    this.write = write;
    this.read  = read;
    this.stop  = stop;
    this.nack  = nack;
    this.wdata = wdata;
  endfunction

  // In noi dung goi
  function void display(string tag);
    $display("%0t [%s]: Start=%0b Wr=%0b Rd=%0b Stop=%0b Nack=%0b wdata=0x%02h | rdata=0x%02h rsp_nack=%0b | bus_data=0x%02h bus_ack=%0b nbit=%0d",
            $time, tag, start, write, read, stop, nack, wdata, rdata, rsp_nack, bus_data, bus_ack, bus_nbit);
  endfunction
endclass
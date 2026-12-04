// Interface noi testbench voi i2c_reg_xfer: cong yeu cau, cong ket qua va cong lenh byte sang i2c_master_byte
interface i2c_reg_xfer_if;
  logic        clk;
  logic        rst_n;

  logic        req_valid;
  logic        req_ready;
  logic [6:0]  req_dev;
  logic [2:0]  req_wr_len;
  logic [31:0] req_wr_data;
  logic [1:0]  req_rd_len;

  logic        done;
  logic        done_err;
  logic [15:0] rd_data;

  logic        m_cmd_valid;
  logic        m_cmd_ready;
  logic        m_cmd_start;
  logic        m_cmd_write;
  logic        m_cmd_read;
  logic        m_cmd_stop;
  logic        m_cmd_nack;
  logic [7:0]  m_cmd_wdata;
  logic        m_rsp_valid;
  logic [7:0]  m_rsp_rdata;
  logic        m_rsp_nack;
endinterface
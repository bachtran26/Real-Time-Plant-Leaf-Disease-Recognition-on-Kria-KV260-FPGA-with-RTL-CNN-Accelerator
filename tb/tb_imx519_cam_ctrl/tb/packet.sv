typedef enum {CMD_START, CMD_STREAM, CMD_FOCUS, CMD_REGWR, CMD_WAIT} cmd_kind_e;

class packet;
  rand cmd_kind_e kind;
  rand bit        stream_en;
  rand bit [11:0] focus_pos;
  rand bit [15:0] reg_addr;
  rand bit [7:0]  reg_data;
  rand int        hold;

  constraint c_hold { hold inside {[1:2000]}; }

  function new(cmd_kind_e kind = CMD_WAIT, int hold = 1);
    this.kind = kind;
    this.hold = hold;
  endfunction

  function void display(string tag);
    $display("%0t [%s]: %s stream_en=%0b focus=%0d reg=0x%04h data=0x%02h hold=%0d",
            $time, tag, kind.name(), stream_en, focus_pos, reg_addr, reg_data, hold);
  endfunction
endclass
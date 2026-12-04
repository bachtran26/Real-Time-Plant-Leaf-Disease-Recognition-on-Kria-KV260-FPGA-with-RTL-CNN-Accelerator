# Chạy simulation cho các testbench

Áp dụng cho từng thư mục: `tb_i2c_master_byte`, `tb_i2c_reg_xfer`, `tb_imx519_cam_ctrl`.

## 1\. Tạo project

Trong thư mục testbench (ví dụ `tb_imx519_cam_ctrl/`), tạo một thư mục project Vivado, ví dụ `sim_prj/`.

## 2\. Chạy trong Tcl Console

```tcl
cd [get_property DIRECTORY [current_project]]   ;# chuyển về thư mục project
pwd                                             ;# kiểm tra đường dẫn
source ../script/script_cmd.tcl                 ;# nạp script và source tb
run_all                                         ;# build, elaborate, chạy mọi testcase, xuất kết quả
```

&nbsp;

- `run_all 0`: chạy lại mà không build.  
- `run_tc test_N`: chạy một testcase để xem waveform.  
- Danh sách testcase nằm trong `script/tc_list.txt`.  
- Kết quả: `<project>/tc_reports/summary.txt` và log từng testcase.
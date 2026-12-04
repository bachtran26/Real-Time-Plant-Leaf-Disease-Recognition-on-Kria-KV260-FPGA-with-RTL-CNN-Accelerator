# Nhận diện bệnh lá cây thời gian thực trên Kria KV260

Camera Arducam IMX519 → pipeline video trong PL → CNN INT8 `leafres96` (15 lớp bệnh lá PlantVillage) chạy bằng IP RTL của nhóm → khung + nhãn vẽ trong PL → HDMI (cổng J5, qua DisplayPort/DPDMA của PS) và trang web MJPEG. Phần mềm chạy bare-metal trên Cortex-A53 (Vitis 2025.1, lwIP).

## Thành viên

| Họ tên | Email |
|---|---|
| Trần Xuân Bách | bachtran26@gmail.com |
| Nguyễn Hà Khôi | robert.h.nguyen01@gmail.com |
| Huỳnh Phương Thanh Phát | thanhphat02122003@gmail.com |

## Repo có gì

| Thư mục | Nội dung |
|---|---|
| `vivado/imx519_vcm/` | Project Vivado: block design `design_1` (32 khối), cấu hình PS, IP của AMD |
| `ip/` | Mô tả giao tiếp 4 IP của nhóm (`component.xml`, `xgui/`): `cnn_top` 2.0, `imx519_cam_ctrl` 1.1, `leaf_pp` 1.0, `overlay_draw` 1.0 |
| `constr/` | Ràng buộc chân và timing `imx519_kv260.xdc` |
| `deploy/imx519_vcm.xsa` | Phần cứng dựng sẵn: bitstream + `psu_init` của PS |
| `vitis/` | Workspace Vitis: platform `kv260_vcm_plat`, `kv260_pmufw`, app `leaf_web` (mã C + `leaf_web.elf` dựng sẵn) |
| `web/` | Mã nguồn trang web (đã nhúng vào `vitis/leaf_web/src/httpd/fsdata.c`) |
| `tb/` | Testbench SystemVerilog kiểu class, testcase và báo cáo kết quả (`tc_reports/`) |
| `scripts/jtag_run.tcl` | Nạp và chạy trên board bằng XSDB |

## Yêu cầu

- AMD Vivado + Vitis **2025.1** (part `xck26-sfvc784-2LV-c`)
- Kria KV260, camera Arducam IMX519, màn hình HDMI, cáp micro-USB (JTAG + UART), cáp Ethernet

## Tải về

Workspace Vitis có đường dẫn rất sâu (dài hơn 260 ký tự nếu đặt trong thư mục tên dài), nên trình giải nén có sẵn của Windows báo file ZIP "invalid" và Vitis/CMake dễ lỗi khi build. Hãy đặt repo ở **thư mục ngắn, không có dấu cách**, ví dụ `D:\kv260`.

- **Cách nên dùng — `git clone`** (PowerShell):
  ```powershell
  git config --global core.longpaths true
  git clone https://github.com/bachtran26/Real-Time-Plant-Leaf-Disease-Recognition-on-Kria-KV260-FPGA-with-RTL-CNN-Accelerator.git D:\kv260
  ```
- **Nếu tải *Download ZIP*:** giải nén bằng [7-Zip](https://www.7-zip.org/) (không bị giới hạn 260 ký tự), rồi chuyển nội dung thư mục `…-main` vào thư mục ngắn như `D:\kv260`.

## Xem block design trong Vivado

Vivado 2025.1 → **Tcl Console**:
```tcl
open_project <thư mục repo>/vivado/imx519_vcm/imx519_vcm.xpr
open_bd_design [get_files design_1.bd]
```

## Sửa và build lại app Vitis

Clone repo vào đường dẫn **không có dấu cách**.

1. Workspace Vitis lưu đường dẫn tuyệt đối của máy dựng ban đầu. Sau khi clone, chạy một lần trong **Vitis → XSDB Console**:
   ```tcl
   cd <thư mục repo>/scripts
   source fix_vitis_paths.tcl
   ```
   Script đổi đường dẫn cũ trong `vitis/` thành thư mục repo hiện tại (chạy lại nhiều lần không sao).
2. Vitis 2025.1 → **File → Open Workspace** → `<thư mục repo>/vitis` → build `kv260_vcm_plat` rồi `leaf_web`.
3. `scripts/jtag_run.tcl` luôn nạp `vitis/leaf_web/build/leaf_web.elf` mới nhất.

## Chạy trên board

1. Cắm camera, HDMI, Ethernet và micro-USB vào KV260, cấp nguồn. Mở terminal UART1 của board (115200 8N1).

   <img src="images/board_setup.jpg" alt="KV260 nối camera IMX519, HDMI, Ethernet và micro-USB" width="600">

2. Mở Vitis 2025.1 → **Vitis → XSDB Console**, gõ (dùng dấu `/` trong đường dẫn):
   ```tcl
   cd <thư mục repo>/scripts
   source jtag_run.tcl
   ```
   Script giải nén `psu_init.tcl` và bitstream từ `deploy/imx519_vcm.xsa`, reset board, nạp PMUFW, khởi tạo PS, nạp bitstream rồi chạy `vitis/leaf_web/build/leaf_web.elf` trên lõi A53 #0. Kết thúc in `da nap xong, xem log uart`.

   <img src="images/log_vitis.jpg" alt="XSDB Console báo nạp xong, UART in Board IP và Web server started" width="800">

3. Đọc dòng `Board IP:` trên UART (không có DHCP thì board dùng `192.168.1.7`), mở `http://<IP>/` trên trình duyệt. Luồng video MJPEG ở cổng 8080; HDMI hiện video kèm khung và tên bệnh.

   <img src="images/web_dashboard.jpg" alt="Trang web: video, kết quả CNN, điều khiển camera, thông số" width="800">

   <img src="images/hdmi_demo.jpg" alt="Màn hình HDMI hiện video camera, laptop mở trang web" width="400">

## Giấy phép

Phần do nhóm tự viết phát hành theo [PolyForm Noncommercial License 1.0.0](LICENSE): được dùng cho học tập, nghiên cứu và mục đích cá nhân, **không được dùng cho mục đích thương mại**.

PolyForm **chỉ áp dụng cho phần nhóm tự viết**. Nhóm không có quyền đổi giấy phép cho mã của bên thứ ba, nên các file dưới đây giữ nguyên giấy phép gốc ghi ở đầu mỗi file:

- Mẫu và thư viện của AMD/Xilinx: BSP và platform trong `vitis/kv260_vcm_plat/`, PMUFW `vitis/kv260_pmufw/`, các file từ mẫu lwIP Echo Server trong `vitis/leaf_web/src/` (`platform*.c`, `platform*.h`, `echo.c`, `sfp.c`, `si5324.c`, `i2c_access.c`, `iic_phyreset.c`, `lscript.ld`, file CMake), IP có sẵn của Vivado trong block design, `psu_init` trong `.xsa`.
- lwIP: web server `vitis/leaf_web/src/httpd/` (`httpd.c`, `fs.c`, `fsdata.h`, `httpd_structs.h`; giấy phép BSD của Swedish Institute of Computer Science). Riêng `fsdata.c` là trang web của nhóm, sinh từ `web/`.

## Dùng cho mục đích thương mại

Muốn dùng bất kỳ phần nào do nhóm viết vào mục đích thương mại, vui lòng liên hệ nhóm để được cấp giấy phép thương mại riêng: bachtran26@gmail.com, robert.h.nguyen01@gmail.com, thanhphat02122003@gmail.com.

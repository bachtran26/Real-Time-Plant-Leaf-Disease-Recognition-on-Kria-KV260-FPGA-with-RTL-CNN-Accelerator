# Dien tro dau cuoi 100 ohm cho cac lane MIPI D-PHY
set_property DIFF_TERM_ADV TERM_100 [get_ports {mipi_phy_if_clk_p}]
set_property DIFF_TERM_ADV TERM_100 [get_ports {mipi_phy_if_clk_n}]
set_property DIFF_TERM_ADV TERM_100 [get_ports {mipi_phy_if_data_p[*]}]
set_property DIFF_TERM_ADV TERM_100 [get_ports {mipi_phy_if_data_n[*]}]

# Chan bat nguon camera (F11)
set_property PACKAGE_PIN F11      [get_ports {cam_en}]
set_property IOSTANDARD  LVCMOS33 [get_ports {cam_en}]
set_property SLEW        SLOW     [get_ports {cam_en}]
set_property DRIVE       4        [get_ports {cam_en}]

# I2C toi PCA9546 (G11 SCL, F10 SDA)
set_property PACKAGE_PIN G11      [get_ports {iic_scl_io}]
set_property PACKAGE_PIN F10      [get_ports {iic_sda_io}]
set_property IOSTANDARD  LVCMOS33 [get_ports {iic_scl_io iic_sda_io}]
set_property SLEW        SLOW     [get_ports {iic_scl_io iic_sda_io}]
set_property DRIVE       4        [get_ports {iic_scl_io iic_sda_io}]

# Quat KV260 (tich cuc thap)
set_property PACKAGE_PIN A12      [get_ports {fan_en_b[0]}]
set_property IOSTANDARD  LVCMOS33 [get_ports {fan_en_b[0]}]
set_property SLEW        SLOW     [get_ports {fan_en_b[0]}]
set_property DRIVE       4        [get_ports {fan_en_b[0]}]

# Tat FPGA khi qua nhiet
set_property BITSTREAM.CONFIG.OVERTEMPSHUTDOWN ENABLE [current_design]

# I2C cham, da dong bo 2-FF: bo qua timing I/O
set_false_path -to   [get_ports {iic_scl_io iic_sda_io cam_en}]
set_false_path -from [get_ports {iic_scl_io iic_sda_io}]

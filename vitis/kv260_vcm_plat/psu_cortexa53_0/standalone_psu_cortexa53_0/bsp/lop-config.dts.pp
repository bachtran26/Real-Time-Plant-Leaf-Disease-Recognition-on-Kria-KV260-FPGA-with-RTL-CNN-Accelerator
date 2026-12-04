# 1 "D:/FPT_JETKING/SEM4/prj/imx519_kv260_cnn_hdmi/vitis/kv260_vcm_plat/psu_cortexa53_0/standalone_psu_cortexa53_0/bsp/lop-config.dts"
# 1 "<built-in>"
# 1 "<command-line>"
# 1 "D:/FPT_JETKING/SEM4/prj/imx519_kv260_cnn_hdmi/vitis/kv260_vcm_plat/psu_cortexa53_0/standalone_psu_cortexa53_0/bsp/lop-config.dts"

/dts-v1/;
/ {
        compatible = "system-device-tree-v1,lop";
        lops {
                lop_0 {
                        compatible = "system-device-tree-v1,lop,load";
                        load = "assists/baremetal_validate_comp_xlnx.py";
                };

                lop_1 {
                    compatible = "system-device-tree-v1,lop,assist-v1";
                    node = "/";
                    outdir = "D:/FPT_JETKING/SEM4/prj/imx519_kv260_cnn_hdmi/vitis/kv260_vcm_plat/psu_cortexa53_0/standalone_psu_cortexa53_0/bsp";
                    id = "module,baremetal_validate_comp_xlnx";
                    options = "psu_cortexa53_0 C:/Xilinx/2025.1/Vitis/data/embeddedsw/lib/sw_services/xilfpga_v6_8/src D:/FPT_JETKING/SEM4/prj/imx519_kv260_cnn_hdmi/vitis/_ide/.wsdata/.repo.yaml";
                };

                lop_2 {
                    compatible = "system-device-tree-v1,lop,assist-v1";
                    node = "/";
                    outdir = "D:/FPT_JETKING/SEM4/prj/imx519_kv260_cnn_hdmi/vitis/kv260_vcm_plat/psu_cortexa53_0/standalone_psu_cortexa53_0/bsp";
                    id = "module,baremetal_validate_comp_xlnx";
                    options = "psu_cortexa53_0 C:/Xilinx/2025.1/Vitis/data/embeddedsw/lib/sw_services/xilsecure_v5_5/src D:/FPT_JETKING/SEM4/prj/imx519_kv260_cnn_hdmi/vitis/_ide/.wsdata/.repo.yaml";
                };

                lop_3 {
                    compatible = "system-device-tree-v1,lop,assist-v1";
                    node = "/";
                    outdir = "D:/FPT_JETKING/SEM4/prj/imx519_kv260_cnn_hdmi/vitis/kv260_vcm_plat/psu_cortexa53_0/standalone_psu_cortexa53_0/bsp";
                    id = "module,baremetal_validate_comp_xlnx";
                    options = "psu_cortexa53_0 C:/Xilinx/2025.1/Vitis/data/embeddedsw/lib/sw_services/xilmailbox_v1_11/src D:/FPT_JETKING/SEM4/prj/imx519_kv260_cnn_hdmi/vitis/_ide/.wsdata/.repo.yaml";
                };

        };
    };

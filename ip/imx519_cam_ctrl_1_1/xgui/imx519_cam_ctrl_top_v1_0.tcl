# Definitional proc to organize widgets for parameters.
proc init_gui { IPINST } {
  ipgui::add_param $IPINST -name "Component_Name"
  #Adding Page
  set Page_0 [ipgui::add_page $IPINST -name "Page 0"]
  ipgui::add_param $IPINST -name "CLK_HZ" -parent ${Page_0}
  ipgui::add_param $IPINST -name "EN_VCM" -parent ${Page_0}
  ipgui::add_param $IPINST -name "I2C_HZ" -parent ${Page_0}
  ipgui::add_param $IPINST -name "I2C_TO_US" -parent ${Page_0}
  ipgui::add_param $IPINST -name "MAX_RETRY" -parent ${Page_0}
  ipgui::add_param $IPINST -name "MEM_FILE" -parent ${Page_0}
  ipgui::add_param $IPINST -name "PWR_OFF_US" -parent ${Page_0}
  ipgui::add_param $IPINST -name "PWR_ON_US" -parent ${Page_0}
  ipgui::add_param $IPINST -name "RETRY_US" -parent ${Page_0}
  ipgui::add_param $IPINST -name "ROM_WORDS" -parent ${Page_0}
  ipgui::add_param $IPINST -name "VCM_INIT_POS" -parent ${Page_0}


}

proc update_PARAM_VALUE.CLK_HZ { PARAM_VALUE.CLK_HZ } {
	# Procedure called to update CLK_HZ when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.CLK_HZ { PARAM_VALUE.CLK_HZ } {
	# Procedure called to validate CLK_HZ
	return true
}

proc update_PARAM_VALUE.EN_VCM { PARAM_VALUE.EN_VCM } {
	# Procedure called to update EN_VCM when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.EN_VCM { PARAM_VALUE.EN_VCM } {
	# Procedure called to validate EN_VCM
	return true
}

proc update_PARAM_VALUE.I2C_HZ { PARAM_VALUE.I2C_HZ } {
	# Procedure called to update I2C_HZ when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.I2C_HZ { PARAM_VALUE.I2C_HZ } {
	# Procedure called to validate I2C_HZ
	return true
}

proc update_PARAM_VALUE.I2C_TO_US { PARAM_VALUE.I2C_TO_US } {
	# Procedure called to update I2C_TO_US when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.I2C_TO_US { PARAM_VALUE.I2C_TO_US } {
	# Procedure called to validate I2C_TO_US
	return true
}

proc update_PARAM_VALUE.MAX_RETRY { PARAM_VALUE.MAX_RETRY } {
	# Procedure called to update MAX_RETRY when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.MAX_RETRY { PARAM_VALUE.MAX_RETRY } {
	# Procedure called to validate MAX_RETRY
	return true
}

proc update_PARAM_VALUE.MEM_FILE { PARAM_VALUE.MEM_FILE } {
	# Procedure called to update MEM_FILE when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.MEM_FILE { PARAM_VALUE.MEM_FILE } {
	# Procedure called to validate MEM_FILE
	return true
}

proc update_PARAM_VALUE.PWR_OFF_US { PARAM_VALUE.PWR_OFF_US } {
	# Procedure called to update PWR_OFF_US when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.PWR_OFF_US { PARAM_VALUE.PWR_OFF_US } {
	# Procedure called to validate PWR_OFF_US
	return true
}

proc update_PARAM_VALUE.PWR_ON_US { PARAM_VALUE.PWR_ON_US } {
	# Procedure called to update PWR_ON_US when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.PWR_ON_US { PARAM_VALUE.PWR_ON_US } {
	# Procedure called to validate PWR_ON_US
	return true
}

proc update_PARAM_VALUE.RETRY_US { PARAM_VALUE.RETRY_US } {
	# Procedure called to update RETRY_US when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.RETRY_US { PARAM_VALUE.RETRY_US } {
	# Procedure called to validate RETRY_US
	return true
}

proc update_PARAM_VALUE.ROM_WORDS { PARAM_VALUE.ROM_WORDS } {
	# Procedure called to update ROM_WORDS when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.ROM_WORDS { PARAM_VALUE.ROM_WORDS } {
	# Procedure called to validate ROM_WORDS
	return true
}

proc update_PARAM_VALUE.VCM_INIT_POS { PARAM_VALUE.VCM_INIT_POS } {
	# Procedure called to update VCM_INIT_POS when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.VCM_INIT_POS { PARAM_VALUE.VCM_INIT_POS } {
	# Procedure called to validate VCM_INIT_POS
	return true
}


proc update_MODELPARAM_VALUE.CLK_HZ { MODELPARAM_VALUE.CLK_HZ PARAM_VALUE.CLK_HZ } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.CLK_HZ}] ${MODELPARAM_VALUE.CLK_HZ}
}

proc update_MODELPARAM_VALUE.I2C_HZ { MODELPARAM_VALUE.I2C_HZ PARAM_VALUE.I2C_HZ } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.I2C_HZ}] ${MODELPARAM_VALUE.I2C_HZ}
}

proc update_MODELPARAM_VALUE.I2C_TO_US { MODELPARAM_VALUE.I2C_TO_US PARAM_VALUE.I2C_TO_US } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.I2C_TO_US}] ${MODELPARAM_VALUE.I2C_TO_US}
}

proc update_MODELPARAM_VALUE.MEM_FILE { MODELPARAM_VALUE.MEM_FILE PARAM_VALUE.MEM_FILE } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.MEM_FILE}] ${MODELPARAM_VALUE.MEM_FILE}
}

proc update_MODELPARAM_VALUE.ROM_WORDS { MODELPARAM_VALUE.ROM_WORDS PARAM_VALUE.ROM_WORDS } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.ROM_WORDS}] ${MODELPARAM_VALUE.ROM_WORDS}
}

proc update_MODELPARAM_VALUE.PWR_OFF_US { MODELPARAM_VALUE.PWR_OFF_US PARAM_VALUE.PWR_OFF_US } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.PWR_OFF_US}] ${MODELPARAM_VALUE.PWR_OFF_US}
}

proc update_MODELPARAM_VALUE.PWR_ON_US { MODELPARAM_VALUE.PWR_ON_US PARAM_VALUE.PWR_ON_US } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.PWR_ON_US}] ${MODELPARAM_VALUE.PWR_ON_US}
}

proc update_MODELPARAM_VALUE.RETRY_US { MODELPARAM_VALUE.RETRY_US PARAM_VALUE.RETRY_US } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.RETRY_US}] ${MODELPARAM_VALUE.RETRY_US}
}

proc update_MODELPARAM_VALUE.MAX_RETRY { MODELPARAM_VALUE.MAX_RETRY PARAM_VALUE.MAX_RETRY } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.MAX_RETRY}] ${MODELPARAM_VALUE.MAX_RETRY}
}

proc update_MODELPARAM_VALUE.EN_VCM { MODELPARAM_VALUE.EN_VCM PARAM_VALUE.EN_VCM } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.EN_VCM}] ${MODELPARAM_VALUE.EN_VCM}
}

proc update_MODELPARAM_VALUE.VCM_INIT_POS { MODELPARAM_VALUE.VCM_INIT_POS PARAM_VALUE.VCM_INIT_POS } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.VCM_INIT_POS}] ${MODELPARAM_VALUE.VCM_INIT_POS}
}


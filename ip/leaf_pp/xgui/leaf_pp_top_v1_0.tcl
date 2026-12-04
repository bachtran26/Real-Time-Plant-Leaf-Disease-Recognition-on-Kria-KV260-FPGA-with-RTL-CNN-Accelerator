# Definitional proc to organize widgets for parameters.
proc init_gui { IPINST } {
  ipgui::add_param $IPINST -name "Component_Name"
  #Adding Page
  set Page_0 [ipgui::add_page $IPINST -name "Page 0"]
  ipgui::add_param $IPINST -name "CNN_BASE" -parent ${Page_0}
  ipgui::add_param $IPINST -name "IMG_OFF" -parent ${Page_0}
  ipgui::add_param $IPINST -name "IOBRAM_CNN" -parent ${Page_0}
  ipgui::add_param $IPINST -name "OUT_OFF" -parent ${Page_0}
  ipgui::add_param $IPINST -name "RD_LAT" -parent ${Page_0}
  ipgui::add_param $IPINST -name "SLOT_STRIDE" -parent ${Page_0}


}

proc update_PARAM_VALUE.CNN_BASE { PARAM_VALUE.CNN_BASE } {
	# Procedure called to update CNN_BASE when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.CNN_BASE { PARAM_VALUE.CNN_BASE } {
	# Procedure called to validate CNN_BASE
	return true
}

proc update_PARAM_VALUE.IMG_OFF { PARAM_VALUE.IMG_OFF } {
	# Procedure called to update IMG_OFF when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.IMG_OFF { PARAM_VALUE.IMG_OFF } {
	# Procedure called to validate IMG_OFF
	return true
}

proc update_PARAM_VALUE.IOBRAM_CNN { PARAM_VALUE.IOBRAM_CNN } {
	# Procedure called to update IOBRAM_CNN when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.IOBRAM_CNN { PARAM_VALUE.IOBRAM_CNN } {
	# Procedure called to validate IOBRAM_CNN
	return true
}

proc update_PARAM_VALUE.OUT_OFF { PARAM_VALUE.OUT_OFF } {
	# Procedure called to update OUT_OFF when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.OUT_OFF { PARAM_VALUE.OUT_OFF } {
	# Procedure called to validate OUT_OFF
	return true
}

proc update_PARAM_VALUE.RD_LAT { PARAM_VALUE.RD_LAT } {
	# Procedure called to update RD_LAT when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.RD_LAT { PARAM_VALUE.RD_LAT } {
	# Procedure called to validate RD_LAT
	return true
}

proc update_PARAM_VALUE.SLOT_STRIDE { PARAM_VALUE.SLOT_STRIDE } {
	# Procedure called to update SLOT_STRIDE when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.SLOT_STRIDE { PARAM_VALUE.SLOT_STRIDE } {
	# Procedure called to validate SLOT_STRIDE
	return true
}


proc update_MODELPARAM_VALUE.CNN_BASE { MODELPARAM_VALUE.CNN_BASE PARAM_VALUE.CNN_BASE } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.CNN_BASE}] ${MODELPARAM_VALUE.CNN_BASE}
}

proc update_MODELPARAM_VALUE.IOBRAM_CNN { MODELPARAM_VALUE.IOBRAM_CNN PARAM_VALUE.IOBRAM_CNN } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.IOBRAM_CNN}] ${MODELPARAM_VALUE.IOBRAM_CNN}
}

proc update_MODELPARAM_VALUE.IMG_OFF { MODELPARAM_VALUE.IMG_OFF PARAM_VALUE.IMG_OFF } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.IMG_OFF}] ${MODELPARAM_VALUE.IMG_OFF}
}

proc update_MODELPARAM_VALUE.SLOT_STRIDE { MODELPARAM_VALUE.SLOT_STRIDE PARAM_VALUE.SLOT_STRIDE } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.SLOT_STRIDE}] ${MODELPARAM_VALUE.SLOT_STRIDE}
}

proc update_MODELPARAM_VALUE.OUT_OFF { MODELPARAM_VALUE.OUT_OFF PARAM_VALUE.OUT_OFF } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.OUT_OFF}] ${MODELPARAM_VALUE.OUT_OFF}
}

proc update_MODELPARAM_VALUE.RD_LAT { MODELPARAM_VALUE.RD_LAT PARAM_VALUE.RD_LAT } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.RD_LAT}] ${MODELPARAM_VALUE.RD_LAT}
}


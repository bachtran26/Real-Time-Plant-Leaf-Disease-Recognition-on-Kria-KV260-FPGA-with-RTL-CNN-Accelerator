# Definitional proc to organize widgets for parameters.
proc init_gui { IPINST } {
  ipgui::add_param $IPINST -name "Component_Name"
  #Adding Page
  set Page_0 [ipgui::add_page $IPINST -name "Page 0"]
  ipgui::add_param $IPINST -name "FONT_FILE" -parent ${Page_0}
  ipgui::add_param $IPINST -name "NAME_FILE" -parent ${Page_0}


}

proc update_PARAM_VALUE.FONT_FILE { PARAM_VALUE.FONT_FILE } {
	# Procedure called to update FONT_FILE when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.FONT_FILE { PARAM_VALUE.FONT_FILE } {
	# Procedure called to validate FONT_FILE
	return true
}

proc update_PARAM_VALUE.NAME_FILE { PARAM_VALUE.NAME_FILE } {
	# Procedure called to update NAME_FILE when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.NAME_FILE { PARAM_VALUE.NAME_FILE } {
	# Procedure called to validate NAME_FILE
	return true
}


proc update_MODELPARAM_VALUE.FONT_FILE { MODELPARAM_VALUE.FONT_FILE PARAM_VALUE.FONT_FILE } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.FONT_FILE}] ${MODELPARAM_VALUE.FONT_FILE}
}

proc update_MODELPARAM_VALUE.NAME_FILE { MODELPARAM_VALUE.NAME_FILE PARAM_VALUE.NAME_FILE } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.NAME_FILE}] ${MODELPARAM_VALUE.NAME_FILE}
}


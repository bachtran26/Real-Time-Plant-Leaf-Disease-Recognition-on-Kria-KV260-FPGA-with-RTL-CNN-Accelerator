# Definitional proc to organize widgets for parameters.
proc init_gui { IPINST } {
  ipgui::add_param $IPINST -name "Component_Name"
  #Adding Page
  set Page_0 [ipgui::add_page $IPINST -name "Page 0"]
  ipgui::add_param $IPINST -name "AXI_AW" -parent ${Page_0}
  ipgui::add_param $IPINST -name "CM_DEPTH" -parent ${Page_0}
  ipgui::add_param $IPINST -name "CO_PAR" -parent ${Page_0}
  ipgui::add_param $IPINST -name "FM_DEPTH" -parent ${Page_0}
  ipgui::add_param $IPINST -name "MAX_LAYERS" -parent ${Page_0}
  ipgui::add_param $IPINST -name "MAX_MODELS" -parent ${Page_0}
  ipgui::add_param $IPINST -name "W_DEPTH" -parent ${Page_0}


}

proc update_PARAM_VALUE.AXI_AW { PARAM_VALUE.AXI_AW } {
	# Procedure called to update AXI_AW when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.AXI_AW { PARAM_VALUE.AXI_AW } {
	# Procedure called to validate AXI_AW
	return true
}

proc update_PARAM_VALUE.CM_DEPTH { PARAM_VALUE.CM_DEPTH } {
	# Procedure called to update CM_DEPTH when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.CM_DEPTH { PARAM_VALUE.CM_DEPTH } {
	# Procedure called to validate CM_DEPTH
	return true
}

proc update_PARAM_VALUE.CO_PAR { PARAM_VALUE.CO_PAR } {
	# Procedure called to update CO_PAR when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.CO_PAR { PARAM_VALUE.CO_PAR } {
	# Procedure called to validate CO_PAR
	return true
}

proc update_PARAM_VALUE.FM_DEPTH { PARAM_VALUE.FM_DEPTH } {
	# Procedure called to update FM_DEPTH when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.FM_DEPTH { PARAM_VALUE.FM_DEPTH } {
	# Procedure called to validate FM_DEPTH
	return true
}

proc update_PARAM_VALUE.MAX_LAYERS { PARAM_VALUE.MAX_LAYERS } {
	# Procedure called to update MAX_LAYERS when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.MAX_LAYERS { PARAM_VALUE.MAX_LAYERS } {
	# Procedure called to validate MAX_LAYERS
	return true
}

proc update_PARAM_VALUE.MAX_MODELS { PARAM_VALUE.MAX_MODELS } {
	# Procedure called to update MAX_MODELS when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.MAX_MODELS { PARAM_VALUE.MAX_MODELS } {
	# Procedure called to validate MAX_MODELS
	return true
}

proc update_PARAM_VALUE.W_DEPTH { PARAM_VALUE.W_DEPTH } {
	# Procedure called to update W_DEPTH when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.W_DEPTH { PARAM_VALUE.W_DEPTH } {
	# Procedure called to validate W_DEPTH
	return true
}


proc update_MODELPARAM_VALUE.CO_PAR { MODELPARAM_VALUE.CO_PAR PARAM_VALUE.CO_PAR } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.CO_PAR}] ${MODELPARAM_VALUE.CO_PAR}
}

proc update_MODELPARAM_VALUE.FM_DEPTH { MODELPARAM_VALUE.FM_DEPTH PARAM_VALUE.FM_DEPTH } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.FM_DEPTH}] ${MODELPARAM_VALUE.FM_DEPTH}
}

proc update_MODELPARAM_VALUE.W_DEPTH { MODELPARAM_VALUE.W_DEPTH PARAM_VALUE.W_DEPTH } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.W_DEPTH}] ${MODELPARAM_VALUE.W_DEPTH}
}

proc update_MODELPARAM_VALUE.CM_DEPTH { MODELPARAM_VALUE.CM_DEPTH PARAM_VALUE.CM_DEPTH } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.CM_DEPTH}] ${MODELPARAM_VALUE.CM_DEPTH}
}

proc update_MODELPARAM_VALUE.MAX_LAYERS { MODELPARAM_VALUE.MAX_LAYERS PARAM_VALUE.MAX_LAYERS } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.MAX_LAYERS}] ${MODELPARAM_VALUE.MAX_LAYERS}
}

proc update_MODELPARAM_VALUE.MAX_MODELS { MODELPARAM_VALUE.MAX_MODELS PARAM_VALUE.MAX_MODELS } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.MAX_MODELS}] ${MODELPARAM_VALUE.MAX_MODELS}
}

proc update_MODELPARAM_VALUE.AXI_AW { MODELPARAM_VALUE.AXI_AW PARAM_VALUE.AXI_AW } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.AXI_AW}] ${MODELPARAM_VALUE.AXI_AW}
}


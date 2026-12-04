# duong dan cac file can nap, tinh tu thu muc goc repo
set root [file normalize [file join [file dirname [info script]] ..]]
set xsa $root/deploy/imx519_vcm.xsa
set pmufw $root/vitis/kv260_pmufw/build/kv260_pmufw.elf
set app $root/vitis/leaf_web/build/leaf_web.elf
foreach f [list $xsa $pmufw $app] {
	if {![file exists $f]} { error "khong thay file: $f" }
}

# mo file xsa, giai nen psu_init.tcl va bitstream ra thu muc deploy
set hw [hsi::open_hw_design $xsa]
hsi::close_hw_design $hw
set psinit $root/deploy/psu_init.tcl
set bit [lindex [glob -directory $root/deploy *.bit] 0]
puts "xsa: $xsa"
puts "bit: $bit"
puts "app: $app"

# ket noi jtag, ep boot mode jtag roi reset toan he thong
connect
targets -set -nocase -filter {name =~ "*PSU*"}
mwr 0xff5e0200 0x0100
rst -system
after 2000

# mo cong bao mat de thay pmu, nap va chay pmufw
targets -set -nocase -filter {name =~ "*PSU*"}
mask_write 0xffca0038 0x1c0 0x1c0
targets -set -nocase -filter {name =~ "*MicroBlaze PMU*"}
catch {stop}
after 500
dow $pmufw
con
after 500

# khoi tao ps: clock, ddr, mio, bo cach ly ps-pl
targets -set -nocase -filter {name =~ "*APU*"}
configparams force-mem-access 1
source $psinit
psu_init
after 1000
psu_ps_pl_isolation_removal
after 1000
psu_ps_pl_reset_config
catch {psu_protection}

# nap bitstream imx519_vcm vao pl
fpga -file $bit

# giu loi a53 so 1..3 trong reset, leaf_web se tu danh thuc chung de ma hoa jpeg
targets -set -nocase -filter {name =~ "*APU*"}
mwr 0xfd1a0104 [expr {[mrd -value 0xfd1a0104] | 0x380e}]

# nap va chay leaf_web tren loi a53 so 0
targets -set -nocase -filter {name =~ "*A53*#0"}
rst -processor -clear-registers
dow $app
configparams force-mem-access 0
con

# neu xsdb bat dung loi phu luc chung ra khoi reset thi cho chung chay tiep
after 4000
foreach n {1 2 3} {
	if {[catch {targets -set -nocase -filter "name =~ \"*A53*#$n\""}]} continue
	if {[catch {state} st] == 0 && [string match -nocase "*stopped*" $st]} {
		catch {con}
		puts "loi a53 #$n bi dung, da cho chay tiep"
	}
}
puts "da nap xong, xem log uart"
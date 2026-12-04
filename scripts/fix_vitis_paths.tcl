# tim thu muc goc repo va duong dan goc cu ma vitis da ghi trong vitis-comp.json cua platform
set root [file normalize [file join [file dirname [info script]] ..]]
set comp $root/vitis/kv260_vcm_plat/vitis-comp.json
set f [open $comp r]
set txt [read $f]
close $f
if {![regexp {"xsa":\s*"([^"]+)"} $txt -> xsa_cu]} { error "khong doc duoc truong xsa trong $comp" }
set xsa_cu [string map {\\\\ /} $xsa_cu]
set xsa_cu [string map {\\ /} $xsa_cu]
set cu [file dirname [file dirname $xsa_cu]]
if {[string equal -nocase $cu $root]} {
	puts "duong dan vitis da dung: $root"
	return
}
if {[string first " " $root] >= 0} { error "thu muc repo co dau cach, hay clone vao duong dan khong co dau cach: $root" }
puts "goc cu : $cu"
puts "goc moi: $root"

# tao cac dang viet cua goc cu va goc moi: /, \, \\ trong json, o dia chu thuong, $: cua ninja
proc cac_dang {p} {
	set o [string index $p 0]
	set duoi [string range $p 1 end]
	set lo [string tolower $o]$duoi
	set up [string toupper $o]$duoi
	set ds {}
	foreach x [list $up $lo] {
		lappend ds [string map {/ \\\\} $x]
		lappend ds [string map {/ \\} $x]
		lappend ds $x
		lappend ds [string map {: $:} $x]
	}
	return $ds
}
set map {}
foreach a [cac_dang $cu] b [cac_dang $root] { lappend map $a $b }

# duyet thu muc vitis, thay duong dan trong file van ban, bo qua file nhi phan
set bo_qua {.elf .a .o .obj .xsa .bit .pdi .bin .png .jpg .gif .ico .zip .gz .pyc .so .dll .exe}
proc duyet {dir} {
	set ds [glob -nocomplain -directory $dir -types f * .*]
	foreach d [lsort -unique [glob -nocomplain -directory $dir -types d * .*]] {
		if {[file tail $d] ni {. ..}} { lappend ds {*}[duyet $d] }
	}
	return $ds
}
set so 0
foreach fn [lsort -unique [duyet $root/vitis]] {
	if {[string tolower [file extension $fn]] in $bo_qua} continue
	set f [open $fn r]
	fconfigure $f -translation binary
	set cu_txt [read $f]
	close $f
	if {[string first \x00 [string range $cu_txt 0 8191]] >= 0} continue
	set moi_txt [string map $map $cu_txt]
	if {$moi_txt ne $cu_txt} {
		set f [open $fn w]
		fconfigure $f -translation binary
		puts -nonewline $f $moi_txt
		close $f
		incr so
	}
}
puts "da sua $so file trong vitis/"

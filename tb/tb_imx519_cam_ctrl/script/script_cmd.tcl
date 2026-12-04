# Change current project path
# cd [get_property DIRECTORY [current_project]]

# Add all source rtl and tb into vivado
# Design source (RTL)
set rtl_files [concat \
    [glob -nocomplain ../rtl/*.sv] \
    ../imx519_init_1080p.mem]

add_files -fileset sources_1 $rtl_files

# Simulation source (testbench)
set tb_files [concat \
    [glob -nocomplain ../tb/*_pkg.sv] \
    ../testcases/test_pkg.sv \
    ../tb/interface.sv \
    ../tb/testbench.sv]

add_files -fileset sim_1 $tb_files

proc run_build {} {
    catch {close_sim -force}

    puts "== COMPILE =="
    launch_simulation -step compile

    puts "== ELABORATE =="
    launch_simulation -step elaborate

    puts "== BUILD DONE =="
}

proc run_tc {tc_name} {
    catch {close_sim -force}

    set_property -name {xsim.simulate.xsim.more_options} \
        -value "-testplusarg $tc_name" \
        -objects [get_filesets sim_1]

    set_property -name {xsim.simulate.runtime} -value {0ns} \
        -objects [get_filesets sim_1]

    puts "== SIMULATION =="
    launch_simulation -step simulate
    log_wave -recursive /testbench/*
    run all
}

proc run_list {tc_list {build 1}} {
    
    set pass_pat {TEST PASSED}
    set fail_pat {TEST FAILED}

    set proj_dir [get_property DIRECTORY [current_project]]
    set sim_log  [file join $proj_dir [current_project].sim sim_1 behav xsim simulate.log]
    set rpt_dir  [file join $proj_dir tc_reports]
    file mkdir $rpt_dir

    if {$build} { run_build }

    set results {}
    foreach tc $tc_list {
        puts "\n===== RUN $tc ====="
        set status "PASS"

        if {[catch {run_tc $tc} err]} {
            set status "ERROR"
        }
        catch {close_sim -force}   ;# đóng sim để log được ghi xong

        # Lưu log riêng cho từng testcase và chấm kết quả
        set tc_log [file join $rpt_dir ${tc}.log]
        if {[file exists $sim_log]} {
            file copy -force $sim_log $tc_log
            set fh [open $tc_log r]
            set txt [read $fh]
            close $fh

            if {$status ne "ERROR"} {
                if {[regexp $fail_pat $txt]} {
                    set status "FAIL"
                } elseif {![regexp $pass_pat $txt]} {
                    set status "NO_RESULT"
                }
            }
        } else {
            set status "NO_LOG"
        }
        lappend results [list $tc $status]
    }

    # Tổng hợp report
    set npass 0
    set lines {}
    lappend lines [format "%-30s %s" "TESTCASE" "RESULT"]
    lappend lines [string repeat - 42]
    foreach r $results {
        lassign $r tc st
        if {$st eq "PASS"} { incr npass }
        lappend lines [format "%-30s %s" $tc $st]
    }
    lappend lines [string repeat - 42]
    lappend lines "TOTAL: [llength $results]  PASS: $npass  FAIL: [expr {[llength $results]-$npass}]"

    set report [join $lines "\n"]
    puts "\n$report"

    set fh [open [file join $rpt_dir summary.txt] w]
    puts $fh $report
    close $fh
    puts "Report: [file join $rpt_dir summary.txt]"
}

set ::TC_LIST_FILE ../script/tc_list.txt

proc read_tc_list {file} {
    set tcs {}
    set fh [open $file r]
    foreach line [split [read $fh] "\n"] {
        set line [string trim $line]
        if {$line eq "" || [string index $line 0] eq "#"} continue
        lappend tcs $line
    }
    close $fh
    return $tcs
}

proc run_all {{build 1}} {
    run_list [read_tc_list $::TC_LIST_FILE] $build
}

# run_all 1 (run all with build)
# run_all 0 (run all without build)
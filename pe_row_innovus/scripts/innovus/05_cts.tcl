# 05_cts.tcl - cay clock + sua hold
#   base : CTS khong useful skew - giong flow mo
#   cts  : CTS co useful skew + cay clock bang inverter (tiet kiem cong suat)
# giong OL: skew muc tieu 200 ps, margin sua setup/hold cua resizer
try_cmd {set_db cts_target_skew $CTS_TARGET_SKEW}
try_cmd {set_db opt_setup_target_slack $SETUP_MARGIN}
try_cmd {set_db opt_hold_target_slack  $HOLD_MARGIN}
if {[llength $CTS_BUF_CELLS] > 0} { try_cmd {set_db cts_buffer_cells   $CTS_BUF_CELLS} }
if {[llength $CTS_INV_CELLS] > 0} { try_cmd {set_db cts_inverter_cells $CTS_INV_CELLS} }
if {$ICG_CELL ne ""}              { try_cmd {set_db cts_clock_gating_cells [list $ICG_CELL]} }

# Innovus 25 (db PODv2 sau place_opt_design): dung clock_opt_design (CTS + toi uu setup
# sau CTS). Ban cu hon: clock_design / ccopt_design. Thu lan luot, lenh nao chay duoc thi dung.
proc run_cts_cmd {} {
    foreach c {clock_opt_design clock_design ccopt_design} {
        if {[llength [info commands $c]] == 0} { continue }
        if {[try_cmd $c]} { puts "CTS: dung $c"; return $c }
    }
    puts "ERROR: khong lenh CTS nao chay duoc (clock_opt_design / clock_design / ccopt_design)"
    error "CTS failed"
}
if {$K(CCOPT)} {
    try_cmd {set_db opt_useful_skew true}
    try_cmd {set_db cts_use_inverters true}            ;# inverter clock: it tu hon buffer
    if {![try_cmd {set_db cts_target_max_transition_time [expr {0.10*$CLK_PERIOD}]}]} { try_cmd {set_db cts_target_max_transition_clock_tree [expr {0.10*$CLK_PERIOD}]} }
} else {
    # base: khong useful skew, giong CTS + resizer cua OpenLane
    try_cmd {set_db opt_useful_skew false}
}
set CTS_CMD [run_cts_cmd]
apply_post_cts_unc
# clock_opt_design da toi uu setup sau CTS; lenh cu thi phai goi them
if {$CTS_CMD ne "clock_opt_design"} { opt_design -post_cts }
hold_opts
opt_design -post_cts -hold
try_cmd {report_clock_trees -summary -out_file [file join $RUN rpt cts_trees.rpt]}
try_cmd {report_skew_groups -summary -out_file [file join $RUN rpt cts_skew.rpt]}
time_design -post_cts -report_dir [file join $RUN rpt cts_timing]
time_design -post_cts -hold -report_dir [file join $RUN rpt cts_timing_hold]
inv_metrics cts

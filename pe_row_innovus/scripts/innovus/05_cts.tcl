# 05_cts.tcl - cây clock + sửa hold
#   base : ccopt_design -cts  (chỉ dựng cây, cân skew, không useful skew) - giống flow mở
#   cts  : ccopt_design đầy đủ (useful skew) + cây clock tiết kiệm công suất
# giống OL: skew mục tiêu 200 ps, margin sửa setup/hold của resizer
try_cmd {set_db cts_target_skew $CTS_TARGET_SKEW}
try_cmd {set_db opt_setup_target_slack $SETUP_MARGIN}
try_cmd {set_db opt_hold_target_slack  $HOLD_MARGIN}
if {[llength $CTS_BUF_CELLS] > 0} { try_cmd {set_db cts_buffer_cells   $CTS_BUF_CELLS} }
if {[llength $CTS_INV_CELLS] > 0} { try_cmd {set_db cts_inverter_cells $CTS_INV_CELLS} }
if {$ICG_CELL ne ""}              { try_cmd {set_db cts_clock_gating_cells [list $ICG_CELL]} }

if {$K(CCOPT)} {
    try_cmd {set_db opt_useful_skew true}
    try_cmd {set_db cts_use_inverters true}            ;# inverter clock: ít tụ hơn buffer
    try_cmd {set_db cts_target_max_transition_clock_tree [expr {0.10*$CLK_PERIOD}]}
    ccopt_design
} else {
    # chỉ dựng cây clock, không useful skew (bản Stylus 25 không còn "ccopt_design -cts")
    try_cmd {set_db opt_useful_skew false}
    try_cmd {set_db cts_opt_useful_skew false}
    if {![try_cmd {clock_design}]} { ccopt_design }
}
opt_design -post_cts
opt_design -post_cts -hold
try_cmd {report_clock_trees -summary -out_file [file join $RUN rpt cts_trees.rpt]}
try_cmd {report_skew_groups -summary -out_file [file join $RUN rpt cts_skew.rpt]}
time_design -post_cts -report_dir [file join $RUN rpt cts_timing]
time_design -post_cts -hold -report_dir [file join $RUN rpt cts_timing_hold]
inv_metrics cts

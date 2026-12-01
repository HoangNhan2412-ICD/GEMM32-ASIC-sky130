# 04_place.tcl - dat cell + toi uu truoc CTS
try_cmd {set_db place_global_timing_driven true}
try_cmd {set_db place_global_reorder_scan false}   ;# khong co scan chain
try_cmd {set_db place_global_cong_effort auto}
try_cmd {set_db place_global_max_density $PLACE_DENSITY}   ;# OL: PL_TARGET_DENSITY
place_opt_design
try_cmd {add_tieoffs}
time_design -pre_cts -report_dir [file join $RUN rpt place_timing]
inv_metrics place

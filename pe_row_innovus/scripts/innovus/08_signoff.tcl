# 08_signoff.tcl - kiem cuoi va xuat file
#   timing co crosstalk + OCV/CPPR o moi view, cong suat theo activity, DRC/antenna,
#   netlist + SDF (cho GLS co SDF) + DEF (+ GDS neu co layer map)
try_cmd {set_db delaycal_enable_si true}
try_cmd {set_db timing_analysis_type ocv}
try_cmd {set_db timing_analysis_cppr both}
if {![try_cmd {time_design -sign_off -report_dir [file join $RUN rpt signoff_timing]}]} {
    time_design -post_route -report_dir [file join $RUN rpt signoff_timing]
}
try_cmd {time_design -post_route -hold -report_dir [file join $RUN rpt signoff_timing_hold]}

set R [file join $RUN rpt]
# setup o view cham (v_ss, v_tt), hold o view nhanh (v_ff, v_tt); bo view khong co
set have {}
catch { set have [get_db analysis_views .name] }
foreach {v mode tag} {v_tt -late setup v_ss -late setup v_tt -early hold v_ff -early hold} {
    if {[lsearch -exact $have $v] < 0} { continue }
    try_cmd {report_timing -view $v $mode -max_paths 10 > $R/signoff_${tag}_$v.rpt}
}
try_cmd {report_area -out_file $R/signoff_area.rpt}
try_cmd {report_clock_trees -summary -out_file $R/signoff_cts.rpt}

set O [file join $RUN out]
write_netlist [file join $O pe_row_final.v]
try_cmd {write_netlist -include_pg_ports [file join $O pe_row_final_pg.v]}
try_cmd {write_sdf -view [main_view] [file join $O pe_row_[main_view].sdf]}
try_cmd {write_def [file join $O pe_row_final.def]}
if {$GDS_MAP ne ""} {
    try_cmd {write_stream [file join $O pe_row.gds] -map_file $GDS_MAP -merge $STD_GDS -unit 1000}
} else { skip "GDS_MAP trong: khong xuat GDS" }

inv_metrics signoff
inv_checks signoff

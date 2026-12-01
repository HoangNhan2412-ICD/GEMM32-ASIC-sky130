# 02_floorplan.tcl - khung va chan giong macro row_v1 cua OpenLane
#   khung : ti le cao/rong ASPECT (row dai, det), mat do core K(UTIL)
#   chan  : giong pin_order.cfg cua gen_openlane_files.py
#     tren : theo tung cot PE j: i_partial_sum_vector[21j..21j+20], o_weight_shift_out[8j..8j+7]
#     duoi : cung thu tu voi o_partial_sum_vector, i_weight_shift_in -> chan cot j tren/duoi thang hang
#     trai : feature, clock, reset, dieu khien
create_floorplan -core_density_size $ASPECT $K(UTIL) $CORE_MARGIN $CORE_MARGIN $CORE_MARGIN $CORE_MARGIN

set PSW 21; set DW 8; set NCOL 32
set top {}; set bot {}
for {set j 0} {$j < $NCOL} {incr j} {
    for {set b 0} {$b < $PSW} {incr b} {
        lappend top "i_partial_sum_vector\[[expr {$PSW*$j+$b}]\]"
        lappend bot "o_partial_sum_vector\[[expr {$PSW*$j+$b}]\]"
    }
    for {set b 0} {$b < $DW} {incr b} {
        lappend top "o_weight_shift_out\[[expr {$DW*$j+$b}]\]"
        lappend bot "i_weight_shift_in\[[expr {$DW*$j+$b}]\]"
    }
}
set left {}
foreach p [get_db ports .name] {
    if {[lsearch -exact $top $p] < 0 && [lsearch -exact $bot $p] < 0} { lappend left $p }
}
if {$PIN_LAYER_V ne "" && $PIN_LAYER_H ne ""} {
    # tren: trai -> phai; duoi: cung trai -> phai (nguoc chieu kim dong ho) de cot j thang hang
    try_cmd {edit_pin -pin $top  -side Top    -layer $PIN_LAYER_V -spread_type side -spread_direction clockwise        -fix_overlap 1}
    try_cmd {edit_pin -pin $bot  -side Bottom -layer $PIN_LAYER_V -spread_type side -spread_direction counterclockwise -fix_overlap 1}
    try_cmd {edit_pin -pin $left -side Left   -layer $PIN_LAYER_H -spread_type side -fix_overlap 1}
} else {
    skip "PIN_LAYER_H/V trong: de Innovus tu dat chan"
}

if {$ENDCAP_CELL ne ""}  { try_cmd {add_endcaps -prefix ENDCAP -cell $ENDCAP_CELL} }
if {$WELLTAP_CELL ne ""} { try_cmd {add_well_taps -cell $WELLTAP_CELL -cell_interval $WELLTAP_PITCH -prefix WELLTAP} }
try_cmd {check_floorplan -out_file [file join $RUN rpt floorplan.rpt]}

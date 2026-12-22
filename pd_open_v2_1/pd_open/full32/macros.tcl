# MACRO_PLACEMENT_TCL: đặt 32 row + 24 SRAM theo plan.tcl. Thiếu hoặc thừa macro thì dừng.
source [file join [file dirname [info script]] plan.tcl]
set block [ord::get_db_block]
set dbu [$block getDbUnitsPerMicron]
set placed 0
foreach inst [$block getInsts] {
    if { ![[$inst getMaster] isBlock] } continue
    set key [plan_key [$inst getName]]
    if { $key eq "" || ![info exists pos($key)] } { error "macros.tcl: không có chỗ cho [$inst getName]" }
    lassign $pos($key) x y w h
    set mw [expr { [[$inst getMaster] getWidth] / double($dbu) }]
    set mh [expr { [[$inst getMaster] getHeight] / double($dbu) }]
    if { $mw > $w + 0.001 || $mh > $h + 0.001 } { error "macros.tcl: [$inst getName] ${mw}x${mh} lớn hơn plan ${w}x${h}" }
    # ngõ ra dout1 của SRAM ở cạnh trên: lật RAM weight để quay xuống mảng
    $inst setOrient [expr { [string match wgt* $key] ? "MX" : "R0" }]
    $inst setLocation [expr { round($x*$dbu) }] [expr { round($y*$dbu) }]
    $inst setPlacementStatus FIRM
    incr placed
}
if { $placed != [array size pos] } { error "macros.tcl: đặt $placed macro, plan có [array size pos]" }
puts "MACROS_PLACED $placed"

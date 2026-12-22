# FOOTPRINT_TCL: đặt cố định mọi chân của row theo row_pins trong plan.tcl
source [file join [file dirname [info script]] .. plan.tcl]
set block [ord::get_db_block]
set dbu [$block getDbUnitsPerMicron]
set tech [ord::get_db_tech]
set placed 0
foreach p [row_pins] {
    lassign $p name layer x0 y0 x1 y1
    set bterm [$block findBTerm $name]
    if { $bterm eq "NULL" } { error "pins.tcl: không có chân $name" }
    set bpin [odb::dbBPin_create $bterm]
    odb::dbBox_create $bpin [$tech findLayer $layer] {*}[lmap v [list $x0 $y0 $x1 $y1] { expr { round($v*$dbu) } }]
    $bpin setPlacementStatus FIRM
    incr placed
}
if { $placed != [llength [$block getBTerms]] } { error "pins.tcl: đặt $placed chân, row có [llength [$block getBTerms]]" }
puts "PINS_PLACED $placed"

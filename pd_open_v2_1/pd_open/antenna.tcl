# PRE_GLOBAL_ROUTE_TCL cho nangate45: gắn diode ANTENNA_X1 vào dây ngõ vào dài.
# LEF của Nangate45 không khai luật antenna nên repair_antennas không thấy gì, còn deck DRC thì kiểm 300:1 mỗi lớp.
# Deck bỏ qua mọi dây có diffusion của driver, nên chỉ dây đi từ chân ngõ vào của khối mới lỗi được.
# 20 um: ở metal7 trở lên (rộng 0,4 um) dây dài cỡ này đã gần chạm giới hạn của BUF_X1.
set block [ord::get_db_block]
set limit [expr { 20 * [$block getDbUnitsPerMicron] }]
set master [[ord::get_db] findMaster ANTENNA_X1]
set added 0
foreach bterm [$block getBTerms] {
    if { [$bterm getIoType] ne "INPUT" || [$bterm getSigType] in {POWER GROUND} } continue
    set net [$bterm getNet]
    set sinks [$net getITerms]
    if { ![llength $sinks] } continue
    set xs {}; set ys {}
    foreach obj [concat [$bterm getBPins] [lmap t $sinks { $t getInst }]] {
        set box [$obj getBBox]
        lappend xs [$box xMin]; lappend ys [$box yMin]
    }
    set xs [lsort -integer $xs]; set ys [lsort -integer $ys]
    if { [lindex $xs end] - [lindex $xs 0] + [lindex $ys end] - [lindex $ys 0] < $limit } continue
    set near [[[lindex $sinks 0] getInst] getBBox]
    set diode [odb::dbInst_create $block $master "ANTENNA_IN_$added"]
    $diode setLocation [$near xMin] [$near yMin]
    $diode setPlacementStatus PLACED
    [$diode findITerm A] connect $net
    incr added
}
puts "INPUT_DIODES $added"
if { $added } {
    global_connect
    detailed_placement
    check_placement -verbose
}

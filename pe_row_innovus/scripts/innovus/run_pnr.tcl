# =============================================================================
# run_pnr.tcl - Innovus (Stylus): netlist -> layout, đủ các bước flow chuẩn
#   01 init  02 floorplan  03 powerplan  04 place  05 cts  06 route
#   07 finishing (lab 10)  08 signoff
# Chạy: EXP=base innovus -stylus -no_gui -files scripts/innovus/run_pnr.tcl -log runs/base/log/innovus
# Dừng giữa chừng: STOP_AFTER=05. Chạy tiếp từ một bước: START_FROM=05 (đọc db của bước 04).
# Db lưu ở runs/<PDK>/<EXP>/db/<bước>.db
# =============================================================================
set HERE [file dirname [info script]]
source [file join $HERE .. common.tcl]
source [file join $HERE metrics.tcl]
banner "INNOVUS  EXP=$EXP  period=$CLK_PERIOD ns"

set STOP_AFTER [expr {[info exists ::env(STOP_AFTER)] ? $::env(STOP_AFTER) : "08"}]
set START_FROM [expr {[info exists ::env(START_FROM)] ? $::env(START_FROM) : "01"}]
set STAGES {01_init 02_floorplan 03_powerplan 04_place 05_cts 06_route 07_finish 08_signoff}
set started 0
foreach s $STAGES {
    set n [string range $s 0 1]
    if {!$started} {
        if {$n ne $START_FROM} { continue }
        set started 1
        if {$n ne "01"} {
            # chạy tiếp: nạp db của bước ngay trước
            set prev [lindex $STAGES [expr {[lsearch -exact $STAGES $s] - 1}]]
            banner "read_db $prev"
            read_db [file join $RUN db $prev.db]
        }
    }
    banner $s
    source [file join $HERE $s.tcl]
    write_db [file join $RUN db $s.db]
    if {$n eq $STOP_AFTER} { break }
}
puts "INNOVUS DONE"
exit

# =============================================================================
# run_pnr.tcl - Innovus (Stylus): netlist -> layout, du cac buoc flow chuan
#   01 init  02 floorplan  03 powerplan  04 place  05 cts  06 route
#   07 finishing (lab 10)  08 signoff
# Chay: EXP=base innovus -stylus -no_gui -files scripts/innovus/run_pnr.tcl -log runs/base/log/innovus
# Dung giua chung: STOP_AFTER=05. Chay tiep tu mot buoc: START_FROM=05 (doc db cua buoc 04).
# Db luu o runs/<PDK>/<EXP>/db/<buoc>.db
# =============================================================================
set HERE [file dirname [info script]]
source [file join $HERE .. common.tcl]
source [file join $HERE metrics.tcl]

# Tuy chon sua hold, goi truoc moi lan opt_design -hold:
#   - in ly do tung net khong sua duoc (de doc trong log)
#   - cho phep doi chut setup lay hold (setup con du nhieu)
# Ten thuoc tinh khac nhau theo version nen moi dong deu try_cmd.
proc hold_opts {} {
    try_cmd {set_db opt_fix_hold_verbose true}
    try_cmd {set_db opt_fix_hold_allow_setup_tns_degrade true}
    try_cmd {set_db opt_fix_hold_allow_setup_wns_degrade true}
    try_cmd {set_db opt_hold_allow_setup_tns_degrade true}
}
# Uncertainty hold sau CTS (chi khi co HOLD_UNC_POST). Goi ngay sau CTS va truoc moi buoc sau do
# (ke ca khi chay tiep tu db). Khong dat duoc thi dung han, tranh chay ca tieng voi rang buoc sai.
proc apply_post_cts_unc {} {
    global HOLD_UNC_POST
    if {$HOLD_UNC_POST eq ""} { return }
    catch {set_interactive_constraint_modes [get_db constraint_modes .name]}
    if {[catch {set_clock_uncertainty -hold $HOLD_UNC_POST [get_clocks clk]} m]} {
        puts "ERROR_STAGE: khong dat duoc uncertainty hold sau CTS: $m"
        exit 1
    }
    catch {set_interactive_constraint_modes {}}
    puts "HOLD_UNC: uncertainty hold sau CTS = $HOLD_UNC_POST ns"
}
banner "INNOVUS  EXP=$EXP  period=$CLK_PERIOD ns"

# Chon buoc: so sanh theo SO (05, 5, " 05" deu hieu la buoc 5), in ra de de kiem tra
proc pnr_stage_num {name def} {
    set v ""
    if {[info exists ::env($name)]} { set v [string trim $::env($name)] }
    if {$v eq ""} { return $def }
    if {[scan $v %d x] != 1 || $x < 1 || $x > 8} {
        puts "ERROR: $name='$v' khong hop le (can 01..08)"; exit 1
    }
    return $x
}
set PNR_START [pnr_stage_num START_FROM 1]
set PNR_STOP  [pnr_stage_num STOP_AFTER 8]
puts "PNR: chay tu buoc $PNR_START toi buoc $PNR_STOP"
set PNR_STAGES {01_init 02_floorplan 03_powerplan 04_place 05_cts 06_route 07_finish 08_signoff}
set PNR_RAN 0
foreach pnr_stg $PNR_STAGES {
    scan [string range $pnr_stg 0 1] %d pnr_k
    if {$pnr_k < $PNR_START} { continue }
    if {$pnr_k > $PNR_STOP}  { break }
    if {$PNR_RAN == 0 && $pnr_k > 1} {
        # chay tiep: nap db cua buoc ngay truoc
        set pnr_prev [lindex $PNR_STAGES [expr {$pnr_k - 2}]]
        banner "read_db $pnr_prev"
        read_db [file join $RUN db $pnr_prev.db]
    }
    banner $pnr_stg
    if {$pnr_k >= 6} { apply_post_cts_unc }
    # loi o buoc nao thi bao ro va thoat Innovus (khong de lai dau nhac @innovus)
    if {[catch {source [file join $HERE $pnr_stg.tcl]} pnr_err]} {
        puts "ERROR_STAGE: $pnr_stg loi: $pnr_err"
        puts "Sua xong thi chay tiep: START_FROM=$pnr_k ./run_exp.sh $EXP"
        exit 1
    }
    # ghi db; loi (vd het dung luong dia) thi bao ro va thoat, khong dung o dau nhac @innovus
    if {[catch {write_db [file join $RUN db $pnr_stg.db]} pnr_err]} {
        puts "ERROR_STAGE: $pnr_stg ghi db loi (kiem tra dung luong dia: df -h ~): $pnr_err"
        exit 1
    }
    incr PNR_RAN
}
if {$PNR_RAN == 0} {
    puts "ERROR: khong chay buoc nao (START_FROM=$PNR_START STOP_AFTER=$PNR_STOP)"
    exit 1
}
puts "INNOVUS DONE"
exit

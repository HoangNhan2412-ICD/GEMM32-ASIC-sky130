# =============================================================================
# common.tcl - dung chung cho Genus va Innovus
#   ROOT : thu muc goi nay
#   EXP  : ten thi nghiem (bien moi truong EXP, mac dinh base)
#   RUN  : runs/<EXP>, noi de moi ket qua cua thi nghiem
# =============================================================================
set ROOT [file normalize [file join [file dirname [info script]] ..]]
# Chon PDK bang bien moi truong PDK: tsmc18 (mac dinh, env.tcl) hoac gpdk045 (env_gpdk045.tcl)
set PDK_TAG [expr {[info exists ::env(PDK)] ? $::env(PDK) : "tsmc18"}]
set ENV_FILE [expr {$PDK_TAG eq "tsmc18" ? "env.tcl" : "env_$PDK_TAG.tcl"}]
if {![file exists [file join $ROOT $ENV_FILE]]} { puts "ERROR: khong co $ENV_FILE cho PDK=$PDK_TAG"; exit 1 }
source [file join $ROOT $ENV_FILE]
source [file join $ROOT scripts exp.tcl]

# ACT_MAP=1: Genus doc VCD o muc RTL (ten khop 100%), anh xa sang netlist, ghi SAIF cho Innovus.
# Chay vao thu muc rieng <exp>_am de so voi ban cu.
set ACT_MAP [expr {[info exists ::env(ACT_MAP)] ? $::env(ACT_MAP) : 0}]
set RUN_NAME [expr {$ACT_MAP ? "${EXP}_am" : $EXP}]
# HOLD_UNC_POST=<ns>: sau CTS clock da propagated (skew tinh that), uncertainty hold chi con
# jitter + margin. Bo trong = giu nguyen CLK_UNCERTAINTY_HOLD o moi buoc (giong OpenLane).
# Chay vao thu muc rieng <...>_hu de so voi ban giu nguyen.
set HOLD_UNC_POST [expr {[info exists ::env(HOLD_UNC_POST)] ? [string trim $::env(HOLD_UNC_POST)] : ""}]
if {$HOLD_UNC_POST ne ""} { append RUN_NAME _hu }
set RUN [file join $ROOT runs $PDK_TAG $RUN_NAME]
foreach d {syn db rpt out metrics log} { file mkdir [file join $RUN $d] }

# Chay mot lenh; loi thi in WARNING_TRY roi di tiep (lenh lech version khong lam dung flow).
# Sau moi lan chay: grep WARNING_TRY trong log de biet lenh nao can sua theo version server.
proc try_cmd {cmd} {
    if {[catch {uplevel 1 $cmd} msg]} {
        puts "WARNING_TRY: $cmd\n    -> $msg"
        return 0
    }
    return 1
}
proc skip {what} { puts "WARNING_SKIP: $what" }
proc banner {s} { puts "\n==================== $s ====================\n" }

# Ghi metric dang key=value, moi giai doan mot file: runs/<EXP>/metrics/<stage>.txt
proc metric_write {stage kv} {
    global RUN EXP CLK_PERIOD
    set f [open [file join $RUN metrics $stage.txt] w]
    puts $f "exp=$EXP"
    puts $f "pdk=$::PDK_TAG"
    puts $f "stage=$stage"
    puts $f "clk_period_ns=$CLK_PERIOD"
    foreach {k v} $kv { puts $f "$k=$v" }
    close $f
}

# Sinh file SDC theo chu ky hien tai (Genus va Innovus dung chung).
proc gen_sdc {path} {
    global CLK_PORT RST_PORT CLK_PERIOD IO_DELAY_PCT CLK_UNCERTAINTY_SETUP CLK_UNCERTAINTY_HOLD
    global INPUT_TRANSITION OUTPUT_LOAD DRIVE_CELL DRIVE_PIN CLK_TRANSITION TIMING_DERATE MAX_FANOUT
    set io [format %.4f [expr {$CLK_PERIOD * $IO_DELAY_PCT}]]
    set f [open $path w]
    puts $f "# sinh tu dong boi common.tcl (chu ky $CLK_PERIOD ns), giong base.sdc cua OpenLane 1.0.2"
    puts $f "create_clock -name clk -period $CLK_PERIOD \[get_ports $CLK_PORT\]"
    puts $f "set_clock_uncertainty -setup $CLK_UNCERTAINTY_SETUP \[get_clocks clk\]"
    puts $f "set_clock_uncertainty -hold  $CLK_UNCERTAINTY_HOLD \[get_clocks clk\]"
    puts $f "set_clock_transition $CLK_TRANSITION \[get_clocks clk\]"
    puts $f "set_timing_derate -early [expr {1.0 - $TIMING_DERATE}]"
    puts $f "set_timing_derate -late  [expr {1.0 + $TIMING_DERATE}]"
    puts $f "set_max_fanout $MAX_FANOUT \[current_design\]"
    puts $f "set ins \[remove_from_collection \[all_inputs\] \[get_ports {$CLK_PORT $RST_PORT}\]\]"
    puts $f "set_input_delay  $io -clock clk \$ins"
    puts $f "set_output_delay $io -clock clk \[all_outputs\]"
    # reset bat dong bo: khong tinh timing qua chan reset
    puts $f "set_false_path -from \[get_ports $RST_PORT\]"
    if {$DRIVE_CELL ne ""} {
        # khong tim thay cell thi tu lui ve input transition (khong lam hong viec doc SDC)
        puts $f "if \{\[catch \{set_driving_cell -lib_cell $DRIVE_CELL -pin $DRIVE_PIN \$ins\}\]\} \{ set_input_transition $INPUT_TRANSITION \$ins \}"
    } else {
        puts $f "set_input_transition $INPUT_TRANSITION \$ins"
    }
    puts $f "set_load $OUTPUT_LOAD \[all_outputs\]"
    close $f
}

# View dung de bao cong suat va nang luong: TT neu co lib TT, khong thi SS
proc main_view {} {
    if {[llength $::LIB_TT] > 0} { return v_tt }
    return v_ss
}

# Danh sach LEF (bo o trong, vi co PDK gop tech va cell trong mot file)
proc lef_list {} {
    set l {}
    foreach f [concat [list $::TECH_LEF] $::CELL_LEFS] { if {$f ne ""} { lappend l $f } }
    return $l
}

# Danh sach lib theo corner (them lib Vt khac khi thi nghiem mvt)
proc libs_of {corner} {
    global K
    set base [set ::LIB_$corner]
    if {$K(MVT)} { set base [concat $base [set ::LIB_${corner}_MVT]] }
    return $base
}

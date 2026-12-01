# =============================================================================
# syn.tcl - Genus: RTL -> netlist cho ProcessingElementRow
# Chay: EXP=base genus -no_gui -files scripts/genus/syn.tcl -log runs/base/log/genus
# Ra: runs/<EXP>/syn/netlist.v, netlist.sdc, rpt/syn_*.rpt
# =============================================================================
source [file join [file dirname [info script]] .. common.tcl]
banner "GENUS  EXP=$EXP  period=$CLK_PERIOD ns"

set_db max_cpus_per_server $CORES
set_db information_level 1   ;# log gon; tang len 7 khi can go loi Genus

# ---- thu vien --------------------------------------------------------------
# tong hop o corner cham (SS) neu co, nhu flow chuan; khong co thi dung TT
set libs [libs_of SS]
if {[llength $libs] == 0} { set libs [libs_of TT] }
if {[llength $libs] == 0} { puts "ERROR: LIB_SS va LIB_TT trong env.tcl deu trong"; exit 1 }
read_libs $libs
if {[llength [lef_list]] > 0} { try_cmd {read_physical -lef [lef_list]} }
foreach c $DONT_USE { try_cmd {set_db [get_db lib_cells */$c] .dont_use true} }

# ---- RTL (khong sua; define giong row_v1) ----------------------------------
set_db init_hdl_search_path [file join $ROOT rtl]
set rtl [list [file join $ROOT rtl PE.v] [file join $ROOT rtl PE_row.v]]
# file define dat truoc de chac chan GEMM_DP_RESET=0 co hieu luc o moi version
set dfile [file join $RUN syn defines.v]
set f [open $dfile w]
foreach d $HDL_DEFINES { lassign [split $d =] n v; puts $f "`define $n $v" }
close $f
read_hdl [concat [list $dfile] $rtl]
elaborate $DESIGN
check_design -unresolved

gen_sdc [file join $RUN syn input.sdc]
read_sdc [file join $RUN syn input.sdc]

# ---- activity theo ten RTL (ACT_MAP=1) ----------------------------------------
# Doc VCD khi thiet ke con o muc RTL nen ten thanh ghi khop het; Genus/Joules giu
# anh xa RTL -> cong qua tong hop (RTLStim2Gate), sau syn_opt ghi SAIF theo ten netlist.
proc act_window_genus {} {
    set t0 ""; set t1 ""
    set w [file join $::ROOT sim out window.txt]
    if {[file exists $w]} {
        set f [open $w]
        foreach l [split [read $f] \n] {
            regexp {^start_ns=([0-9.]+)} $l -> t0
            regexp {^end_ns=([0-9.]+)} $l -> t1
        }
        close $f
    }
    return [list $t0 $t1]
}
set GATE_SAIF [file join $RUN syn activity_gate.saif]
if {$ACT_MAP} {
    catch { puts "STIM_ATTRS: [get_db attributes *stim*]" }
    catch { puts "STIM_ATTRS: [get_db attributes *rtl*stim*]" }
    lassign [act_window_genus] t0 t1
    set R0 [file join $RUN rpt]
    if {![try_cmd {read_stimulus -file $ACT_VCD -dut_instance tb.dut -start ${t0}ns -end ${t1}ns -dump_auto_mapping -report_missing_signals design -out $R0/stim_missing_rtl.rpt}]} {
        try_cmd {read_stimulus -file $ACT_VCD -dut_instance tb.dut}
    }
}

# ---- ky thuat theo thi nghiem -------------------------------------------------
if {$K(CG)} {
    set_db lp_insert_clock_gating true
    try_cmd {set_db lp_clock_gating_min_flops 4}
    if {$ICG_CELL ne ""} { try_cmd {set_db lp_clock_gating_cell [get_db lib_cells */$ICG_CELL]} }
}
if {$K(MBFF)} {
    try_cmd {set_db use_multibit_cells true}
    try_cmd {set_db multibit_allow_unused_bits false}
}
if {$K(MVT)} {
    # cho tool doi Vt theo slack: path du slack -> HVT (ro it)
    try_cmd {set_db opt_leakage_to_dynamic_ratio 1.0}
    try_cmd {set_db leakage_power_effort high}
}
proc read_activity_genus {} {
    global ACT_SAIF ACT_VCD ACT_SCOPE
    if {[file exists $ACT_SAIF]} {
        if {[try_cmd {read_saif -instance $ACT_SCOPE $ACT_SAIF}]} { return 1 }
    }
    if {[file exists $ACT_VCD]} {
        set sc [string map {/ .} $ACT_SCOPE]
        if {[try_cmd {read_vcd -static -vcd_scope $sc $ACT_VCD}]} { return 1 }
    }
    skip "khong doc duoc file activity (chay sim/run_sim.sh truoc)"
    return 0
}
if {$K(ACT)} {
    if {!$ACT_MAP} { read_activity_genus }
    try_cmd {set_db design_power_effort high}
    try_cmd {set_db opt_leakage_to_dynamic_ratio 0.5}
}

# ---- tong hop ----------------------------------------------------------------
syn_generic
syn_map
syn_opt

# cong suat bao bang CUNG file activity cho moi thi nghiem (doc sau toi uu neu khong phai "act")
if {!$K(ACT) && !$ACT_MAP} { read_activity_genus }

# ACT_MAP: ghi SAIF theo ten netlist cho Innovus (Genus 25: write_saif [design] > file;
# khong dung -computed: chi ghi flop + chan vao, mach to hop de Innovus tu lan truyen)
if {$ACT_MAP} {
    set ok 0
    foreach c {{write_saif > $GATE_SAIF} {write_saif $DESIGN > $GATE_SAIF}} {
        file delete -force $GATE_SAIF
        if {[try_cmd $c] && [file exists $GATE_SAIF] && [file size $GATE_SAIF] > 100} { set ok 1; break }
    }
    puts "ACT_MAP: SAIF cong [expr {$ok ? "OK $GATE_SAIF ([file size $GATE_SAIF] byte)" : "KHONG GHI DUOC"}]"
}

set R [file join $RUN rpt]
report_timing -max_paths 5      > $R/syn_timing.rpt
report_area                     > $R/syn_area.rpt
report_gates                    > $R/syn_gates.rpt
report_power                    > $R/syn_power.rpt
try_cmd {report_clock_gating    > $R/syn_clock_gating.rpt}
try_cmd {report_multibit_inferencing > $R/syn_multibit.rpt}
report_qor                      > $R/syn_qor.rpt

write_hdl > [file join $RUN syn netlist.v]
write_sdc > [file join $RUN syn netlist.sdc]

# metric nhanh cua synthesis (tong hop chi tiet do tools/collect_metrics.py doc report)
set all NA; set seq NA
try_cmd {set all [llength [get_db insts]]}
try_cmd {set seq [llength [get_db insts -if {.is_flop}]]}
metric_write syn [list n_insts $all n_seq $seq]
puts "GENUS DONE"
exit

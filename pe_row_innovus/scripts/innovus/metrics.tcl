# =============================================================================
# metrics.tcl - do so sau moi giai doan Innovus (giong create_snapshot/report_metric
# trong lab, nhung ghi ra file text de gom nhieu thi nghiem vao mot bang).
# Moi phep do boc catch: phep nao khong chay duoc tren version cua server thi ghi NA.
# =============================================================================

set ::ACT_LOADED 0
proc act_window {} {
    global ROOT
    set w [file join $ROOT sim out window.txt]
    set t0 ""; set t1 ""
    if {[file exists $w]} {
        set f [open $w]
        foreach l [split [read $f] \n] {
            if {[regexp {^start_ns=([0-9.]+)} $l -> v]} { set t0 $v }
            if {[regexp {^end_ns=([0-9.]+)} $l -> v]}   { set t1 $v }
        }
        close $f
    }
    return [list $t0 $t1]
}
proc load_activity {} {
    global ACT_VCD ACT_SAIF ACT_SCOPE
    if {$::ACT_LOADED} { return 1 }
    # SAIF do Genus ghi theo ten netlist (ACT_MAP=1): uu tien vi khop gan het net
    set gs [file join $::RUN syn activity_gate.saif]
    if {[file exists $gs]} {
        foreach c {{read_activity_file -format SAIF $gs} {read_activity_file -format SAIF -scope $::DESIGN $gs}} {
            if {[try_cmd $c]} { set ::ACT_LOADED 1; puts "ACT: dung SAIF cong tu Genus"; return 1 }
        }
    }
    if {[file exists $ACT_SAIF] && [try_cmd {read_activity_file -format SAIF -scope $ACT_SCOPE $ACT_SAIF}]} {
        set ::ACT_LOADED 1; return 1
    }
    if {[file exists $ACT_VCD]} {
        # chi lay dung cua so tinh (window.txt do testbench ghi)
        lassign [act_window] t0 t1
        if {$t0 ne "" && [try_cmd {read_activity_file -format VCD -scope $ACT_SCOPE -start ${t0}ns -end ${t1}ns $ACT_VCD}]} {
            set ::ACT_LOADED 1; return 1
        }
        if {[try_cmd {read_activity_file -format VCD -scope $ACT_SCOPE $ACT_VCD}]} {
            set ::ACT_LOADED 1; return 1
        }
    }
    skip "Innovus chua doc duoc activity: cong suat se la vectorless, KHONG dung de so"
    return 0
}

proc cell_kind {name} {
    global FILLER_CELLS DECAP_CELLS WELLTAP_CELL ENDCAP_CELL ICG_CELL CTS_BUF_CELLS CTS_INV_CELLS
    if {[lsearch -exact $FILLER_CELLS $name] >= 0} { return filler }
    if {[lsearch -exact $DECAP_CELLS  $name] >= 0} { return decap }
    if {$name eq $WELLTAP_CELL || $name eq $ENDCAP_CELL} { return phys }
    if {$name eq $ICG_CELL || [regexp -nocase {ICG|TLAT|CKGATE|CLKGATE} $name]} { return icg }
    if {[lsearch -exact [concat $CTS_BUF_CELLS $CTS_INV_CELLS] $name] >= 0 \
        || [regexp -nocase {^(CLK|CK)(BUF|INV)} $name]} { return clkbuf }
    return logic
}

proc bbox_area {bb} {
    if {[llength $bb] == 1} { set bb [lindex $bb 0] }
    lassign $bb x1 y1 x2 y2
    return [format %.3f [expr {($x2-$x1)*($y2-$y1)}]]
}

proc inv_metrics {stage} {
    global RUN
    set R [file join $RUN rpt]
    set kv {}

    # --- timing: WNS theo tung view (ns) ---
    set views {}
    catch { set views [get_db analysis_views .name] }
    foreach {tag view early} {setup_tt v_tt 0 setup_ss v_ss 0 hold_tt v_tt 1 hold_ff v_ff 1} {
        set s NA
        if {[llength $views] > 0 && [lsearch -exact $views $view] < 0} { lappend kv wns_$tag NA; continue }
        catch {
            set opt [expr {$early ? "-early" : "-late"}]
            set p [report_timing -collection -max_paths 1 $opt -view $view]
            if {[sizeof_collection $p] > 0} { set s [get_property $p slack] }
        }
        lappend kv wns_$tag $s
    }

    # --- so cell va dien tich theo loai (um2) ---
    array set n {logic 0 filler 0 decap 0 phys 0 icg 0 clkbuf 0}
    array set a {logic 0 filler 0 decap 0 phys 0 icg 0 clkbuf 0}
    catch {
        foreach i [get_db insts] {
            set k [cell_kind [get_db $i .base_cell.name]]
            incr n($k)
            set a($k) [expr {$a($k) + [get_db $i .area]}]
        }
    }
    foreach k {logic icg clkbuf filler decap phys} {
        lappend kv n_$k $n($k) area_$k [format %.3f $a($k)]
    }
    # dien tich "chuc nang" = logic + icg + buffer clock (khong tinh filler/decap/tap)
    lappend kv area_func [format %.3f [expr {$a(logic) + $a(icg) + $a(clkbuf)}]]
    set nreg NA
    catch { set nreg [sizeof_collection [all_registers]] }
    lappend kv n_reg $nreg
    # cell cua cay clock that: cell lai net clock (khong tinh buffer sua hold, du ten CLKBUF*)
    set nct NA
    catch {
        set ct {}
        foreach n [get_db nets -if {.is_clock==true}] {
            foreach i [get_db $n .drivers.inst] {
                if {$i ne "" && ![get_db $i .base_cell.is_sequential]} { lappend ct $i }
            }
        }
        set nct [llength [lsort -unique $ct]]
    }
    lappend kv n_clktree $nct

    # --- core/die ---
    set core NA; set die NA
    catch { set core [bbox_area [get_db current_design .core_bbox]] }
    catch { set die  [bbox_area [get_db current_design .bbox]] }
    lappend kv area_core $core area_die $die

    # --- chieu dai day tin hieu (um), chi co sau route ---
    set wl NA
    catch {
        set wl 0
        foreach l [get_db [get_db nets -if {.is_power==false && .is_ground==false}] .wires.length] {
            set wl [expr {$wl + $l}]
        }
        set wl [format %.1f $wl]
    }
    lappend kv wirelength $wl

    # --- cong suat: cung mot file activity cho moi thi nghiem ---
    set act [load_activity]
    lappend kv activity_loaded $act
    lappend kv power_view [main_view]
    if {![try_cmd {report_power -view [main_view] -out_file $R/power_$stage.rpt}]} {
        try_cmd {report_power -out_file $R/power_$stage.rpt}
    }
    lappend kv power_report $R/power_$stage.rpt

    metric_write $stage $kv
    puts "METRICS $stage: $kv"
}

# Kiem vat ly, dem marker (DRC, antenna)
proc inv_checks {stage} {
    global RUN
    set R [file join $RUN rpt]
    set kv {}
    # moi lan kiem xoa marker cu truoc, de khong dem lan marker cua lan kiem khac
    set drc NA; set ant NA; set conn NA
    catch { delete_markers -all }
    catch { check_drc -out_file $R/drc_$stage.rpt; set drc [llength [get_db markers]] }
    catch { delete_markers -all }
    catch { check_process_antenna -out_file $R/antenna_$stage.rpt; set ant [llength [get_db markers]] }
    catch { delete_markers -all }
    catch { check_connectivity -out_file $R/conn_$stage.rpt; set conn [llength [get_db markers]] }
    try_cmd {check_filler -out_file $R/filler_$stage.rpt}
    lappend kv drc_markers $drc antenna_markers $ant conn_markers $conn
    metric_write ${stage}_checks $kv
}

# 07_finish.tcl - chip finishing theo dung thu tu lab 10
#   1 via nhieu lo  2 gian day  3 lam to day  4 filler/decap
#   5 sua DRC + timing  6 metal fill  7 toi uu lai sau fill  -> sau moi buoc time_design
# Lenh nao o server khac version: chep dung lenh trong lab 10 vao file user/lab10_<buoc>.tcl,
# script se dung file do thay cho lenh mac dinh.
proc lab10 {step default_cmds} {
    global ROOT
    set u [file join $ROOT user lab10_$step.tcl]
    if {[file exists $u]} { puts "lab10 $step: dung $u"; uplevel #0 [list source $u]; return }
    foreach c $default_cmds { uplevel #0 [list try_cmd $c] }
}
proc tcheck {tag} {
    global RUN
    try_cmd {time_design -post_route -report_dir [file join $RUN rpt finish_$tag]}
}

# 1. via nhieu lo
lab10 via { {route_design -via_opt} }
tcheck via

# 2. gian day
lab10 spread { {route_design -wire_opt} }
tcheck spread

# 3. lam to day: chi net con du slack (WIDEN_MIN_SLACK), rong WIDEN_FACTOR lan.
#    Lenh NDR khac nhau theo version nen mac dinh chi bao; chep lenh lab 10 vao user/lab10_widen.tcl.
lab10 widen { {puts "WARNING_SKIP: chua co user/lab10_widen.tcl, bo qua buoc lam to day"} }
tcheck widen

# 4. filler / decap
try_cmd {set_db add_fillers_check_drc true}
if {$K(DECAP) eq "ir"} {
    # giai doan 2: decap chi o diem nong IR do scripts/voltus/ir.tcl sinh ra
    set plan [file join $RUN rpt decap_plan.tcl]
    if {[file exists $plan]} { source $plan } else { skip "chua co $plan (chay scripts/voltus/ir.tcl tren ban base truoc)" }
    set fill $FILLER_CELLS
} else {
    # base: lap decap truoc roi filler, giong cach OpenLane dang lap cho trong
    set fill [concat $DECAP_CELLS $FILLER_CELLS]
}
if {[llength $fill] > 0} { add_fillers -base_cells $fill -prefix FILLER } else { skip "FILLER_CELLS trong" }

# 5. sua DRC roi timing (DRV truoc, roi setup/hold)
try_cmd {route_eco -fix_drc}
opt_design -post_route -drv
hold_opts
opt_design -post_route -setup -hold
tcheck eco

# 6. metal fill
if {[llength $FILL_LAYERS] > 0} {
    lab10 fill [list [list add_metal_fill -layers $FILL_LAYERS -nets [list $GND_NET]]]
} else {
    lab10 fill { {add_metal_fill} }
}
tcheck fill

# 7. metal fill them tu dung len day -> hold/setup lech lai. Tinh lai RC co fill
#    roi toi uu them mot luot (chi sua cho vi pham, khong dung lai layout)
try_cmd {set_db extract_rc_engine post_route}
hold_opts
try_cmd {opt_design -post_route -setup -hold}
# day moi sinh ra co the cham fill: cat bot fill cho het vi pham khoang cach
try_cmd {trim_metal_fill}
tcheck post_fill

inv_metrics finish
inv_checks finish

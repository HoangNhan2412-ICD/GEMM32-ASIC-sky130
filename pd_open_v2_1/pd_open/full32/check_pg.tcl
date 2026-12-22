# POST_PDN_TCL: mọi row và SRAM phải có nguồn. ORFS tắt bước này và Nangate45 không có LVS, nên thiếu nguồn sẽ không ai báo.
foreach net {VDD VSS} { check_power_grid -net $net -floorplanning }
set macros 0
foreach inst [[ord::get_db_block] getInsts] {
    if { ![[$inst getMaster] isBlock] } continue
    incr macros
    foreach iterm [$inst getITerms] {
        if { [[$iterm getMTerm] getSigType] in {POWER GROUND} && [$iterm getNet] eq "NULL" } {
            error "check_pg.tcl: [$inst getName]/[[$iterm getMTerm] getName] chưa nối nguồn"
        }
    }
}
puts "MACROS_POWERED $macros"

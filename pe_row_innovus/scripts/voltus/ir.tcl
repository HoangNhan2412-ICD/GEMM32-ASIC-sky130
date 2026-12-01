# =============================================================================
# ir.tcl - GIAI DOAN 2 (thi nghiem decapir): phan tich IR tren layout base
# Day la KHUNG: lenh rail analysis khac nhau nhieu giua cac version Voltus/Innovus.
# Doi chieu voi bai lab Voltus cua khoa hoc roi sua phan danh dau TODO.
# Chay:  EXP=base innovus -stylus -no_gui -files scripts/voltus/ir.tcl
# Ra:    runs/base/rpt/ir/  (ban do sut ap)  va goi y cho runs/decapir/rpt/decap_plan.tcl
# =============================================================================
source [file join [file dirname [info script]] .. common.tcl]
source [file join [file dirname [info script]] .. innovus metrics.tcl]
read_db [file join $RUN db 08_signoff.db]
set IR [file join $RUN rpt ir]
file mkdir $IR

load_activity
# TODO(lab Voltus): cong suat theo activity, dang dynamic de thay cho sut ap khi nhieu cell cung lat
try_cmd {set_db power_method dynamic_vectorbased}
try_cmd {report_power -view [main_view] -out_dir $IR/power}

# TODO(lab Voltus): cau hinh rail analysis (thu vien luoi nguon .cl, nguon dat o ring)
try_cmd {set_rail_analysis_config -method dynamic -accuracy xd -analysis_view [main_view] \
          -power_grid_library {} -temperature [expr {[main_view] eq "v_tt" ? $TEMP_TT : $TEMP_SS}]}
try_cmd {set_power_data -format current -scale 1 [glob -nocomplain $IR/power/*.ptiavg]}
try_cmd {report_rail -type net -output_dir $IR $PWR_NET}
try_cmd {report_rail -type net -output_dir $IR $GND_NET}

puts "IR DONE: xem $IR. Chon cac vung sut ap cao nhat roi viet runs/decapir/rpt/decap_plan.tcl"
puts "(mau o user/decap_plan_template.tcl), sau do chay ./run_exp.sh decapir"
exit

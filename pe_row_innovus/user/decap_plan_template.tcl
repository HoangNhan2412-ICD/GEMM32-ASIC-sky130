# decap_plan_template.tcl - mau cho thi nghiem decapir (giai doan 2)
# Chep thanh runs/decapir/rpt/decap_plan.tcl sau khi da co ban do IR cua base
# (scripts/voltus/ir.tcl). Y tuong: chi dat decap o vung sut ap cao, cho con lai de
# 07_finish.tcl lap bang filler thuong.
#
# Moi vung: {x1 y1 x2 y2} (um) lay tu ban do IR. Doi lenh cho khop version server
# (doi chieu lab Voltus/Innovus cua khoa hoc).
set hotspots {
    {0 0 10 10}
}
foreach box $hotspots {
    try_cmd {add_fillers -base_cells $DECAP_CELLS -area $box -prefix DECAP_IR}
}

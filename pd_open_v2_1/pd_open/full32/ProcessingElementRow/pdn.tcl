# Nguồn trong row: rail metal1 và một cặp sọc metal4 mỗi cột PE. Chip nối vào metal4 bằng metal5 (../pdn.tcl).
set_voltage_domain -name {CORE} -power {VDD} -ground {VSS}
define_pdn_grid -name {grid} -voltage_domains {CORE} -pins {metal4}
add_pdn_stripe -grid {grid} -layer {metal1} -width {0.17} -pitch {2.4} -offset {0} -followpins
add_pdn_stripe -grid {grid} -layer {metal4} -width {0.48} -pitch {53.2} -offset {1.1}
add_pdn_connect -grid {grid} -layers {metal1 metal4}

# Lưới của ORFS nangate45, riêng metal4 dày gấp đôi: khe giữa hai SRAM nào cũng có đủ VDD và VSS
set_voltage_domain -name {CORE} -power {VDD} -ground {VSS}
define_pdn_grid -name {grid} -voltage_domains {CORE} -pins {metal7}
add_pdn_stripe -grid {grid} -layer {metal1} -width {0.17} -pitch {2.4} -offset {0} -followpins
add_pdn_stripe -grid {grid} -layer {metal4} -width {0.48} -pitch {28.0} -offset {2}
add_pdn_stripe -grid {grid} -layer {metal7} -width {1.40} -pitch {30.0} -offset {2}
add_pdn_connect -grid {grid} -layers {metal1 metal4}
add_pdn_connect -grid {grid} -layers {metal4 metal7}
# trên row và SRAM (chân nguồn metal4)
define_pdn_grid -name {macro} -voltage_domains {CORE} -macro -orient {R0 R180 MX MY} -halo {2.0 2.0 2.0 2.0} -default
add_pdn_stripe -grid {macro} -layer {metal5} -width {0.93} -pitch {10.0} -offset {2}
add_pdn_stripe -grid {macro} -layer {metal6} -width {0.93} -pitch {10.0} -offset {2}
add_pdn_connect -grid {macro} -layers {metal4 metal5}
add_pdn_connect -grid {macro} -layers {metal5 metal6}
add_pdn_connect -grid {macro} -layers {metal6 metal7}

set clk_period 10.0
create_clock -name core_clock -period $clk_period [get_ports i_clk]
create_clock -name vclk_core -period $clk_period
# Khối bên ngoài cũng nhận clock trễ cỡ cây clock của row (đo ở CTS: khoảng 0,4 ns). Để 0 thì tool tưởng mọi ngõ vào
# vi phạm hold và chèn hàng nghìn buffer. Dùng -source vì ORFS đặt mọi clock là propagated sau CTS.
set_clock_latency -source 0.4 [get_clocks vclk_core]
set_input_delay  -max 3.0 -clock vclk_core [all_inputs -no_clocks]
# row 0 nhận feature thẳng từ SRAM, SRAM ra dữ liệu sau sườn xuống (5 ns)
set_input_delay  -max 6.5 -clock vclk_core [get_ports {i_feature_value[*]}]
set_output_delay -max 3.0 -clock vclk_core [all_outputs]
# Hold sửa trong row: khe giữa hai row không đặt được cell
set_input_delay  -min 0.0 -clock vclk_core [all_inputs -no_clocks]
set_output_delay -min 0.0 -clock vclk_core [all_outputs]

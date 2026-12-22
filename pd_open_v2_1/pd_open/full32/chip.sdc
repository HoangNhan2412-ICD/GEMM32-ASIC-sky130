# SRAM OpenRAM ra dữ liệu sau sườn xuống: đường SRAM -> flop chỉ có 5 ns
set clk_period 10.0
set io_delay [expr { $clk_period * 0.2 }]
create_clock -name core_clock -period $clk_period [get_ports S_AXI_ACLK]
create_clock -name vclk_core -period $clk_period
set_input_delay $io_delay -clock vclk_core [all_inputs -no_clocks]
set_output_delay $io_delay -clock vclk_core [all_outputs]

# 10 ns giống bản FPGA và các bản PD khác. Muốn ép tốc độ thì giảm clk_period.
set clk_period 10.0
set io_delay [expr { $clk_period * 0.2 }]
create_clock -name core_clock -period $clk_period [get_ports clk]
create_clock -name vclk_core -period $clk_period
set_input_delay $io_delay -clock vclk_core [all_inputs -no_clocks]
set_output_delay $io_delay -clock vclk_core [all_outputs]

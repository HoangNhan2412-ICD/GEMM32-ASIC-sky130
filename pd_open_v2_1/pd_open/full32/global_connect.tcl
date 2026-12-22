source $::env(PLATFORM_DIR)/global_connect.tcl
# chân nguồn của OpenRAM FreePDK45 tên vdd, gnd
add_global_connection -net {VDD} -inst_pattern {.*} -pin_pattern {^vdd$} -power
add_global_connection -net {VSS} -inst_pattern {.*} -pin_pattern {^gnd$} -ground

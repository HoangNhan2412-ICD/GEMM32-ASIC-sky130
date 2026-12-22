# Một hàng 32 PE, làm khối cứng dùng lại 32 lần. Chỉ dùng metal1-4: metal5 trở lên để chip đi dây ngang qua.
HERE := $(abspath $(dir $(lastword $(MAKEFILE_LIST)))/..)
export PLATFORM        = nangate45
export DESIGN_NAME     = ProcessingElementRow
export DESIGN_NICKNAME = gemm32_full_ProcessingElementRow
export VERILOG_FILES   = $(HERE)/../../rtl/PE_row.v $(HERE)/../../rtl/PE.v
export VERILOG_DEFINES = -D MAC_MODEL
export SDC_FILE        = $(HERE)/ProcessingElementRow/row.sdc

export DIE_AREA  = 0 0 1702.4 44.8
export CORE_AREA = 1.9 1.4 1700.5 43.4
export FOOTPRINT_TCL = $(HERE)/ProcessingElementRow/pins.tcl
export PDN_TCL       = $(HERE)/ProcessingElementRow/pdn.tcl
# override: config của platform đọc sau file này và gán lại các biến lớp
override export MAX_ROUTING_LAYER     = metal4
override export MIN_CLK_ROUTING_LAYER = metal2

export PLACE_DENSITY_LB_ADDON = 0.08
export TNS_END_PERCENT        = 100
export SKIP_PIN_SWAP          = 1
export PRE_GLOBAL_ROUTE_TCL   = $(HERE)/../antenna.tcl

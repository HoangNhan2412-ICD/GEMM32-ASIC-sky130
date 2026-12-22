# GEMM32 V2.1 đủ 32x32 trên Nangate45 (FreePDK45): 32 row là khối cứng, 24 SRAM OpenRAM 64x512.
# Chạy bằng ../run.sh nangate45 full32. Hình khối: plan.tcl (check.py kiểm DIE/CORE khớp plan.tcl).
HERE := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
RTL  := $(HERE)/../../rtl
export PLATFORM        = nangate45
export DESIGN_NAME     = GEMM_top
export DESIGN_NICKNAME = gemm32_full
export BLOCKS          = ProcessingElementRow

# memory.sv: vỏ SRAM 45nm. PE_array.v: bản gốc, chỉ bỏ #(...) khi gọi row vì row là khối cứng.
export VERILOG_FILES = $(RTL)/GEMM_top.v $(RTL)/tile.sv $(RTL)/reader.sv $(RTL)/Control_register_file.v \
    $(RTL)/Feature_stream_slave.v $(RTL)/Weight_stream_slave.v $(RTL)/Result_stream_master.v \
    $(RTL)/feature_axis_v1_0_feature_axis.v $(RTL)/weight_axis_v1_0_weight_axis.v $(RTL)/result_axis_v1_0_result_axis.v \
    $(HERE)/rtl/PE_array.v $(HERE)/rtl/memory.sv
export SDC_FILE = $(HERE)/chip.sdc

SRAM := $(HERE)/sram/out/gemm_sram_1rw1r_64x512
export ADDITIONAL_LEFS = $(SRAM).lef
export ADDITIONAL_LIBS = $(SRAM).lib
export ADDITIONAL_GDS  = $(SRAM).gds
export GLOBAL_CONNECT_TCL = $(HERE)/global_connect.tcl

export DIE_AREA  = 0 0 2356.76 3021.2
export CORE_AREA = 10.64 11.2 2346.12 3010
export MACRO_PLACEMENT_TCL = $(HERE)/macros.tcl
export PDN_TCL             = $(HERE)/pdn.tcl
export POST_PDN_TCL        = $(HERE)/check_pg.tcl
export GPL_PLACE_IOS          = 1
export PLACE_DENSITY_LB_ADDON = 0.10
export TNS_END_PERCENT        = 100
# Hold tính lại bằng dây thật kém ước lượng lúc route khoảng 0,04 ns
export HOLD_SLACK_MARGIN      = 0.06
# Bài học SKY130: tool đổi chân cell không giao hoán làm sai logic mà LVS vẫn khớp
export SKIP_PIN_SWAP          = 1
export PRE_GLOBAL_ROUTE_TCL   = $(HERE)/../antenna.tcl

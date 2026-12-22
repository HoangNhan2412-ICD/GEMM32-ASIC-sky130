# Cấu hình OpenROAD-flow-scripts. Đổi platform/khối bằng run.sh, không cần sửa file này.
#   GEMM_BLOCK=chip: cả chip V2.1 thu nhỏ (gemm_io)    GEMM_BLOCK=pe: chỉ mảng PE (gemm_pe_top)
HERE := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
RTL  := $(HERE)/../rtl
export PLATFORM   ?= nangate45
export GEMM_BLOCK ?= chip
export ARRAY_SIZE ?= 8

export DESIGN_NICKNAME = gemm32_v2_1
export FLOW_VARIANT    = $(GEMM_BLOCK)$(ARRAY_SIZE)
PE_FILES = $(RTL)/PE_array.v $(RTL)/PE_row.v $(RTL)/PE.v
ifeq ($(GEMM_BLOCK),pe)
export DESIGN_NAME        = gemm_pe_top
export VERILOG_FILES      = $(HERE)/rtl/gemm_pe_top.v $(PE_FILES)
export VERILOG_TOP_PARAMS = P_ARRAY_SIZE $(ARRAY_SIZE)
else
export DESIGN_NAME        = gemm_io
export VERILOG_FILES      = $(HERE)/rtl/gemm_io.v $(HERE)/rtl/tile.sv $(HERE)/rtl/reader.sv $(HERE)/rtl/memory.v \
    $(RTL)/GEMM_top.v $(RTL)/Control_register_file.v \
    $(RTL)/Feature_stream_slave.v $(RTL)/Weight_stream_slave.v $(RTL)/Result_stream_master.v \
    $(RTL)/feature_axis_v1_0_feature_axis.v $(RTL)/weight_axis_v1_0_weight_axis.v $(RTL)/result_axis_v1_0_result_axis.v \
    $(PE_FILES)
# RAM bằng flip-flop: accumulator của S=8 là 64 x 256 bit, vượt mức mặc định 4096 của ORFS
export SYNTH_MEMORY_MAX_BITS = 16384
endif
# MAC_MODEL: phép nhân thường thay DSP48E2 của Xilinx
export VERILOG_DEFINES = -D MAC_MODEL -D GEMM_S=$(ARRAY_SIZE)
export SDC_FILE        = $(HERE)/constraint.sdc

export CORE_UTILIZATION       = 50
export PLACE_DENSITY_LB_ADDON = 0.2
export TNS_END_PERCENT        = 100
export GPL_PLACE_IOS          = 1
# Dự án SKY130 cũ: resizer đổi chân một cell không giao hoán làm sai kết quả mà LVS vẫn khớp
export SKIP_PIN_SWAP          = 1
ifeq ($(PLATFORM),nangate45)
export PRE_GLOBAL_ROUTE_TCL   = $(HERE)/antenna.tcl
endif

ifeq ($(PLATFORM),ihp-sg13g2)
# slow 1,08 V 125C và fast 1,32 V -40C; Nangate45 của ORFS chỉ có typical
export CORNERS  = slow fast
export USE_FILL = 1
endif

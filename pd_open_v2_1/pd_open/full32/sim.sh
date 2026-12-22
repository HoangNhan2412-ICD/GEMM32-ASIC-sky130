#!/bin/bash
# sim.sh - testbench gốc V2.1 (3 job: 128x64x128, 32x64x32, 96x128x64) trên Icarus, hạt giống cố định.
#   ./sim.sh ref        RTL V2.1 nguyên gốc
#   ./sim.sh rtl        RTL bản 45nm. Dùng mô hình SRAM trong sram/out nếu đã sinh, không thì tb/sram_model.sv
#   ./sim.sh gls        netlist chip sau P&R chạy song song với RTL, mọi ngõ ra phải trùng từng chu kỳ
#   ./sim.sh row        netlist của row cứng so với RTL, ngõ vào ngẫu nhiên 1000 chu kỳ (nhanh, chạy trước gls)
#   JOBS=1              chỉ chạy job đầu       NET=, CELLS=   chỉ định netlist và model cell cho gls
# Kết quả: runs/sim_*/{sim.log,cycles.csv,wave.csv}. rtl và ref phải cho hai csv giống hệt nhau.
set -eo pipefail
cd "$(dirname "$0")"
M=${1:-rtl} JOBS=${JOBS:-3} W=runs/sim_${1:-rtl} IMAGE=${IMAGE:-openroad/orfs:26Q4-833-g4d6cab2e7}
R=../../rtl SRAM=tb/sram_model.sv
mkdir -p "$W"; cp tb/vectors.txt "$W"
if [ -s sram/out/gemm_sram_1rw1r_64x512.v ] && [ -z "$TESTSRAM" ]; then
    # Icarus đòi khai báo mem trước khi dùng; tắt in log từng lần đọc ghi
    SRAM=$W/sram.v
    { echo '`timescale 1ns/1ps'
      sed -E 's/(parameter +VERBOSE *= *)1/\10/; /^ *reg +\[DATA_WIDTH-1:0\] +mem *\[/d; s/^( *)(reg +csb0_reg;)/\1reg [DATA_WIDTH-1:0] mem [0:RAM_DEPTH-1];\n\1\2/' sram/out/gemm_sram_1rw1r_64x512.v; } > "$SRAM"
fi
SRC=($(ls $R/*.v $R/*.sv | grep -v -e memory.sv -e PE_array.v) rtl/memory.sv rtl/PE_array.v)
RUNS=../runs/results/nangate45
netlist() {     # <module>: netlist đổi tên thành <module>_gl, bỏ tap và filler; model cell sinh từ Liberty của PDK
    [ -s "$NET" ] || { echo "!! chưa có $NET: chạy ../run.sh nangate45 full32 trước"; exit 1; }
    if [ -z "$CELLS" ]; then
        CELLS=$W/cells.v
        docker run --rm -u "$(id -u):$(id -g)" -v "$PWD/$W:/w" "$IMAGE" bash -c \
            '. ./env.sh; yosys -q -p "read_liberty -ignore_miss_func flow/platforms/nangate45/lib/NangateOpenCellLibrary_typical.lib; write_verilog -noattr /w/cells.v"'
    fi
    sed -E "s/^( *module +)$1\\b/\\1$1_gl/; /^ *(TAPCELL_X1|FILLCELL_X[0-9]+) /d" "$NET" > "$W/net.v"
}
case $M in
ref) SRC=($R/*.v $R/*.sv); SRAM=;;
rtl) ;;
gls) NET=${NET:-$RUNS/gemm32_full/base/6_final.v}; netlist GEMM_top; D=-DGLS; SRC+=("$W/net.v" "$CELLS");;
row) NET=${NET:-$RUNS/gemm32_full_ProcessingElementRow/base/6_final.v}; netlist ProcessingElementRow
     iverilog -g2012 -DMAC_MODEL -o "$W/sim.vvp" tb/tb_row_equiv.v $R/PE_row.v $R/PE.v "$W/net.v" "$CELLS"
     vvp -n "$W/sim.vvp" | tee "$W/sim.log" | tail -n 12
     if grep -q "ROW_EQUIV PASS" "$W/sim.log"; then echo "GATE sim_row PASS"; else echo "GATE sim_row FAIL"; exit 1; fi
     exit;;
*) echo "!! ref, rtl, row hoặc gls"; exit 1;;
esac
iverilog -g2012 -DMAC_MODEL $D -s regression -o "$W/sim.vvp" tb/regression.sv $SRAM "${SRC[@]}"
(cd "$W" && vvp -n sim.vvp "+jobs=$JOBS" > sim.log) || true
grep -E "PASS|GLS|FATAL|rror" "$W/sim.log" || true
if [ "$(grep -c '^PASS job=' "$W/sim.log")" = "$JOBS" ] && grep -q "REGRESSION PASS" "$W/sim.log"; then echo "GATE sim_$M PASS"
else echo "GATE sim_$M FAIL ($W/sim.log)"; exit 1; fi

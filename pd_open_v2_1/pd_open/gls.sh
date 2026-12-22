#!/bin/bash
# gls.sh <chip4|chip8|pe4|pe8|pe16> - mô phỏng netlist cuối (6_final.v) của run ihp-sg13g2 bằng model cell của IHP.
# LVS không thấy lỗi logic do tool đổi chân cell; bước này thấy. Cần iverilog và curl.
#   NET=<file.v> ./gls.sh chip4     mô phỏng netlist khác
set -eo pipefail
cd "$(dirname "$0")"
CASE=${1:-chip4} S=${1##*[a-z]}; S=${S:-4}
IMAGE=${IMAGE:-openroad/orfs:26Q4-833-g4d6cab2e7}
NET=${NET:-runs/results/ihp-sg13g2/gemm32_v2_1/$CASE/6_final.v} W=runs/gls/$CASE
UDP=https://raw.githubusercontent.com/IHP-GmbH/IHP-Open-PDK/e73adb4045731ddec21634146d536380057f6a26/ihp-sg13g2/libs.ref/sg13g2_stdcell/verilog/sg13g2_udp.v
case $CASE in chip4|chip8) TB="-DGEMM_S=$S tb/tb_chip.sv";; pe4|pe8|pe16) TB="-DNETLIST -DN=$S tb/tb_pe_top.v";;
    *) echo "!! khối: chip4, chip8, pe4, pe8 hoặc pe16"; exit 1;; esac
[ -s "$NET" ] || { echo "!! chưa có $NET: chạy ./run.sh ihp-sg13g2 $CASE trước"; exit 1; }
mkdir -p $W
# Icarus không nối các dây delayed_* và không hỗ trợ khối specify của model: bỏ cả hai, còn lại đúng phần logic
docker run --rm "$IMAGE" cat flow/platforms/ihp-sg13g2/verilog/sg13g2_stdcell.v |
    sed -E '/^[[:space:]]*specify/,/endspecify/d; /^[[:space:]]*wire[[:space:]]+delayed_/d; s/delayed_//g' > $W/cells.v
curl -fsSL "$UDP" -o $W/udp.v
iverilog -g2012 -o $W/sim.vvp $TB "$NET" $W/cells.v $W/udp.v
vvp $W/sim.vvp | tee $W/sim.log
if grep -q "TB PASS" $W/sim.log; then echo "GATE gls PASS"; else echo "GATE gls FAIL ($W/sim.log)"; exit 1; fi

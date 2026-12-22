#!/bin/bash
# summary.sh <platform> <khối> - đọc kết quả của run.sh, in số liệu và GATE. Thoát 1 nếu có mục không đạt.
P=${1:-nangate45} T=gemm32_v2_1/${2:-chip4}
case $2 in full32) T=gemm32_full/base;; row32) T=gemm32_full_ProcessingElementRow/base;; esac
R=${RUNS:-$(cd "$(dirname "$0")" && pwd)/runs}
json=$R/logs/$P/$T/6_report.json lvs=$R/logs/$P/$T/6_lvs.log drc=$R/reports/$P/$T/6_drc_count.rpt
val() { sed -nE "s/.*\"finish__$1\": *\"?([-+0-9.eE]+|N\/A).*/\1/p" "$json" 2>/dev/null | tail -1; }
bad=0
gate() { echo "GATE $1 $2 ($3)"; [ "$2" != FAIL ] || bad=1; }
ge0() { awk -v x="$1" 'BEGIN{exit !(x ~ /^[-+]?[0-9.]+([eE][-+]?[0-9]+)?$/ && x+0>=0)}'; }
echo "== $P ${2:-chip4}"
echo "AREA $(val design__instance__area) um2 | POWER $(val power__total) W | FMAX $(val timing__fmax) Hz"
for t in setup hold; do
    s=$(val timing__${t}__ws); ge0 "$s" && gate $t PASS "slack $s ns" || gate $t FAIL "slack ${s:-không có số}"
done
n=$(cat "$drc" 2>/dev/null) note=
if [ "$2" = full32 ] && [ -s "${drc%_count.rpt}.lyrdb" ]; then
    # OpenRAM có lỗi DRC sẵn bên trong SRAM. KLayout ghi tên cell chứa lỗi: chỉ chấm phần ngoài SRAM.
    m=$(grep -cE '<cell>gemm_sram_1rw1r_64x512' "${drc%_count.rpt}.lyrdb") || true
    n=$((n - m)) note=" ngoài SRAM; $m lỗi nằm trong SRAM OpenRAM"
fi
[ "$n" = 0 ] && gate drc PASS "0 lỗi$note" || gate drc FAIL "${n:-chưa chạy} lỗi$note"
ant=$(sed -nE 's/.*antenna__violating__nets": *"?([0-9]+).*/\1/p' "$R/logs/$P/$T/5_2_route.json" 2>/dev/null | tail -1)
if [ "$P" = nangate45 ]; then gate antenna SKIP "đã nằm trong gate drc"
elif [ "$ant" = 0 ]; then gate antenna PASS "0 net"
else gate antenna FAIL "${ant:-không có số} net"; fi
if [ "$P" = nangate45 ]; then gate lvs SKIP "ORFS không có deck LVS cho Nangate45"
elif grep -q "Netlists match" "$lvs" 2>/dev/null; then gate lvs PASS "netlist khớp"
else gate lvs FAIL "xem $lvs"; fi
exit $bad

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
# Đếm <item> (số lỗi). 6_drc_count.rpt của ORFS đếm <value>, một lỗi antenna có nhiều value.
db=${drc%_count.rpt}.lyrdb n= note=
items() { awk -F'[<>]' '/<item>/{f=1} f&&/<category>/{c=$3} f&&/<cell>/{e=$3} f&&/<value>/&&!v{v=$3} /<\/item>/{print c" | "e" | "substr(v,1,120); f=0; v=""}' "$db"; }
# cell của OpenRAM: đã có lỗi DRC sẵn bên trong SRAM, chỉ chấm phần ngoài
SRAM=' \| (gemm_sram_1rw1r_64x512|(dummy_|replica_)?cell_2rw|dff|sense_amp|write_driver)[^|]* \| '
if [ -s "$drc" ] && [ -s "$db" ]; then
    n=$(items | wc -l)
    m=$(items | grep -cE "$SRAM") || true
    n=$((n - m)); [ "$m" = 0 ] || note=" ngoài SRAM; $m lỗi nằm trong SRAM OpenRAM"
fi
[ "$n" = 0 ] && gate drc PASS "0 lỗi$note" || gate drc FAIL "${n:-chưa chạy} lỗi$note"
# mỗi luật và cell một dòng: số lỗi, vị trí đầu tiên
top() { awk -F' [|] ' '{k=$1" | "$2; if(!n[k]++) p[k]=$3} END{for(k in n) print n[k]" x "k" | "p[k]}' | sort -rn | head -n "$1" | sed "s/^/$2 /"; }
if [ "${n:-0}" != 0 ]; then items | grep -vE "$SRAM" | top 14 DRC; fi
if [ "${m:-0}" != 0 ]; then items | grep -E "$SRAM" | top 8 "DRC (SRAM)"; fi
ant=$(sed -nE 's/.*antenna__violating__nets": *"?([0-9]+).*/\1/p' "$R/logs/$P/$T/5_2_route.json" 2>/dev/null | tail -1)
if [ "$P" = nangate45 ]; then gate antenna SKIP "đã nằm trong gate drc"
elif [ "$ant" = 0 ]; then gate antenna PASS "0 net"
else gate antenna FAIL "${ant:-không có số} net"; fi
if [ "$P" = nangate45 ]; then gate lvs SKIP "ORFS không có deck LVS cho Nangate45"
elif grep -q "Netlists match" "$lvs" 2>/dev/null; then gate lvs PASS "netlist khớp"
else gate lvs FAIL "xem $lvs"; fi
exit $bad

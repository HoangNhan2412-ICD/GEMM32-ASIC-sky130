#!/bin/bash
# stage.sh <tên> <lệnh...>: chạy một chặng trong pd_open, in GATE, số đo của ORFS và RAM đỉnh ra annotation (xem không cần đăng nhập).
set -o pipefail
name=$1; shift
cd "$(dirname "$0")/../pd_open_v2_1/pd_open"
log=ci_$name.log; touch start_$name
( low=$(awk '/MemAvailable/{print $2}' /proc/meminfo); while sleep 5; do
    a=$(awk '/MemAvailable/{print $2}' /proc/meminfo); [ "$a" -ge "$low" ] || low=$a; echo "$low" > ram_$name; done ) & mon=$!
"$@" 2>&1 | tee "$log"; rc=$?
kill $mon
esc() { sed 's/%/%25/g; s/\r//g' | cut -c1-300 | head -c 3800 | awk '{printf "%s%%0A", $0}'; }
{
    grep -E '^(== |AREA|GATE|DRC |SRAM |DIE |CHECK|MACROS_|PINS_|INPUT_DIODES)' "$log" | sort -u | head -n 30
    find runs/logs -name '*.json' -newer start_$name 2>/dev/null | sort | while read -r j; do
        grep -E '__timing__(setup|hold)__(ws|tns)"|design__instance__utilization"|design__instance__count"|drc_errors"|drv__(max_slew|max_cap|max_fanout|hold_violation_count|setup_violation_count)"|route__wirelength"|antenna' "$j" | tr -d ' ",' | sed "s/^/$(basename "$j" .json): /"
    done | grep -v pre_repair | tail -n 40
    echo "RAM trống thấp nhất: $(( $(cat ram_$name 2>/dev/null || echo 0) / 1024 )) MB, ổ trống: $(df -BG --output=avail . | tail -1)"
} > sum_$name
cat sum_$name >> "$GITHUB_STEP_SUMMARY"
echo "::notice title=$name::$(esc < sum_$name)"
[ $rc = 0 ] || echo "::error title=$name (exit $rc)::$(tail -n 60 "$log" | cut -c1-250 | tail -c 3600 | esc)"
exit $rc

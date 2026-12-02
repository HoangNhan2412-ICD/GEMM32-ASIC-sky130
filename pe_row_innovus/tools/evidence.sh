#!/bin/bash
# In gon bang chung cua mot lan chay ra man hinh de chup anh (chi doc file, khong sua gi).
#   ./tools/evidence.sh gpdk045 base_am_hu
#   ./tools/evidence.sh tsmc18 cts_am_hu
# Moi lan chay mot man hinh: cau hinh flow, timing signoff, cong suat, DRC/antenna/noi day, metric.
cd "$(dirname "$0")/.." || exit 1
P=${1:?can PDK: tsmc18 hoac gpdk045}; E=${2:?can ten lan chay, vd base_am_hu}
R=runs/$P/$E
[ -d "$R" ] || { echo "khong co $R"; exit 1; }
IL=$(ls -t "$R"/log/innovus.log* 2>/dev/null | grep -v logv | head -1)
GL=$(ls -t "$R"/log/genus.log* 2>/dev/null | grep -v logv | head -1)
line() { printf '%s\n' "------------------------------------------------------------ $1"; }

line "$P / $E   (signoff: $(date -r "$R/metrics/signoff.txt" '+%d/%m/%Y %H:%M' 2>/dev/null))"
echo "log Genus  : $GL"
echo "log Innovus: $IL"
grep -hE '^(\[[^]]*\] *)?(ACT_MAP|ACT|CTS|HOLD_UNC):' $GL $IL 2>/dev/null | sed -E 's/^\[[^]]*\] *//' | sort -u

line "timing signoff (path te nhat)"
for f in "$R"/rpt/signoff_setup_v_*.rpt "$R"/rpt/signoff_hold_v_*.rpt; do
    [ -f "$f" ] && printf '%-28s %s\n' "$(basename "$f" .rpt)" "$(grep -m1 '^Path 1' "$f")"
done

line "cong suat ($R/rpt/power_signoff.rpt)"
grep -E 'Power Units|Total (Internal|Switching|Leakage) Power|^Total Power' "$R/rpt/power_signoff.rpt" 2>/dev/null

line "DRC / antenna / noi day (so marker luc signoff)"
grep -hE '^(drc_markers|antenna_markers|conn_markers)=' "$R"/metrics/signoff_checks.txt 2>/dev/null
c=$(grep -c 'dangling Wire' "$R/rpt/conn_signoff.rpt" 2>/dev/null)
o=$(grep -ciE 'open|unconnected' "$R/rpt/conn_signoff.rpt" 2>/dev/null)
echo "conn_signoff.rpt: $c dong 'dangling Wire', $o dong 'open/unconnected'"

line "metric signoff ($R/metrics/signoff.txt)"
grep -hE '^(wns_|area_func|area_core|n_reg|n_icg|n_clkbuf|wirelength|clk_period|activity_loaded)' "$R/metrics/signoff.txt" 2>/dev/null | tr '\n' '  ' | fold -w 120 -s
echo

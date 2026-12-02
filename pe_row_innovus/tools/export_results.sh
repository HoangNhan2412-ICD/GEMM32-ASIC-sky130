#!/bin/bash
# Gom ket qua cua moi lan chay da toi signoff vao results/lan_chay/<pdk>/<lan_chay>/ de day len GitHub.
#   ./tools/export_results.sh
# Chi DOC runs/ (khong sua, khong xoa gi trong runs/).
# Lay: metrics/, rpt/, log/ (log chua nen thi nen gzip khi chep).
# Khong lay: db, out/ (netlist, DEF, SDF), file tam cua tool.
# File nao sau khi chep van lon hon 5 MB thi khong dua vao, va in ra de biet.
cd "$(dirname "$0")/.." || exit 1
LIM=$((5 * 1024 * 1024))
DST=results/lan_chay
n=0; bo=0

chep() {   # chep <file nguon> <file dich>; bo qua neu > 5 MB
    local src=$1 dst=$2
    mkdir -p "$(dirname "$dst")"
    case "$src" in
        *.gz) cp -L "$src" "$dst" ;;
        *)    if [ "$(stat -Lc %s "$src")" -gt "$LIM" ]; then dst=$dst.gz; gzip -c "$src" > "$dst"; else cp -L "$src" "$dst"; fi ;;
    esac
    if [ "$(stat -c %s "$dst")" -gt "$LIM" ]; then
        rm -f "$dst"          # chi xoa ban chep trong results/, ban goc trong runs/ giu nguyen
        echo "BO QUA (> 5 MB): $src"; bo=$((bo + 1))
    fi
}

for r in runs/*/*; do
    [ -f "$r/metrics/signoff.txt" ] || continue        # chi lay lan chay da toi signoff
    p=$(basename "$(dirname "$r")"); e=$(basename "$r"); d=$DST/$p/$e
    for sub in metrics rpt; do
        [ -d "$r/$sub" ] || continue
        while IFS= read -r f; do chep "$r/$f" "$d/$f"; done < <(cd "$r" && find "$sub" -type f)
    done
    if [ -d "$r/log" ]; then
        for f in "$r"/log/*; do
            [ -f "$f" ] || continue
            case "$f" in
                *.gz) chep "$f" "$d/log/$(basename "$f")" ;;
                *)    mkdir -p "$d/log"; gzip -c "$f" > "$d/log/$(basename "$f").gz"
                      if [ "$(stat -c %s "$d/log/$(basename "$f").gz")" -gt "$LIM" ]; then
                          rm -f "$d/log/$(basename "$f").gz"; echo "BO QUA (> 5 MB): $f"; bo=$((bo + 1))
                      fi ;;
            esac
        done
    fi
    n=$((n + 1))
done

echo "Da gom $n lan chay vao $DST ($(du -sh "$DST" 2>/dev/null | cut -f1)), bo qua $bo file qua 5 MB."
echo "Log da nen gzip: xem bang zless <file>.gz"

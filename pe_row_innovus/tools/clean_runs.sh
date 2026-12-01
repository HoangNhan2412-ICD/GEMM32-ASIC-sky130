#!/bin/bash
# Don dung luong trong runs/ (chi xoa file do flow tu tao ra, khong dung toi thu vien hay file khac).
#   ./tools/clean_runs.sh          : xem se xoa gi (khong xoa)
#   ./tools/clean_runs.sh --yes    : xoa that
# Xoa: thu muc tam innovus_temp_* / genus_temp_*, db cua buoc 01 02 03 06 07,
#      file core/crash. Giu: db 04 (chay tiep tu CTS), 05 (chay tiep tu route), 08 (xem layout),
#      log, rpt, metrics, out, syn.
cd "$(dirname "$0")/.." || exit 1
[ -d runs ] || { echo "chua co runs/"; exit 0; }
LIST=$(find runs -mindepth 3 -maxdepth 3 \( -name 'innovus_temp_*' -o -name 'genus_temp_*' \) -type d 2>/dev/null
       find runs -mindepth 4 -maxdepth 4 -path '*/db/0[12367]_*.db' -type d 2>/dev/null
       find runs -mindepth 3 -maxdepth 4 \( -name 'core.*' -o -name '*.aae.memory.on.signal' \) -type f 2>/dev/null)
if [ -z "$LIST" ]; then echo "khong co gi de xoa"; exit 0; fi
echo "$LIST" | xargs -d '\n' du -sch 2>/dev/null | tail -1
if [ "$1" = "--yes" ]; then
    echo "$LIST" | xargs -d '\n' rm -rf
    echo "da xoa xong"; du -sh runs
else
    echo "$LIST" | sed 's/^/  /' | head -40
    echo "(chay lai voi --yes de xoa)"
fi

#!/bin/bash
# Chạy một thí nghiệm từ RTL tới signoff: Genus -> Innovus -> gom metric.
#   CLK_PERIOD=10.0 ./run_exp.sh base
#   CLK_PERIOD=10.0 STOP_AFTER=05 ./run_exp.sh cg     (chỉ tới CTS)
#   START_FROM=05 ./run_exp.sh base                  (chạy tiếp từ CTS, dùng db bước 04)
# Tên thí nghiệm: base cg mbff mvt cts act dens decapir combo (xem scripts/exp.tcl)
set -e
ROOT=$(cd "$(dirname "$0")" && pwd)
export EXP=${1:-base}
export PDK=${PDK:-tsmc18}            # tsmc18 (env.tcl) hoặc gpdk045 (env_gpdk045.tcl)
export CLK_PERIOD=${CLK_PERIOD:-10.0}
INNOVUS_OPTS=${INNOVUS_OPTS:-"-stylus -no_gui"}   # bản cũ dùng: INNOVUS_OPTS="-stylus -nowin"
RUNNAME=$EXP; [ "${ACT_MAP:-0}" = "1" ] && RUNNAME=${EXP}_am   # ACT_MAP=1: activity anh xa tu RTL
[ -n "${HOLD_UNC_POST:-}" ] && RUNNAME=${RUNNAME}_hu              # HOLD_UNC_POST=0.10: uncertainty hold sau CTS
export ACT_MAP=${ACT_MAP:-0} HOLD_UNC_POST=${HOLD_UNC_POST:-}
L=$ROOT/runs/$PDK/$RUNNAME/log
mkdir -p "$L"

if [ ! -f "$ROOT/sim/out/window.txt" ] || ! grep -q "clk_period_ns=$(printf %.4f "$CLK_PERIOD")" "$ROOT/sim/out/window.txt"; then
    echo "!! Chưa có activity cho chu kỳ $CLK_PERIOD ns: chạy CLK_PERIOD=$CLK_PERIOD ./sim/run_sim.sh trước"
    exit 1
fi

# bước bắt đầu/kết thúc (01..08); để trống = chạy đủ
SF=$((10#${START_FROM:-1})); ST=$((10#${STOP_AFTER:-8}))
export START_FROM=$SF STOP_AFTER=$ST
echo "== $PDK/$EXP: Innovus chạy từ bước $SF tới bước $ST"

# Genus/Innovus tạo thư mục tạm lớn (innovus_temp_*, timing graph...) ngay trong thư mục đang
# đứng, không theo TMPDIR. Nên chạy tool từ một thư mục làm việc trong /tmp (không tính vào hạn
# mức dung lượng của tài khoản). Mọi kết quả vẫn ghi vào runs/ vì script dùng đường dẫn tuyệt đối.
export TMPDIR=/tmp/${USER}_pe_row_$$
mkdir -p "$TMPDIR"
trap 'rm -rf "$TMPDIR"' EXIT
cd "$TMPDIR"
if [ "$SF" = "1" ]; then
    echo "== $PDK/$EXP: Genus";   genus -no_gui -files "$ROOT/scripts/genus/syn.tcl" -log "$L/genus"
else
    echo "== $PDK/$EXP: bỏ Genus, Innovus chạy tiếp từ bước $START_FROM"
fi
echo "== $EXP: Innovus"; innovus $INNOVUS_OPTS -files "$ROOT/scripts/innovus/run_pnr.tcl" -log "$L/innovus" || echo "!! Innovus dừng vì lỗi, xem ERROR_STAGE trong log"

# dọn bớt dung lượng của lần chạy này: chỉ giữ db 08 (mở xem layout). Log, report, metrics giữ hết.
# KEEP_ALL_DB=1 để giữ mọi db (cần khi muốn chạy tiếp từ giữa chừng bằng START_FROM)
if [ "${KEEP_ALL_DB:-0}" != "1" ]; then
    rm -rf "$ROOT/runs/$PDK/$RUNNAME"/innovus_temp_* "$ROOT/runs/$PDK/$RUNNAME"/genus_temp_* \
           "$ROOT/runs/$PDK/$RUNNAME"/db/0[1234567]_*.db 2>/dev/null
fi

# lệnh nào lệch version đều có dòng WARNING_TRY trong log
# (chỉ lấy dòng do script in ra, bỏ các dòng Innovus chép lại mã nguồn)
PAT='^(\[[^]]*\][[:space:]]*)?(WARNING_(TRY|SKIP)|ERROR_STAGE|CTS|ACT_MAP|ACT|HOLD_UNC):'
GL=$(ls -t "$L"/genus.log* 2>/dev/null | head -1); IL=$(ls -t "$L"/innovus.log* 2>/dev/null | grep -v logv | head -1)
grep -h -E -A1 "$PAT" $GL $IL 2>/dev/null | grep -v '^--$' > "$L/warnings_try_skip.txt" || true
echo "== $EXP: $(grep -c -E "$PAT" "$L/warnings_try_skip.txt" || true) WARNING_TRY/SKIP, xem $L/warnings_try_skip.txt"
echo "== log Innovus mới nhất: $IL"
# nén (không xóa) file lớn để đỡ hạn mức dung lượng: netlist/DEF/SDF trong out/ và bản log chi tiết
# *.logv* (bản innovus.log thường vẫn để nguyên để đọc/chụp). Xem lại: zless <file>.gz
find "$ROOT/runs/$PDK/$RUNNAME/out" -type f ! -name '*.gz' -exec gzip -9 {} + 2>/dev/null || true
find "$L" -type f -name '*.logv*' ! -name '*.gz' -exec gzip -9 {} + 2>/dev/null || true
python3 "$ROOT/tools/collect_metrics.py" "$ROOT"

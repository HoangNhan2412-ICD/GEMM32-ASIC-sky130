#!/bin/bash
# run.sh - GEMM32 V2.1 thu nhỏ bằng OpenROAD-flow-scripts trong Docker: RTL -> GDS -> DRC -> LVS.
#   ./run.sh nangate45 chip4            chip 4x4, chạy thử flow
#   ./run.sh ihp-sg13g2 chip8           chip 8x8 trên IHP 130nm: có LVS và hai corner slow/fast
#   ./run.sh ihp-sg13g2 pe8             chỉ mảng PE 8x8 (pe4, pe8, pe16)
#   ./run.sh ihp-sg13g2 chip8 finish    chỉ chạy target được ghi (synth, floorplan, place, cts, route, finish, drc, lvs)
#   NUM_CORES=4 ./run.sh ...            giới hạn số luồng khi thiếu RAM
# Cài đặt: SETUP.md. Image đã có sẵn OpenROAD, Yosys, KLayout và hai PDK.
set -eo pipefail
PLATFORM=${1:-nangate45} CASE=${2:-chip4}
IMAGE=${IMAGE:-openroad/orfs:26Q4-833-g4d6cab2e7}
case $PLATFORM in nangate45|ihp-sg13g2) ;; *) echo "!! platform: nangate45 hoặc ihp-sg13g2"; exit 1;; esac
case $CASE in chip4|chip8|pe4|pe8|pe16) ;; *) echo "!! khối: chip4, chip8, pe4, pe8 hoặc pe16"; exit 1;; esac
docker info >/dev/null 2>&1 || { echo "!! không gọi được Docker: xem bước 1 trong SETUP.md"; exit 1; }
cd "$(dirname "$0")/.."        # Docker chỉ thấy thư mục này: cần cả rtl/ và pd_open/
for t in ${3:-finish drc lvs}; do
    docker run --rm -u "$(id -u):$(id -g)" -e HOME=/tmp -e XDG_RUNTIME_DIR=/tmp -e NUM_CORES -v "$PWD:/work" "$IMAGE" \
        bash -c '. ./env.sh && cd flow && make "$@"' _ DESIGN_CONFIG=/work/pd_open/config.mk WORK_HOME=/work/pd_open/runs \
        PLATFORM=$PLATFORM GEMM_BLOCK=${CASE%%[0-9]*} ARRAY_SIZE=${CASE##*[a-z]} "$t"
done
[ -z "$3" ] || exit 0
bash pd_open/summary.sh "$PLATFORM" "$CASE"

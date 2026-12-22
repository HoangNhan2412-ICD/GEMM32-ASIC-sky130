#!/bin/bash
# run.sh - GEMM32 V2.1 bằng OpenROAD-flow-scripts trong Docker: RTL -> GDS -> DRC -> LVS.
#   ./run.sh nangate45 full32           bản đủ 32x32, SRAM OpenRAM 45nm (thư mục full32/)
#   ./run.sh nangate45 row32            chỉ một row của full32, không cần SRAM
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
case $CASE in full32|row32|chip4|chip8|pe4|pe8|pe16) ;; *) echo "!! khối: full32, row32, chip4, chip8, pe4, pe8 hoặc pe16"; exit 1;; esac
docker info >/dev/null 2>&1 || { echo "!! không gọi được Docker: xem bước 1 trong SETUP.md"; exit 1; }
cd "$(dirname "$0")/.."        # Docker chỉ thấy thư mục này: cần cả rtl/ và pd_open/
orfs() {
    docker run --rm -u "$(id -u):$(id -g)" -e HOME=/tmp -e XDG_RUNTIME_DIR=/tmp -e NUM_CORES -v "$PWD:/work" "$IMAGE" \
        bash -c '. ./env.sh && cd flow && make "$@"' _ WORK_HOME=/work/pd_open/runs "$@"
}
if [ "$CASE" = full32 ] || [ "$CASE" = row32 ]; then
    [ "$PLATFORM" = nangate45 ] || { echo "!! $CASE chỉ có trên nangate45"; exit 1; }
    F=pd_open/full32 C=/work/pd_open/full32/config.mk R=/work/pd_open/full32/ProcessingElementRow/config.mk
    row() {     # row phải sạch và đúng logic trước khi nhân 32 lần
        orfs DESIGN_CONFIG=$R finish
        orfs DESIGN_CONFIG=$R drc
        bash $F/sim.sh row
        bash pd_open/summary.sh nangate45 row32
    }
    if [ "$CASE" = row32 ]; then if [ -n "$3" ]; then orfs DESIGN_CONFIG=$R "$3"; else row; fi; exit; fi
    [ -s $F/sram/out/gemm_sram_1rw1r_64x512.gds ] || bash $F/sram/gen.sh
    python3 $F/check.py
    if [ -n "$3" ]; then orfs DESIGN_CONFIG=$C "$3"; exit; fi
    orfs DESIGN_CONFIG=$C build_macros
    row
    orfs DESIGN_CONFIG=$C finish
    orfs DESIGN_CONFIG=$C drc
    docker run --rm -u "$(id -u):$(id -g)" -v "$PWD:/work" "$IMAGE" /opt/orfs-python/bin/python3 /work/pd_open/well.py \
        /work/pd_open/runs/results/nangate45/gemm32_full/base/6_final.gds | tee pd_open/runs/reports/nangate45/gemm32_full/base/6_well.rpt
    bash pd_open/summary.sh nangate45 full32
    exit
fi
for t in ${3:-finish drc lvs}; do
    orfs DESIGN_CONFIG=/work/pd_open/config.mk PLATFORM=$PLATFORM GEMM_BLOCK=${CASE%%[0-9]*} ARRAY_SIZE=${CASE##*[a-z]} "$t"
done
[ -z "$3" ] || exit 0
bash pd_open/summary.sh "$PLATFORM" "$CASE"

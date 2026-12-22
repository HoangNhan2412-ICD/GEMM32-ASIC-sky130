#!/bin/bash
# gen.sh - sinh SRAM 64x512 (1 cổng ghi, 1 cổng đọc) bằng OpenRAM 1.2.48, FreePDK45. Ra out/*.{gds,lef,lib,v,sp}
# Chạy trong Docker, chỉ cần làm một lần. Khoảng 20 phút. Không dùng image slim: OpenRAM đòi có git.
set -eo pipefail
cd "$(dirname "$0")"
N=gemm_sram_1rw1r_64x512
docker run --rm -u "$(id -u):$(id -g)" -e HOME=/tmp -v "$PWD:/w" -w /w python:3.13 bash -ec '
    # numpy 2.5 làm OpenRAM 1.2.48 dừng giữa chừng (TypeError: only 0-dimensional arrays...)
    pip install -q --target /tmp/p numpy==2.2.6 scipy==1.18.1 scikit-learn==1.10.0
    pip install -q --target /tmp/p --no-deps openram==1.2.48 klayout==0.30.14
    # OpenRAM xoá từng node bằng cách dò cả danh sách: đi dây nguồn mất hàng giờ. Xoá theo vị trí, kết quả như cũ.
    G=/tmp/p/openram/compiler/router/graph.py
    sed -i "s/self\.nodes\.remove(node)/del self.nodes[i]/" $G && grep -q "del self.nodes\[i\]" $G
    export PYTHONPATH=/tmp/p OPENRAM_HOME=/tmp/p/openram/compiler OPENRAM_TECH=/tmp/p/openram/technology OPENRAM_TMP=/tmp/o
    mkdir -p /tmp/o && python /tmp/p/openram/sram_compiler.py -v "$1.py"
    # OpenRAM ghi GDS theo đơn vị 0,5 nm, ORFS ghép ở 0,1 nm mà không quy đổi: SRAM bị thu nhỏ 5 lần. Đổi đơn vị, giữ kích thước.
    python -c "
import klayout.db as d
f = \"out/$1.gds\"
l = d.Layout(); l.read(f); o = d.SaveLayoutOptions(); o.dbu = 0.0001; l.write(f, o)"' _ $N
if [ -d out ] && ls out/*_TT_*.lib >/dev/null 2>&1; then mv out/*_TT_*.lib out/$N.lib; fi
for e in gds lef lib v; do [ -s out/$N.$e ] || { echo "GATE sram FAIL: thiếu out/$N.$e"; exit 1; }; done
python3 fix.py
echo "GATE sram PASS"

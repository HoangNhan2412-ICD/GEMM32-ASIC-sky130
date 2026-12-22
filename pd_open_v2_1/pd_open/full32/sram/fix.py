#!/usr/bin/env python3
"""Chỉnh LEF, LIB và GDS của OpenRAM cho OpenROAD (gen.sh tự gọi trong Docker, chạy lại không hại gì). Cần gói klayout."""
import math, os, re
import klayout.db as kdb
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out'))
N = 'gemm_sram_1rw1r_64x512'
# LEF: OpenRAM vẽ trên lưới 2,5 nm, LEF của Nangate45 khai lưới 5 nm. Detailed route từ chối chân lệch lưới: nới ra lưới 5 nm.
G = 200
dn = lambda v: f'{math.floor(float(v)*G + 1e-6)/G:g}'
up = lambda v: f'{math.ceil(float(v)*G - 1e-6)/G:g}'
s = open(N+'.lef').read()
s, n = re.subn(r'RECT\s+([\d.]+)\s+([\d.]+)\s+([\d.]+)\s+([\d.]+)', lambda m: f'RECT {dn(m[1])} {dn(m[2])} {up(m[3])} {up(m[4])}', s)
s, k = re.subn(r'SIZE\s+([\d.]+)\s+BY\s+([\d.]+)', lambda m: f'SIZE {up(m[1])} BY {up(m[2])}', s)
assert n > 400 and k == 1
open(N+'.lef', 'w', newline='\n').write(s)
# LIB: giới hạn OpenRAM ghi chỉ là mép bảng tra (ngõ ra 0,84 fF, nhỏ hơn một chân BUF_X1; độ dốc vào 0,04 ns), không route nổi.
# Độ dốc: lấy bằng cell Nangate45. Tải ngõ ra 10 fF là GIẢ ĐỊNH, đủ một buffer đặt gần; muốn chắc phải chạy SPICE.
s = open(N+'.lib').read()
s, a = re.subn(r'max_transition(\s*): 0\.[\d]+', r'max_transition\1: 0.198535', s)
s, b = re.subn(r'max_capacitance(\s*): [\d.e+-]+', r'max_capacitance\1: 0.01', s)
assert a >= 3 and b == 2
open(N+'.lib', 'w', newline='\n').write(s)
# GDS, ba chỗ. (1) Đơn vị: OpenRAM ghi 0,5 nm, ORFS ghép ở 0,1 nm mà không quy đổi, SRAM sẽ bị thu nhỏ 5 lần.
# (2) via2: OpenRAM vẽ 65 nm, luật FreePDK45 là 70 nm; nới cả đầu kim loại bao nó. (3) Chân: LEF đã nới ra lưới 5 nm, GDS phải nới theo,
# không thì dây chạm mép chân chỉ còn dưới 140 nm (METAL4.1).
l = kdb.Layout(); l.read(N+'.gds')
via2, v = l.layer(14, 0), 0
for c in l.each_cell():
    for s in list(c.shapes(via2).each()):
        q = s.dbbox(); m = q.center()
        assert 0.0649 < q.width() < 0.0701 and 0.0649 < q.height() < 0.0701, (c.name, str(q))
        s.dbox = q = kdb.DBox(m.x-0.035, m.y-0.035, m.x+0.035, m.y+0.035); v += 1
        # metal2, metal3 phải thò ra hai đầu via ít nhất 35 nm (METAL2.4, METAL3.3)
        for k in (13, 15):
            for t in c.shapes(l.layer(k, 0)).each():
                r = t.dbbox()
                if r.contains(m): t.dbox = r + (q.enlarged(0.035, 0) if r.width() > r.height() else q.enlarged(0, 0.035))
top, had, p = l.cell(N), {}, 0
for m in re.finditer(r'^\s*PIN (\S+)(.*?)^\s*END \1\s*$', open(N+'.lef').read(), re.M | re.S):
    if m[1] in ('vdd', 'gnd'): continue
    for lay, r in re.findall(r'LAYER\s+(\w+)\s*;\s*RECT\s+([\d. ]+);', m[2]):
        i, q = l.layer({'metal3': 15, 'metal4': 17}[lay], 0), kdb.DBox(*map(float, r.split()))
        old = had.setdefault(i, {str(s.dbbox()) for s in top.shapes(i).each()})
        if str(q) not in old: top.shapes(i).insert(q); p += 1
o = kdb.SaveLayoutOptions(); o.dbu = 0.0001; l.write(N+'.gds', o)
print(f'fix.py: {n} hình LEF, {a} max_transition, {b} max_capacitance; GDS: {v} via2, {p} chân')

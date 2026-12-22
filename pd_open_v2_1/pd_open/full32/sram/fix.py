#!/usr/bin/env python3
"""Chỉnh LEF và LIB của OpenRAM cho OpenROAD (gen.sh tự gọi, chạy lại không hại gì). GDS giữ nguyên."""
import math, os, re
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
print(f'fix.py: {n} hình LEF, {a} max_transition, {b} max_capacitance')

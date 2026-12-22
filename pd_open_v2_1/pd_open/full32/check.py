#!/usr/bin/env python3
"""Kiểm floorplan 32x32 không cần OpenROAD: python3 check.py [NETLIST.v ...]
Hình khối trong plan.tcl: không chồng nhau, nằm trong core, khe đủ cho cell có nguồn, khớp DIE/CORE trong config.mk,
SRAM thật (sram/out/*.lef) vừa ô. Chân row: đúng track, không chạm nhau, né sọc nguồn. NETLIST: tên macro khớp plan."""
import glob, os, re, sys, tkinter
sys.stdout.reconfigure(encoding='utf-8')
os.chdir(os.path.dirname(os.path.abspath(__file__)))
t = tkinter.Tcl()
# nạp trong proc giống ORFS: biến của plan.tcl khi đó là biến cục bộ
t.eval('''proc load {} {
    source -encoding utf-8 plan.tcl
    set ::pins [row_pins]
    foreach v {P pos} { array set ::$v [array get $v] }
    foreach v {die core} { set ::$v [set $v] }
}
load''')
num = lambda s: [float(v) for v in str(t.eval(s)).split()]
pos = {k: num(f'set pos({k})') for k in t.eval('array names pos').split()}
die, core, P = num('set die'), num('set core'), lambda k: num(f'set P({k})')[0]
bad = []
def need(ok, msg):
    if not ok: bad.append(msg)
box = {k: (x, y, x+w, y+h) for k, (x, y, w, h) in pos.items()}
kinds = {k: sum(n.startswith(k) for n in box) for k in ('row', 'wgt', 'feat', 'acc')}
need(kinds == dict(row=32, wgt=4, feat=4, acc=16), f'số macro {kinds}')
ongrid = lambda v, g: abs(v/g - round(v/g)) < 1e-6
for k, b in box.items():
    need(b[0] >= core[0] and b[1] >= core[1] and b[2] <= core[2]+1e-6 and b[3] <= core[3]+1e-6, f'{k} ra ngoài core')
    need(ongrid(b[0], .28) and ongrid(b[0], .19) and ongrid(b[1], 1.4), f'{k} lệch lưới')
names = sorted(box)
for i, a in enumerate(names):
    for c in names[i+1:]:
        A, B = box[a], box[c]
        dx, dy = max(A[0], B[0]) - min(A[2], B[2]), max(A[1], B[1]) - min(A[3], B[3])
        need(max(dx, dy) > 0, f'{a} chồng {c}')
        if a[:3] == c[:3] == 'row':
            need(dy >= P('rgap')-1e-6, f'{a} sát {c}'); continue
        # khe dọc cần 1 cặp sọc metal4 (28 um), khe ngang 1 cặp metal7 (30 um), cộng halo 2 x 2 um
        if dy < 0: need(dx >= 33, f'khe {a}-{c} {dx:.1f} um')
        if dx < 0: need(dy >= 36, f'khe {a}-{c} {dy:.1f} um')
cfg = lambda f, v: [float(x) for x in re.search(rf'^export {v}\s*= *([0-9. ]+)', open(f, encoding='utf-8').read(), re.M)[1].split()]
near = lambda a, b: len(a) == len(b) and all(abs(x-y) < 1e-3 for x, y in zip(a, b))
need(near(cfg('config.mk', 'DIE_AREA'), die) and near(cfg('config.mk', 'CORE_AREA'), core), f'config.mk khác plan: DIE {die} CORE {core}')
R = 'ProcessingElementRow/config.mk'
need(near(cfg(R, 'DIE_AREA'), [0, 0, P('rw'), P('rh')]), 'DIE_AREA của row khác plan')
# chân row
pins = [(p[0], p[1], *map(float, p[2:])) for p in (t.splitlist(q) for q in t.splitlist(t.eval('set pins')))]
need(len(pins) == len({p[0] for p in pins}) == 672*2 + 256 + 11, f'{len(pins)} chân row')
ox = cfg(R, 'CORE_AREA')[0]
pdn = open('ProcessingElementRow/pdn.tcl', encoding='utf-8').read()
w, pitch, off = map(float, re.search(r'metal4\} -width \{([\d.]+)\} -pitch \{([\d.]+)\} -offset \{([\d.]+)', pdn).groups())
strap = [ox + off + k*pitch/2 for k in range(64)]                      # pdngen: offset tới tâm sọc
need(strap[-1] + w/2 < cfg(R, 'CORE_AREA')[2], 'sọc nguồn cuối ra ngoài row')
for n, layer, x0, y0, x1, y1 in pins:
    c = (x0+x1)/2 if layer == 'metal4' else (y0+y1)/2
    need(ongrid(c - (.095 if layer == 'metal4' else .07), .28 if layer == 'metal4' else .14), f'{n} lệch track')
    need(0 <= x0 < x1 <= P('rw') and 0 <= y0 < y1 <= P('rh'), f'{n} ngoài row')
    if layer == 'metal4': need(min(abs(c-s) for s in strap) > w/2 + .5, f'{n} sát sọc nguồn')
for layer in ('metal3', 'metal4'):
    q = sorted((p for p in pins if p[1] == layer), key=lambda p: (p[3] if layer == 'metal4' else 0, p[2], p[3]))
    for a, b in zip(q, q[1:]):
        need(max(b[2]-a[4], b[3]-a[5]) > .27, f'{a[0]} sát {b[0]}')
at = {p[0]: p for p in pins}
for b in range(672): need(at[f'i_partial_sum_vector[{b}]'][2] == at[f'o_partial_sum_vector[{b}]'][2], f'psum {b} lệch x')
for f in glob.glob('sram/out/*.lef'):
    s = [float(v) for v in re.search(r'SIZE\s+([\d.]+)\s+BY\s+([\d.]+)', open(f).read(), re.I).groups()]
    need(s[0] <= P('sw') and s[1] <= P('sh'), f'SRAM {s} lớn hơn ô {P("sw")} x {P("sh")}')
    rect = [float(v) for q in re.findall(r'RECT\s+([\d. ]+)', open(f).read()) for v in q.split()]
    need(all(ongrid(v, .005) for v in rect + s), f'{f}: chân lệch lưới 5 nm, chạy sram/fix.py')
    print(f'SRAM {s[0]} x {s[1]} um')
for f in glob.glob('sram/out/*.gds'):
    # bản ghi UNITS: ORFS ghép GDS theo đơn vị 0,1 nm và không quy đổi, khác đơn vị là SRAM bị co giãn
    b = open(f, 'rb').read(4096); b = b[b.index(b'\0\x14\3\5')+4:]
    u = int.from_bytes(b[1:8], 'big') / 2**56 * 16.0**(b[0]-64)
    need(abs(u - 1e-4) < 1e-9, f'{f}: đơn vị {u:g} um, phải là 0.0001: chạy lại sram/gen.sh')
for f in sys.argv[1:]:
    inst = re.findall(r'^\s*(?:ProcessingElementRow|gemm_sram_1rw1r_64x512)\s+(\\\S+|\w+)', open(f).read(), re.M)
    keys = sorted(t.call('plan_key', n) for n in inst)
    need(keys == names, f'{f}: {len(keys)} macro không khớp plan')
mac = sum(w*h for _, _, w, h in pos.values())
free = (core[2]-core[0])*(core[3]-core[1]) - mac
print(f'DIE {die[2]:g} x {die[3]:g} um = {die[2]*die[3]/1e6:.2f} mm2, macro {mac/1e6:.2f} mm2, còn {free/1e6:.2f} mm2 cho cell; CORE {core}')
print('\n'.join('!! '+m for m in bad[:20]) or 'CHECK PASS'); sys.exit(bool(bad))

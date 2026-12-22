#!/usr/bin/env python3
"""well.py <file.gds>: tính lại luật WELL.4 (nwell/pwell rộng tối thiểu 200 nm) trên hình phẳng, in WELL_FLAT <số lỗi>.
Deck của ORFS tính theo phân cấp (deep): well hình chữ L bị cắt thành hai mảnh, hai mảnh chạm nhau ở góc bị báo WELL.4 giả."""
import sys
import klayout.db as kdb
l = kdb.Layout(); l.read(sys.argv[1])
t, E, d = l.top_cell(), kdb.Region.Euclidian, round(0.2/l.dbu)
p, n = (kdb.Region(t.begin_shapes_rec(l.layer(k, 0))).merged() for k in (2, 3))
w = (p | n).merged()
assert not p.is_empty() and not n.is_empty()
# separation: đúng phép tính của deck; width: đúng câu chữ của luật
bad = w.separation_check(w, d, False, E).count() + sum(r.width_check(d, False, E).count() for r in (p, n))
print('WELL_FLAT', bad)

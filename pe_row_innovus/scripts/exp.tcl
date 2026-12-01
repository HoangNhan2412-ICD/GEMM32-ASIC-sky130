# =============================================================================
# exp.tcl - cac thi nghiem. Moi thi nghiem bat DUNG MOT ky thuat so voi base
# (tru combo). Chon bang bien moi truong EXP.
#
#   base    CHEP FLOW OPENLANE CUA row_v1: cung rang buoc, mat do, ti le khung,
#           luoi nguon, lop route, skew CTS, margin sua timing; CTS thuan,
#           khong clock gating, lap cho trong nhu OL (xem bang trong README)
#   cg      + clock gating tu dong trong Genus
#   mbff    + flop nhieu bit (neu thu vien co)
#   mvt     + nhieu nguong Vt (can LIB_*_MVT trong env.tcl)
#   cts     + CCOpt day du: useful skew, cay clock tiet kiem cong suat
#   act     + toi uu cong suat theo activity (Genus + Innovus doc VCD/SAIF)
#   dens    + mat do core 70 % (base 55 %)
#   decapir + decap chi dat theo IR dong (giai doan 2, can scripts/voltus)
#   combo   cg + mbff + mvt + cts + act
# =============================================================================
set EXP [expr {[info exists ::env(EXP)] ? $::env(EXP) : "base"}]

array set K {
    CG    0
    MBFF  0
    MVT   0
    CCOPT 0
    ACT   0
    DECAP fill
}
set K(UTIL) $UTIL_BASE

switch -- $EXP {
    base    { }
    cg      { set K(CG) 1 }
    mbff    { set K(MBFF) 1 }
    mvt     { set K(MVT) 1 }
    cts     { set K(CCOPT) 1 }
    act     { set K(ACT) 1 }
    dens    { set K(UTIL) 0.70 }
    decapir { set K(DECAP) ir }
    combo   { set K(CG) 1; set K(MBFF) 1; set K(MVT) 1; set K(CCOPT) 1; set K(ACT) 1 }
    default { puts "ERROR: EXP '$EXP' khong co trong exp.tcl"; exit 1 }
}
puts "EXP=$EXP  [array get K]"

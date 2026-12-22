# Floorplan 32x32, đơn vị um, chỉ tính toán (Tcl thuần): row và chip cùng đọc file này, check.py kiểm nó.
#   weight RAM 0-3 trên mảng; row 0 trên cùng; feature RAM 0-3 bên trái; accumulator 0-15 bên trái dưới và dưới mảng.
# Lưới đặt macro 5,32 x 1,4 um: chân metal4 của row rơi đúng track metal4 (0,28) của chip.
array set P {
    sw 416.0  sh 248.0   rw 1702.4  rh 44.8   cols 32  colw 53.2
    rgap 2.8  group 8  ggap 39.2
    edgex 10.64  edgey 11.2  marginx 42.56  marginy 42.0
    chan 131.6  band 140.0  vgap 50.4  hgap 42.56
}
proc up {v g} { expr {ceil($v/double($g) - 1e-6)*$g} }
proc dn {v g} { expr {floor($v/double($g) + 1e-6)*$g} }
proc plan {} {
    # ORFS nạp file này bên trong proc: lấy biến ở nơi gọi, không dùng global
    upvar 1 P P pos pos die die core core
    foreach {k v} [array get P] { set $k $v }
    set W  [expr {5*$sw + 4*$hgap}]
    set xf [up [expr {$edgex + $marginx}] 5.32]
    set xa [up [expr {$xf + $sw + $chan}] 5.32]
    set xr [expr {max($xa + $rw, $xf + $W)}]
    # accumulator 1-15: 5 cột x 3 hàng, cột trải đều hết bề ngang
    set y0 [up [expr {$edgey + $marginy}] 1.4]
    for {set k 0} {$k < 15} {incr k} {
        set x [dn [expr {$xf + ($k/3)*($xr - $xf - $sw)/4.0}] 5.32]
        set pos(acc[expr {$k+1}]) [list $x [up [expr {$y0 + (2 - $k%3)*($sh + $vgap)}] 1.4] $sw $sh]
    }
    # mảng: 4 nhóm 8 row, khe giữa nhóm đủ rộng để đặt buffer cho 256 dây weight
    set ya [up [expr {$y0 + 3*$sh + 2*$vgap + $band}] 1.4]
    for {set i 0} {$i < 32} {incr i} {
        set k [expr {31 - $i}]
        set y [expr {$ya + $k*($rh + $rgap) + ($k/$group)*($ggap - $rgap)}]
        set pos(row$i) [list $xa $y $rw $rh]
    }
    set yt [expr {[lindex $pos(row0) 1] + $rh}]
    # cột trái: feature 0-3 từ trên xuống, accumulator 0 dưới cùng (gần dải cộng dồn)
    for {set i 0} {$i < 5} {incr i} {
        set n [expr {$i < 4 ? "feat$i" : "acc0"}]
        set pos($n) [list $xf [dn [expr {$yt - $sh - $i*($yt - $ya - $sh)/4.0}] 1.4] $sw $sh]
    }
    set yw [up [expr {$yt + $vgap}] 1.4]
    for {set i 0} {$i < 4} {incr i} {
        set pos(wgt$i) [list [dn [expr {$xr - $sw - (3 - $i)*($sw + $hgap)}] 5.32] $yw $sw $sh]
    }
    set cx [up [expr {$xr + $marginx}] 5.32]
    set cy [up [expr {$yw + $sh + $marginy}] 1.4]
    set core [list $edgex $edgey $cx $cy]
    set die  [list 0 0 [expr {$cx + $edgex}] [expr {$cy + $edgey}]]
}
# Tên instance sau tổng hợp -> tên trong plan
proc plan_key {name} {
    set n [string map [list \\ {}] $name]
    if {[regexp {g_pe_row\[(\d+)\]} $n -> i]} { return row$i }
    if {[regexp {(weight_ram|feature_ram|accumulator)[./]slices\[(\d+)\]} $n -> r i]} {
        return [string map {weight_ram wgt feature_ram feat accumulator acc} $r]$i
    }
    return ""
}
# Chân row: {tên lớp x0 y0 x1 y1}. psum vào (trên) và ra (dưới) cùng x nên hai row nối thẳng bằng metal4;
# né sọc nguồn metal4 của row (tâm 3,0 và 29,6 um mỗi cột).
proc row_pins {} {
    upvar 1 P P
    set r {}
    set h 0.07; set len 0.7; set H $P(rh)
    for {set c 0} {$c < $P(cols)} {incr c} {
        for {set k 0} {$k < 29} {incr k} {
            set t [expr {$k < 14 ? 20 + 5*$k : 46 + 5*$k}]
            set x [expr {$c*$P(colw) + 0.095 + 0.28*$t}]
            set x0 [expr {$x - $h}]; set x1 [expr {$x + $h}]
            # cứ 3 bit psum tới 1 bit weight, 5 bit psum cuối
            set w [expr {$k < 24 && $k%3 == 2}]
            if {$w} {
                lappend r [list "i_weight_matrix\[[expr {8*$c + $k/3}]\]" metal4 $x0 [expr {$H-$len}] $x1 $H]
            } else {
                set b [expr {21*$c + ($k < 24 ? $k - $k/3 : $k - 8)}]
                lappend r [list "i_partial_sum_vector\[$b\]" metal4 $x0 [expr {$H-$len}] $x1 $H]
                lappend r [list "o_partial_sum_vector\[$b\]" metal4 $x0 0 $x1 $len]
            }
        }
    }
    set k 0
    foreach n {i_feature_value[0] i_feature_value[1] i_feature_value[2] i_feature_value[3] i_clk
               i_feature_value[4] i_feature_value[5] i_feature_value[6] i_feature_value[7] i_weight_load i_rst_n} {
        set y [expr {0.07 + 0.14*(30 + 24*$k)}]
        lappend r [list $n metal3 0 [expr {$y - 0.035}] $len [expr {$y + 0.035}]]
        incr k
    }
    return $r
}
plan

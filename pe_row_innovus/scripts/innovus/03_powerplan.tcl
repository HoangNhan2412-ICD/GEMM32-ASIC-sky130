# 03_powerplan.tcl - giong PDN cua row_v1: khong ring, soc doc Metal4, rail Metal1 theo hang cell
set nets [list $PWR_NET $GND_NET]
if {$RING_LAYER_H ne "" && $RING_LAYER_V ne ""} {
    add_rings -nets $nets -type core_rings -follow core \
        -layer [list top $RING_LAYER_H bottom $RING_LAYER_H left $RING_LAYER_V right $RING_LAYER_V] \
        -width $RING_WIDTH -spacing $RING_SPACING -offset $RING_OFFSET
} else { skip "RING_LAYER_H/V trong: khong ve ring" }

if {$STRIPE_LAYER ne ""} {
    add_stripes -nets $nets -layer $STRIPE_LAYER -direction vertical \
        -width $STRIPE_WIDTH -spacing $STRIPE_SPACING \
        -set_to_set_distance $STRIPE_PITCH -start_from left -start_offset $STRIPE_OFFSET
} else { skip "STRIPE_LAYER trong: khong ve soc nguon" }

route_special -connect {core_pin} -nets $nets
try_cmd {check_connectivity -type special -out_file [file join $RUN rpt power_conn.rpt]}

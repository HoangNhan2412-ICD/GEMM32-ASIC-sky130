# =============================================================================
# env.tcl - CHO DUY NHAT CAN DIEN TREN SERVER
# Moi script Genus/Innovus deu source file nay. Chi dien duong dan va ten cell;
# khong chep noi dung file thu vien ra ngoai server.
# O nao de trong ("" hoac {}) thi buoc tuong ung tu bo qua va in WARNING_SKIP.
# =============================================================================

# ---- Thiet ke (khong can sua) ----------------------------------------------
set DESIGN    ProcessingElementRow
set CLK_PORT  i_clk
set RST_PORT  i_rst_n
set MACS_PER_CYCLE 32            ;# 32 PE, moi PE 1 MAC moi chu ky
set HDL_DEFINES [list GEMM_DP_RESET=0]   ;# giong row_v1 tren SKY130

# ---- Rang buoc: CHEP TU FLOW OPENLANE CUA row_v1 (gemm_common.tcl + mac dinh OL 1.0.2) ----
# Chu ky 10 ns nhu CLOCK_PERIOD cua row_v1. Lay tu bien moi truong CLK_PERIOD neu co.
# Chay base mot lan; muon so nang luong thi GIU NGUYEN chu ky cho moi thi nghiem.
set CLK_PERIOD [expr {[info exists ::env(CLK_PERIOD)] ? $::env(CLK_PERIOD) : 10.0}]
set IO_DELAY_PCT 0.20            ;# OL: IO_PCT 0.2
set CLK_UNCERTAINTY_SETUP 0.25   ;# OL: SYNTH_CLOCK_UNCERTAINTY 0.25 ns
set CLK_UNCERTAINTY_HOLD  0.25
set CLK_TRANSITION 0.15          ;# OL: SYNTH_CLOCK_TRANSITION 0.15 ns
set TIMING_DERATE 0.05           ;# OL: SYNTH_TIMING_DERATE 0.05 (early 0.95 / late 1.05)
set MAX_FANOUT 10                ;# OL: SYNTH_MAX_FANOUT 10
set OUTPUT_LOAD 0.033442         ;# pF, OL: SYNTH_CAP_LOAD 33.442 fF
set DRIVE_CELL INVX2             ;# OL: SYNTH_DRIVING_CELL inv_2 -> INVX2 (da co trong lib)
set DRIVE_PIN  Y                 ;# khong co cell nay thi SDC tu dung INPUT_TRANSITION
set INPUT_TRANSITION 0.05        ;# ns

# ---- May -------------------------------------------------------------------
set CORES 4
set PROCESS_NODE 180          ;# tsmc18 = 180 nm

# ---- Thu vien cell chuan ---------------------------------------------------
# tsmc18_1p6m cua lab (chi DOC, khong ghi gi vao thu muc nay).
# Thu vien khong co corner typical: script tu dung corner slow de bao cong suat.
# ~/data_workspace tro toi workspace lab cua ban tren server
set PDK [file join $::env(HOME) data_workspace lab1_import pdks tsmc18_1p6m]
set LIB_SS [list $PDK/timing_models/slow.lib]   ;# corner cham  (setup, bao cong suat)
set LIB_TT [list ]                              ;# khong co
set LIB_FF [list $PDK/timing_models/fast.lib]   ;# corner nhanh (hold)
set TEMP_SS 125
set TEMP_TT 25
set TEMP_FF -40

# Thu vien Vt khac (HVT/LVT) - chi dung cho thi nghiem "mvt". Khong co thi de trong.
set LIB_SS_MVT [list ]
set LIB_TT_MVT [list ]
set LIB_FF_MVT [list ]

# LEF
set TECH_LEF  $PDK/pnr_tech_files/tech.lef
set CELL_LEFS [list $PDK/abstracts/stdcells.lef]

# RC: uu tien QRC tech; khong co thi dung captable
# lab dung -qrc_tech t018s6mm.tch (dtmf.mmmc)
set QRC_MIN $PDK/rc_tech_files/t018s6mm.tch
set QRC_TYP $PDK/rc_tech_files/t018s6mm.tch
set QRC_MAX $PDK/rc_tech_files/t018s6mm.tch
set CAPTABLE_MIN ""
set CAPTABLE_TYP ""
set CAPTABLE_MAX ""

# ---- Ten net/chan nguon ----------------------------------------------------
set PWR_NET VDD
set GND_NET VSS
set PWR_PIN VDD        ;# ten chan nguon tren cell
set GND_PIN VSS

# ---- Ten cell dac biet (xem trong .lib) -------------------------------------
set FILLER_CELLS [list FILL64 FILL32 FILL16 FILL8 FILL4 FILL2 FILL1]
set DECAP_CELLS  [list ]    ;# tsmc18 cua lab khong co cell decap
set ANTENNA_CELL ANTENNA
set TIE_CELLS    [list TIEHI TIELO]
set ICG_CELL     ""         ;# tsmc18 cua lab khong co ICG (chi co latch TLAT*), de trong
set CTS_BUF_CELLS [list CLKBUFX2 CLKBUFX3 CLKBUFX4 CLKBUFX8 CLKBUFX12 CLKBUFX16 CLKBUFX20]
set CTS_INV_CELLS [list CLKINVX1 CLKINVX2 CLKINVX3 CLKINVX4 CLKINVX8 CLKINVX12 CLKINVX16 CLKINVX20]
set WELLTAP_CELL ""         ;# neu thu vien can well tap
set WELLTAP_PITCH 0         ;# um
set ENDCAP_CELL ""          ;# neu thu vien can endcap
set DONT_USE [list ]        ;# cell khong cho dung, vd cac cell rat yeu hoac rat to

# ---- Floorplan va luoi nguon: CHEP TU row_v1 -------------------------------
# row_v1 la macro dai va det (cao 133,28 um, rong khoang 3 510 um): giu dung ti le do.
set ASPECT 0.038            ;# cao/rong core
set UTIL_BASE 0.55          ;# mat do core (gen_openlane_files.py: util 0.55)
set PLACE_DENSITY 0.60      ;# OL: PL_TARGET_DENSITY 0.60
set CORE_MARGIN 3.0         ;# um, khong co ring nen chi can le nho
set PIN_LAYER_H Metal3      ;# OL: FP_IO_HLAYER met3 (canh trai)
set PIN_LAYER_V Metal2      ;# OL: FP_IO_VLAYER met2 (canh tren/duoi)
# OL: FP_PDN_CORE_RING 0 -> khong co ring (macro nam trong mang)
set RING_LAYER_H ""
set RING_LAYER_V ""
set RING_WIDTH   1.0
set RING_SPACING 0.5
set RING_OFFSET  0.5
# OL: soc met4 doc, FP_PDN_VWIDTH 1.6 / VSPACING 1.7 / VPITCH 153.6 / VOFFSET 16.32
set STRIPE_LAYER Metal4
set STRIPE_WIDTH 1.6
set STRIPE_SPACING 1.7
set STRIPE_PITCH 153.6
set STRIPE_OFFSET 16.32
set ROUTE_TOP_LAYER Metal4  ;# OL: RT_MAX_LAYER met4 (lop tren de danh cho mang)
set ROUTE_BOTTOM_LAYER ""

# ---- CTS va sua timing: CHEP TU mac dinh OL 1.0.2 -------------------------
set CTS_TARGET_SKEW 0.20    ;# ns, OL: CTS_TARGET_SKEW 200 ps
set SETUP_MARGIN 0.05       ;# ns, OL: PL_RESIZER_SETUP_SLACK_MARGIN
set HOLD_MARGIN  0.10       ;# ns, OL: PL_RESIZER_HOLD_SLACK_MARGIN

# ---- Finishing ----------------------------------------------------------------
set FILL_LAYERS [list ]     ;# lop chen metal fill; trong = de add_metal_fill dung mac dinh
set WIDEN_FACTOR 1.2        ;# lam to day 1,2 lan (giong lab 10)
set WIDEN_MIN_SLACK 0.010   ;# ns, chi lam to net con du >= 10 ps

# ---- Xuat GDS (khong bat buoc) ----------------------------------------------
set GDS_MAP   ""            ;# layer map cho write_stream
set STD_GDS   [list ]       ;# GDS cell chuan de merge

# ---- File activity (do sim/run_sim.sh tao) -------------------------------------
# Dung de BAO cong suat o MOI thi nghiem (cung mot file, so moi cong bang).
# Thi nghiem "act" dung them file nay de TOI UU cong suat.
set ACT_VCD   "$ROOT/sim/out/pe_row.vcd"
set ACT_SAIF  "$ROOT/sim/out/pe_row.saif"   ;# co neu mo phong bang xrun
set ACT_SCOPE "tb/dut"

`timescale 1ns / 1ps
`include "gemm_asic_cfg.vh"
// ---------------------------------------------------------------------------
// tb_pe_row.v - activity testbench for ProcessingElementRow (no checking).
// Drives the row the way it runs inside the 32x32 array:
//   - one feature per cycle from the left, psum from the row above;
//   - the next tile's weights shift into the shift chain during the last N
//     compute cycles of the current tile (WOVERLAP=1), then i_weight_load
//     copies them into the active register at the first cycle of the new tile.
// Measured window = all compute cycles (N_TILES x TILE_M), 32 MACs per cycle.
// VCD is dumped only inside the window; out/window.txt records start/end.
// Parameters via +define+ (see run_sim.sh).
// ---------------------------------------------------------------------------
`ifndef CLK_PERIOD_NS
`define CLK_PERIOD_NS 10.0
`endif
`ifndef N_TILES
`define N_TILES 16
`endif
`ifndef TILE_M
`define TILE_M 64          // compute cycles per tile (must be >= GEMM_N)
`endif
`ifndef WOVERLAP
`define WOVERLAP 1         // 1: shift next tile while computing; 0: one fixed tile
`endif
`ifndef DATA_MODE
`define DATA_MODE 0        // 0: uniform random INT8; 1: activation-like (30% zeros, |x|<8)
`endif
`ifndef SEED
`define SEED 12345
`endif
`ifndef VCD_FILE
`define VCD_FILE "out/pe_row.vcd"
`endif

module tb;
localparam integer N   = `GEMM_N;
localparam integer DW  = `GEMM_DW;
localparam integer RIW = `GEMM_RIW;
localparam integer PSW = RIW + 2*DW;

reg                 clk = 1'b0;
reg                 rst_n = 1'b0;
reg                 shift_en = 1'b0;
reg                 load = 1'b0;
reg  [N*DW-1:0]     w_in = 0;
reg  [DW-1:0]       f_in = 0;
reg  [N*PSW-1:0]    ps_in = 0;
wire [N*DW-1:0]     w_out;
wire [N*PSW-1:0]    ps_out;

always #(`CLK_PERIOD_NS/2.0) clk = ~clk;

ProcessingElementRow dut (
    .i_clk                (clk),
    .i_rst_n              (rst_n),
    .i_weight_shift_en    (shift_en),
    .i_weight_load        (load),
    .i_weight_shift_in    (w_in),
    .o_weight_shift_out   (w_out),
    .i_feature_value      (f_in),
    .i_partial_sum_vector (ps_in),
    .o_partial_sum_vector (ps_out)
);

integer seed = `SEED;
integer r, j, c, m, t;
integer total_cycles;
real    t_start, t_end;
integer fd;

task gen_weights;
    begin
        for (j = 0; j < N; j = j + 1) begin
            r = $random(seed);
            w_in[DW*j +: DW] = r[DW-1:0];
        end
    end
endtask

task gen_feature;
    begin
        r = $random(seed);
        if (`DATA_MODE == 1) begin
            if ((r & 32'h3ff) < 307) f_in = 0;                 // ~30% zeros
            else                     f_in = {{4{r[11]}}, r[11:8]};  // |x| < 8
        end else
            f_in = r[DW-1:0];
    end
endtask

// psum from the row above: moderate magnitude
task gen_psum;
    begin
        for (j = 0; j < N; j = j + 1) begin
            r = $random(seed);
            if (`DATA_MODE == 1)
                ps_in[PSW*j +: PSW] = {{(PSW-12){r[11]}}, r[11:0]};
            else
                ps_in[PSW*j +: PSW] = {{(PSW-16){r[15]}}, r[15:0]};
        end
    end
endtask

initial begin
    total_cycles = `N_TILES * `TILE_M;
    // reset
    repeat (5) @(negedge clk);
    rst_n = 1'b1;
    // first tile: shift N cycles then load (outside the window)
    repeat (N) begin
        @(negedge clk);
        shift_en = 1'b1;
        gen_weights;
    end
    @(negedge clk);
    shift_en = 1'b0;
    load     = 1'b1;
    @(negedge clk);
    load     = 1'b0;

    // ---- measured window: compute only ----
    t_start = $realtime;
    $dumpfile(`VCD_FILE);
    $dumpvars(0, tb.dut);

    for (c = 0; c < total_cycles; c = c + 1) begin
        @(negedge clk);
        m = c % `TILE_M;
        t = c / `TILE_M;
        gen_feature;
        gen_psum;
        shift_en = (`WOVERLAP != 0) && (t < `N_TILES-1) && (m >= `TILE_M-N);
        if (shift_en) gen_weights;
        load = (`WOVERLAP != 0) && (t > 0) && (m == 0);
    end
    @(negedge clk);
    t_end = $realtime;

    $dumpflush;
    fd = $fopen("out/window.txt", "w");
    $fdisplay(fd, "start_ns=%0.3f", t_start);
    $fdisplay(fd, "end_ns=%0.3f", t_end);
    $fdisplay(fd, "cycles=%0d", total_cycles);
    $fdisplay(fd, "macs=%0d", total_cycles * N);
    $fdisplay(fd, "clk_period_ns=%0.4f", `CLK_PERIOD_NS);
    $fclose(fd);
    $display("TB DONE: %0d chu ky tinh, %0d MAC, cua so %0.1f..%0.1f ns",
             total_cycles, total_cycles*N, t_start, t_end);
    $finish;
end

endmodule

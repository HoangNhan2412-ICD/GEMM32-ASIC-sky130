`timescale 1ns/1ps
// Row RTL và netlist row (đổi tên _gl) nhận cùng ngõ vào ngẫu nhiên; mọi bit ngõ ra phải trùng mỗi chu kỳ.
module tb_row_equiv;
localparam N = 32, DW = 8, PSW = 21;
reg clk = 0, rst_n = 0, ld = 0;
reg  [N*DW-1:0]  win;  reg [DW-1:0] fin;  reg [N*PSW-1:0] pin;
wire [N*PSW-1:0] po_r, po_g;
ProcessingElementRow    r (.i_clk(clk), .i_rst_n(rst_n), .i_weight_load(ld),
                           .i_weight_matrix(win), .i_feature_value(fin),
                           .i_partial_sum_vector(pin), .o_partial_sum_vector(po_r));
ProcessingElementRow_gl g (.i_clk(clk), .i_rst_n(rst_n), .i_weight_load(ld),
                           .i_weight_matrix(win), .i_feature_value(fin),
                           .i_partial_sum_vector(pin), .o_partial_sum_vector(po_g));
always #5 clk = ~clk;
integer cyc = 0, bad = 0, i, seed = 1;
integer bp [0:N*PSW-1];
initial begin
    for (i = 0; i < N*PSW; i = i + 1) bp[i] = 0;
    win = 0; fin = 0; pin = 0;
    repeat (3) @(negedge clk);
    rst_n = 1;
    repeat (1000) begin
        @(negedge clk);
        for (i = 0; i < N*PSW; i = i + 1)
            if (po_r[i] !== 1'bx && po_r[i] !== po_g[i]) begin bp[i] = bp[i] + 1; bad = bad + 1; end
        ld = ($random(seed) % 8) == 0; fin = $random(seed);
        for (i = 0; i < N; i = i + 1) begin
            win[i*DW +: DW] = $random(seed);
            pin[i*PSW +: PSW] = $random(seed);
        end
        cyc = cyc + 1;
    end
    for (i = 0; i < N*PSW; i = i + 1) if (bp[i]) $display("psum PE %0d bit %0d: %0d cycles", i/PSW, i%PSW, bp[i]);
    $display("cycles=%0d mismatching_bits=%0d", cyc, bad);
    $display("ROW_EQUIV %s", bad == 0 ? "PASS" : "FAIL");
    $finish;
end
endmodule

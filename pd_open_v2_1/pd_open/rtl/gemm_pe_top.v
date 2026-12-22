`timescale 1ns/1ps
// Mảng PE của GEMM32 V2.1 thu nhỏ còn P_ARRAY_SIZE x P_ARRAY_SIZE, dùng nguyên rtl/PE*.v (không sửa).
// Thanh ghi ở ngõ vào thay cho ngõ ra RAM trong tile.sv: đường nhân-cộng nằm trọn giữa hai thanh ghi.
// Kết quả của vector vào ở cạnh clock t ra ở cạnh t + 3*P_ARRAY_SIZE.
// P_ARRAY_SIZE: 2..16 (i_weight_load của PE_array.v cố định 32 bit, phần dư nối 0).
module gemm_pe_top #(
    parameter integer P_ARRAY_SIZE = 8,
    parameter integer P_DATA_WIDTH = 8
)(
    input  wire clk,
    input  wire rst_n,
    input  wire [P_ARRAY_SIZE-1:0]              weight_load,   // one-hot: nạp hàng i
    input  wire [P_ARRAY_SIZE*P_DATA_WIDTH-1:0] weight,
    input  wire [P_ARRAY_SIZE*P_DATA_WIDTH-1:0] feature,
    output wire [P_ARRAY_SIZE*(2*P_DATA_WIDTH+$clog2(P_ARRAY_SIZE))-1:0] psum
);
reg [P_ARRAY_SIZE-1:0]              r_load;
reg [P_ARRAY_SIZE*P_DATA_WIDTH-1:0] r_weight, r_feature;
always @(posedge clk or negedge rst_n)
    if (!rst_n) begin r_load <= 0; r_weight <= 0; r_feature <= 0; end
    else        begin r_load <= weight_load; r_weight <= weight; r_feature <= feature; end

ProcessingElementArray #(
    .P_DATA_WIDTH(P_DATA_WIDTH),
    .P_ARRAY_ROWS(P_ARRAY_SIZE),
    .P_ARRAY_COLS(P_ARRAY_SIZE),
    .P_ROW_INDEX_WIDTH($clog2(P_ARRAY_SIZE))
) u_array (
    .i_clk(clk), .i_rst_n(rst_n),
    .i_weight_load({{(32-P_ARRAY_SIZE){1'b0}}, r_load}),
    .i_feature_vector(r_feature),
    .i_weight_matrix(r_weight),
    .o_partial_sum_vector(psum)
);
endmodule

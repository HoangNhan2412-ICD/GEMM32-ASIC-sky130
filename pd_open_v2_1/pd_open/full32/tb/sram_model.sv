`timescale 1ns/1ps
// Thay cho mô hình OpenRAM khi chưa sinh SRAM: chu kỳ nghỉ và đọc trùng địa chỉ đang ghi đều ra X.
module gemm_sram_1rw1r_64x512(
 input wire clk0,csb0,web0,input wire [8:0] addr0,input wire [63:0] din0,output wire [63:0] dout0,
 input wire clk1,csb1,input wire [8:0] addr1,output reg [63:0] dout1);
 reg [63:0] mem[0:511];
 assign dout0='x;
 initial $display("MACRO %m");
 always @(posedge clk0) if(!csb0 && !web0) mem[addr0]<=din0;
 always @(posedge clk1) dout1<=(csb1 || (!csb0 && !web0 && addr0==addr1)) ? 'x : mem[addr1];
endmodule

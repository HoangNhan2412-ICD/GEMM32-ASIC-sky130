`timescale 1ns/1ps
// Thay pd45_chip/rtl/memory.sv: cùng cổng, cùng hành vi (đọc trễ 1 chu kỳ, giữ dữ liệu khi re=0).
// shortcut: RAM bằng flip-flop, chỉ hợp với bản nhỏ (S <= 8); lớn hơn thì thay bằng SRAM macro.
module memory #(parameter W=256, parameter AW=9)(
 input wire clk,we,input wire [AW-1:0] wa,input wire [W-1:0] din,
 input wire re,input wire [AW-1:0] ra,output reg [W-1:0] dout);
 reg [W-1:0] mem [0:(1<<AW)-1];
 always @(posedge clk) begin
  if(we) mem[wa]<=din;
  if(re) dout<=mem[ra];
 end
`ifndef SYNTHESIS
 always @(posedge clk) if(we && re && wa==ra) $fatal(1,"RAM collision");
`endif
endmodule

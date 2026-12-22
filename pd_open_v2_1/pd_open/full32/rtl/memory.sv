`timescale 1ns/1ps
// RAM 512 từ của V2.1 ghép từ SRAM OpenRAM FreePDK45 64x512: cổng 0 ghi, cổng 1 đọc.
// Cùng chức năng với nhánh SKY130 trong rtl/memory.sv.
module memory #(parameter W=256)(
 input wire clk,we,input wire [8:0] wa,input wire [W-1:0] din,
 input wire re,input wire [8:0] ra,output wire [W-1:0] dout);
 wire [W-1:0] raw;
 genvar i;
 generate for(i=0;i<W/64;i=i+1) begin: slices
  gemm_sram_1rw1r_64x512 ram(
   .clk0(clk),.csb0(!we),.web0(1'b0),.addr0(wa),.din0(din[i*64+:64]),.dout0(),
   .clk1(clk),.csb1(!re),.addr1(ra),.dout1(raw[i*64+:64]));
 end
 // OpenRAM không giữ dout ở chu kỳ nghỉ: accumulator cần thanh ghi giữ.
 if(W==1024) begin: hold_output
  reg fetched;
  reg [W-1:0] held;
  always @(posedge clk) begin
   fetched<=re;
   if(fetched) held<=raw;
  end
  assign dout=fetched ? raw : held;
 end else begin: direct
  assign dout=raw;
 end endgenerate
`ifndef SYNTHESIS
 always @(posedge clk) if(we && re && wa==ra) $fatal(1,"RAM collision");
`endif
endmodule

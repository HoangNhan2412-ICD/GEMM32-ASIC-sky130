`timescale 1ns/1ps
// Từ rtl/reader.sv, độ rộng theo S: một từ 32S bit ra 4 beat 8S bit.
module reader #(parameter integer S=32)(input wire clk,rst_n,start,input wire [10:0] final_beat,output wire rd,output wire [8:0] addr,
 input wire [32*S-1:0] word_in,output reg valid,input wire ready,
 output wire [8*S-1:0] data,output wire last);
 reg [11:0] beats;
 assign last=valid && beats[10:0]==final_beat;
 assign data=word_in[beats[1:0]*(8*S)+:8*S];
 assign rd=start || (valid && ready && beats[1:0]==3 && !last);
 assign addr=start ? 9'd0 : beats[10:2]+9'd1;
 always @(posedge clk or negedge rst_n)
  if(!rst_n) begin valid<=0; beats<=0; end
  else if(start) begin valid<=1; beats<=0; end
  else if(valid && ready) begin
   beats<=beats+1'b1;
   if(last) valid<=0;
  end
endmodule


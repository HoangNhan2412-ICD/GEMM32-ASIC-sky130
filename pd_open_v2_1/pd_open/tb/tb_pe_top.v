`timescale 1ns/1ps
// So từng vector với tích ma trận tính trực tiếp, vector vào liên tục mỗi cycle.
// Bật NETLIST để chạy với netlist sau tổng hợp (netlist không còn tham số).
`ifndef N
`define N 8
`endif
module tb;
localparam N=`N, SW=16+$clog2(N), LAT=3*N, VECS=200, ROUNDS=5;
reg clk=0, rst_n=0;
always #5 clk=~clk;
reg [N-1:0] load=0; reg [N*8-1:0] weight=0, feature=0;
wire [N*SW-1:0] psum;
`ifdef NETLIST
gemm_pe_top dut(
`else
gemm_pe_top #(.P_ARRAY_SIZE(N)) dut(
`endif
 .clk(clk),.rst_n(rst_n),.weight_load(load),.weight(weight),.feature(feature),.psum(psum));

reg signed [7:0] w[0:N-1][0:N-1];
reg signed [7:0] f[0:VECS-1][0:N-1];
integer r,c,v,k,round,sum,errors=0,checks=0;

// round 0: toàn -128 (tổng dương lớn nhất); round 1: -128 x 127 (âm nhất); còn lại ngẫu nhiên
function signed [7:0] value(input integer round, input is_weight);
 case(round)
  0: value=-128;
  1: value=is_weight ? 127 : -128;
  default: value=$random;
 endcase
endfunction

initial begin
 repeat(3) @(negedge clk);
 rst_n=1;
 for(round=0;round<ROUNDS;round=round+1) begin
  for(r=0;r<N;r=r+1) begin
   for(c=0;c<N;c=c+1) begin w[r][c]=value(round,1); weight[c*8+:8]=w[r][c]; end
   load=1<<r; @(negedge clk);
  end
  load=0; weight={N{8'h5a}};   // weight đổi khi không nạp: không được ảnh hưởng
  for(v=0;v<VECS;v=v+1) for(r=0;r<N;r=r+1) f[v][r]=value(round,0);
  // negedge thứ k đưa vector k vào; kết quả của nó đọc ở negedge k+LAT
  for(k=0;k<VECS+LAT;k=k+1) begin
   if(k>=LAT) for(c=0;c<N;c=c+1) begin
    sum=0;
    for(r=0;r<N;r=r+1) sum=sum+f[k-LAT][r]*w[r][c];
    checks=checks+1;
    if($signed(psum[c*SW+:SW])!==sum) begin
     errors=errors+1;
     if(errors<10) $display("FAIL round %0d vec %0d col %0d: got %0d exp %0d",round,k-LAT,c,$signed(psum[c*SW+:SW]),sum);
    end
   end
   for(r=0;r<N;r=r+1) feature[r*8+:8]=(k<VECS) ? f[k][r] : 8'd0;
   @(negedge clk);
  end
 end
 if(errors==0) $display("TB PASS N=%0d checks=%0d latency=%0d",N,checks,LAT);
 else          $display("TB FAIL N=%0d errors=%0d/%0d",N,errors,checks);
 $finish;
end
endmodule

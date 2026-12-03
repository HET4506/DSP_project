`timescale 1ns/1ps
// 100 MHz to 48 kHz sample strobe: 2083 cycles/sample (47,? Hz).
// Exact rational phase accumulator alternates 2083/2084 clocks to average 48 kHz.
module sample_rate_scheduler(
 input wire clk,input wire rst,input wire enable,input wire fifo_empty,input wire core_ready,
 output reg sample_valid,output reg fifo_rd,
 output reg underflow
);
 reg [31:0] phase;
 // phase += 48000; tick on >=100,000,000.
 always @(posedge clk) begin
  if(rst) begin phase<=0;sample_valid<=0;fifo_rd<=0;underflow<=0;end
  else begin
   sample_valid<=0;fifo_rd<=0;
   if(enable) begin
    if(phase>=32'd99952000) begin
     phase<=phase+32'd48000-32'd100000000;
     if(!fifo_empty && core_ready) begin sample_valid<=1;fifo_rd<=1;end
     else if(fifo_empty) underflow<=1;
    end else phase<=phase+32'd48000;
   end
  end
 end
endmodule

`timescale 1ns/1ps
// Single-clock FIFO. Combinational read data is valid while !empty.
module audio_sample_fifo #(parameter integer ADDR_WIDTH=11)(
 input wire clk, input wire rst,
 input wire wr_en, input wire signed [15:0] din,
 input wire rd_en, output wire signed [15:0] dout,
 output wire full, output wire empty,
 output reg [ADDR_WIDTH:0] level
);
 localparam DEPTH=(1<<ADDR_WIDTH);
 reg signed [15:0] mem[0:DEPTH-1];
 reg [ADDR_WIDTH-1:0] wr_ptr,rd_ptr;
 assign full=(level==DEPTH);
 assign empty=(level==0);
 assign dout=mem[rd_ptr];
 always @(posedge clk) begin
  if(rst) begin wr_ptr<=0; rd_ptr<=0; level<=0; end
  else begin
   if(wr_en && !full) begin mem[wr_ptr]<=din; wr_ptr<=wr_ptr+1'b1; end
   if(rd_en && !empty) rd_ptr<=rd_ptr+1'b1;
   case({wr_en && !full,rd_en && !empty})
    2'b10: level<=level+1'b1;
    2'b01: level<=level-1'b1;
    default: level<=level;
   endcase
  end
 end
endmodule

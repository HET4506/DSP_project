`timescale 1ns/1ps
// 8N1 UART receiver. Default 100 MHz / 2 Mbps = 50 clocks per bit.
module uart_rx #(parameter integer CLKS_PER_BIT=50)(
 input wire clk, input wire rst, input wire rx,
 output reg [7:0] data, output reg valid
);
 localparam IDLE=2'd0, START=2'd1, DATA=2'd2, STOP=2'd3;
 reg [1:0] state;
 reg [15:0] count;
 reg [2:0] bit_index;
 reg [7:0] shift;
 reg rx_meta, rx_sync;
 always @(posedge clk) begin
  rx_meta <= rx; rx_sync <= rx_meta;
  if (rst) begin state<=IDLE; count<=0; bit_index<=0; shift<=0; data<=0; valid<=0; end
  else begin
   valid<=0;
   case(state)
    IDLE: if(!rx_sync) begin state<=START; count<=0; end
    START: if(count==(CLKS_PER_BIT/2-1)) begin
      if(!rx_sync) begin count<=0; bit_index<=0; state<=DATA; end
      else state<=IDLE;
     end else count<=count+1'b1;
    DATA: if(count==CLKS_PER_BIT-1) begin
      count<=0; shift[bit_index]<=rx_sync;
      if(bit_index==7) begin bit_index<=0; state<=STOP; end
      else bit_index<=bit_index+1'b1;
     end else count<=count+1'b1;
    STOP: if(count==CLKS_PER_BIT-1) begin
      state<=IDLE; count<=0; data<=shift; valid<=1'b1;
     end else count<=count+1'b1;
    default: state<=IDLE;
   endcase
  end
 end
endmodule

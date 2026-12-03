`timescale 1ns/1ps
// Protocol v1: A5 5A TYPE PAYLOAD
// TYPE=01: exactly 512 payload bytes = 256 little-endian signed Q1.15 samples.
// TYPE=02: exactly five gain-code bytes, each 0..10 (-5..+5 dB).
module uart_packet_parser(
 input wire clk,input wire rst,input wire [7:0] rx_data,input wire rx_valid,
 output reg sample_wr,output reg signed [15:0] sample_data,input wire fifo_full,
 output reg [3:0] gain0,gain1,gain2,gain3,gain4,
 output reg packet_error,output reg packet_seen
);
 localparam S_SYNC1=3'd0,S_SYNC2=3'd1,S_TYPE=3'd2,S_AUDIO=3'd3,S_GAIN=3'd4;
 reg [2:0] state;
 reg [8:0] index;
 reg [7:0] low_byte;
 always @(posedge clk) begin
  if(rst) begin state<=S_SYNC1;index<=0;low_byte<=0;sample_wr<=0;
   sample_data<=0;gain0<=5;gain1<=5;gain2<=5;gain3<=5;gain4<=5;
   packet_error<=0;packet_seen<=0;
  end else begin
   sample_wr<=0;packet_seen<=0;
   if(rx_valid) case(state)
    S_SYNC1: if(rx_data==8'hA5) state<=S_SYNC2;
    S_SYNC2: if(rx_data==8'h5A) state<=S_TYPE; else if(rx_data==8'hA5) state<=S_SYNC2; else state<=S_SYNC1;
    S_TYPE: begin index<=0;
      if(rx_data==8'h01) state<=S_AUDIO;
      else if(rx_data==8'h02) state<=S_GAIN;
      else begin state<=S_SYNC1;packet_error<=1;end
    end
    S_AUDIO: begin
      if(index[0]==1'b0) low_byte<=rx_data;
      else begin
       if(!fifo_full) begin sample_data<={rx_data,low_byte};sample_wr<=1;end
       else packet_error<=1;
      end
      if(index==9'd511) begin state<=S_SYNC1;packet_seen<=1;end
      else index<=index+1'b1;
    end
    S_GAIN: begin
      case(index)
       0: if(rx_data<=10) gain0<=rx_data[3:0]; else packet_error<=1;
       1: if(rx_data<=10) gain1<=rx_data[3:0]; else packet_error<=1;
       2: if(rx_data<=10) gain2<=rx_data[3:0]; else packet_error<=1;
       3: if(rx_data<=10) gain3<=rx_data[3:0]; else packet_error<=1;
       4: if(rx_data<=10) gain4<=rx_data[3:0]; else packet_error<=1;
      endcase
      if(index==4) begin state<=S_SYNC1;packet_seen<=1;end
      else index<=index+1'b1;
    end
    default: state<=S_SYNC1;
   endcase
  end
 end
endmodule

`timescale 1ns/1ps
module nexys_audio_pdm(input wire clk,input wire rst,input wire signed [15:0] sample_q15,input wire sample_update,input wire mute,output wire aud_pwm);
 reg signed [15:0] held_sample; reg [15:0] acc; reg pdm_bit;
 // Offset-binary conversion: flip the sign bit of signed Q1.15.
 wire [15:0] unsigned_sample = mute ? 16'h8000 : {~held_sample[15],held_sample[14:0]};
 wire [16:0] pdm_sum={1'b0,acc}+{1'b0,unsigned_sample};
 always @(posedge clk) begin
  if(rst) begin held_sample<=0;acc<=0;pdm_bit<=0;end
  else begin if(sample_update) held_sample<=sample_q15; acc<=pdm_sum[15:0];pdm_bit<=pdm_sum[16];end
 end
 assign aud_pwm=pdm_bit?1'bz:1'b0;
endmodule

`timescale 1ns/1ps
// First-order 1-bit PDM for the Nexys A7 mono audio reconstruction filter.
// AUD_PWM must be open-drain: drive low for 0, high-Z for 1.
module nexys_audio_pdm(
 input wire clk,input wire rst,input wire signed [15:0] sample_q15,
 input wire sample_update,input wire mute,
 output wire aud_pwm
);
 reg signed [15:0] held_sample;
 reg [15:0] acc;
 reg pdm_bit;
 wire [15:0] unsigned_sample = mute ? 16'h8000 : (held_sample + 16'sh8000);
 wire [16:0] pdm_sum={1'b0,acc}+{1'b0,unsigned_sample};
 always @(posedge clk) begin
  if(rst) begin held_sample<=0;acc<=0;pdm_bit<=0;end
  else begin
   if(sample_update) held_sample<=sample_q15;
   acc<=pdm_sum[15:0];
   pdm_bit<=pdm_sum[16];
  end
 end
 assign aud_pwm = pdm_bit ? 1'bz : 1'b0;
endmodule

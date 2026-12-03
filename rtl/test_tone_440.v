`timescale 1ns/1ps
// 440 Hz sine source sampled at 48 kHz from the 100 MHz board clock.
// 64-entry signed Q1.15 sine table; phase accumulator provides fractional
// phase stepping so the output frequency is approximately 440 Hz.
module test_tone_440(
 input wire clk,
 input wire rst,
 input wire enable,
 output reg signed [15:0] sample_q15,
 output reg sample_update
);
 reg [31:0] sample_phase;
 reg [31:0] tone_phase;

 function signed [15:0] sine_lut;
  input [5:0] index;
  begin
   case(index)
    6'd0: sine_lut=16'sd0;
    6'd1: sine_lut=16'sd3212;
    6'd2: sine_lut=16'sd6393;
    6'd3: sine_lut=16'sd9512;
    6'd4: sine_lut=16'sd12539;
    6'd5: sine_lut=16'sd15446;
    6'd6: sine_lut=16'sd18204;
    6'd7: sine_lut=16'sd20787;
    6'd8: sine_lut=16'sd23170;
    6'd9: sine_lut=16'sd25329;
    6'd10: sine_lut=16'sd27245;
    6'd11: sine_lut=16'sd28898;
    6'd12: sine_lut=16'sd30273;
    6'd13: sine_lut=16'sd31356;
    6'd14: sine_lut=16'sd32137;
    6'd15: sine_lut=16'sd32609;
    6'd16: sine_lut=16'sd32767;
    6'd17: sine_lut=16'sd32609;
    6'd18: sine_lut=16'sd32137;
    6'd19: sine_lut=16'sd31356;
    6'd20: sine_lut=16'sd30273;
    6'd21: sine_lut=16'sd28898;
    6'd22: sine_lut=16'sd27245;
    6'd23: sine_lut=16'sd25329;
    6'd24: sine_lut=16'sd23170;
    6'd25: sine_lut=16'sd20787;
    6'd26: sine_lut=16'sd18204;
    6'd27: sine_lut=16'sd15446;
    6'd28: sine_lut=16'sd12539;
    6'd29: sine_lut=16'sd9512;
    6'd30: sine_lut=16'sd6393;
    6'd31: sine_lut=16'sd3212;
    6'd32: sine_lut=16'sd0;
    6'd33: sine_lut=-16'sd3212;
    6'd34: sine_lut=-16'sd6393;
    6'd35: sine_lut=-16'sd9512;
    6'd36: sine_lut=-16'sd12539;
    6'd37: sine_lut=-16'sd15446;
    6'd38: sine_lut=-16'sd18204;
    6'd39: sine_lut=-16'sd20787;
    6'd40: sine_lut=-16'sd23170;
    6'd41: sine_lut=-16'sd25329;
    6'd42: sine_lut=-16'sd27245;
    6'd43: sine_lut=-16'sd28898;
    6'd44: sine_lut=-16'sd30273;
    6'd45: sine_lut=-16'sd31356;
    6'd46: sine_lut=-16'sd32137;
    6'd47: sine_lut=-16'sd32609;
    6'd48: sine_lut=-16'sd32767;
    6'd49: sine_lut=-16'sd32609;
    6'd50: sine_lut=-16'sd32137;
    6'd51: sine_lut=-16'sd31356;
    6'd52: sine_lut=-16'sd30273;
    6'd53: sine_lut=-16'sd28898;
    6'd54: sine_lut=-16'sd27245;
    6'd55: sine_lut=-16'sd25329;
    6'd56: sine_lut=-16'sd23170;
    6'd57: sine_lut=-16'sd20787;
    6'd58: sine_lut=-16'sd18204;
    6'd59: sine_lut=-16'sd15446;
    6'd60: sine_lut=-16'sd12539;
    6'd61: sine_lut=-16'sd9512;
    6'd62: sine_lut=-16'sd6393;
    6'd63: sine_lut=-16'sd3212;
    default: sine_lut=16'sd0;
   endcase
  end
 endfunction

 always @(posedge clk) begin
  if(rst) begin
   sample_phase<=0;
   tone_phase<=0;
   sample_q15<=0;
   sample_update<=0;
  end else begin
   sample_update<=1'b0;
   if(!enable) begin
    sample_phase<=0;
    tone_phase<=0;
    sample_q15<=0;
   end else if(sample_phase>=32'd99952000) begin
    sample_phase<=sample_phase+32'd48000-32'd100000000;
    tone_phase<=tone_phase+32'd39370534;
    sample_q15<=sine_lut(tone_phase[31:26]);
    sample_update<=1'b1;
   end else begin
    sample_phase<=sample_phase+32'd48000;
   end
  end
 end
endmodule

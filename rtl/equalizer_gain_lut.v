// Gain lookup: code 0..10 maps to -5..+5 dB in Q2.14.
`timescale 1ns/1ps
module equalizer_gain_lut(
    input wire [3:0] code,
    output reg signed [15:0] gain_q14
);
    always @* begin
        case (code)
            4'd0:  gain_q14 = 16'sd9213;  // -5 dB
            4'd1:  gain_q14 = 16'sd10338; // -4 dB
            4'd2:  gain_q14 = 16'sd11599; // -3 dB
            4'd3:  gain_q14 = 16'sd13014; // -2 dB
            4'd4:  gain_q14 = 16'sd14602; // -1 dB
            4'd5:  gain_q14 = 16'sd16384; //  0 dB
            4'd6:  gain_q14 = 16'sd18383; // +1 dB
            4'd7:  gain_q14 = 16'sd20626; // +2 dB
            4'd8:  gain_q14 = 16'sd23143; // +3 dB
            4'd9:  gain_q14 = 16'sd25967; // +4 dB
            4'd10: gain_q14 = 16'sd29135; // +5 dB
            default: gain_q14 = 16'sd16384;
        endcase
    end
endmodule

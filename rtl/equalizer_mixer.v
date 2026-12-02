// Five-band complementary mixer.
// Band and input samples are signed Q1.15; gains are signed Q2.14.
// The five products are summed at Q*.29, then shifted right by 14 to Q1.15.
`timescale 1ns/1ps
module equalizer_mixer(
    input wire signed [15:0] lp1,
    input wire signed [15:0] lp2,
    input wire signed [15:0] lp3,
    input wire signed [15:0] lp4,
    input wire signed [15:0] delayed_input,
    input wire signed [15:0] g1,
    input wire signed [15:0] g2,
    input wire signed [15:0] g3,
    input wire signed [15:0] g4,
    input wire signed [15:0] g5,
    output reg signed [15:0] audio_out
);
    wire signed [16:0] d12 = $signed(g1) - $signed(g2);
    wire signed [16:0] d23 = $signed(g2) - $signed(g3);
    wire signed [16:0] d34 = $signed(g3) - $signed(g4);
    wire signed [16:0] d45 = $signed(g4) - $signed(g5);

    wire signed [32:0] p1 = d12 * lp1;
    wire signed [32:0] p2 = d23 * lp2;
    wire signed [32:0] p3 = d34 * lp3;
    wire signed [32:0] p4 = d45 * lp4;
    wire signed [31:0] p5 = g5 * delayed_input;

    wire signed [35:0] sum =
        {{3{p1[32]}},p1} + {{3{p2[32]}},p2} +
        {{3{p3[32]}},p3} + {{3{p4[32]}},p4} +
        {{4{p5[31]}},p5};

    wire signed [35:0] scaled = sum >>> 14;

    always @* begin
        if (scaled > 32767)
            audio_out = 16'sh7fff;
        else if (scaled < -32768)
            audio_out = 16'sh8000;
        else
            audio_out = scaled[15:0];
    end
endmodule

// Board-independent five-band FPGA equalizer DSP core.
// Four symmetric low-pass prototypes are evaluated in parallel, each with
// one serial MAC. The four engines take 376 clocks per input sample.
// This is comfortably below the 48 kHz sample interval at a 100 MHz clock.
// Board clocking, pin constraints, ADC/DAC or codec interface are intentionally
// outside this module and will be added after the FPGA board is confirmed.
`timescale 1ns/1ps
module five_band_equalizer_core #(
    parameter LP1_FILE = "coefficients/LP1.mem",
    parameter LP2_FILE = "coefficients/LP2.mem",
    parameter LP3_FILE = "coefficients/LP3.mem",
    parameter LP4_FILE = "coefficients/LP4.mem"
)(
    input wire clk,
    input wire rst,
    input wire sample_valid,
    input wire signed [15:0] sample_in,
    output wire sample_ready,
    output reg sample_out_valid,
    output reg signed [15:0] sample_out,
    input wire [3:0] gain_code_1,
    input wire [3:0] gain_code_2,
    input wire [3:0] gain_code_3,
    input wire [3:0] gain_code_4,
    input wire [3:0] gain_code_5
);
    localparam integer MAX_HALF = 376;
    localparam integer LP2_DELAY = 189;
    localparam integer LP3_DELAY = 328;
    localparam integer LP4_DELAY = 357;
    localparam integer INPUT_DELAY = 375;

    reg running;
    wire start_firs = sample_valid && sample_ready;
    assign sample_ready = !running;

    wire b1, b2, b3, b4;
    wire signed [15:0] lp1_now, lp2_now, lp3_now, lp4_now;

    symmetric_fir_serial #(.TAPS(751),.HALF_TAPS(376),.MAX_HALF_TAPS(MAX_HALF),.COEFF_FILE(LP1_FILE)) fir1
      (.clk(clk),.rst(rst),.start(start_firs),.sample_in(sample_in),.busy(),.done(b1),.sample_out(lp1_now));
    symmetric_fir_serial #(.TAPS(373),.HALF_TAPS(187),.MAX_HALF_TAPS(MAX_HALF),.COEFF_FILE(LP2_FILE)) fir2
      (.clk(clk),.rst(rst),.start(start_firs),.sample_in(sample_in),.busy(),.done(b2),.sample_out(lp2_now));
    symmetric_fir_serial #(.TAPS(95),.HALF_TAPS(48),.MAX_HALF_TAPS(MAX_HALF),.COEFF_FILE(LP3_FILE)) fir3
      (.clk(clk),.rst(rst),.start(start_firs),.sample_in(sample_in),.busy(),.done(b3),.sample_out(lp3_now));
    symmetric_fir_serial #(.TAPS(37),.HALF_TAPS(19),.MAX_HALF_TAPS(MAX_HALF),.COEFF_FILE(LP4_FILE)) fir4
      (.clk(clk),.rst(rst),.start(start_firs),.sample_in(sample_in),.busy(),.done(b4),.sample_out(lp4_now));

    reg signed [15:0] lp2_delay_line [0:LP2_DELAY-1];
    reg signed [15:0] lp3_delay_line [0:LP3_DELAY-1];
    reg signed [15:0] lp4_delay_line [0:LP4_DELAY-1];
    reg signed [15:0] input_delay_line [0:INPUT_DELAY-1];
    reg signed [15:0] lp2_aligned, lp3_aligned, lp4_aligned, input_aligned;
    integer i;

    wire signed [15:0] g1,g2,g3,g4,g5;
    equalizer_gain_lut gl1(.code(gain_code_1),.gain_q14(g1));
    equalizer_gain_lut gl2(.code(gain_code_2),.gain_q14(g2));
    equalizer_gain_lut gl3(.code(gain_code_3),.gain_q14(g3));
    equalizer_gain_lut gl4(.code(gain_code_4),.gain_q14(g4));
    equalizer_gain_lut gl5(.code(gain_code_5),.gain_q14(g5));

    wire signed [15:0] mixed;
    equalizer_mixer mixer(
        .lp1(lp1_now),.lp2(lp2_aligned),.lp3(lp3_aligned),.lp4(lp4_aligned),
        .delayed_input(input_aligned),.g1(g1),.g2(g2),.g3(g3),.g4(g4),.g5(g5),
        .audio_out(mixed)
    );

    always @(posedge clk) begin
        if (rst) begin
            running <= 1'b0;
            sample_out_valid <= 1'b0;
            sample_out <= 0;
            lp2_aligned <= 0;
            lp3_aligned <= 0;
            lp4_aligned <= 0;
            input_aligned <= 0;
            for (i=0;i<LP2_DELAY;i=i+1) lp2_delay_line[i] <= 0;
            for (i=0;i<LP3_DELAY;i=i+1) lp3_delay_line[i] <= 0;
            for (i=0;i<LP4_DELAY;i=i+1) lp4_delay_line[i] <= 0;
            for (i=0;i<INPUT_DELAY;i=i+1) input_delay_line[i] <= 0;
        end else begin
            sample_out_valid <= 1'b0;
            if (start_firs)
                running <= 1'b1;

            if (running && b1 && b2 && b3 && b4) begin
                for (i=LP2_DELAY-1;i>0;i=i-1) lp2_delay_line[i] <= lp2_delay_line[i-1];
                lp2_delay_line[0] <= lp2_now;
                lp2_aligned <= lp2_delay_line[LP2_DELAY-1];

                for (i=LP3_DELAY-1;i>0;i=i-1) lp3_delay_line[i] <= lp3_delay_line[i-1];
                lp3_delay_line[0] <= lp3_now;
                lp3_aligned <= lp3_delay_line[LP3_DELAY-1];

                for (i=LP4_DELAY-1;i>0;i=i-1) lp4_delay_line[i] <= lp4_delay_line[i-1];
                lp4_delay_line[0] <= lp4_now;
                lp4_aligned <= lp4_delay_line[LP4_DELAY-1];

                for (i=INPUT_DELAY-1;i>0;i=i-1) input_delay_line[i] <= input_delay_line[i-1];
                input_delay_line[0] <= sample_in;
                input_aligned <= input_delay_line[INPUT_DELAY-1];

                // Mixer sees the previous aligned delay-line outputs. This is
                // intentional nonblocking behavior; the corresponding LP1
                // output is delayed by 375 samples as well.
                sample_out <= mixed;
                sample_out_valid <= 1'b1;
                running <= 1'b0;
            end
        end
    end
endmodule

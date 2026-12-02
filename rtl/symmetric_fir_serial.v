// Symmetric FIR using one multiply-accumulate operation per clock.
// Coefficients are the first (TAPS+1)/2 values of an odd-length symmetric FIR.
// Input/output samples: signed Q1.15. Coefficients: signed Q1.15.
// The engine deliberately runs MAX_HALF_TAPS cycles for every prototype so
// all four instances finish together. Set MAX_HALF_TAPS=376 for this design.
`timescale 1ns/1ps
module symmetric_fir_serial #(
    parameter integer TAPS = 751,
    parameter integer HALF_TAPS = 376,
    parameter integer MAX_HALF_TAPS = 376,
    parameter COEFF_FILE = "coefficients/LP1.mem"
)(
    input wire clk,
    input wire rst,
    input wire start,
    input wire signed [15:0] sample_in,
    output reg busy,
    output reg done,
    output reg signed [15:0] sample_out
);
    reg signed [15:0] history [0:TAPS-1];
    reg signed [15:0] coeff_mem [0:HALF_TAPS-1];
    reg [8:0] index;
    reg signed [47:0] accumulator;
    integer n;

    wire signed [16:0] pair_sum =
        (index >= HALF_TAPS) ? 17'sd0 :
        ((index == (TAPS/2)) ?
        {{1{history[index][15]}},history[index]} :
        ($signed(history[index]) + $signed(history[TAPS-1-index])));
    wire signed [32:0] product = pair_sum * coeff_mem[index < HALF_TAPS ? index : 0];
    wire signed [47:0] product_ext = {{15{product[32]}},product};
    wire signed [47:0] accum_next = accumulator + product_ext;
    wire signed [47:0] accum_final =
        (index < HALF_TAPS) ? accum_next : accumulator;
    wire signed [32:0] scaled = accum_final >>> 15;

    initial begin
        $readmemh(COEFF_FILE, coeff_mem);
    end

    always @(posedge clk) begin
        if (rst) begin
            busy <= 1'b0;
            done <= 1'b0;
            index <= 0;
            accumulator <= 0;
            sample_out <= 0;
            for (n=0; n<TAPS; n=n+1)
                history[n] <= 0;
        end else begin
            done <= 1'b0;
            if (start && !busy) begin
                for (n=TAPS-1; n>0; n=n-1)
                    history[n] <= history[n-1];
                history[0] <= sample_in;
                accumulator <= 0;
                index <= 0;
                busy <= 1'b1;
            end else if (busy) begin
                if (index < HALF_TAPS)
                    accumulator <= accum_next;

                if (index == MAX_HALF_TAPS-1) begin
                    busy <= 1'b0;
                    done <= 1'b1;
                    if (scaled > 32767)
                        sample_out <= 16'sh7fff;
                    else if (scaled < -32768)
                        sample_out <= 16'sh8000;
                    else
                        sample_out <= scaled[15:0];
                end else begin
                    index <= index + 1'b1;
                end
            end
        end
    end

    initial begin
        if ((TAPS % 2) != 1) $error("TAPS must be odd");
        if (HALF_TAPS != ((TAPS+1)/2)) $error("HALF_TAPS must equal (TAPS+1)/2");
        if (MAX_HALF_TAPS < HALF_TAPS) $error("MAX_HALF_TAPS is too small");
    end
endmodule

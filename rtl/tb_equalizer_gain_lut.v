`timescale 1ns/1ps
module tb_equalizer_gain_lut;
    reg [3:0] code;
    wire signed [15:0] gain_q14;
    integer errors;
    equalizer_gain_lut dut(.code(code),.gain_q14(gain_q14));
    initial begin
        errors=0;
        code=0; #10; if(gain_q14!==16'sd9213) errors=errors+1;
        code=5; #10; if(gain_q14!==16'sd16384) errors=errors+1;
        code=10; #10; if(gain_q14!==16'sd29135) errors=errors+1;
        code=15; #10; if(gain_q14!==16'sd16384) errors=errors+1;
        if(errors==0) $display("PASS: gain LUT tests");
        else $display("FAIL: %0d gain LUT errors",errors);
        $finish;
    end
endmodule

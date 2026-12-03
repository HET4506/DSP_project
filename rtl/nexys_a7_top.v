`timescale 1ns/1ps
module nexys_a7_top #(
 parameter integer UART_CLKS_PER_BIT=50,
 parameter LP1_FILE="coefficients/LP1.mem",
 parameter LP2_FILE="coefficients/LP2.mem",
 parameter LP3_FILE="coefficients/LP3.mem",
 parameter LP4_FILE="coefficients/LP4.mem"
)(
 input wire CLK100MHZ,
 input wire CPU_RESETN,
 input wire BTNC,
 input wire [3:0] SW,
 input wire UART_RXD_IN,
 output wire AUD_PWM,
 output wire AUD_SD,
 output wire [5:0] LED
);
 wire rst=(!CPU_RESETN)||BTNC;

 wire [7:0] uart_byte;
 wire uart_valid;
 uart_rx #(.CLKS_PER_BIT(UART_CLKS_PER_BIT)) u_uart(
  .clk(CLK100MHZ),.rst(rst),.rx(UART_RXD_IN),.data(uart_byte),.valid(uart_valid));

 wire fifo_wr,fifo_full,fifo_empty,fifo_rd;
 wire signed [15:0] fifo_din,fifo_dout;
 wire [3:0] g0,g1,g2,g3,g4;
 wire parser_error,packet_seen;
 uart_packet_parser u_parser(
  .clk(CLK100MHZ),.rst(rst),.rx_data(uart_byte),.rx_valid(uart_valid),
  .sample_wr(fifo_wr),.sample_data(fifo_din),.fifo_full(fifo_full),
  .gain0(g0),.gain1(g1),.gain2(g2),.gain3(g3),.gain4(g4),
  .packet_error(parser_error),.packet_seen(packet_seen));

 wire [11:0] fifo_level;
 audio_sample_fifo #(.ADDR_WIDTH(11)) u_fifo(
  .clk(CLK100MHZ),.rst(rst),.wr_en(fifo_wr),.din(fifo_din),
  .rd_en(fifo_rd),.dout(fifo_dout),.full(fifo_full),.empty(fifo_empty),
  .level(fifo_level));

 wire core_ready,core_out_valid,sample_valid,underflow;
 // SW3 selects the internal test tone, so the UART FIFO scheduler is paused.
 sample_rate_scheduler u_sched(
  .clk(CLK100MHZ),.rst(rst),.enable(SW[0] && !SW[3]),
  .fifo_empty(fifo_empty),.core_ready(core_ready),
  .sample_valid(sample_valid),.fifo_rd(fifo_rd),.underflow(underflow));

 wire [3:0] cg0=SW[2]?4'd5:g0;
 wire [3:0] cg1=SW[2]?4'd5:g1;
 wire [3:0] cg2=SW[2]?4'd5:g2;
 wire [3:0] cg3=SW[2]?4'd5:g3;
 wire [3:0] cg4=SW[2]?4'd5:g4;
 wire signed [15:0] core_out;
 five_band_equalizer_core #(
  .LP1_FILE(LP1_FILE),.LP2_FILE(LP2_FILE),.LP3_FILE(LP3_FILE),.LP4_FILE(LP4_FILE)
 ) u_eq(
  .clk(CLK100MHZ),.rst(rst),.sample_valid(sample_valid),.sample_in(fifo_dout),
  .sample_ready(core_ready),.sample_out_valid(core_out_valid),.sample_out(core_out),
  .gain_code_1(cg0),.gain_code_2(cg1),.gain_code_3(cg2),.gain_code_4(cg3),.gain_code_5(cg4));

 wire signed [15:0] tone_sample;
 wire tone_update;
 test_tone_440 u_test_tone(
  .clk(CLK100MHZ),.rst(rst),.enable(SW[0] && SW[3]),
  .sample_q15(tone_sample),.sample_update(tone_update));

 wire signed [15:0] audio_sample = SW[3] ? tone_sample : core_out;
 wire audio_update = SW[3] ? tone_update : core_out_valid;

 nexys_audio_pdm u_audio(
  .clk(CLK100MHZ),.rst(rst),.sample_q15(audio_sample),
  .sample_update(audio_update),.mute(SW[1] || !SW[0]),.aud_pwm(AUD_PWM));

 // The Nexys A7 audio amplifier/shutdown path is active-high enabled.
 assign AUD_SD = 1'b1;

 assign LED[0]=uart_valid;
 assign LED[1]=underflow;
 assign LED[2]=!core_ready;
 assign LED[3]=SW[0] && !SW[1];
 assign LED[4]=fifo_level[11];
 assign LED[5]=parser_error;
endmodule

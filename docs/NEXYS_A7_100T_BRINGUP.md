# Nexys A7-100T bring-up (initial integration)

## Hardware
- Part: xc7a100tcsg324-1
- 100 MHz clock: E3
- UART host-to-FPGA RX: C4 (Digilent master XDC signal UART_TXD_IN)
- Reset: CPU_RESETN C12 (active-low) and BTNC N17 (active-high)
- SW0 J15: stream enable
- SW1 L16: mute
- SW2 M13: bypass (forces all five gain codes to 0 dB code 5)
- SW3 R15: reserved
- AUD_PWM A11: open-drain PDM audio output to onboard J8 reconstruction filter
- LEDs 0..5: UART byte valid, sticky underflow, DSP busy, stream enabled/unmuted, FIFO high bit, sticky parser error

## UART protocol v1
UART 8N1, default 2,000,000 baud, 100 MHz clock (50 clocks/bit).
Packet format:
- Audio: A5 5A 01 followed by exactly 512 bytes: 256 signed little-endian Q1.15 samples.
- Gains: A5 5A 02 followed by five one-byte codes: 0..10 correspond to -5..+5 dB.
No CRC/sequence/ACK in v1. Parser error and FIFO underflow indicators are diagnostic only. Add CRC, sequence validation and flow control before claiming robust streaming.

## Sample rate
A phase accumulator creates a 48 kHz average sample cadence from 100 MHz. The current simple FIFO uses combinational read and is intended for initial bring-up; inspect inferred memory resources and timing. The DSP core has four parallel serial symmetric FIR engines and needs 376 clocks per input sample.

## Audio output
The Nexys A7 mono audio jack J8 is fed by its on-board fourth-order reconstruction filter. AUD_PWM (A11) is open-drain: FPGA drives low for a zero and high impedance for a one. The module uses a first-order 1-bit PDM modulator. This is a bring-up audio path, not yet measured for noise/distortion. AUD_SD is not driven as an audio shutdown pin in this design; do not assign it without checking the board schematic.

## Switches
SW0 enable stream; SW1 mute; SW2 force flat gains; SW3 reserved. Gains are controlled by UART packet/web UI.

## Coefficients
Run matlab/final_filter_design.m. Copy ONLY coefficients/LP1.mem, LP2.mem, LP3.mem, LP4.mem into repository coefficients/. Word counts 376, 187, 48, 19. Do not use *_FULL.mem.

## Host
Install pyserial: python -m pip install pyserial numpy
Find port: ls /dev/cu.*
Stream: python host/serial_stream.py audio_48k_mono_q15.pcm --port /dev/cu.usbserial-XXXX --baud 2000000

## Known limitations before hardware validation
- This is an initial board integration; not simulated or synthesized in this commit.
- UART parser has no CRC, sequence checking, ACK, or backpressure. Keep the sender paced; long-term reliable streaming needs flow control or a robust FIFO/packet status protocol.
- Gain packets are parsed, but host CLI currently streams audio only; webpage/backend serial integration remains to be connected.
- Test tone and SW3 behavior are reserved, not implemented.
- Existing DSP core must be bit-accurately verified with the generated coefficients before relying on output.
- Verify UART baud support on the specific FTDI driver and board; start at a lower baud (e.g. 921600) if 2 Mbps is unreliable, updating UART_CLKS_PER_BIT and host baud together.

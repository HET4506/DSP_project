# Five-Band FPGA Audio Equalizer — Filter Design

This repository begins with the MATLAB filter-design/verification flow and a concise LaTeX design report for the five-band complementary FIR audio equalizer.

## Final architecture
- Sampling rate: 48 kHz (Nyquist 24 kHz)
- Nominal EQ centres: 100 Hz, 400 Hz, 1 kHz, 4 kHz, 10 kHz
- Four cumulative Kaiser-windowed low-pass prototypes
- Stopband target: 50 dB; Kaiser beta: 4.5335
- Orders/taps: LP1 750/751, LP2 372/373, LP3 94/95, LP4 36/37
- Common effective delay: 375 samples = 7.8125 ms
- Coefficient format: signed 16-bit Q1.15

The five complementary bands are `H1=L1`, `H2=L2-L1`, `H3=L3-L2`, `H4=L4-L3`, and `H5=z^-375-L4`. Their sum is `z^-375` when delay alignment is respected.

## Run MATLAB
Requires MATLAB Signal Processing Toolbox. From the repository root:

```matlab
run('matlab/final_filter_design.m')
```

The script creates `coefficients/` and `results/` outputs. It exports full and symmetric-half `.mem` files, full-vector `.coe` files, coefficient CSVs, MAT data, magnitude/phase plots, complementary-band plots, and a response-results CSV.

**Important:** alignment delays are implemented as output delay pipelines. Do not append zero-valued FIR coefficients. `.mem` samples are signed 16-bit two's-complement hexadecimal words.

## Report
Source: `report/five_band_equalizer_filter_design.tex`  
Compiled PDF: `report/five_band_equalizer_filter_design.pdf`

## Validation status
The report includes the previously obtained MATLAB floating-point response measurements. The script remeasures responses after Q1.15 quantisation when run. MATLAB execution and bit-accurate RTL/hardware validation remain outstanding; the repository does not claim those stages have passed.

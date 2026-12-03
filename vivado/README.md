# Vivado project setup — Nexys A7-100T

1. Generate coefficients with MATLAB (`run('matlab/final_filter_design.m')`).
2. Copy only `LP1.mem`, `LP2.mem`, `LP3.mem`, `LP4.mem` into repository `coefficients/`.
3. Open Vivado Tcl Console at repository root and source `vivado/create_project.tcl`.
4. Confirm project part is `xc7a100tcsg324-1` and top is `nexys_a7_top`.
5. Run RTL elaboration/simulation first, then synthesis and implementation. Inspect all critical warnings, DRC and timing reports. Do not program until these pass.
6. Generate bitstream and use Hardware Manager to program the Nexys A7-100T over its PROG USB connector.

The Tcl script requires the four coefficient files to exist. It does not generate coefficients itself. The project is an initial integration snapshot; it has not yet been run in Vivado or validated on hardware.

## Source files
The project Tcl adds all RTL under `rtl/`, `constraints/nexys_a7_100t.xdc`, and the four memory initialization files. The top-level module is `nexys_a7_top`.

## Host sender
Install dependencies from `host/requirements.txt`, find the USB serial port (macOS: `ls /dev/cu.*`), then run `python host/serial_stream.py <raw-q15-pcm> --port <serial-port> --baud 2000000`.

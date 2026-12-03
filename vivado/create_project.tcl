# Run from repository root in Vivado Tcl Console:
# source vivado/create_project.tcl
set repo_root [file normalize [file join [file dirname [info script]] ..]]
set project_dir [file join $repo_root vivado nexys_a7_100t_eq]
create_project -force nexys_a7_100t_eq $project_dir -part xc7a100tcsg324-1
set_property board_part digilentinc.com:nexys-a7-100t:part0:1.2 [current_project]
set rtl_files [list \
 [file join $repo_root rtl uart_rx.v] \
 [file join $repo_root rtl audio_sample_fifo.v] \
 [file join $repo_root rtl uart_packet_parser.v] \
 [file join $repo_root rtl sample_rate_scheduler.v] \
 [file join $repo_root rtl nexys_audio_pdm.v] \
 [file join $repo_root rtl symmetric_fir_serial.v] \
 [file join $repo_root rtl equalizer_gain_lut.v] \
 [file join $repo_root rtl equalizer_mixer.v] \
 [file join $repo_root rtl five_band_equalizer_core.v] \
 [file join $repo_root rtl nexys_a7_top.v]]
add_files -norecurse $rtl_files
add_files -fileset constrs_1 -norecurse [file join $repo_root constraints nexys_a7_100t.xdc]
set mem_files [list [file join $repo_root coefficients LP1.mem] [file join $repo_root coefficients LP2.mem] [file join $repo_root coefficients LP3.mem] [file join $repo_root coefficients LP4.mem]]
foreach f $mem_files { if {![file exists $f]} { error "Missing coefficient file: $f. Run MATLAB filter design and add the four half-coefficient files." } }
add_files -norecurse $mem_files
set_property top nexys_a7_top [current_fileset]
set_property top_auto_set 0 [current_fileset]
update_compile_order -fileset sources_1
update_compile_order -fileset constrs_1
puts "Project created. Verify board_part is installed; run RTL elaboration, simulation, synthesis and implementation before programming."

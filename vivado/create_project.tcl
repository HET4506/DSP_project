set repo_root [file normalize [file join [file dirname [info script]] ..]]
set project_dir [file join $repo_root vivado nexys_a7_100t_eq]
create_project -force nexys_a7_100t_eq $project_dir -part xc7a100tcsg324-1
set rtl_files [list \
 [file join $repo_root rtl uart_rx.v] [file join $repo_root rtl audio_sample_fifo.v] \
 [file join $repo_root rtl uart_packet_parser.v] [file join $repo_root rtl sample_rate_scheduler.v] \
 [file join $repo_root rtl nexys_audio_pdm.v] [file join $repo_root rtl symmetric_fir_serial.v] \
 [file join $repo_root rtl equalizer_gain_lut.v] [file join $repo_root rtl equalizer_mixer.v] \
 [file join $repo_root rtl five_band_equalizer_core.v] [file join $repo_root rtl nexys_a7_top.v]]
add_files -norecurse $rtl_files
add_files -fileset constrs_1 -norecurse [file join $repo_root constraints nexys_a7_100t.xdc]
set mem_files [list [file join $repo_root coefficients LP1.mem] [file join $repo_root coefficients LP2.mem] [file join $repo_root coefficients LP3.mem] [file join $repo_root coefficients LP4.mem]]
foreach f $mem_files { if {![file exists $f]} { error "Missing coefficient file: $f. Generate and copy LP1.mem..LP4.mem into coefficients/." } }
add_files -norecurse $mem_files
set_property file_type {Memory Initialization Files} [get_files *.mem]
set_property top nexys_a7_top [current_fileset]
set gen [format {LP1_FILE="%s" LP2_FILE="%s" LP3_FILE="%s" LP4_FILE="%s"} [lindex $mem_files 0] [lindex $mem_files 1] [lindex $mem_files 2] [lindex $mem_files 3]]
set_property generic $gen [current_fileset]
update_compile_order -fileset sources_1
update_compile_order -fileset constrs_1
puts "Created Nexys A7-100T project for xc7a100tcsg324-1. Run simulation, synthesis and implementation; inspect DRC/timing before programming."

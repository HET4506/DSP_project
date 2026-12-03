# Source after opening the project created by create_project.tcl
launch_runs synth_1 -jobs 4
wait_on_run synth_1
if {[get_property STATUS [get_runs synth_1]] ne " synth_design Complete!"} { puts "Synthesis did not complete successfully; inspect run log."; return }
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
puts "Implementation run finished. Inspect timing summary and DRC before programming."

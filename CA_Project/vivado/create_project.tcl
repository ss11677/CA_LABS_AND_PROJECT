# Run once from Vivado: Tools -> Run Tcl Script -> this file.
# Creates vivado/CA_Project/CA_Project.xpr that uses the files in ../src directly (no copies).

set here [file dirname [file normalize [info script]]]
set src  [file normalize [file join $here .. src]]

create_project CA_Project [file join $here CA_Project] -part xc7a35tcpg236-1
set_property target_language Verilog [current_project]

set tbs {TopLevelProcessor_tb.v countdown_tb.v task2a_tb.v PCUpdate_tb.v}

set design {}
foreach f [glob -directory $src *.v] {
    if {[lsearch -exact $tbs [file tail $f]] < 0} { lappend design $f }
}
add_files -norecurse -fileset sources_1 $design
add_files -norecurse -fileset sources_1 [list [file join $src program.mem] [file join $src task2a.mem] [file join $src test.mem]]
add_files -norecurse -fileset constrs_1 [file join $src TopLevelProcessor.xdc]

set sims {}
foreach t $tbs { lappend sims [file join $src $t] }
add_files -norecurse -fileset sim_1 $sims

set_property top TopLevelProcessor_fpga [get_filesets sources_1]
set_property top task2a_tb [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

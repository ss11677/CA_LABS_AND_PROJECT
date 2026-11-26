# Lab 8 - build the Vivado project from the sources in CA_LAB8/src
#
# In Vivado:  Tools > Run Tcl Script...   and pick this file
# or type in the Tcl console:
#     source {D:/semester 3/CA_LAB/lab08-Git_HussainShah/create_project.tcl}
#
# Creates project_1 next to this script, adds every source, sets the top
# modules and opens it. Re-running it deletes and rebuilds the project, so
# close project_1 first if it is open.

set script_dir [file normalize [file dirname [info script]]]
set src_dir    [file join $script_dir CA_LAB8 src]
set proj_dir   [file join $script_dir project_1]

# Basys 3
set part_name xc7a35tcpg236-1

if {[file exists $proj_dir]} {
    file delete -force $proj_dir
}

create_project project_1 $proj_dir -part $part_name

add_files -norecurse [list \
    [file join $src_dir DataMemory.v] \
    [file join $src_dir AddressDecoder.v] \
    [file join $src_dir addressDecoderTop.v] \
    [file join $src_dir top_mem_fsm.v] \
    [file join $src_dir switches.v] \
    [file join $src_dir leds.v] \
    [file join $src_dir debouncer.v] ]

add_files -fileset sim_1 -norecurse [list \
    [file join $src_dir MemorySystem_tb.v] \
    [file join $src_dir MemFSM_tb.v] ]

# the path is wrapped in a list: an unbraced path would be split at the
# space in "semester 3" and the constraints would silently fail to load
add_files -fileset constrs_1 -norecurse [list \
    [file join $src_dir top_mem_fsm.xdc] ]

set_property top top_mem_fsm      [get_filesets sources_1]
set_property top MemorySystem_tb  [get_filesets sim_1]

update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

puts ""
puts "Lab 8 project created at $proj_dir"
puts "  synthesis top : top_mem_fsm"
puts "  simulation top: MemorySystem_tb"
puts ""
puts "To run the other testbench, set the simulation top to MemFSM_tb:"
puts "  set_property top MemFSM_tb \[get_filesets sim_1\]"
puts ""

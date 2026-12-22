
# MAC Accelerator - Clock Tree Synthesis

set platform /OpenROAD-flow-scripts/flow/platforms/sky130hd

# Load technology library
read_liberty sky130.lib

# Restore detailed placement
read_db results/detailed_placement/mac_dp.odb

# Restore 50 MHz constraints
read_sdc constraints/constraint.sdc

# Load interconnect RC information
source $platform/setRC.tcl

set_wire_rc -signal -layer met2
set_wire_rc -clock -layer met3

puts "========== PRE-CTS PARASITICS =========="

estimate_parasitics -placement

puts "========== CLOCK TREE SYNTHESIS =========="

clock_tree_synthesis \
    -root_buf sky130_fd_sc_hd__clkbuf_8 \
    -buf_list {sky130_fd_sc_hd__clkbuf_2 sky130_fd_sc_hd__clkbuf_4 sky130_fd_sc_hd__clkbuf_8}

puts "========== CLOCK TREE REPORT =========="

report_cts

puts "========== CONNECTING POWER =========="

global_connect

puts "========== LEGALIZING CLOCK BUFFERS =========="

detailed_placement

set violations [check_placement -verbose]

if {$violations ne "" && $violations != 0} {
    error "Post-CTS placement legality failed"
}

puts "========== SAVING CTS DATABASE =========="

write_def results/cts/mac_cts.def

write_db results/cts/mac_cts.odb

puts "========== PROPAGATING CLOCK =========="

set_propagated_clock [all_clocks]

estimate_parasitics -placement

puts "========== CLOCK SKEW =========="

report_clock_skew

puts "========== POST CTS SETUP =========="

report_checks \
    -path_delay max \
    -format full_clock_expanded \
    -digits 4

puts "========== POST CTS HOLD =========="

report_checks \
    -path_delay min \
    -format full_clock_expanded \
    -digits 4

puts "========== WORST SETUP SLACK =========="

report_worst_slack -max

puts "========== WORST HOLD SLACK =========="

report_worst_slack -min

puts "========== SETUP TNS =========="

report_tns -max

puts "========== HOLD TNS =========="

report_tns -min

puts "========== DESIGN AREA =========="

report_design_area

puts "========== CTS COMPLETE =========="

exit

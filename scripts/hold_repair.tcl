
# MAC Accelerator - Post CTS Hold Repair

set platform /OpenROAD-flow-scripts/flow/platforms/sky130hd

read_liberty sky130.lib

read_db results/cts/mac_cts.odb

read_sdc constraints/constraint.sdc

source $platform/setRC.tcl

set_wire_rc -signal -layer met2
set_wire_rc -clock -layer met3

set_propagated_clock [all_clocks]

estimate_parasitics -placement

puts "========== BEFORE REPAIR =========="

report_worst_slack -max
report_worst_slack -min

report_tns -max
report_tns -min

report_design_area

puts "========== REPAIRING HOLD =========="

repair_timing -hold -hold_margin 0.03

puts "========== POWER CONNECTIONS =========="

global_connect

puts "========== LEGALIZING NEW BUFFERS =========="

detailed_placement

set violations [check_placement -verbose]

if {$violations ne "" && $violations != 0} {
    error "Placement legality failed after hold repair"
}

puts "========== RE-ESTIMATING PARASITICS =========="

estimate_parasitics -placement

puts "========== POST REPAIR SETUP =========="

report_checks \
    -path_delay max \
    -format full_clock_expanded \
    -digits 4

puts "========== POST REPAIR HOLD =========="

report_checks \
    -path_delay min \
    -format full_clock_expanded \
    -digits 4

puts "========== AFTER REPAIR =========="

report_worst_slack -max
report_worst_slack -min

report_tns -max
report_tns -min

report_clock_skew

report_design_area

puts "========== SAVING REPAIRED DESIGN =========="

write_def results/hold_repair/mac_repaired.def

write_db results/hold_repair/mac_repaired.odb

write_verilog results/hold_repair/mac_repaired.v

puts "========== HOLD REPAIR RUN COMPLETE =========="

exit

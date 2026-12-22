
set platform /OpenROAD-flow-scripts/flow/platforms/sky130hd

read_liberty sky130.lib

read_db results/cts/mac_cts.odb

read_sdc constraints/constraint.sdc

source $platform/setRC.tcl

set_wire_rc -signal -layer met2
set_wire_rc -clock -layer met3

set_propagated_clock [all_clocks]

estimate_parasitics -placement

puts "========== HOLD VIOLATIONS =========="

report_checks \
    -path_delay min \
    -group_path_count 200 \
    -endpoint_path_count 1 \
    -slack_max 0 \
    -format full_clock_expanded \
    -digits 4

puts "========== HOLD SUMMARY =========="

report_worst_slack -min

report_tns -min

exit

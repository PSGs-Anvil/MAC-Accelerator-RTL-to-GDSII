
# MAC Accelerator - Post Route STA

read_liberty sky130.lib

read_db results/detailed_routing/mac_route.odb

read_sdc constraints/constraint.sdc

set_propagated_clock [all_clocks]

puts "========== READING EXTRACTED SPEF =========="

read_spef results/extraction/mac.spef

puts "========== CONSTRAINT CHECK =========="

check_setup

puts "========== POST ROUTE SETUP =========="

report_checks \
    -path_delay max \
    -format full_clock_expanded \
    -fields {slew cap fanout input_pins} \
    -digits 4

puts "========== POST ROUTE HOLD =========="

report_checks \
    -path_delay min \
    -format full_clock_expanded \
    -fields {slew cap fanout input_pins} \
    -digits 4

puts "========== WORST SETUP SLACK =========="

report_worst_slack -max

puts "========== WORST HOLD SLACK =========="

report_worst_slack -min

puts "========== SETUP TNS =========="

report_tns -max

puts "========== HOLD TNS =========="

report_tns -min

puts "========== CLOCK SKEW =========="

report_clock_skew

puts "========== DESIGN AREA =========="

report_design_area

puts "========== POST ROUTE STA COMPLETE =========="

exit

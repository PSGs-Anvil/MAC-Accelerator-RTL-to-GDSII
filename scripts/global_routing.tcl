
# MAC Accelerator - Global Routing

set platform /OpenROAD-flow-scripts/flow/platforms/sky130hd

# Load timing library
read_liberty sky130.lib

# Restore timing-repaired implementation
read_db results/hold_repair/mac_repaired.odb

# Restore timing constraints
read_sdc constraints/constraint.sdc

# Load interconnect characteristics
source $platform/setRC.tcl

# Restore propagated clock timing
set_propagated_clock [all_clocks]

# Restore power connections
global_connect

puts "========== ROUTING CONFIGURATION =========="

# SKY130 HD platform routing settings
set ::env(MIN_ROUTING_LAYER) met1
set ::env(MIN_CLK_ROUTING_LAYER) met3
set ::env(MAX_ROUTING_LAYER) met5

# Load platform-specific routing configuration
source $platform/fastroute.tcl

puts "========== GLOBAL ROUTING =========="

global_route \
    -guide_file results/global_routing/mac.guide \
    -congestion_iterations 50 \
    -congestion_report_file reports/global_routing/congestion.rpt \
    -verbose

puts "========== SAVING GLOBAL ROUTING =========="

write_db results/global_routing/mac_grt.odb

write_def results/global_routing/mac_grt.def

puts "========== ROUTING WIRELENGTH =========="

report_wire_length -global_route -summary

puts "========== ESTIMATING ROUTED PARASITICS =========="

estimate_parasitics -global_routing

puts "========== POST GLOBAL ROUTING SETUP =========="

report_checks \
    -path_delay max \
    -format full_clock_expanded \
    -digits 4

puts "========== POST GLOBAL ROUTING HOLD =========="

report_checks \
    -path_delay min \
    -format full_clock_expanded \
    -digits 4

puts "========== SETUP SLACK =========="

report_worst_slack -max

puts "========== HOLD SLACK =========="

report_worst_slack -min

puts "========== SETUP TNS =========="

report_tns -max

puts "========== HOLD TNS =========="

report_tns -min

puts "========== CLOCK SKEW =========="

report_clock_skew

puts "========== DESIGN AREA =========="

report_design_area

puts "========== GLOBAL ROUTING COMPLETE =========="

exit

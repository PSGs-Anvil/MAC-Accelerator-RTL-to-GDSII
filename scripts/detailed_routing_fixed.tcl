
# MAC Accelerator - Detailed Routing

set platform /OpenROAD-flow-scripts/flow/platforms/sky130hd

# Load timing library
read_liberty sky130.lib

# Restore global routing database
read_db results/global_routing/mac_grt.odb

# Restore timing constraints
read_sdc constraints/constraint.sdc

# Load interconnect characteristics
source $platform/setRC.tcl

# Restore propagated clock model
set_propagated_clock [all_clocks]

# Restore power connectivity
global_connect
source scripts/cleanup_zero_net.tcl

# Restore routing layer configuration
set ::env(MIN_ROUTING_LAYER) met1
set ::env(MIN_CLK_ROUTING_LAYER) met3
set ::env(MAX_ROUTING_LAYER) met5

source $platform/fastroute.tcl

puts "========== DETAILED ROUTING =========="

detailed_route \
    -output_drc reports/detailed_routing/drc.rpt \
    -verbose 1

puts "========== SAVING ROUTED DESIGN =========="

write_db results/detailed_routing/mac_route.odb

write_def results/detailed_routing/mac_route.def

write_verilog results/detailed_routing/mac_route.v

puts "========== WIRELENGTH REPORT =========="

report_wire_length -detailed_route -summary

puts "========== DESIGN AREA =========="

report_design_area

puts "========== PLACEMENT CHECK =========="

check_placement -verbose

puts "========== DETAILED ROUTING RUN COMPLETE =========="

exit


# MAC Accelerator - Detailed Placement

set platform /OpenROAD-flow-scripts/flow/platforms/sky130hd

# Load timing library
read_liberty sky130.lib

# Restore global placement
read_db results/global_placement/mac_gp.odb

# Restore timing constraints
read_sdc constraints/constraint.sdc

# Load RC parameters
source $platform/setRC.tcl

set_wire_rc -signal -layer met2
set_wire_rc -clock -layer met3

puts "========== DETAILED PLACEMENT =========="

# Legalize standard-cell locations
detailed_placement

puts "========== CHECKING PLACEMENT =========="

# Verify placement legality
set violations [check_placement -verbose]
puts "CHECK_RETURN=<$violations>"

if {$violations != 0} {
    error "Placement legality check failed"
}

puts "PLACEMENT LEGALITY PASSED"

puts "========== SAVING DESIGN =========="

write_def results/detailed_placement/mac_dp.def

write_db results/detailed_placement/mac_dp.odb

puts "========== DESIGN AREA =========="

report_design_area

puts "========== PARASITIC ESTIMATION =========="

estimate_parasitics -placement

puts "========== SETUP TIMING =========="

report_checks \
    -path_delay max \
    -format full_clock_expanded \
    -digits 4

puts "========== HOLD TIMING =========="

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

puts "========== DETAILED PLACEMENT COMPLETE =========="

exit


# MAC Accelerator - Global Placement

set platform /OpenROAD-flow-scripts/flow/platforms/sky130hd

# Load timing library
read_liberty sky130.lib

# Restore design after PDN generation
read_db results/pdn/mac_pdn.odb

# Restore the 50 MHz constraints
read_sdc constraints/constraint.sdc

puts "========== LOADING RC PARAMETERS =========="

source $platform/setRC.tcl

# Select representative signal and clock layers
set_wire_rc -signal -layer met2
set_wire_rc -clock -layer met3

puts "========== GLOBAL PLACEMENT =========="

global_placement \
    -density 0.55 \
    -overflow 0.10

puts "========== SAVING GLOBAL PLACEMENT =========="

write_def results/global_placement/mac_gp.def

write_db results/global_placement/mac_gp.odb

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

puts "========== GLOBAL PLACEMENT COMPLETE =========="

exit

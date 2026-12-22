# Read SKY130 timing library

read_liberty sky130.lib

# Read technology-mapped netlist

read_verilog reports/mac_sky130.v

# Link the top-level module

link_design mac

# Apply timing constraints

read_sdc constraints/constraint.sdc

# Check timing constraints

puts "========== CONSTRAINT CHECK =========="

check_setup

# Report setup timing

puts "========== SETUP TIMING =========="

report_checks -path_delay max \
              -format full_clock_expanded \
              -digits 4

# Report hold timing

puts "========== HOLD TIMING =========="

report_checks -path_delay min \
              -format full_clock_expanded \
              -digits 4

# Report worst slack

puts "========== WORST SETUP SLACK =========="

report_worst_slack -max

puts "========== WORST HOLD SLACK =========="

report_worst_slack -min

# Total negative slack

puts "========== TOTAL NEGATIVE SLACK =========="

report_tns

exit

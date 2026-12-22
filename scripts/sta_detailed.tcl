# SKY130 HD library directory
set lef_dir /OpenROAD-flow-scripts/flow/platforms/sky130hd/lef

# Read technology and standard cell LEF
read_lef $lef_dir/sky130_fd_sc_hd.tlef
read_lef $lef_dir/sky130_fd_sc_hd_merged.lef

# Read timing library
read_liberty sky130.lib

# Read synthesized netlist
read_verilog reports/mac_sky130.v

# Link design
link_design mac

# Apply timing constraints
read_sdc constraints/constraint_100MHz.sdc

puts "========== CONSTRAINT CHECK =========="
check_setup

puts "========== SETUP TIMING =========="
report_checks -path_delay max \
              -format full_clock_expanded \
              -digits 4

puts "========== HOLD TIMING =========="
report_checks -path_delay min \
              -format full_clock_expanded \
              -digits 4

puts "========== WORST SETUP SLACK =========="
report_worst_slack -max -digits 4

puts "========== WORST HOLD SLACK =========="
report_worst_slack -min -digits 4

puts "========== SETUP TNS =========="
report_tns -max

puts "========== HOLD TNS =========="
report_tns -min


puts "========== TOP SETUP VIOLATIONS =========="

report_checks -path_delay max \
    -group_path_count 100 \
    -endpoint_path_count 1 \
    -slack_max 0 \
    -format full_clock_expanded \
    -fields {slew cap fanout input_pins} \
    -digits 4

exit

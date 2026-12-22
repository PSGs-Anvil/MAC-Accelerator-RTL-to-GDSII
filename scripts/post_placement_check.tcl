
read_liberty sky130.lib

read_db results/hold_repair/mac_repaired.odb

global_connect

puts "========== PLACEMENT CHECK =========="

check_placement -verbose

puts "========== VDD CONNECTIVITY =========="

check_power_grid -net VDD \
    -error_file reports/hold_repair/vdd_check.rpt

puts "========== VSS CONNECTIVITY =========="

check_power_grid -net VSS \
    -error_file reports/hold_repair/vss_check.rpt

puts "========== AREA =========="

report_design_area

puts "========== CHECKS FINISHED =========="

exit

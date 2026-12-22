
# MAC Accelerator - Power Distribution Network

set platform /OpenROAD-flow-scripts/flow/platforms/sky130hd

# Load timing library
read_liberty sky130.lib

# Restore design after IO placement
read_db results/io/mac_io.odb

# Restore timing constraints
read_sdc constraints/constraint.sdc

puts "========== GLOBAL POWER CONNECTIONS =========="

# Define global power and ground connections
source $platform/global_connect.tcl

# Apply global connection rules
global_connect

puts "========== LOADING PDN CONFIGURATION =========="

# Load SKY130 power grid configuration
source $platform/pdn.tcl

puts "========== GENERATING POWER GRID =========="

# Generate power rails, straps and vias
pdngen -failed_via_report reports/pdn/failed_vias.rpt

# Apply connection rules again
global_connect

puts "========== SAVING POWER GRID =========="

write_def results/pdn/mac_pdn.def

write_db results/pdn/mac_pdn.odb

puts "========== CHECKING VDD =========="

check_power_grid -net VDD \
    -floorplanning \
    -error_file reports/pdn/vdd_errors.rpt

puts "========== CHECKING VSS =========="

check_power_grid -net VSS \
    -floorplanning \
    -error_file reports/pdn/vss_errors.rpt

puts "========== DESIGN AREA =========="

report_design_area

puts "========== PDN SCRIPT FINISHED =========="

exit

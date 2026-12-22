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
read_sdc constraints/constraint.sdc

puts "========== INITIALIZING FLOORPLAN =========="

initialize_floorplan \
    -utilization 40 \
    -aspect_ratio 1.0 \
    -core_space 5.0 \
    -site unithd

puts "========== CREATING ROUTING TRACKS =========="

source /OpenROAD-flow-scripts/flow/platforms/sky130hd/make_tracks.tcl

puts "========== DESIGN AREA =========="

report_design_area

puts "========== SAVING FLOORPLAN =========="

write_def results/floorplan/mac_floorplan.def

write_db results/floorplan/mac_floorplan.odb

puts "========== FLOORPLAN COMPLETE =========="

exit

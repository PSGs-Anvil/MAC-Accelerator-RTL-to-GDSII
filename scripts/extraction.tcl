
# MAC Accelerator - Parasitic Extraction

set platform /OpenROAD-flow-scripts/flow/platforms/sky130hd

set rules $platform/rcx_patterns.rules

read_liberty sky130.lib

read_db results/detailed_routing/mac_route.odb

read_sdc constraints/constraint.sdc

set_propagated_clock [all_clocks]

puts "========== ROUTING COMPLETENESS =========="

if {![design_is_routed -verbose]} {
    error "Design contains unrouted nets"
}

puts "========== CHECKING EXTRACTION RULES =========="

if {![file exists $rules]} {
    error "Extraction rules file missing"
}

puts "========== DEFINING RC CORNER =========="

define_process_corner -ext_model_index 0 X

puts "========== EXTRACTING PARASITICS =========="

if {[llength [info commands set_extraction_rules_file]] > 0} {

    set_extraction_rules_file $rules

    extract_parasitics

} else {

    extract_parasitics -ext_model_file $rules

}

puts "========== WRITING SPEF =========="

write_spef results/extraction/mac.spef

puts "========== EXTRACTION COMPLETE =========="

exit

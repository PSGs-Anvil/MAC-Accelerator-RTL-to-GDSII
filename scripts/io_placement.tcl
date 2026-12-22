
# Load the technology timing library

read_liberty sky130.lib

# Restore the completed floorplan

read_db results/floorplan/mac_floorplan.odb

# Restore timing constraints

read_sdc constraints/constraint.sdc

puts "========== IO PIN PLACEMENT =========="

# Construct ordered lists of bus pins

set a_pins {}
set b_pins {}
set result_pins {}

for {set i 0} {$i < 16} {incr i} {
    lappend a_pins [format {a[%d]} $i]
    lappend b_pins [format {b[%d]} $i]
}

for {set i 0} {$i < 40} {incr i} {
    lappend result_pins [format {result[%d]} $i]
}

# Input A on the left edge

set_io_pin_constraint \
    -pin_names $a_pins \
    -region left:* \
    -group \
    -order

# Input B on the bottom edge

set_io_pin_constraint \
    -pin_names $b_pins \
    -region bottom:* \
    -group \
    -order

# Result on the right edge

set_io_pin_constraint \
    -pin_names $result_pins \
    -region right:* \
    -group \
    -order

# Control signals on the top edge

set_io_pin_constraint \
    -pin_names {clk rst en clear} \
    -region top:* \
    -group \
    -order

# Perform pin placement

place_pins \
    -hor_layers met3 \
    -ver_layers met2 \
    -corner_avoidance 5

# Save design

write_def results/io/mac_io.def

write_db results/io/mac_io.odb

puts "========== IO PLACEMENT COMPLETE =========="

exit

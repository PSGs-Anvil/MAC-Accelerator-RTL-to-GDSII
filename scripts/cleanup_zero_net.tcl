puts "========== CHECKING UNUSED CONSTANT NET =========="

set block [ord::get_db_block]
set net [$block findNet zero_]

if {$net ne "NULL"} {

    set iterms [llength [$net getITerms]]
    set bterms [llength [$net getBTerms]]
    set swires [llength [$net getSWires]]
    set wire [$net getWire]

    puts "Instance pins: $iterms"
    puts "Top-level pins: $bterms"
    puts "Special wires: $swires"
    puts "Regular wire: $wire"

    if {$iterms == 0 &&
        $bterms == 0 &&
        $swires == 0 &&
        $wire eq "NULL" &&
        [$net getSigType] eq "GROUND" &&
        ![$net isSpecial]} {

        odb::dbNet_destroy $net
        puts "Unused zero_ net removed"

    } else {
        error "zero_ has connections or routing. Cleanup stopped."
    }

} else {
    puts "No zero_ net found"
}

puts "========== CONSTANT NET CHECK COMPLETE =========="

read_liberty sky130.lib
read_db results/global_routing/mac_grt.odb

set block [ord::get_db_block]

foreach name {zero_ one_} {
    set net [$block findNet $name]

    if {$net ne "NULL"} {
        puts "========== NET $name =========="
        puts "Signal type: [$net getSigType]"
        puts "Special: [$net isSpecial]"
        puts "Connections: [llength [$net getITerms]]"

        foreach pin [$net getITerms] {
            puts "[[$pin getInst] getName]/[[$pin getMTerm] getName]"
        }
    }
}

puts "========== TIE CELL COMMAND =========="
help insert_tiecells

exit

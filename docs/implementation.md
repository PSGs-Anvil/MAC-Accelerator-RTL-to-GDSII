# Implementation review

[Overview](../README.md) · [Runbook](reproduce.md) · [Timing CSV](timing.csv)

## 1. Arithmetic contract and evidence

The [RTL](../rtl/mac.v) computes a signed 32-bit product, repeats the sign bit eight times and adds the 40-bit value to the previous result. A synchronous reset or clear takes priority over enable. Disabled edges retain the result. Arithmetic wraps at 40 bits. For example, 512 consecutive products of −32768 × −32768 reach 2³⁹ and wrap to the most negative representable value. The recorded test does not demonstrate that boundary.

The baseline is a single-cycle, non-pipelined MAC with no valid/ready interface. A product register and a Booth implementation were discussed as future comparisons. Neither is part of this run. A pipelined revision must align enable and clear with pending products and recheck the feedback recurrence.

![Alternate GTKWave view of the directed sequence](images/wave-a.png)

The [testbench](../tb/mac_tb.sv) checks one nanosecond after the active edge. The [replay checker](../tools/audit.py) uses the saved inputs and independently computes signed products in Python with modulo reduction. It checks 1,011 rising edges, including the initial reset edge. Randomization covers data and enable. Reset and clear appear in directed tests. Further work includes simultaneous controls, sustained overflow, functional coverage and formal equivalence.

## 2. Mapping and the setup limit

| After process lowering | After generic synthesis |
|:---:|:---:|
| ![Yosys word-level operators](images/operators.png) | ![Yosys generic gate statistics](images/synthesis.png) |

Yosys 0.9 represents the RTL with one multiply, one add, three muxes and one word-level flip-flop. [Generic synthesis](../reports/generic_synthesis.log) produced 2,371 cells. [SKY130 mapping](../reports/sky130_synthesis.log) produced 1,949 cells including 40 dfxtp_1 registers and 154 maj3_1 majority gates. A majority gate implements a full-adder carry function. Gate counts alone do not identify a specific multiplier architecture. Yosys skipped unsupported scan and enable expressions while parsing the library. The mapped register bank uses ordinary positive-edge flip-flops.

The [20 ns constraints](../constraints/constraint.sdc) model 2.0/0.2 ns maximum/minimum input delay, 2.0/−0.2 ns output delay, 0.2/0.1 ns setup/hold uncertainty, 0.1 ns input transition and 0.02 pF output load. These are block interface assumptions. System integration would require budgets from the driving and receiving logic.

At 50 MHz the pre-layout worst arrival was 10.8376 ns against 19.6758 ns required. Reducing the clock period to 10 ns took 10 ns from setup margin and left the same-edge hold check unchanged. The [100 MHz SDC](../constraints/constraint_100MHz.sdc) retains an old comment. Its active create_clock period is 10 ns.

| Launch | Capture register | Q port | 100 MHz slack (ns) |
|---|---|---|---:|
| b[2] | _3818_ | result[39] | −1.1618 |
| b[2] | _3817_ | result[38] | −1.1072 |
| b[2] | _3816_ | result[37] | −0.9563 |
| b[2] | _3815_ | result[36] | −0.5513 |
| b[2] | _3814_ | result[35] | −0.1640 |

The [five paths](../reports/sta_detailed.txt) sum to −3.9406 ns. Register identities come from the [mapped netlist](../reports/mac_sky130.v). The 100 MHz result is a deliberate pre-layout stress case. It is separate from post-CTS minimum-delay repair.

## 3. Floorplan, pins and power

| Pins and tracks | Power mesh |
|:---:|:---:|
| ![Pins on four edges](images/pins.png) | ![Power straps across placement rows](images/power.png) |

The [floorplan](../results/floorplan/mac_floorplan.def) spans 198.23 µm on each side. The 5 µm requested margin snapped to a core origin of (5.06, 5.44) µm on the 0.46 × 2.72 µm unithd grid. The core has 69 alternating rows of 409 sites, giving 35,310.1152 µm². The initial cell area of 14,172.3424 µm² occupied 40.14%.

The [IO script](../scripts/io_placement.tcl) groups a on the left, b below, result on the right and four controls above. All 76 signal pins have sinks. The final DEF lists 78 block pins including VDD and VSS. The [PDN](../scripts/pdn.tcl) uses MET1 rails, vertical MET4 and horizontal MET5 straps. The macro-grid warnings match the absence of hard macros. Both supplies passed [connectivity checks with placed instances](../reports/hold_repair/connectivity.log). No quantitative voltage-drop result is claimed.

## 4. Placement and legalization

| Global placement | Detailed placement heatmap |
|:---:|:---:|
| ![Placed cells with power grid](images/global.png) | ![Local density after legalization](images/density.png) |

The [global placer](../reports/global_placement/gp.log) targeted 0.55 local density. Overflow fell from 0.9806 to 0.0990 by iteration 417. [Legalization](../reports/detailed_placement/dp.log) cleared 411 initial violations with an average movement of 2.7 µm and a maximum of 8.3 µm. Half-perimeter wirelength grew from 28,446.4 to 32,160.7 µm, about 13%. Worst setup slack dropped only 60.2 ps. Aggregate wirelength alone poorly predicted this path’s delay.

The [debug run](../reports/detailed_placement/dp_debug.log) exposed an empty successful Tcl return. The [working script](../scripts/detailed_placement.tcl) handles that case. The legalizer itself reported zero illegal cells and sites.

## 5. Why the clock tree created a hold failure

![Post-CTS hierarchy with five clock buffers and 40 sequential cells](images/cts.png)

[CTS](../reports/cts/cts.log) added five clock buffers and three dummy loads. All 40 register paths traverse two buffer levels. The functional fanouts are 8, 9, 10 and 13. The reported 0.21 ns setup-skew line includes 0.20 ns uncertainty. The displayed source and target latencies differ by roughly 10 ps for that pair.

The worst enable path went through one A21OI gate to _3809_/D, arriving at 0.2735 ns. The clock arrived at 0.3232 ns. Adding 0.1000 ns uncertainty and the −0.0415 ns library hold constraint gave a requirement of 0.3817 ns. The tool reports −108.3 ps using unrounded values. Changing the clock period would not solve this same-edge check.

[All 39 failing endpoints](../reports/hold_repair/before_repair.log) started at en. The [repair](../scripts/hold_repair.tcl) targeted +30 ps and resized one cell. Search the [routed netlist](../results/detailed_routing/mac_route.v) for hold1 through hold5. All five take en directly. One buf_12 and four dlygate4sd3_1 cells distribute the delayed branches. The [repair log](../reports/hold_repair/repair.log) records +31.9 ps hold, zero negative slack totals and no loss of worst setup margin. Recheck this result with realistic external timing and fast/slow corners before integrating the block.

## 6. Routing, extraction and stream-out

![Global congestion heatmap](images/congestion.png)

Global routing used MET1–MET5 for signals and MET3–MET5 for clock routing. MET2 had the highest modeled demand at 32.07%. The reported 19.68% aggregate usage and zero overflow describe routing resources. The heatmap colors show local variation. The [global log](../reports/global_routing/grt.log) reports different totals for its aggregate and per-layer wirelength calculations. The overview uses the final detailed-router total consistently.

![Detailed metal and via view](images/wires.png)

The [first detailed route](../reports/detailed_routing/drt.log) stopped on DRT-0305. The ordinary ground net zero_ had no terminals. The [guarded cleanup](../scripts/cleanup_zero_net.tcl) also verifies that the net is non-special, has no regular wire and no special wires before removing it in memory. Use [detailed_routing_fixed.tcl](../scripts/detailed_routing_fixed.tcl) for replay. The original checkpoint remains available.

| Router pass | Violations | Wirelength (µm) |
|---|---:|---:|
| Initial | 641 | 40,027 |
| 1 | 342 | 39,727 |
| 2 | 305 | 39,690 |
| 3 | 23 | 39,692 |
| 4 | 0 | 39,704 |

![Routed layout with VSS selected](images/ground.png)

The [final DEF](../results/detailed_routing/mac_route.def) records 1,962 components, consistent with 1,949 mapped cells plus eight CTS additions and five hold cells. [OpenRCX](../reports/extraction/extraction.log) extracted 1,995 nets with 13,785 coupling entries. At 50 MHz the extracted setup path still runs from b[2] to _3818_. Hold runs from en to _3800_. The 47.2 ps hold margin is specific to this model.

The [stream-out log](../reports/gds/gds_generation.log) reports matching GDS geometry for every LEF cell and no orphan cells. The GDS readback found one mac top, 57 definitions, 37 layer/datatype entries, 1 nm resolution and no empty cells. Matching cell counts cannot establish connectivity equivalence. Independent DRC and LVS are still required. The router emitted DRT-0349 warnings for enclosure rules without CUTCLASS. Antenna, filler, power integrity, multi-corner timing and silicon validation are outside the completed run.

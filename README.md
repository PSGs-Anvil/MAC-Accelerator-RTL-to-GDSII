# Signed 16-bit MAC · RTL to GDSII on SKY130 HD

**Parthsarthi Ghosh** · Digital design and physical implementation

This block accepts one pair of signed 16-bit operands per enabled clock edge and accumulates the product into 40 bits. I implemented the datapath in Verilog and took it through synthesis, placement, clock tree synthesis, timing repair, routing, RC extraction and GDSII stream-out.

The routed design **meets 50 MHz at TT, 1.8 V, 25 °C** in the recorded single-corner analysis. The tightest margin is **47.2 ps on hold**. The central implementation problem was the enable path, which failed hold at 39 registers after clock insertion.

[RTL](rtl/mac.v) · [Testbench](tb/mac_tb.sv) · [Timing report](reports/post_route_sta/post_route.log) · [GDSII](results/gds/mac_final.gds) · [Review guide](docs/implementation.md) · [Reproduce](docs/reproduce.md)

| Full block in KLayout | Standard-cell and interconnect detail |
|:---:|:---:|
| ![Complete MAC layout in KLayout](docs/images/layout.png) | ![KLayout close-up of the routed MAC](docs/images/detail.png) |

## Review the results

| Metric | Recorded result | Evidence |
|---|---:|---|
| Setup / hold slack after extraction | +7.0841 / +0.0472 ns | [OpenSTA paths](reports/post_route_sta/post_route.log) |
| Setup / hold total negative slack | 0 / 0 ns | [SPEF](results/extraction/mac.spef) · [SDC](constraints/constraint.sdc) |
| Block boundary | 198.23 × 198.23 µm | [Floorplan](reports/floorplan/floorplan.log) |
| Cell area / core utilization | 14,344 µm² / 41% | [Post-repair check](reports/hold_repair/connectivity.log) |
| Instances / signal pins | 1,962 / 76 | [Routed DEF](results/detailed_routing/mac_route.def) · [Pin placement](reports/io/io_placement.log) |
| Routed wirelength / vias | 39,704 µm / 12,960 | [TritonRoute final iteration](reports/detailed_routing/drt_fixed.log) |
| Global overflow / final router violations | 0 / 0 | [FastRoute](reports/global_routing/grt.log) · [Detailed routing](reports/detailed_routing/drt_fixed.log) |
| Extraction | 1,995 nets | [OpenRCX log](reports/extraction/extraction.log) |

**Scope.** This is a routed educational block. Independent layout DRC, LVS, antenna checks, filler insertion, IR-drop analysis and multi-corner signoff remain open. The router skipped some LEF58 via-enclosure rules. The project makes no fabrication-readiness or measured silicon claim.

## Datapath and verification

~~~mermaid
flowchart LR
    A["a and b · signed 16-bit"] --> M["16 × 16 multiply"]
    M --> X["Sign extend 32 to 40"]
    X --> S["40-bit add"]
    S --> R["Accumulator register"]
    R --> S
    C["rst · clear · en"] --> R
    R --> Y["result"]
~~~

On the rising edge, synchronous reset or clear writes zero. Otherwise an enabled operation adds the sign-extended product modulo 2⁴⁰. With enable low the register holds. There is no internal product register. The inputs must traverse the multiplier and adder within the input timing budget.

The [self-checking testbench](tb/mac_tb.sv) drives inputs on the falling edge and compares the registered result against a signed reference after the rising edge. Ten directed transactions cover signed arithmetic, hold, clear and extreme inputs, followed by 1,000 randomized transactions. The trace below reaches 12, 42 and 58, then subtracts 15, adds 40 and holds 83 while disabled.

![GTKWave showing operands, product, control and accumulator](docs/images/wave-b.png)

[Recorded waveform](mac.vcd) · [Independent Python replay](tools/audit.py) · [Verification limits](docs/implementation.md)

## Timing closure

At 100 MHz the mapped design failed setup on the upper five result bits. At 50 MHz setup passed, but the clock tree introduced a different problem. All 39 failing hold endpoints started at the external enable port. On the worst path, data reached the register in 0.2735 ns while the required time was 0.3817 ns.

I targeted 30 ps of hold margin. OpenROAD inserted five buffers and resized one instance. This cleared all 39 failures for approximately **60 µm² of additional cell area (0.42%)**, with unchanged worst setup slack. I checked timing again after routing with extracted parasitics.

| 50 MHz checkpoint | Setup (ns) | Hold (ns) | Hold TNS (ns) |
|---|---:|---:|---:|
| [Mapped netlist](reports/sta_report.txt) | +8.8382 | +0.0543 | 0 |
| [Global placement](reports/global_placement/gp.log) | +7.2049 | +0.0670 | 0 |
| [Legalized placement](reports/detailed_placement/dp.log) | +7.1447 | +0.0673 | 0 |
| [Propagated clock](reports/cts/cts.log) | +7.4805 | **−0.1083** | **−3.45** |
| [Hold repair](reports/hold_repair/repair.log) | +7.4805 | +0.0319 | 0 |
| [Global routing](reports/global_routing/grt.log) | +6.6262 | +0.0202 | 0 |
| [Extracted RC](reports/post_route_sta/post_route.log) | **+7.0841** | **+0.0472** | **0** |

The limiting setup path runs from b[2] to the result[39] register. Subtracting slack from 20 ns gives a 12.9159 ns period estimate, or **77.42 MHz** if the interface budget and timing model stay fixed. Only the 50 MHz post-route run is demonstrated. The [100 MHz experiment](reports/sta_detailed.txt) used the pre-layout netlist.

## Physical implementation

| Power grid | Legalized placement density | Global routing congestion |
|:---:|:---:|:---:|
| ![Power grid](docs/images/power.png) | ![Placement heatmap](docs/images/density.png) | ![Congestion map](docs/images/congestion.png) |

The placement grid contains 69 rows of 409 sites. A two-level clock tree drives 40 functional sinks. Global routing reported no overflow. Detailed routing reduced the reported violation count from 641 to zero in four repair passes.

## Inspect the repository

~~~bash
git clone https://github.com/PSGs-Anvil/MAC-Accelerator-RTL-to-GDSII.git
cd MAC-Accelerator-RTL-to-GDSII
python3 tools/audit.py
# Optional, with the klayout Python module installed
python3 tools/audit.py --gds
~~~

The audit independently recomputes the MAC at every recorded rising edge, checks selected reports and compares GDSII cell counts by master with the DEF. A fresh RTL simulation and the physical flow are described in [the runbook](docs/reproduce.md).

- [Implementation review](docs/implementation.md) covers the 100 MHz failure, placement trade-offs, hold repair, routing debug and signoff limits.
- [Scripts](scripts) and [constraints](constraints) contain the original Tcl, Yosys and SDC inputs.
- [Reports](reports) and [stage databases](results) preserve the run, including failed attempts for comparison.
- [Timing data](docs/timing.csv) and [session evidence](docs/evidence) support independent review.
- [File manifest](docs/original.sha256) records the 81 original files. [Third-party notices](docs/NOTICE.md) identify the SKY130 and ORFS material.

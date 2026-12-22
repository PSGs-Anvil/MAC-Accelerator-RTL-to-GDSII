# Reproduce or inspect the MAC

Run these commands from the repository root in Linux or WSL2. The repository contains the recorded inputs and outputs. Use a disposable working copy for a rerun, since the original Tcl scripts write to fixed paths. A new tool revision may change cell mapping, pin locations, slacks and file hashes.

## 1. Check the recorded data

~~~bash
sha256sum -c docs/original.sha256
python3 tools/audit.py
# Optional KLayout readback
python3 -m venv .venv
. .venv/bin/activate
python3 -m pip install klayout
python3 tools/audit.py --gds
~~~

The checksum list covers the original 81 files, including two intentionally empty routing reports. The audit checks the existing test trace and several implementation invariants. It is separate from a new simulation, physical verification or logical equivalence checking.

## 2. Run RTL simulation

Use Icarus Verilog with SystemVerilog enabled. The recorded simulator was Icarus 11.0. Rebuild the simulator locally to avoid relying on the archived platform-specific vvp file.

~~~bash
mkdir -p build/sim
iverilog -g2012 -s mac_tb -o build/sim/mac_sim rtl/mac.v tb/mac_tb.sv
(cd build/sim && vvp mac_sim)
gtkwave build/sim/mac.vcd
~~~

Look for **ALL TESTS PASSED**. The archived trace at the project root stays intact. Exit GTKWave before continuing in the same terminal.

## 3. Synthesize and map

The recorded mapper is Yosys 0.9 (1979e0b). The original synthesis script uses a sibling OpenROAD-flow-scripts checkout. This command redirects only the generated working copy to the included TT Liberty file. Use an empty output directory or the scratch copy below.

~~~bash
mkdir -p build/replay
cp -R rtl tb constraints scripts sky130.lib build/replay/
mkdir -p build/replay/results/gds
cp results/gds/klayout.lyt build/replay/results/gds/
cd build/replay
mkdir -p reports
yosys -l reports/generic_synthesis.log -p 'read_verilog rtl/mac.v; hierarchy -check -top mac; proc; opt; stat; synth -top mac; check; stat; write_verilog -noattr reports/mac_synth.v; write_json reports/mac_synth.json'
sed -E 's@\.\./OpenROAD-flow-scripts/flow/platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib@sky130.lib@g' scripts/sky130_synth.ys > scripts/local.ys
yosys -l reports/sky130_synthesis.log scripts/local.ys
~~~

For an exact physical-flow input without rerunning synthesis, copy the committed reports/mac_sky130.v into the scratch reports directory. Use the same mapped netlist when comparing physical changes.

## 4. Physical design in the ORFS container

The recorded build was OpenROAD 26Q4-4490-g51b519df38. The original Docker image digest was not recorded. Use [OpenROAD Flow Scripts](https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts) with Docker and the SKY130 HD platform. From the scratch directory, launch the [Docker shell](https://openroad-flow-scripts.readthedocs.io/en/latest/user/DockerShell.html).

~~~bash
~/OpenROAD-flow-scripts/flow/util/docker_shell bash
~~~

Run the following inside the container. For the full replay run these commands in a separate shell script or subshell to keep failures local to the run. The loop creates the original output paths and a log per stage.

~~~bash
cd /work
(
  set -eo pipefail
  mkdir -p reports/{floorplan,io,pdn,global_placement,detailed_placement,cts,hold_repair,global_routing,detailed_routing,extraction,post_route_sta,gds}
  mkdir -p results/{floorplan,io,pdn,global_placement,detailed_placement,cts,hold_repair,global_routing,detailed_routing,extraction,gds}
  for stage in sta_openroad sta_100MHz sta_detailed floorplan io_placement pdn global_placement detailed_placement cts hold_analysis hold_repair post_placement_check global_routing check_tie_nets detailed_routing_fixed extraction post_route_sta
  do
    openroad -exit scripts/$stage.tcl 2>&1 | tee reports/$stage.log
  done
)
~~~

The 100 MHz test intentionally shows setup violations. The CTS checkpoint intentionally precedes repair. The database used for global routing is the repaired 50 MHz design. The original sta.tcl is a standalone STA alternative. Do not use dp_debug.tcl or detailed_routing.tcl in the normal replay. They preserve earlier diagnostic cases explained in the [implementation review](implementation.md).

To inspect timing directly from the committed database, launch the Docker shell from the repository root instead and run just the following.

~~~bash
cd /work
openroad -exit scripts/post_route_sta.tcl
~~~

This reads the routed ODB and SPEF. The expected reported paths have +7.0841 ns setup and +0.0472 ns hold. Inspect warnings and unconstrained paths if results differ. The ODB serialization and installed tools must be compatible.

## 5. Stream out and inspect

The original ORFS def2stream utility uses Python CLI arguments in this build. The supplied klayout.lyt points at the container technology LEF and merged cell LEF. This recipe is reconstructed from the installed interface and captured setup. The historical stream-out log is in reports/gds.

~~~bash
cd /work
FLOW=/OpenROAD-flow-scripts/flow
python3 "$FLOW/util/def2stream.py" \
  --design-name mac \
  --in-def results/detailed_routing/mac_route.def \
  --in-files "$FLOW/platforms/sky130hd/gds/sky130_fd_sc_hd.gds" \
  --tech-file results/gds/klayout.lyt \
  --out-file results/gds/mac_final.gds
~~~

To view the deposited layout on any machine with KLayout installed, open results/gds/mac_final.gds. Select the mac top and expand the hierarchy. Use the platform sky130hd.lyp if available. The [gallery](implementation.md) includes the full block and several intermediate checkpoints.

## Verification remaining

Run independent layout DRC and compare the extracted layout to a suitable reference netlist with LVS before drawing manufacturing conclusions. Include filler and antenna work, power integrity analysis, appropriate timing corners and updated extraction after any physical changes. No power number or measured silicon frequency is available.

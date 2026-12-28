# RV32I ASIC implementation — Cadence 45 nm

A core-only educational RTL-to-GDSII implementation of the five-stage RV32I subset processor (IF, ID, EX, MEM, WB), using GPDK045 / GSCLIB045 v4.4. The implementation uses the existing SystemVerilog RTL at [baseline commit 72e7004](https://github.com/Krnroyy/rv32i-pipelined-processor/commit/72e700486d968786e4071e4973a4b7db8b5311b8). It supports 37 instructions and uses external instruction/data memory interfaces; no SRAM macros or pad ring are included.

![Final post-ECO layout](images/07_final_layout.gif)

## Results

| Metric | Result |
|---|---:|
| Clock target | 100 MHz (10 ns) |
| Die size | 210 × 209.95 µm |
| Die area | 0.0440895 mm² |
| Synthesis cells / area | 7,315 / 19,716.300 µm² |
| Final non-filler instances | 9,854 |
| Standard-cell fillers | 8,551 |
| Total physical instances | 18,405 |
| Final Innovus setup / hold WNS | +1.321 / +0.025 ns |
| Final vectorless power | 1.140317 mW |
| Conformal equivalent points | 1,935 (309 outputs + 1,626 DFFs) |
| PVS DRC | 0 results across 572 rule checks |
| PVS LVS | MATCH |
| Final zero-delay functional smoke | PASS — 37 instructions retired, illegal stop checked |

Synthesis area is cell area, not die area. The final physical count includes inserted buffers and fillers. The 100 MHz is the design target, not a measured maximum frequency. Sources: [report excerpts](reports/) and the lab run's Innovus logs.

### Post-ECO Tempus timing

| Corner | Voltage | Temperature | Setup slack | Hold slack |
|---|---:|---:|---:|---:|
| Slow | 1.08 V | 125 °C | +1.321 ns | +0.115 ns |
| Fast | 1.32 V | 0 °C | +1.632 ns | +0.026 ns |

The checks use propagated clocks and a common 25 °C RC extraction model. The fast-corner hold margin is small; no qualified production OCV derates or independent RC corner set is claimed. The worst reported late path is reset-to-memory-write (external delay check), not a register-to-register critical path.

### Power

| Component | mW |
|---|---:|
| Internal | 0.73502248 |
| Switching | 0.40439731 |
| Leakage | 0.00089722 |
| Total | 1.14031702 |

Innovus vectorless estimate at the 100 MHz target, not activity-annotated or measured silicon power. Clock toggle rate is 200 MHz (two transitions per cycle), not a 200 MHz clock frequency.

## Tools and workflow

| Stage | Tool | Activity |
|---|---|---|
| RTL / gate-level simulation | Xcelium 20.09 | Directed smoke and hazard checks; final functional smoke |
| Synthesis | Genus 20.11 | Slow Liberty, timing constraints, generic synthesis, mapping, optimization |
| Equivalence | Conformal 20.20 | RTL vs mapped/final logical netlist |
| Physical implementation | Innovus 20.14 | Floorplan, pins, power grid, placement, CTS, routing, hold optimization, fillers, ECO |
| Parasitics | Innovus / Quantus QRC technology | Routed RC extraction and SPEF export |
| STA | Tempus 20.20 | Final slow/fast timing checks |
| DRC/LVS | PVS 20.11 | GDS rule checks and layout/source comparison |

### Synthesis and constraints

The [original baseline SDC](constraints/rv32i_10ns.sdc) uses a 10 ns clock, 0.20 ns setup uncertainty, 0.05 ns hold uncertainty, 6 ns maximum memory-interface delays and 2 ns maximum reset/observation delays. These are chosen interface budgets, not measured external memory timing.

The selected synthesis run disabled sequential merging (flops and latches) and scan-cell use for non-DFT mapping, after the initial optimized mapping left an incomplete/unsuccessful equivalence comparison. The selected mapping passed the subsequent functional-equivalence flow. This is a tool-flow choice, not a change to RTL behavior.

### Physical stages

| Floorplan | Pin assignment |
|---|---|
| ![Floorplan](images/01_floorplan.gif) | ![Pin assignment](images/02_pin_assignment.gif) |
| Core rows before placement. | Assigned signal pins; upper/lower edges are cropped by the capture. |

| Power plan | Placement |
|---|---|
| ![Power plan](images/03_power_plan.gif) | ![Placement](images/04_placement.gif) |
| M5/M6 power rings and straps with M1 rails. | Pre-CTS optimized checkpoint; interconnect display remains enabled. |

| CTS | Routing |
|---|---|
| ![Clock tree](images/05_clock_tree.gif) | ![Routing](images/06_routing.gif) |
| Highlighted clock nets on a dense background. | Routed checkpoint before final hold/filler/ECO updates. |

| Final layout close-up | Via ECO |
|---|---|
| ![Detailed layout](images/08_layout_detail.gif) | ![Via ECO](images/09_via_eco_detail.gif) |
| Routed standard-cell region. | Corrected M5/M6 via region on net n_686. |

### Debugging and physical verification

Initial Innovus routing checks were clean, but the PVS deck identified one via-stack rule violation (`VIAk.X.3_VIAk.X.4`). A local via-orientation ECO corrected the partial overlap by replacing the west-oriented M5/M6 two-cut via with the equivalent east-oriented geometry. The change preserved the net's connectivity. Innovus routing DRC and connectivity checks were repeated, then PVS DRC reported zero results. Final exports were regenerated and equivalence, timing and smoke simulation checked again.

For LVS, the physical Verilog was converted to ordered CDL using the authorized library subcircuit pin order. 8,551 electrically empty filler instances were verified and excluded from the functional comparison. Escaped multidimensional Verilog register names were normalized without changing net connectivity. The final PVS run reports 377 matched pins and 25,468 matched nets, no unmatched cells, parameter mismatches or blackboxed cells. These are LVS comparison counts, not placed standard-cell counts.

## Evidence

The following are excerpts from the recorded Cadence lab reports, not new tool runs or fabricated terminal screenshots:

- [Genus synthesis](reports/10_synthesis.txt)
- [Tempus setup](reports/11_setup_timing.txt)
- [Tempus hold](reports/12_hold_timing.txt)
- [Innovus power](reports/13_power.txt)
- [Conformal equivalence](reports/14_equivalence.txt)
- [PVS DRC](reports/15_drc.txt)
- [PVS LVS](reports/16_lvs.txt)
- [Xcelium gate-level smoke](reports/17_simulation.txt)

The final functional simulation ran without SDF timing annotation; it does not establish timing simulation coverage. The earlier RTL hazard test uses internal RTL signals and was not claimed to pass against the mapped netlist.

## Stage-by-stage implementation scripts

See the [Cadence 45 nm reference flow](flow/README.md) for the organized synthesis, import, floorplan, pins, power, placement, CTS, routing, ECO and verification scripts. They are adapted from the actual lab commands; the refactored flow has not been independently rerun in licensed tools.

## Reproduction and limitations

The public documentation captures the implemented stages, baseline constraints and selected results. It is not a fully automated production flow. Running it requires locally licensed Cadence tools and authorized, matching Liberty/LEF/GDS/CDL/RC and verification decks. Those libraries, GDS containing merged cell data, generated netlists, SPEF, checkpoints, and raw tool logs remain on the lab server.

The public evidence is an educational core implementation with DRC-clean and LVS-matched GDS and positive timing margins under the evaluated conditions. DFT, IR drop/EM, qualified variation and RC corner signoff, density fill and fabrication are not established. No claim of full ISA compliance or tapeout readiness is made.

## Final artifact provenance

The following SHA-256 digests were recorded on the college server after final ECO export. They identify the historical private artifacts; they are not downloads or newly generated files. The GDS digest is the DRC-clean file used for final LVS.

| Artifact | SHA-256 |
|---|---|
| `rv32i_core.gds` | `d6cda40f88b1e9726f787458033fd1587ccca89a92270dd6827e20787d9fa50b` |
| `rv32i_final.def` | `4baf653a52f2b1baa6b3ac3a23639f99926bf074ad002ed3599438198eec87aa` |
| `rv32i_final_physical.v` | `f71bbcbd3b5df25703d1178848b800c2bb9515f368e88ef154290f39f044fd73` |
| `rv32i_final.sdc` | `87be55955d9a289973ab1e47d696047439d3dcb4e89a96ee6550f1e143dbece3` |
| `rv32i_final.spef` | `c48ee1efcc47baa2a173beb9dca1ef1eea4498c2e2a574aa6031b807d575e97c` |
| `rv32i_final.v` | `d1b2e442977810c1ca63e89e611f5a0ff91300c17528ee6e923c716a3a944d3b` |

These digests can be compared with an authorized local backup using `sha256sum`. No licensed technology data is added here.

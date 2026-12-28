# Cadence 45 nm stage-by-stage reference flow

This directory organizes the actual commands from the December 27, 2026 lab run of the RV32I subset core. The original interactive flow and final verification passed in the college environment; these refactored scripts have **not been rerun in Cadence**. They are reference/replay scripts for a matching installation, not a qualified one-click production flow. Review each stage and its reports before proceeding.

The measured results, constraints and images remain in the [ASIC implementation report](../README.md). The baseline RTL remains unchanged.

## Tools and authorized inputs

- Cadence Genus 20.11, Innovus 20.14, Conformal 20.20, Tempus 20.20, PVS 20.11 and Xcelium 20.09.
- GPDK045 / GSCLIB045 v4.4 matching Liberty, macro/technology LEF, CDL, Verilog simulation model, QRC technology, GDS and authorized stream-out map.
- Matching PVS rule decks. The flow includes only the user-written supply and device mapping overlay, not the technology decks.
- Bash and Python 3. Do not use Python optimization (`-O`) when running the CDL converter: its assertions are intentional checks.

All tools and technology data must be obtained through authorized access. Generated GDS includes merged library geometry and generated CDL includes library definitions; neither belongs in the public repository.

## 1. Configure a fresh private work directory

On the Linux machine with the licensed tools, from the repository root:

```bash
export LIB44=/path/to/authorized/gsclib045
export GDS_MAP=/path/to/authorized/innovus_gds.map
export PVS_DRC_RULE=/path/to/authorized/pvlDRC.rul
export PVS_LVS_RULE=/path/to/authorized/pvlLVS.rul
source docs/cadence45/flow/env.sh
```

Use real **absolute paths** without spaces or shell-special characters for this older tool flow. The default work directory is timestamped under your home folder, outside the Git repository. Choose a new directory for each attempt; do not overwrite the historical working project. The original baseline SDC is [here](../constraints/rv32i_10ns.sdc).

## 2. Synthesis and equivalence

From that configured shell:

```bash
genus -files "$FLOW_DIR/genus/synthesis.tcl"
export OUT="$WORK/outputs/synth"
bash "$FLOW_DIR/verification/run_lec.sh" "$OUT/rv32i_synth.v"
```

Inspect synthesis reports and the full Conformal report, including unmapped points, black boxes and incomplete verification. The selected Genus commands disable sequential merging and non-DFT scan sequence use. A successful process exit alone is not equivalence proof.

## 3. Physical implementation in Innovus

```bash
cd "$PD_RUN"
innovus
```

In the Innovus Tcl console, source **one stage at a time** in the same active session:

```tcl
source $::env(FLOW_DIR)/innovus/01_import.tcl
source $::env(FLOW_DIR)/innovus/02_floorplan.tcl
source $::env(FLOW_DIR)/innovus/03_pins.tcl
source $::env(FLOW_DIR)/innovus/04_power_plan.tcl
source $::env(FLOW_DIR)/innovus/05_placement.tcl
source $::env(FLOW_DIR)/innovus/06_cts.tcl
source $::env(FLOW_DIR)/innovus/07_postcts_hold.tcl
source $::env(FLOW_DIR)/innovus/08_routing.tcl
source $::env(FLOW_DIR)/innovus/09_postroute_hold.tcl
source $::env(FLOW_DIR)/innovus/10_filler_export.tcl
```

| Stage | Purpose and review |
|---|---|
| Import | Inspect library mapping, pin count and analysis views. |
| Floorplan | Corrected die request 210 × 210 µm; actual grid-snapped die 210 × 209.95 µm. Attach common 25 °C QRC. |
| Pins | Original explicit pin groups on M3/M4. Recheck assignment after any RTL or floorplan changes. |
| Power | VDD/VSS rings, stripes and special routing; check connectivity. |
| Placement | Place, pre-CTS optimize, add tie cells and check placement. |
| CTS | Generate and source CCOpt spec; 50 ps skew target and 150 ps transition target. Inspect skew and timing. |
| Post-CTS hold | 20 ps hold target; check setup and hold again. |
| Routing | Timing-driven route, connectivity, DRC, RC extraction. |
| Post-route hold | OCV analysis mode, SI-aware delay, 30 ps target (historical achieved 25 ps Innovus hold). No qualified derate set is claimed. |
| Fill/export | Insert standard-cell fillers (not metal density fill), re-extract, export initial netlists, DEF, SPEF and GDS. The copied SDC is the original timing budget. |

The original 190 µm preliminary floorplan, help queries, GUI clicks and tool-internal placement/CTS expansion commands have been excluded. The scripts use the corrected floorplan and invoke the public placement command captured in the actual console session. Generating then sourcing the CCOpt spec is an adaptation of the recorded generated commands. Review placement, timing, connectivity and DRC at every checkpoint; no auto-pass is implied.

## 4. PVS DRC and the historical via ECO

From another shell with the **same environment** and WORK directory:

```bash
bash "$FLOW_DIR/verification/run_drc.sh" "$RUN/outputs/final/rv32i_core.gds"
```

The first lab layout had one PVS violation even though Innovus routing DRC was clean. If a new run has zero PVS violations, **do not apply the historical ECO**. Use `export OUT="$RUN/outputs/final"` and proceed to verification.

The original repair was specific to net n_686, M5/M6 via at (74.5, 48.355) µm, rule `VIAk.X.3_VIAk.X.4`. In Innovus, only after confirming the same marker and geometry against the current layout:

```tcl
set ::env(APPLY_HISTORICAL_ECO) 1
source $::env(FLOW_DIR)/innovus/11_via_eco_trial.tcl
```

This script guards the old via location, net and type. It is not an automatic repair for arbitrary violations. If the target differs, diagnose the new geometry instead. Run PVS on the resulting trial GDS:

```bash
bash "$FLOW_DIR/verification/run_drc.sh" "$RUN/outputs/via_eco_trial/rv32i_core.gds"
```

In the same Innovus session, only once the **current trial** reports zero DRC results and correct connectivity:

```tcl
set ::env(ECO_DRC_REVIEWED) 1
source $::env(FLOW_DIR)/innovus/12_final_eco_export.tcl
```

The DRC wrapper records a checksum only after a zero-result, normally completed PVS run on unchanged GDS bytes. The export script checks that checksum before copying the exact trial GDS into the final ECO output folder and checks the copy again. Use the same unchanged trial design (or restore the trial checkpoint); no placement or routing changes may be made between trial and final exports. The checksum verifies file identity, not the live database, and the review flag is still a manual decision.

## 5. Final checks

Select exactly one output directory according to the DRC outcome:

```bash
# If the original layout was DRC-clean (no ECO):
export OUT="$RUN/outputs/final"
# OR, only after the ECO trial, DRC review and final ECO export:
# export OUT="$RUN/outputs/final_eco"
```

Then run all final checks on that same directory:

```bash
test -s "$OUT/rv32i_core.gds"
bash "$FLOW_DIR/verification/run_drc.sh" "$OUT/rv32i_core.gds"
bash "$FLOW_DIR/verification/run_lec.sh"
bash "$FLOW_DIR/verification/run_tempus.sh"
bash "$FLOW_DIR/verification/run_lvs.sh"
bash "$FLOW_DIR/verification/run_smoke.sh"
```

- LEC uses the specific successful sequence-model settings in the recorded final dofile.
- Tempus loads the final SPEF and runs setup and hold for both cell corners with propagated clocks and SI-aware delay.
- The LVS source converter defaults to the historical 18,405 physical instances, 377 ports, 8,551 verified empty fillers and 9,854 remaining functional instances. For a new layout, independently review the DEF and filler report, then export both `LVS_EXPECTED_INSTANCES` and `LVS_EXPECTED_FILLERS` with the reviewed integers before running LVS. Functional count is their difference; DEF/netlist bijection, pin and empty-filler checks remain mandatory. The converter is not a generic Verilog parser.
- PVS DRC and LVS wrappers use recorded command arguments and basic result checks. Review normal completion, full reports, mismatches, warnings and rule coverage, not merely exit codes.
- The final Xcelium smoke regression is functional and uses `-nospecify`; it is not SDF timing simulation.

## 6. Capture a checkpoint for documentation

For example, using an Innovus GUI-capable session with the same environment:

```bash
export SHOTS="$RUN/screenshots"
export STAGE=09_cts
export IMAGE_NAME=05_clock_tree
innovus -files "$FLOW_DIR/innovus/capture_stage.tcl"
```

This restores the indicated checkpoint, shows the layout, selects clock nets for the CTS image and writes a GIF. The capture script exits after capture; use a separate session from the active design.

## Provenance and validation

The source material was the original no-merge Genus history, Innovus command logging file, baseline SDC, import/MMMC scripts, final Conformal dofile, post-ECO Tempus Tcl, corrected LVS converter and capture Tcl. The wrappers, portable work-directory setup, checkpoint guards and split stages are new adaptations. Tool-generated internal commands and hardcoded server locations were deliberately excluded.

Static checks cover Bash syntax, Tcl command completeness, Python syntax and absence of the original server paths. The refactored flow has not been executed against licensed Cadence tools in this workspace. The original lab run's successful evidence is in the parent report files, not a claim that all refactored commands are independently revalidated.

### License-free wrapper regression

From the repository root, run:

```bash
python3 docs/cadence45/flow/verification/test_reference_guards.py -v
```

The tests mock Xcelium and PVS to exercise pass/fail handling, normal DRC completion, stale checksum invalidation and GDS modification detection. They do not invoke licensed tools or establish ASIC signoff.

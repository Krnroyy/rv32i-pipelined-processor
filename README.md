# Five-Stage RV32I Subset Processor

A 32-bit in-order five-stage RV32I subset processor covering RTL design, verification, FPGA implementation and ASIC physical design. Pipeline: **IF → ID → EX → MEM → WB**.

[![RTL regression](https://github.com/Krnroyy/rv32i-pipelined-processor/actions/workflows/rtl-regression.yml/badge.svg?branch=main)](https://github.com/Krnroyy/rv32i-pipelined-processor/actions/workflows/rtl-regression.yml)

## Project at a glance

| Area | Implementation / evidence |
|---|---|
| RTL | 32-bit single-issue five-stage pipeline; 37 instructions |
| Verification | Directed tests, three-seed UVM scoreboard/coverage, 40-step bounded formal safety checks |
| FPGA | ZCU104 board demo, 125 MHz clock target, expected LED output observed |
| ASIC | GPDK045, 100 MHz target, DRC-clean / LVS-matched core layout |

[Architecture](#architecture) · [Verification](#verification-results) · [FPGA](#fpga-implementation) · [ASIC results](#45-nm-asic-implementation-cadence) · [Run tests](#basic-smoke-regression) · [Cadence reference flow](docs/cadence45/flow/README.md)

## Architecture

```mermaid
flowchart TD
    IM["External instruction memory"] --> IF["IF · PC / fetch"]
    IF --> P1["IF/ID"]
    P1 --> ID["ID · decode / immediates / register read"]
    ID --> P2["ID/EX"]
    P2 --> EX["EX · ALU / branch / address"]
    EX --> P3["EX/MEM"]
    P3 --> MEM["MEM · load/store / byte enables"]
    MEM --> P4["MEM/WB"]
    P4 --> WB["WB · register write / retirement"]
    MEM <-->|"read / write"| DM["External data memory"]
    WB --> RF["32 × 32-bit register file"]
    RF --> ID
    WB -. "WB-to-ID bypass" .-> ID
    P3 -. "EX/MEM forwarding" .-> EX
    P4 -. "MEM/WB forwarding" .-> EX
    EX -. "redirect / flush younger stages" .-> IF
    H["Load-use interlock"] -. "hold PC and IF/ID; bubble ID/EX" .-> IF
    P1 -. "source use" .-> H
    P2 -. "load destination" .-> H
```

Conceptual datapath of the implemented core; dashed lines show forwarding and hazard/control paths. Memory is external, zero-wait and byte-addressed; there are no cache, AXI, CSR or interrupt blocks. See the [processor specification](docs/processor_spec.md) for exact interfaces and behavior.

## 45 nm ASIC implementation (Cadence)

The same five-stage RV32I subset core was implemented through an educational RTL-to-GDSII flow using Cadence Genus, Innovus, Tempus, Conformal, PVS and Xcelium with GPDK045 / GSCLIB045 v4.4.

![Final RV32I layout](docs/cadence45/images/07_final_layout.gif)

| ASIC metric | Result |
|---|---:|
| Clock target | 100 MHz (10 ns) |
| Synthesized cells | 7,315 |
| Synthesized cell area | 19,716.3 µm² |
| Die size | 210 × 209.95 µm |
| Post-ECO Tempus worst setup slack | +1.321 ns |
| Post-ECO Tempus worst hold slack | +0.026 ns |
| Vectorless estimated power | 1.1403 mW |
| Conformal equivalence | PASS — 1,935 points |
| PVS DRC / LVS | 0 violations (572 checks) / MATCH |
| Final gate-level functional smoke | PASS — 37 instructions retired |

A local via ECO resolved the one PVS via-stack violation; equivalence, connectivity, DRC, LVS, timing and functional checks support the final implementation. See [ASIC implementation, stage screenshots, timing corners, assumptions and report excerpts](docs/cadence45/README.md). These are lab tool results at the evaluated conditions, not fabricated silicon measurements or production tapeout signoff.

## Verification results

**The processor and initial verification milestones are complete.** The three-seed expanded UVM regression passed in Vivado 2026.1 XSIM/UVM 1.2 with 225 retirements per seed, 37/37 instruction bins, 12/12 branch condition/outcome bins, reset and hazard crosses covered, and zero UVM warnings/errors/fatals. The workload-specific measured CPI was 1.200, 1.213, and 1.169 for seeds 1, 17, and 20261101 respectively; it excludes reset and empty-pipeline cycles and is not an FPGA or silicon performance result. The Icarus directed suite and 40-step Yosys 0.52/Z3 formal check passed in WSL. A confirmed GitHub Actions regression passed on `main` at commit `dc1e4f3` ([run 52140929595](https://github.com/Krnroyy/rv32i-pipelined-processor/actions/runs/52140929595)), running the portable directed regression and bounded formal checks.


| XSIM/UVM seed | Active pipeline cycles | Retired | Load-use stalls | Redirects | Measured CPI |
|---:|---:|---:|---:|---:|---:|
| 1 | 270 | 225 | 7 | 17 | 1.200 |
| 17 | 273 | 225 | 6 | 19 | 1.213 |
| 20261101 | 263 | 225 | 6 | 14 | 1.169 |

## FPGA implementation

### Core-only synthesis (100 MHz)

The synthesis/timing report flow is available in [`scripts/run_vivado_synthesis.ps1`](scripts/run_vivado_synthesis.ps1). It targets the ZCU104 part and a 10 ns clock by default. It reports post-synthesis estimates only; no placement, routing, board I/O constraints, bitstream, or silicon measurements are included. Vivado 2026.1 synthesis completed successfully for the default target with zero errors. The utilization report shows 1,688 CLB LUTs (0.73%), 1,610 registers (0.35%), 44 CARRY8, 141 F7 muxes, and no BRAM/DSP use. The synthesized timing summary reports WNS=6.161 ns and TNS=0 ns at 100 MHz, with all specified constraints met. These are post-synthesis estimates; placement/routing and board I/O constraints were not applied.

### ZCU104 hardware demo (125 MHz)

An optional ZCU104 board demo wraps the core with a small ROM/RAM and LEDs. The portable Icarus regression passed: the two prior directed tests passed, and the demo passed in 11 cycles with stored values 12 and 13 and LEDs=`D`. Vivado 2026.1 completed place-and-route and generated a bitstream with zero DRC errors. In the final clock-pin-corrected implementation, the router reported estimated WNS=3.777 ns, WHS=0.021 ns, TNS=0 ns, and THS=0 ns against the 8 ns (125 MHz) clock. The reported implementation utilization is 760 CLB LUTs (0.33%), 1,088 registers (0.24%), 22 CARRY8, 64 F7 muxes, and 32 F8 muxes. The programmed board showed the expected LED pattern, `1101` (DS37 off; DS38, DS39, and DS40 on). One input and four outputs have no I/O delay constraints, so this is not complete board I/O timing signoff or a silicon measurement. See [`docs/zcu104_demo.md`](docs/zcu104_demo.md).

## ISA scope

The core supports 37 RV32I integer instructions: arithmetic/logic, byte/halfword/word loads and stores, conditional branches, jumps, and upper immediates. `FENCE`, `ECALL`, and `EBREAK` are intentionally unsupported, so this is described as an **RV32I subset**, not a fully RV32I-compliant implementation. See [`docs/processor_spec.md`](docs/processor_spec.md).

## Documents

- [`docs/cadence45/README.md`](docs/cadence45/README.md): ASIC implementation results, timing corners, stage screenshots, verification and limitations.
- [`docs/cadence45/flow/README.md`](docs/cadence45/flow/README.md): stage-by-stage Cadence reference scripts and reproduction instructions.

- [`docs/processor_spec.md`](docs/processor_spec.md): architecture, exact instruction set, pipeline behavior, memory, reset, alignment, and limits.
- [`docs/test_plan.md`](docs/test_plan.md): reference model, scoreboard, directed/random tests, assertions, coverage, formal, and CI.
- [`docs/milestones.md`](docs/milestones.md): reviewable progress and exit criteria.
- [`docs/tooling.md`](docs/tooling.md): availability checks for PowerShell and WSL.
- [`docs/vivado_synthesis.md`](docs/vivado_synthesis.md): reproducible synthesis/timing estimates and their limits.
- [`docs/zcu104_demo.md`](docs/zcu104_demo.md): board wrapper, demo program, constraints, and run instructions.

## Tool check commands

PowerShell commands: Set-Location to the repository; run `git status --short --branch`; then run `Get-Command git, python, vivado, xvlog, xelab, xsim -ErrorAction SilentlyContinue | Select-Object Name, Source`.

WSL commands:

```bash
cd <path-to-this-repository>
git status --short --branch
for tool in iverilog vvp yosys z3 gtkwave; do
  if command -v "$tool" >/dev/null 2>&1; then
    printf '%-12s %s\n' "$tool" "$(command -v "$tool")"
  else
    printf '%-12s unavailable\n' "$tool"
  fi
done
```

Tool availability varies by installation. Hosted CI runs portable RTL and bounded formal tests; the Vivado and Cadence flows require separately installed, authorized tools.

## Basic smoke regression

From WSL run `bash scripts/run_iverilog.sh`. From PowerShell run the directed XSIM suite with `powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_xsim_smoke.ps1`. The smoke program covers arithmetic/immediate operations, LUI/AUIPC, all five load forms, all three store forms, retirement order, and illegal-instruction stop. `tb_hazard_control` covers forwarding, load-use stalls, branch/jump redirects, and wrong-path suppression; both directed tests also passed in XSIM.

For the UVM reference-model test, use a Vivado 2026.1 PowerShell prompt and run `powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_xsim_uvm.ps1`. It uses UVM 1.2, runs three fixed SystemVerilog seeds using XSIM's `-sv_seed` option, saves a log and WDB waveform per seed, and checks scoreboard, coverage, and safety-check results. This UVM test is simulator-specific; the Icarus script remains the portable directed suite.

## Current verification limits

The earlier baseline UVM seeds retired 148 instructions and generated only R-type, I-type, loads, and stores. The expanded regression passed its three fixed seeds after correcting the model's SRA/SRAI sign-fill handling. Exhaustive boundary values and a complete formal architectural-equivalence proof are not claimed. The bounded formal safety check passed for 40 SMT steps; no unbounded proof is claimed.

## Formal and CI

`scripts/run_formal.sh` passed through 40 SMT steps with the expanded assertions in WSL. GitHub Actions (`.github/workflows/rtl-regression.yml`) has a confirmed pass on commit `dc1e4f3` ([run 52140929595](https://github.com/Krnroyy/rv32i-pipelined-processor/actions/runs/52140929595)) and runs the portable Icarus directed tests and formal job on pushes and pull requests. Hosted CI does not run the Vivado-specific UVM suite. See [`docs/milestones.md`](docs/milestones.md) for run evidence and limits.

<!-- ZCU104-HARDWARE-EVIDENCE -->

| Board overview | PL LED result |
|---|---|
| <img src="docs/images/zcu104-board-overview.jpeg" width="320" alt="ZCU104 board overview"> | <img src="docs/images/zcu104-led-output.jpeg" width="320" alt="ZCU104 PL LED output"> |
| ZCU104 HW-Z1 Rev 1.0 used for the processor demo. | Expected `1101`: DS37 off; DS38, DS39, and DS40 on. |

<!-- /ZCU104-HARDWARE-EVIDENCE -->

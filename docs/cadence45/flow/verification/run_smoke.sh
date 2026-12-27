#!/usr/bin/env bash
set -euo pipefail
: "${LIB44:?source env.sh}" "${OUT:?}" "${RUN:?}" "${REPO_ROOT:?}"
dir="$(mktemp -d "$RUN/reports/gls.XXXXXX")"
(cd "$dir"; xrun -64bit -sv -timescale 1ns/1ps -nospecify -top tb_core_smoke "$LIB44/verilog/slow_vdd1v2_basicCells.v" "$OUT/rv32i_final.v" "$REPO_ROOT/tb/tb_core_smoke.sv" 2>&1 | tee console.log)
! grep -q 'FAIL:' "$dir/console.log"
grep 'PASS:' "$dir/console.log"

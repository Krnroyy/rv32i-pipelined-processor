#!/usr/bin/env bash
set -euo pipefail
: "${RUN:?source env.sh}" "${PVS_DRC_RULE:?}"
gds="${1:?Usage: run_drc.sh /path/to/design.gds}"
test -s "$gds"; test -r "$PVS_DRC_RULE"
dir="$(mktemp -d "$RUN/reports/pvs_drc.XXXXXX")"
(cd "$dir"; pvs -drc -gds "$gds" -top_cell rv32i_core -run_dir "$dir" -log "$dir/pvs.log" "$PVS_DRC_RULE")
grep -E 'Total DRC RuleChecks|Total DRC Results' "$dir/pvs.log"
grep -Eq 'Total DRC Results[[:space:]]*:[[:space:]]*0[[:space:]]*\(0\)' "$dir/pvs.log"
echo "DRC results: $dir; verify normal completion and review the full report"

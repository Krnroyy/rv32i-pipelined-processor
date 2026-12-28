#!/usr/bin/env bash
set -euo pipefail
: "${RUN:?source env.sh}" "${PVS_DRC_RULE:?}"
gds="${1:?Usage: run_drc.sh /path/to/design.gds}"
gds="$(realpath "$gds")"
test -s "$gds"; test -r "$PVS_DRC_RULE"
# Never retain an earlier certification after starting a new DRC attempt.
rm -f -- "$gds.drc.sha256"
before="$(sha256sum "$gds")"
dir="$(mktemp -d "$RUN/reports/pvs_drc.XXXXXX")"
(cd "$dir"; pvs -drc -gds "$gds" -top_cell rv32i_core -run_dir "$dir" -log "$dir/pvs.log" "$PVS_DRC_RULE")
grep -E 'Total DRC RuleChecks|Total DRC Results' "$dir/pvs.log"
grep -Eq 'Total DRC Results[[:space:]]*:[[:space:]]*0[[:space:]]*\(0\)' "$dir/pvs.log"
grep -q 'Design Rule Check Finished Normally' "$dir/pvs.log"
after="$(sha256sum "$gds")"
if [[ "$before" != "$after" ]]; then
    echo "ERROR: GDS changed during DRC" >&2
    exit 1
fi
printf '%s\n' "${after%% *}" > "$gds.drc.sha256"
echo "DRC results: $dir; review the full report"
echo "DRC-clean GDS checksum: $gds.drc.sha256"

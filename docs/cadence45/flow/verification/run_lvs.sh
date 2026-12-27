#!/usr/bin/env bash
set -euo pipefail
: "${FLOW_DIR:?source env.sh}" "${OUT:?}" "${RUN:?}" "${LIB44:?}" "${PVS_LVS_RULE:?}"
test -s "$OUT/rv32i_core.gds"
test -r "$PVS_LVS_RULE"
export LVS="$(mktemp -d "$RUN/reports/pvs_lvs.XXXXXX")"
# Deliberately retain count checks in the historical converter; new layouts may differ.
python3 "$FLOW_DIR/verification/create_lvs_cdl.py" | tee "$LVS/cdl_conversion.rpt"
(cd "$LVS"; pvs -lvs -gds "$OUT/rv32i_core.gds" -top_cell rv32i_core -source_cdl "$LVS/rv32i_source_functional.cdl" -source_top_cell rv32i_core -spice "$LVS/extracted.spice" -run_dir "$LVS" -log "$LVS/pvs.log" "$PVS_LVS_RULE" "$FLOW_DIR/verification/lvs_device_mapping.rul")
grep 'Run Result' "$LVS/pvs.log"
grep -Eq 'Run Result[[:space:]]*:[[:space:]]*MATCH' "$LVS/pvs.log"

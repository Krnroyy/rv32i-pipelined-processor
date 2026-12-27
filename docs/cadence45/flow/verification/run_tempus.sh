#!/usr/bin/env bash
set -euo pipefail
: "${FLOW_DIR:?source env.sh}" "${RUN:?}" "${STA_DIR:?}" "${LIB44:?}" "${OUT:?}"
for f in rv32i_final.v rv32i_final.sdc rv32i_final.spef; do
    test -s "$OUT/$f"
done
for corner in slow fast; do
    export STA_CORNER="$corner"
    mkdir -p "$STA_DIR/$corner"
    (cd "$STA_DIR/$corner"; tempus -files "$FLOW_DIR/verification/tempus_sta.tcl" 2>&1 | tee console.log)
done
echo "Review setup, hold, annotation and constraint reports under $STA_DIR"

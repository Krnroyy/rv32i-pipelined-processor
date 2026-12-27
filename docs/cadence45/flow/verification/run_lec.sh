#!/usr/bin/env bash
set -euo pipefail
: "${FLOW_DIR:?source env.sh}" "${REPO_ROOT:?}" "${LIB44:?}" "${RUN:?}" "${OUT:?}"
netlist="${1:-$OUT/rv32i_final.v}"
lec_dir="$(mktemp -d "$RUN/reports/lec.XXXXXX")"
test -s "$netlist"
export LEC_LOG="$lec_dir/conformal.log" FINAL_NETLIST="$netlist"
python3 - "$FLOW_DIR/verification/equivalence.do.in" "$lec_dir/compare.do" <<'PYCODE'
import os, re, sys
s=open(sys.argv[1]).read()
for name in ("LEC_LOG", "LIB44", "REPO_ROOT", "FINAL_NETLIST"):
    val=os.environ[name]
    if not re.fullmatch(r"[A-Za-z0-9_./+:-]+", val):
        raise ValueError("Unsupported path characters: "+name)
    s=s.replace("@"+name+"@", val)
open(sys.argv[2],"w").write(s)
PYCODE
lec -nogui -dofile "$lec_dir/compare.do"
grep -E 'Compare Results:|Incomplete verification:|Equivalent' "$LEC_LOG"
grep -Eq 'Compare Results:[[:space:]]+PASS' "$LEC_LOG"
echo "Inspect all unmapped points and black boxes in $LEC_LOG"

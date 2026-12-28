#!/usr/bin/env bash
# Source in bash from any directory. Set these paths to your authorized installation.
# Required: LIB44, GDS_MAP, PVS_DRC_RULE, PVS_LVS_RULE.
# Choose a fresh private WORK directory outside the Git repository.
export FLOW_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export REPO_ROOT="$(cd "$FLOW_DIR/../../.." && pwd)"
: "${LIB44:?Set LIB44 to the authorized GSCLIB045 v4.4 directory}"
: "${GDS_MAP:?Set GDS_MAP to the authorized Innovus stream-out map}"
: "${PVS_DRC_RULE:?Set PVS_DRC_RULE to the authorized DRC deck}"
: "${PVS_LVS_RULE:?Set PVS_LVS_RULE to the authorized LVS deck}"
export LIB44 GDS_MAP PVS_DRC_RULE PVS_LVS_RULE
export WORK="${WORK:-$HOME/rv32i-asic-work/$(date +%Y%m%d_%H%M%S)}"
export PD_RUN="$WORK/pd" RUN="$WORK/pd"
export STA_DIR="$RUN/reports/tempus_final"
unset OUT # Select synthesis or the verified final output explicitly.
mkdir -p "$WORK"/{reports,outputs,checkpoints} "$RUN"/{checkpoints,reports,outputs,screenshots} || return 1
mkdir -p "$RUN"/reports/{placement,prects_optimized,cts,postcts_optimized,routing,postroute_ocv,postroute_margin,final,via_eco_trial,final_eco} "$RUN"/outputs/{final,via_eco_trial,final_eco} || return 1
printf 'Private work directory: %s
' "$WORK"

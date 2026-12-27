set lib $::env(LIB44)
set project $::env(FLOW_DIR)/..

create_library_set -name LS_SLOW \
    -timing [list $lib/timing/slow_vdd1v2_basicCells.lib]

create_library_set -name LS_FAST \
    -timing [list $lib/timing/fast_vdd1v2_basicCells.lib]

create_rc_corner -name RC_INITIAL -T 25

create_delay_corner -name DC_SLOW \
    -library_set LS_SLOW \
    -rc_corner RC_INITIAL

create_delay_corner -name DC_FAST \
    -library_set LS_FAST \
    -rc_corner RC_INITIAL

create_constraint_mode -name FUNC \
    -sdc_files [list $project/constraints/rv32i_10ns.sdc]

create_analysis_view -name VIEW_SLOW \
    -constraint_mode FUNC \
    -delay_corner DC_SLOW

create_analysis_view -name VIEW_FAST \
    -constraint_mode FUNC \
    -delay_corner DC_FAST

set_analysis_view \
    -setup {VIEW_SLOW} \
    -hold {VIEW_FAST}

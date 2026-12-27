if {[catch {

    set corner $::env(STA_CORNER)
    set lib $::env(LIB44)
    set RUN $::env(RUN)
    set FINAL $::env(OUT)
    set OUT $::env(STA_DIR)/$corner

    file mkdir $OUT

    puts "===== TIMING CORNER: $corner ====="

    read_lib $lib/timing/${corner}_vdd1v2_basicCells.lib

    puts "===== READING FINAL NETLIST ====="

    read_verilog $FINAL/rv32i_final.v

    set_top_module rv32i_core

    puts "===== READING FINAL CONSTRAINTS ====="

    read_sdc $FINAL/rv32i_final.sdc

    puts "===== READING EXTRACTED PARASITICS ====="

    read_spef $FINAL/rv32i_final.spef

    set_design_mode -process 45

    set_analysis_mode \
        -analysisType onChipVariation \
        -cppr both

    set_propagated_clock [get_clocks core_clock]

    set_delay_cal_mode -SIAware true

    set_si_mode -enable_delay_report true

    report_analysis_mode > $OUT/analysis_mode.rpt

    puts "===== PARASITIC ANNOTATION ====="

    report_annotated_parasitics \
        > $OUT/parasitic_annotation.rpt

    puts "===== TIMING CONSTRAINT CHECK ====="

    check_timing -verbose > $OUT/check_timing.rpt

    puts "===== WORST SETUP PATH ====="

    report_timing -late \
        -max_paths 1 \
        -path_type full_clock \
        -net

    report_timing -late \
        -max_paths 20 \
        -path_type full_clock \
        -net \
        > $OUT/setup.rpt

    puts "===== WORST HOLD PATH ====="

    report_timing -early \
        -max_paths 1 \
        -path_type full_clock \
        -net

    report_timing -early \
        -max_paths 20 \
        -path_type full_clock \
        -net \
        > $OUT/hold.rpt

    puts "===== CORNER COMPLETED: $corner ====="

} err]} {

    puts "TEMPUS FAILED: $err"
    puts $::errorInfo
    exit 1

}

exit

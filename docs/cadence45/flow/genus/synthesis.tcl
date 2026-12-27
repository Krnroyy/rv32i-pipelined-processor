# Genus 20.11; selected no-merge synthesis from genus.cmd2.
if {[catch {

    set tag synth
    cd $::env(WORK)
    if {[file exists outputs/$tag/rv32i_synth.v]} {error "Output already exists"}
    file mkdir checkpoints

    set rd "reports/$tag"
    set od "outputs/$tag"

    file mkdir $rd
    file mkdir $od

    puts "===== LOADING STANDARD-CELL LIBRARY ====="

    set_db library $::env(LIB44)/timing/slow_vdd1v2_basicCells.lib

    set_db use_scan_seqs_for_non_dft false

    puts "===== DISABLING SEQUENTIAL MERGING ====="

    set_db optimize_merge_flops false

    set_db optimize_merge_latches false

    puts "===== OPTIMIZATION SETTINGS ====="

    puts [get_db optimize_merge_flops]
    puts [get_db optimize_merge_latches]

    puts "===== READING RTL ====="

    read_hdl -sv $::env(REPO_ROOT)/rtl/rv32i_core.sv

    elaborate rv32i_core

    check_design

    puts "===== LOADING ORIGINAL SDC ====="

    read_sdc $::env(FLOW_DIR)/../constraints/rv32i_10ns.sdc

    check_timing_intent

    puts "===== GENERIC SYNTHESIS ====="

    syn_generic

    puts "===== TECHNOLOGY MAPPING ====="

    syn_map

    puts "===== FINAL OPTIMIZATION ====="

    syn_opt

    puts "===== GENERATING REPORTS ====="

    report_area > $rd/area.rpt

    report_gates > $rd/gates.rpt

    report_timing_summary > $rd/timing_summary.rpt

    report_timing > $rd/timing.rpt

    report_clocks > $rd/clocks.rpt

    check_design > $rd/check_design.rpt

    check_timing_intent > $rd/timing_intent.rpt

    puts "===== EXPORTING DESIGN ====="

    write_hdl > $od/rv32i_synth.v

    write_sdc > $od/rv32i_synth.sdc

    write_db -design rv32i_core checkpoints/$tag.db

    puts "===== FINAL AREA ====="

    report_area

    puts "===== FINAL TIMING ====="

    report_timing_summary

    puts "===== FINAL CLOCK REPORT ====="

    report_clocks

    puts "===== SYNTHESIS EXPERIMENT COMPLETED ====="

    puts "Reports: $rd"
    puts "Outputs: $od"
    puts "Checkpoint: checkpoints/$tag.db"

} err]} {

    puts "SYNTHESIS ERROR: $err"
    puts $::errorInfo
    exit 1

}
exit

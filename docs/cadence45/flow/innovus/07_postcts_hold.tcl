# Adapted from the successful lab command history. Source in the active Innovus session.
set RUN $::env(PD_RUN)
if {[dbGet top.name] ne "rv32i_core"} {error "Wrong design loaded"}
if {[file exists $RUN/checkpoints/10_postcts_optimized.enc.dat] || [file exists $RUN/checkpoints/10_postcts_optimized.enc]} {error "Checkpoint already exists; use a new run directory"}
setOptMode -holdTargetSlack 0.020
optDesign -postCTS -hold -holdVioData $RUN/reports/postcts_optimized/remaining_hold.rpt
globalNetConnect VDD -type pgpin -pin VDD -all
globalNetConnect VSS -type pgpin -pin VSS -all
checkPlace
timeDesign -postCTS -outDir $RUN/reports/postcts_optimized -prefix rv32i_setup
timeDesign -postCTS -hold -outDir $RUN/reports/postcts_optimized -prefix rv32i_hold
report_ccopt_skew_groups -file $RUN/reports/postcts_optimized/skew_groups.rpt
verifyConnectivity -type special -net VDD
verifyConnectivity -type special -net VSS
verify_drc -check_only special -ignore_trial_route -report $RUN/reports/postcts_optimized/special_drc.rpt
saveDesign $RUN/checkpoints/10_postcts_optimized.enc

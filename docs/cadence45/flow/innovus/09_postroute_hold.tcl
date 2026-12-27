# Adapted from the successful lab command history. Source in the active Innovus session.
set RUN $::env(PD_RUN)
if {[dbGet top.name] ne "rv32i_core"} {error "Wrong design loaded"}
if {[file exists $RUN/checkpoints/14_postroute_margin.enc.dat] || [file exists $RUN/checkpoints/14_postroute_margin.enc]} {error "Checkpoint already exists; use a new run directory"}
setAnalysisMode -analysisType onChipVariation -cppr both
timeDesign -postRoute -outDir $RUN/reports/postroute_ocv -prefix rv32i_setup
timeDesign -postRoute -hold -outDir $RUN/reports/postroute_ocv -prefix rv32i_hold
report_ccopt_clock_trees -file $RUN/reports/postroute_ocv/clock_trees.rpt
report_ccopt_skew_groups -file $RUN/reports/postroute_ocv/skew_groups.rpt
saveDesign -rc $RUN/checkpoints/13_postroute_ocv.enc
setAnalysisMode -analysisType onChipVariation -cppr both
setDelayCalMode -SIAware true
setOptMode -holdTargetSlack 0.030
optDesign -postRoute -hold
globalNetConnect VDD -type pgpin -pin VDD -all
globalNetConnect VSS -type pgpin -pin VSS -all
checkPlace
setExtractRCMode -engine postRoute -effortLevel medium
extractRC
timeDesign -postRoute -outDir $RUN/reports/postroute_margin -prefix rv32i_setup
timeDesign -postRoute -hold -outDir $RUN/reports/postroute_margin -prefix rv32i_hold
verifyConnectivity -type regular
verifyConnectivity -type special -net VDD
verifyConnectivity -type special -net VSS
verify_drc -check_only all -report $RUN/reports/postroute_margin/drc.rpt
saveDesign -rc $RUN/checkpoints/14_postroute_margin.enc

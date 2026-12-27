# Adapted from the successful lab command history. Source in the active Innovus session.
set RUN $::env(PD_RUN)
if {[dbGet top.name] ne "rv32i_core"} {error "Wrong design loaded"}
if {[file exists $RUN/checkpoints/12_routed_rc.enc.dat] || [file exists $RUN/checkpoints/12_routed_rc.enc]} {error "Checkpoint already exists; use a new run directory"}
checkPlace
setNanoRouteMode -routeWithTimingDriven true
routeDesign
saveDesign $RUN/checkpoints/11_routed.enc
verifyConnectivity -type regular
verifyConnectivity -type special -net VDD
verifyConnectivity -type special -net VSS
verify_drc -check_only all -report $RUN/reports/routing/all_drc.rpt
verify_drc -check_only regular -report $RUN/reports/routing/signal_drc.rpt
verify_drc -check_only special -report $RUN/reports/routing/power_drc.rpt
setExtractRCMode -engine postRoute -effortLevel medium
extractRC
timeDesign -postRoute -outDir $RUN/reports/routing -prefix rv32i_setup
timeDesign -postRoute -hold -outDir $RUN/reports/routing -prefix rv32i_hold
reportDesignUtil
saveDesign -rc $RUN/checkpoints/12_routed_rc.enc

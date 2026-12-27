# Adapted from the successful lab command history. Source in the active Innovus session.
set RUN $::env(PD_RUN)
if {[dbGet top.name] ne "rv32i_core"} {error "Wrong design loaded"}
if {[file exists $RUN/checkpoints/17_final_eco.enc.dat] || [file exists $RUN/checkpoints/17_final_eco.enc]} {error "Checkpoint already exists; use a new run directory"}
# Only after independent PVS trial DRC has passed; never reuse an old report.
if {![file readable $RUN/outputs/via_eco_trial/rv32i_core.gds]} {error "Missing trial GDS"}
if {![info exists ::env(ECO_DRC_REVIEWED)] || $::env(ECO_DRC_REVIEWED) ne "1"} {error "Review trial PVS DRC first"}
checkPlace
verifyConnectivity -type regular
verifyConnectivity -type special -net VDD
verifyConnectivity -type special -net VSS
verify_drc -check_only all -report $RUN/reports/final_eco/drc.rpt
setExtractRCMode -engine postRoute -effortLevel medium
extractRC
setAnalysisMode -analysisType onChipVariation -cppr both
timeDesign -postRoute -outDir $RUN/reports/final_eco -prefix rv32i_setup
timeDesign -postRoute -hold -outDir $RUN/reports/final_eco -prefix rv32i_hold
report_power > $RUN/reports/final_eco/power.rpt
saveNetlist $RUN/outputs/final_eco/rv32i_final.v
saveNetlist -phys -includePowerGround -excludeLeafCell $RUN/outputs/final_eco/rv32i_final_physical.v
defOut -floorplan -netlist -routing $RUN/outputs/final_eco/rv32i_final.def
rcOut -spef $RUN/outputs/final_eco/rv32i_final.spef -rc_corner RC_INITIAL
saveDesign -rc $RUN/checkpoints/17_final_eco.enc
file copy $RUN/outputs/via_eco_trial/rv32i_core.gds $RUN/outputs/final_eco/rv32i_core.gds
file copy $::env(FLOW_DIR)/../constraints/rv32i_10ns.sdc $RUN/outputs/final_eco/rv32i_final.sdc

# Adapted from the successful lab command history. Source in the active Innovus session.
set RUN $::env(PD_RUN)
if {[dbGet top.name] ne "rv32i_core"} {error "Wrong design loaded"}
if {[file exists $RUN/checkpoints/16_final_export.enc.dat] || [file exists $RUN/checkpoints/16_final_export.enc]} {error "Checkpoint already exists; use a new run directory"}
addFiller -cell {FILL64 FILL32 FILL16 FILL8 FILL4 FILL2 FILL1} -prefix FILLER -doDRC -markFixed
checkFiller
globalNetConnect VDD -type pgpin -pin VDD -all
globalNetConnect VSS -type pgpin -pin VSS -all
checkPlace
verifyConnectivity -type regular
verifyConnectivity -type special -net VDD
verifyConnectivity -type special -net VSS
verify_drc -check_only all -report $RUN/reports/final/routing_drc.rpt
saveDesign $RUN/checkpoints/15_filled.enc
setAnalysisMode -analysisType onChipVariation -cppr both
setDelayCalMode -SIAware true
setExtractRCMode -engine postRoute -effortLevel medium
extractRC
timeDesign -postRoute -outDir $RUN/reports/final -prefix rv32i_setup
timeDesign -postRoute -hold -outDir $RUN/reports/final -prefix rv32i_hold
report_power > $RUN/reports/final/power.rpt
saveNetlist $RUN/outputs/final/rv32i_final.v
saveNetlist -phys -includePowerGround -excludeLeafCell $RUN/outputs/final/rv32i_final_physical.v
defOut -floorplan -netlist -routing $RUN/outputs/final/rv32i_final.def
rcOut -spef $RUN/outputs/final/rv32i_final.spef -rc_corner RC_INITIAL
saveDesign -rc $RUN/checkpoints/16_final_export.enc
streamOut $RUN/outputs/final/rv32i_core.gds -mapFile $::env(GDS_MAP) -libName RV32I45 -structureName rv32i_core -merge $::env(LIB44)/gds/gsclib045.gds -units 2000 -mode ALL
file copy $::env(FLOW_DIR)/../constraints/rv32i_10ns.sdc $RUN/outputs/final/rv32i_final.sdc

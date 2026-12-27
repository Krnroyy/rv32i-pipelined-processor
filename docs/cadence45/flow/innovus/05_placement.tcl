# Adapted from the successful lab command history. Source in the active Innovus session.
set RUN $::env(PD_RUN)
if {[dbGet top.name] ne "rv32i_core"} {error "Wrong design loaded"}
if {[file exists $RUN/checkpoints/08_prects_ties.enc.dat] || [file exists $RUN/checkpoints/08_prects_ties.enc]} {error "Checkpoint already exists; use a new run directory"}
placeDesign
checkPlace
saveDesign $RUN/checkpoints/06_placed.enc
timeDesign -preCTS -outDir $RUN/reports/placement
reportCongestion
globalNetConnect VDD -type pgpin -pin VDD -all
globalNetConnect VSS -type pgpin -pin VSS -all
verifyConnectivity -type special
checkPlace
checkPinAssignment
reportCongestion -overflow
reportCongestion -hotspot
optDesign -preCTS
checkPlace
timeDesign -preCTS -outDir $RUN/reports/prects_optimized
reportCongestion -overflow
saveDesign $RUN/checkpoints/07_prects_optimized.enc
setTieHiLoMode -cell {TIEHI TIELO} -maxFanout 8 -maxDistance 20
addTieHiLo
globalNetConnect VDD -type pgpin -pin VDD -all
globalNetConnect VSS -type pgpin -pin VSS -all
checkPlace
verifyConnectivity -type special
checkDesign -all
saveDesign $RUN/checkpoints/08_prects_ties.enc

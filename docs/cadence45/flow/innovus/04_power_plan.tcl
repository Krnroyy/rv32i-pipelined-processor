# Adapted from the successful lab command history. Source in the active Innovus session.
set RUN $::env(PD_RUN)
if {[dbGet top.name] ne "rv32i_core"} {error "Wrong design loaded"}
if {[file exists $RUN/checkpoints/05_power_plan.enc.dat] || [file exists $RUN/checkpoints/05_power_plan.enc]} {error "Checkpoint already exists; use a new run directory"}
setDontUse BUFX2 true
setDontUse SDFF4RX1 true
setDontUse SDFF4RX2 true
globalNetConnect VDD -type pgpin -pin VDD -all
globalNetConnect VSS -type pgpin -pin VSS -all
addRing -nets {VDD VSS} -type core_rings -follow core -layer {top Metal5 bottom Metal5 left Metal6 right Metal6} -width 2 -spacing 1 -offset 2
addStripe -nets {VDD VSS} -layer Metal6 -direction vertical -width 1.2 -spacing 1 -set_to_set_distance 30 -start_from left -start_offset 10 -extend_to design_boundary -create_pins 1 -padcore_ring_bottom_layer_limit Metal5 -padcore_ring_top_layer_limit Metal6
addStripe -nets {VDD VSS} -layer Metal5 -direction horizontal -width 1.2 -spacing 1 -set_to_set_distance 30 -start_from bottom -start_offset 10 -padcore_ring_bottom_layer_limit Metal5 -padcore_ring_top_layer_limit Metal6
sroute -nets {VDD VSS} -connect {corePin floatingStripe} -allowJogging 1 -allowLayerChange 1 -layerChangeRange {Metal1 Metal6} -targetViaLayerRange {Metal1 Metal6}
saveDesign $RUN/checkpoints/05_power_plan.enc
verifyConnectivity -type special
checkPinAssignment

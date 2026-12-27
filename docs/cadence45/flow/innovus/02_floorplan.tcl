# Adapted from the successful lab command history. Source in the active Innovus session.
set RUN $::env(PD_RUN)
if {[dbGet top.name] ne "rv32i_core"} {error "Wrong design loaded"}
if {[file exists $RUN/checkpoints/03_floorplan_qrc.enc.dat] || [file exists $RUN/checkpoints/03_floorplan_qrc.enc]} {error "Checkpoint already exists; use a new run directory"}
set qrcfile $::env(LIB44)/qrc/qx/gpdk045.tch
if {![file readable $qrcfile]} {error "Missing QRC technology"}
floorPlan -site CoreSite -d 210 210 10 10 10 10
checkPlace
saveDesign $RUN/checkpoints/02_floorplan_corrected.enc
update_rc_corner  -name RC_INITIAL  -qx_tech_file $qrcfile
report_analysis_views
saveDesign $RUN/checkpoints/03_floorplan_qrc.enc

# Adapted from the successful lab command history. Source in the active Innovus session.
set RUN $::env(PD_RUN)
if {[dbGet top.name] ne "rv32i_core"} {error "Wrong design loaded"}
if {[file exists $RUN/checkpoints/via_eco_trial.enc.dat] || [file exists $RUN/checkpoints/via_eco_trial.enc]} {error "Checkpoint already exists; use a new run directory"}
# Historical repair ONLY. Confirm this same PVS violation on this run before enabling.
if {![info exists ::env(APPLY_HISTORICAL_ECO)] || $::env(APPLY_HISTORICAL_ECO) ne "1"} {
    error "Review PVS marker; set APPLY_HISTORICAL_ECO=1 only after confirming the recorded violation"
}
if {[file exists $RUN/outputs/via_eco_trial/rv32i_core.gds]} {error "Trial already exists"}
set count 0
foreach obj [dbQuery -areas {74.25 48.20 74.80 48.55} -objType viaInst] {
    if {[dbGet $obj.net.name] ne "n_686" || [dbGet $obj.via.name] ne "M6_M5_2x1_HV_W"} {continue}
    set pt [dbGet $obj.pt]
    if {[llength $pt] == 1} {set pt [lindex $pt 0]}
    if {[llength $pt] == 2 && abs([lindex $pt 0]-74.5)<0.0001 && abs([lindex $pt 1]-48.355)<0.0001} {incr count}
}
if {$count != 1} {error "Historical target via not uniquely found; diagnose this run independently"}
editChangeVia -net n_686 -from M6_M5_2x1_HV_W -at {74.5 48.355} -to M6_M5_2x1_HV_E
verifyConnectivity -type regular -net n_686
verifyConnectivity -type regular
verify_drc -check_only all -report $RUN/reports/via_eco_trial/drc.rpt
streamOut $RUN/outputs/via_eco_trial/rv32i_core.gds -mapFile $::env(GDS_MAP) -libName RV32I45 -structureName rv32i_core -merge $::env(LIB44)/gds/gsclib045.gds -units 2000 -mode ALL
saveDesign $RUN/checkpoints/via_eco_trial.enc
puts "Run PVS on the trial GDS before final export."

# Adapted from the successful lab command history. Source in the active Innovus session.
set RUN $::env(PD_RUN)
if {[dbGet top.name] ne "rv32i_core"} {error "Wrong design loaded"}
if {[file exists $RUN/checkpoints/09_cts.enc.dat] || [file exists $RUN/checkpoints/09_cts.enc]} {error "Checkpoint already exists; use a new run directory"}
set_ccopt_property buffer_cells {BUFX12 BUFX3 BUFX4 BUFX6 BUFX8 CLKBUFX12 CLKBUFX3 CLKBUFX4 CLKBUFX6 CLKBUFX8}
set_ccopt_property inverter_cells {CLKINVX1 CLKINVX12 CLKINVX2 CLKINVX3 CLKINVX4 CLKINVX6 CLKINVX8 INVX1 INVX12 INVX2 INVX3 INVX4 INVX6 INVX8}
set_ccopt_property target_skew 50ps
set_ccopt_property target_max_trans 150ps
create_ccopt_clock_tree_spec -file $RUN/rv32i_ccopt.spec
source $RUN/rv32i_ccopt.spec
ccopt_design -cts
report_ccopt_clock_trees -file $RUN/reports/cts/clock_trees.rpt
report_ccopt_skew_groups -file $RUN/reports/cts/skew_groups.rpt
globalNetConnect VDD -type pgpin -pin VDD -all
globalNetConnect VSS -type pgpin -pin VSS -all
checkPlace
timeDesign -postCTS -outDir $RUN/reports/cts -prefix rv32i_setup
timeDesign -postCTS -hold -outDir $RUN/reports/cts -prefix rv32i_hold
verifyConnectivity -type special -net VDD
verifyConnectivity -type special -net VSS
saveDesign $RUN/checkpoints/09_cts.enc

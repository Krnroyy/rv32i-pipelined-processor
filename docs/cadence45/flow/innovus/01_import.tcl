set PROJECT $::env(WORK)
set LIB44 $::env(LIB44)
set TAG synth
set RUN $::env(PD_RUN)

if {[file exists $RUN/checkpoints/01_import.enc.dat] || [file exists $RUN/checkpoints/01_import.enc]} {error "Import checkpoint exists"}
set init_top_cell rv32i_core

set init_verilog [list \
    $PROJECT/outputs/$TAG/rv32i_synth.v]

set init_lef_file [list \
    $LIB44/lef/gsclib045_tech.lef \
    $LIB44/lef/gsclib045_macro.lef]

set init_mmmc_file $::env(FLOW_DIR)/config/mmmc.tcl

set init_pwr_net VDD
set init_gnd_net VSS

setMultiCpuUsage -localCpu 4

puts "===== INITIALIZING RISC-V DESIGN ====="

init_design

setDesignMode -process 45

puts "===== IMPORTED DESIGN ====="

puts "Top module: [dbGet top.name]"

puts "Instances: [llength [dbGet top.insts.name]]"

puts "Ports: [llength [dbGet top.terms.name]]"

puts "===== AVAILABLE PLACEMENT SITES ====="

puts [dbGet head.sites.name]

puts "===== TECHNOLOGY LAYERS ====="

puts [dbGet head.layers.name]

puts "===== MMMC ANALYSIS VIEWS ====="

report_analysis_views

puts "===== SAVING IMPORT CHECKPOINT ====="

saveDesign $RUN/checkpoints/01_import.enc

puts "===== DESIGN IMPORT COMPLETE ====="

puts "Run directory: $RUN"

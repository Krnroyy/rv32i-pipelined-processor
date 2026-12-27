# RISC-V ASIC baseline constraints
# Technology: GSCLIB045 v4.4
# Initial target: 100 MHz

create_clock -name core_clock -period 10.0 \
    -waveform {0.0 5.0} [get_ports clk]

set_clock_uncertainty -setup 0.20 [get_clocks core_clock]
set_clock_uncertainty -hold 0.05 [get_clocks core_clock]

# Input interface groups

set memory_inputs [get_ports {imem_rdata* dmem_rdata*}]
set reset_input [get_ports rst_n]

# Memory input arrival times

set_input_delay -clock core_clock -max 6.0 $memory_inputs
set_input_delay -clock core_clock -min 0.20 $memory_inputs

# Synchronous active-low reset

set_input_delay -clock core_clock -max 2.0 $reset_input
set_input_delay -clock core_clock -min 0.20 $reset_input

# Output interface groups

set memory_outputs [get_ports {
    imem_addr*
    dmem_addr*
    dmem_read
    dmem_write
    dmem_wstrb*
    dmem_wdata*
}]

set observation_outputs [get_ports {retire_* stop*}]

# Memory interface output timing budget

set_output_delay -clock core_clock -max 6.0 $memory_outputs
set_output_delay -clock core_clock -min -0.10 $memory_outputs

# Retirement and status interface timing

set_output_delay -clock core_clock -max 2.0 $observation_outputs
set_output_delay -clock core_clock -min -0.10 $observation_outputs

# External electrical assumptions

set_input_transition 0.10 $memory_inputs
set_input_transition 0.10 $reset_input

set_load 0.02 [all_outputs]

# Timing constraints for spi_top
#
# Reconstructed from the constraint values documented in the project report
# (Table 2.6 and the Genus timing report); the original .sdc file was not kept
# in the project archive.
#   - clock period 10 ns (100 MHz)
#   - input delay 2 ns, output delay 2 ns
#   - clock uncertainty 200 ps
# The Genus timing report also shows a 300 ps ideal clock network latency.

create_clock -name clk -period 10.0 [get_ports clk]
set_clock_uncertainty 0.2 [get_clocks clk]
set_clock_latency     0.3 [get_clocks clk]

set_input_delay  2.0 -clock clk [remove_from_collection [all_inputs] [get_ports clk]]
set_output_delay 2.0 -clock clk [all_outputs]

# Logic synthesis of spi_top with Cadence Genus 15.20 (legacy UI)
# Usage (from the syn/ directory):  genus -f genus_flow.tcl
#
# The command sequence below is the one used in the project (report appendix PL.2.3).
# Only the RTL paths were adapted to this repository layout.
#
# NOTE: the gpdk045 / GPDK_IO libraries are Cadence-licensed and are NOT part of
# this repository. Point the two variables below to your own installation.

# >>> EDIT: library location on your machine (not provided here) <<<
set LIB_DIR  /path/to/gpdk045/timing   ;# directory of the gpdk045 .lib files
set LIB_LIST {WORST_CASE_LIB.lib}       ;# gpdk045 worst-case (wc) timing library
set RTL_DIR  ../rtl

set_attribute lib_search_path $LIB_DIR /
set_attribute library $LIB_LIST /

# Read RTL, elaborate and read constraints
read_hdl [list $RTL_DIR/slave_ctrl.v $RTL_DIR/slave_datapath.v $RTL_DIR/spi_slave.v]
read_hdl [list $RTL_DIR/arduino_cu.v $RTL_DIR/arduino_dp.v $RTL_DIR/spi_arduino.v $RTL_DIR/spi_top.v]
elaborate spi_top
read_sdc spi_top.sdc

# Generic synthesis, then technology mapping to standard cells
synthesize -to_generic
synthesize -to_mapped

# Reports and outputs (netlist + SDC are the inputs of Innovus)
report area          > area.rpt
report power         > power.rpt
report gates         > gates.rpt
report timing        > timing.rpt
check_design -all    > check_design.rpt
write_hdl            > spi_top_netlist.v
write_sdc            > spi_top_out.sdc
gui_show

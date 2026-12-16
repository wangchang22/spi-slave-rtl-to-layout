# QuestaSim / ModelSim: compile, simulate and show the main waveforms.
# Usage (from the sim/ directory):  vsim -do run_questa.do
#   or, in the QuestaSim Transcript:  cd <repo>/sim ; do run_questa.do
# Expected summary at the end of the Transcript:
#   ========== KET QUA: PASS=19 FAIL=1 ==========   (T9 fails on purpose)
quit -sim
if {![file exists work]} { vlib work }
vmap work work

vlog -work work ../rtl/slave_datapath.v
vlog -work work ../rtl/slave_ctrl.v
vlog -work work ../rtl/spi_slave.v
vlog -work work ../rtl/arduino_dp.v
vlog -work work ../rtl/arduino_cu.v
vlog -work work ../rtl/spi_arduino.v
vlog -work work ../rtl/spi_top.v
vlog -work work ../tb/tb_spi.v

vsim -voptargs=+acc work.tb_spi

radix define SLV_ST {
    2'b00 "IDLE",
    2'b01 "LOAD",
    2'b10 "SHIFT",
    2'b11 "BYTE_END",
    -default hex
}

add wave -noupdate sim:/tb_spi/dut/clk
add wave -noupdate sim:/tb_spi/dut/rst_n
add wave -noupdate sim:/tb_spi/dut/start_tx
add wave -noupdate -radix hex sim:/tb_spi/dut/master_tx_byte
add wave -noupdate -radix hex sim:/tb_spi/dut/slave_tx_byte
add wave -noupdate -radix hex sim:/tb_spi/dut/master_rx_byte
add wave -noupdate -radix hex sim:/tb_spi/dut/slave_rx_byte
add wave -noupdate sim:/tb_spi/dut/master_busy
add wave -noupdate sim:/tb_spi/dut/master_done
add wave -noupdate sim:/tb_spi/dut/slave_busy
add wave -noupdate sim:/tb_spi/dut/slave_done
add wave -noupdate sim:/tb_spi/dut/sclk
add wave -noupdate sim:/tb_spi/dut/ss_n
add wave -noupdate sim:/tb_spi/dut/mosi
add wave -noupdate sim:/tb_spi/dut/miso
add wave -noupdate -radix SLV_ST sim:/tb_spi/dut/slave_state
add wave -noupdate -radix hex sim:/tb_spi/dut/slave_inst/dp/rx_shift
add wave -noupdate -radix hex sim:/tb_spi/dut/slave_inst/dp/tx_shift
add wave -noupdate -radix unsigned sim:/tb_spi/dut/slave_inst/dp/bit_cnt

# First 10 us (waveform in docs/images/03_sim_waveform_0_10us.jpg),
# then run the self-checking testbench to the end.
run 10us
wave zoom full
run -all

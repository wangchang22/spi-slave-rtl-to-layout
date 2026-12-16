# Open-source alternative to QuestaSim: Icarus Verilog (tested with iverilog 12.0)
#   make        compile and run the self-checking testbench
#   make clean  remove generated files
RTL := ../rtl/slave_ctrl.v ../rtl/slave_datapath.v ../rtl/spi_slave.v \
       ../rtl/arduino_cu.v ../rtl/arduino_dp.v ../rtl/spi_arduino.v \
       ../rtl/spi_top.v
TB  := ../tb/tb_spi.v

.PHONY: sim clean
sim: tb_spi.vvp
	vvp -n tb_spi.vvp

tb_spi.vvp: $(RTL) $(TB)
	iverilog -g2005 -o $@ $(RTL) $(TB)

clean:
	rm -f tb_spi.vvp *.vcd

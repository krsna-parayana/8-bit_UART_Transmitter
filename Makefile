# Compiler and Simulator
IVERILOG = iverilog
VVP      = vvp
FLAGS    = -g2012

# Target binary and VCD waveform
OUT = sim/uart_tb
VCD = sim/uart.vcd

# Sources
RTL_SRCS = rtl/baud_generator.sv \
           rtl/uart_tx.sv \
           rtl/uart_transmitter.sv

TB_SRCS  = tb/tb_uart_transmitter.sv

.PHONY: all sim clean

all: sim

$(OUT): $(RTL_SRCS) $(TB_SRCS)
	$(IVERILOG) $(FLAGS) -o $(OUT) $(RTL_SRCS) $(TB_SRCS)

sim: $(OUT)
	$(VVP) $(OUT)

clean:
	-rm -f sim/*.vvp sim/*.vcd

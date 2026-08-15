# UART Transmitter with Baud Rate Generator

A modular, parameterized **8-bit UART Transmitter** implemented in SystemVerilog. The project features an FSM-based serial controller, a 10-bit shift register, and an integer clock-divider baud rate generator.

## Overview

This RTL project implements standard **8N1** UART serial transmission:
- **1 Start Bit** (`0`)
- **8 Data Bits** (LSB first)
- **1 Stop Bit** (`1`)

The design uses a 10-bit shift register loaded with `{stop_bit, data[7:0], start_bit}` at the start of transmission and shifts out bits on each baud clock tick.

## Interface Specifications

### Module Signals

| Signal     | Direction | Description                                |
| ---------- | --------- | ------------------------------------------ |
| `clk`      | Input     | System clock input                         |
| `rst`      | Input     | Synchronous active-high reset              |
| `tx_start` | Input     | Pulse high for 1 cycle to begin transmission|
| `data_in`  | Input     | 8-bit parallel input data payload          |
| `tx`       | Output    | Serial UART output line (idle high)        |
| `tx_busy`  | Output    | High during active transmission            |

### Parameters

| Parameter     | Default Value | Description                             |
| ------------- | ------------- | --------------------------------------- |
| `CLK_FREQ_HZ` | `50_000_000`  | System clock frequency in Hz (50 MHz)   |
| `BAUD_RATE`   | `115_200`     | Desired serial baud rate (115200 baud)  |

> **Note on Integer Division**: The baud tick generator calculates the counter limit as `CLK_FREQ_HZ / BAUD_RATE` ($50,000,000 / 115,200 = 434$). The resulting actual baud rate is $115,207.37$ baud (~0.0064% error), well within standard UART receiver tolerance (2–3%).

## Architecture

```text
                 +-------------------+
                 |  Baud Generator   |
clk ----------->|                   |
                 +--------+----------+
                          |
                     baud_tick
                          |
                          v
                 +-------------------+
data_in -------->|                   |
tx_start ------->|     UART TX       |------> tx
                 |     FSM +         |
                 |  10-bit Shift Reg |
                 +-------------------+
                          |
                          v
                       tx_busy
```

## Frame Format

Serial transmission sequence (LSB first):

```text
        8-bit data
      +-------------+
      |             |
---- 0 D0 D1 D2 D3 D4 D5 D6 D7 1 ----
    ^                              ^
  START                           STOP
```

For example, when `data_in = 8'hA5` (`8'b1010_0101`), the transmitted 10-bit stream is:

```text
0 1 0 1 0 0 1 0 1 1
^                 ^
START            STOP
```

## Transmission Rules & Timing

- **Idle-High Line**: `tx` remains high (`1'b1`) when idle or during reset.
- **`tx_start` Behavior**: A 1-cycle pulse on `tx_start` triggers transmission when `tx_busy == 0`. If `tx_start` is asserted while `tx_busy == 1`, the pulse is ignored and ongoing transmission is unaffected.
- **`tx_busy` Flag**: Becomes high on frame start, remains high through start, data, and stop bits, and returns to `0` when idle.

## Simulation & Verification

The project includes a self-checking SystemVerilog testbench (`tb/tb_uart_transmitter.sv`) compatible with **Icarus Verilog**.

### Quick Start using Makefile

Run simulation and generate VCD waveform:

```bash
make sim
```

Clean build outputs:

```bash
make clean
```

### Manual Command Line (Icarus Verilog)

```bash
# Compile SystemVerilog files
iverilog -g2012 -o sim/uart_tb \
    rtl/baud_generator.sv \
    rtl/uart_tx.sv \
    rtl/uart_transmitter.sv \
    tb/tb_uart_transmitter.sv

# Execute simulation
vvp sim/uart_tb
```

### Viewing Waveforms

Open the generated VCD file in GTKWave:

```bash
gtkwave sim/uart.vcd
```

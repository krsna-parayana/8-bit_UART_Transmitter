# UART Transmitter Architecture

This document describes the architectural details of the 8-bit UART transmitter RTL implementation.

## 1. Top-Level Module (`uart_transmitter`)

The top-level module integrates:
- `baud_generator`: Generates single-cycle timing ticks (`baud_tick`) at the configured baud rate.
- `uart_tx`: Implements the 10-bit frame shift register, finite state machine (FSM), and line status logic.

## 2. Parameterized Baud Rate Generator (`baud_generator`)

The baud rate generator uses an integer counter to divide the system clock:

$$\text{BAUD\_LIMIT} = \lfloor \frac{\text{CLK\_FREQ\_HZ}}{\text{BAUD\_RATE}} \rfloor$$

- Default parameters: `CLK_FREQ_HZ = 50_000_000` (50 MHz), `BAUD_RATE = 115_200`.
- Count limit: $50,000,000 / 115,200 = 434$ clock cycles per bit period.
- Produces a 1-clock-cycle pulse (`baud_tick`) every 434 system clock cycles.
- Resulting actual baud rate: 115,207.37 baud (~0.0064% error, well within standard 2–3% UART tolerance).

## 3. UART Transmission Controller (`uart_tx`)

### 10-bit Frame Structure

The UART line operates in standard **8N1** format (8 data bits, no parity, 1 stop bit).

```text
+----------+--------------------+----------+
| Stop Bit |      Data[7:0]     | Start Bit|
|  (1'b1)  | 8-bit Data Payload |  (1'b0)  |
+----------+--------------------+----------+
   Bit 9         Bits [8:1]        Bit 0
```

- When transmission starts, the 10-bit frame `{1'b1, data_in[7:0], 1'b0}` is loaded into the shift register.
- Transmission occurs **LSB first** (Bit 0 `start`, followed by `data[0]..data[7]`, ending with `stop`).

### FSM State Machine

```text
         +------+
         | IDLE | <-----------------------+
         +------+                         |
            |                             |
            | tx_start == 1               |
            v                             |
        +-------+                         |
        | START |                         |
        +-------+                         |
            |                             |
            | baud_tick == 1              |
            v                             |
        +-------+                         |
        | DATA  | (8 iterations)          |
        +-------+                         |
            |                             |
            | bit_index == 7 & baud_tick  |
            v                             |
        +-------+                         |
        | STOP  | ------------------------+
        +-------+   baud_tick == 1
```

- **IDLE**: Line `tx = 1`, `tx_busy = 0`. Waits for `tx_start`.
- **START**: Line `tx = 0` (start bit). Holds for 1 baud period.
- **DATA**: Line `tx = shift_reg[0]` (`data_in[0]..data_in[7]`). Shifts right every `baud_tick` for 8 baud periods.
- **STOP**: Line `tx = 1` (stop bit). Holds for 1 baud period, then transitions back to `IDLE`.

### Signal Control & Edge Cases

- **Idle-High Line**: `tx` remains logic high (`1'b1`) whenever the transmitter is in reset or idle.
- **`tx_busy` Signal**: Driven high (`1'b1`) on the first clock cycle after `tx_start` is accepted, remains continuously high throughout start, data, and stop bits, and drops to `1'b0` only when returning to `IDLE`.
- **`tx_start` While Busy**: `tx_start` pulses are only evaluated during the `IDLE` state. Any `tx_start` assertion while `tx_busy == 1` is ignored without corrupting ongoing frame data.

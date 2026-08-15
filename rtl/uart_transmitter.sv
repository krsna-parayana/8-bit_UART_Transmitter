module uart_transmitter #(
    parameter int CLK_FREQ_HZ = 50_000_000,
    parameter int BAUD_RATE   = 115_200
)(
    input  logic       clk,
    input  logic       rst,
    input  logic       tx_start,
    input  logic [7:0] data_in,
    output logic       tx,
    output logic       tx_busy
);

    logic baud_tick;
    logic baud_clear;

    baud_generator #(
        .CLK_FREQ_HZ(CLK_FREQ_HZ),
        .BAUD_RATE(BAUD_RATE)
    ) u_baud_gen (
        .clk       (clk),
        .rst       (rst),
        .clear     (baud_clear),
        .baud_tick (baud_tick)
    );

    uart_tx u_uart_tx (
        .clk        (clk),
        .rst        (rst),
        .tx_start   (tx_start),
        .data_in    (data_in),
        .baud_tick  (baud_tick),
        .tx         (tx),
        .tx_busy    (tx_busy),
        .baud_clear (baud_clear)
    );

endmodule

module uart_tx (
    input  logic       clk,
    input  logic       rst,
    input  logic       tx_start,
    input  logic [7:0] data_in,
    input  logic       baud_tick,
    output logic       tx,
    output logic       tx_busy,
    output logic       baud_clear
);

    typedef enum logic [1:0] {
        IDLE  = 2'b00,
        START = 2'b01,
        DATA  = 2'b10,
        STOP  = 2'b11
    } state_t;

    state_t state;
    logic [9:0] shift_reg;
    logic [2:0] bit_index;

    // LSB of frame is transmitted; idle line remains high (1'b1)
    assign tx = (state == IDLE) ? 1'b1 : shift_reg[0];

    // Hold baud generator counter clear when idle and no start trigger
    assign baud_clear = (state == IDLE) && !tx_start;

    always_ff @(posedge clk) begin
        if (rst) begin
            state     <= IDLE;
            tx_busy   <= 1'b0;
            shift_reg <= 10'h3FF;
            bit_index <= 3'd0;
        end else begin
            case (state)
                IDLE: begin
                    tx_busy <= 1'b0;
                    if (tx_start) begin
                        // 10-bit frame layout: {stop_bit (1), data[7:0], start_bit (0)}
                        shift_reg <= {1'b1, data_in, 1'b0};
                        tx_busy   <= 1'b1;
                        state     <= START;
                    end
                end

                START: begin
                    tx_busy <= 1'b1;
                    if (baud_tick) begin
                        shift_reg <= {1'b1, shift_reg[9:1]};
                        bit_index <= 3'd0;
                        state     <= DATA;
                    end
                end

                DATA: begin
                    tx_busy <= 1'b1;
                    if (baud_tick) begin
                        shift_reg <= {1'b1, shift_reg[9:1]};
                        if (bit_index == 3'd7) begin
                            state <= STOP;
                        end else begin
                            bit_index <= bit_index + 1'b1;
                        end
                    end
                end

                STOP: begin
                    tx_busy <= 1'b1;
                    if (baud_tick) begin
                        tx_busy <= 1'b0;
                        state   <= IDLE;
                    end
                end

                default: begin
                    state <= IDLE;
                end
            endcase
        end
    end

endmodule

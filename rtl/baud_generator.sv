module baud_generator #(
    parameter int CLK_FREQ_HZ = 50_000_000,
    parameter int BAUD_RATE   = 115_200
)(
    input  logic clk,
    input  logic rst,
    input  logic clear,
    output logic baud_tick
);

    localparam int BAUD_LIMIT = CLK_FREQ_HZ / BAUD_RATE;
    localparam int CNT_WIDTH  = $clog2(BAUD_LIMIT);

    logic [CNT_WIDTH-1:0] counter;

    always_ff @(posedge clk) begin
        if (rst || clear) begin
            counter   <= '0;
            baud_tick <= 1'b0;
        end else begin
            if (counter == BAUD_LIMIT - 1) begin
                counter   <= '0;
                baud_tick <= 1'b1;
            end else begin
                counter   <= counter + 1'b1;
                baud_tick <= 1'b0;
            end
        end
    end

endmodule

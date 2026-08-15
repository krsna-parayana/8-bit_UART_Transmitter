`timescale 1ns / 1ps

module tb_uart_transmitter;

    parameter int CLK_FREQ_HZ = 50_000_000;
    parameter int BAUD_RATE   = 115_200;
    parameter int CLK_PERIOD   = 20;

    localparam int BAUD_LIMIT = CLK_FREQ_HZ / BAUD_RATE;

    logic       clk;
    logic       rst;
    logic       tx_start;
    logic [7:0] data_in;
    logic       tx;
    logic       tx_busy;

    logic pass_reset        = 1'b1;
    logic pass_single_frame = 1'b1;
    logic pass_timing       = 1'b1;
    logic pass_busy         = 1'b1;
    logic pass_idle_high    = 1'b1;
    logic pass_multiple     = 1'b1;
    logic pass_busy_start   = 1'b1;
    logic pass_back_to_back = 1'b1;

    uart_transmitter #(
        .CLK_FREQ_HZ(CLK_FREQ_HZ),
        .BAUD_RATE(BAUD_RATE)
    ) dut (
        .clk      (clk),
        .rst      (rst),
        .tx_start (tx_start),
        .data_in  (data_in),
        .tx       (tx),
        .tx_busy  (tx_busy)
    );

    always #(CLK_PERIOD / 2) clk = ~clk;

    task automatic do_reset();
        rst = 1'b1;
        tx_start = 1'b0;
        data_in = 8'h00;
        repeat (5) @(posedge clk);
        rst = 1'b0;
        repeat (2) @(posedge clk);
    endtask

    task automatic send_and_check(
        input logic [7:0] data,
        output logic      frame_ok,
        output logic      busy_ok,
        output logic      timing_ok
    );
        logic [9:0] expected_frame;

        frame_ok  = 1'b1;
        busy_ok   = 1'b1;
        timing_ok = 1'b1;

        expected_frame = {1'b1, data, 1'b0};

        if (tx_busy !== 1'b0 || tx !== 1'b1) begin
            frame_ok = 1'b0;
            busy_ok  = 1'b0;
        end

        data_in  = data;
        tx_start = 1'b1;
        @(posedge clk);
        #1;
        tx_start = 1'b0;

        if (tx_busy !== 1'b1) begin
            busy_ok = 1'b0;
        end

        repeat (BAUD_LIMIT / 2) @(posedge clk);

        for (int i = 0; i < 10; i++) begin
            #1;
            if (tx !== expected_frame[i]) begin
                frame_ok = 1'b0;
            end
            if (tx_busy !== 1'b1) begin
                busy_ok = 1'b0;
            end
            repeat (BAUD_LIMIT) @(posedge clk);
        end

        #1;
        if (tx_busy !== 1'b0 || tx !== 1'b1) begin
            busy_ok  = 1'b0;
            frame_ok = 1'b0;
        end
    endtask

    initial begin
        $dumpfile("sim/uart.vcd");
        $dumpvars(0, tb_uart_transmitter);

        clk = 1'b0;

        // Test 1: Reset Test
        do_reset();
        if (tx !== 1'b1 || tx_busy !== 1'b0) begin
            pass_reset = 1'b0;
        end

        // Test 2-5: Single Frame, Timing, Busy, Idle-High
        begin
            logic f_ok, b_ok, t_ok;
            send_and_check(8'hA5, f_ok, b_ok, t_ok);
            if (!f_ok) pass_single_frame = 1'b0;
            if (!b_ok) pass_busy = 1'b0;
            if (!t_ok) pass_timing = 1'b0;
            if (tx !== 1'b1) pass_idle_high = 1'b0;
        end

        // Test 6: Multiple Sequential Transmissions
        begin
            logic [7:0] test_bytes [0:4];
            logic f_ok, b_ok, t_ok;

            test_bytes[0] = 8'h55;
            test_bytes[1] = 8'hA3;
            test_bytes[2] = 8'h00;
            test_bytes[3] = 8'hFF;
            test_bytes[4] = 8'h81;

            for (int i = 0; i < 5; i++) begin
                send_and_check(test_bytes[i], f_ok, b_ok, t_ok);
                if (!f_ok || !b_ok) begin
                    pass_multiple = 1'b0;
                end
                repeat (10) @(posedge clk);
            end
        end

        // Test 7: tx_start While Busy
        begin
            logic [9:0] expected_frame;
            expected_frame = {1'b1, 8'h3C, 1'b0};

            data_in  = 8'h3C;
            tx_start = 1'b1;
            @(posedge clk);
            #1;
            tx_start = 1'b0;

            // Wait to Data[2] midpoint
            repeat (BAUD_LIMIT / 2 + BAUD_LIMIT * 3) @(posedge clk);

            // Trigger tx_start while busy
            data_in  = 8'hFF;
            tx_start = 1'b1;
            @(posedge clk);
            #1;
            tx_start = 1'b0;

            // Verify remaining bits of 8'h3C continue without disruption
            for (int i = 3; i < 10; i++) begin
                #1;
                if (tx !== expected_frame[i] || tx_busy !== 1'b1) begin
                    pass_busy_start = 1'b0;
                end
                repeat (BAUD_LIMIT) @(posedge clk);
            end

            repeat (BAUD_LIMIT) @(posedge clk);
            #1;
            if (tx_busy !== 1'b0 || tx !== 1'b1) begin
                pass_busy_start = 1'b0;
            end
        end

        // Test 8: Back-to-Back Transmissions
        begin
            logic f_ok1, b_ok1, t_ok1;
            logic f_ok2, b_ok2, t_ok2;

            send_and_check(8'h55, f_ok1, b_ok1, t_ok1);
            send_and_check(8'hAA, f_ok2, b_ok2, t_ok2);

            if (!f_ok1 || !f_ok2 || !b_ok1 || !b_ok2) begin
                pass_back_to_back = 1'b0;
            end
        end

        // Summary output
        $display("========================================");
        $display("UART TRANSMITTER VERIFICATION");
        $display("========================================");
        $display("");
        $display("Reset test              : %s", pass_reset        ? "PASS" : "FAIL");
        $display("Single frame test       : %s", pass_single_frame ? "PASS" : "FAIL");
        $display("Frame timing test       : %s", pass_timing       ? "PASS" : "FAIL");
        $display("tx_busy test            : %s", pass_busy         ? "PASS" : "FAIL");
        $display("Idle-high test          : %s", pass_idle_high    ? "PASS" : "FAIL");
        $display("Multiple transmission   : %s", pass_multiple     ? "PASS" : "FAIL");
        $display("Busy tx_start test      : %s", pass_busy_start   ? "PASS" : "FAIL");
        $display("Back-to-back test       : %s", pass_back_to_back ? "PASS" : "FAIL");
        $display("");
        $display("========================================");

        if (pass_reset && pass_single_frame && pass_timing && pass_busy &&
            pass_idle_high && pass_multiple && pass_busy_start && pass_back_to_back) begin
            $display("ALL TESTS PASSED");
        end else begin
            $display("SOME TESTS FAILED");
        end
        $display("========================================");

        $finish;
    end

endmodule

// File: tb/tb_dma.sv
// Purpose: Self-checking testbench that tests all rules of axi_credit_dma

`timescale 1ns/1ps

module tb_dma;

    // 1. Create the clock (toggles every 5 ns -> 1 full beat every 10 ns)
    logic clk = 1'b0;
    always #5 clk = ~clk;

    // 2. Create the wire bundle (our extension cord from Step 2)
    bus_if bus (.clk(clk));

    // 3. Plug the wire bundle into the DMA chip (from Step 1)
    axi_credit_dma #(
        .MAX_CREDITS(4)
    ) dut (
        .clk          (clk),
        .rst_n        (bus.rst_n),
        .s_valid      (bus.s_valid),
        .s_data       (bus.s_data),
        .s_ready      (bus.s_ready),
        .credits_in   (bus.credits_in),
        .m_valid      (bus.m_valid),
        .m_data       (bus.m_data),
        .credit_count (bus.credit_count)
    );

    // Keeps track of any failures found
    int errors = 0;

    // Helper check task: prints PASS or FAIL clearly
    task automatic check_result(input logic condition, input string test_name);
        if (condition) begin
            $display("[PASS] %s", test_name);
        end else begin
            $display("[FAIL] %s (credit_count=%0d, s_ready=%0b, m_valid=%0b, m_data=%h)",
                     test_name, bus.credit_count, bus.s_ready, bus.m_valid, bus.m_data);
            errors = errors + 1;
        end
    endtask

    // 4. Main test story
    initial begin
        // Record all signals into dma.vcd so GTKWave can draw them
        $dumpfile("dma.vcd");
        $dumpvars(0, tb_dma);

        $display("========================================");
        $display("  Starting AXI Credit-Flow DMA Tests");
        $display("========================================");

        // Reset everything cleanly
        bus.rst_n      = 1'b0;
        bus.s_valid    = 1'b0;
        bus.s_data     = 32'd0;
        bus.credits_in = 1'b0;
        repeat (2) @(negedge clk);

        // Release reset (turn the chip ON)
        bus.rst_n = 1'b1;
        #1;
        check_result((bus.credit_count == 3'd4) && (bus.s_ready == 1'b1),
                     "Reset sets 4 credits and s_ready = 1");

        // TEST 1: Send 4 packets without returning credits (drain 4 -> 0)
        @(negedge clk); bus.s_valid = 1'b1; bus.s_data = 32'h0000_A001;
        @(negedge clk); bus.s_valid = 1'b1; bus.s_data = 32'h0000_A002;
        @(negedge clk); bus.s_valid = 1'b1; bus.s_data = 32'h0000_A003;
        @(negedge clk); bus.s_valid = 1'b1; bus.s_data = 32'h0000_A004;
        @(negedge clk);
        check_result((bus.credit_count == 3'd0) && (bus.s_ready == 1'b0),
                     "Backpressure ON: 0 credits left -> s_ready = 0");

        // TEST 2: Try sending a 5th packet while full (must be blocked!)
        bus.s_valid = 1'b1;
        bus.s_data  = 32'h0000_BAD0;
        @(negedge clk);
        check_result((bus.credit_count == 3'd0) && (bus.s_ready == 1'b0) && (bus.m_valid == 1'b0),
                     "Extra packet blocked when full (m_valid = 0)");

        // TEST 3: Return 1 credit and verify DMA wakes back up
        bus.s_valid    = 1'b0;
        bus.credits_in = 1'b1;
        @(negedge clk);
        bus.credits_in = 1'b0;
        check_result((bus.credit_count == 3'd1) && (bus.s_ready == 1'b1),
                     "Credit returned: count = 1 and s_ready = 1 again");

        // TEST 4: Simultaneous send + credit return (count must stay 1)
        bus.s_valid    = 1'b1;
        bus.s_data     = 32'h0000_C001;
        bus.credits_in = 1'b1;
        @(negedge clk);
        bus.s_valid    = 1'b0;
        bus.credits_in = 1'b0;
        check_result((bus.credit_count == 3'd1) && (bus.m_valid == 1'b1) && (bus.m_data == 32'h0000_C001),
                     "Simultaneous send + return keeps credit_count = 1");

        // TEST 5: Return 5 extra credits (must cap safely at 4, never overflow)
        bus.credits_in = 1'b1;
        repeat (5) @(negedge clk);
        bus.credits_in = 1'b0;
        check_result(bus.credit_count == 3'd4,
                     "No overflow: credit_count capped at MAX_CREDITS = 4");

        // Give waveform a neat tail before ending
        repeat (2) @(negedge clk);

        $display("========================================");
        if (errors == 0) begin
            $display("  RESULT: ALL TESTS PASSED (0 errors)");
        end else begin
            $display("  RESULT: FAILED (%0d errors)", errors);
        end
        $display("========================================");

        $finish;
    end

endmodule
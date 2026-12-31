`timescale 1ns / 1ps

module tb_cpu;

    // Testbench Signals
    reg        clk;
    reg        rst;
    wire [3:0] pc_out;
    wire [3:0] acc_out;
    wire       zero_out;
    wire       carry_out;
    wire       halted;
    wire [1:0] state_out;

    // Error counter & cycle tracker
    integer errors = 0;
    integer cycle  = 0;

    // Instantiate Design Under Test (DUT)
    cpu_top dut (
        .clk       (clk),
        .rst       (rst),
        .pc_out    (pc_out),
        .acc_out   (acc_out),
        .zero_out  (zero_out),
        .carry_out (carry_out),
        .halted    (halted),
        .state_out (state_out)
    );

    // 100 MHz Clock Generation (10 ns period)
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Continuous Monitor: Trap Detector & Cycle Counter
    always @(posedge clk) begin
        if (!rst) begin
            cycle = cycle + 1;

            // Log every EXECUTE state (state_out == 2'b10) for clean debug trace
            if (state_out == 2'b10) begin
                $display("[TRACE] Cycle %0d | PC=%0d | ACC=%0d | Z=%b | C=%b",
                         cycle, pc_out, acc_out, zero_out, carry_out);
            end

            // Trap Check: PC must NEVER reach Address 4 (LOAD 15 trap)
            if (pc_out == 4'd4) begin
                $display("[FAIL] Trap instruction hit at PC=4! JZ branch failed.");
                errors = errors + 1;
            end
        end
    end

    // Main Directed Test Sequence
    initial begin
        $display("==================================================");
        $display("  4-Bit Microprocessor Self-Checking Verification ");
        $display("==================================================");

        // 1. Apply Synchronous Reset for 2 clock cycles
        rst = 1'b1;
        repeat (2) @(posedge clk);
        #1; // Small delay to sample post-clock outputs

        // Check Reset State
        if (pc_out !== 4'd0 || acc_out !== 4'd0 || halted !== 1'b0) begin
            $display("[FAIL] Reset check failed! PC=%0d, ACC=%0d, HALTED=%b",
                     pc_out, acc_out, halted);
            errors = errors + 1;
        end else begin
            $display("[PASS] Reset check passed: PC=0, ACC=0, HALTED=0");
        end

        // 2. Release Reset and Wait for HALT (with 100-cycle Watchdog Timeout)
        @(negedge clk);
        rst = 1'b0;

        fork
            begin
                wait (halted === 1'b1);
                @(posedge clk);
                #1;
            end
            begin
                repeat (100) @(posedge clk);
                $display("[FAIL] Watchdog timeout! CPU did not halt within 100 cycles.");
                errors = errors + 1;
                $finish;
            end
        join_any
        disable fork;

        // 3. Final Golden Reference Check
        if (acc_out === 4'd10 && pc_out === 4'd7 && halted === 1'b1) begin
            $display("[PASS] Final state verified: ACC=%0d (exp 10), PC=%0d (exp 7), HALTED=%b",
                     acc_out, pc_out, halted);
        end else begin
            $display("[FAIL] Final state mismatch! Got ACC=%0d, PC=%0d, HALTED=%b | Exp ACC=10, PC=7, HALTED=1",
                     acc_out, pc_out, halted);
            errors = errors + 1;
        end

        // 4. Final Verdict
        $display("==================================================");
        if (errors == 0)
            $display("[PASS] ALL TESTS PASSED (%0d cycles, 0 errors)", cycle);
        else
            $display("[FAIL] SIMULATION FAILED WITH %0d ERROR(S)", errors);
        $display("==================================================");

        $finish;
    end

endmodule

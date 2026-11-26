`timescale 1ns / 1ps
// Course project Task 2a - testbench for task2a.mem (recursive factorial)
//
// On the board each value stays on the LEDs for ~1 s (499,968 delay passes at
// 1 MHz). To keep the simulation short, the delay constant at address 0xB0
// (addi t0, x0, 1953) is replaced with addi t0, x0, 1. Nothing else changes.
//
// Checks: the LEDs show (n << 13) | n! for n = 1..7 and then start again,
// the half-word table written by sh, the stack frames the recursion left in
// memory, and sp back at 512.

module task2a_tb;

    reg         clk, rst;
    reg  [15:0] switches;
    wire [15:0] leds;

    integer errors = 0;
    integer k      = 0;
    reg  [15:0] seen [0:7];

    TopLevelProcessor dut(
        .clk      (clk),
        .rst      (rst),
        .switches (switches),
        .leds     (leds)
    );

    always #5 clk = ~clk;

    // record the first 8 values shown on the LEDs (after reset)
    always @(leds) if (!rst && k < 8) begin
        seen[k] = leds;
        $display("%8t  LEDs = %h   n = %0d   n! = %0d", $time, leds, leds[15:13], leds[12:0]);
        k = k + 1;
    end

    task checkWord(input [31:0] actual, input [31:0] expected, input [8*34:1] what);
        begin
            if (actual !== expected) begin
                $display("FAIL  %0s = %h, expected %h", what, actual, expected);
                errors = errors + 1;
            end else
                $display("PASS  %0s = %h", what, actual);
        end
    endtask

    initial begin
        $readmemh("task2a.mem", dut.u_imem.memory);
        dut.u_imem.memory[44] = 32'h00100293;         // addi t0, x0, 1 (short delay)

        clk = 0; rst = 1; switches = 16'd0;
        #20 rst = 0;

        wait (k == 8);
        #10;

        $display("--- LED sequence ---");
        checkWord(seen[0], 16'h2001, "n=1  1! = 1");
        checkWord(seen[1], 16'h4002, "n=2  2! = 2");
        checkWord(seen[2], 16'h6006, "n=3  3! = 6");
        checkWord(seen[3], 16'h8018, "n=4  4! = 24");
        checkWord(seen[4], 16'ha078, "n=5  5! = 120");
        checkWord(seen[5], 16'hc2d0, "n=6  6! = 720");
        checkWord(seen[6], 16'hf3b0, "n=7  7! = 5040");
        checkWord(seen[7], 16'h2001, "repeats from n=1");

        $display("--- half-word table written by sh (byte 256 = word 64) ---");
        checkWord(dut.u_memSystem.u_dmem.memory[64], 32'h00020001, "word 64 = {2!, 1!}");
        checkWord(dut.u_memSystem.u_dmem.memory[65], 32'h00180006, "word 65 = {4!, 3!}");
        checkWord(dut.u_memSystem.u_dmem.memory[66], 32'h02d00078, "word 66 = {6!, 5!}");
        checkWord(dut.u_memSystem.u_dmem.memory[67], 32'h000013b0, "word 67 = {0, 7!}");

        $display("--- stack frames left by FACT(7) ---");
        checkWord(dut.u_memSystem.u_dmem.memory[127], 32'h0000001c, "byte 508: ra into CALC_LOOP");
        checkWord(dut.u_memSystem.u_dmem.memory[126], 32'd7,        "byte 504: n = 7");
        checkWord(dut.u_memSystem.u_dmem.memory[125], 32'h00000078, "byte 500: ra into FACT");
        checkWord(dut.u_memSystem.u_dmem.memory[124], 32'd6,        "byte 496: n = 6");
        checkWord(dut.u_regFile.regfile[2],          32'd512,      "sp restored");

        if (errors == 0) $display("ALL TASK 2A TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

endmodule

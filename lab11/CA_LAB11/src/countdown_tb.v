`timescale 1ns / 1ps
// Course project Task 1 - testbench for the board program (program.mem,
// the Lab 10 countdown FSM with jal / jalr subroutines and a stack frame)
//
// On the board each count lasts ~1 s (499,968 delay passes at 1 MHz). That is
// far too long to simulate, so after loading program.mem the testbench
// replaces the delay constant at address 0x58 (addi t0, x0, 1953) with
// addi t0, x0, 3, giving 768 passes (~1,550 cycles) per count. Nothing else in
// the program is changed.
//
// Checks: waiting while switches = 0, capture and countdown to 0, switches
// ignored during the countdown, return to waiting, the stack frame written
// by COUNTDOWN (saved ra and s0) and sp restored, and reset mid-count.

module countdown_tb;

    reg         clk, rst;
    reg  [15:0] switches;
    wire [15:0] leds;

    integer errors = 0;

    TopLevelProcessor dut(
        .clk      (clk),
        .rst      (rst),
        .switches (switches),
        .leds     (leds)
    );

    always #5 clk = ~clk;

    localparam COUNT_T = 1600 * 10;     // a little over one count, in ns

    // print every LED change so the countdown sequence is visible
    always @(leds) $display("%8t  LEDs = %0d", $time, leds);

    task check(input [15:0] expected, input [8*30:1] what);
        begin
            if (leds !== expected) begin
                $display("FAIL  %0s: LEDs = %0d, expected %0d", what, leds, expected);
                errors = errors + 1;
            end else
                $display("PASS  %0s: LEDs = %0d", what, leds);
        end
    endtask

    task checkWord(input [31:0] actual, input [31:0] expected, input [8*30:1] what);
        begin
            if (actual !== expected) begin
                $display("FAIL  %0s = %h, expected %h", what, actual, expected);
                errors = errors + 1;
            end else
                $display("PASS  %0s = %h", what, actual);
        end
    endtask

    initial begin
        $readmemh("program.mem", dut.u_imem.memory);
        dut.u_imem.memory[22] = 32'h00300293;         // addi t0, x0, 3 (short delay)

        clk = 0; rst = 1; switches = 16'd0;
        #20 rst = 0;

        // 1. INPUT_WAIT: switches at zero, nothing happens
        #(COUNT_T);
        check(16'd0, "waiting, switches = 0");

        // 2. capture 3 and count down; switches changed mid-count are ignored
        switches = 16'd3;
        #(COUNT_T / 2);
        check(16'd3, "captured 3");
        switches = 16'd9;                              // must be ignored
        #(COUNT_T);
        check(16'd2, "count 2 (9 ignored)");
        switches = 16'd0;                              // stop after this run
        #(COUNT_T);
        check(16'd1, "count 1");
        #(COUNT_T);
        check(16'd0, "count 0");

        // 3. back in INPUT_WAIT; COUNTDOWN's stack frame is still in memory
        #(COUNT_T * 2);
        check(16'd0, "waiting again");
        checkWord(dut.u_memSystem.u_dmem.memory[127], 32'h0000001c, "saved ra (byte 508)");
        checkWord(dut.u_memSystem.u_dmem.memory[126], 32'h00000000, "saved s0 (byte 504)");
        checkWord(dut.u_regFile.regfile[2], 32'd512, "sp restored");

        // 4. reset during a countdown
        switches = 16'd6;
        #(COUNT_T * 2);
        rst = 1; #30;
        check(16'd0, "LEDs cleared by reset");
        switches = 16'd0;
        rst = 0;
        #(COUNT_T);
        check(16'd0, "waiting after reset");

        if (errors == 0) $display("ALL COUNTDOWN TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

endmodule

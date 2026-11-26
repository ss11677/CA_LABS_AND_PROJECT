`timescale 1ns / 1ps
// Lab 11 Task 2 - Testbench for the single-cycle processor
// Loads test.mem (every-instruction test program) into instruction memory, runs it, then checks the
// register file, data memory and the LED output.

module TopLevelProcessor_tb;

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

    initial $readmemh("test.mem", dut.u_imem.memory);

    // one line per cycle: what is executing and what is written back
    always @(posedge clk) if (!rst)
        $display("%4t  PC=%h  inst=%h  ALU=%h  RegWrite=%b rd=x%0d  WB=%h  PCSrc=%b  LEDs=%h",
                 $time, dut.PC, dut.instruction, dut.ALUResult,
                 dut.RegWrite, dut.rd, dut.WriteBackData, dut.PCSrc, leds);

    task checkReg(input [4:0] r, input [31:0] expected);
        begin
            if (dut.u_regFile.regfile[r] !== expected) begin
                $display("FAIL  x%0d = %h, expected %h", r, dut.u_regFile.regfile[r], expected);
                errors = errors + 1;
            end else
                $display("PASS  x%0d = %h", r, expected);
        end
    endtask

    initial begin
        clk = 0; rst = 1; switches = 16'hA5A5;
        #12 rst = 0;

        // wait until the LED store at 0x98 has executed
        wait (dut.PC == 32'h9c);
        @(negedge clk);
        if (leds !== 16'h0008) begin
            $display("FAIL  LEDs = %h, expected 0008", leds); errors = errors + 1;
        end else
            $display("PASS  LEDs = 0008 after sw x3, 512(x0)");

        // let the switch-to-LED loop run
        repeat (6) @(negedge clk);

        $display("--- register file ---");
        checkReg(1,  32'd5);
        checkReg(2,  32'd3);
        checkReg(3,  32'd8);           // add
        checkReg(4,  32'd2);           // sub
        checkReg(5,  32'd1);           // and
        checkReg(6,  32'd7);           // or
        checkReg(7,  32'd6);           // xor
        checkReg(8,  32'd40);          // sll
        checkReg(9,  32'd5);           // srl
        checkReg(10, 32'd8);           // lw
        checkReg(11, 32'd0);           // skipped by beq
        checkReg(12, 32'hffffffff);    // addi -1
        checkReg(13, 32'h0000a5a5);    // lw from switches
        checkReg(15, 32'h0004ffff);    // value stored for the half-word loads
        checkReg(17, 32'hffffffff);    // lh  lower half, sign-extended
        checkReg(18, 32'h0000ffff);    // lhu lower half, zero-extended
        checkReg(19, 32'h00000004);    // lh  upper half
        checkReg(20, 32'h0003ffff);    // sh changed only the upper half of word 3
        checkReg(21, 32'h00000005);    // sh into the lower half of word 4, read back by lh
        checkReg(22, 32'd0);           // skipped: blt -1 < 5 (signed) taken
        checkReg(23, 32'd7);           // executed: blt 5 < 3 not taken
        checkReg(24, 32'h00000080);    // jal at 0x7c wrote the return address 0x80
        checkReg(25, 32'd0);           // skipped by jal (and by both not-taken blts)
        checkReg(26, 32'd9);           // jal target reached
        checkReg(28, 32'h00000090);    // jalr at 0x8c wrote the return address 0x90
        checkReg(29, 32'd0);           // skipped by jalr
        checkReg(30, 32'd3);           // jalr target (0x94 + 1) & ~1 = 0x94 reached

        $display("--- data memory / LEDs ---");
        // byte address 8 -> word 2, byte address 12 -> word 3
        if (dut.u_memSystem.u_dmem.memory[2] !== 32'd8) begin
            $display("FAIL  mem word 2 = %h", dut.u_memSystem.u_dmem.memory[2]); errors = errors + 1;
        end else
            $display("PASS  mem word 2 (byte 8)  = 00000008");

        if (dut.u_memSystem.u_dmem.memory[3] !== 32'h0003ffff) begin
            $display("FAIL  mem word 3 = %h", dut.u_memSystem.u_dmem.memory[3]); errors = errors + 1;
        end else
            $display("PASS  mem word 3 (byte 12) = 0003ffff (sw, then sh to the upper half)");

        if (dut.u_memSystem.u_dmem.memory[4] !== 32'h00000005) begin
            $display("FAIL  mem word 4 = %h", dut.u_memSystem.u_dmem.memory[4]); errors = errors + 1;
        end else
            $display("PASS  mem word 4 (byte 16) = 00000005 (sh to the lower half)");

        if (leds !== 16'hA5A5) begin
            $display("FAIL  LEDs = %h, expected a5a5", leds); errors = errors + 1;
        end else
            $display("PASS  LEDs follow switches (a5a5)");

        // change the switches and check the loop picks it up
        switches = 16'h1234;
        repeat (6) @(negedge clk);
        if (leds !== 16'h1234) begin
            $display("FAIL  LEDs = %h, expected 1234", leds); errors = errors + 1;
        end else
            $display("PASS  LEDs follow switches (1234)");

        // asynchronous reset: raise rst between clock edges and check at once,
        // before any rising edge arrives
        $display("--- asynchronous reset ---");
        @(posedge clk) #2 rst = 1;
        #1;
        if (dut.PC !== 32'd0 || dut.u_regFile.regfile[3] !== 32'd0 ||
            dut.u_memSystem.u_dmem.memory[3] !== 32'd0 || leds !== 16'd0) begin
            $display("FAIL  reset: PC=%h x3=%h mem3=%h LEDs=%h", dut.PC,
                     dut.u_regFile.regfile[3], dut.u_memSystem.u_dmem.memory[3], leds);
            errors = errors + 1;
        end else
            $display("PASS  PC, registers, data memory and LEDs cleared without a clock edge");
        rst = 0;

        if (errors == 0) $display("ALL PROCESSOR TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

endmodule

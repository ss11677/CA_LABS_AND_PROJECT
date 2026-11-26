`timescale 1ns / 1ps
// Lab 11 Task 1 - Testbench for the PC update datapath and immGen
//
// The five Task 1 modules are connected exactly as in the processor:
//   PC -> pcAdder -> PC+4 ----\
//   PC -> branchAdder --------- mux2 (PCSrc) -> PCNext -> PC
//   inst -> immGen -> imm -> branchAdder

module PCUpdate_tb;

    reg         clk, rst, PCSrc;
    reg  [31:0] inst;
    wire [31:0] PC, PCNext, PCPlus4, BranchTarget, imm;

    integer errors = 0;

    ProgramCounter u_pc (.clk(clk), .rst(rst), .PCNext(PCNext), .PC(PC));
    pcAdder        u_add(.PC(PC), .PCPlus4(PCPlus4));
    branchAdder    u_br (.PC(PC), .imm(imm), .BranchTarget(BranchTarget));
    mux2           u_mux(.in0(PCPlus4), .in1(BranchTarget), .sel(PCSrc), .out(PCNext));
    immGen         u_imm(.inst(inst), .imm(imm));

    always #5 clk = ~clk;

    task checkPC(input [31:0] expected);
        begin
            if (PC !== expected) begin
                $display("FAIL  PC = %h, expected %h", PC, expected);
                errors = errors + 1;
            end else
                $display("PASS  PC = %h", PC);
        end
    endtask

    task checkImm(input [31:0] instruction, input [31:0] expected, input [8*12:1] name);
        begin
            inst = instruction;
            #1;
            if (imm !== expected) begin
                $display("FAIL  %0s  imm = %h, expected %h", name, imm, expected);
                errors = errors + 1;
            end else
                $display("PASS  %0s  imm = %h (%0d)", name, imm, $signed(imm));
        end
    endtask

    initial begin
        clk = 0; rst = 1; PCSrc = 0; inst = 32'h00000013;   // nop
        #12;

        // ---- immediate generation (PC held in reset) ----
        $display("--- immGen ---");
        checkImm(32'h00500093, 32'h00000005, "I  +5");       // addi x1, x0, 5
        checkImm(32'hfff00613, 32'hffffffff, "I  -1");       // addi x12, x0, -1
        checkImm(32'h30002683, 32'h00000300, "I  lw 768");   // lw x13, 768(x0)
        checkImm(32'h20302023, 32'h00000200, "S  +512");     // sw x3, 512(x0)
        checkImm(32'hfe302e23, 32'hfffffffc, "S  -4");       // sw x3, -4(x0)
        checkImm(32'h00350463, 32'h00000004, "B  +8");       // beq ..., +8 -> imm[12:1] = 4
        checkImm(32'hfe000ce3, 32'hfffffffc, "B  -8");       // beq ..., -8 -> imm[12:1] = -4
        checkImm(32'h002081b3, 32'h00000000, "R  none");     // add has no immediate

        // ---- sequential execution, PCSrc = 0 ----
        $display("--- PC + 4 ---");
        inst = 32'h00000013; PCSrc = 0;
        @(negedge clk) rst = 0;
        checkPC(32'h00000000);
        @(negedge clk) checkPC(32'h00000004);
        @(negedge clk) checkPC(32'h00000008);
        @(negedge clk) checkPC(32'h0000000c);

        // ---- forward branch +8 ----
        $display("--- branch +8 ---");
        inst = 32'h00350463; PCSrc = 1;
        @(negedge clk) checkPC(32'h00000014);    // 0x0C + 8

        // ---- backward branch -8 ----
        $display("--- branch -8 ---");
        inst = 32'hfe000ce3; PCSrc = 1;
        @(negedge clk) checkPC(32'h0000000c);    // 0x14 - 8

        // ---- branch not taken: PCSrc = 0 even with a branch immediate ----
        $display("--- branch not taken ---");
        PCSrc = 0;
        @(negedge clk) checkPC(32'h00000010);

        // ---- reset ----
        rst = 1; #1 checkPC(32'h00000000); rst = 0;

        if (errors == 0) $display("ALL TASK 1 TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

endmodule

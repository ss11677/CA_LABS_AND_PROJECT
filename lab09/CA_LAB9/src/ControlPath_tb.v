`timescale 1ns / 1ps
// Lab 9 - Testbench for the control path
//
// Drives all fifteen required instructions and checks every control output
// against the Task 1 truth tables, then checks that LW/LH/LB and SW/SH/SB
// each give one common control word, that funct3 and funct7 are ignored
// outside ALUOp = 10, and that an illegal opcode writes nothing.

module ControlPath_tb;

    reg  [6:0] opcode;
    reg  [2:0] funct3;
    reg  [6:0] funct7;

    wire       RegWrite, ALUSrc, MemRead, MemWrite, MemtoReg, Branch;
    wire [1:0] ALUOp;
    wire [3:0] ALUControl;

    integer errors;

    ControlPath u_dut(
        .opcode     (opcode),
        .funct3     (funct3),
        .funct7     (funct7),
        .RegWrite   (RegWrite),
        .ALUSrc     (ALUSrc),
        .MemRead    (MemRead),
        .MemWrite   (MemWrite),
        .MemtoReg   (MemtoReg),
        .Branch     (Branch),
        .ALUOp      (ALUOp),
        .ALUControl (ALUControl)
    );

    // the whole control word, in the order it is printed and displayed
    wire [11:0] control = {RegWrite, ALUSrc, MemRead, MemWrite, MemtoReg,
                           Branch, ALUOp, ALUControl};

    localparam [6:0] OP_RTYPE  = 7'b0110011,
                     OP_ADDI   = 7'b0010011,
                     OP_LOAD   = 7'b0000011,
                     OP_STORE  = 7'b0100011,
                     OP_BRANCH = 7'b1100011;

    localparam [6:0] F7_ZERO = 7'b0000000,
                     F7_SUB  = 7'b0100000;

    reg [11:0] saved;   // used for the "identical control word" comparisons

    task check;
        input [8*6:1] name;
        input [6:0]   op;
        input [2:0]   f3;
        input [6:0]   f7;
        input [11:0]  expected;
        begin
            opcode = op;
            funct3 = f3;
            funct7 = f7;
            #1;
            if (control === expected)
                $display("PASS  %0s  RegWrite=%b ALUSrc=%b MemRead=%b MemWrite=%b MemtoReg=%b Branch=%b ALUOp=%b ALUControl=%b",
                         name, RegWrite, ALUSrc, MemRead, MemWrite, MemtoReg,
                         Branch, ALUOp, ALUControl);
            else begin
                errors = errors + 1;
                $display("FAIL  %0s  got %b  expected %b", name, control, expected);
            end
            #1;
        end
    endtask

    task same;
        input [8*22:1] name;
        input [11:0]   a;
        input [11:0]   b;
        begin
            if (a === b)
                $display("PASS  %0s  %b", name, a);
            else begin
                errors = errors + 1;
                $display("FAIL  %0s  %b vs %b", name, a, b);
            end
        end
    endtask

    //                     RegWrite ALUSrc MemRead MemWrite MemtoReg Branch ALUOp ALUControl
    localparam [11:0] EXP_ADD  = {1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b10, 4'b0010};
    localparam [11:0] EXP_SUB  = {1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b10, 4'b0110};
    localparam [11:0] EXP_SLL  = {1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b10, 4'b0100};
    localparam [11:0] EXP_SRL  = {1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b10, 4'b0101};
    localparam [11:0] EXP_AND  = {1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b10, 4'b0000};
    localparam [11:0] EXP_OR   = {1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b10, 4'b0001};
    localparam [11:0] EXP_XOR  = {1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b10, 4'b0011};
    localparam [11:0] EXP_ADDI = {1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 2'b00, 4'b0010};
    localparam [11:0] EXP_LOAD = {1'b1, 1'b1, 1'b1, 1'b0, 1'b1, 1'b0, 2'b00, 4'b0010};
    localparam [11:0] EXP_STOR = {1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b0, 2'b00, 4'b0010};
    localparam [11:0] EXP_BEQ  = {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 2'b01, 4'b1000};
    localparam [11:0] EXP_NONE = 12'b0000_00_000010;

    initial begin
        $dumpfile("ControlPath_tb.vcd");
        $dumpvars(0, ControlPath_tb);

        errors = 0;
        opcode = 7'b0;
        funct3 = 3'b0;
        funct7 = 7'b0;
        #2;

        $display("--- R-type ---");
        check("ADD  ", OP_RTYPE, 3'b000, F7_ZERO, EXP_ADD);
        check("SUB  ", OP_RTYPE, 3'b000, F7_SUB,  EXP_SUB);
        check("SLL  ", OP_RTYPE, 3'b001, F7_ZERO, EXP_SLL);
        check("SRL  ", OP_RTYPE, 3'b101, F7_ZERO, EXP_SRL);
        check("AND  ", OP_RTYPE, 3'b111, F7_ZERO, EXP_AND);
        check("OR   ", OP_RTYPE, 3'b110, F7_ZERO, EXP_OR);
        check("XOR  ", OP_RTYPE, 3'b100, F7_ZERO, EXP_XOR);

        $display("--- I-type ---");
        check("ADDI ", OP_ADDI, 3'b000, F7_ZERO, EXP_ADDI);

        $display("--- loads ---");
        check("LW   ", OP_LOAD, 3'b010, F7_ZERO, EXP_LOAD);
        saved = control;
        check("LH   ", OP_LOAD, 3'b001, F7_ZERO, EXP_LOAD);
        same("LH matches LW       ", control, saved);
        check("LB   ", OP_LOAD, 3'b000, F7_ZERO, EXP_LOAD);
        same("LB matches LW       ", control, saved);

        $display("--- stores ---");
        check("SW   ", OP_STORE, 3'b010, F7_ZERO, EXP_STOR);
        saved = control;
        check("SH   ", OP_STORE, 3'b001, F7_ZERO, EXP_STOR);
        same("SH matches SW       ", control, saved);
        check("SB   ", OP_STORE, 3'b000, F7_ZERO, EXP_STOR);
        same("SB matches SW       ", control, saved);

        $display("--- branch ---");
        check("BEQ  ", OP_BRANCH, 3'b000, F7_ZERO, EXP_BEQ);

        $display("--- funct fields are ignored outside ALUOp = 10 ---");
        check("LW*  ", OP_LOAD,  3'b111, 7'b1111111, EXP_LOAD);
        check("SW*  ", OP_STORE, 3'b101, 7'b1111111, EXP_STOR);
        check("BEQ* ", OP_BRANCH, 3'b011, 7'b1111111, EXP_BEQ);
        check("ADDI*", OP_ADDI,  3'b110, 7'b1111111, EXP_ADDI);

        $display("--- only funct7[5] matters for R-type ---");
        check("ADD* ", OP_RTYPE, 3'b000, 7'b0011111, EXP_ADD);
        check("SUB* ", OP_RTYPE, 3'b000, 7'b1110000, EXP_SUB);

        $display("--- illegal opcodes write nothing ---");
        check("bad1 ", 7'b1111111, 3'b000, F7_ZERO, EXP_NONE);
        check("bad2 ", 7'b0000000, 3'b000, F7_ZERO, EXP_NONE);
        check("bad3 ", 7'b1101111, 3'b000, F7_ZERO, EXP_NONE);

        if (errors == 0)
            $display("=== ALL CONTROL PATH TESTS PASSED ===");
        else
            $display("=== %0d CONTROL PATH TEST(S) FAILED ===", errors);
        $finish;
    end

endmodule

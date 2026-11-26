`timescale 1ns / 1ps
// Lab 9 - Control path: main control and ALU control joined together
//
// Instruction fields in, every datapath control signal out. ALUOp is the
// internal wire between the two units; it is brought out so the FSM can
// show it on the LEDs and the testbench can check it.

module ControlPath(
    input  [6:0] opcode,
    input  [2:0] funct3,
    input  [6:0] funct7,

    output       RegWrite,
    output       ALUSrc,
    output       MemRead,
    output       MemWrite,
    output       MemtoReg,
    output       Branch,
    output [1:0] ALUOp,
    output [3:0] ALUControl
);

    MainControl u_main(
        .opcode   (opcode),
        .RegWrite (RegWrite),
        .ALUSrc   (ALUSrc),
        .MemRead  (MemRead),
        .MemWrite (MemWrite),
        .MemtoReg (MemtoReg),
        .Branch   (Branch),
        .ALUOp    (ALUOp)
    );

    ALUControl u_alu_ctrl(
        .ALUOp      (ALUOp),
        .funct7     (funct7),
        .funct3     (funct3),
        .ALUControl (ALUControl)
    );

endmodule

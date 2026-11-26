`timescale 1ns / 1ps
// Lab 9 - Main control unit for a single-cycle RISC-V processor
//
// Decodes opcode[6:0] into the datapath control word:
//
//   instruction  opcode   RegWrite ALUSrc MemRead MemWrite MemtoReg Branch ALUOp
//   R-type       0110011     1       0       0        0        0       0     10
//   ADDI         0010011     1       1       0        0        0       0     00
//   LW/LH/LB     0000011     1       1       1        0        1       0     00
//   SW/SH/SB     0100011     0       1       0        1        X       0     00
//   BEQ          1100011     0       0       0        0        X       1     01
//
// The X entries are driven to 0 here, so every output is defined and
// synthesis infers no latch. An unrecognised opcode gives the all-zero
// control word, which writes neither the register file nor memory.

module MainControl(
    input      [6:0] opcode,
    output reg       RegWrite,
    output reg       ALUSrc,
    output reg       MemRead,
    output reg       MemWrite,
    output reg       MemtoReg,
    output reg       Branch,
    output reg [1:0] ALUOp
);

    localparam [6:0] OP_RTYPE  = 7'b0110011,
                     OP_ADDI   = 7'b0010011,
                     OP_LOAD   = 7'b0000011,
                     OP_STORE  = 7'b0100011,
                     OP_BRANCH = 7'b1100011;

    always @(*) begin
        // safe default: writes nothing anywhere
        RegWrite = 1'b0;
        ALUSrc   = 1'b0;
        MemRead  = 1'b0;
        MemWrite = 1'b0;
        MemtoReg = 1'b0;
        Branch   = 1'b0;
        ALUOp    = 2'b00;

        case (opcode)
            OP_RTYPE: begin
                RegWrite = 1'b1;
                ALUOp    = 2'b10;   // operation comes from funct7 and funct3
            end

            OP_ADDI: begin
                RegWrite = 1'b1;
                ALUSrc   = 1'b1;    // second operand is the immediate
            end

            OP_LOAD: begin
                RegWrite = 1'b1;
                ALUSrc   = 1'b1;    // address = rs1 + immediate
                MemRead  = 1'b1;
                MemtoReg = 1'b1;    // write back the loaded word
            end

            OP_STORE: begin
                ALUSrc   = 1'b1;    // address = rs1 + immediate
                MemWrite = 1'b1;
            end

            OP_BRANCH: begin
                Branch   = 1'b1;
                ALUOp    = 2'b01;   // subtract, and test the Zero flag
            end

            default: ;              // defaults above already write nothing
        endcase
    end

endmodule

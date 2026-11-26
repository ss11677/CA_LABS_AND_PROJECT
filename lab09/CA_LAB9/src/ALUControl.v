`timescale 1ns / 1ps
// Lab 9 - ALU control unit for a single-cycle RISC-V processor
//
//   ALUOp  funct7[5]  funct3   operation   ALUControl
//   00         X        XXX       ADD         0010     ADDI, loads, stores
//   01         X        XXX       BEQ         1000     BEQ
//   10         0        000       ADD         0010
//   10         1        000       SUB         0110
//   10         X        001       SLL         0100
//   10         0        101       SRL         0101
//   10         X        100       XOR         0011
//   10         X        110       OR          0001
//   10         X        111       AND         0000
//
// The output codes must match the ALU built in Lab 6 and reused in Lab 7.
// Only funct7[5] is examined: within this instruction set it is the one bit
// separating ADD from SUB and SRL from SRA. Anything not in the table falls
// through to ADD, so the output is always defined.

module ALUControl(
    input      [1:0] ALUOp,
    input      [6:0] funct7,
    input      [2:0] funct3,
    output reg [3:0] ALUControl
);

    localparam [3:0] ALU_AND = 4'b0000,
                     ALU_OR  = 4'b0001,
                     ALU_ADD = 4'b0010,
                     ALU_XOR = 4'b0011,
                     ALU_SLL = 4'b0100,
                     ALU_SRL = 4'b0101,
                     ALU_SUB = 4'b0110,
                     ALU_BEQ = 4'b1000;

    always @(*) begin
        ALUControl = ALU_ADD;        // safe default

        case (ALUOp)
            2'b00: ALUControl = ALU_ADD;
            2'b01: ALUControl = ALU_BEQ;

            2'b10: begin
                case (funct3)
                    3'b000:  ALUControl = funct7[5] ? ALU_SUB : ALU_ADD;
                    3'b001:  ALUControl = ALU_SLL;
                    3'b100:  ALUControl = ALU_XOR;
                    3'b101:  ALUControl = ALU_SRL;
                    3'b110:  ALUControl = ALU_OR;
                    3'b111:  ALUControl = ALU_AND;
                    default: ALUControl = ALU_ADD;
                endcase
            end

            default: ALUControl = ALU_ADD;
        endcase
    end

endmodule

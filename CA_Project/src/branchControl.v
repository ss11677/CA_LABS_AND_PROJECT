`timescale 1ns / 1ps
// Branch / jump decision - produces PCSrc for the PC multiplexor
//
//   instruction   condition for PCSrc = 1
//   jal, jalr     always (Jump = 1); for jalr, u_jalrMux then replaces the
//                 target with rs1 + imm
//   beq  (000)    Zero      - rs1 - rs2 == 0
//   blt  (100)    LessThan  - rs1 < rs2, signed
//
// For beq and blt the ALU subtracts rs1 - rs2 (ALUOp = 01). funct3 says which
// ALU flag decides the branch. Any other instruction gives PCSrc = 0.

module branchControl(
    input            Branch,
    input            Jump,
    input      [2:0] funct3,
    input            Zero,
    input            LessThan,
    output reg       PCSrc
);

    always @(*) begin
        if (Jump)
            PCSrc = 1'b1;
        else if (Branch) begin
            case (funct3)
                3'b000:  PCSrc = Zero;          // beq
                3'b100:  PCSrc = LessThan;      // blt
                default: PCSrc = 1'b0;
            endcase
        end
        else
            PCSrc = 1'b0;
    end

endmodule

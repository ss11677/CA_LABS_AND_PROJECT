`timescale 1ns / 1ps
// Lab 11 Task 1 - Immediate generator (RV32I)
//
//   format  opcode    immediate bits (before sign extension)
//   I       0010011   inst[31:20]                                  ADDI
//           0000011   inst[31:20]                                  loads
//           1100111   inst[31:20]                                  jalr
//   S       0100011   {inst[31:25], inst[11:7]}                    stores
//   B       1100011   {inst[31], inst[7], inst[30:25], inst[11:8]} branches
//   J       1101111   {inst[31], inst[19:12], inst[20], inst[30:21]} jal
//
// inst[31] is always the sign bit, so every format is sign-extended from it.
// The B-type value is imm[12:1] and the J-type value is imm[20:1]: bit 0 of a
// branch or jump offset is always zero, so the encoding leaves it out and
// branchAdder puts it back with its shift left by one. Any other opcode gives
// zero.

module immGen(
    input      [31:0] inst,
    output reg [31:0] imm
);

    always @(*) begin
        case (inst[6:0])
            7'b0010011,
            7'b0000011,
            7'b1100111: imm = {{20{inst[31]}}, inst[31:20]};
            7'b0100011: imm = {{20{inst[31]}}, inst[31:25], inst[11:7]};
            7'b1100011: imm = {{20{inst[31]}}, inst[31], inst[7], inst[30:25], inst[11:8]};
            7'b1101111: imm = {{12{inst[31]}}, inst[31], inst[19:12], inst[20], inst[30:21]};
            default:    imm = 32'b0;
        endcase
    end

endmodule

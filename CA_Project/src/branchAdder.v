`timescale 1ns / 1ps
// Lab 11 Task 1 - Branch target adder
// Target = PC + (imm << 1). immGen hands over the B-type offset without
// its implicit zero LSB, so the shift left by one restores the byte offset.

module branchAdder(
    input  [31:0] PC,
    input  [31:0] imm,
    output [31:0] BranchTarget
);

    assign BranchTarget = PC + (imm << 1);

endmodule

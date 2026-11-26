`timescale 1ns / 1ps
// Lab 11 Task 1 - 32-bit 2-to-1 multiplexor
// sel = 0 -> in0, sel = 1 -> in1
// Used for next-PC selection (PCSrc), ALU operand B (ALUSrc)
// and write-back data (MemtoReg).

module mux2(
    input  [31:0] in0,
    input  [31:0] in1,
    input         sel,
    output [31:0] out
);

    assign out = sel ? in1 : in0;

endmodule

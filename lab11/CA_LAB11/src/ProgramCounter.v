`timescale 1ns / 1ps
// Lab 11 Task 1 - Program Counter
// Holds the address of the current instruction and loads the next PC
// on every rising clock edge. Reset returns execution to address 0.

module ProgramCounter(
    input             clk,
    input             rst,
    input      [31:0] PCNext,
    output reg [31:0] PC
);

    always @(posedge clk or posedge rst) begin
        if (rst)
            PC <= 32'b0;
        else
            PC <= PCNext;
    end

endmodule

`timescale 1ns / 1ps
// Lab 11 Task 1 - PC + 4 adder
// Every RV32I instruction is one 32-bit word, so the sequential next
// address is always the current PC plus 4 bytes.

module pcAdder(
    input  [31:0] PC,
    output [31:0] PCPlus4
);

    assign PCPlus4 = PC + 32'd4;

endmodule

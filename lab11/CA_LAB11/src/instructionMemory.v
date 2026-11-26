`timescale 1ns / 1ps
// Lab 11 Task 2 - Instruction memory
// 256 x 32 read-only memory, read combinationally so the instruction is
// available in the same cycle as the PC. PC is a byte address and every
// instruction is word aligned, so PC[9:2] selects the word.
//
// For simulation the testbench loads the .mem file (hex dumped from Venus)
// with $readmemh, as done in class. Vivado defines SYNTHESIS only while
// synthesising, so the load below is skipped in simulation; without it the
// memory is empty, every instruction reads as zero and synthesis removes the
// whole processor, leaving nothing in the utilization and timing reports.

module instructionMemory(
    input  [31:0] address,
    output [31:0] instruction
);

    reg [31:0] memory [0:255];

`ifdef SYNTHESIS
    initial $readmemh("program.mem", memory);
`endif

    assign instruction = memory[address[9:2]];

endmodule

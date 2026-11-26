`timescale 1ns / 1ps
// Data Memory for the single-cycle RISC-V processor
//
// 128 x 32 memory, byte addressed: the data region of the memory map is
// bytes 0-511, so address[8:2] selects the word and address[1:0] is the byte
// offset inside it.
//
// Writes are synchronous on the rising edge of clk, qualified by MemWrite.
// funct3 says how much to write:
//   010  sw  - the whole word
//   001  sh  - only the half-word picked by address[1]: 0 = bits [15:0],
//              1 = bits [31:16] (little-endian); the other half is kept
// For lh / lhu the half-word is picked out of the read word by loadExtend.
//
// Reset is asynchronous and clears every word. The read port is
// combinational, as a single-cycle processor needs the data in the same cycle.

module DataMemory(
    input         clk,
    input         rst,
    input         MemWrite,
    input  [2:0]  funct3,
    input  [31:0] address,
    input  [31:0] write_data,
    output [31:0] read_data
);

    reg [31:0] memory [0:127];

    wire [6:0] wordAddress;

    integer i;

    assign wordAddress = address[8:2];

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < 128; i = i + 1)
                memory[i] <= 32'b0;
        end
        else if (MemWrite) begin
            if (funct3 == 3'b001) begin                     // sh
                if (address[1])
                    memory[wordAddress][31:16] <= write_data[15:0];
                else
                    memory[wordAddress][15:0]  <= write_data[15:0];
            end
            else begin                                      // sw
                memory[wordAddress] <= write_data;
            end
        end
    end

    assign read_data = memory[wordAddress];

endmodule

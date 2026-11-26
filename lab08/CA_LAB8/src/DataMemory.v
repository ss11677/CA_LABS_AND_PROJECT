`timescale 1ns / 1ps
// Lab 8 Task 1/2 - Data Memory for the single-cycle RISC-V memory system
//
// 512 x 32 memory array, port list exactly as specified in the lab manual:
//   clk, MemWrite, address, write_data  ->  read_data
//
// Writes are synchronous on the rising edge of clk and are qualified by
// MemWrite, which the address decoder has already gated with DataMemSelect.
// The read port is combinational, as a single-cycle processor needs the
// loaded word back inside the same cycle; the decoder gates the result in
// the top level, so no read enable appears here.
//
// Addressing: locations 0..511 of the local memory map are 512 32-bit words,
// so address[8:0] indexes the array directly. Bits above [8] are decoded by
// AddressDecoder and are not used inside this module.

module DataMemory(
    input         clk,
    input         MemWrite,
    input  [31:0] address,
    input  [31:0] write_data,
    output [31:0] read_data
);

    reg [31:0] memory [0:511];

    wire [8:0] wordAddress = address[8:0];

    integer i;

    // start from a known state so simulation and the board both begin at zero
    // instead of X; Vivado turns this into the RAM initialisation values
    initial begin
        for (i = 0; i < 512; i = i + 1)
            memory[i] = 32'b0;
    end

    always @(posedge clk) begin
        if (MemWrite)
            memory[wordAddress] <= write_data;
    end

    assign read_data = memory[wordAddress];

endmodule

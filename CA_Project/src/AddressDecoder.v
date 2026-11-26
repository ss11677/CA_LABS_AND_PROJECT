`timescale 1ns / 1ps
// Lab 8 Task 1/2 - Address decoder for the memory-mapped system
//
// Only the 10 least significant bits of the CPU address form the local
// memory map, giving 2^10 = 1024 memory-mapped locations:
//
//   address[9:0]   device            range        select term
//   0xxxxxxxxx     Data Memory       0   - 511    address[9]    == 0
//   10xxxxxxxx     LEDs              512 - 767    address[9:8]  == 10
//   11xxxxxxxx     Switches          768 - 1023   address[9:8]  == 11
//
// ASSUMPTION (see worksheet): the manual's memory map (Data Memory 0-511 as a
// 512 x 32 array, LEDs 512-767, Switches 768-1023) and its Device Selection
// table (00 / 01 / 10) do not agree - a 512-word data memory spans two of the
// 256-word address[9:8] regions, not one. The manual's own worked examples
// confirm the ranges rather than the table: address 0x210 = 528 is called an
// LED access and 528 has address[9:8] = 10, and address 0x350 = 848 is called
// a switch access and 848 has address[9:8] = 11. The ranges are therefore
// taken as correct and the decode below follows them.
//
// Exactly one device is selected for any address, so only one enable can be
// asserted at a time and the read path in the top level never has two drivers.
// LEDs are write-only and Switches are read-only, as required by the manual.

module AddressDecoder(
    input  [31:0] address,
    input         readEnable,
    input         writeEnable,
    output        DataMemWrite,
    output        DataMemRead,
    output        LEDWrite,
    output        SwitchReadEnable
);

    wire [9:0] localAddress;
    wire       DataMemSelect, LEDSelect, SwitchSelect;

    assign localAddress  = address[9:0];

    // device select terms - mutually exclusive by construction
    assign DataMemSelect = (localAddress[9]   == 1'b0);
    assign LEDSelect     = (localAddress[9:8] == 2'b10);
    assign SwitchSelect  = (localAddress[9:8] == 2'b11);

    assign DataMemWrite     = DataMemSelect & writeEnable;
    assign DataMemRead      = DataMemSelect & readEnable;
    assign LEDWrite         = LEDSelect     & writeEnable;
    assign SwitchReadEnable = SwitchSelect  & readEnable;

endmodule

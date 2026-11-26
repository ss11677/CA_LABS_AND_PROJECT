`timescale 1ns / 1ps
// Lab 8 Task 2 - Top level of the memory system, as seen by the processor
//
// Port list exactly as given in the lab manual. This is the single module the
// CPU talks to: it presents one unified address bus, one write data bus and
// one read data bus, and the address decoder inside routes each access to the
// Data Memory, the LED output port or the Switch input port.
//
// The LED and Switch interfaces are the Lab 5 modules, instantiated
// unmodified as the manual requires. Note that in the provided Lab 5 code the
// names are crossed over: the module called "switches" owns the LED output
// register, and the module called "leds" is the switch read port. They are
// wired here according to what they actually do, not what they are called.
//
// Neither Lab 5 module looks at memAddress or at its enable inputs on the
// read path, so all of the address decoding and all of the gating is done by
// AddressDecoder before the enables reach them.

module addressDecoderTop(
    input         clk, rst,
    input  [31:0] address,
    input         readEnable, writeEnable,
    input  [2:0]  funct3,
    input  [31:0] writeData,
    input  [15:0] switches,

    output [31:0] readData,
    output [15:0] leds
);

    wire DataMemWrite;
    wire DataMemRead;
    wire LEDWrite;
    wire SwitchReadEnable;

    wire [31:0] dataMemReadData;
    wire [31:0] switchReadData;

    AddressDecoder u_decoder(
        .address          (address),
        .readEnable       (readEnable),
        .writeEnable      (writeEnable),
        .DataMemWrite     (DataMemWrite),
        .DataMemRead      (DataMemRead),
        .LEDWrite         (LEDWrite),
        .SwitchReadEnable (SwitchReadEnable)
    );

    DataMemory u_dmem(
        .clk        (clk),
        .rst        (rst),
        .MemWrite   (DataMemWrite),
        .funct3     (funct3),
        .address    (address),
        .write_data (writeData),
        .read_data  (dataMemReadData)
    );

    // Lab 5 "switches" module - the LED output register
    switches u_led_port(
        .clk         (clk),
        .rst         (rst),
        .writeData   (writeData),
        .writeEnable (LEDWrite),
        .readEnable  (1'b0),
        .memAddress  (address[31:2]),
        .readData    (),
        .leds        (leds)
    );

    // Lab 5 "leds" module - the switch input port
    leds u_switch_port(
        .clk         (clk),
        .rst         (rst),
        .btns        (16'd0),
        .writeData   (32'd0),
        .writeEnable (1'b0),
        .readEnable  (SwitchReadEnable),
        .memAddress  (address[31:2]),
        .switches    (switches),
        .readData    (switchReadData)
    );

    // read multiplexor: at most one enable is ever high, and an access to a
    // location that drives nothing reads as zero
    assign readData = DataMemRead      ? dataMemReadData :
                      SwitchReadEnable ? switchReadData  :
                                         32'd0;

endmodule

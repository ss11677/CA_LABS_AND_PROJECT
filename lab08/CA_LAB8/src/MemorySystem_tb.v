`timescale 1ns / 1ps
// Lab 8 Task 2 - Testbench for the memory system with address decoding
//
// Drives addressDecoderTop the way the processor would, and checks that
//
//   1. the data memory stores and returns words at several addresses,
//      including both ends of the 0..511 range
//   2. a write to the LED region appears on the led output
//   3. a read of the switch region returns the switch inputs
//   4. the decoder enables only one device per access: a write aimed at the
//      LED region must not disturb the data memory, a write aimed at the
//      switch region must do nothing at all, and a write aimed at the data
//      memory must not disturb the LEDs
//   5. the LED region is write only and the switch region is read only
//   6. only the low 10 address bits are decoded, so address 1024 aliases
//      onto data memory word 0
//
// Every check is reported as PASS or FAIL and the failures are counted, so
// the result can be read from the console as well as from the waveform.

module MemorySystem_tb;

    reg         clk;
    reg         rst;
    reg  [31:0] address;
    reg         readEnable;
    reg         writeEnable;
    reg  [31:0] writeData;
    reg  [15:0] switches;
    wire [31:0] readData;
    wire [15:0] leds;

    integer errors;

    addressDecoderTop u_dut(
        .clk         (clk),
        .rst         (rst),
        .address     (address),
        .readEnable  (readEnable),
        .writeEnable (writeEnable),
        .writeData   (writeData),
        .switches    (switches),
        .readData    (readData),
        .leds        (leds)
    );

    // 100 MHz clock
    always #5 clk = ~clk;

    // ---------------- bus tasks ----------------

    // one write cycle: data is captured on the rising edge
    task busWrite;
        input [31:0] addr;
        input [31:0] data;
        begin
            @(negedge clk);
            address     = addr;
            writeData   = data;
            writeEnable = 1'b1;
            readEnable  = 1'b0;
            @(negedge clk);
            writeEnable = 1'b0;
        end
    endtask

    // one read cycle: the read path is combinational, so the value is valid
    // while the address is held
    task busRead;
        input [31:0] addr;
        begin
            @(negedge clk);
            address     = addr;
            writeEnable = 1'b0;
            readEnable  = 1'b1;
            #1;
        end
    endtask

    task check;
        input [8*20:1] name;
        input [31:0]   got;
        input [31:0]   exp;
        begin
            if (got === exp)
                $display("PASS  %0s  %h", name, got);
            else begin
                errors = errors + 1;
                $display("FAIL  %0s  %h  expected %h", name, got, exp);
            end
        end
    endtask

    // ---------------- stimulus ----------------

    initial begin
        $dumpfile("MemorySystem_tb.vcd");
        $dumpvars(0, MemorySystem_tb);

        errors      = 0;
        clk         = 1'b0;
        rst         = 1'b1;
        address     = 32'd0;
        readEnable  = 1'b0;
        writeEnable = 1'b0;
        writeData   = 32'd0;
        switches    = 16'd0;

        repeat (2) @(negedge clk);
        rst = 1'b0;

        $display("--- 1. data memory write and read back ---");

        busWrite(32'd0,   32'hDEADBEEF);
        busWrite(32'd1,   32'h12345678);
        busWrite(32'd255, 32'hA5A5A5A5);
        busWrite(32'd511, 32'hCAFEBABE);

        busRead(32'd0);   check("dmem[0]   ", readData, 32'hDEADBEEF);
        busRead(32'd1);   check("dmem[1]   ", readData, 32'h12345678);
        busRead(32'd255); check("dmem[255] ", readData, 32'hA5A5A5A5);
        busRead(32'd511); check("dmem[511] ", readData, 32'hCAFEBABE);

        // address 256 sits in the second half of the data memory region, the
        // region the manual's Device Selection table would have given to the
        // LEDs; it must behave as ordinary memory
        busWrite(32'd256, 32'h0F0F0F0F);
        busRead(32'd256); check("dmem[256] ", readData, 32'h0F0F0F0F);

        $display("--- 2. LED region is written ---");

        busWrite(32'd512, 32'h0000BEEF);
        @(negedge clk);
        check("leds        ", {16'd0, leds}, 32'h0000BEEF);

        // a different address inside the LED region reaches the same register
        busWrite(32'd600, 32'h00001234);
        @(negedge clk);
        check("leds alias  ", {16'd0, leds}, 32'h00001234);

        $display("--- 3. switch region is read ---");

        switches = 16'hABCD;
        busRead(32'd768); check("switches    ", readData, 32'h0000ABCD);

        switches = 16'h0F0F;
        busRead(32'd1023); check("switch alias", readData, 32'h00000F0F);

        $display("--- 4. only one device responds per access ---");

        // writing the LED region must not have touched the data memory
        busRead(32'd0); check("dmem[0] kept", readData, 32'hDEADBEEF);

        // the switch region is read only: a write there must change nothing
        busWrite(32'd768, 32'hFFFFFFFF);
        @(negedge clk);
        check("leds kept   ", {16'd0, leds}, 32'h00001234);
        busRead(32'd0);   check("dmem[0] kept", readData, 32'hDEADBEEF);
        busRead(32'd511); check("dmem[511] ok", readData, 32'hCAFEBABE);

        // a data memory write must not disturb the LEDs
        busWrite(32'd5, 32'h55555555);
        @(negedge clk);
        check("leds kept   ", {16'd0, leds}, 32'h00001234);
        busRead(32'd5); check("dmem[5]   ", readData, 32'h55555555);

        $display("--- 5. LED region is write only ---");

        busRead(32'd512); check("led read 0  ", readData, 32'h00000000);

        $display("--- 6. only the low 10 address bits are decoded ---");

        // 1024 has address[9:0] = 0, so it is data memory word 0
        busRead(32'd1024); check("alias 1024  ", readData, 32'hDEADBEEF);

        // 1024 + 768 aliases back onto the switch region
        switches = 16'h00FF;
        busRead(32'd1792); check("alias 1792  ", readData, 32'h000000FF);

        $display("--- 7. no access at all while both enables are low ---");

        @(negedge clk);
        address     = 32'd0;
        readEnable  = 1'b0;
        writeEnable = 1'b0;
        #1;
        check("idle read   ", readData, 32'h00000000);

        @(negedge clk);
        if (errors == 0)
            $display("=== ALL MEMORY SYSTEM TESTS PASSED ===");
        else
            $display("=== %0d MEMORY SYSTEM TEST(S) FAILED ===", errors);
        $finish;
    end

endmodule

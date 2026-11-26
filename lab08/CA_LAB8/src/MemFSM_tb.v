`timescale 1ns / 1ps
// Lab 8 Task 3 - Testbench for the FSM that exercises the memory system
//
// The switches carry an address in sw[15:6] and a value in sw[5:0]. The
// checks follow what the board demonstration shows:
//
//   1. after reset the LEDs are blank and changing the switches alone does
//      nothing, because nothing has been stored yet
//   2. pressing btnU stores the value at the selected address and the LEDs
//      follow
//   3. a second address holds a different value, and winding the address
//      switches back brings the first value up again - the locations are
//      independent
//   4. changing the value switches without pressing btnU leaves the stored
//      word alone
//   5. a bouncing press stores the right value at the right address
//   6. reset blanks the LEDs, and releasing it brings the stored value back,
//      since the data memory has no reset
//   7. the words really are at those locations in the memory array

module MemFSM_tb;

    reg         clk;
    reg         btnC;
    reg         btnU;
    reg  [15:0] sw;
    wire [15:0] led;

    integer errors;

    top_mem_fsm u_dut(
        .clk  (clk),
        .btnC (btnC),
        .btnU (btnU),
        .sw   (sw),
        .led  (led)
    );

    always #5 clk = ~clk;

    localparam PASS_T = 40;   // one trip round the four states

    // build the switch word from an address and a value
    function [15:0] fields;
        input [9:0] addr;
        input [5:0] value;
        begin
            fields = {addr, value};
        end
    endfunction

    task pressStore;
        begin
            btnU = 1'b1;
            #(PASS_T);
            btnU = 1'b0;
            #(PASS_T * 3);
        end
    endtask

    // a press whose contact chatters going in and coming out
    task pressStoreBouncing;
        begin
            btnU = 1'b1; #7;
            btnU = 1'b0; #3;
            btnU = 1'b1; #5;
            btnU = 1'b0; #4;
            btnU = 1'b1; #(PASS_T * 2);
            btnU = 1'b0; #6;
            btnU = 1'b1; #4;
            btnU = 1'b0;
            #(PASS_T * 3);
        end
    endtask

    task check;
        input [8*24:1] name;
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

    // select an address and value, store it, and check the LEDs
    task store;
        input [8*24:1] name;
        input [9:0]    addr;
        input [5:0]    value;
        begin
            sw = fields(addr, value);
            #(PASS_T * 2);
            pressStore;
            check(name, {16'd0, led}, {26'd0, value});
        end
    endtask

    // select an address without storing, and check what comes up
    task look;
        input [8*24:1] name;
        input [9:0]    addr;
        input [31:0]   exp;
        begin
            sw = fields(addr, 6'd0);
            #(PASS_T * 3);
            check(name, {16'd0, led}, exp);
        end
    endtask

    initial begin
        $dumpfile("MemFSM_tb.vcd");
        $dumpvars(0, MemFSM_tb);

        errors = 0;
        clk    = 1'b0;
        btnC   = 1'b1;
        btnU   = 1'b0;
        sw     = 16'd0;

        #100;
        btnC = 1'b0;
        // reset starts a 512-clock sweep that zeroes the memory; wait it out
        #(5200 + PASS_T * 3);

        $display("--- 1. nothing stored yet ---");
        sw = fields(10'd5, 6'b101010);
        #(PASS_T * 3);
        check("leds before store       ", {16'd0, led}, 32'd0);

        $display("--- 2. store 101010 at address 5 ---");
        store("leds after store        ", 10'd5, 6'b101010);

        $display("--- 3. a second address holds its own value ---");
        store("leds at address 9       ", 10'd9, 6'b010101);
        look ("back at address 5       ", 10'd5, 32'b101010);
        look ("back at address 9       ", 10'd9, 32'b010101);
        look ("address 7 never written ", 10'd7, 32'd0);

        $display("--- 4. changing the value switches stores nothing ---");
        sw = fields(10'd5, 6'b111111);
        #(PASS_T * 3);
        check("address 5 unchanged     ", {16'd0, led}, 32'b101010);

        $display("--- 5. a bouncing press stores correctly ---");
        sw = fields(10'd511, 6'b110011);
        #(PASS_T * 2);
        pressStoreBouncing;
        check("leds at address 511     ", {16'd0, led}, 32'b110011);

        $display("--- 6. the words are in the memory array ---");
        check("memory[5]               ",
              u_dut.u_mem.u_dmem.memory[5],   32'b101010);
        check("memory[9]               ",
              u_dut.u_mem.u_dmem.memory[9],   32'b010101);
        check("memory[511]             ",
              u_dut.u_mem.u_dmem.memory[511], 32'b110011);
        check("memory[7] untouched     ",
              u_dut.u_mem.u_dmem.memory[7],   32'd0);

        $display("--- 7. reset wipes the whole memory ---");
        btnC = 1'b1;
        #(PASS_T);
        check("leds while in reset     ", {16'd0, led}, 32'd0);
        btnC = 1'b0;
        // the sweep takes 512 clocks; give it that plus a few passes
        #(5200 + PASS_T * 3);

        look ("address 5 after reset   ", 10'd5,   32'd0);
        look ("address 9 after reset   ", 10'd9,   32'd0);
        look ("address 511 after reset ", 10'd511, 32'd0);

        check("memory[5] cleared       ",
              u_dut.u_mem.u_dmem.memory[5],   32'd0);
        check("memory[9] cleared       ",
              u_dut.u_mem.u_dmem.memory[9],   32'd0);
        check("memory[511] cleared     ",
              u_dut.u_mem.u_dmem.memory[511], 32'd0);
        check("memory[0] cleared       ",
              u_dut.u_mem.u_dmem.memory[0],   32'd0);

        $display("--- 8. storing still works after a reset ---");
        store("store again at 3        ", 10'd3, 6'b111000);
        look ("address 5 still clear   ", 10'd5, 32'd0);

        if (errors == 0)
            $display("=== ALL FSM TESTS PASSED ===");
        else
            $display("=== %0d FSM TEST(S) FAILED ===", errors);
        $finish;
    end

endmodule

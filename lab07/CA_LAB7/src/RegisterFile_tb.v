`timescale 1ns / 1ps
// Testbench for the 32 x 32 register file
// Covers the five cases required by the lab: write and read back, x0 held at
// zero, both read ports at once, overwriting a register, and reset clearing
// the array. A sixth case confirms nothing is written while WriteEnable is low.

module RegisterFile_tb;

    reg         clk;
    reg         rst;
    reg         WriteEnable;
    reg  [4:0]  rs1;
    reg  [4:0]  rs2;
    reg  [4:0]  rd;
    reg  [31:0] WriteData;
    wire [31:0] ReadData1;
    wire [31:0] ReadData2;

    integer errors;

    RegisterFile dut(
        .clk         (clk),
        .rst         (rst),
        .WriteEnable (WriteEnable),
        .rs1         (rs1),
        .rs2         (rs2),
        .rd          (rd),
        .WriteData   (WriteData),
        .ReadData1   (ReadData1),
        .ReadData2   (ReadData2)
    );

    // 100 MHz clock
    always #5 clk = ~clk;

    // one write, completed on the next rising edge
    task write;
        input [4:0]  addr;
        input [31:0] data;
        begin
            @(negedge clk);
            rd          = addr;
            WriteData   = data;
            WriteEnable = 1'b1;
            @(negedge clk);
            WriteEnable = 1'b0;
        end
    endtask

    // names padded to 6 characters so they print aligned
    task check;
        input [8*6:1] name;
        input [31:0]  exp1;
        input [31:0]  exp2;
        begin
            #1;
            if (ReadData1 === exp1 && ReadData2 === exp2)
                $display("PASS  %0s  x%0d -> %h   x%0d -> %h",
                         name, rs1, ReadData1, rs2, ReadData2);
            else begin
                errors = errors + 1;
                $display("FAIL  %0s  x%0d -> %h (exp %h)   x%0d -> %h (exp %h)",
                         name, rs1, ReadData1, exp1, rs2, ReadData2, exp2);
            end
        end
    endtask

    initial begin
        errors      = 0;
        clk         = 1'b0;
        rst         = 1'b0;
        WriteEnable = 1'b0;
        rs1         = 5'd0;
        rs2         = 5'd0;
        rd          = 5'd0;
        WriteData   = 32'b0;

        // hold reset so every register starts from a known state
        rst = 1'b1;
        repeat (2) @(negedge clk);
        rst = 1'b0;

        // i. write a value and read it back
        write(5'd5, 32'hDEADBEEF);
        rs1 = 5'd5;  rs2 = 5'd0;
        check("WR_X5 ", 32'hDEADBEEF, 32'h00000000);

        // ii. a write aimed at x0 must be ignored
        write(5'd0, 32'hFFFFFFFF);
        rs1 = 5'd0;  rs2 = 5'd0;
        check("X0_RO ", 32'h00000000, 32'h00000000);

        // iii. both read ports return their own register concurrently
        write(5'd10, 32'h10101010);
        write(5'd11, 32'h01010101);
        rs1 = 5'd10; rs2 = 5'd11;
        check("TWOPRT", 32'h10101010, 32'h01010101);

        // iv. overwriting replaces the old contents
        write(5'd10, 32'h12345678);
        rs1 = 5'd10; rs2 = 5'd11;
        check("OVERWR", 32'h12345678, 32'h01010101);

        // v. synchronous reset clears the whole array
        rst = 1'b1;
        @(negedge clk);
        rst = 1'b0;
        rs1 = 5'd10; rs2 = 5'd11;
        check("RESET ", 32'h00000000, 32'h00000000);

        // WriteEnable low must leave the register untouched
        write(5'd12, 32'hAAAAAAAA);
        @(negedge clk);
        rd          = 5'd12;
        WriteData   = 32'hBBBBBBBB;
        WriteEnable = 1'b0;
        @(negedge clk);
        rs1 = 5'd12; rs2 = 5'd0;
        check("WE_LOW", 32'hAAAAAAAA, 32'h00000000);

        if (errors == 0)
            $display("=== ALL REGISTER FILE TESTS PASSED ===");
        else
            $display("=== %0d REGISTER FILE TEST(S) FAILED ===", errors);

        $finish;
    end

endmodule

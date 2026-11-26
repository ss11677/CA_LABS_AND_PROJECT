`timescale 1ns / 1ps
// Integrated testbench: Register File + ALU driven by an FSM
//
// The FSM loads two known constants into x1 and x2, reads them back through
// both read ports into the ALU, runs ADD, SUB, AND, OR, XOR, SLL and SRL in
// turn and writes each result into x4..x10, performs a BEQ-style compare and
// writes a flag register only when the ALU Zero flag is set, then writes x12
// and reads it in the very next cycle to prove read-after-write timing.
// A final sweep reads x0..x12 back and checks every value.
//
//   A = x1 = 0x10101010     B = x2 = 0x01010101
//   B[4:0] = 1, so SLL and SRL shift by one position

module RF_ALU_FSM_tb;

    reg clk;
    reg rst;

    // register file port signals, all driven by the FSM
    reg  [4:0]  rs1;
    reg  [4:0]  rs2;
    reg  [4:0]  rd;
    reg         writeEnable;
    wire [31:0] readData1;
    wire [31:0] readData2;

    // write-back multiplexor: either an ALU result or an FSM constant
    reg  [31:0] constData;
    reg         useALU;
    wire [31:0] writeData = useALU ? aluResult : constData;

    // ALU port signals
    reg  [3:0]  aluControl;
    wire [31:0] aluResult;
    wire        aluZero;

    integer errors;

    RegisterFile u_rf(
        .clk         (clk),
        .rst         (rst),
        .WriteEnable (writeEnable),
        .rs1         (rs1),
        .rs2         (rs2),
        .rd          (rd),
        .WriteData   (writeData),
        .ReadData1   (readData1),
        .ReadData2   (readData2)
    );

    ALU u_alu(
        .A          (readData1),
        .B          (readData2),
        .ALUControl (aluControl),
        .ALUResult  (aluResult),
        .Zero       (aluZero)
    );

    // 100 MHz clock
    always #5 clk = ~clk;

    // ---------------- FSM ----------------

    localparam [3:0] S_IDLE   = 4'd0,
                     S_WR_X1  = 4'd1,
                     S_WR_X2  = 4'd2,
                     S_WR_X3  = 4'd3,
                     S_OP     = 4'd4,
                     S_BEQ_NE = 4'd5,
                     S_BEQ_EQ = 4'd6,
                     S_RAW_WR = 4'd7,
                     S_RAW_RD = 4'd8,
                     S_VERIFY = 4'd9,
                     S_DONE   = 4'd10;

    reg [3:0] state;
    reg [3:0] nextState;
    reg [2:0] opIndex;        // 0..6, selects the ALU operation of this cycle
    reg [4:0] verifyIndex;    // 0..12, register read during the final sweep

    // ALU control code for each step of the operation sequence
    function [3:0] opCode;
        input [2:0] index;
        begin
            case (index)
                3'd0:    opCode = 4'b0010;   // ADD
                3'd1:    opCode = 4'b0110;   // SUB
                3'd2:    opCode = 4'b0000;   // AND
                3'd3:    opCode = 4'b0001;   // OR
                3'd4:    opCode = 4'b0011;   // XOR
                3'd5:    opCode = 4'b0100;   // SLL
                3'd6:    opCode = 4'b0101;   // SRL
                default: opCode = 4'b0010;
            endcase
        end
    endfunction

    // value every register is expected to hold once the sequence has run
    function [31:0] expected;
        input [4:0] index;
        begin
            case (index)
                5'd0:    expected = 32'h00000000;   // x0  hardwired zero
                5'd1:    expected = 32'h10101010;   // x1  constant A
                5'd2:    expected = 32'h01010101;   // x2  constant B
                5'd3:    expected = 32'h00000005;   // x3  constant
                5'd4:    expected = 32'h11111111;   // x4  ADD
                5'd5:    expected = 32'h0F0F0F0F;   // x5  SUB
                5'd6:    expected = 32'h00000000;   // x6  AND
                5'd7:    expected = 32'h11111111;   // x7  OR
                5'd8:    expected = 32'h11111111;   // x8  XOR
                5'd9:    expected = 32'h20202020;   // x9  SLL
                5'd10:   expected = 32'h08080808;   // x10 SRL
                5'd11:   expected = 32'h00000001;   // x11 BEQ flag
                5'd12:   expected = 32'hCAFEBABE;   // x12 read-after-write
                default: expected = 32'h00000000;
            endcase
        end
    endfunction

    // state register and counters
    always @(posedge clk) begin
        if (rst) begin
            state       <= S_IDLE;
            opIndex     <= 3'd0;
            verifyIndex <= 5'd0;
        end
        else begin
            state <= nextState;
            if (state == S_OP)
                opIndex <= opIndex + 3'd1;
            if (state == S_VERIFY)
                verifyIndex <= verifyIndex + 5'd1;
        end
    end

    // output decode and next-state logic
    always @(*) begin
        rs1         = 5'd0;
        rs2         = 5'd0;
        rd          = 5'd0;
        writeEnable = 1'b0;
        useALU      = 1'b0;
        constData   = 32'b0;
        aluControl  = 4'b0010;
        nextState   = S_IDLE;

        case (state)
            S_IDLE: begin
                nextState = S_WR_X1;
            end

            // load the two ALU operands and one spare constant
            S_WR_X1: begin
                rd          = 5'd1;
                constData   = 32'h10101010;
                writeEnable = 1'b1;
                nextState   = S_WR_X2;
            end
            S_WR_X2: begin
                rd          = 5'd2;
                constData   = 32'h01010101;
                writeEnable = 1'b1;
                nextState   = S_WR_X3;
            end
            S_WR_X3: begin
                rd          = 5'd3;
                constData   = 32'h00000005;
                writeEnable = 1'b1;
                nextState   = S_OP;
            end

            // one ALU operation per cycle, result written to x4 + opIndex
            S_OP: begin
                rs1         = 5'd1;
                rs2         = 5'd2;
                aluControl  = opCode(opIndex);
                rd          = 5'd4 + opIndex;
                useALU      = 1'b1;
                writeEnable = 1'b1;
                nextState   = (opIndex == 3'd6) ? S_BEQ_NE : S_OP;
            end

            // BEQ on two different registers: Zero stays low, so no write
            S_BEQ_NE: begin
                rs1         = 5'd1;
                rs2         = 5'd2;
                aluControl  = 4'b1000;
                rd          = 5'd11;
                constData   = 32'h00000001;
                writeEnable = aluZero;
                nextState   = S_BEQ_EQ;
            end

            // BEQ on the same register: Zero goes high and the flag is written
            S_BEQ_EQ: begin
                rs1         = 5'd1;
                rs2         = 5'd1;
                aluControl  = 4'b1000;
                rd          = 5'd11;
                constData   = 32'h00000001;
                writeEnable = aluZero;
                nextState   = S_RAW_WR;
            end

            // write x12, then read it in the immediately following cycle
            S_RAW_WR: begin
                rd          = 5'd12;
                constData   = 32'hCAFEBABE;
                writeEnable = 1'b1;
                nextState   = S_RAW_RD;
            end
            S_RAW_RD: begin
                rs1       = 5'd12;
                nextState = S_VERIFY;
            end

            // final sweep: read x0..x12 back, one register per cycle
            S_VERIFY: begin
                rs1       = verifyIndex;
                nextState = (verifyIndex == 5'd12) ? S_DONE : S_VERIFY;
            end

            S_DONE: begin
                nextState = S_DONE;
            end

            default: begin
                nextState = S_IDLE;
            end
        endcase
    end

    // ---------------- checking ----------------

    task report;
        input [8*6:1] name;
        input [31:0]  got;
        input [31:0]  exp;
        begin
            if (got === exp)
                $display("PASS  %0s  %h", name, got);
            else begin
                errors = errors + 1;
                $display("FAIL  %0s  %h  expected %h", name, got, exp);
            end
        end
    endtask

    always @(negedge clk) begin
        case (state)
            S_BEQ_NE:
                $display("BEQ   x1 vs x2  Zero=%b  WriteEnable=%b  (flag must stay clear)",
                         aluZero, writeEnable);
            S_BEQ_EQ:
                $display("BEQ   x1 vs x1  Zero=%b  WriteEnable=%b  (flag is written)",
                         aluZero, writeEnable);
            S_RAW_RD:
                report("RAW   ", readData1, 32'hCAFEBABE);
            S_VERIFY: begin
                if (readData1 === expected(verifyIndex))
                    $display("PASS  x%0d%0s-> %h",
                             verifyIndex, (verifyIndex < 10) ? "  " : " ", readData1);
                else begin
                    errors = errors + 1;
                    $display("FAIL  x%0d -> %h  expected %h",
                             verifyIndex, readData1, expected(verifyIndex));
                end
            end
            S_DONE: begin
                if (errors == 0)
                    $display("=== ALL RF + ALU + FSM TESTS PASSED ===");
                else
                    $display("=== %0d RF + ALU + FSM TEST(S) FAILED ===", errors);
                $finish;
            end
        endcase
    end

    initial begin
        errors = 0;
        clk    = 1'b0;
        rst    = 1'b1;
        repeat (2) @(negedge clk);
        rst = 1'b0;
    end

endmodule

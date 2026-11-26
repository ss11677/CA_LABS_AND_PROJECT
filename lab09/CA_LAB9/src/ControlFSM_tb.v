`timescale 1ns / 1ps
// Lab 9 - Testbench for the FSM that drives the control path
//
// Checks that the switches alone do not change the LEDs, that a press
// latches the instruction and the LEDs show its control word, that all
// fifteen instructions decode through the FSM, that a bouncing press still
// latches the right fields, and that reset clears the LEDs.

module ControlFSM_tb;

    reg         clk;
    reg         btnC;
    reg         btnU;
    reg  [15:0] sw;
    wire [15:0] led;

    integer errors;

    top_control_fsm u_dut(
        .clk  (clk),
        .btnC (btnC),
        .btnU (btnU),
        .sw   (sw),
        .led  (led)
    );

    always #5 clk = ~clk;

    localparam PASS_T = 40;   // one trip round the four states

    localparam [6:0] OP_RTYPE  = 7'b0110011,
                     OP_ADDI   = 7'b0010011,
                     OP_LOAD   = 7'b0000011,
                     OP_STORE  = 7'b0100011,
                     OP_BRANCH = 7'b1100011;

    // build the switch word from the instruction fields
    function [15:0] fields;
        input [6:0] opcode;
        input [2:0] funct3;
        input       funct7_5;
        begin
            fields = {5'b0, funct7_5, funct3, opcode};
        end
    endfunction

    task pressLatch;
        begin
            btnU = 1'b1;
            #(PASS_T);
            btnU = 1'b0;
            #(PASS_T * 3);
        end
    endtask

    // a press whose contact chatters on the way in and on the way out
    task pressLatchBouncing;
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
        input [8*22:1] name;
        input [15:0]   got;
        input [15:0]   exp;
        begin
            if (got === exp)
                $display("PASS  %0s  %b", name, got[11:0]);
            else begin
                errors = errors + 1;
                $display("FAIL  %0s  %b  expected %b", name, got[11:0], exp[11:0]);
            end
        end
    endtask

    // set the switches, latch them, and check the control word on the LEDs
    task decode;
        input [8*22:1] name;
        input [6:0]    opcode;
        input [2:0]    funct3;
        input          funct7_5;
        input [11:0]   exp;
        begin
            sw = fields(opcode, funct3, funct7_5);
            #(PASS_T);
            pressLatch;
            check(name, led, {4'b0, exp});
        end
    endtask

    //                     RegWrite ALUSrc MemRead MemWrite MemtoReg Branch ALUOp ALUControl
    localparam [11:0] EXP_ADD  = 12'b1_0_0_0_0_0_10_0010;
    localparam [11:0] EXP_SUB  = 12'b1_0_0_0_0_0_10_0110;
    localparam [11:0] EXP_SLL  = 12'b1_0_0_0_0_0_10_0100;
    localparam [11:0] EXP_SRL  = 12'b1_0_0_0_0_0_10_0101;
    localparam [11:0] EXP_AND  = 12'b1_0_0_0_0_0_10_0000;
    localparam [11:0] EXP_OR   = 12'b1_0_0_0_0_0_10_0001;
    localparam [11:0] EXP_XOR  = 12'b1_0_0_0_0_0_10_0011;
    localparam [11:0] EXP_ADDI = 12'b1_1_0_0_0_0_00_0010;
    localparam [11:0] EXP_LOAD = 12'b1_1_1_0_1_0_00_0010;
    localparam [11:0] EXP_STOR = 12'b0_1_0_1_0_0_00_0010;
    localparam [11:0] EXP_BEQ  = 12'b0_0_0_0_0_1_01_1000;
    localparam [11:0] EXP_NONE = 12'b0_0_0_0_0_0_00_0010;

    initial begin
        $dumpfile("ControlFSM_tb.vcd");
        $dumpvars(0, ControlFSM_tb);

        errors = 0;
        clk    = 1'b0;
        btnC   = 1'b1;
        btnU   = 1'b0;
        sw     = 16'd0;

        #100;
        btnC = 1'b0;
        #(PASS_T * 3);

        $display("--- 1. out of reset the opcode is 0, which writes nothing ---");
        check("after reset         ", led, {4'b0, EXP_NONE});

        $display("--- 2. switches alone do not change the LEDs ---");
        sw = fields(OP_RTYPE, 3'b000, 1'b0);
        #(PASS_T * 4);
        check("switches not latched", led, {4'b0, EXP_NONE});

        $display("--- 3. pressing the button latches the instruction ---");
        pressLatch;
        check("ADD after latch     ", led, {4'b0, EXP_ADD});

        $display("--- 4. every required instruction decodes ---");
        decode("SUB                 ", OP_RTYPE,  3'b000, 1'b1, EXP_SUB);
        decode("SLL                 ", OP_RTYPE,  3'b001, 1'b0, EXP_SLL);
        decode("SRL                 ", OP_RTYPE,  3'b101, 1'b0, EXP_SRL);
        decode("AND                 ", OP_RTYPE,  3'b111, 1'b0, EXP_AND);
        decode("OR                  ", OP_RTYPE,  3'b110, 1'b0, EXP_OR);
        decode("XOR                 ", OP_RTYPE,  3'b100, 1'b0, EXP_XOR);
        decode("ADDI                ", OP_ADDI,   3'b000, 1'b0, EXP_ADDI);
        decode("LW                  ", OP_LOAD,   3'b010, 1'b0, EXP_LOAD);
        decode("LH                  ", OP_LOAD,   3'b001, 1'b0, EXP_LOAD);
        decode("LB                  ", OP_LOAD,   3'b000, 1'b0, EXP_LOAD);
        decode("SW                  ", OP_STORE,  3'b010, 1'b0, EXP_STOR);
        decode("SH                  ", OP_STORE,  3'b001, 1'b0, EXP_STOR);
        decode("SB                  ", OP_STORE,  3'b000, 1'b0, EXP_STOR);
        decode("BEQ                 ", OP_BRANCH, 3'b000, 1'b0, EXP_BEQ);
        decode("ADD again           ", OP_RTYPE,  3'b000, 1'b0, EXP_ADD);

        $display("--- 5. the LEDs hold the last latched instruction ---");
        sw = fields(OP_BRANCH, 3'b000, 1'b0);
        #(PASS_T * 4);
        check("still ADD, not BEQ  ", led, {4'b0, EXP_ADD});

        $display("--- 6. a bouncing press latches the right fields ---");
        pressLatchBouncing;
        check("BEQ after bounce    ", led, {4'b0, EXP_BEQ});

        $display("--- 7. reset clears the LEDs ---");
        btnC = 1'b1;
        #(PASS_T);
        check("LEDs in reset       ", led, 16'd0);
        btnC = 1'b0;
        #(PASS_T * 3);
        check("opcode 0 after reset", led, {4'b0, EXP_NONE});

        if (errors == 0)
            $display("=== ALL CONTROL FSM TESTS PASSED ===");
        else
            $display("=== %0d CONTROL FSM TEST(S) FAILED ===", errors);
        $finish;
    end

endmodule

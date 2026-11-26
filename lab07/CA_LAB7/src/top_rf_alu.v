`timescale 1ns / 1ps
// Lab 7 Task 3 top level
// Register File + ALU driven by an FSM, with the Lab 5 switch, debouncer and
// LED interfaces instantiated unmodified.
//
// After reset the FSM loads the two fixed operands into x1 and x2 by itself
// and then sits in VIEW, where the register selected by sw[4:0] is shown on
// the LEDs. btnU runs either one operation or the whole seven-operation
// sweep used in simulation.
//
//   btnC        reset
//   btnU        step
//   sw[4:0]     register address: destination of a write, and the register
//               shown on the LEDs
//   sw[8:5]     ALUControl for the single-step operation
//   sw[9]       forces WriteEnable for the single-step operation
//   sw[10]      0 = single step, 1 = run the full sweep, writing the
//               ADD, SUB, AND, OR, XOR, SLL, SRL results into x4..x10
//   sw[15:14]   LED view: 00 low half, 01 high half, 1x status word
//
//   status word  led[3:0]  ALUControl    led[8:4]  register address
//                led[11:9] FSM state     led[12]   WriteEnable
//                led[13]   Zero
//
// The read multiplexor feeding the gate-level ripple-carry ALU is too slow for
// a 100 MHz cycle, so the whole datapath runs on coreClk, the 100 MHz board
// clock divided by four by the Lab 5 clock_divider (25 MHz, 40 ns period).

module top_rf_alu(
    input         clk,
    input         btnC,
    input         btnU,
    input  [15:0] sw,
    output [15:0] led
);

    localparam [31:0] OPERAND_A = 32'h10101010;
    localparam [31:0] OPERAND_B = 32'h01010101;

    localparam [2:0] S_INIT1 = 3'd0,
                     S_INIT2 = 3'd1,
                     S_VIEW  = 3'd2,
                     S_EXEC  = 3'd3,
                     S_AUTO  = 3'd4;

    // ---------------- Lab 5 interfaces ----------------

    wire        rst;
    wire        step_db;
    wire        coreClk;
    wire [31:0] switch_data;
    reg  [15:0] led_value;

    debouncer u_db_rst (.clk(clk), .pbin(btnC), .pbout(rst));
    debouncer u_db_step(.clk(clk), .pbin(btnU), .pbout(step_db));

    // MAX_COUNT = 1 toggles every two input clocks, so coreClk = clk / 4
    clock_divider #(.MAX_COUNT(1)) u_clkdiv(
        .clk_in  (clk),
        .rst     (rst),
        .clk_out (coreClk)
    );

    // the Lab 5 "leds" module is the switch read port
    leds u_switch_reader(
        .clk         (coreClk),
        .rst         (rst),
        .btns        (16'd0),
        .writeData   (32'd0),
        .writeEnable (1'b0),
        .readEnable  (1'b1),
        .memAddress  (30'd0),
        .switches    (sw),
        .readData    (switch_data)
    );

    // the Lab 5 "switches" module is the LED write port
    switches u_led_writer(
        .clk         (coreClk),
        .rst         (rst),
        .writeData   ({16'd0, led_value}),
        .writeEnable (1'b1),
        .readEnable  (1'b0),
        .memAddress  (30'd0),
        .readData    (),
        .leds        (led)
    );

    wire [15:0] swIn;

    // rising edge detect, so a held button steps the FSM only once
    reg step_q;
    always @(posedge coreClk)
        step_q <= step_db;

    wire step_pulse = step_db & ~step_q;

    // ---------------- datapath ----------------

    reg  [4:0]  rs1;
    reg  [4:0]  rs2;
    reg  [4:0]  rd;
    reg         writeEnable;
    reg  [3:0]  aluControl;
    reg  [31:0] constData;
    reg         useALU;

    wire [31:0] readData1;
    wire [31:0] readData2;
    wire [31:0] aluResult;
    wire        aluZero;

    // write-back multiplexor: either an ALU result or an FSM constant
    wire [31:0] writeData = useALU ? aluResult : constData;

    RegisterFile u_rf(
        .clk         (coreClk),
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

    // ---------------- FSM ----------------

    reg [2:0] state;
    reg [2:0] nextState;
    reg [2:0] opIndex;

    // ALU control code for each step of the sweep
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

    // asynchronous reset: coreClk is stopped while rst is asserted, so the
    // FSM has to be forced to S_INIT1 without waiting for a clock edge
    always @(posedge coreClk or posedge rst) begin
        if (rst) begin
            state   <= S_INIT1;
            opIndex <= 3'd0;
        end
        else begin
            state <= nextState;
            if (state == S_AUTO)
                opIndex <= opIndex + 3'd1;
            else if (state == S_VIEW)
                opIndex <= 3'd0;
        end
    end

    always @(*) begin
        rs1         = swIn[4:0];
        rs2         = 5'd00010;
        rd          = swIn[15: 11];
        writeEnable = swIn[9];
        useALU      = 1'b0;
        constData   = 32'b0;
        aluControl  = swIn[8:5];
        nextState   = S_VIEW;

        case (state)
            // load the two fixed operands straight out of reset
            S_INIT1: begin
//                rd          = 5'd1;
                constData   = OPERAND_A;
//                writeEnable = 1'b1;
                nextState   = S_INIT2;
            end
            S_INIT2: begin
                rd          = 5'd2;
                constData   = OPERAND_B;
                writeEnable = 1'b1;
                nextState   = S_VIEW;
            end

            // idle: sw[4:0] selects the register on the LEDs
            S_VIEW: begin
                nextState = step_pulse ? (swIn[10] ? S_AUTO : S_EXEC) : S_VIEW;
            end

            // one switch-selected operation on x1 and x2
            S_EXEC: begin
                rs1         = 5'd1;
                rs2         = 5'd2;
                rd          = swIn[15:11];
                writeEnable = swIn[9];
                useALU      = 1'b1;
                nextState   = S_VIEW;
            end

            // the simulation sweep: one operation per clock into x4..x10
            S_AUTO: begin
                rs1         = 5'd1;
                rs2         = 5'd2;
                aluControl  = opCode(opIndex);
                rd          = 5'd4 + opIndex;
                writeEnable = 1'b1;
                useALU      = 1'b1;
                nextState   = (opIndex == 3'd6) ? S_VIEW : S_AUTO;
            end

            default: begin
                nextState = S_VIEW;
            end
        endcase
    end

    // ---------------- LED view ----------------

//    always @(*) begin
//        case (swIn[15:14])
//            2'b00:   led_value = readData1[15:0];
//            2'b01:   led_value = readData1[31:16];
//            default: led_value = {2'b00, aluZero, writeEnable, state, rs1, aluControl};
//        endcase
//    end

endmodule

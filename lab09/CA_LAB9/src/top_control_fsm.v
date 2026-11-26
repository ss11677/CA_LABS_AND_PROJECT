`timescale 1ns / 1ps
// Lab 9 - FPGA top level: control path verified with switches and LEDs
//
//   IDLE -> READ_SWITCHES -> DECODE -> WRITE_LED -> back to READ_SWITCHES
//
// The loop free runs, but READ_SWITCHES only latches new fields when btnU
// has been pressed since the last pass, so the LEDs hold the control word of
// the latched instruction. Moving the switches changes nothing until the
// button is pressed, which shows the LEDs are a decode and not the switch
// positions wired through.
//
//   sw[6:0] opcode   sw[9:7] funct3   sw[10] funct7[5]   btnC reset   btnU latch
//
//   led[11] RegWrite  led[10] ALUSrc   led[9] MemRead   led[8] MemWrite
//   led[7]  MemtoReg  led[6]  Branch   led[5:4] ALUOp   led[3:0] ALUControl
//
// Only funct7[5] is brought to a switch, so the top level rebuilds the full
// field as {1'b0, sw[10], 5'b0}. Everything runs on the 100 MHz board clock;
// a latch only ever captures the switches as they are, so repeating it is
// harmless and bounce cannot corrupt the capture.

module top_control_fsm(
    input         clk,
    input         btnC,
    input         btnU,
    input  [15:0] sw,
    output [15:0] led
);

    localparam [1:0] S_IDLE          = 2'd0,
                     S_READ_SWITCHES = 2'd1,
                     S_DECODE        = 2'd2,
                     S_WRITE_LED     = 2'd3;

    // ---------------- Lab 5 interfaces ----------------

    wire rst;
    wire latch_db;

    debouncer u_db_rst  (.clk(clk), .pbin(btnC), .pbout(rst));
    debouncer u_db_latch(.clk(clk), .pbin(btnU), .pbout(latch_db));

    reg latch_q;
    always @(posedge clk)
        latch_q <= latch_db;

    wire latch_pulse = latch_db & ~latch_q;

    // the Lab 5 "leds" module is the switch read port
    wire [31:0] switchReadData;

    leds u_switch_port(
        .clk         (clk),
        .rst         (rst),
        .btns        (16'd0),
        .writeData   (32'd0),
        .writeEnable (1'b0),
        .readEnable  (1'b1),
        .memAddress  (30'd0),
        .switches    (sw),
        .readData    (switchReadData)
    );

    // the Lab 5 "switches" module is the LED write port
    reg  [15:0] ledValue;
    reg         ledWrite;

    switches u_led_port(
        .clk         (clk),
        .rst         (rst),
        .writeData   ({16'd0, ledValue}),
        .writeEnable (ledWrite),
        .readEnable  (1'b0),
        .memAddress  (30'd0),
        .readData    (),
        .leds        (led)
    );

    wire [15:0] swIn = switchReadData[15:0];

    // ---------------- control path ----------------

    reg [6:0] opcode;
    reg [2:0] funct3;
    reg [6:0] funct7;

    wire       RegWrite, ALUSrc, MemRead, MemWrite, MemtoReg, Branch;
    wire [1:0] ALUOp;
    wire [3:0] ALUControl;

    ControlPath u_control(
        .opcode     (opcode),
        .funct3     (funct3),
        .funct7     (funct7),
        .RegWrite   (RegWrite),
        .ALUSrc     (ALUSrc),
        .MemRead    (MemRead),
        .MemWrite   (MemWrite),
        .MemtoReg   (MemtoReg),
        .Branch     (Branch),
        .ALUOp      (ALUOp),
        .ALUControl (ALUControl)
    );

    wire [15:0] controlWord = {4'b0000, RegWrite, ALUSrc, MemRead, MemWrite,
                               MemtoReg, Branch, ALUOp, ALUControl};

    // ---------------- FSM ----------------

    reg [1:0] state;
    reg [1:0] nextState;
    reg       latch_req;   // remembers a press until READ_SWITCHES uses it

    always @(posedge clk) begin
        if (rst) begin
            state     <= S_IDLE;
            opcode    <= 7'b0;
            funct3    <= 3'b0;
            funct7    <= 7'b0;
            latch_req <= 1'b0;
        end
        else begin
            state <= nextState;

            // new fields are taken only when the button has been pressed
            if (state == S_READ_SWITCHES && latch_req) begin
                opcode <= swIn[6:0];
                funct3 <= swIn[9:7];
                funct7 <= {1'b0, swIn[10], 5'b0};
            end

            if (latch_pulse)
                latch_req <= 1'b1;
            else if (state == S_READ_SWITCHES)
                latch_req <= 1'b0;
        end
    end

    always @(*) begin
        ledValue  = controlWord[15:0];
        ledWrite  = 1'b0;
        nextState = S_IDLE;

        case (state)
            S_IDLE:          nextState = S_READ_SWITCHES;
            S_READ_SWITCHES: nextState = S_DECODE;

            // the control path is combinational on the latched fields; this
            // state gives it a cycle of its own so the waveform shows the
            // decode as a separate step from the capture
            S_DECODE:        nextState = S_WRITE_LED;

            S_WRITE_LED: begin
                ledWrite  = 1'b1;
                nextState = S_READ_SWITCHES;
            end

            default: nextState = S_IDLE;
        endcase
    end

endmodule

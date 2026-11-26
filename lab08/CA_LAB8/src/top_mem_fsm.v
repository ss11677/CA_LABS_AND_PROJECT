`timescale 1ns / 1ps
// Lab 8 Task 3 - FPGA top level: memory system exercised by a simple FSM
//
//   IDLE -> READ_SWITCHES -> WRITE_DATAMEM -> READ_DATAMEM -> WRITE_LED
//              ^                                                  |
//              +--------------------------------------------------+
//
// The FSM stands in for the processor: every access it makes is an ordinary
// address on the bus and the decoder decides which device answers.
//
//   sw[15:6]  the 10-bit address to use      sw[5:0]  the 6-bit value
//   btnC      reset                          btnU     store the value
//   led       whatever is held at address sw[15:6]
//
//   READ_SWITCHES   address 768       read the switch port
//   WRITE_DATAMEM   address sw[15:6]  store sw[5:0], only if btnU was pressed
//   READ_DATAMEM    address sw[15:6]  read that location back
//   WRITE_LED       address 512       drive the value onto the LEDs
//
// The loop free runs, so the LEDs always show what is held at the selected
// address. Changing sw[5:0] alone does nothing until btnU is pressed, and
// winding sw[15:6] back to an earlier address brings that value back, which
// shows the locations hold their values independently.
//
// sw[15:6] is the full 10-bit bus address, so 512-767 reaches the LED port
// (write only, reads back 0) and 768-1023 the switch port.
//
// Everything runs on the 100 MHz board clock. A store only writes the value
// currently on the switches, so a bouncing press writes the same value to
// the same address and changes nothing.
module top_mem_fsm(
    input         clk,
    input         btnC,
    input         btnU,
    input  [15:0] sw,
    output [15:0] led
);

    localparam [31:0] LED_BASE    = 32'd512;
    localparam [31:0] SWITCH_BASE = 32'd768;

    localparam [2:0] S_IDLE          = 3'd0,
                     S_READ_SWITCHES = 3'd1,
                     S_WRITE_DATAMEM = 3'd2,
                     S_READ_DATAMEM  = 3'd3,
                     S_WRITE_LED     = 3'd4;

    // ---------------- Lab 5 interfaces ----------------

    wire rst;
    wire save_db;

    debouncer u_db_rst (.clk(clk), .pbin(btnC), .pbout(rst));
    debouncer u_db_save(.clk(clk), .pbin(btnU), .pbout(save_db));

    // rising edge detect, so holding the button does not keep re-arming the
    // save request after it has been consumed
    reg save_q;
    always @(posedge clk)
        save_q <= save_db;

    wire save_pulse = save_db & ~save_q;

    // ---------------- memory system ----------------

    reg  [31:0] address;
    reg         readEnable;
    reg         writeEnable;
    reg  [31:0] writeData;
    wire [31:0] readData;

    addressDecoderTop u_mem(
        .clk         (clk),
        .rst         (rst),
        .address     (address),
        .readEnable  (readEnable),
        .writeEnable (writeEnable),
        .writeData   (writeData),
        .switches    (sw),
        .readData    (readData),
        .leds        (led)
    );

    // ---------------- FSM ----------------

    // Reset clears the whole data memory. The array is distributed RAM and
    // has no reset port, so instead of resetting it the FSM sweeps it: after
    // reset is released, 512 consecutive cycles write zero to words 0..511.
    // At 100 MHz that is 5.12 us - over before the button is back up. Giving
    // DataMemory a reset port instead would force the array into about 16000
    // flip-flops and lose the RAM entirely.
    reg [9:0] clearAddr;
    reg       clearing;

    always @(posedge clk) begin
        if (rst) begin
            clearing  <= 1'b1;
            clearAddr <= 10'd0;
        end
        else if (clearing) begin
            clearAddr <= clearAddr + 10'd1;
            if (clearAddr == 10'd511)
                clearing <= 1'b0;
        end
    end

    reg [2:0]  state;
    reg [2:0]  nextState;
    reg [15:0] switchValue;  // whole switch word captured from the switch port
    reg [31:0] memValue;     // value read back out of the selected location
    reg        save_req;     // remembers a press until WRITE_DATAMEM uses it

    // the captured switch word splits into an address and a value
    wire [31:0] selAddress = {22'd0, switchValue[15:6]};
    wire [31:0] selData    = {26'd0, switchValue[5:0]};

    always @(posedge clk) begin
        if (rst) begin
            state       <= S_IDLE;
            switchValue <= 16'd0;
            memValue    <= 32'd0;
            save_req    <= 1'b0;
        end
        else if (!clearing) begin
            state <= nextState;

            if (state == S_READ_SWITCHES)
                switchValue <= readData[15:0];

            if (state == S_READ_DATAMEM)
                memValue <= readData;

            // a press anywhere in the loop is held until it has been used
            if (save_pulse)
                save_req <= 1'b1;
            else if (state == S_WRITE_DATAMEM)
                save_req <= 1'b0;
        end
    end

    always @(*) begin
        address     = selAddress;
        readEnable  = 1'b0;
        writeEnable = 1'b0;
        writeData   = 32'd0;
        nextState   = S_IDLE;

        // while the sweep runs it owns the bus, writing zero word by word
        if (clearing) begin
            address     = {22'd0, clearAddr};
            writeEnable = 1'b1;
            writeData   = 32'd0;
        end
        else
        case (state)
            S_IDLE: begin
                nextState = S_READ_SWITCHES;
            end

            S_READ_SWITCHES: begin
                address    = SWITCH_BASE;
                readEnable = 1'b1;
                nextState  = S_WRITE_DATAMEM;
            end

            // the only state that writes the data memory, and only when the
            // save button has been pressed since the previous pass
            S_WRITE_DATAMEM: begin
                address     = selAddress;
                writeEnable = save_req;
                writeData   = selData;
                nextState   = S_READ_DATAMEM;
            end

            S_READ_DATAMEM: begin
                address    = selAddress;
                readEnable = 1'b1;
                nextState  = S_WRITE_LED;
            end

            S_WRITE_LED: begin
                address     = LED_BASE;
                writeEnable = 1'b1;
                writeData   = memValue;
                nextState   = S_READ_SWITCHES;
            end

            default: begin
                nextState = S_IDLE;
            end
        endcase
    end

endmodule

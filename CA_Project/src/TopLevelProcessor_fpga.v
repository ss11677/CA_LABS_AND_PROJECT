`timescale 1ns / 1ps
// Board wrapper for the Basys 3 - course project
//
// The project requires a 1 MHz processor clock. clock_divider toggles its
// output every MAX_COUNT + 1 = 50 board cycles, so one period is 100 cycles
// of the 100 MHz board clock = 1 MHz. Any visible delay (for example one
// count per second on the LEDs) is made by delay loops in the assembly
// program, not by slowing the hardware down.
//
// The LEDs are the processor's memory-mapped LED register (sw to 512) and the
// switches are read with lw from 768, as set up by the address decoder.
// Ports match TopLevelProcessor.xdc.
//
// Which program runs is chosen by MEM_FILE below, then re-synthesize:
//   "program.mem"  - Task 1:  Lab 10 countdown FSM
//   "task2a.mem"   - Task 2b: recursive factorial (Task 2a program)

module TopLevelProcessor_fpga(
    input         clk,
    input         rst,
    input  [15:0] switches,
    output [15:0] leds
);

    wire cpu_clk;

    clock_divider #(.MAX_COUNT(49)) u_div(
        .clk_in  (clk),
        .rst     (rst),
        .clk_out (cpu_clk)
    );

    TopLevelProcessor #(.MEM_FILE("task2a.mem")) u_cpu(
        .clk      (cpu_clk),
        .rst      (rst),
        .switches (switches),
        .leds     (leds)
    );

endmodule

`timescale 1ns / 1ps
// 2-input XOR gate

module xorGate(
    input  a,
    input  b,
    output y
);

    xor g0(y, a, b);

endmodule

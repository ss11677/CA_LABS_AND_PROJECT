`timescale 1ns / 1ps
// 2-input OR gate

module orGate(
    input  a,
    input  b,
    output y
);

    or g0(y, a, b);

endmodule

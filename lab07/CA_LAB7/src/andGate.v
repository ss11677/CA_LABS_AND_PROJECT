`timescale 1ns / 1ps
// 2-input AND gate

module andGate(
    input  a,
    input  b,
    output y
);

    and g0(y, a, b);

endmodule

`timescale 1ns / 1ps
// Load extension unit - shapes the loaded word before write back
//
//   funct3   instruction   result
//   010      lw            whole word
//   001      lh            selected half-word, sign-extended
//   101      lhu           selected half-word, zero-extended
//
// halfSelect is address[1]: 0 takes bits [15:0], 1 takes bits [31:16]
// (little-endian, so the lower address holds the lower half).

module loadExtend(
    input      [31:0] memData,
    input      [2:0]  funct3,
    input             halfSelect,
    output reg [31:0] loadData
);

    wire [15:0] half;

    assign half = halfSelect ? memData[31:16] : memData[15:0];

    always @(*) begin
        case (funct3)
            3'b001:  loadData = {{16{half[15]}}, half};    // lh
            3'b101:  loadData = {16'b0, half};             // lhu
            default: loadData = memData;                   // lw
        endcase
    end

endmodule

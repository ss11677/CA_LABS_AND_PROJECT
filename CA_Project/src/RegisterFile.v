`timescale 1ns / 1ps
// 32 x 32 register file for a single-cycle RISC-V processor (RV32I)
//
// Follows the structure given in class: one behavioural register array,
// two asynchronous read ports and one synchronous write port.
// x0 is protected on both sides - the rd != 0 test stops it ever being
// written, and the read multiplexors force zero when rs1 or rs2 is 0.

module RegisterFile(
    input         clk,
    input         rst,
    input         WriteEnable,
    input  [4:0]  rs1,
    input  [4:0]  rs2,
    input  [4:0]  rd,
    input  [31:0] WriteData,
    output [31:0] ReadData1,
    output [31:0] ReadData2
);

    reg [31:0] regfile [0:31];

    integer i;

    // one synchronous write port; a write aimed at x0 is discarded
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1)
                regfile[i] <= 32'b0;
        end
        else if (WriteEnable && rd != 5'd0) begin
            regfile[rd] <= WriteData;
        end
    end

    // two asynchronous read ports; x0 always reads as zero
    assign ReadData1 = (rs1 == 5'd0) ? 32'b0 : regfile[rs1];
    assign ReadData2 = (rs2 == 5'd0) ? 32'b0 : regfile[rs2];

endmodule

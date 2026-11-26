`timescale 1ns / 1ps
module instructionMemory_tb;
    reg  [31:0] instAddress;
    wire [31:0] instruction;

    reg [31:0] words [0:63];    // Venus dump: one 32-bit word per line
    integer i;

    instructionMemory uut (
        .instAddress(instAddress),
        .instruction(instruction)
    );

    initial begin
        $readmemh("program.mem", words);

        // split each word into 4 bytes, little-endian
        for (i = 0; i < 64; i = i + 1) begin
            uut.memory[4*i]     = words[i][7:0];
            uut.memory[4*i + 1] = words[i][15:8];
            uut.memory[4*i + 2] = words[i][23:16];
            uut.memory[4*i + 3] = words[i][31:24];
        end

        // step PC by 4 through all 33 instructions
        for (instAddress = 0; instAddress <= 32'h80; instAddress = instAddress + 4) begin
            #10;
            $display("PC = 0x%h  instruction = 0x%h", instAddress, instruction);
        end
        $finish;
    end
endmodule

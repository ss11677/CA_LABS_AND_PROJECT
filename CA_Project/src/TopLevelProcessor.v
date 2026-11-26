`timescale 1ns / 1ps
// Lab 11 Task 2 - Single-cycle RISC-V (RV32I) processor, top level
//
// Supported instructions: add, sub, sll, srl, xor, or, and, addi,
//                         lw, lh, lhu, sw, sh, beq, blt, jal, jalr
//
// Reused modules:
//   Lab 6/7  ALU, RegisterFile
//   Lab 8    addressDecoderTop (DataMemory + AddressDecoder + LED/switch ports)
//   Lab 9    MainControl, ALUControl
//   Lab 11   ProgramCounter, pcAdder, branchAdder, mux2, immGen, instructionMemory
//   Project  loadExtend (lh / lhu), branchControl (beq / blt / jal),
//            sh in DataMemory, J-type immediate in immGen, u_linkMux (jal/jalr),
//            u_jalrMux (jalr)
//
// Memory map (from Lab 8): 0-511 data memory, 512-767 LEDs, 768-1023 switches,
// so  sw rX, 512(x0)  drives the LEDs and  lw rX, 768(x0)  reads the switches.

module TopLevelProcessor #(
    parameter MEM_FILE = "program.mem"     // program for synthesis, passed to u_imem
)(
    input         clk,
    input         rst,
    input  [15:0] switches,
    output [15:0] leds
);

    // ---------------- program counter path ----------------
    wire [31:0] PC, PCNext, PCPlus4, BranchTarget, PCBranch, JalrTarget;
    wire        PCSrc;

    ProgramCounter u_pc(
        .clk    (clk),
        .rst    (rst),
        .PCNext (PCNext),
        .PC     (PC)
    );

    pcAdder u_pcAdder(
        .PC      (PC),
        .PCPlus4 (PCPlus4)
    );

    // ---------------- fetch ----------------
    wire [31:0] instruction;

    instructionMemory #(.MEM_FILE(MEM_FILE)) u_imem(
        .address     (PC),
        .instruction (instruction)
    );

    wire [6:0] opcode, funct7;
    wire [4:0] rd, rs1, rs2;
    wire [2:0] funct3;

    assign opcode = instruction[6:0];
    assign rd     = instruction[11:7];
    assign funct3 = instruction[14:12];
    assign rs1    = instruction[19:15];
    assign rs2    = instruction[24:20];
    assign funct7 = instruction[31:25];

    // ---------------- control ----------------
    wire       RegWrite, ALUSrc, MemRead, MemWrite, MemtoReg, Branch, Jump, Jalr;
    wire [1:0] ALUOp;
    wire [3:0] ALUCtrl;

    MainControl u_mainControl(
        .opcode   (opcode),
        .RegWrite (RegWrite),
        .ALUSrc   (ALUSrc),
        .MemRead  (MemRead),
        .MemWrite (MemWrite),
        .MemtoReg (MemtoReg),
        .Branch   (Branch),
        .Jump     (Jump),
        .Jalr     (Jalr),
        .ALUOp    (ALUOp)
    );

    ALUControl u_aluControl(
        .ALUOp      (ALUOp),
        .funct7     (funct7),
        .funct3     (funct3),
        .ALUControl (ALUCtrl)
    );

    // ---------------- decode / register read ----------------
    wire [31:0] ReadData1, ReadData2, WriteBackData, imm;

    RegisterFile u_regFile(
        .clk         (clk),
        .rst         (rst),
        .WriteEnable (RegWrite),
        .rs1         (rs1),
        .rs2         (rs2),
        .rd          (rd),
        .WriteData   (WriteBackData),
        .ReadData1   (ReadData1),
        .ReadData2   (ReadData2)
    );

    immGen u_immGen(
        .inst (instruction),
        .imm  (imm)
    );

    // ---------------- execute ----------------
    wire [31:0] ALUInB, ALUResult;
    wire        Zero, LessThan;

    mux2 u_aluSrcMux(
        .in0 (ReadData2),
        .in1 (imm),
        .sel (ALUSrc),
        .out (ALUInB)
    );

    ALU u_alu(
        .A          (ReadData1),
        .B          (ALUInB),
        .ALUControl (ALUCtrl),
        .ALUResult  (ALUResult),
        .Zero       (Zero),
        .LessThan   (LessThan)
    );

    branchAdder u_branchAdder(
        .PC           (PC),
        .imm          (imm),
        .BranchTarget (BranchTarget)
    );

    // PCSrc = 1: jal always; beq when Zero; blt when LessThan
    branchControl u_branchControl(
        .Branch   (Branch),
        .Jump     (Jump),
        .funct3   (funct3),
        .Zero     (Zero),
        .LessThan (LessThan),
        .PCSrc    (PCSrc)
    );

    mux2 u_pcMux(
        .in0 (PCPlus4),
        .in1 (BranchTarget),
        .sel (PCSrc),
        .out (PCBranch)
    );

    // jalr: next PC = rs1 + imm from the ALU, with bit 0 cleared (RISC-V rule)
    assign JalrTarget = {ALUResult[31:1], 1'b0};

    mux2 u_jalrMux(
        .in0 (PCBranch),
        .in1 (JalrTarget),
        .sel (Jalr),
        .out (PCNext)
    );

    // ---------------- memory (data memory + LEDs + switches) ----------------
    wire [31:0] MemReadData;

    addressDecoderTop u_memSystem(
        .clk         (clk),
        .rst         (rst),
        .address     (ALUResult),
        .readEnable  (MemRead),
        .writeEnable (MemWrite),
        .funct3      (funct3),
        .writeData   (ReadData2),
        .switches    (switches),
        .readData    (MemReadData),
        .leds        (leds)
    );

    // lw passes the word through; lh / lhu take half of it and extend
    wire [31:0] LoadData;

    loadExtend u_loadExtend(
        .memData    (MemReadData),
        .funct3     (funct3),
        .halfSelect (ALUResult[1]),
        .loadData   (LoadData)
    );

    // ---------------- write back ----------------
    wire [31:0] ResultData;

    mux2 u_wbMux(
        .in0 (ALUResult),
        .in1 (LoadData),
        .sel (MemtoReg),
        .out (ResultData)
    );

    // jal and jalr write the return address PC + 4 into rd instead
    mux2 u_linkMux(
        .in0 (ResultData),
        .in1 (PCPlus4),
        .sel (Jump),
        .out (WriteBackData)
    );

endmodule

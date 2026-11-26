# Lab 11 / project test program - exercises every supported instruction
# (project additions: lh/lhu + sh, blt, jal, jalr)
# Assemble in Venus and dump to compare against test.mem
        addi x1, x0, 5
        addi x2, x0, 3
        add  x3, x1, x2          # 8
        sub  x4, x1, x2          # 2
        and  x5, x1, x2          # 1
        or   x6, x1, x2          # 7
        xor  x7, x1, x2          # 6
        sll  x8, x1, x2          # 40
        srl  x9, x8, x2          # 5
        sw   x3, 8(x0)           # mem word 2 = 8
        lw   x10, 8(x0)          # x10 = 8
        beq  x10, x3, skip       # taken
        addi x11, x0, 1          # skipped, x11 stays 0
skip:   addi x12, x0, -1         # 0xFFFFFFFF, checks sign extension
        addi x15, x0, 5          # build 0x0004FFFF
        addi x16, x0, 16
        sll  x15, x15, x16       # 0x00050000
        addi x15, x15, -1        # 0x0004FFFF
        sw   x15, 12(x0)         # mem word 3 = 0x0004FFFF
        lh   x17, 12(x0)         # lower half 0xFFFF sign-extended -> 0xFFFFFFFF
        lhu  x18, 12(x0)         # lower half 0xFFFF zero-extended -> 0x0000FFFF
        lh   x19, 14(x0)         # upper half 0x0004 -> 0x00000004
        sh   x2, 14(x0)          # sh: upper half of word 3 = 0x0003
        lw   x20, 12(x0)         # x20 = 0x0003FFFF (lower half kept)
        sh   x1, 16(x0)          # sh: lower half of word 4 = 0x0005
        lh   x21, 16(x0)         # x21 = 5
        blt  x12, x1, less       # blt: -1 < 5 signed -> taken
        addi x22, x0, 1          # skipped, x22 stays 0
less:   blt  x1, x2, wrong       # 5 < 3 false -> not taken
        addi x23, x0, 7          # executed, x23 = 7
        blt  x1, x1, wrong       # 5 < 5 false (equal) -> not taken
        jal  x24, target         # jal: x24 = PC + 4, jump over the next line
wrong:  addi x25, x0, 1          # skipped; only reached if a branch was wrong
target: addi x26, x0, 9          # x26 = 9
        addi x27, x0, 148        # x27 = 0x94, the address of jtgt
        jalr x28, 1(x27)         # jalr: PC = (0x94 + 1) & ~1 = 0x94, x28 = PC + 4
        addi x29, x0, 1          # skipped, x29 stays 0
jtgt:   addi x30, x0, 3          # x30 = 3
        sw   x3, 512(x0)         # LEDs = 8
loop:   lw   x13, 768(x0)        # read switches
        sw   x13, 512(x0)        # LEDs = switches
        beq  x0, x0, loop

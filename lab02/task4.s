.globl main
main:
    li x5,  3           # a
    li x6,  4           # b
    li x10, 0x300       # base address of array D
    li x7,  0           # i

Outer:
    bge x7, x5, Done
    li  x29, 0          # j = 0, reset each outer pass

Inner:
    bge  x29, x6, NextI
    slli x30, x29, 4    # x30 = (4 * j) * 4 = 16 * j
    add  x30, x30, x10  # x30 = address of D[4*j]
    add  x31, x7, x29   # x31 = i + j
    sw   x31, 0(x30)    # D[4*j] = i + j
    addi x29, x29, 1    # j = j + 1
    j    Inner

NextI:
    addi x7, x7, 1      # i = i + 1
    j    Outer

Done:
end:
    j end

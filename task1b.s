li x22, 0
li x24, 7
li x25, 0x400

li x28, 7
sw x28, 0(x25)
sw x28, 4(x25)
li x28, 9
sw x28, 8(x25)

loop:
    slli x10, x22, 2
    add x10, x10, x25
    lw x9, 0(x10)
    bne x9, x24, Exit
    addi x22, x22, 1
    beq x0, x0, loop
Exit:
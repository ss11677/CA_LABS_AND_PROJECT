li, x22, 10
li, x23, 5
li, x19, 3
li, x20, 4

loop : slli x10, x22, 3
    add x10, x10, x25
    lw x9, 2(x10)
    bne x9, x24, Exit
    addi x22, x22, 1
    beq, x0, x0, loop
Exit: 
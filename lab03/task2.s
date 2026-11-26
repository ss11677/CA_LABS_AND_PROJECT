main:
    li x10, 10           # g
    li x11, 5            # h
    li x12, 4            # i
    li x13, 3            # j
    jal x1, leaf_example
    addi x11, x10, 0     # move result into a1
    li   x10, 1          # service 1 = print integer
    ecall
    j exit

leaf_example:
    addi sp, sp, -12     # reserve room to save x18, x19, x20
    sw x18, 8(sp)
    sw x19, 4(sp)
    sw x20, 0(sp)
    add  x18, x10, x11   # g + h
    add  x19, x12, x13   # i + j
    sub  x20, x18, x19   # f = (g + h) - (i + j)
    addi x10, x20, 0     # return f in a0
    lw x20, 0(sp)        # restore saved registers
    lw x19, 4(sp)
    lw x18, 8(sp)
    addi sp, sp, 12
    jalr x0, 0(x1)       # return
exit:

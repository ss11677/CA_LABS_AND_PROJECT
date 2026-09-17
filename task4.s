.text
main:
    li   x10, 4           # n = 4
    jal  x1, sumsq
    add  x20, x10, x0     # x20 = 30
    j    end

sumsq:                    # non-leaf: it calls square
    addi sp, sp, -12
    sw   x1, 8(sp)        # save return address
    sw   x18, 4(sp)       # save x18
    sw   x19, 0(sp)       # save x19

    li   x18, 0           # total = 0
    add  x19, x10, x0     # k = n

sq_loop:
    ble  x19, x0, sq_done
    add  x10, x19, x0     # argument = k
    jal  x1, square       # nested call
    add  x18, x18, x10    # total = total + k*k
    addi x19, x19, -1     # k = k - 1
    j    sq_loop

sq_done:
    add  x10, x18, x0     # return total
    lw   x19, 0(sp)
    lw   x18, 4(sp)
    lw   x1, 8(sp)
    addi sp, sp, 12
    jalr x0, 0(x1)

square:                   # leaf: no stack needed
    mul  x10, x10, x10
    jalr x0, 0(x1)

end: j end
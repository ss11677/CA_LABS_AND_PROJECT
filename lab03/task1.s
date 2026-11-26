main:
    addi x10, x0, 12    # first number
    addi x11, x0, 12    # second number
    jal  x1, sum        # call sum; return address saved in x1

    addi x11, x10, 0    # move the returned sum into x11 for printing
    li   x10, 1         # service 1 = print integer
    ecall               # print the result
    j    exit           # jump to the end

sum:
    add  x10, x11, x10  # compute the sum
    jalr x0, 0(x1)      # return to caller

exit:                   # program ends
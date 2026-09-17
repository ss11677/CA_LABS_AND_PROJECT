.text
main:
    li   x10, 5           # num = 5
    jal  x1, ntri
    add  x20, x10, x0     # x20 = 15
    j    end

ntri:
    addi sp, sp, -8       # room for 2 items
    sw   x1, 4(sp)        # save return address
    sw   x10, 0(sp)       # save num

    li   x5, 1
    ble  x10, x5, base    # if num <= 1, return 1

    addi x10, x10, -1     # num - 1
    jal  x1, ntri         # recursive call

    lw   x5, 0(sp)        # restore original num
    lw   x1, 4(sp)        # restore return address
    addi sp, sp, 8        # pop stack
    add  x10, x10, x5     # num + ntri(num-1)
    jalr x0, 0(x1)

base:
    li   x10, 1           # return 1
    lw   x1, 4(sp)
    addi sp, sp, 8
    jalr x0, 0(x1)

end: j end
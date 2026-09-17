.text
main:
    li   x10, 5           # n = 5
    jal  x1, fact_iter
    add  x20, x10, x0     # x20 = 120
    j    end

fact_iter:
    li   x5, 1            # acc = 1
loop:
    ble  x10, x0, done    # while (n > 0)
    mul  x5, x5, x10      # acc = acc * n
    addi x10, x10, -1     # n = n - 1
    j    loop

done:
    add  x10, x5, x0      # return acc
    jalr x0, 0(x1)        # return

end:
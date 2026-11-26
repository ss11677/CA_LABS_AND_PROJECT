.text
main:
    addi x10, x0, 0x100     # base address = 0x100
    addi x11, x0, 6       # len = 6

    addi x5, x0, 5        # build the array
    sb   x5, 0(x10)       # a[0] = 5
    addi x5, x0, 2
    sb   x5, 1(x10)       # a[1] = 2
    addi x5, x0, 9
    sb   x5, 2(x10)       # a[2] = 9
    addi x5, x0, 1
    sb   x5, 3(x10)       # a[3] = 1
    addi x5, x0, 7
    sb   x5, 4(x10)       # a[4] = 7
    addi x5, x0, 3
    sb   x5, 5(x10)       # a[5] = 3

    jal  x1, bubble
    j    end

bubble:
    beq  x10, x0, ret     # if a == NULL, return
    beq  x11, x0, ret     # if len == 0, return

    li   x5, 0            # i = 0
outer:
    bge  x5, x11, ret     # if i >= len, done
    add  x6, x5, x0       # j = i
inner:
    bge  x6, x11, next_i  # if j >= len, next i

    add  x7, x5, x10      # address of a[i]   (stride 1)
    lb   x28, 0(x7)       # x28 = a[i]

    add  x29, x6, x10     # address of a[j]
    lb   x30, 0(x29)      # x30 = a[j]

    bge  x28, x30, no_swap   # if a[i] >= a[j], skip

    sb   x30, 0(x7)       # a[i] = a[j]
    sb   x28, 0(x29)      # a[j] = temp

no_swap:
    addi x6, x6, 1        # j++
    j    inner

next_i:
    addi x5, x5, 1        # i++
    j    outer

ret:
    jalr x0, 0(x1)

end: j end
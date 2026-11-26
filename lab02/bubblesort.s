.globl main

main:
    #c[SIZEC]={23, 12, 5, 44, 98, 53, 6, 89, 32, 65};
    li x5, 0x10000       # base address of array c
    li x6, 10            # size of array c
    li x7, 1             # i = 1
    li x8, 0             # swapped
    li x9, 0   #array[i]
    li x10, 0 #array[i-1]
    li x11, 0 #temp
    li x6, 23
    sb x6, 4(x5)
    li x6, 12
    sb x6, 8(x5)
    li x6, 5
    sb x6, 12(x5)
    li x6, 44
    sb x6, 16(x5)
    li x6, 98
    sb x6, 20(x5)
    li x6, 53
    sb x6, 24(x5)
    li x6, 6
    sb x6, 28(x5)
    li x6, 89
    sb x6, 32(x5)
    li x6, 32
    sb x6, 36(x5)
    li x6, 65
    sb x6, 40(x5)
    beq x8, x0, bubble_sort

bubble_sort:
    lb x9, 8(x5)
    lb x10, 4(x5)
    bge x9, x10, no_swap
    li x8, 1
    add x11, x9, x0
    sb x10, 8(x5)
    sb x11, 4(x5)

no_swap:
    addi x5, x5, 4





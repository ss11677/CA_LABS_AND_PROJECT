
li x5, 0x200 
li x6, 10   
li x22, 0   #i
li x23, 0   #sum

loop1: 
    bge x22, x6, Exit1
    slli x7, x22, 2
    add x7, x7, x5
    sw x22, 0(x7)
    addi x22, x22, 1
    j loop1
Exit1:

li x22, 0

loop2:
    bge x22, x6, Exit2
    slli x7, x22, 2
    add x7, x7, x5
    lw x28, 0(x7)
    add x23, x23, x28
    addi x22, x22, 1
    j loop2
Exit2:

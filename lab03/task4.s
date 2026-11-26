main:
    li  x11, 0x100000   # Base address of source string y

    # Initialize the source string "Hello" (ASCII codes) + null terminator
    li  x6, 72
    sb  x6, 0(x11)      # 'H'
    li  x6, 101
    sb  x6, 1(x11)      # 'e'
    li  x6, 108
    sb  x6, 2(x11)      # 'l'
    li  x6, 108
    sb  x6, 3(x11)      # 'l'
    li  x6, 111
    sb  x6, 4(x11)      # 'o'
    li  x6, 0
    sb  x6, 5(x11)      # null terminator (end of string)

    li  x10, 0x100100   # Base address of destination string x
    jal x1, strcpy

    li  x11, 0x100100   # Print the copied string
    li  x10, 4          # service 4 = print string
    ecall
    li  x10, 10         # Exit
    ecall

strcpy:
    add  x19, x0, x0    # i = 0
L1:
    add  x5, x19, x11   # x5 = &y[i]
    lb   x6, 0(x5)      # x6 = y[i]
    add  x7, x19, x10   # x7 = &x[i]
    sb   x6, 0(x7)      # x[i] = y[i]
    beq  x6, x0, L2     # if y[i] == 0 (null), done
    addi x19, x19, 1    # i = i + 1
    jal  x0, L1         # loop
L2:
    jalr x0, 0(x1)      # Return

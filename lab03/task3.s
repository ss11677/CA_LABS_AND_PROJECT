main:
    li  x10, 0x100000   # Base address of v[]
    
    # Initialize the byte array
    li  x6, 10
    sb  x6, 0(x10)
    li  x6, 20
    sb  x6, 1(x10)
    li  x6, 30
    sb  x6, 2(x10)
    li  x6, 40
    sb  x6, 3(x10)

    li  x11, 1          # k = 1 (swap v[1] and v[2])
    jal x1, swap

    li  x5, 0x100000    # Print v[1] then v[2] (should be 30 then 20)
    lb  x11, 1(x5)      # Load byte at index 1
    li  x10, 1
    ecall
    li  x11, 10         # Newline
    li  x10, 11
    ecall
    lb  x11, 2(x5)      # Load byte at index 2
    li  x10, 1
    ecall
    li  x10, 10         # Exit
    ecall

swap:
    slli x6, x11, 0     # x6 = k * 1 (shifting by 0 scales index for 1-byte elements)
    add  x6, x10, x6    # x6 = &v[k]
    lb   x5, 0(x6)      # temp = v[k]
    lb   x7, 1(x6)      # x7 = v[k+1]
    sb   x7, 0(x6)      # v[k] = v[k+1]
    sb   x5, 1(x6)      # v[k+1] = temp
    jalr x0, 0(x1)      # Return

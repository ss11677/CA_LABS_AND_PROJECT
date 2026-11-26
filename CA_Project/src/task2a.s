# Course project Task 2a - recursive factorial with the stack and the new instructions
#
# Computes 1! .. 7! with a recursive FACT, stores each result as a half-word
# (sh) in a table at byte 256, then loops forever reading them back (lh) and
# showing one per second on the LEDs: LED[15:13] = n, LED[12:0] = n!.
#
# New instructions used:
#   sh / lh   - store and load the results as 16-bit half-words
#   blt       - FACT's base case, the loop conditions and the delay loop
#   jal       - every call (and jal x0 = j)
#   jalr      - every return (jalr x0, 0(ra) = ret)
# Stack: FACT saves ra and n before calling itself and MUL, so each nested
# call can return to the right place with the right n.
#
# 7! = 5040 is the largest that fits: 8! = 40320 is above 32767, so lh would
# sign-extend it into a negative number.
#
# Memory: table at bytes 256-269 (words 64-67), stack grows down from 512
# (6 frames for n = 7..2, 8 bytes each = bytes 464-511), LEDs at 512.

_start:
        addi sp, x0, 512         # stack pointer: top of data memory
        addi s1, x0, 512         # s1 = LEDs address
        addi s3, x0, 256         # s3 = pointer into the half-word table
        addi s0, x0, 1           # s0 = n, starting at 1
        addi s4, x0, 8           # loop while n < 8

CALC_LOOP:
        addi a0, s0, 0           # argument: n
        jal  ra, FACT            # a0 = n!
        sh   a0, 0(s3)           # table[n-1] = n! (half-word)
        addi s3, s3, 2           # next half-word
        addi s0, s0, 1
        blt  s0, s4, CALC_LOOP   # n < 8: next n

SHOW:
        addi s3, x0, 256         # back to the start of the table
        addi s0, x0, 1
        addi t3, x0, 13          # shift amount: n goes to LED[15:13]

SHOW_LOOP:
        lh   a0, 0(s3)           # a0 = n! read back as a half-word
        sll  t2, s0, t3          # t2 = n << 13
        or   a0, a0, t2          # LEDs: n in the top 3 bits, n! below
        sw   a0, 0(s1)
        jal  ra, DELAY_1S        # hold for one second
        addi s3, s3, 2
        addi s0, s0, 1
        blt  s0, s4, SHOW_LOOP
        jal  x0, SHOW            # j SHOW: repeat forever

# FACT(a0 = n) returns a0 = n!   (recursive)
FACT:
        addi t0, x0, 2
        blt  a0, t0, FACT_BASE   # n < 2: return 1
        addi sp, sp, -8          # push a frame: ra and n
        sw   ra, 4(sp)
        sw   a0, 0(sp)
        addi a0, a0, -1
        jal  ra, FACT            # a0 = (n-1)!
        lw   a1, 0(sp)           # a1 = n (restored from the stack)
        jal  ra, MUL             # a0 = (n-1)! * n
        lw   ra, 4(sp)           # pop the frame
        addi sp, sp, 8
        jalr x0, 0(ra)           # return
FACT_BASE:
        addi a0, x0, 1
        jalr x0, 0(ra)           # return 1

# MUL(a0, a1) returns a0 = a0 * a1 by repeated addition (leaf: no stack needed)
MUL:
        addi t1, x0, 0           # product = 0
MUL_LOOP:
        beq  a1, x0, MUL_DONE    # a1 additions done
        add  t1, t1, a0
        addi a1, a1, -1
        jal  x0, MUL_LOOP
MUL_DONE:
        addi a0, t1, 0
        jalr x0, 0(ra)

# DELAY_1S: 499,968 passes of a 2-instruction loop = ~1 s at 1 MHz
DELAY_1S:
        addi t0, x0, 1953
        addi t1, x0, 8
        sll  t0, t0, t1          # t0 = 1953 << 8 = 499,968
DELAY_LOOP:
        addi t0, t0, -1
        blt  x0, t0, DELAY_LOOP  # loop while t0 > 0
        jalr x0, 0(ra)

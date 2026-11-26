# I/O map: 0x10000000 switches, 0x10000004 LEDs, 0x10000008 reset button
# Delay: 4-cycle loop x 2,500,000 = 1 s at 10 MHz

.text
.globl _start

_start:
    li   sp, 0x200              # stack at top of data memory
    lui  s2, 0x10000            # s2 = 0x10000000 switches
    addi s1, s2, 4              # s1 = 0x10000004 LEDs
    addi s3, s2, 8              # s3 = 0x10000008 reset
    sw   zero, 0(s1)            # LEDs off

INPUT_WAIT:
    lw   a0, 0(s2)              # read switches
    beq  a0, zero, INPUT_WAIT   # stay while switches == 0
    jal  ra, COUNTDOWN          # countdown(a0 = captured value)
    sw   zero, 0(s1)            # clear LEDs

RESET_HOLD:
    lw   t0, 0(s3)              # stay cleared while reset is held
    bne  t0, zero, RESET_HOLD
    j    INPUT_WAIT

COUNTDOWN:
    addi sp, sp, -16            # save ra and s0 on the stack
    sw   ra, 12(sp)
    sw   s0, 8(sp)
    mv   s0, a0                 # s0 = counter

COUNT_LOOP:
    sw   s0, 0(s1)              # show counter on LEDs
    beq  s0, zero, COUNT_DONE
    jal  ra, DELAY_1S           # returns a0 != 0 if reset pressed
    bne  a0, zero, COUNT_DONE
    addi s0, s0, -1
    j    COUNT_LOOP

COUNT_DONE:
    lw   s0, 8(sp)              # restore and return
    lw   ra, 12(sp)
    addi sp, sp, 16
    ret

DELAY_1S:
    li   t0, 2500000

DELAY_LOOP:
    lw   a0, 0(s3)              # poll reset every iteration
    bne  a0, zero, DELAY_EXIT
    addi t0, t0, -1
    bne  t0, zero, DELAY_LOOP

DELAY_EXIT:
    ret

.data                           # Venus test inputs only (not in instruction memory)
    .word 5                     # 0x10000000 switches
    .word 0                     # 0x10000004 LEDs
    .word 0                     # 0x10000008 reset (1 = pressed)

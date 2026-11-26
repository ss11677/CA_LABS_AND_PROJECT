# Course project Task 1 - the Lab 10 countdown FSM on the FPGA processor
#
# Behaviour (same as Lab 5 / Lab 10):
#   - wait while the switches read 0
#   - capture a non-zero switch value and count it down to 0 on the LEDs,
#     one step per second; the switches are ignored during the countdown
#   - return to waiting; BTNC resets the processor at any time
#
# Changes from the Lab 10 Venus version:
#   li sp, 0x200       -> addi sp, x0, 512   (stack grows down from the top of data memory)
#   lui / Venus I/O    -> addi: 768 = switches, 512 = LEDs (memory map from Lab 8)
#   j label            -> jal x0, label      (what the j pseudo-instruction assembles to)
#   ret                -> jalr x0, 0(ra)     (what ret assembles to)
#   mv s0, a0          -> addi s0, a0, 0     (what mv assembles to)
#   bne t0, zero, L    -> blt x0, t0, L      (t0 counts down from a positive value)
#   li t0, 2500000     -> 1953 << 8 = 499,968 passes of a 2-instruction loop
#                         = ~1 s at the 1 MHz processor clock
#   reset polling      -> removed: BTNC resets the whole processor (PC = 0)

_start:
        addi sp, x0, 512         # stack pointer: top of data memory
        addi s2, x0, 768         # s2 = switches address
        addi s1, x0, 512         # s1 = LEDs address
        sw   x0, 0(s1)           # LEDs off

INPUT_WAIT:
        lw   a0, 0(s2)           # read switches
        beq  a0, x0, INPUT_WAIT  # stay while switches == 0
        jal  ra, COUNTDOWN       # countdown(a0 = captured value)
        sw   x0, 0(s1)           # clear LEDs
        jal  x0, INPUT_WAIT      # j INPUT_WAIT

COUNTDOWN:
        addi sp, sp, -16         # save ra and s0 on the stack
        sw   ra, 12(sp)
        sw   s0, 8(sp)
        addi s0, a0, 0           # s0 = counter

COUNT_LOOP:
        sw   s0, 0(s1)           # show counter on LEDs
        beq  s0, x0, COUNT_DONE
        jal  ra, DELAY_1S        # overwrites ra - that is why ra was saved
        addi s0, s0, -1
        jal  x0, COUNT_LOOP

COUNT_DONE:
        lw   s0, 8(sp)           # restore and return
        lw   ra, 12(sp)
        addi sp, sp, 16
        jalr x0, 0(ra)           # ret

DELAY_1S:
        addi t0, x0, 1953
        addi t1, x0, 8
        sll  t0, t0, t1          # t0 = 1953 << 8 = 499,968

DELAY_LOOP:
        addi t0, t0, -1
        blt  x0, t0, DELAY_LOOP  # loop while t0 > 0
        jalr x0, 0(ra)           # ret

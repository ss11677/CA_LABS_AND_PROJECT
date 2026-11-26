# Lab 10 countdown FSM rewritten for this processor (kept for the project; loaded as countdown.mem)
#
# Same states and labels as the Lab 10 version, rewritten with the
# instructions this processor supports (add, sub, sll, srl, xor, or, and,
# addi, lw, sw, beq):
#   lui/li      -> addi, plus sll for the large delay constant
#   j / bne     -> beq x0, x0, label  and an inverted beq
#   jal/ret     -> countdown and delay inlined (no jal/jalr yet, so no stack)
#   reset poll  -> BTNC resets the whole processor: PC = 0, registers and LEDs
#                  cleared, so execution restarts in INPUT_WAIT
# Memory map from Lab 8: 512 = LEDs, 768 = switches, 0-511 = data memory.
# Clock is 1 MHz; DELAY_LOOP is 3 instructions, so 333,312 passes = ~1 s.

_start:
        addi s2, x0, 768            # s2 = switches address
        addi s1, x0, 512            # s1 = LEDs address
        sw   x0, 0(s1)              # LEDs off

INPUT_WAIT:
        lw   a0, 0(s2)              # read switches
        beq  a0, x0, INPUT_WAIT     # stay while switches == 0
        sw   a0, 0(x0)              # captured value -> data memory (state variable)
        lw   s0, 0(x0)              # counter = captured value

COUNT_LOOP:
        sw   s0, 0(s1)              # show counter on LEDs
        beq  s0, x0, COUNT_DONE     # reached zero
        addi t0, x0, 1302           # delay count = 1302 << 8 = 333,312
        addi t1, x0, 8
        sll  t0, t0, t1
DELAY_LOOP:
        addi t0, t0, -1
        beq  t0, x0, DELAY_EXIT
        beq  x0, x0, DELAY_LOOP
DELAY_EXIT:
        addi s0, s0, -1             # decrement counter
        beq  x0, x0, COUNT_LOOP

COUNT_DONE:
        beq  x0, x0, INPUT_WAIT     # LEDs already show 0, back to waiting

li, x22, 10
li, x23, 5
li, x19, 3
li, x20, 4


bne x22, x23, Else
add x19, x20, x21
beq x22, x23, Exit
Else:
sub x19, x20, x21
Exit: 
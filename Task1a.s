
li x22, 10
li x23, 5
li x19, 3
li x20, 4
li x21, 6

bne x22, x23, Else
add x19, x20, x21
beq x0, x0, Exit
Else:
sub x19, x20, x21
Exit:
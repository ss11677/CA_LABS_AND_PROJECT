li x20, 2
li x21, 0
li x22, 10
li x23, 5
li x10, 1
li x11, 2
li x12, 3
li x13, 4

beq x20, x10, case1
beq x20, x11, case2
beq x20, x12, case3
beq x20, x13, case4
beq x0, x0, default

case1:
add x21, x22, x23
beq x0, x0, Exit
case2:
sub x21, x22, x23
beq x0, x0, Exit
case3:
slli x21, x22, 1
beq x0, x0, Exit
case4:
srai x21, x22, 1
beq x0, x0, Exit
default:
li x21, 0
Exit:
# .text 
# .globl main
# main:
#     li x20, 3           # g = 3
#     li x21, 1           # h = 1 
#     li x22, 2           # i = 2 
#     li x23, 1           # j = 1

#     add x5, x20, x21    # x5 = g + h 
#     add x6, x22, x23    # x6 = i + j
#     sub x19, x5, x6     # f = x5 - x6

# end: 
#     j end 

# .text 
# .globl main
# main:
#     li x1, 5          # x1 = a 
#     li x2, 0          # x2 = b
#     addi x1, x2, 32   
#     add x3, x1, x2    # x3 = d
#     addi x3, x3, -5
#     sub x4, x1, x3    # x4 = a - d
#     sub x5, x2, x1    # x5 = b - a
#     add x6, x4, x5    # x6 = ((a-d) + (b-a))
#     add x7, x6, x3    # x7(e) = (((a-d) + (b-a)) + d)
#     add x7, x7, x1    
#     add x7, x7, x2
#     add x7, x7, x3
# end: 
#     j end

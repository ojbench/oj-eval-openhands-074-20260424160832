




# Simple test program for RISC-V CPU
# Tests basic arithmetic operations

.section .text
.globl _start

_start:
    # Initialize registers
    li x1, 0          # x1 = 0
    li x2, 1          # x2 = 1
    li x3, 2          # x3 = 2
    li x4, 3          # x4 = 3
    li x5, 4          # x5 = 4
    
    # Test ADD instruction
    add x6, x1, x2    # x6 = x1 + x2 = 1
    add x7, x2, x3    # x7 = x2 + x3 = 3
    add x8, x3, x4    # x8 = x3 + x4 = 5
    add x9, x4, x5    # x9 = x4 + x5 = 7
    
    # Test SUB instruction
    sub x10, x9, x8   # x10 = x9 - x8 = 2
    sub x11, x8, x7   # x11 = x8 - x7 = 2
    sub x12, x7, x6   # x12 = x7 - x6 = 2
    
    # Test ADDI instruction
    addi x13, x6, 5   # x13 = x6 + 5 = 6
    addi x14, x7, 10  # x14 = x7 + 10 = 13
    
    # Test logical operations
    and x15, x9, x8   # x15 = x9 & x8 = 5
    or  x16, x9, x8   # x16 = x9 | x8 = 7
    xor x17, x9, x8   # x17 = x9 ^ x8 = 2
    
    # Test shift operations
    sll x18, x9, x3   # x18 = x9 << 2 = 28
    srl x19, x9, x2   # x19 = x9 >> 1 = 3
    sra x20, x9, x2   # x20 = x9 >> 1 (arithmetic) = 3
    
    # Store results to memory for verification
    sw x6, 0(x0)      # Store x6 to memory[0]
    sw x7, 4(x0)      # Store x7 to memory[4]
    sw x8, 8(x0)      # Store x8 to memory[8]
    sw x9, 12(x0)     # Store x9 to memory[12]
    sw x10, 16(x0)    # Store x10 to memory[16]
    sw x11, 20(x0)    # Store x11 to memory[20]
    sw x12, 24(x0)    # Store x12 to memory[24]
    sw x13, 28(x0)    # Store x13 to memory[28]
    sw x14, 32(x0)    # Store x14 to memory[32]
    sw x15, 36(x0)    # Store x15 to memory[36]
    sw x16, 40(x0)    # Store x16 to memory[40]
    sw x17, 44(x0)    # Store x17 to memory[44]
    sw x18, 48(x0)    # Store x18 to memory[48]
    sw x19, 52(x0)    # Store x19 to memory[52]
    sw x20, 56(x0)    # Store x20 to memory[56]
    
    # Test UART output
    li x21, 0x30000   # UART TX address
    sw x6, 0(x21)     # Send x6 via UART
    
    # Infinite loop
loop:
    j loop


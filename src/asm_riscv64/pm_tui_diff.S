.text

.globl pm_neon_cell_diff
.p2align 2
pm_neon_cell_diff:
    li t0, 0
    li t1, 0
Lcd_loop:
    beq t1, a2, Lcd_done
    ld t2, 0(a0)
    ld t3, 0(a1)
    xor t2, t2, t3
    ld t4, 8(a0)
    ld t5, 8(a1)
    xor t4, t4, t5
    or t2, t2, t4
    beqz t2, Lcd_next
    bgeu t0, a4, Lcd_next
    slli t6, t0, 2
    add t6, a3, t6
    sw t1, 0(t6)
    addi t0, t0, 1
Lcd_next:
    addi a0, a0, 16
    addi a1, a1, 16
    addi t1, t1, 1
    j Lcd_loop
Lcd_done:
    mv a0, t0
    ret

.globl pm_u32_to_ascii_asm
.p2align 2
pm_u32_to_ascii_asm:
    addi sp, sp, -16
    slli a1, a1, 32
    srli a1, a1, 32
    li t0, 10
    li t1, 0
    bnez a1, Lu2a_div
    li t2, 0x30
    sb t2, 0(a0)
    addi sp, sp, 16
    li a0, 1
    ret
Lu2a_div:
    divu t2, a1, t0
    remu t3, a1, t0
    addi t3, t3, 0x30
    add t4, sp, t1
    sb t3, 0(t4)
    addi t1, t1, 1
    mv a1, t2
    bnez a1, Lu2a_div
    mv t5, t1
    li t6, 0
Lu2a_rev:
    addi t5, t5, -1
    add t4, sp, t5
    lbu t2, 0(t4)
    add t4, a0, t6
    sb t2, 0(t4)
    addi t6, t6, 1
    bnez t5, Lu2a_rev
    addi sp, sp, 16
    mv a0, t1
    ret

.globl pm_utf8_encode
.p2align 2
pm_utf8_encode:
    slli a0, a0, 32
    srli a0, a0, 32
    li t0, 0x80
    bgeu a0, t0, Lu8_mb
    sb a0, 0(a1)
    li a0, 1
    ret
Lu8_mb:
    li t1, 2
    li t2, 0xc0
    li t0, 0x800
    bltu a0, t0, Lu8_emit
    li t1, 3
    li t2, 0xe0
    li t0, 0x10000
    bltu a0, t0, Lu8_emit
    li t1, 4
    li t2, 0xf0
Lu8_emit:
    mv t3, t1
Lu8_loop:
    addi t3, t3, -1
    beqz t3, Lu8_lead
    andi t4, a0, 0x3f
    ori t4, t4, 0x80
    add t5, a1, t3
    sb t4, 0(t5)
    srli a0, a0, 6
    j Lu8_loop
Lu8_lead:
    or a0, a0, t2
    sb a0, 0(a1)
    mv a0, t1
    ret

.globl pm_utf8_decode
.p2align 2
pm_utf8_decode:
    beqz a1, Lu8d_0
    lbu t0, 0(a0)
    li t1, 0x80
    bltu t0, t1, Lu8d_1
    li t2, 2
    li t3, 0x1f
    andi t4, t0, 0xe0
    li t5, 0xc0
    beq t4, t5, Lu8d_go
    li t2, 3
    li t3, 0x0f
    andi t4, t0, 0xf0
    li t5, 0xe0
    beq t4, t5, Lu8d_go
    li t2, 4
    li t3, 0x07
    andi t4, t0, 0xf8
    li t5, 0xf0
    bne t4, t5, Lu8d_1
Lu8d_go:
    bltu a1, t2, Lu8d_1
    and t0, t0, t3
    li t4, 1
Lu8d_loop:
    add t5, a0, t4
    lbu t6, 0(t5)
    andi t6, t6, 0x3f
    slli t0, t0, 6
    or t0, t0, t6
    addi t4, t4, 1
    bltu t4, t2, Lu8d_loop
    sw t0, 0(a2)
    mv a0, t2
    ret
Lu8d_1:
    sw t0, 0(a2)
    li a0, 1
    ret
Lu8d_0:
    li a0, 0
    ret

.section .note.GNU-stack,"",@progbits

.section __TEXT,__text,regular,pure_instructions

.globl _pm_neon_cell_diff
.p2align 4
_pm_neon_cell_diff:
    mov x5, #0
    mov x6, #0
    cmp x2, #4
    b.lo Lcd_rem
Lcd_loop4:
    ldp q0, q1, [x0]
    ldp q2, q3, [x1]
    ldp q4, q5, [x0, #32]
    ldp q6, q7, [x1, #32]
    eor v0.16b, v0.16b, v2.16b
    eor v1.16b, v1.16b, v3.16b
    eor v4.16b, v4.16b, v6.16b
    eor v5.16b, v5.16b, v7.16b
    orr v16.16b, v0.16b, v1.16b
    orr v17.16b, v4.16b, v5.16b
    orr v16.16b, v16.16b, v17.16b
    umaxv b18, v16.16b
    fmov w7, s18
    cbz w7, Lcd_next4
    umaxv b18, v0.16b
    fmov w7, s18
    cbz w7, Lcd_c1
    cmp x5, x4
    b.hs Lcd_c1
    str w6, [x3, x5, lsl #2]
    add x5, x5, #1
Lcd_c1:
    umaxv b18, v1.16b
    fmov w7, s18
    cbz w7, Lcd_c2
    cmp x5, x4
    b.hs Lcd_c2
    add w8, w6, #1
    str w8, [x3, x5, lsl #2]
    add x5, x5, #1
Lcd_c2:
    umaxv b18, v4.16b
    fmov w7, s18
    cbz w7, Lcd_c3
    cmp x5, x4
    b.hs Lcd_c3
    add w8, w6, #2
    str w8, [x3, x5, lsl #2]
    add x5, x5, #1
Lcd_c3:
    umaxv b18, v5.16b
    fmov w7, s18
    cbz w7, Lcd_next4
    cmp x5, x4
    b.hs Lcd_next4
    add w8, w6, #3
    str w8, [x3, x5, lsl #2]
    add x5, x5, #1
Lcd_next4:
    add x0, x0, #64
    add x1, x1, #64
    add x6, x6, #4
    sub x2, x2, #4
    cmp x2, #4
    b.hs Lcd_loop4
Lcd_rem:
    cbz x2, Lcd_done
Lcd_rem_loop:
    ldr q0, [x0], #16
    ldr q1, [x1], #16
    eor v0.16b, v0.16b, v1.16b
    umaxv b18, v0.16b
    fmov w7, s18
    cbz w7, Lcd_rem_next
    cmp x5, x4
    b.hs Lcd_rem_next
    str w6, [x3, x5, lsl #2]
    add x5, x5, #1
Lcd_rem_next:
    add x6, x6, #1
    subs x2, x2, #1
    b.ne Lcd_rem_loop
Lcd_done:
    mov x0, x5
    ret

.globl _pm_u32_to_ascii_asm
.p2align 4
_pm_u32_to_ascii_asm:
    sub sp, sp, #16
    mov w2, #10
    mov x3, #0
    cbnz w1, Lu2a_div
    mov w4, #0x30
    strb w4, [x0]
    add sp, sp, #16
    mov x0, #1
    ret
Lu2a_div:
    udiv w4, w1, w2
    msub w5, w4, w2, w1
    add w5, w5, #0x30
    strb w5, [sp, x3]
    add x3, x3, #1
    mov w1, w4
    cbnz w1, Lu2a_div
    mov x6, x3
    mov x7, #0
Lu2a_rev:
    sub x6, x6, #1
    ldrb w4, [sp, x6]
    strb w4, [x0, x7]
    add x7, x7, #1
    cbnz x6, Lu2a_rev
    add sp, sp, #16
    mov x0, x3
    ret

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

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
    sub sp, sp, #64
    stp q0, q1, [sp]
    stp q4, q5, [sp, #32]
    mov x9, #0
Lcd_dloop:
    add x10, sp, x9, lsl #4
    ldp x11, x12, [x10]
    orr x11, x11, x12
    cbz x11, Lcd_dnext
    cmp x5, x4
    b.hs Lcd_dnext
    add w8, w6, w9
    str w8, [x3, x5, lsl #2]
    add x5, x5, #1
Lcd_dnext:
    add x9, x9, #1
    cmp x9, #4
    b.lo Lcd_dloop
    add sp, sp, #64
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
.p2align 2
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

.globl _pm_utf8_encode
.p2align 2
_pm_utf8_encode:
    cmp w0, #0x80
    b.hs Lu8_mb
    strb w0, [x1]
    mov x0, #1
    ret
Lu8_mb:
    mov w2, #2
    mov w3, #0xc0
    cmp w0, #0x800
    b.lo Lu8_emit
    mov w2, #3
    mov w3, #0xe0
    mov w4, #0x10000
    cmp w0, w4
    b.lo Lu8_emit
    mov w2, #4
    mov w3, #0xf0
Lu8_emit:
    mov x4, x2
Lu8_loop:
    sub x4, x4, #1
    cbz x4, Lu8_lead
    and w5, w0, #0x3f
    orr w5, w5, #0x80
    strb w5, [x1, x4]
    lsr w0, w0, #6
    b Lu8_loop
Lu8_lead:
    orr w0, w0, w3
    strb w0, [x1]
    mov x0, x2
    ret

.globl _pm_utf8_decode
.p2align 2
_pm_utf8_decode:
    cbz x1, Lu8d_0
    ldrb w3, [x0]
    cmp w3, #0x80
    b.lo Lu8d_1
    mov w4, #2
    mov w5, #0x1f
    and w6, w3, #0xe0
    cmp w6, #0xc0
    b.eq Lu8d_go
    mov w4, #3
    mov w5, #0x0f
    and w6, w3, #0xf0
    cmp w6, #0xe0
    b.eq Lu8d_go
    mov w4, #4
    mov w5, #0x07
    and w6, w3, #0xf8
    cmp w6, #0xf0
    b.ne Lu8d_1
Lu8d_go:
    cmp x1, x4
    b.lo Lu8d_1
    and w3, w3, w5
    mov x6, #1
Lu8d_loop:
    ldrb w7, [x0, x6]
    and w7, w7, #0x3f
    orr w3, w7, w3, lsl #6
    add x6, x6, #1
    cmp x6, x4
    b.lo Lu8d_loop
    str w3, [x2]
    mov x0, x4
    ret
Lu8d_1:
    str w3, [x2]
    mov x0, #1
    ret
Lu8d_0:
    mov x0, #0
    ret

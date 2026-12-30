.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.globl _pm_tool_dispatch_asm
.p2align 4
_pm_tool_dispatch_asm:
    ldp x4, x5, [x0]
    cbz x4, Ltd_miss
Ltd_go:
    and x6, x1, x5
    add x7, x4, x6, lsl #5
    ldp x10, x11, [x7, #16]
    cmp w3, #4
    b.ne Ltd_not4
    ldr w12, [x2]
    cmp w10, w3
    ccmp x12, x11, #0, eq
    b.ne Ltd_slow_check
    lsr x0, x10, #32
    ret
Ltd_not4:
    sub w13, w3, #4
    cmp w13, #4
    b.hi Ltd_not_5_to_8
    ldr w12, [x2]
    ldr w14, [x2, x13]
    lsl w13, w13, #3
    lsl x14, x14, x13
    orr x12, x12, x14
    cmp w10, w3
    ccmp x12, x11, #0, eq
    b.ne Ltd_slow_check
    lsr x0, x10, #32
    ret
Ltd_not_5_to_8:
    cmp w3, #2
    b.ne Ltd_not_5_to_7
    ldrh w12, [x2]
    cmp w10, w3
    ccmp x12, x11, #0, eq
    b.ne Ltd_slow_check
    lsr x0, x10, #32
    ret
Ltd_not_5_to_7:
    cmp w3, #8
    b.hi Ltd_long_entry
    cbz w3, Ltd_len0
    sub w13, w3, #1
    ldrb w12, [x2]
    ldrb w14, [x2, x13]
    lsr w15, w3, #1
    ldrb w16, [x2, x15]
    lsl w13, w13, #3
    lsl w15, w15, #3
    lsl x14, x14, x13
    lsl x16, x16, x15
    orr x12, x12, x14
    orr x12, x12, x16
    cmp w10, w3
    ccmp x12, x11, #0, eq
    b.ne Ltd_slow_check
    lsr x0, x10, #32
    ret
Ltd_len0:
    cbz x1, Ltd_hash0
    ldr x8, [x7]
    cmp x8, x1
    ccmp w10, w3, #0, eq
    b.ne Ltd_slow_check
    lsr x0, x10, #32
    ret
Ltd_hash0:
    mov x1, #1
    b Ltd_go
Ltd_slow_check:
    cbz x1, Ltd_hash0
    ldr x8, [x7]
    cbz x8, Ltd_miss
    cmp x8, x1
    b.ne Ltd_probe_next
    cmp w10, w3
    b.ne Ltd_probe_next
    cbz x11, Ltd_cmp_long
    b Ltd_probe_next
Ltd_long_entry:
    cbz x1, Ltd_hash0
    ldr x8, [x7]
    cbz x8, Ltd_miss
    cmp x8, x1
    b.ne Ltd_probe_next
    cmp w10, w3
    b.ne Ltd_probe_next
Ltd_cmp_long:
    mov x17, x5
Ltd_cmp_long_in:
    ldr x9, [x7, #8]
    mov w12, w3
    mov x13, #0
Ltd_cmp8:
    cmp w12, #8
    b.lo Ltd_cmp1
    ldr x14, [x9, x13]
    ldr x15, [x2, x13]
    cmp x14, x15
    b.ne Ltd_probe_step
    add x13, x13, #8
    sub w12, w12, #8
    b Ltd_cmp8
Ltd_cmp1:
    cbz w12, Ltd_hit
Ltd_cmp_byte:
    ldrb w14, [x9, x13]
    ldrb w15, [x2, x13]
    cmp w14, w15
    b.ne Ltd_probe_step
    add x13, x13, #1
    subs w12, w12, #1
    b.ne Ltd_cmp_byte
Ltd_hit:
    lsr x0, x10, #32
    ret
Ltd_probe_next:
    mov x17, x5
Ltd_probe_step:
    cbz x17, Ltd_miss
    sub x17, x17, #1
    add x6, x6, #1
    and x6, x6, x5
    add x7, x4, x6, lsl #5
    ldr x8, [x7]
    cbz x8, Ltd_miss
    cmp x8, x1
    b.ne Ltd_probe_step
    ldp x10, x11, [x7, #16]
    cmp w10, w3
    b.ne Ltd_probe_step
    b Ltd_cmp_long_in
Ltd_miss:
    mov w0, #-1
    ret

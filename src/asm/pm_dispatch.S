.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.globl _pm_tool_dispatch_asm
.p2align 4
_pm_tool_dispatch_asm:
    cmp x1, #0
    csinc x1, x1, xzr, ne
    ldr x4, [x0, #0]
    ldr x5, [x0, #8]
    cbz x4, Ltd_miss
    and x6, x1, x5
    add x13, x5, #1
Ltd_probe:
    add x7, x4, x6, lsl #5
    ldr x8, [x7, #0]
    cbz x8, Ltd_miss
    cmp x8, x1
    b.ne Ltd_next
    ldr w9, [x7, #16]
    cmp w9, w3
    b.ne Ltd_next
    ldr x10, [x7, #8]
    mov w11, w3
    mov x12, #0
Ltd_cmp8:
    cmp w11, #8
    b.lo Ltd_cmp1
    ldr x14, [x10, x12]
    ldr x15, [x2, x12]
    cmp x14, x15
    b.ne Ltd_next
    add x12, x12, #8
    sub w11, w11, #8
    b Ltd_cmp8
Ltd_cmp1:
    cbz w11, Ltd_hit
Ltd_cmp_byte:
    ldrb w14, [x10, x12]
    ldrb w15, [x2, x12]
    cmp w14, w15
    b.ne Ltd_next
    add x12, x12, #1
    subs w11, w11, #1
    b.ne Ltd_cmp_byte
Ltd_hit:
    ldr w0, [x7, #20]
    ret
Ltd_next:
    subs x13, x13, #1
    b.eq Ltd_miss
    add x6, x6, #1
    and x6, x6, x5
    b Ltd_probe
Ltd_miss:
    mov w0, #-1
    ret

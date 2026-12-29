.section __TEXT,__text,regular,pure_instructions

.globl _pm_fnv1a64
.p2align 4
_pm_fnv1a64:
    movz x2, #0x2325
    movk x2, #0x8422, lsl #16
    movk x2, #0x9ce4, lsl #32
    movk x2, #0xcbf2, lsl #48
    movz x3, #0x01b3
    movk x3, #0x0100, lsl #32
    cbz x1, Lfnv_done
Lfnv_loop:
    ldrb w4, [x0], #1
    eor x2, x2, x4
    mul x2, x2, x3
    subs x1, x1, #1
    b.ne Lfnv_loop
Lfnv_done:
    mov x0, x2
    ret

.globl _pm_wyhash64
.p2align 4
_pm_wyhash64:
    movz x2, #0x6365
    movk x2, #0x5a78, lsl #16
    movk x2, #0x243f, lsl #32
    movk x2, #0xa076, lsl #48
    movz x3, #0x642f
    movk x3, #0x78bd, lsl #16
    movk x3, #0x0370, lsl #32
    movk x3, #0xe703, lsl #48
    eor x4, x2, x1
    cmp x1, #8
    b.lo Lwy_tail
Lwy_loop8:
    ldr x5, [x0], #8
    eor x5, x5, x3
    eor x4, x4, x5
    mul x6, x4, x2
    umulh x7, x4, x2
    eor x4, x6, x7
    sub x1, x1, #8
    cmp x1, #8
    b.hs Lwy_loop8
Lwy_tail:
    cbz x1, Lwy_fin
    mov x5, #0
    mov x8, #0
Lwy_tail_byte:
    ldrb w9, [x0], #1
    lsl x9, x9, x8
    orr x5, x5, x9
    add x8, x8, #8
    subs x1, x1, #1
    b.ne Lwy_tail_byte
    eor x4, x4, x5
Lwy_fin:
    eor x4, x4, x3
    mul x6, x4, x2
    umulh x7, x4, x2
    eor x0, x6, x7
    ret

.globl _pm_crc32c_hw
.p2align 4
_pm_crc32c_hw:
    mvn w2, w2
    cmp x1, #8
    b.lo Lcrc_4
Lcrc_8:
    ldr x3, [x0], #8
    crc32cx w2, w2, x3
    sub x1, x1, #8
    cmp x1, #8
    b.hs Lcrc_8
Lcrc_4:
    cmp x1, #4
    b.lo Lcrc_1
    ldr w3, [x0], #4
    crc32cw w2, w2, w3
    sub x1, x1, #4
Lcrc_1:
    cbz x1, Lcrc_done
Lcrc_byte:
    ldrb w3, [x0], #1
    crc32cb w2, w2, w3
    subs x1, x1, #1
    b.ne Lcrc_byte
Lcrc_done:
    mvn w0, w2
    ret

.globl _pm_neon_memchr
.p2align 4
_pm_neon_memchr:
    cbz x1, Lmc_notfound
    dup v0.16b, w2
    cmp x1, #64
    b.lo Lmc_loop16_check
Lmc_loop64:
    ldp q1, q2, [x0]
    ldp q3, q4, [x0, #32]
    cmeq v1.16b, v1.16b, v0.16b
    cmeq v2.16b, v2.16b, v0.16b
    cmeq v3.16b, v3.16b, v0.16b
    cmeq v4.16b, v4.16b, v0.16b
    orr v5.16b, v1.16b, v2.16b
    orr v6.16b, v3.16b, v4.16b
    orr v5.16b, v5.16b, v6.16b
    umaxv b7, v5.16b
    fmov w3, s7
    cbnz w3, Lmc_hit64
    add x0, x0, #64
    sub x1, x1, #64
    cmp x1, #64
    b.hs Lmc_loop64
Lmc_loop16_check:
    cmp x1, #16
    b.lo Lmc_scalar
Lmc_loop16:
    ldr q1, [x0]
    cmeq v1.16b, v1.16b, v0.16b
    shrn v1.8b, v1.8h, #4
    fmov x3, d1
    cbnz x3, Lmc_extract
    add x0, x0, #16
    sub x1, x1, #16
    cmp x1, #16
    b.hs Lmc_loop16
Lmc_scalar:
    cbz x1, Lmc_notfound
Lmc_scalar_loop:
    ldrb w3, [x0]
    cmp w3, w2
    b.eq Lmc_ret
    add x0, x0, #1
    subs x1, x1, #1
    b.ne Lmc_scalar_loop
Lmc_notfound:
    mov x0, #0
    ret
Lmc_hit64:
    shrn v1.8b, v1.8h, #4
    fmov x3, d1
    cbnz x3, Lmc_extract
    add x0, x0, #16
    shrn v2.8b, v2.8h, #4
    fmov x3, d2
    cbnz x3, Lmc_extract
    add x0, x0, #16
    shrn v3.8b, v3.8h, #4
    fmov x3, d3
    cbnz x3, Lmc_extract
    add x0, x0, #16
    shrn v4.8b, v4.8h, #4
    fmov x3, d4
Lmc_extract:
    rbit x3, x3
    clz x3, x3
    add x0, x0, x3, lsr #2
Lmc_ret:
    ret

.globl _pm_neon_count_byte
.p2align 4
_pm_neon_count_byte:
    mov x3, #0
    cbz x1, Lcb_done
    dup v0.16b, w2
Lcb_outer:
    cmp x1, #64
    b.lo Lcb_rem16
    movi v16.16b, #0
    movi v17.16b, #0
    mov x4, #252
Lcb_inner64:
    ldp q1, q2, [x0], #32
    ldp q3, q4, [x0], #32
    cmeq v1.16b, v1.16b, v0.16b
    cmeq v2.16b, v2.16b, v0.16b
    cmeq v3.16b, v3.16b, v0.16b
    cmeq v4.16b, v4.16b, v0.16b
    sub v16.16b, v16.16b, v1.16b
    sub v17.16b, v17.16b, v2.16b
    sub v16.16b, v16.16b, v3.16b
    sub v17.16b, v17.16b, v4.16b
    sub x1, x1, #64
    subs x4, x4, #2
    b.eq Lcb_flush
    cmp x1, #64
    b.hs Lcb_inner64
Lcb_flush:
    uaddlv h18, v16.16b
    uaddlv h19, v17.16b
    umov w5, v18.h[0]
    umov w6, v19.h[0]
    add x3, x3, x5
    add x3, x3, x6
    cmp x1, #64
    b.hs Lcb_outer
Lcb_rem16:
    cmp x1, #16
    b.lo Lcb_scalar
    movi v16.16b, #0
Lcb_loop16:
    ldr q1, [x0], #16
    cmeq v1.16b, v1.16b, v0.16b
    sub v16.16b, v16.16b, v1.16b
    sub x1, x1, #16
    cmp x1, #16
    b.hs Lcb_loop16
    uaddlv h18, v16.16b
    umov w5, v18.h[0]
    add x3, x3, x5
Lcb_scalar:
    cbz x1, Lcb_done
Lcb_scalar_loop:
    ldrb w5, [x0], #1
    cmp w5, w2
    cinc x3, x3, eq
    subs x1, x1, #1
    b.ne Lcb_scalar_loop
Lcb_done:
    mov x0, x3
    ret

.globl _pm_neon_memeq
.p2align 4
_pm_neon_memeq:
    cmp x2, #64
    b.lo Lmeq_16
Lmeq_64:
    ldp q0, q1, [x0], #32
    ldp q2, q3, [x1], #32
    ldp q4, q5, [x0], #32
    ldp q6, q7, [x1], #32
    eor v0.16b, v0.16b, v2.16b
    eor v1.16b, v1.16b, v3.16b
    eor v4.16b, v4.16b, v6.16b
    eor v5.16b, v5.16b, v7.16b
    orr v0.16b, v0.16b, v1.16b
    orr v4.16b, v4.16b, v5.16b
    orr v0.16b, v0.16b, v4.16b
    umaxv b16, v0.16b
    fmov w3, s16
    cbnz w3, Lmeq_no
    sub x2, x2, #64
    cmp x2, #64
    b.hs Lmeq_64
Lmeq_16:
    cmp x2, #16
    b.lo Lmeq_8
Lmeq_16_loop:
    ldr q0, [x0], #16
    ldr q1, [x1], #16
    eor v0.16b, v0.16b, v1.16b
    umaxv b16, v0.16b
    fmov w3, s16
    cbnz w3, Lmeq_no
    sub x2, x2, #16
    cmp x2, #16
    b.hs Lmeq_16_loop
Lmeq_8:
    cmp x2, #8
    b.lo Lmeq_1
    ldr x3, [x0], #8
    ldr x4, [x1], #8
    cmp x3, x4
    b.ne Lmeq_no
    sub x2, x2, #8
Lmeq_1:
    cbz x2, Lmeq_yes
Lmeq_byte:
    ldrb w3, [x0], #1
    ldrb w4, [x1], #1
    cmp w3, w4
    b.ne Lmeq_no
    subs x2, x2, #1
    b.ne Lmeq_byte
Lmeq_yes:
    mov x0, #1
    ret
Lmeq_no:
    mov x0, #0
    ret

.globl _pm_neon_find_substr
.p2align 4
_pm_neon_find_substr:
    cbz x3, Lfs_zero
    cmp x3, x1
    b.hi Lfs_none
    cmp x3, #1
    b.ne Lfs_multi
    mov x9, x0
    ldrb w2, [x2]
    stp x29, x30, [sp, #-32]!
    str x9, [sp, #16]
    mov x29, sp
    bl _pm_neon_memchr
    ldr x9, [sp, #16]
    ldp x29, x30, [sp], #32
    cbz x0, Lfs_none
    sub x0, x0, x9
    ret
Lfs_zero:
    mov x0, #0
    ret
Lfs_multi:
    sub x4, x3, #1
    ldrb w5, [x2]
    ldrb w6, [x2, x4]
    dup v0.16b, w5
    dup v1.16b, w6
    sub x7, x1, x3
    add x7, x7, #1
    mov x8, #0
    add x10, x0, x4
Lfs_vec64_check:
    add x11, x8, #64
    cmp x11, x7
    b.hi Lfs_vec_check
Lfs_vec64_loop:
    add x9, x0, x8
    add x12, x10, x8
    ldp q2, q3, [x9]
    ldp q4, q5, [x12]
    ldp q6, q7, [x9, #32]
    ldp q16, q17, [x12, #32]
    cmeq v2.16b, v2.16b, v0.16b
    cmeq v4.16b, v4.16b, v1.16b
    cmeq v3.16b, v3.16b, v0.16b
    cmeq v5.16b, v5.16b, v1.16b
    cmeq v6.16b, v6.16b, v0.16b
    cmeq v16.16b, v16.16b, v1.16b
    cmeq v7.16b, v7.16b, v0.16b
    cmeq v17.16b, v17.16b, v1.16b
    and v2.16b, v2.16b, v4.16b
    and v3.16b, v3.16b, v5.16b
    and v6.16b, v6.16b, v16.16b
    and v7.16b, v7.16b, v17.16b
    orr v2.16b, v2.16b, v3.16b
    orr v6.16b, v6.16b, v7.16b
    orr v2.16b, v2.16b, v6.16b
    umaxv b19, v2.16b
    fmov w13, s19
    cbnz w13, Lfs_vec_check
    add x8, x8, #64
    add x11, x8, #64
    cmp x11, x7
    b.ls Lfs_vec64_loop
Lfs_vec_check:
    add x11, x8, #16
    cmp x11, x7
    b.hi Lfs_scalar
Lfs_vec_loop:
    ldr q2, [x0, x8]
    ldr q3, [x10, x8]
    cmeq v2.16b, v2.16b, v0.16b
    cmeq v3.16b, v3.16b, v1.16b
    and v2.16b, v2.16b, v3.16b
    shrn v2.8b, v2.8h, #4
    fmov x12, d2
    cbz x12, Lfs_vec_next
Lfs_cand_loop:
    rbit x13, x12
    clz x13, x13
    lsr x14, x13, #2
    add x15, x8, x14
    add x9, x0, x15
    mov x16, #1
Lfs_verify:
    cmp x16, x4
    b.hs Lfs_found
    ldrb w17, [x9, x16]
    ldrb w11, [x2, x16]
    cmp w17, w11
    b.ne Lfs_cand_next
    add x16, x16, #1
    b Lfs_verify
Lfs_cand_next:
    lsl x14, x14, #2
    mov x16, #0xf
    lsl x16, x16, x14
    bic x12, x12, x16
    cbnz x12, Lfs_cand_loop
Lfs_vec_next:
    add x8, x8, #16
    add x11, x8, #16
    cmp x11, x7
    b.ls Lfs_vec_loop
Lfs_scalar:
    cmp x8, x7
    b.hs Lfs_none
Lfs_scalar_loop:
    ldrb w11, [x0, x8]
    cmp w11, w5
    b.ne Lfs_scalar_next
    ldrb w11, [x10, x8]
    cmp w11, w6
    b.ne Lfs_scalar_next
    add x9, x0, x8
    mov x16, #1
Lfs_sverify:
    cmp x16, x4
    b.hs Lfs_found_scalar
    ldrb w17, [x9, x16]
    ldrb w12, [x2, x16]
    cmp w17, w12
    b.ne Lfs_scalar_next
    add x16, x16, #1
    b Lfs_sverify
Lfs_scalar_next:
    add x8, x8, #1
    cmp x8, x7
    b.lo Lfs_scalar_loop
Lfs_none:
    mov x0, #-1
    ret
Lfs_found:
    mov x0, x15
    ret
Lfs_found_scalar:
    mov x0, x8
    ret

.globl _pm_neon_to_lower
.p2align 4
_pm_neon_to_lower:
    movi v0.16b, #0x41
    movi v1.16b, #0x5a
    movi v2.16b, #0x20
    cmp x2, #16
    b.lo Ltl_scalar
Ltl_vec:
    ldr q3, [x1], #16
    cmhs v4.16b, v3.16b, v0.16b
    cmhs v5.16b, v1.16b, v3.16b
    and v4.16b, v4.16b, v5.16b
    and v4.16b, v4.16b, v2.16b
    orr v3.16b, v3.16b, v4.16b
    str q3, [x0], #16
    sub x2, x2, #16
    cmp x2, #16
    b.hs Ltl_vec
Ltl_scalar:
    cbz x2, Ltl_done
Ltl_sloop:
    ldrb w3, [x1], #1
    sub w4, w3, #0x41
    cmp w4, #25
    orr w5, w3, #0x20
    csel w3, w5, w3, ls
    strb w3, [x0], #1
    subs x2, x2, #1
    b.ne Ltl_sloop
Ltl_done:
    ret

.section __TEXT,__text,regular,pure_instructions

.globl _pm_neon_json_scan
.p2align 4
_pm_neon_json_scan:
    mov x4, #0
    mov x5, #0
    mov w6, #0
    mov w7, #0
    movi v0.16b, #0x22
    movi v1.16b, #0x5c
    movi v2.16b, #0x7b
    movi v3.16b, #0x7d
    movi v4.16b, #0x5b
    movi v5.16b, #0x5d
    movi v6.16b, #0x3a
    movi v7.16b, #0x2c
Ljs_vec_check:
    add x8, x5, #16
    cmp x8, x1
    b.hi Ljs_scalar
    cbnz w6, Ljs_vec_in_str
    ldr q16, [x0, x5]
    cmeq v17.16b, v16.16b, v0.16b
    cmeq v18.16b, v16.16b, v2.16b
    cmeq v19.16b, v16.16b, v3.16b
    cmeq v20.16b, v16.16b, v4.16b
    cmeq v21.16b, v16.16b, v5.16b
    cmeq v22.16b, v16.16b, v6.16b
    cmeq v23.16b, v16.16b, v7.16b
    orr v17.16b, v17.16b, v18.16b
    orr v19.16b, v19.16b, v20.16b
    orr v21.16b, v21.16b, v22.16b
    orr v17.16b, v17.16b, v19.16b
    orr v21.16b, v21.16b, v23.16b
    orr v17.16b, v17.16b, v21.16b
    shrn v17.8b, v17.8h, #4
    fmov x9, d17
    cbz x9, Ljs_vec_skip16
    b Ljs_chunk_scalar
Ljs_vec_in_str:
    cbnz w7, Ljs_chunk_scalar
    ldr q16, [x0, x5]
    cmeq v17.16b, v16.16b, v0.16b
    cmeq v18.16b, v16.16b, v1.16b
    orr v17.16b, v17.16b, v18.16b
    shrn v17.8b, v17.8h, #4
    fmov x9, d17
    cbz x9, Ljs_vec_skip16
Ljs_chunk_scalar:
    add x10, x5, #16
Ljs_chunk_loop:
    cmp x5, x10
    b.hs Ljs_vec_check
    ldrb w11, [x0, x5]
    cbnz w6, Ljs_cs_instr
    cmp w11, #0x22
    b.eq Ljs_cs_open_str
    cmp w11, #0x7b
    b.eq Ljs_cs_emit
    cmp w11, #0x7d
    b.eq Ljs_cs_emit
    cmp w11, #0x5b
    b.eq Ljs_cs_emit
    cmp w11, #0x5d
    b.eq Ljs_cs_emit
    cmp w11, #0x3a
    b.eq Ljs_cs_emit
    cmp w11, #0x2c
    b.eq Ljs_cs_emit
    add x5, x5, #1
    b Ljs_chunk_loop
Ljs_cs_open_str:
    mov w6, #1
    mov w7, #0
    b Ljs_cs_emit
Ljs_cs_instr:
    cbnz w7, Ljs_cs_clear_esc
    cmp w11, #0x5c
    b.eq Ljs_cs_set_esc
    cmp w11, #0x22
    b.ne Ljs_cs_next
    mov w6, #0
    b Ljs_cs_emit
Ljs_cs_set_esc:
    mov w7, #1
    add x5, x5, #1
    b Ljs_chunk_loop
Ljs_cs_clear_esc:
    mov w7, #0
Ljs_cs_next:
    add x5, x5, #1
    b Ljs_chunk_loop
Ljs_cs_emit:
    cmp x4, x3
    b.hs Ljs_cs_next
    str w5, [x2, x4, lsl #2]
    add x4, x4, #1
    add x5, x5, #1
    b Ljs_chunk_loop
Ljs_vec_skip16:
    add x5, x5, #16
    b Ljs_vec_check
Ljs_scalar:
    cmp x5, x1
    b.hs Ljs_done
    ldrb w11, [x0, x5]
    cbnz w6, Ljs_sc_instr
    cmp w11, #0x22
    b.eq Ljs_sc_open_str
    cmp w11, #0x7b
    b.eq Ljs_sc_emit
    cmp w11, #0x7d
    b.eq Ljs_sc_emit
    cmp w11, #0x5b
    b.eq Ljs_sc_emit
    cmp w11, #0x5d
    b.eq Ljs_sc_emit
    cmp w11, #0x3a
    b.eq Ljs_sc_emit
    cmp w11, #0x2c
    b.eq Ljs_sc_emit
    add x5, x5, #1
    b Ljs_scalar
Ljs_sc_open_str:
    mov w6, #1
    mov w7, #0
    b Ljs_sc_emit
Ljs_sc_instr:
    cbnz w7, Ljs_sc_clear_esc
    cmp w11, #0x5c
    b.eq Ljs_sc_set_esc
    cmp w11, #0x22
    b.ne Ljs_sc_next
    mov w6, #0
    b Ljs_sc_emit
Ljs_sc_set_esc:
    mov w7, #1
    add x5, x5, #1
    b Ljs_scalar
Ljs_sc_clear_esc:
    mov w7, #0
Ljs_sc_next:
    add x5, x5, #1
    b Ljs_scalar
Ljs_sc_emit:
    cmp x4, x3
    b.hs Ljs_sc_next
    str w5, [x2, x4, lsl #2]
    add x4, x4, #1
    add x5, x5, #1
    b Ljs_scalar
Ljs_done:
    mov x0, x4
    ret

.globl _pm_neon_sse_scan_line
.p2align 4
_pm_neon_sse_scan_line:
    mov x2, #0
    movi v0.16b, #0x0a
    movi v1.16b, #0x0d
Lsl_vec_check:
    add x3, x2, #16
    cmp x3, x1
    b.hi Lsl_scalar
    ldr q2, [x0, x2]
    cmeq v3.16b, v2.16b, v0.16b
    cmeq v4.16b, v2.16b, v1.16b
    orr v3.16b, v3.16b, v4.16b
    shrn v3.8b, v3.8h, #4
    fmov x4, d3
    cbnz x4, Lsl_found_vec
    add x2, x2, #16
    b Lsl_vec_check
Lsl_found_vec:
    rbit x4, x4
    clz x4, x4
    add x0, x2, x4, lsr #2
    ret
Lsl_scalar:
    cmp x2, x1
    b.hs Lsl_none
    ldrb w4, [x0, x2]
    cmp w4, #0x0a
    b.eq Lsl_found_scalar
    cmp w4, #0x0d
    b.eq Lsl_found_scalar
    add x2, x2, #1
    b Lsl_scalar
Lsl_found_scalar:
    mov x0, x2
    ret
Lsl_none:
    mov x0, #-1
    ret

.globl _pm_json_escape_copy
.p2align 4
_pm_json_escape_copy:
    mov x4, #0
    mov x5, #0
    movi v0.16b, #0x20
    movi v1.16b, #0x22
    movi v2.16b, #0x5c
Ljec_vec_check:
    sub x6, x3, x5
    cmp x6, #16
    b.lo Ljec_scalar
    sub x7, x1, x4
    cmp x7, #16
    b.lo Ljec_scalar
    ldr q3, [x2, x5]
    cmhi v4.16b, v0.16b, v3.16b
    cmeq v5.16b, v3.16b, v1.16b
    cmeq v6.16b, v3.16b, v2.16b
    orr v4.16b, v4.16b, v5.16b
    orr v4.16b, v4.16b, v6.16b
    umaxv b7, v4.16b
    fmov w8, s7
    cbnz w8, Ljec_scalar_step
    str q3, [x0, x4]
    add x4, x4, #16
    add x5, x5, #16
    b Ljec_vec_check
Ljec_scalar_step:
    add x9, x5, #16
Ljec_step_loop:
    cmp x5, x9
    b.hs Ljec_vec_check
    ldrb w10, [x2, x5]
    cmp w10, #0x22
    b.eq Ljec_esc_quote
    cmp w10, #0x5c
    b.eq Ljec_esc_bs
    cmp w10, #0x0a
    b.eq Ljec_esc_nl
    cmp w10, #0x0d
    b.eq Ljec_esc_cr
    cmp w10, #0x09
    b.eq Ljec_esc_tab
    cmp w10, #0x20
    b.lo Ljec_esc_ctrl
    cmp x4, x1
    b.hs Ljec_done
    strb w10, [x0, x4]
    add x4, x4, #1
    add x5, x5, #1
    b Ljec_step_loop
Ljec_esc_quote:
    mov w11, #0x22
    b Ljec_emit2
Ljec_esc_bs:
    mov w11, #0x5c
    b Ljec_emit2
Ljec_esc_nl:
    mov w11, #0x6e
    b Ljec_emit2
Ljec_esc_cr:
    mov w11, #0x72
    b Ljec_emit2
Ljec_esc_tab:
    mov w11, #0x74
Ljec_emit2:
    add x12, x4, #2
    cmp x12, x1
    b.hi Ljec_done
    mov w13, #0x5c
    strb w13, [x0, x4]
    add x4, x4, #1
    strb w11, [x0, x4]
    add x4, x4, #1
    add x5, x5, #1
    b Ljec_step_loop
Ljec_esc_ctrl:
    add x12, x4, #6
    cmp x12, x1
    b.hi Ljec_done
    add x14, x0, x4
    mov w13, #0x5c
    strb w13, [x14, #0]
    mov w13, #0x75
    strb w13, [x14, #1]
    mov w13, #0x30
    strb w13, [x14, #2]
    strb w13, [x14, #3]
    lsr w15, w10, #4
    cmp w15, #10
    add w16, w15, #0x30
    add w17, w15, #0x57
    csel w15, w16, w17, lo
    strb w15, [x14, #4]
    and w15, w10, #0x0f
    cmp w15, #10
    add w16, w15, #0x30
    add w17, w15, #0x57
    csel w15, w16, w17, lo
    strb w15, [x14, #5]
    add x4, x4, #6
    add x5, x5, #1
    b Ljec_step_loop
Ljec_scalar:
    cmp x5, x3
    b.hs Ljec_done
    ldrb w10, [x2, x5]
    cmp w10, #0x22
    b.eq Ljec_tail_quote
    cmp w10, #0x5c
    b.eq Ljec_tail_bs
    cmp w10, #0x0a
    b.eq Ljec_tail_nl
    cmp w10, #0x0d
    b.eq Ljec_tail_cr
    cmp w10, #0x09
    b.eq Ljec_tail_tab
    cmp w10, #0x20
    b.lo Ljec_tail_ctrl
    cmp x4, x1
    b.hs Ljec_done
    strb w10, [x0, x4]
    add x4, x4, #1
    add x5, x5, #1
    b Ljec_scalar
Ljec_tail_quote:
    mov w11, #0x22
    b Ljec_temit2
Ljec_tail_bs:
    mov w11, #0x5c
    b Ljec_temit2
Ljec_tail_nl:
    mov w11, #0x6e
    b Ljec_temit2
Ljec_tail_cr:
    mov w11, #0x72
    b Ljec_temit2
Ljec_tail_tab:
    mov w11, #0x74
Ljec_temit2:
    add x12, x4, #2
    cmp x12, x1
    b.hi Ljec_done
    add x14, x0, x4
    mov w13, #0x5c
    strb w13, [x14, #0]
    strb w11, [x14, #1]
    add x4, x4, #2
    add x5, x5, #1
    b Ljec_scalar
Ljec_tail_ctrl:
    add x12, x4, #6
    cmp x12, x1
    b.hi Ljec_done
    add x14, x0, x4
    mov w13, #0x5c
    strb w13, [x14, #0]
    mov w13, #0x75
    strb w13, [x14, #1]
    mov w13, #0x30
    strb w13, [x14, #2]
    strb w13, [x14, #3]
    lsr w15, w10, #4
    cmp w15, #10
    add w16, w15, #0x30
    add w17, w15, #0x57
    csel w15, w16, w17, lo
    strb w15, [x14, #4]
    and w15, w10, #0x0f
    cmp w15, #10
    add w16, w15, #0x30
    add w17, w15, #0x57
    csel w15, w16, w17, lo
    strb w15, [x14, #5]
    add x4, x4, #6
    add x5, x5, #1
    b Ljec_scalar
Ljec_done:
    mov x0, x4
    ret

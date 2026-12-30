.include "pm_asm_abi.inc"

.equ PM_JSON_NULL, 0
.equ PM_JSON_BOOL, 1
.equ PM_JSON_NUMBER, 2
.equ PM_JSON_STRING, 3
.equ PM_JSON_ARRAY, 4
.equ PM_JSON_OBJECT, 5

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.p2align 2
l_buf_ch:
    mov x0, x19
    b _pm_buf_append_char

.globl _pm_json_stringify
.p2align 2
_pm_json_stringify:
    cbz x0, Ljs_null
    ldr w8, [x0, #OFF_JVAL_TYPE]
    cbz w8, Ljs_null
    cmp w8, #PM_JSON_BOOL
    b.eq Ljs_bool
    cmp w8, #PM_JSON_NUMBER
    b.eq Ljs_num
    cmp w8, #PM_JSON_STRING
    b.ne Ljs_seq
    ldp x8, x2, [x0, #OFF_JVAL_STR]
    mov x0, x1
    mov x1, x8
    b _pm_buf_append_json_str
Ljs_null:
    mov w8, #0
    b Ljs_lit
Ljs_bool:
    ldrb w9, [x0, #OFF_JVAL_BOOL]
    cmp w9, #0
    mov w8, #5
    mov w9, #10
    csel w8, w8, w9, ne
Ljs_lit:
    mov x0, x1
    adrp x1, l_js_lits@PAGE
    add x1, x1, l_js_lits@PAGEOFF
    add x1, x1, x8
    b _pm_buf_append_cstr
Ljs_num:
    ldr d0, [x0, #OFF_JVAL_NUM]
    fabs d1, d0
    movz x8, #0x4340, lsl #48
    fmov d2, x8
    fcmp d1, d2
    b.hs Ljs_snprintf
    fcvtzs x8, d0
    scvtf d1, x8
    fcmp d0, d1
    b.ne Ljs_snprintf
    mov x0, x1
    mov x1, x8
    b _pm_buf_append_i64
Ljs_snprintf:
    sub sp, sp, #32
    stp x29, x30, [sp, #16]
    str d0, [sp]
    mov x0, x1
    adrp x1, l_fmt_17g@PAGE
    add x1, x1, l_fmt_17g@PAGEOFF
    bl _pm_buf_append_fmt
    ldp x29, x30, [sp, #16]
    add sp, sp, #32
    ret
Ljs_seq:
    mov x9, x30
    bl _pm_pro_22
    mov x19, x1
    ldp x20, x21, [x0, #OFF_JVAL_ARR_ITEMS]
    cmp w8, #PM_JSON_ARRAY
    mov w22, #0x5b
    mov w9, #0x7b
    csel w22, w22, w9, eq
    mov w1, w22
    bl l_buf_ch
Ljs_seq_loop:
    cbz x21, Ljs_seq_end
    tbz w22, #8, Ljs_seq_item
    mov w1, #0x2c
    bl l_buf_ch
Ljs_seq_item:
    orr w22, w22, #0x100
    tbz w22, #5, Ljs_seq_arr
    mov x0, x19
    ldp x1, x2, [x20, #OFF_JKV_KEY]
    bl _pm_buf_append_json_str
    mov w1, #0x3a
    bl l_buf_ch
    ldr x0, [x20, #OFF_JKV_VAL]
    add x20, x20, #SZ_PM_JSON_KV
    b Ljs_seq_val
Ljs_seq_arr:
    ldr x0, [x20], #8
Ljs_seq_val:
    mov x1, x19
    bl _pm_json_stringify
    sub x21, x21, #1
    b Ljs_seq_loop
Ljs_seq_end:
    add w1, w22, #2
    bl l_buf_ch
    b _pm_ep_22

.globl _pm_sse_init
.p2align 2
_pm_sse_init:
    mov x9, x30
    bl _pm_pro_20
    mov x19, x0
    str xzr, [x19, #OFF_SSED_HAS_EV]
    mov x1, #256
    bl _pm_buf_init
    add x0, x19, #OFF_SSED_EVNAME
    mov x1, #64
    bl _pm_buf_init
    add x0, x19, #OFF_SSED_DATABUF
    mov x1, #512
    bl _pm_buf_init
    b _pm_ep_20

.globl _pm_sse_free
.p2align 2
_pm_sse_free:
    mov x9, x30
    bl _pm_pro_20
    mov x19, x0
    bl _pm_buf_free
    add x0, x19, #OFF_SSED_EVNAME
    bl _pm_buf_free
    add x0, x19, #OFF_SSED_DATABUF
    bl _pm_buf_free
    b _pm_ep_20

.globl _pm_sse_event_free
.p2align 2
_pm_sse_event_free:
    mov x9, x30
    bl _pm_pro_20m
    ldr x0, [x19, #OFF_SSEV_EVENT]
    bl _free
    ldr x0, [x19, #OFF_SSEV_DATA]
    bl _free
    stp xzr, xzr, [x19, #OFF_SSEV_EVENT]
    str xzr, [x19, #OFF_SSEV_LEN]
    b _pm_ep_20

.p2align 2
l_sse_flush:
    ldrh w8, [x0, #OFF_SSED_HAS_EV]
    cbnz w8, Lsf_emit
    str xzr, [x0, #(OFF_SSED_EVNAME + OFF_BUF_LEN)]
    ldr x8, [x0, #(OFF_SSED_EVNAME + OFF_BUF_DATA)]
    cbz x8, Lsf_false
    strb wzr, [x8]
Lsf_false:
    mov w0, #0
    ret
Lsf_emit:
    stp x29, x30, [sp, #-32]!
    stp x19, x20, [sp, #16]
    mov x19, x0
    mov x20, x1
    ldrb w8, [x19, #OFF_SSED_HAS_EV]
    mov x0, #0
    cbz w8, Lsf_no_ev
    ldp x0, x1, [x19, #OFF_SSED_EVNAME]
    bl _strndup
Lsf_no_ev:
    str x0, [x20, #OFF_SSEV_EVENT]
    ldp x0, x1, [x19, #OFF_SSED_DATABUF]
    str x1, [x20, #OFF_SSEV_LEN]
    bl _strndup
    str x0, [x20, #OFF_SSEV_DATA]
    strh wzr, [x19, #OFF_SSED_HAS_EV]
    str xzr, [x19, #(OFF_SSED_EVNAME + OFF_BUF_LEN)]
    ldr x8, [x19, #(OFF_SSED_EVNAME + OFF_BUF_DATA)]
    cbz x8, Lsf_c2
    strb wzr, [x8]
Lsf_c2:
    str xzr, [x19, #(OFF_SSED_DATABUF + OFF_BUF_LEN)]
    ldr x8, [x19, #(OFF_SSED_DATABUF + OFF_BUF_DATA)]
    cbz x8, Lsf_ret1
    strb wzr, [x8]
Lsf_ret1:
    mov w0, #1
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #32
    ret

.p2align 2
l_sse_process_line:
    cbnz x2, Lspl_nonempty
    mov x1, x3
    b l_sse_flush
Lspl_nonempty:
    ldrb w8, [x1]
    cmp w8, #0x3a
    b.eq Lspl_false
    stp x29, x30, [sp, #-48]!
    stp x19, x20, [sp, #16]
    stp x21, x22, [sp, #32]
    mov x19, x0
    mov x20, x1
    mov x21, x2
    mov x0, x1
    mov x1, x2
    mov w2, #0x3a
    bl _pm_neon_memchr
    cbz x0, Lspl_no_colon
    sub x8, x0, x20
    add x22, x0, #1
    sub x21, x21, x8
    subs x21, x21, #1
    b.eq Lspl_field
    ldrb w10, [x22]
    cmp w10, #0x20
    b.ne Lspl_field
    add x22, x22, #1
    sub x21, x21, #1
    b Lspl_field
Lspl_no_colon:
    mov x8, x21
    mov x22, x20
    mov x21, #0
Lspl_field:
    cmp x8, #5
    b.eq Lspl_chk_event
    cmp x8, #4
    b.ne Lspl_done
    ldr w9, [x20]
    movz w10, #0x6164
    movk w10, #0x6174, lsl #16
    cmp w9, w10
    b.ne Lspl_done
    ldrb w8, [x19, #OFF_SSED_HAS_DATA]
    cbz w8, Lspl_data_app
    add x0, x19, #OFF_SSED_DATABUF
    mov w1, #0x0a
    bl _pm_buf_append_char
Lspl_data_app:
    add x0, x19, #OFF_SSED_DATABUF
    mov x20, #OFF_SSED_HAS_DATA
    b Lspl_app
Lspl_chk_event:
    ldr w9, [x20]
    movz w10, #0x7665
    movk w10, #0x6e65, lsl #16
    cmp w9, w10
    b.ne Lspl_done
    ldrb w9, [x20, #4]
    cmp w9, #0x74
    b.ne Lspl_done
    add x0, x19, #OFF_SSED_EVNAME
    bl _pm_buf_clear
    add x0, x19, #OFF_SSED_EVNAME
    mov x20, #OFF_SSED_HAS_EV
Lspl_app:
    mov x1, x22
    mov x2, x21
    bl _pm_buf_append
    mov w8, #1
    strb w8, [x19, x20]
Lspl_done:
    mov w0, #0
    ldp x21, x22, [sp, #32]
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #48
    ret
Lspl_false:
    mov w0, #0
    ret

.globl _pm_sse_push
.p2align 2
_pm_sse_push:
    sub sp, sp, #112
    stp x19, x20, [sp, #32]
    stp x21, x22, [sp, #48]
    stp x23, x24, [sp, #64]
    stp x25, x26, [sp, #80]
    stp x29, x30, [sp, #96]
    mov x19, x0
    mov x20, x1
    mov x21, x2
    mov x22, x3
    mov x23, x4
    mov x24, #0
    mov x25, #0
    cbz x21, Lsp_done
    ldrb w8, [x19, #OFF_SSED_SKIP_LF]
    strb wzr, [x19, #OFF_SSED_SKIP_LF]
    cbz w8, Lsp_loop
    ldrb w9, [x20]
    cmp w9, #0x0a
    cset x25, eq
Lsp_loop:
    cmp x25, x21
    b.hs Lsp_done
    add x0, x20, x25
    sub x1, x21, x25
    bl _pm_neon_sse_scan_line
    tbnz x0, #63, Lsp_tail
    add x26, x25, x0
    add x1, x20, x25
    mov x2, x0
    ldr x8, [x19, #OFF_BUF_LEN]
    cbz x8, Lsp_proc
    mov x0, x19
    bl _pm_buf_append
    ldp x1, x2, [x19, #OFF_BUF_DATA]
Lsp_proc:
    cmp x24, x23
    b.hs Lsp_use_drop
    add x8, x24, x24, lsl #1
    add x3, x22, x8, lsl #3
    b Lsp_call_pl
Lsp_use_drop:
    stp xzr, xzr, [sp]
    str xzr, [sp, #16]
    mov x3, sp
Lsp_call_pl:
    mov x0, x19
    bl l_sse_process_line
    cbz w0, Lsp_clr
    cmp x24, x23
    b.hs Lsp_free_drop
    add x24, x24, #1
    b Lsp_clr
Lsp_free_drop:
    mov x0, sp
    bl _pm_sse_event_free
Lsp_clr:
    ldr x8, [x19, #OFF_BUF_LEN]
    cbz x8, Lsp_after_clr
    mov x0, x19
    bl _pm_buf_clear
Lsp_after_clr:
    ldrb w8, [x20, x26]
    cmp w8, #0x0d
    b.ne Lsp_next
    add x9, x26, #1
    cmp x9, x21
    b.ne Lsp_chk_lf
    mov w10, #1
    strb w10, [x19, #OFF_SSED_SKIP_LF]
    b Lsp_next
Lsp_chk_lf:
    ldrb w10, [x20, x9]
    cmp w10, #0x0a
    cinc x26, x26, eq
Lsp_next:
    add x25, x26, #1
    b Lsp_loop
Lsp_tail:
    mov x0, x19
    add x1, x20, x25
    sub x2, x21, x25
    bl _pm_buf_append
Lsp_done:
    mov x0, x24
    ldp x19, x20, [sp, #32]
    ldp x21, x22, [sp, #48]
    ldp x23, x24, [sp, #64]
    ldp x25, x26, [sp, #80]
    ldp x29, x30, [sp, #96]
    add sp, sp, #112
    ret

.globl _pm_sse_end
.p2align 2
_pm_sse_end:
    mov x9, x30
    bl _pm_pro_22
    mov x19, x0
    mov x20, x1
    mov x21, x2
    mov x22, #0
    ldp x1, x2, [x19, #OFF_BUF_DATA]
    cbz x2, Lse_after_pend
    cbz x21, Lse_clr_pend
    mov x3, x20
    bl l_sse_process_line
    add x22, x22, w0, uxtw
Lse_clr_pend:
    mov x0, x19
    bl _pm_buf_clear
Lse_after_pend:
    strb wzr, [x19, #OFF_SSED_SKIP_LF]
    cmp x22, x21
    b.hs Lse_done
    add x8, x22, x22, lsl #1
    add x1, x20, x8, lsl #3
    mov x0, x19
    bl l_sse_flush
    add x22, x22, w0, uxtw
Lse_done:
    mov x0, x22
    b _pm_ep_22

.globl _pm_jsonl_init
.p2align 2
_pm_jsonl_init:
    mov x1, #512
    b _pm_buf_init

.globl _pm_jsonl_free
.p2align 2
_pm_jsonl_free:
    b _pm_buf_free

.p2align 2
l_jsonl_emit:
    mov x9, x30
    bl _pm_pro_20
    mov x19, x4
    cbz x1, Lje_call
    sub x8, x1, #1
    ldrb w9, [x0, x8]
    cmp w9, #0x0d
    csel x1, x8, x1, eq
Lje_call:
    blr x3
    mov x0, x19
    bl _pm_buf_clear
    b _pm_ep_20

.globl _pm_jsonl_push
.p2align 2
_pm_jsonl_push:
    mov x9, x30
    bl _pm_pro_24
    mov x19, x0
    mov x20, x1
    mov x21, x2
    mov x22, x3
    mov x23, x4
Ljp_loop:
    cbz x21, Ljp_done
    mov x0, x20
    mov x1, x21
    mov w2, #0x0a
    bl _pm_neon_memchr
    cbnz x0, Ljp_found
    mov x0, x19
    mov x1, x20
    mov x2, x21
    bl _pm_buf_append
Ljp_done:
    b _pm_ep_24
Ljp_found:
    sub x1, x0, x20
    mov x8, x20
    add x20, x0, #1
    sub x21, x21, x1
    sub x21, x21, #1
    ldr x9, [x19, #OFF_BUF_LEN]
    cbz x9, Ljp_emit
    mov x2, x1
    mov x1, x8
    mov x0, x19
    bl _pm_buf_append
    ldp x8, x1, [x19, #OFF_BUF_DATA]
Ljp_emit:
    mov x0, x8
    mov x2, x23
    mov x3, x22
    mov x4, x19
    bl l_jsonl_emit
    b Ljp_loop

.globl _pm_jsonl_end
.p2align 2
_pm_jsonl_end:
    ldr x8, [x0, #OFF_BUF_LEN]
    cbz x8, Lje_ret
    mov x4, x0
    mov x3, x1
    ldp x0, x1, [x4, #OFF_BUF_DATA]
    b l_jsonl_emit
Lje_ret:
    ret

.section __TEXT,__const
l_js_lits:
    .asciz "null"
    .asciz "true"
    .asciz "false"

.section __TEXT,__cstring,cstring_literals
l_fmt_17g:
    .asciz "%.17g"

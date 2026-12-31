.include "pm_asm_abi_linux_riscv64.inc"

.equ PM_JSON_NULL, 0
.equ PM_JSON_BOOL, 1
.equ PM_JSON_NUMBER, 2
.equ PM_JSON_STRING, 3
.equ PM_JSON_ARRAY, 4
.equ PM_JSON_OBJECT, 5

.text

.p2align 2
l_buf_ch:
    mv a0, s1
    tail pm_buf_append_char

.globl pm_json_stringify
.p2align 2
pm_json_stringify:
    beqz a0, Ljs_null
    lwu t0, OFF_JVAL_TYPE(a0)
    beqz t0, Ljs_null
    li t1, PM_JSON_BOOL
    beq t0, t1, Ljs_bool
    li t1, PM_JSON_NUMBER
    beq t0, t1, Ljs_num
    li t1, PM_JSON_STRING
    bne t0, t1, Ljs_seq
    ld t0, OFF_JVAL_STR(a0)
    ld a2, (OFF_JVAL_STR + 8)(a0)
    mv a0, a1
    mv a1, t0
    tail pm_buf_append_json_str
Ljs_null:
    li t0, 0
    j Ljs_lit
Ljs_bool:
    lbu t1, OFF_JVAL_BOOL(a0)
    li t0, 10
    beqz t1, Ljs_lit
    li t0, 5
Ljs_lit:
    mv a0, a1
    lla a1, l_js_lits
    add a1, a1, t0
    tail pm_buf_append_cstr
Ljs_num:
    fld fa0, OFF_JVAL_NUM(a0)
    fabs.d fa1, fa0
    li t0, 0x4340000000000000
    fmv.d.x fa2, t0
    flt.d t1, fa1, fa2
    beqz t1, Ljs_snprintf
    fcvt.l.d t0, fa0, rtz
    fcvt.d.l fa1, t0
    feq.d t1, fa0, fa1
    beqz t1, Ljs_snprintf
    mv a0, a1
    mv a1, t0
    tail pm_buf_append_i64
Ljs_snprintf:
    mv a0, a1
    lla a1, l_fmt_17g
    fmv.x.d a2, fa0
    tail pm_buf_append_fmt
Ljs_seq:
    mv t0, ra
    call pm_pro_22
    mv s1, a1
    ld s2, OFF_JVAL_ARR_ITEMS(a0)
    ld s3, OFF_JVAL_ARR_COUNT(a0)
    lwu t0, OFF_JVAL_TYPE(a0)
    li t1, PM_JSON_ARRAY
    li s4, 0x7b
    bne t0, t1, Ljs_seq_open
    li s4, 0x5b
Ljs_seq_open:
    mv a1, s4
    call l_buf_ch
Ljs_seq_loop:
    beqz s3, Ljs_seq_end
    andi t0, s4, 0x100
    beqz t0, Ljs_seq_item
    li a1, 0x2c
    call l_buf_ch
Ljs_seq_item:
    ori s4, s4, 0x100
    andi t0, s4, 0x20
    beqz t0, Ljs_seq_arr
    mv a0, s1
    ld a1, OFF_JKV_KEY(s2)
    ld a2, (OFF_JKV_KEY + 8)(s2)
    call pm_buf_append_json_str
    li a1, 0x3a
    call l_buf_ch
    ld a0, OFF_JKV_VAL(s2)
    addi s2, s2, SZ_PM_JSON_KV
    j Ljs_seq_val
Ljs_seq_arr:
    ld a0, 0(s2)
    addi s2, s2, 8
Ljs_seq_val:
    mv a1, s1
    call pm_json_stringify
    addi s3, s3, -1
    j Ljs_seq_loop
Ljs_seq_end:
    addi a1, s4, 2
    andi a1, a1, 0xff
    call l_buf_ch
    tail pm_ep_22

.globl pm_sse_init
.p2align 2
pm_sse_init:
    mv t0, ra
    call pm_pro_20
    mv s1, a0
    sd zero, OFF_SSED_HAS_EV(s1)
    li a1, 256
    call pm_buf_init
    addi a0, s1, OFF_SSED_EVNAME
    li a1, 64
    call pm_buf_init
    addi a0, s1, OFF_SSED_DATABUF
    li a1, 512
    call pm_buf_init
    tail pm_ep_20

.globl pm_sse_free
.p2align 2
pm_sse_free:
    mv t0, ra
    call pm_pro_20
    mv s1, a0
    call pm_buf_free
    addi a0, s1, OFF_SSED_EVNAME
    call pm_buf_free
    addi a0, s1, OFF_SSED_DATABUF
    call pm_buf_free
    tail pm_ep_20

.globl pm_sse_event_free
.p2align 2
pm_sse_event_free:
    mv t0, ra
    call pm_pro_20m
    ld a0, OFF_SSEV_EVENT(s1)
    call free
    ld a0, OFF_SSEV_DATA(s1)
    call free
    sd zero, OFF_SSEV_EVENT(s1)
    sd zero, OFF_SSEV_DATA(s1)
    sd zero, OFF_SSEV_LEN(s1)
    tail pm_ep_20

.p2align 2
l_sse_flush:
    lhu t0, OFF_SSED_HAS_EV(a0)
    bnez t0, Lsf_emit
    sd zero, (OFF_SSED_EVNAME + OFF_BUF_LEN)(a0)
    ld t0, (OFF_SSED_EVNAME + OFF_BUF_DATA)(a0)
    beqz t0, Lsf_false
    sb zero, 0(t0)
Lsf_false:
    li a0, 0
    ret
Lsf_emit:
    mv t0, ra
    call pm_pro_20m
    lbu t0, OFF_SSED_HAS_EV(s1)
    li a0, 0
    beqz t0, Lsf_no_ev
    ld a0, (OFF_SSED_EVNAME + OFF_BUF_DATA)(s1)
    ld a1, (OFF_SSED_EVNAME + OFF_BUF_LEN)(s1)
    call strndup
Lsf_no_ev:
    sd a0, OFF_SSEV_EVENT(s2)
    ld a0, (OFF_SSED_DATABUF + OFF_BUF_DATA)(s1)
    ld a1, (OFF_SSED_DATABUF + OFF_BUF_LEN)(s1)
    sd a1, OFF_SSEV_LEN(s2)
    call strndup
    sd a0, OFF_SSEV_DATA(s2)
    sh zero, OFF_SSED_HAS_EV(s1)
    sd zero, (OFF_SSED_EVNAME + OFF_BUF_LEN)(s1)
    ld t0, (OFF_SSED_EVNAME + OFF_BUF_DATA)(s1)
    beqz t0, Lsf_c2
    sb zero, 0(t0)
Lsf_c2:
    sd zero, (OFF_SSED_DATABUF + OFF_BUF_LEN)(s1)
    ld t0, (OFF_SSED_DATABUF + OFF_BUF_DATA)(s1)
    beqz t0, Lsf_ret1
    sb zero, 0(t0)
Lsf_ret1:
    tail pm_ep_20_1

.p2align 2
l_sse_process_line:
    bnez a2, Lspl_nonempty
    mv a1, a3
    j l_sse_flush
Lspl_nonempty:
    lbu t0, 0(a1)
    li t1, 0x3a
    beq t0, t1, Lspl_false
    mv t0, ra
    call pm_pro_22m
    mv a0, s2
    mv a1, s3
    li a2, 0x3a
    call pm_neon_memchr
    beqz a0, Lspl_no_colon
    sub t0, a0, s2
    addi s4, a0, 1
    sub s3, s3, t0
    addi s3, s3, -1
    beqz s3, Lspl_field
    lbu t1, 0(s4)
    li t2, 0x20
    bne t1, t2, Lspl_field
    addi s4, s4, 1
    addi s3, s3, -1
    j Lspl_field
Lspl_no_colon:
    mv t0, s3
    mv s4, s2
    li s3, 0
Lspl_field:
    li t1, 5
    beq t0, t1, Lspl_chk_event
    li t1, 4
    bne t0, t1, Lspl_done
    lbu t1, 0(s2)
    li t2, 0x64
    bne t1, t2, Lspl_done
    lbu t1, 1(s2)
    li t2, 0x61
    bne t1, t2, Lspl_done
    lbu t1, 2(s2)
    li t2, 0x74
    bne t1, t2, Lspl_done
    lbu t1, 3(s2)
    li t2, 0x61
    bne t1, t2, Lspl_done
    lbu t0, OFF_SSED_HAS_DATA(s1)
    beqz t0, Lspl_data_app
    addi a0, s1, OFF_SSED_DATABUF
    li a1, 0x0a
    call pm_buf_append_char
Lspl_data_app:
    addi a0, s1, OFF_SSED_DATABUF
    li s2, OFF_SSED_HAS_DATA
    j Lspl_app
Lspl_chk_event:
    lbu t1, 0(s2)
    li t2, 0x65
    bne t1, t2, Lspl_done
    lbu t1, 1(s2)
    li t2, 0x76
    bne t1, t2, Lspl_done
    lbu t1, 2(s2)
    li t2, 0x65
    bne t1, t2, Lspl_done
    lbu t1, 3(s2)
    li t2, 0x6e
    bne t1, t2, Lspl_done
    lbu t1, 4(s2)
    li t2, 0x74
    bne t1, t2, Lspl_done
    addi a0, s1, OFF_SSED_EVNAME
    call pm_buf_clear
    addi a0, s1, OFF_SSED_EVNAME
    li s2, OFF_SSED_HAS_EV
Lspl_app:
    mv a1, s4
    mv a2, s3
    call pm_buf_append
    add t0, s1, s2
    li t1, 1
    sb t1, 0(t0)
Lspl_done:
    tail pm_ep_22_0
Lspl_false:
    li a0, 0
    ret

.globl pm_sse_push
.p2align 2
pm_sse_push:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -32
    mv s5, a4
    li s6, 0
    li s7, 0
    beqz s3, Lsp_done
    lbu t0, OFF_SSED_SKIP_LF(s1)
    sb zero, OFF_SSED_SKIP_LF(s1)
    beqz t0, Lsp_loop
    lbu t1, 0(s2)
    li t2, 0x0a
    bne t1, t2, Lsp_loop
    li s7, 1
Lsp_loop:
    bgeu s7, s3, Lsp_done
    add a0, s2, s7
    sub a1, s3, s7
    call pm_neon_sse_scan_line
    bltz a0, Lsp_tail
    add s8, s7, a0
    add a1, s2, s7
    mv a2, a0
    ld t0, OFF_BUF_LEN(s1)
    beqz t0, Lsp_proc
    mv a0, s1
    call pm_buf_append
    ld a1, OFF_BUF_DATA(s1)
    ld a2, OFF_BUF_LEN(s1)
Lsp_proc:
    bgeu s6, s5, Lsp_use_drop
    slli t0, s6, 1
    add t0, t0, s6
    slli t0, t0, 3
    add a3, s4, t0
    j Lsp_call_pl
Lsp_use_drop:
    sd zero, 0(sp)
    sd zero, 8(sp)
    sd zero, 16(sp)
    mv a3, sp
Lsp_call_pl:
    mv a0, s1
    call l_sse_process_line
    beqz a0, Lsp_clr
    bgeu s6, s5, Lsp_free_drop
    addi s6, s6, 1
    j Lsp_clr
Lsp_free_drop:
    mv a0, sp
    call pm_sse_event_free
Lsp_clr:
    ld t0, OFF_BUF_LEN(s1)
    beqz t0, Lsp_after_clr
    mv a0, s1
    call pm_buf_clear
Lsp_after_clr:
    add t0, s2, s8
    lbu t0, 0(t0)
    li t1, 0x0d
    bne t0, t1, Lsp_next
    addi t1, s8, 1
    bne t1, s3, Lsp_chk_lf
    li t2, 1
    sb t2, OFF_SSED_SKIP_LF(s1)
    j Lsp_next
Lsp_chk_lf:
    add t0, s2, t1
    lbu t0, 0(t0)
    li t2, 0x0a
    bne t0, t2, Lsp_next
    addi s8, s8, 1
Lsp_next:
    addi s7, s8, 1
    j Lsp_loop
Lsp_tail:
    mv a0, s1
    add a1, s2, s7
    sub a2, s3, s7
    call pm_buf_append
Lsp_done:
    mv a0, s6
    tail pm_ep_26

.globl pm_sse_end
.p2align 2
pm_sse_end:
    mv t0, ra
    call pm_pro_22m
    li s4, 0
    ld a1, OFF_BUF_DATA(s1)
    ld a2, OFF_BUF_LEN(s1)
    beqz a2, Lse_after_pend
    beqz s3, Lse_clr_pend
    mv a0, s1
    mv a3, s2
    call l_sse_process_line
    add s4, s4, a0
Lse_clr_pend:
    mv a0, s1
    call pm_buf_clear
Lse_after_pend:
    sb zero, OFF_SSED_SKIP_LF(s1)
    bgeu s4, s3, Lse_done
    slli t0, s4, 1
    add t0, t0, s4
    slli t0, t0, 3
    add a1, s2, t0
    mv a0, s1
    call l_sse_flush
    add s4, s4, a0
Lse_done:
    mv a0, s4
    tail pm_ep_22

.globl pm_jsonl_init
.p2align 2
pm_jsonl_init:
    li a1, 512
    tail pm_buf_init

.globl pm_jsonl_free
.p2align 2
pm_jsonl_free:
    tail pm_buf_free

.p2align 2
l_jsonl_emit:
    mv t0, ra
    call pm_pro_20
    mv s1, a4
    beqz a1, Lje_call
    addi t0, a1, -1
    add t1, a0, t0
    lbu t1, 0(t1)
    li t2, 0x0d
    bne t1, t2, Lje_call
    mv a1, t0
Lje_call:
    jalr ra, a3, 0
    mv a0, s1
    call pm_buf_clear
    tail pm_ep_20

.globl pm_jsonl_push
.p2align 2
pm_jsonl_push:
    mv t0, ra
    call pm_pro_24m
    mv s5, a4
Ljp_loop:
    beqz s3, Ljp_done
    mv a0, s2
    mv a1, s3
    li a2, 0x0a
    call pm_neon_memchr
    bnez a0, Ljp_found
    mv a0, s1
    mv a1, s2
    mv a2, s3
    call pm_buf_append
Ljp_done:
    tail pm_ep_24
Ljp_found:
    sub a1, a0, s2
    mv t0, s2
    addi s2, a0, 1
    sub s3, s3, a1
    addi s3, s3, -1
    ld t1, OFF_BUF_LEN(s1)
    beqz t1, Ljp_emit
    mv a2, a1
    mv a1, t0
    mv a0, s1
    call pm_buf_append
    ld t0, OFF_BUF_DATA(s1)
    ld a1, OFF_BUF_LEN(s1)
Ljp_emit:
    mv a0, t0
    mv a2, s5
    mv a3, s4
    mv a4, s1
    call l_jsonl_emit
    j Ljp_loop

.globl pm_jsonl_end
.p2align 2
pm_jsonl_end:
    ld t0, OFF_BUF_LEN(a0)
    beqz t0, Lje_ret
    mv a4, a0
    mv a3, a1
    ld a0, OFF_BUF_DATA(a4)
    ld a1, OFF_BUF_LEN(a4)
    j l_jsonl_emit
Lje_ret:
    ret

.section .rodata
l_js_lits:
    .asciz "null"
    .asciz "true"
    .asciz "false"
l_fmt_17g:
    .asciz "%.17g"

.section .note.GNU-stack,"",@progbits

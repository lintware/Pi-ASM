.include "pm_asm_abi_linux_x86_64.inc"
.include "pm_common_defs.inc"

.equ RESP_KEY_CAP, 16384
.equ RESP_IMAGE_MAX, 0x300000
.equ RESP_IMAGE_OPEN_FLAGS, (SYS_O_NONBLOCK | 0x20000)
.equ RESP_MODE_OAI, 0
.equ RESP_MODE_CODEX, 1
.equ RESP_MODE_AZURE, 2
.equ RESP_MODE_RADIUS, 3
.equ RESP_AZ_URL_CAP, 2048
.equ RESP_AZ_MAP_CAP, 4096

.equ OFF_RTC_ACT, 0
.equ OFF_RTC_DONE, 4
.equ OFF_RTC_OUTIDX, 8
.equ OFF_RTC_ID, 16
.equ OFF_RTC_NAME, 40
.equ OFF_RTC_ARGS, 64
.equ SZ_RTC, 88

.equ OFF_RS_MODE, 0
.equ OFF_RS_STOP, 4
.equ OFF_RS_HASERR, 8
.equ OFF_RS_SSECNT, 12
.equ OFF_RS_SIG, 16
.equ OFF_RS_ONDELTA, 24
.equ OFF_RS_DCTX, 32
.equ OFF_RS_TCCNT, 40
.equ OFF_RS_SAW_TERM, 44
.equ OFF_RS_SSE, 48
.equ OFF_RS_ARENA, 128
.equ OFF_RS_TEXT, 160
.equ OFF_RS_RAW, 184
.equ OFF_RS_ERR, 208
.equ OFF_RS_USAGE, 232
.equ OFF_RS_SLOTS, 272
.equ OFF_RS_TCCAP, 280
.equ OFF_RS_SAW_TDELTA, 284
.equ SZ_RESP_STATE, 288

.section .text

.p2align 4
l_rsplit_pipe:
    testq %rdi, %rdi
    je Lrsp_empty
    movq %rdi, %r8
Lrsp_l:
    movzbl (%r8), %eax
    testl %eax, %eax
    je Lrsp_none
    cmpl $0x7c, %eax
    je Lrsp_hit
    incq %r8
    jmp Lrsp_l
Lrsp_hit:
    movq %r8, %rax
    subq %rdi, %rax
    movq %rdi, (%rsi)
    movq %rax, 8(%rsi)
    incq %r8
    movq %r8, %r9
Lrsp_l2:
    movzbl (%r9), %eax
    testl %eax, %eax
    je Lrsp_end2
    incq %r9
    jmp Lrsp_l2
Lrsp_end2:
    movq %r9, %rax
    subq %r8, %rax
    movq %r8, (%rdx)
    movq %rax, 8(%rdx)
    ret
Lrsp_none:
    movq %r8, %rax
    subq %rdi, %rax
    movq %rdi, (%rsi)
    movq %rax, 8(%rsi)
    movq $0, (%rdx)
    movq $0, 8(%rdx)
    ret
Lrsp_empty:
    movq $0, (%rsi)
    movq $0, 8(%rsi)
    movq $0, (%rdx)
    movq $0, 8(%rdx)
    ret

.p2align 4
l_looks_like_jwt:
    testq %rdi, %rdi
    je Lljwt_no
    xorl %ecx, %ecx
    xorl %edx, %edx
Lljwt_l:
    movzbl (%rdi), %eax
    incq %rdi
    testl %eax, %eax
    je Lljwt_end
    cmpl $0x2e, %eax
    jne Lljwt_ch
    testq %rdx, %rdx
    je Lljwt_no
    incl %ecx
    xorl %edx, %edx
    jmp Lljwt_l
Lljwt_ch:
    incq %rdx
    jmp Lljwt_l
Lljwt_end:
    xorl %eax, %eax
    cmpl $2, %ecx
    jne Lljwt_ret
    testq %rdx, %rdx
    setne %al
Lljwt_ret:
    ret
Lljwt_no:
    xorl %eax, %eax
    ret

.p2align 4
l_valid_az_res:
    testq %rdi, %rdi
    je Lvar_no
    movzbl (%rdi), %eax
    testl %eax, %eax
    je Lvar_no
    cmpl $0x2d, %eax
    je Lvar_no
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq %rdi, %rbx
    xorl %r12d, %r12d
Lvar_l:
    movzbl (%rbx), %edi
    incq %rbx
    testl %edi, %edi
    je Lvar_end
    movl %edi, %r12d
    cmpl $0x2d, %edi
    je Lvar_l
    call pm_is_alnum
    testl %eax, %eax
    jne Lvar_l
    xorl %eax, %eax
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lvar_end:
    xorl %eax, %eax
    cmpl $0x2d, %r12d
    setne %al
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lvar_no:
    xorl %eax, %eax
    ret

.p2align 4
l_normalize_id:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    xorl %r14d, %r14d
    testq %rbx, %rbx
    je Lnid_def
    testq %r12, %r12
    je Lnid_def
    leaq -1(%rcx), %rax
    movl $64, %edx
    cmpq %rdx, %rax
    cmovaq %rdx, %rax
    cmpq %rax, %r12
    cmovaq %rax, %r12
Lnid_l:
    cmpq %r12, %r14
    jae Lnid_trim
    movzbl (%rbx, %r14), %r15d
    cmpl $0x5f, %r15d
    je Lnid_keep
    cmpl $0x2d, %r15d
    je Lnid_keep
    movl %r15d, %edi
    call pm_is_alnum
    testl %eax, %eax
    jne Lnid_keep
    movl $0x5f, %r15d
Lnid_keep:
    movb %r15b, (%r13, %r14)
    incq %r14
    jmp Lnid_l
Lnid_trim:
    testq %r14, %r14
    je Lnid_def
    leaq -1(%r14), %rax
    cmpb $0x5f, (%r13, %rax)
    jne Lnid_ok
    movq %rax, %r14
    jmp Lnid_trim
Lnid_def:
    movl $RS_CALL_DEF, %edi
    call pm_sp
    movq %r13, %rdi
    movq %rax, %rsi
    movl $4, %edx
    call memcpy@PLT
    movl $4, %r14d
Lnid_ok:
    movb $0, (%r13, %r14)
    movq %r14, %rax
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_rs_parse_json:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    testq %r12, %r12
    je Lrpj_null
    testq %r13, %r13
    je Lrpj_null
    leaq 0x10000(,%r13,8), %r14
    movl $0x40000, %eax
    cmpq %rax, %r14
    cmovbq %rax, %r14
    movl $0x1000000, %eax
    cmpq %rax, %r14
    cmovaq %rax, %r14
    cmpq %r14, (OFF_RS_ARENA + OFF_ARENA_CAP)(%rbx)
    jae Lrpj_try
Lrpj_reinit:
    leaq OFF_RS_ARENA(%rbx), %rdi
    call pm_arena_destroy
    leaq OFF_RS_ARENA(%rbx), %rdi
    movq %r14, %rsi
    call pm_arena_init
    testl %eax, %eax
    jne Lrpj_null
Lrpj_try:
    leaq OFF_RS_ARENA(%rbx), %rdi
    call pm_arena_reset
    leaq OFF_RS_ARENA(%rbx), %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    xorl %ecx, %ecx
    call pm_json_parse
    testq %rax, %rax
    je Lrpj_grow
    xorl %ecx, %ecx
    cmpl $5, OFF_JVAL_TYPE(%rax)
    cmovneq %rcx, %rax
    jmp Lrpj_ret
Lrpj_grow:
    movq (OFF_RS_ARENA + OFF_ARENA_CAP)(%rbx), %rcx
    movq (OFF_RS_ARENA + OFF_ARENA_OFFSET)(%rbx), %rdx
    cmpq $0x1000000, %rcx
    jae Lrpj_null
    leaq 8192(%rdx, %r13), %rax
    cmpq %rcx, %rax
    jb Lrpj_null
    leaq (,%rcx,4), %r14
    movl $0x1000000, %eax
    cmpq %rax, %r14
    cmovaq %rax, %r14
    jmp Lrpj_reinit
Lrpj_null:
    xorl %eax, %eax
Lrpj_ret:
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_rs_ensure_slot:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq %rdi, %rbx
    movq %rsi, %r12
    call pm_cl_slot_find_bidx
    testq %rax, %rax
    jne Lres_ret
    movq %rbx, %rdi
    movl OFF_RS_TCCNT(%rbx), %esi
    call pm_cl_slot_get
    testq %rax, %rax
    je Lres_ret
    movq %r12, OFF_RTC_OUTIDX(%rax)
Lres_ret:
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_rs_emit_text:
    testq %rsi, %rsi
    je Lret_r0
    testq %rdx, %rdx
    je Lret_r0
    movl $1, OFF_RS_SAW_TDELTA(%rdi)
    jmp pm_cl_emit_text
Lret_r0:
    ret

.p2align 4
l_rs_set_err_str:
    testq %rsi, %rsi
    je Lrse_r0
    testq %rdx, %rdx
    je Lrse_r0
    movl $1, OFF_RS_HASERR(%rdi)
    addq $OFF_RS_ERR, %rdi
    jmp pm_buf_set
Lrse_r0:
    ret

.p2align 4
l_rs_jgs_err:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $24, %rsp
    movq %rdi, %rbx
    movq %rsi, %rdi
    movl %edx, %esi
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    je Lrje_ret
    movq %rbx, %rdi
    movq 0(%rsp), %rsi
    movq 8(%rsp), %rdx
    call l_rs_set_err_str
    movl $1, %eax
Lrje_ret:
    addq $24, %rsp
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_rs_err_seq:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movq %rsi, %r12
    movl %edx, %r13d
    movl $RS_ERR_KEYS, %edi
    call pm_sp
    movq %rax, %r14
Lresq_l:
    movl %r13d, %eax
    andl $15, %eax
    shrl $4, %r13d
    movzwl (%r14, %rax, 2), %edx
    movq %rbx, %rdi
    movq %r12, %rsi
    testl %edx, %edx
    je Lresq_obj
    call l_rs_jgs_err
    jmp Lresq_c
Lresq_obj:
    call l_rs_try_err_obj
Lresq_c:
    testl %eax, %eax
    jne Lresq_r
    testl %r13d, %r13d
    jne Lresq_l
Lresq_r:
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_rs_extract_err_obj:
    testq %rsi, %rsi
    je Lreeo_no
    movl OFF_JVAL_TYPE(%rsi), %eax
    cmpl $5, %eax
    jne Lreeo_str
    pushq %rbp
    movq %rsp, %rbp
    movl $1, OFF_RS_HASERR(%rdi)
    movl $0x53, %edx
    call l_rs_err_seq
    movl $1, %eax
    popq %rbp
    ret
Lreeo_str:
    cmpl $3, %eax
    jne Lreeo_no
    pushq %rbp
    movq %rsp, %rbp
    movq (OFF_JVAL_STR + 8)(%rsi), %rdx
    movq OFF_JVAL_STR(%rsi), %rsi
    call l_rs_set_err_str
    movl $1, %eax
    popq %rbp
    ret
Lreeo_no:
    xorl %eax, %eax
    ret

.p2align 4
l_rs_try_err_obj:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %rdi
    movl $RS_K_ERROR, %esi
    call pm_jog
    movq %rbx, %rdi
    movq %rax, %rsi
    call l_rs_extract_err_obj
    addq $8, %rsp
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_rs_fill_fc_slot:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rsi, %rbx
    movl %ecx, %r12d
    movq %rdx, %rsi
    call l_rs_ensure_slot
    movq %rax, %r13
    testq %r13, %r13
    je Lrffs_ret
    movq %rbx, %rdi
    movl $RS_K_CALL_ID, %esi
    leaq OFF_RTC_ID(%r13), %rdx
    movl $3, %ecx
    call pm_jgs_to_buf
    testl %eax, %eax
    jne Lrffs_name
    movq %rbx, %rdi
    movl $RS_K_ID, %esi
    leaq OFF_RTC_ID(%r13), %rdx
    movl $2, %ecx
    call pm_jgs_to_buf
Lrffs_name:
    movq %rbx, %rdi
    movl $RS_K_NAME, %esi
    leaq OFF_RTC_NAME(%r13), %rdx
    movl $3, %ecx
    call pm_jgs_to_buf
    movq %rbx, %rdi
    movl $RS_K_ARGS, %esi
    leaq OFF_RTC_ARGS(%r13), %rdx
    movl $3, %ecx
    call pm_jgs_to_buf
    testl %r12d, %r12d
    je Lrffs_ret
    movl $1, OFF_RTC_DONE(%r13)
Lrffs_ret:
    movq %r13, %rax
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_rs_parse_resp_usage:
    testq %rsi, %rsi
    je Lrpru_r0
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    subq $48, %rsp
    movq %rdi, %rbx
    movq %rsi, %rdi
    movl $RS_K_USAGE, %esi
    call pm_jog
    movq %rax, %r12
    testq %r12, %r12
    je Lrpru_done
    movq %r12, %rdi
    movl $RS_RESP_USG_KEYS, %esi
    movq %rsp, %rdx
    call pm_jgn_u64_tbl
    movq $0, 24(%rsp)
    movq $0, 32(%rsp)
    movq %r12, %rdi
    movl $RS_K_IN_DET, %esi
    call pm_jog
    testq %rax, %rax
    je Lrpru_store
    movq %rax, %rdi
    movl $RS_RESP_DET_KEYS, %esi
    leaq 24(%rsp), %rdx
    call pm_jgn_u64_tbl
Lrpru_store:
    movq 0(%rsp), %rax
    movq 8(%rsp), %rcx
    movq 16(%rsp), %rdx
    movq 24(%rsp), %r8
    movq 32(%rsp), %r9
    leaq (%r8, %r9), %r10
    movq %rax, %r11
    subq %r10, %r11
    xorl %esi, %esi
    cmpq %r10, %rax
    cmovaq %r11, %rsi
    movq %rsi, (OFF_RS_USAGE + OFF_USG_IN)(%rbx)
    movq %rcx, (OFF_RS_USAGE + OFF_USG_OUT)(%rbx)
    movq %r8, (OFF_RS_USAGE + OFF_USG_CR)(%rbx)
    movq %r9, (OFF_RS_USAGE + OFF_USG_CW)(%rbx)
    movq %rdx, (OFF_RS_USAGE + OFF_USG_TOT)(%rbx)
Lrpru_done:
    addq $48, %rsp
    popq %r12
    popq %rbx
    popq %rbp
Lrpru_r0:
    ret

.p2align 4
l_rs_finalize_resp_obj:
    testq %rsi, %rsi
    je Lrfro_r0
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $16, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movl $1, OFF_RS_SAW_TERM(%rbx)
    call l_rs_parse_resp_usage
    movq %r12, %rdi
    movl $RS_K_STATUS, %esi
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    je Lrfro_done
    movq 0(%rsp), %rdi
    movq 8(%rsp), %rsi
    movl $RS_STATUS_TBL, %edx
    call pm_str_table_match
    testl %eax, %eax
    je Lrfro_stop0
    cmpl $1, %eax
    je Lrfro_incomp
    cmpl $2, %eax
    jl Lrfro_done
    movl $3, OFF_RS_STOP(%rbx)
    movq %rbx, %rdi
    movq %r12, %rsi
    call l_rs_try_err_obj
    testl %eax, %eax
    jne Lrfro_done
    movq %rbx, %rdi
    movl $RS_ERR_FAIL, %esi
    call pm_cl_set_err_id
    jmp Lrfro_done
Lrfro_incomp:
    movq %r12, %rdi
    movl $RS_K_INCOMP_D, %esi
    call pm_jog
    testq %rax, %rax
    je Lrfro_inc_err0
    movq %rax, %rdi
    movl $RS_K_REASON, %esi
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    je Lrfro_inc_err0
    movq 0(%rsp), %r13
    movq 8(%rsp), %r14
    movq %r13, %rdi
    movq %r14, %rsi
    movl $RS_ST_MAX_OUT, %edx
    call pm_seq
    testl %eax, %eax
    je Lrfro_inc_err_r
    movl $2, OFF_RS_STOP(%rbx)
    jmp Lrfro_done
Lrfro_inc_err_r:
    movl $3, OFF_RS_STOP(%rbx)
    movq %rbx, %rdi
    movl $RS_ERR_INCOMP_P, %esi
    call pm_cl_set_err_id
    leaq OFF_RS_ERR(%rbx), %rdi
    movq %r13, %rsi
    movq %r14, %rdx
    call pm_buf_append
    jmp Lrfro_done
Lrfro_inc_err0:
    movl $3, OFF_RS_STOP(%rbx)
    movq %rbx, %rdi
    movl $RS_ERR_INCOMP, %esi
    call pm_cl_set_err_id
    jmp Lrfro_done
Lrfro_stop0:
    movl $0, OFF_RS_STOP(%rbx)
Lrfro_done:
    addq $16, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
Lrfro_r0:
    ret

.p2align 4
l_rs_emit_msg_content:
    testq %rsi, %rsi
    je Lremc_r0
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $40, %rsp
    movq %rdi, %rbx
    movq %rsi, %rdi
    movl $RS_K_CONTENT, %esi
    call pm_jog
    testq %rax, %rax
    je Lremc_done
    cmpl $4, OFF_JVAL_TYPE(%rax)
    jne Lremc_done
    movq OFF_JVAL_ARR_ITEMS(%rax), %r12
    movq OFF_JVAL_ARR_COUNT(%rax), %r13
    xorl %r14d, %r14d
Lremc_loop:
    cmpq %r13, %r14
    jae Lremc_done
    movq (%r12, %r14, 8), %r15
    testq %r15, %r15
    je Lremc_nx
    movq %r15, %rdi
    movl $RS_K_TYPE, %esi
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    je Lremc_nx
    movq 0(%rsp), %rdi
    movq 8(%rsp), %rsi
    movq %rdi, 16(%rsp)
    movq %rsi, 24(%rsp)
    movl $RS_T_OUT_TXT, %edx
    call pm_seq
    movl $RS_K_TEXT, %esi
    testl %eax, %eax
    jne Lremc_get
    movq 16(%rsp), %rdi
    movq 24(%rsp), %rsi
    movl $RS_K_REFUSAL, %edx
    call pm_seq
    testl %eax, %eax
    je Lremc_nx
    movl $RS_K_REFUSAL, %esi
Lremc_get:
    movq %r15, %rdi
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    je Lremc_nx
    movq %rbx, %rdi
    movq 0(%rsp), %rsi
    movq 8(%rsp), %rdx
    call l_rs_emit_text
Lremc_nx:
    incq %r14
    jmp Lremc_loop
Lremc_done:
    addq $40, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
Lremc_r0:
    ret

.p2align 4
l_rs_slot_by_key:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %rdi
    movl %edx, %esi
    call pm_jgn_i64
    movq %rbx, %rdi
    movq %rax, %rsi
    call l_rs_ensure_slot
    addq $8, %rsp
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_handle_resp_sse:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $40, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %rdi
    movq %rcx, %rsi
    movl $RS_RESP_EV_TBL, %edx
    call pm_str_table_match
    testl %eax, %eax
    js Lhrs_done
    movl %eax, %r13d
    cmpl $2, %r13d
    jae Lhrs_c2
    movq %r12, %rdi
    movl $RS_K_DELTA, %esi
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    je Lhrs_done
    movq %rbx, %rdi
    movq 0(%rsp), %rsi
    movq 8(%rsp), %rdx
    call l_rs_emit_text
    jmp Lhrs_done
Lhrs_c2:
    cmpl $4, %r13d
    jae Lhrs_c4
    movq %rbx, %rdi
    movq %r12, %rsi
    movl $RS_K_OUTIDX, %edx
    call l_rs_slot_by_key
    testq %rax, %rax
    je Lhrs_done
    leaq OFF_RTC_ARGS(%rax), %rdx
    movl $RS_K_DELTA, %esi
    xorl %ecx, %ecx
    cmpl $3, %r13d
    jne Lhrs_fc_go
    movl $RS_K_ARGS, %esi
    movl $3, %ecx
Lhrs_fc_go:
    movq %r12, %rdi
    call pm_jgs_to_buf
    jmp Lhrs_done
Lhrs_c4:
    cmpl $6, %r13d
    jae Lhrs_c6
    movq %r12, %rdi
    movl $RS_K_ITEM, %esi
    call pm_jog
    movq %rax, %r14
    testq %r14, %r14
    je Lhrs_done
    movq %r14, %rdi
    movl $RS_K_TYPE, %esi
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    je Lhrs_done
    movq 0(%rsp), %r15
    movq 8(%rsp), %rsi
    movq %rsi, 16(%rsp)
    movq %r15, %rdi
    movl $RS_T_FC, %edx
    call pm_seq
    testl %eax, %eax
    je Lhrs_id_msg
    movq %r12, %rdi
    movl $RS_K_OUTIDX, %esi
    call pm_jgn_i64
    movq %rbx, %rdi
    movq %r14, %rsi
    movq %rax, %rdx
    leal -4(%r13), %ecx
    call l_rs_fill_fc_slot
    jmp Lhrs_done
Lhrs_id_msg:
    cmpl $5, %r13d
    jne Lhrs_done
    movq %r15, %rdi
    movq 16(%rsp), %rsi
    movl $RS_T_MSG, %edx
    call pm_seq
    testl %eax, %eax
    je Lhrs_done
    cmpl $0, OFF_RS_SAW_TDELTA(%rbx)
    jne Lhrs_done
    movq %rbx, %rdi
    movq %r14, %rsi
    call l_rs_emit_msg_content
    jmp Lhrs_done
Lhrs_c6:
    cmpl $9, %r13d
    jae Lhrs_c9
    movq %r12, %rdi
    movl $RS_K_RESP, %esi
    call pm_jog
    movq %rbx, %rdi
    movq %rax, %rsi
    call l_rs_finalize_resp_obj
    jmp Lhrs_done
Lhrs_c9:
    movl $1, OFF_RS_HASERR(%rbx)
    cmpl $10, %r13d
    je Lhrs_err
    movl $1, OFF_RS_SAW_TERM(%rbx)
    movq %r12, %rdi
    movl $RS_K_RESP, %esi
    call pm_jog
    testq %rax, %rax
    je Lhrs_f_def
    movq %rbx, %rdi
    movq %rax, %rsi
    call l_rs_try_err_obj
    testl %eax, %eax
    jne Lhrs_done
Lhrs_f_def:
    movq %rbx, %rdi
    movl $RS_ERR_FAIL, %esi
    call pm_cl_set_err_id
    jmp Lhrs_done
Lhrs_err:
    movq %rbx, %rdi
    movq %r12, %rsi
    movl $0x523, %edx
    call l_rs_err_seq
Lhrs_done:
    addq $40, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_rs_parse_pm_usage:
    testq %rsi, %rsi
    je Lrppu_r0
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %rdi
    movl $RS_K_USAGE, %esi
    call pm_jog
    testq %rax, %rax
    je Lrppu_done
    movq %rax, %rdi
    movl $RS_PM_USG_KEYS, %esi
    leaq OFF_RS_USAGE(%rbx), %rdx
    call pm_jgn_u64_tbl
Lrppu_done:
    addq $8, %rsp
    popq %rbx
    popq %rbp
Lrppu_r0:
    ret

.p2align 4
l_handle_pm_sse:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $24, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %rdi
    movq %rcx, %rsi
    movl $RS_PM_EV_TBL, %edx
    call pm_str_table_match
    testl %eax, %eax
    js Lhps_done
    movl %eax, %r13d
    cmpl $2, %r13d
    jae Lhps_c2
    testl %r13d, %r13d
    je Lhps_td
    cmpl $0, OFF_RS_SAW_TDELTA(%rbx)
    jne Lhps_done
Lhps_td:
    movl $RS_K_DELTA, %esi
    movl $RS_K_CONTENT, %eax
    testl %r13d, %r13d
    cmovnel %eax, %esi
    movq %r12, %rdi
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    je Lhps_done
    movq %rbx, %rdi
    movq 0(%rsp), %rsi
    movq 8(%rsp), %rdx
    call l_rs_emit_text
    jmp Lhps_done
Lhps_c2:
    cmpl $5, %r13d
    jae Lhps_c5
    movq %rbx, %rdi
    movq %r12, %rsi
    movl $RS_PM_K_CIDX, %edx
    call l_rs_slot_by_key
    movq %rax, %r14
    testq %r14, %r14
    je Lhps_done
    cmpl $3, %r13d
    je Lhps_tcd
    ja Lhps_tce
    movq %r12, %rdi
    movl $RS_K_ID, %esi
    leaq OFF_RTC_ID(%r14), %rdx
    movl $2, %ecx
    call pm_jgs_to_buf
    movq %r12, %rdi
    movl $RS_PM_K_TNAME, %esi
    leaq OFF_RTC_NAME(%r14), %rdx
    movl $2, %ecx
    call pm_jgs_to_buf
    leaq OFF_RTC_ARGS(%r14), %rdi
    call pm_buf_clear
    jmp Lhps_done
Lhps_tcd:
    movq %r12, %rdi
    movl $RS_K_DELTA, %esi
    leaq OFF_RTC_ARGS(%r14), %rdx
    xorl %ecx, %ecx
    call pm_jgs_to_buf
    jmp Lhps_done
Lhps_tce:
    movl $1, OFF_RTC_DONE(%r14)
    movq %r12, %rdi
    movl $RS_PM_K_TCALL, %esi
    call pm_jog
    movq %rax, %r15
    testq %r15, %r15
    je Lhps_done
    movq %r15, %rdi
    movl $RS_K_ID, %esi
    leaq OFF_RTC_ID(%r14), %rdx
    movl $3, %ecx
    call pm_jgs_to_buf
    movq %r15, %rdi
    movl $RS_K_NAME, %esi
    leaq OFF_RTC_NAME(%r14), %rdx
    movl $3, %ecx
    call pm_jgs_to_buf
    movq %r15, %rdi
    movl $RS_K_ARGS, %esi
    call pm_jog
    testq %rax, %rax
    je Lhps_done
    movq %rax, %r15
    leaq OFF_RTC_ARGS(%r14), %rdi
    call pm_buf_clear
    movq %r15, %rdi
    leaq OFF_RTC_ARGS(%r14), %rsi
    call pm_json_stringify
    jmp Lhps_done
Lhps_c5:
    movl $1, OFF_RS_SAW_TERM(%rbx)
    movq %rbx, %rdi
    movq %r12, %rsi
    call l_rs_parse_pm_usage
    cmpl $6, %r13d
    je Lhps_err
    movq %r12, %rdi
    movl $RS_K_REASON, %esi
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    je Lhps_done
    movq 0(%rsp), %rdi
    movq 8(%rsp), %rsi
    movl $RS_PM_REASON_TBL, %edx
    call pm_str_table_match
    leal 1(%rax), %ecx
    xorl %edx, %edx
    testl %eax, %eax
    cmovsl %edx, %ecx
    movl %ecx, OFF_RS_STOP(%rbx)
    jmp Lhps_done
Lhps_err:
    movl $1, OFF_RS_HASERR(%rbx)
    movq %rbx, %rdi
    movq %r12, %rsi
    movl $0x321, %edx
    call l_rs_err_seq
    testl %eax, %eax
    jne Lhps_done
    movq %rbx, %rdi
    movl $RS_ERR_FAIL, %esi
    call pm_cl_set_err_id
Lhps_done:
    addq $24, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_resp_handle_sse:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $24, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq OFF_SSEV_DATA(%r12), %r13
    movq OFF_SSEV_LEN(%r12), %r14
    testq %r13, %r13
    je Lrhs_done
    testq %r14, %r14
    je Lrhs_done
    incl OFF_RS_SSECNT(%rbx)
    movq %r13, %rdi
    movq %r14, %rsi
    movl $RS_DONE, %edx
    call pm_seq
    testl %eax, %eax
    jne Lrhs_done
    movq %rbx, %rdi
    movq %r13, %rsi
    movq %r14, %rdx
    call l_rs_parse_json
    testq %rax, %rax
    je Lrhs_bad
    movq %rax, %r15
    movq %r15, %rdi
    movl $RS_K_TYPE, %esi
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    jne Lrhs_ev_ok
    movq OFF_SSEV_EVENT(%r12), %r13
    testq %r13, %r13
    je Lrhs_done
    movq %r13, %rdi
    call strlen@PLT
    movq %r13, %rdx
    movq %rax, %rcx
    jmp Lrhs_disp
Lrhs_ev_ok:
    movq 0(%rsp), %rdx
    movq 8(%rsp), %rcx
Lrhs_disp:
    movq %rbx, %rdi
    movq %r15, %rsi
    cmpl $RESP_MODE_RADIUS, OFF_RS_MODE(%rbx)
    je Lrhs_disp_pm
    call l_handle_resp_sse
    jmp Lrhs_done
Lrhs_disp_pm:
    call l_handle_pm_sse
    jmp Lrhs_done
Lrhs_bad:
    movq %rbx, %rdi
    movl $RS_ERR_BAD_JSON, %esi
    call pm_cl_set_err_id
Lrhs_done:
    addq $24, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_resp_parse_non_sse:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $40, %rsp
    movq %rdi, %rbx
    movq (OFF_RS_RAW + OFF_BUF_DATA)(%rbx), %rsi
    movq (OFF_RS_RAW + OFF_BUF_LEN)(%rbx), %rdx
    call l_rs_parse_json
    testq %rax, %rax
    je Lrpns_done
    movq %rax, %r12
    movq %rbx, %rdi
    movq %r12, %rsi
    movl $0x42, %edx
    call l_rs_err_seq
    testl %eax, %eax
    jne Lrpns_done
    cmpl $RESP_MODE_RADIUS, OFF_RS_MODE(%rbx)
    je Lrpns_done
    movq %r12, %rdi
    movl $RS_K_OUTPUT, %esi
    call pm_jog
    testq %rax, %rax
    je Lrpns_chk_st
    cmpl $4, OFF_JVAL_TYPE(%rax)
    jne Lrpns_chk_st
    movq OFF_JVAL_ARR_ITEMS(%rax), %r13
    movq OFF_JVAL_ARR_COUNT(%rax), %r14
    xorl %r15d, %r15d
Lrpns_loop:
    cmpq %r14, %r15
    jae Lrpns_fin
    movq (%r13, %r15, 8), %rdi
    testq %rdi, %rdi
    je Lrpns_nx
    movq %rdi, 16(%rsp)
    movl $RS_K_TYPE, %esi
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    je Lrpns_nx
    movq 0(%rsp), %rdi
    movq 8(%rsp), %rsi
    movq %rdi, 24(%rsp)
    movq %rsi, 32(%rsp)
    movl $RS_T_MSG, %edx
    call pm_seq
    testl %eax, %eax
    je Lrpns_fc
    movq %rbx, %rdi
    movq 16(%rsp), %rsi
    call l_rs_emit_msg_content
    jmp Lrpns_nx
Lrpns_fc:
    movq 24(%rsp), %rdi
    movq 32(%rsp), %rsi
    movl $RS_T_FC, %edx
    call pm_seq
    testl %eax, %eax
    je Lrpns_nx
    movq %rbx, %rdi
    movq 16(%rsp), %rsi
    movq %r15, %rdx
    movl $1, %ecx
    call l_rs_fill_fc_slot
Lrpns_nx:
    incq %r15
    jmp Lrpns_loop
Lrpns_chk_st:
    movq %r12, %rdi
    movl $RS_K_STATUS, %esi
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    je Lrpns_done
Lrpns_fin:
    movq %rbx, %rdi
    movq %r12, %rsi
    call l_rs_finalize_resp_obj
Lrpns_done:
    addq $40, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_resp_parse_http_err:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $8, %rsp
    movq %rdi, %rbx
    cmpq $0, (OFF_RS_ERR + OFF_BUF_LEN)(%rbx)
    jne Lrphe_done
    movq (OFF_RS_RAW + OFF_BUF_DATA)(%rbx), %rsi
    movq (OFF_RS_RAW + OFF_BUF_LEN)(%rbx), %rdx
    call l_rs_parse_json
    testq %rax, %rax
    je Lrphe_done
    movq %rbx, %rdi
    movq %rax, %rsi
    movl $0x432, %edx
    call l_rs_err_seq
Lrphe_done:
    addq $8, %rsp
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_resp_on_bytes:
    leaq l_resp_handle_sse(%rip), %rcx
    jmp pm_cl_sse_on_bytes

.p2align 4
l_rappend_valid_args_str:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $40, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rsp, %rdi
    movl $128, %esi
    call pm_buf_init
    movq %rsp, %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    call pm_append_raw_json
    movq %rbx, %rdi
    movq OFF_BUF_DATA(%rsp), %rsi
    movq OFF_BUF_LEN(%rsp), %rdx
    call pm_buf_append_json_str
    movq %rsp, %rdi
    call pm_buf_free
    addq $40, %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_norm_pipe_id:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $40, %rsp
    movq %rsi, %rbx
    movq %rsp, %rsi
    leaq 16(%rsp), %rdx
    call l_rsplit_pipe
    movq 0(%rsp), %rdi
    movq 8(%rsp), %rsi
    movq %rbx, %rdx
    movl $80, %ecx
    call l_normalize_id
    addq $40, %rsp
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_build_resp_body:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $264, %rsp
    movq %rdi, %rbx
    movl %esi, %r12d
    movq %rdx, %r13
    movq %rcx, %r14
    movq %r8, 0(%rsp)
    movq %r9, 8(%rsp)
    movq %rbx, %rdi
    movl $RS_J_MODEL, %esi
    movq %r9, %rdx
    call pm_bkv
    movq %rbx, %rdi
    movl $RS_J_STORE_F, %esi
    call pm_bcs
    cmpl $RESP_MODE_CODEX, %r12d
    jne Lbrb_maxtok
    leaq 64(%rsp), %rdi
    movl $128, %esi
    call pm_buf_init
    movq 0(%rsp), %rcx
    movl $1, %eax
    cmpq %rax, %rcx
    cmovaq %rax, %rcx
    leaq 64(%rsp), %rdi
    movq %r13, %rsi
    movq %r14, %rdx
    call pm_collect_sys
    movq (64 + OFF_BUF_DATA)(%rsp), %rdx
    movq (64 + OFF_BUF_LEN)(%rsp), %rcx
    testq %rcx, %rcx
    jne Lbrb_csys_out
    movl $RS_DEF_SYS, %edi
    call pm_sp
    movq %rax, %r15
    movq %r15, %rdi
    call strlen@PLT
    movq %r15, %rdx
    movq %rax, %rcx
Lbrb_csys_out:
    movq %rbx, %rdi
    movl $RS_J_INSTR, %esi
    call pm_bkvn
    leaq 64(%rsp), %rdi
    call pm_buf_free
    movq %rbx, %rdi
    movl $RS_J_CODEX_EXT, %esi
    call pm_bcs
    jmp Lbrb_tools
Lbrb_maxtok:
    cmpl $0, 24(%rbp)
    jne Lbrb_tools
    movl 16(%rbp), %r15d
    testl %r15d, %r15d
    je Lbrb_tools
    movl $16, %eax
    cmpl %eax, %r15d
    cmovbl %eax, %r15d
    movq %rbx, %rdi
    movl $RS_J_MAXOUT, %esi
    call pm_bcs
    movq %rbx, %rdi
    movl %r15d, %esi
    call pm_buf_append_u64
Lbrb_tools:
    movq %rbx, %rdi
    movq %r13, %rsi
    movl $TOOL_FMT_OAI, %edx
    movl $TOOL_FMT_CODEX, %eax
    cmpl $RESP_MODE_CODEX, %r12d
    cmovel %eax, %edx
    call pm_emit_tools_json
    movq %rbx, %rdi
    movl $RS_J_INPUT, %esi
    call pm_bcs
    movq $-1, %rax
    cmpq $0, 32(%rbp)
    je Lbrb_sys_in
    movq %r14, %rdi
    movq 0(%rsp), %rsi
    movl $1, %edx
    call pm_find_last_role
Lbrb_sys_in:
    movq %rax, 16(%rsp)
    movq $0, 24(%rsp)
    cmpl $RESP_MODE_CODEX, %r12d
    je Lbrb_mloop0
    cmpq $0, 0(%rsp)
    je Lbrb_cfg_sys
    cmpl $0, OFF_MSG_ROLE(%r14)
    jne Lbrb_cfg_sys
    cmpq $0, OFF_MSG_TEXT_LEN(%r14)
    jne Lbrb_mloop0
Lbrb_cfg_sys:
    testq %r13, %r13
    je Lbrb_mloop0
    movq OFF_PCFG_SYS(%r13), %r15
    testq %r15, %r15
    je Lbrb_mloop0
    cmpb $0, (%r15)
    je Lbrb_mloop0
    movq %rbx, %rdi
    leaq 24(%rsp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $RS_J_RSYS, %esi
    movq %r15, %rdx
    call pm_bkv
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
Lbrb_mloop0:
    xorl %r15d, %r15d
Lbrb_mloop:
    cmpq 0(%rsp), %r15
    jae Lbrb_end
    imulq $SZ_PM_MSG, %r15, %rax
    addq %r14, %rax
    movq %rax, 32(%rsp)
    movl OFF_MSG_ROLE(%rax), %ecx
    testl %ecx, %ecx
    je Lbrb_m_sys
    cmpl $1, %ecx
    je Lbrb_m_user
    cmpl $2, %ecx
    je Lbrb_m_asst
    cmpl $3, %ecx
    je Lbrb_m_tr
    jmp Lbrb_mnext
Lbrb_m_sys:
    cmpl $RESP_MODE_CODEX, %r12d
    jne Lbrb_m_sys_go
    testq %r15, %r15
    je Lbrb_mnext
Lbrb_m_sys_go:
    cmpq $0, OFF_MSG_TEXT_LEN(%rax)
    je Lbrb_mnext
    movq %rbx, %rdi
    leaq 24(%rsp), %rsi
    call pm_comma
    movq 32(%rsp), %rax
    movq %rbx, %rdi
    movl $RS_J_RSYS, %esi
    movq OFF_MSG_TEXT(%rax), %rdx
    movq OFF_MSG_TEXT_LEN(%rax), %rcx
    call pm_bkvn
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    jmp Lbrb_mnext
Lbrb_m_user:
    movq %rbx, %rdi
    leaq 24(%rsp), %rsi
    call pm_comma
    movq 32(%rsp), %rax
    movq %rbx, %rdi
    movl $RS_J_RUSER0, %esi
    movq OFF_MSG_TEXT(%rax), %rdx
    movq OFF_MSG_TEXT_LEN(%rax), %rcx
    call pm_bkvn
    cmpq 16(%rsp), %r15
    jne Lbrb_m_user_noimg
    movq 32(%rbp), %rax
    testq %rax, %rax
    je Lbrb_m_user_noimg
    movl $RS_PNG, %edx
    movl $RS_JPEG, %ecx
    cmpl $0, 40(%rbp)
    cmovnel %ecx, %edx
    movq %rdx, 96(%rsp)
    movq OFF_BUF_DATA(%rax), %rcx
    movq OFF_BUF_LEN(%rax), %rdx
    movq %rcx, 104(%rsp)
    movq %rdx, 112(%rsp)
    movq %rbx, %rdi
    movl $RS_SCR_RUSER_IMG, %esi
    leaq 96(%rsp), %rdx
    call pm_jemit
    jmp Lbrb_mnext
Lbrb_m_user_noimg:
    movq %rbx, %rdi
    movl $RS_J_RUSER_END, %esi
    call pm_bcs
    jmp Lbrb_mnext
Lbrb_m_asst:
    cmpq $0, OFF_MSG_TEXT(%rax)
    je Lbrb_m_atc
    cmpq $0, OFF_MSG_TEXT_LEN(%rax)
    je Lbrb_m_atc
    movq %rbx, %rdi
    leaq 24(%rsp), %rsi
    call pm_comma
    movq 32(%rsp), %rax
    movq %rbx, %rdi
    movl $RS_SCR_RASST, %esi
    leaq OFF_MSG_TEXT(%rax), %rdx
    call pm_jemit
Lbrb_m_atc:
    movq 32(%rsp), %rax
    movq OFF_MSG_TC_CNT(%rax), %rcx
    testq %rcx, %rcx
    je Lbrb_mnext
    movq %rcx, 40(%rsp)
    movq $0, 48(%rsp)
Lbrb_tcl:
    movq 48(%rsp), %rax
    cmpq 40(%rsp), %rax
    jae Lbrb_mnext
    movq %rbx, %rdi
    leaq 24(%rsp), %rsi
    call pm_comma
    movq 32(%rsp), %rax
    movq OFF_MSG_TCS(%rax), %rcx
    movq 48(%rsp), %rdx
    shlq $5, %rdx
    addq %rdx, %rcx
    movq %rcx, 56(%rsp)
    movq OFF_TC_ID(%rcx), %rdi
    leaq 144(%rsp), %rsi
    call l_norm_pipe_id
    leaq 144(%rsp), %rcx
    movq %rcx, 96(%rsp)
    movq %rax, 104(%rsp)
    movq 56(%rsp), %rcx
    movq OFF_TC_NAME(%rcx), %rdx
    movq %rdx, 112(%rsp)
    movq %rbx, %rdi
    movl $RS_SCR_RFC, %esi
    leaq 96(%rsp), %rdx
    call pm_jemit
    movq 56(%rsp), %rcx
    movq %rbx, %rdi
    movq OFF_TC_ARGS(%rcx), %rsi
    movq OFF_TC_ARGS_LEN(%rcx), %rdx
    call l_rappend_valid_args_str
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    incq 48(%rsp)
    jmp Lbrb_tcl
Lbrb_m_tr:
    movq %rbx, %rdi
    leaq 24(%rsp), %rsi
    call pm_comma
    movq 32(%rsp), %rax
    movq OFF_MSG_TCID(%rax), %rdi
    leaq 144(%rsp), %rsi
    call l_norm_pipe_id
    leaq 144(%rsp), %rcx
    movq %rcx, 96(%rsp)
    movq %rax, 104(%rsp)
    movq 32(%rsp), %rax
    movq OFF_MSG_TEXT(%rax), %rdx
    movq OFF_MSG_TEXT_LEN(%rax), %rcx
    testq %rdx, %rdx
    je Lbrb_tr_def
    testq %rcx, %rcx
    jne Lbrb_tr_ok
Lbrb_tr_def:
    movl $RS_NO_TOUT, %edi
    call pm_sp
    movq %rax, 112(%rsp)
    movq %rax, %rdi
    call strlen@PLT
    movq 112(%rsp), %rdx
    movq %rax, %rcx
Lbrb_tr_ok:
    movq %rdx, 112(%rsp)
    movq %rcx, 120(%rsp)
    movq %rbx, %rdi
    movl $RS_SCR_RFCOUT, %esi
    leaq 96(%rsp), %rdx
    call pm_jemit
Lbrb_mnext:
    incq %r15
    jmp Lbrb_mloop
Lbrb_end:
    movq %rbx, %rdi
    movl $RS_J_ARR_END, %esi
    call pm_bcs
    addq $264, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_build_pm_body:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $184, %rsp
    movq %rdi, %rbx
    movq %rdx, %r12
    movq %rcx, %r13
    movq %r8, %r14
    movq %r9, 0(%rsp)
    movq %rbx, %rdi
    movl $RS_J_MODEL, %esi
    movq %r9, %rdx
    call pm_bkv
    movq %rbx, %rdi
    movl $RS_PM_J_CTX0, %esi
    call pm_bcs
    movq $0, 16(%rsp)
    leaq 64(%rsp), %rdi
    movl $128, %esi
    call pm_buf_init
    leaq 64(%rsp), %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    movq %r14, %rcx
    call pm_collect_sys
    xorl %r15d, %r15d
    testq %r12, %r12
    je Lbpm_sys_emit_chk
    movq OFF_PCFG_TOOLS(%r12), %rax
    testq %rax, %rax
    je Lbpm_sys_emit_chk
    movq OFF_TREG_COUNT(%rax), %r15
Lbpm_sys_emit_chk:
    movq (64 + OFF_BUF_LEN)(%rsp), %rax
    orq %r15, %rax
    je Lbpm_sys_free
    movq %rbx, %rdi
    leaq 16(%rsp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $RS_PM_J_SYS0, %esi
    movq (64 + OFF_BUF_DATA)(%rsp), %rdx
    movq (64 + OFF_BUF_LEN)(%rsp), %rcx
    call pm_bkvn
    testq %r15, %r15
    je Lbpm_sys_ts
    movq %rbx, %rdi
    movq %r12, %rsi
    movl $TOOL_FMT_RADIUS, %edx
    call pm_emit_tools_json
Lbpm_sys_ts:
    movq %rbx, %rdi
    movl $RS_PM_J_TS, %esi
    call pm_bcs
    movq %rbx, %rdi
    movl $0x30, %esi
    call pm_buf_append_char
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
Lbpm_sys_free:
    leaq 64(%rsp), %rdi
    call pm_buf_free
    movq $-1, %rax
    cmpq $0, 32(%rbp)
    je Lbpm_lu_done
    movq %r13, %rdi
    movq %r14, %rsi
    movl $1, %edx
    call pm_find_last_role
Lbpm_lu_done:
    movq %rax, 8(%rsp)
    xorl %r15d, %r15d
Lbpm_mloop:
    cmpq %r14, %r15
    jae Lbpm_end
    imulq $SZ_PM_MSG, %r15, %rax
    addq %r13, %rax
    movq %rax, 32(%rsp)
    movl OFF_MSG_ROLE(%rax), %ecx
    cmpl $1, %ecx
    je Lbpm_m_user
    cmpl $2, %ecx
    je Lbpm_m_asst
    cmpl $3, %ecx
    je Lbpm_m_tr
    jmp Lbpm_mnext
Lbpm_m_user:
    movq %rbx, %rdi
    leaq 16(%rsp), %rsi
    call pm_comma
    cmpq 8(%rsp), %r15
    jne Lbpm_u_plain
    movq 32(%rbp), %rcx
    testq %rcx, %rcx
    je Lbpm_u_plain
    movq 32(%rsp), %rax
    movq OFF_MSG_TEXT(%rax), %rdx
    movq OFF_MSG_TEXT_LEN(%rax), %rsi
    movq %rdx, 96(%rsp)
    movq %rsi, 104(%rsp)
    movq OFF_BUF_DATA(%rcx), %rdx
    movq OFF_BUF_LEN(%rcx), %rsi
    movq %rdx, 112(%rsp)
    movq %rsi, 120(%rsp)
    movl $RS_PNG, %edx
    movl $RS_JPEG, %eax
    cmpl $0, 40(%rbp)
    cmovnel %eax, %edx
    movq %rdx, 128(%rsp)
    movq %rbx, %rdi
    movl $RS_SCR_PM_USRI, %esi
    leaq 96(%rsp), %rdx
    call pm_jemit
    jmp Lbpm_u_ts
Lbpm_u_plain:
    movq 32(%rsp), %rax
    movq %rbx, %rdi
    movl $RS_PM_J_USR0, %esi
    movq OFF_MSG_TEXT(%rax), %rdx
    movq OFF_MSG_TEXT_LEN(%rax), %rcx
    call pm_bkvn
Lbpm_u_ts:
    movq %rbx, %rdi
    movl $RS_PM_J_TS, %esi
    call pm_bcs
    movq 32(%rsp), %rax
    movq %rbx, %rdi
    movq OFF_MSG_TS(%rax), %rsi
    call pm_buf_append_u64
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    jmp Lbpm_mnext
Lbpm_m_asst:
    movq %rbx, %rdi
    leaq 16(%rsp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $RS_PM_J_AST0, %esi
    call pm_bcs
    movq $0, 24(%rsp)
    movq 32(%rsp), %rax
    cmpq $0, OFF_MSG_TEXT(%rax)
    je Lbpm_a_tcs
    cmpq $0, OFF_MSG_TEXT_LEN(%rax)
    je Lbpm_a_tcs
    movq %rbx, %rdi
    leaq 24(%rsp), %rsi
    call pm_comma
    movq 32(%rsp), %rax
    movq %rbx, %rdi
    movl $RS_PM_J_BTXT, %esi
    movq OFF_MSG_TEXT(%rax), %rdx
    movq OFF_MSG_TEXT_LEN(%rax), %rcx
    call pm_bkvn
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
Lbpm_a_tcs:
    movq 32(%rsp), %rax
    movq OFF_MSG_TC_CNT(%rax), %rcx
    movq %rcx, 40(%rsp)
    movq $0, 48(%rsp)
Lbpm_a_tcl:
    movq 48(%rsp), %rax
    cmpq 40(%rsp), %rax
    jae Lbpm_a_tail
    movq %rbx, %rdi
    leaq 24(%rsp), %rsi
    call pm_comma
    movq 32(%rsp), %rax
    movq OFF_MSG_TCS(%rax), %rcx
    movq 48(%rsp), %rdx
    shlq $5, %rdx
    addq %rdx, %rcx
    movq %rcx, 56(%rsp)
    movq %rbx, %rdi
    movl $RS_SCR_PM_BTC, %esi
    movq %rcx, %rdx
    call pm_jemit
    movq 56(%rsp), %rcx
    movq %rbx, %rdi
    movq OFF_TC_ARGS(%rcx), %rsi
    movq OFF_TC_ARGS_LEN(%rcx), %rdx
    call pm_append_raw_json
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    incq 48(%rsp)
    jmp Lbpm_a_tcl
Lbpm_a_tail:
    testq %r12, %r12
    je Lbpm_a_pdef
    movq OFF_PCFG_PNAME(%r12), %rax
    testq %rax, %rax
    je Lbpm_a_pdef
    cmpb $0, (%rax)
    jne Lbpm_a_pok
Lbpm_a_pdef:
    movl $RS_RAD_PROV, %edi
    call pm_sp
Lbpm_a_pok:
    movq %rax, 96(%rsp)
    movq 0(%rsp), %rcx
    movq %rcx, 104(%rsp)
    movl $RS_PM_R_STOP, %edx
    movl $RS_PM_R_TU, %eax
    cmpq $0, 40(%rsp)
    cmovnel %eax, %edx
    movq %rdx, 112(%rsp)
    movq %rbx, %rdi
    movl $RS_SCR_PM_ATAIL, %esi
    leaq 96(%rsp), %rdx
    call pm_jemit
    jmp Lbpm_u_ts
Lbpm_m_tr:
    movq %rbx, %rdi
    leaq 16(%rsp), %rsi
    call pm_comma
    movq 32(%rsp), %rax
    movq OFF_MSG_TCID(%rax), %rcx
    movq OFF_MSG_TNAME(%rax), %rdx
    movq %rcx, 96(%rsp)
    movq %rdx, 104(%rsp)
    movq OFF_MSG_TEXT(%rax), %rcx
    movq OFF_MSG_TEXT_LEN(%rax), %rdx
    movq %rcx, 112(%rsp)
    movq %rdx, 120(%rsp)
    movzbl OFF_MSG_IS_ERR(%rax), %ecx
    movl $RS_FALSE, %edx
    movl $RS_TRUE, %eax
    testl %ecx, %ecx
    cmovnel %eax, %edx
    movq %rdx, 128(%rsp)
    movq %rbx, %rdi
    movl $RS_SCR_PM_TR, %esi
    leaq 96(%rsp), %rdx
    call pm_jemit
    jmp Lbpm_u_ts
Lbpm_mnext:
    incq %r15
    jmp Lbpm_mloop
Lbpm_end:
    movl 16(%rbp), %eax
    movq %rax, 96(%rsp)
    movq %rbx, %rdi
    movl $RS_SCR_PM_END, %esi
    leaq 96(%rsp), %rdx
    call pm_jemit
    addq $184, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_is_codex_req:
    testq %rdi, %rdi
    je Licr_no
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movq OFF_PCFG_PNAME(%rbx), %rdi
    testq %rdi, %rdi
    je Licr_url
    movl $RS_CODEX_PROV, %esi
    call pm_scmp
    testl %eax, %eax
    je Licr_yes
Licr_url:
    movq OFF_PCFG_URL(%rbx), %r12
    testq %r12, %r12
    je Licr_no2
    movq %r12, %rdi
    movl $RS_CODEX_HOST, %esi
    call pm_sstrstr
    testq %rax, %rax
    jne Licr_yes
    movq %r12, %rdi
    call strlen@PLT
    movq %rax, %r13
    movq %r12, %rdi
    movq %r13, %rsi
    movl $RS_CODEX_SFX_FULL, %edx
    call pm_sends
    testl %eax, %eax
    jne Licr_yes
    movq %r12, %rdi
    movq %r13, %rsi
    movl $RS_CODEX_SFX_PART, %edx
    call pm_sends
    testl %eax, %eax
    jne Licr_yes
Licr_no2:
    xorl %eax, %eax
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Licr_yes:
    movl $1, %eax
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Licr_no:
    xorl %eax, %eax
    ret

.p2align 4
l_resolve_codex_url:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $8, %rsp
    movq %rdi, %rbx
    xorl %edx, %edx
    movl $RS_CODEX_DEF_URL, %ecx
    call pm_cl_url_base
    movq OFF_BUF_DATA(%rbx), %rdi
    movq OFF_BUF_LEN(%rbx), %rsi
    movl $RS_CODEX_SFX_FULL, %edx
    call pm_sends
    testl %eax, %eax
    jne Lrcu_done
    movq OFF_BUF_DATA(%rbx), %rdi
    movq OFF_BUF_LEN(%rbx), %rsi
    movl $RS_CODEX_SFX_PART, %edx
    call pm_sends
    movl $RS_CODEX_SFX_FULL, %esi
    movl $RS_P_RESP, %ecx
    testl %eax, %eax
    cmovnel %ecx, %esi
    movq %rbx, %rdi
    call pm_bcs
Lrcu_done:
    addq $8, %rsp
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_resolve_simple_url:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movq %rdx, %r12
    movl %r9d, %r13d
    movl 16(%rbp), %r14d
    movl %ecx, %edx
    movl %r8d, %ecx
    call pm_cl_url_base
    movq OFF_BUF_DATA(%rbx), %rdi
    movl %r13d, %esi
    call pm_sstarts
    movl %eax, (%r12)
    movq OFF_BUF_DATA(%rbx), %rdi
    movq OFF_BUF_LEN(%rbx), %rsi
    movl %r14d, %edx
    call pm_sends
    testl %eax, %eax
    jne Lrsu_done
    movq %rbx, %rdi
    movl %r14d, %esi
    call pm_bcs
Lrsu_done:
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_az_prov_id:
    testq %rdi, %rdi
    je Lazp_def
    movq OFF_PCFG_PNAME(%rdi), %rax
    testq %rax, %rax
    je Lazp_def
    cmpb $0, (%rax)
    je Lazp_def
    ret
Lazp_def:
    movl $RS_AZ_PROV, %edi
    jmp pm_sp

.p2align 4
l_is_az_host:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movl $RS_AZ_HOSTS_TBL, %edi
    call pm_sp
    movq %rax, %r13
Liah_l:
    cmpb $0, (%r13)
    je Liah_no
    movq %rbx, %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    call pm_ends_with
    testl %eax, %eax
    jne Liah_ret
    movq %r13, %rdi
    call pm_cstr_next
    movq %rax, %r13
    jmp Liah_l
Liah_no:
    xorl %eax, %eax
Liah_ret:
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_az_get_env:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rdx, %r12
    movq %rcx, %r13
    movl %esi, %edi
    call pm_sp
    movq %rbx, %rdi
    movq %rax, %rsi
    movq %r12, %rdx
    movq %r13, %rcx
    call pm_auth_get_env
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_resolve_azure_url:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $88, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movl $RESP_AZ_URL_CAP, %edi
    call malloc@PLT
    movq %rax, %r13
    testq %r13, %r13
    je Lrau_miss
    movq %r12, %rdi
    call l_az_prov_id
    movq %rax, %r14
    movq %r14, %rdi
    movl $RS_AZ_ENV_URL, %esi
    movq %r13, %rdx
    movl $RESP_AZ_URL_CAP, %ecx
    call l_az_get_env
    testl %eax, %eax
    je Lrau_res
    cmpl $(RESP_AZ_URL_CAP - 1), %eax
    jae Lrau_long
    movq %rbx, %rdi
    movq %r13, %rsi
    call pm_buf_append_cstr
    jmp Lrau_chk_tmpl
Lrau_res:
    movq %r14, %rdi
    movl $RS_AZ_ENV_RES, %esi
    movq %r13, %rdx
    movl $RESP_AZ_URL_CAP, %ecx
    call l_az_get_env
    testl %eax, %eax
    je Lrau_cfg
    cmpl $(RESP_AZ_URL_CAP - 1), %eax
    jae Lrau_long
    movq %r13, %rdi
    call l_valid_az_res
    testl %eax, %eax
    je Lrau_badres
    movq %rbx, %rdi
    movl $RS_AZ_HTTPS, %esi
    movq %r13, %rdx
    call pm_bcs_cstr
    movq %rbx, %rdi
    movl $RS_AZ_DOMAIN, %esi
    call pm_bcs
    jmp Lrau_chk_tmpl
Lrau_cfg:
    testq %r12, %r12
    je Lrau_miss
    movq OFF_PCFG_URL(%r12), %rsi
    testq %rsi, %rsi
    je Lrau_miss
    cmpb $0, (%rsi)
    je Lrau_miss
    movq %rbx, %rdi
    call pm_buf_append_cstr
Lrau_chk_tmpl:
    movq OFF_BUF_DATA(%rbx), %rdi
    movl $0x7b, %esi
    call strchr@PLT
    testq %rax, %rax
    jne Lrau_miss
    movq %rbx, %rdi
    call pm_buf_strip_slash
    movq OFF_BUF_DATA(%rbx), %rdi
    movq OFF_BUF_LEN(%rbx), %rcx
    movq %rdi, 24(%rsp)
    movq %rcx, 32(%rsp)
    movl $RS_SCHEME, %esi
    call pm_sstrstr
    testq %rax, %rax
    je Lrau_resp
    movq 24(%rsp), %rcx
    movq 32(%rsp), %rdx
    subq %rcx, %rax
    addq $3, %rax
    movq %rax, 40(%rsp)
    movq %rax, %r15
Lrau_hend:
    cmpq %rdx, %r15
    jae Lrau_hchk
    movzbl (%rcx, %r15), %eax
    cmpl $0x2f, %eax
    je Lrau_hchk
    cmpl $0x3f, %eax
    je Lrau_hchk
    cmpl $0x3a, %eax
    je Lrau_hchk
    incq %r15
    jmp Lrau_hend
Lrau_hchk:
    movq 40(%rsp), %rax
    leaq (%rcx, %rax), %rdi
    movq %r15, %rsi
    subq %rax, %rsi
    call l_is_az_host
    testl %eax, %eax
    je Lrau_resp
    movq 24(%rsp), %rcx
    movq 32(%rsp), %rdx
    movq %r15, %r8
Lrau_pstart:
    cmpq %rdx, %r8
    jae Lrau_pend
    movzbl (%rcx, %r8), %eax
    cmpl $0x2f, %eax
    je Lrau_pend
    cmpl $0x3f, %eax
    je Lrau_pend
    incq %r8
    jmp Lrau_pstart
Lrau_pend:
    movq %r8, 48(%rsp)
    movq %r8, %r9
Lrau_pq:
    cmpq %rdx, %r9
    jae Lrau_ptrim
    cmpb $0x3f, (%rcx, %r9)
    je Lrau_ptrim
    incq %r9
    jmp Lrau_pq
Lrau_ptrim:
    cmpq %r8, %r9
    jbe Lrau_pmatch
    leaq -1(%r9), %rax
    cmpb $0x2f, (%rcx, %rax)
    jne Lrau_pmatch
    movq %rax, %r9
    jmp Lrau_ptrim
Lrau_pmatch:
    movq %r9, %r15
    subq %r8, %r15
    testq %r15, %r15
    je Lrau_rewrite
    leaq (%rcx, %r8), %rdi
    movq %r15, %rsi
    movl $RS_AZ_OPENAI_P, %edx
    call pm_seq
    testl %eax, %eax
    jne Lrau_rewrite
    movq 24(%rsp), %rcx
    movq 48(%rsp), %r8
    leaq (%rcx, %r8), %rdi
    movq %r15, %rsi
    movl $RS_AZ_OAI_V1R, %edx
    call pm_seq
    testl %eax, %eax
    je Lrau_resp
Lrau_rewrite:
    movq 24(%rsp), %rcx
    movq 48(%rsp), %r8
    movq %r8, OFF_BUF_LEN(%rbx)
    movb $0, (%rcx, %r8)
    movq %rbx, %rdi
    movl $RS_AZ_OAI_V1, %esi
    call pm_bcs
Lrau_resp:
    movq %rbx, %rdi
    call pm_buf_strip_slash
    movq OFF_BUF_DATA(%rbx), %rdi
    movl $0x3f, %esi
    call strchr@PLT
    movq %rax, %r15
    testq %r15, %r15
    jne Lrau_resp_q
    movq OFF_BUF_DATA(%rbx), %rdi
    movq OFF_BUF_LEN(%rbx), %rsi
    movl $RS_P_RESP, %edx
    call pm_sends
    testl %eax, %eax
    jne Lrau_ver
    movq %rbx, %rdi
    movl $RS_P_RESP, %esi
    call pm_bcs
    jmp Lrau_ver
Lrau_resp_q:
    movq OFF_BUF_DATA(%rbx), %rdi
    movq %r15, %rsi
    subq %rdi, %rsi
    movq %rsi, 40(%rsp)
    movl $RS_P_RESP, %edx
    call pm_sends
    testl %eax, %eax
    jne Lrau_ver
    movq %rsp, %rdi
    movl $64, %esi
    call pm_buf_init
    movq %rsp, %rdi
    movq %r15, %rsi
    call pm_buf_append_cstr
    movq OFF_BUF_DATA(%rbx), %rcx
    movq 40(%rsp), %rax
    movq %rax, OFF_BUF_LEN(%rbx)
    movb $0, (%rcx, %rax)
    movq %rbx, %rdi
    call pm_buf_strip_slash
    movq %rbx, %rdi
    movl $RS_P_RESP, %esi
    call pm_bcs
    movq %rbx, %rdi
    movq OFF_BUF_DATA(%rsp), %rsi
    movq OFF_BUF_LEN(%rsp), %rdx
    call pm_buf_append
    movq %rsp, %rdi
    call pm_buf_free
Lrau_ver:
    movq OFF_BUF_DATA(%rbx), %rdi
    movl $RS_AZ_APIVER_Q, %esi
    call pm_sstrstr
    testq %rax, %rax
    jne Lrau_ok
    movq %r14, %rdi
    movl $RS_AZ_ENV_VER, %esi
    movq %r13, %rdx
    movl $RESP_AZ_URL_CAP, %ecx
    call l_az_get_env
    testl %eax, %eax
    jne Lrau_vhave
    movl $RS_V1, %edi
    call pm_sp
    movq %rax, %r15
    jmp Lrau_vapp
Lrau_vhave:
    cmpl $(RESP_AZ_URL_CAP - 1), %eax
    jae Lrau_long
    movq %r13, %r15
Lrau_vapp:
    movq OFF_BUF_DATA(%rbx), %rdi
    movl $0x3f, %esi
    call strchr@PLT
    movl $RS_AZ_Q_VER, %esi
    movl $RS_AZ_A_VER, %ecx
    testq %rax, %rax
    cmovnel %ecx, %esi
    movq %rbx, %rdi
    movq %r15, %rdx
    call pm_bcs_cstr
Lrau_ok:
    movl $0, 72(%rsp)
    jmp Lrau_ret
Lrau_badres:
    movl $2, 72(%rsp)
    jmp Lrau_ret
Lrau_long:
    movl $3, 72(%rsp)
    jmp Lrau_ret
Lrau_miss:
    movl $1, 72(%rsp)
Lrau_ret:
    movq %r13, %rdi
    call free@PLT
    movl 72(%rsp), %eax
    addq $88, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_trim_ws_right:
Ltwr_l:
    cmpq %rdi, %rsi
    jbe Ltwr_d
    movzbl -1(%rsi), %eax
    cmpl $0x20, %eax
    je Ltwr_step
    cmpl $0x09, %eax
    jne Ltwr_d
Ltwr_step:
    decq %rsi
    jmp Ltwr_l
Ltwr_d:
    movq %rsi, %rax
    ret

.p2align 4
l_resolve_azure_deploy:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $40, %rsp
    movq %rdi, %rbx
    movq %rsi, 24(%rsp)
    movq %rdx, %r12
    movq %rcx, %r13
    movl $RESP_AZ_MAP_CAP, %edi
    call malloc@PLT
    movq %rax, %r14
    testq %r14, %r14
    je Lrad_def_nf
    movq 24(%rsp), %rdi
    call l_az_prov_id
    movq %rax, %rdi
    movl $RS_AZ_ENV_MAP, %esi
    movq %r14, %rdx
    movl $RESP_AZ_MAP_CAP, %ecx
    call l_az_get_env
    testl %eax, %eax
    je Lrad_def
    cmpl $(RESP_AZ_MAP_CAP - 1), %eax
    jae Lrad_err
    movq %r14, %r15
Lrad_loop:
    movzbl (%r15), %eax
    testl %eax, %eax
    je Lrad_def
    cmpl $0x20, %eax
    je Lrad_sk
    cmpl $0x09, %eax
    je Lrad_sk
    cmpl $0x2c, %eax
    jne Lrad_ent
Lrad_sk:
    incq %r15
    jmp Lrad_loop
Lrad_ent:
    movq %r15, %rcx
    xorl %edx, %edx
Lrad_scan:
    movzbl (%rcx), %eax
    testl %eax, %eax
    je Lrad_eend
    cmpl $0x2c, %eax
    je Lrad_eend
    cmpl $0x3d, %eax
    jne Lrad_snx
    testq %rdx, %rdx
    jne Lrad_snx
    movq %rcx, %rdx
Lrad_snx:
    incq %rcx
    jmp Lrad_scan
Lrad_eend:
    movq %rcx, 0(%rsp)
    movq %rdx, 8(%rsp)
    testq %rdx, %rdx
    je Lrad_nxent
    movq %r15, %rdi
    movq %rdx, %rsi
    call l_trim_ws_right
    cmpq %r15, %rax
    jbe Lrad_nxent
    movq %rax, %rsi
    subq %r15, %rsi
    movq %r15, %rdi
    movq %rbx, %rdx
    call pm_str_eq_c
    testl %eax, %eax
    je Lrad_nxent
    movq 8(%rsp), %rcx
    incq %rcx
    movq 0(%rsp), %rdx
Lrad_vl:
    cmpq %rdx, %rcx
    jae Lrad_nxent
    movzbl (%rcx), %eax
    cmpl $0x20, %eax
    je Lrad_vl_step
    cmpl $0x09, %eax
    jne Lrad_vr0
Lrad_vl_step:
    incq %rcx
    jmp Lrad_vl
Lrad_vr0:
    movq %rcx, 16(%rsp)
    movq %rcx, %rdi
    movq %rdx, %rsi
    call l_trim_ws_right
    movq 16(%rsp), %rcx
    cmpq %rcx, %rax
    jbe Lrad_nxent
    movq %rax, %rdx
    subq %rcx, %rdx
    cmpq %r13, %rdx
    jae Lrad_err
    movq %rdx, 8(%rsp)
    movq %r12, %rdi
    movq %rcx, %rsi
    call memcpy@PLT
    movq 8(%rsp), %rdx
    movb $0, (%r12, %rdx)
    movq %r12, %rbx
    jmp Lrad_def
Lrad_nxent:
    movq 0(%rsp), %rcx
    cmpb $0, (%rcx)
    je Lrad_def
    leaq 1(%rcx), %r15
    jmp Lrad_loop
Lrad_err:
    xorl %ebx, %ebx
Lrad_def:
    movq %r14, %rdi
    call free@PLT
Lrad_def_nf:
    movq %rbx, %rax
    addq $40, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_resolve_key_large:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $24, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movl %ecx, %r14d
    movq %r8, %r15
    movb $0, (%r12)
    testq %rbx, %rbx
    je Lrkl_def_env
    movq OFF_PCFG_KEYENV(%rbx), %rdi
    testq %rdi, %rdi
    je Lrkl_cat
    cmpb $0, (%rdi)
    je Lrkl_cat
    call getenv@PLT
    testq %rax, %rax
    je Lrkl_cat
    movq %rax, %rdi
    call strlen@PLT
    cmpq %r13, %rax
    jae Lrkl_toolong
Lrkl_cat:
    movq %rbx, %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    movq %r15, %rcx
    call pm_catalog_resolve_key_sig
    testl %eax, %eax
    js Lrkl_toolong
    je Lrkl_fb
    movl %eax, %eax
    leaq -1(%r13), %rcx
    cmpq %rcx, %rax
    jae Lrkl_toolong
    movl $1, %eax
    jmp Lrkl_ret
Lrkl_fb:
    movq OFF_PCFG_KEYENV(%rbx), %rdi
    testq %rdi, %rdi
    je Lrkl_def_env
    cmpb $0, (%rdi)
    jne Lrkl_env_direct
Lrkl_def_env:
    cmpl $RESP_MODE_CODEX, %r14d
    je Lrkl_none
    cmpl $RESP_MODE_AZURE, %r14d
    je Lrkl_def_az
    cmpl $RESP_MODE_RADIUS, %r14d
    je Lrkl_def_rad
    testq %rbx, %rbx
    je Lrkl_def_oai
    movq OFF_PCFG_PNAME(%rbx), %rdi
    testq %rdi, %rdi
    je Lrkl_def_oai
    cmpb $0, (%rdi)
    je Lrkl_def_oai
    movl $RS_OAI_PROV, %esi
    call pm_scmp
    testl %eax, %eax
    jne Lrkl_none
Lrkl_def_oai:
    movl $RS_OAI_ENV_KEY, %edi
    jmp Lrkl_def_sp
Lrkl_def_az:
    movl $RS_AZ_ENV_KEY, %edi
    jmp Lrkl_def_sp
Lrkl_def_rad:
    movl $RS_RAD_ENV_KEY, %edi
Lrkl_def_sp:
    call pm_sp
    movq %rax, %rdi
Lrkl_env_direct:
    call getenv@PLT
    testq %rax, %rax
    je Lrkl_none
    movq %rax, %r15
    cmpb $0, (%r15)
    je Lrkl_none
    movq %r15, %rdi
    call strlen@PLT
    cmpq %r13, %rax
    jae Lrkl_toolong
    leaq 1(%rax), %rdx
    movq %r12, %rdi
    movq %r15, %rsi
    call memcpy@PLT
    movl $1, %eax
    jmp Lrkl_ret
Lrkl_none:
    xorl %eax, %eax
    jmp Lrkl_ret
Lrkl_toolong:
    movl $-1, %eax
Lrkl_ret:
    addq $24, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_run_responses:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $1096, %rsp
    movq %rdi, %rbx
    movq %rsi, 32(%rsp)
    movq %rdx, 40(%rsp)
    movq %rcx, %r12
    movq %r8, 48(%rsp)
    movq %r9, 56(%rsp)
    movq 16(%rbp), %r13
    movl %r10d, %r14d
    call pm_str_ensure
    testl %r14d, %r14d
    jns Lrr_init
Lrr_detect:
    movq %r13, %rdi
    call l_is_codex_req
    movl $RESP_MODE_CODEX, %r14d
    testl %eax, %eax
    jne Lrr_init
    movl $RESP_MODE_OAI, %r14d
    testq %r13, %r13
    je Lrr_init
    movl $RESP_MODE_AZURE, %eax
    cmpl $PM_PROV_AZURE_RESPONSES_V, OFF_PCFG_KIND(%r13)
    cmovel %eax, %r14d
Lrr_init:
    movq $0, 64(%rsp)
    movq $0, 72(%rsp)
    movq $0, 80(%rsp)
    movq $0, 88(%rsp)
    leaq 128(%rsp), %rdi
    movl $5, %esi
    movl $128, %edx
    call pm_buf_init_n
    movq %rbx, %rdi
    movq %r12, %rsi
    call pm_cl_abort_if
    testl %eax, %eax
    jne Lrr_cleanup
Lrr_noab0:
    movl $RS_IMAGE_ENV, %edi
    call pm_senv
    testq %rax, %rax
    je Lrr_url
    cmpb $0, (%rax)
    je Lrr_url
    movq %rax, %rdi
    leaq 224(%rsp), %rsi
    leaq 92(%rsp), %rdx
    call pm_load_image_b64
    testl %eax, %eax
    je Lrr_img_ok
    movl $RS_ERR_IMAGE, %esi
    jmp Lrr_err_id
Lrr_img_ok:
    leaq 224(%rsp), %rax
    movq %rax, 72(%rsp)
Lrr_url:
    cmpl $RESP_MODE_CODEX, %r14d
    jne Lrr_url_az
    leaq 128(%rsp), %rdi
    movq %r13, %rsi
    call l_resolve_codex_url
    movl $1, 88(%rsp)
    jmp Lrr_key
Lrr_url_az:
    cmpl $RESP_MODE_AZURE, %r14d
    jne Lrr_url_simp
    leaq 128(%rsp), %rdi
    movq %r13, %rsi
    call l_resolve_azure_url
    testl %eax, %eax
    je Lrr_url_az_ok
    movl $RS_ERR_AZ_URL, %esi
    movl $RS_ERR_AZ_RES, %ecx
    cmpl $2, %eax
    cmovel %ecx, %esi
    movl $RS_ERR_VAL_LONG, %ecx
    cmpl $3, %eax
    cmovel %ecx, %esi
    jmp Lrr_err_id
Lrr_url_az_ok:
    movl $1, 88(%rsp)
    jmp Lrr_key
Lrr_url_simp:
    leaq 128(%rsp), %rdi
    movq %r13, %rsi
    leaq 88(%rsp), %rdx
    cmpl $RESP_MODE_RADIUS, %r14d
    je Lrr_url_rad
    movl $RS_OAI_ENV_URL, %ecx
    movl $RS_OAI_DEF_URL, %r8d
    movl $RS_OAI_HOST, %r9d
    movq $RS_P_RESP, 0(%rsp)
    jmp Lrr_url_sgo
Lrr_url_rad:
    xorl %ecx, %ecx
    movl $RS_RAD_DEF_URL, %r8d
    movl $RS_RAD_DEF_URL, %r9d
    movq $RS_P_MSGS, 0(%rsp)
Lrr_url_sgo:
    call l_resolve_simple_url
Lrr_key:
    movl $RESP_KEY_CAP, %edi
    call malloc@PLT
    movq %rax, %r15
    movq %r15, 64(%rsp)
    testq %r15, %r15
    je Lrr_key_err
    movq %r13, %rdi
    movq %r15, %rsi
    movl $RESP_KEY_CAP, %edx
    movl %r14d, %ecx
    movq %r12, %r8
    call l_resolve_key_large
    testl %eax, %eax
    js Lrr_key_long
    jne Lrr_have_key
    xorl %r15d, %r15d
    cmpl $0, 88(%rsp)
    je Lrr_model
Lrr_key_err:
    movl $RS_ERR_KEY, %esi
    jmp Lrr_err_id
Lrr_key_long:
    movl $RS_ERR_KEY_LONG, %esi
    jmp Lrr_err_id
Lrr_have_key:
    movq %r15, %rdi
    call pm_has_crlf
    testl %eax, %eax
    je Lrr_key_ctl_ok
    movl $RS_ERR_KEY_CTRL, %esi
    jmp Lrr_err_id
Lrr_key_ctl_ok:
    cmpl $RESP_MODE_CODEX, %r14d
    jne Lrr_model
    movq %r15, %rdi
    call strlen@PLT
    movq %r15, %rdi
    movq %rax, %rsi
    leaq 384(%rsp), %rdx
    movl $128, %ecx
    call pm_extract_chatgpt_acct
    testq %rax, %rax
    jne Lrr_model
    movl $RS_ERR_ACCT, %esi
    jmp Lrr_err_id
Lrr_model:
    movl $RS_MOD_DEFS, %edi
    call pm_sp
    movl %r14d, %ecx
    movzwl (%rax, %rcx, 2), %esi
    movq %r13, %rdi
    call pm_cl_resolve_model
    movq %rax, 96(%rsp)
    movl %edx, 104(%rsp)
    cmpl $RESP_MODE_AZURE, %r14d
    jne Lrr_cgpt_chk
    movq %rax, %rdi
    movq %r13, %rsi
    leaq 384(%rsp), %rdx
    movl $128, %ecx
    call l_resolve_azure_deploy
    testq %rax, %rax
    jne Lrr_az_dep_ok
    movl $RS_ERR_VAL_LONG, %esi
    jmp Lrr_err_id
Lrr_az_dep_ok:
    movq %rax, 96(%rsp)
Lrr_cgpt_chk:
    movl $0, 120(%rsp)
    cmpl $RESP_MODE_OAI, %r14d
    jne Lrr_build
    testq %r15, %r15
    je Lrr_build
    testq %r13, %r13
    je Lrr_build
    movq OFF_PCFG_PNAME(%r13), %rdi
    testq %rdi, %rdi
    je Lrr_build
    movl $RS_OAI_PROV, %esi
    call pm_scmp
    testl %eax, %eax
    jne Lrr_build
    movq %r15, %rdi
    movl $RS_SK_PFX, %esi
    call pm_sstarts
    testl %eax, %eax
    jne Lrr_build
    cmpl $0, 88(%rsp)
    jne Lrr_is_cgpt
    movq %r15, %rdi
    call l_looks_like_jwt
    testl %eax, %eax
    je Lrr_build
Lrr_is_cgpt:
    movl $1, 120(%rsp)
Lrr_build:
    movl 104(%rsp), %eax
    movq %rax, 0(%rsp)
    movl 120(%rsp), %eax
    movq %rax, 8(%rsp)
    movq 72(%rsp), %rax
    movq %rax, 16(%rsp)
    movl 92(%rsp), %eax
    movq %rax, 24(%rsp)
    leaq 152(%rsp), %rdi
    movl %r14d, %esi
    movq %r13, %rdx
    movq 32(%rsp), %rcx
    movq 40(%rsp), %r8
    movq 96(%rsp), %r9
    cmpl $RESP_MODE_RADIUS, %r14d
    je Lrr_build_pm
    call l_build_resp_body
    jmp Lrr_build_done
Lrr_build_pm:
    call l_build_pm_body
Lrr_build_done:
    movl %r14d, %edi
    movq %r12, %rsi
    movq 48(%rsp), %rdx
    movq 56(%rsp), %rcx
    call pm_cl_state_new
    movq %rax, 80(%rsp)
    leaq 256(%rsp), %rax
    movq %rax, 96(%rsp)
    movl $RS_HDR_CT, %edi
    call pm_sp
    movq 96(%rsp), %rcx
    movq %rax, (%rcx)
    addq $8, %rcx
    movq %rcx, 96(%rsp)
    movl $RS_HDR_ACCEPT, %edi
    call pm_sp
    movq 96(%rsp), %rcx
    movq %rax, (%rcx)
    addq $8, %rcx
    movq %rcx, 96(%rsp)
    cmpl $RESP_MODE_CODEX, %r14d
    jne Lrr_hdr_auth
    movl $RS_HDR_OAI_BETA, %edi
    call pm_sp
    movq 96(%rsp), %rcx
    movq %rax, (%rcx)
    addq $8, %rcx
    movq %rcx, 96(%rsp)
    movl $RS_HDR_ORIG, %edi
    call pm_sp
    movq 96(%rsp), %rcx
    movq %rax, (%rcx)
    addq $8, %rcx
    movq %rcx, 96(%rsp)
    leaq 200(%rsp), %rdi
    movl $RS_HDR_CGPT_ACCT, %esi
    leaq 384(%rsp), %rdx
    call pm_cl_hdr_kv
    movq %rax, 96(%rsp)
Lrr_hdr_auth:
    testq %r15, %r15
    je Lrr_hdr_end
    movl $RS_HDR_AUTH, %esi
    cmpl $RESP_MODE_AZURE, %r14d
    jne Lrr_hdr_not_az
    movl $RS_HDR_AZKEY, %esi
    jmp Lrr_hdr_auth_set
Lrr_hdr_not_az:
    testq %r13, %r13
    je Lrr_hdr_auth_set
    testb $PM_AFLAG_CF_AIG_V, OFF_PCFG_AFLAGS(%r13)
    je Lrr_hdr_auth_set
    movl $RS_HDR_CFAIG, %esi
Lrr_hdr_auth_set:
    leaq 176(%rsp), %rdi
    movq %r15, %rdx
    movq 96(%rsp), %rcx
    call pm_cl_hdr_kv
    movq %rax, 96(%rsp)
Lrr_hdr_end:
    movq 96(%rsp), %rcx
    movq $0, (%rcx)
    leaq 112(%rsp), %rax
    movq %rax, 0(%rsp)
    leaq 512(%rsp), %rax
    movq %rax, 8(%rsp)
    movq (128 + OFF_BUF_DATA)(%rsp), %rdi
    leaq 256(%rsp), %rsi
    leaq 152(%rsp), %rdx
    movq %r12, %rcx
    leaq l_resp_on_bytes(%rip), %r8
    movq 80(%rsp), %r9
    call pm_cl_http_post
    movl %eax, 108(%rsp)
    movq (176 + OFF_BUF_DATA)(%rsp), %rdi
    movq (176 + OFF_BUF_LEN)(%rsp), %rsi
    testq %rdi, %rdi
    je Lrr_z_acct
    call pm_zero
Lrr_z_acct:
    leaq 384(%rsp), %rdi
    movl $128, %esi
    call pm_zero
    movq 80(%rsp), %rdi
    leaq l_resp_handle_sse(%rip), %rsi
    call pm_cl_sse_end
    movq %rbx, %rdi
    movq %r12, %rsi
    call pm_cl_abort_if
    testl %eax, %eax
    jne Lrr_cleanup
    jmp Lrr_chk_err
Lrr_err_id:
    movq %rbx, %rdi
    call pm_cl_make_err_id
    jmp Lrr_cleanup
Lrr_chk_err:
    movq 80(%rsp), %r15
    movq 112(%rsp), %rax
    testq %rax, %rax
    je Lrr_chk_rc
    subq $200, %rax
    cmpq $100, %rax
    jb Lrr_chk_rc
    movq %r15, %rdi
    call l_resp_parse_http_err
    jmp Lrr_do_err
Lrr_chk_rc:
    cmpl $0, 108(%rsp)
    jne Lrr_do_err
    cmpq $0, 112(%rsp)
    je Lrr_do_err
    cmpl $0, OFF_RS_HASERR(%r15)
    jne Lrr_do_err
    cmpl $0, OFF_RS_SSECNT(%r15)
    jne Lrr_chk_term
    movq %r15, %rdi
    call l_resp_parse_non_sse
    cmpl $0, OFF_RS_HASERR(%r15)
    jne Lrr_do_err
Lrr_chk_term:
    cmpl $0, OFF_RS_SAW_TERM(%r15)
    jne Lrr_chk_tcs
    movq %r15, %rdi
    movl $RS_ERR_NOTERM, %esi
    call pm_cl_set_err_id
    jmp Lrr_do_err
Lrr_chk_tcs:
    movl OFF_RS_TCCNT(%r15), %ecx
    testl %ecx, %ecx
    je Lrr_fin
    cmpl $2, OFF_RS_STOP(%r15)
    je Lrr_fin
    movq OFF_RS_SLOTS(%r15), %rdx
    testq %rdx, %rdx
    je Lrr_fin
    xorl %eax, %eax
Lrr_tc_vloop:
    cmpl %ecx, %eax
    jae Lrr_fin
    cmpl $0, OFF_RTC_ACT(%rdx)
    je Lrr_tc_vnx
    cmpl $0, OFF_RTC_DONE(%rdx)
    jne Lrr_tc_vnx
    movq %r15, %rdi
    movl $RS_ERR_UNFIN_TC, %esi
    call pm_cl_set_err_id
    jmp Lrr_do_err
Lrr_tc_vnx:
    addq $SZ_RTC, %rdx
    incl %eax
    jmp Lrr_tc_vloop
Lrr_do_err:
    movq %rbx, %rdi
    movq %r15, %rsi
    movl 108(%rsp), %edx
    movq 112(%rsp), %rcx
    leaq 512(%rsp), %r8
    call pm_cl_emit_http_err
    jmp Lrr_cleanup
Lrr_fin:
    movq %rbx, %rdi
    movq %r15, %rsi
    movl $1, %edx
    call pm_cl_build_msg
Lrr_cleanup:
    movq 64(%rsp), %rdi
    movl $RESP_KEY_CAP, %esi
    call pm_zero_free
    movq 80(%rsp), %rdi
    call pm_cl_state_free
    movq (176 + OFF_BUF_DATA)(%rsp), %rdi
    movq (176 + OFF_BUF_LEN)(%rsp), %rsi
    testq %rdi, %rdi
    je Lrr_cl_b1
    call pm_zero
Lrr_cl_b1:
    leaq 128(%rsp), %rdi
    movl $5, %esi
    call pm_buf_free_n
    movq %rbx, %rax
    addq $1096, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_responses_stream
.p2align 4
pm_responses_stream:
    movl $-1, %r10d
    jmp l_run_responses

.globl pm_pi_messages_stream
.p2align 4
pm_pi_messages_stream:
    movl $RESP_MODE_RADIUS, %r10d
    jmp l_run_responses

.section .note.GNU-stack,"",@progbits

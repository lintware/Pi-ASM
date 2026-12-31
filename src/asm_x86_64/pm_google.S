.include "pm_asm_abi_linux_x86_64.inc"
.include "pm_common_defs.inc"

.equ CL_KEY_CAP, 8192
.equ CL_INIT_SCAP, 32
.equ CL_TSIG_CAP, 64

.section .text

.globl pm_cl_is_valid_region
.type pm_cl_is_valid_region, @function
.p2align 4
pm_cl_is_valid_region:
    testq %rdi, %rdi
    jz Lcvr_no
    movzbl (%rdi), %eax
    testl %eax, %eax
    jz Lcvr_no
    xorl %ecx, %ecx
Lcvr_l:
    movzbl (%rdi,%rcx), %eax
    testl %eax, %eax
    jz Lcvr_yes
    leal -0x61(%rax), %edx
    cmpl $26, %edx
    jb Lcvr_nx
    leal -0x30(%rax), %edx
    cmpl $10, %edx
    jb Lcvr_nx
    cmpl $0x2d, %eax
    jne Lcvr_no
Lcvr_nx:
    incq %rcx
    jmp Lcvr_l
Lcvr_yes:
    movl $1, %eax
    ret
Lcvr_no:
    xorl %eax, %eax
    ret

.globl pm_cl_san_tcid
.type pm_cl_san_tcid, @function
.p2align 4
pm_cl_san_tcid:
    testq %rdi, %rdi
    jz Lcst_empty
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %r12
    movq %rsi, %r13
    xorl %ebx, %ebx
Lcst_l:
    cmpq $64, %rbx
    jae Lcst_end
    movzbl (%r12,%rbx), %r14d
    testl %r14d, %r14d
    jz Lcst_end
    cmpl $0x5f, %r14d
    je Lcst_ok
    cmpl $0x2d, %r14d
    je Lcst_ok
    movl %r14d, %edi
    call pm_is_alnum
    testl %eax, %eax
    jnz Lcst_ok
    movl $0x5f, %r14d
Lcst_ok:
    movb %r14b, (%r13,%rbx)
    incq %rbx
    jmp Lcst_l
Lcst_end:
    movb $0, (%r13,%rbx)
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lcst_empty:
    movb $0, (%rsi)
    ret

.globl pm_cl_parse_json
.type pm_cl_parse_json, @function
.p2align 4
pm_cl_parse_json:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    testq %r12, %r12
    jz Lcpj_null
    testq %r13, %r13
    jz Lcpj_null
    leaq 4096(,%r13,8), %r14
    cmpq (OFF_CS_ARENA + OFF_ARENA_CAP)(%rbx), %r14
    jbe Lcpj_go
    leaq OFF_CS_ARENA(%rbx), %rdi
    call pm_arena_destroy
    leaq OFF_CS_ARENA(%rbx), %rdi
    movq %r14, %rsi
    call pm_arena_init
    testl %eax, %eax
    jnz Lcpj_null
Lcpj_go:
    leaq OFF_CS_ARENA(%rbx), %rdi
    call pm_arena_reset
    leaq OFF_CS_ARENA(%rbx), %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    xorl %ecx, %ecx
    call pm_json_parse
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret
Lcpj_null:
    xorl %eax, %eax
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_cl_find_img_user
.type pm_cl_find_img_user, @function
.p2align 4
pm_cl_find_img_user:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    movq %rdi, %r12
    movq %rsi, %r13
    movq %rdx, %r14
    movq $0, (%r14)
    movl $CS_IMAGE_ENV, %edi
    call pm_senv
    testq %rax, %rax
    jz Lcfiu_none
    cmpb $0, (%rax)
    je Lcfiu_none
    movq %rax, %r15
    movq %r12, %rdi
    movq %r13, %rsi
    movl $1, %edx
    call pm_find_last_role
    testq %rax, %rax
    js Lcfiu_ret
    imulq $SZ_PM_MSG, %rax, %rax
    addq %r12, %rax
    movq %rax, (%r14)
Lcfiu_ret:
    movq %r15, %rax
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret
Lcfiu_none:
    xorl %eax, %eax
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_cl_urlencode
.type pm_cl_urlencode, @function
.p2align 4
pm_cl_urlencode:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $24, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movl $CS_HEX_UP, %edi
    call pm_sp
    movq %rax, %r14
    xorl %r15d, %r15d
Lcue_l:
    cmpq %r13, %r15
    jae Lcue_d
    movzbl (%r12,%r15), %ebp
    movl %ebp, %edi
    call pm_is_alnum
    testl %eax, %eax
    jnz Lcue_lit
    cmpl $0x2d, %ebp
    je Lcue_lit
    cmpl $0x2e, %ebp
    je Lcue_lit
    cmpl $0x5f, %ebp
    je Lcue_lit
    cmpl $0x7e, %ebp
    je Lcue_lit
    movb $0x25, 0(%rsp)
    movl %ebp, %eax
    shrl $4, %eax
    andl $15, %eax
    movzbl (%r14,%rax), %eax
    movb %al, 1(%rsp)
    movl %ebp, %eax
    andl $15, %eax
    movzbl (%r14,%rax), %eax
    movb %al, 2(%rsp)
    movq %rbx, %rdi
    movq %rsp, %rsi
    movl $3, %edx
    call pm_buf_append
    jmp Lcue_n
Lcue_lit:
    movq %rbx, %rdi
    movl %ebp, %esi
    call pm_buf_append_char
Lcue_n:
    incq %r15
    jmp Lcue_l
Lcue_d:
    addq $24, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_cl_state_new
.type pm_cl_state_new, @function
.p2align 4
pm_cl_state_new:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    movl %edi, %r12d
    movq %rsi, %r13
    movq %rdx, %r14
    movq %rcx, %r15
    movl $1, %edi
    movl $SZ_CLOUD_STATE, %esi
    call calloc@PLT
    movq %rax, %rbx
    testq %rbx, %rbx
    jz Lcsn_ret
    movl %r12d, OFF_CS_KIND(%rbx)
    movq %r13, OFF_CS_SIG(%rbx)
    movq %r14, OFF_CS_ONDELTA(%rbx)
    movq %r15, OFF_CS_DCTX(%rbx)
    movl $CL_INIT_SCAP, %edi
    movl $SZ_CTC, %esi
    call calloc@PLT
    movq %rax, OFF_CS_SLOTS(%rbx)
    xorl %edx, %edx
    movl $CL_INIT_SCAP, %ecx
    testq %rax, %rax
    cmovnel %ecx, %edx
    movl %edx, OFF_CS_SCAP(%rbx)
    leaq OFF_CS_SSE(%rbx), %rdi
    call pm_sse_init
    leaq OFF_CS_ARENA(%rbx), %rdi
    movl $0x40000, %esi
    call pm_arena_init
    leaq OFF_CS_TEXT(%rbx), %rdi
    movl $3, %esi
    movl $512, %edx
    call pm_buf_init_n
Lcsn_ret:
    movq %rbx, %rax
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_cl_state_free
.type pm_cl_state_free, @function
.p2align 4
pm_cl_state_free:
    testq %rdi, %rdi
    jz Lcsf_ret
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    movq %rdi, %rbx
    movq OFF_CS_SLOTS(%rbx), %r12
    testq %r12, %r12
    jz Lcsf_bufs
    movl OFF_CS_TCCNT(%rbx), %r13d
    xorl %r14d, %r14d
Lcsf_sl:
    cmpq %r13, %r14
    jae Lcsf_sfree
    imulq $SZ_CTC, %r14, %r15
    addq %r12, %r15
    cmpq $0, OFF_CTC_ACT(%r15)
    je Lcsf_sn
    leaq OFF_CTC_ID(%r15), %rdi
    movl $3, %esi
    call pm_buf_free_n
Lcsf_sn:
    incq %r14
    jmp Lcsf_sl
Lcsf_sfree:
    movq %r12, %rdi
    call free@PLT
Lcsf_bufs:
    leaq OFF_CS_SSE(%rbx), %rdi
    call pm_sse_free
    leaq OFF_CS_ARENA(%rbx), %rdi
    call pm_arena_destroy
    leaq OFF_CS_TEXT(%rbx), %rdi
    movl $3, %esi
    call pm_buf_free_n
    movq %rbx, %rdi
    call free@PLT
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
Lcsf_ret:
    ret

.globl pm_cl_slot_get
.type pm_cl_slot_get, @function
.p2align 4
pm_cl_slot_get:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %rdi, %rbx
    movl %esi, %r12d
    cmpl $CLOUD_MAX_TCS, %r12d
    jae Lcsg_oom
    movl OFF_CS_SCAP(%rbx), %r13d
    cmpl %r13d, %r12d
    jb Lcsg_have
    movl %r13d, %r14d
    testl %r14d, %r14d
    jnz Lcsg_grow_l
    movl $CL_INIT_SCAP, %r14d
Lcsg_grow_l:
    cmpl %r14d, %r12d
    jb Lcsg_grow_alloc
    shll $1, %r14d
    movl $CLOUD_MAX_TCS, %eax
    cmpl %eax, %r14d
    cmoval %eax, %r14d
    jmp Lcsg_grow_l
Lcsg_grow_alloc:
    movl %r14d, %edi
    movl $SZ_CTC, %esi
    call calloc@PLT
    movq %rax, %r15
    testq %r15, %r15
    jz Lcsg_oom
    movq OFF_CS_SLOTS(%rbx), %rbp
    testq %rbp, %rbp
    jz Lcsg_grow_st
    movl %r13d, %edx
    imulq $SZ_CTC, %rdx, %rdx
    movq %r15, %rdi
    movq %rbp, %rsi
    call memcpy@PLT
    movq %rbp, %rdi
    call free@PLT
Lcsg_grow_st:
    movq %r15, OFF_CS_SLOTS(%rbx)
    movl %r14d, OFF_CS_SCAP(%rbx)
Lcsg_have:
    movq OFF_CS_SLOTS(%rbx), %rax
    testq %rax, %rax
    jz Lcsg_oom
    movl %r12d, %edx
    imulq $SZ_CTC, %rdx, %rdx
    leaq (%rax,%rdx), %r15
    cmpq $0, OFF_CTC_ACT(%r15)
    jne Lcsg_done
    movq $1, OFF_CTC_ACT(%r15)
    movq $-1, OFF_CTC_BIDX(%r15)
    leal 1(%r12), %eax
    movl OFF_CS_TCCNT(%rbx), %edx
    cmpl %edx, %eax
    cmovbel %edx, %eax
    movl %eax, OFF_CS_TCCNT(%rbx)
    leaq OFF_CTC_ID(%r15), %rdi
    movl $3, %esi
    movl $128, %edx
    call pm_buf_init_n
Lcsg_done:
    movq %r15, %rax
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lcsg_oom:
    movl $1, OFF_CS_HASERR(%rbx)
    xorl %eax, %eax
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_cl_slot_find_bidx
.type pm_cl_slot_find_bidx, @function
.p2align 4
pm_cl_slot_find_bidx:
    movq OFF_CS_SLOTS(%rdi), %r8
    testq %r8, %r8
    jz Lcsfb_no
    movl OFF_CS_TCCNT(%rdi), %r9d
    xorl %ecx, %ecx
Lcsfb_l:
    cmpq %r9, %rcx
    jae Lcsfb_no
    imulq $SZ_CTC, %rcx, %rax
    addq %r8, %rax
    cmpq $0, OFF_CTC_ACT(%rax)
    je Lcsfb_n
    cmpq %rsi, OFF_CTC_BIDX(%rax)
    je Lcsfb_hit
Lcsfb_n:
    incq %rcx
    jmp Lcsfb_l
Lcsfb_hit:
    ret
Lcsfb_no:
    xorl %eax, %eax
    ret

.globl pm_cl_slot_find_id
.type pm_cl_slot_find_id, @function
.p2align 4
pm_cl_slot_find_id:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %rsi, %r12
    movq %rdx, %r13
    testq %r12, %r12
    jz Lcsfi_no
    testq %r13, %r13
    jz Lcsfi_no
    movq OFF_CS_SLOTS(%rdi), %r14
    testq %r14, %r14
    jz Lcsfi_no
    movl OFF_CS_TCCNT(%rdi), %r15d
    xorl %ebx, %ebx
Lcsfi_l:
    cmpq %r15, %rbx
    jae Lcsfi_no
    imulq $SZ_CTC, %rbx, %rbp
    addq %r14, %rbp
    cmpq $0, OFF_CTC_ACT(%rbp)
    je Lcsfi_n
    cmpq %r13, (OFF_CTC_ID + OFF_BUF_LEN)(%rbp)
    jne Lcsfi_n
    movq (OFF_CTC_ID + OFF_BUF_DATA)(%rbp), %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    call memcmp@PLT
    testl %eax, %eax
    jz Lcsfi_hit
Lcsfi_n:
    incq %rbx
    jmp Lcsfi_l
Lcsfi_hit:
    movq %rbp, %rax
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lcsfi_no:
    xorl %eax, %eax
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_cl_emit_text
.type pm_cl_emit_text, @function
.p2align 4
pm_cl_emit_text:
    testq %rsi, %rsi
    jz Lcet_ret
    testq %rdx, %rdx
    jz Lcet_ret
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    leaq OFF_CS_TEXT(%rbx), %rdi
    call pm_buf_append
    movq OFF_CS_ONDELTA(%rbx), %rax
    testq %rax, %rax
    jz Lcet_done
    movq %r12, %rdi
    movq %r13, %rsi
    movq OFF_CS_DCTX(%rbx), %rdx
    call *%rax
Lcet_done:
    popq %r13
    popq %r12
    popq %rbx
Lcet_ret:
    ret

.globl pm_cl_set_err_id
.type pm_cl_set_err_id, @function
.p2align 4
pm_cl_set_err_id:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movl %esi, %r12d
    movl $1, OFF_CS_HASERR(%rbx)
    leaq OFF_CS_ERR(%rbx), %rdi
    call pm_buf_clear
    leaq OFF_CS_ERR(%rbx), %rdi
    movl %r12d, %esi
    call pm_bcs
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_cl_set_err_obj
.type pm_cl_set_err_obj, @function
.p2align 4
pm_cl_set_err_obj:
    testq %rsi, %rsi
    jz Lcseo_no
    movl OFF_JVAL_TYPE(%rsi), %eax
    cmpl $5, %eax
    je Lcseo_obj
    cmpl $3, %eax
    jne Lcseo_no
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq %rsi, %r12
    movl $1, OFF_CS_HASERR(%rbx)
    leaq OFF_CS_ERR(%rbx), %rdi
    movq OFF_JVAL_STR(%r12), %rsi
    movq (OFF_JVAL_STR + 8)(%r12), %rdx
    call pm_buf_set
    movl $1, %eax
    popq %r13
    popq %r12
    popq %rbx
    ret
Lcseo_obj:
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $16, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movl $1, OFF_CS_HASERR(%rbx)
    movl $CS_ERR_OBJ_KEYS, %edi
    call pm_sp
    movq %rax, %r13
Lcseo_kl:
    cmpb $0, (%r13)
    je Lcseo_yes
    movq %r12, %rdi
    movq %r13, %rsi
    movq %rsp, %rdx
    call pm_json_get_str
    testl %eax, %eax
    jnz Lcseo_set
    movq %r13, %rdi
    call pm_cstr_next
    movq %rax, %r13
    jmp Lcseo_kl
Lcseo_set:
    leaq OFF_CS_ERR(%rbx), %rdi
    movq 0(%rsp), %rsi
    movq 8(%rsp), %rdx
    call pm_buf_set
Lcseo_yes:
    movl $1, %eax
    addq $16, %rsp
    popq %r13
    popq %r12
    popq %rbx
    ret
Lcseo_no:
    xorl %eax, %eax
    ret

.globl pm_cl_make_err
.type pm_cl_make_err, @function
.p2align 4
pm_cl_make_err:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq %rsi, %r12
    movl $CS_EMPTY, %edi
    call pm_sp
    movq %rbx, %rdi
    movq %rax, %rsi
    movl $3, %edx
    call pm_msg_assistant
    movq %r12, %rdi
    call strdup@PLT
    movq %rax, OFF_MSG_ERRMSG(%rbx)
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_cl_make_err_id
.type pm_cl_make_err_id, @function
.p2align 4
pm_cl_make_err_id:
    pushq %rbx
    movq %rdi, %rbx
    movl %esi, %edi
    call pm_sp
    movq %rbx, %rdi
    movq %rax, %rsi
    popq %rbx
    jmp pm_cl_make_err

.globl pm_cl_err_cfg_id
.type pm_cl_err_cfg_id, @function
.p2align 4
pm_cl_err_cfg_id:
    movl $CS_ERR_VAL_LONG, %eax
    movl $CS_ERR_CRLF, %edx
    cmpl $-2, %edi
    cmovel %edx, %eax
    ret

.globl pm_cl_resolve_model
.type pm_cl_resolve_model, @function
.p2align 4
pm_cl_resolve_model:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movl %esi, %r12d
    movl $4096, %r13d
    testq %rbx, %rbx
    jz Lcrm_env
    movl OFF_PCFG_MAXTOK(%rbx), %eax
    testl %eax, %eax
    cmovnel %eax, %r13d
    movq OFF_PCFG_MODEL(%rbx), %rax
    testq %rax, %rax
    jz Lcrm_env
    cmpb $0, (%rax)
    jne Lcrm_done
Lcrm_env:
    movl $CS_ENV_MOD, %edi
    call pm_senv
    testq %rax, %rax
    jz Lcrm_def
    cmpb $0, (%rax)
    jne Lcrm_done
Lcrm_def:
    movl %r12d, %edi
    call pm_sp
Lcrm_done:
    movl %r13d, %edx
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_cl_hdr_kv
.type pm_cl_hdr_kv, @function
.p2align 4
pm_cl_hdr_kv:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq %rcx, %r12
    call pm_bcs_cstr
    movq OFF_BUF_DATA(%rbx), %rax
    movq %rax, (%r12)
    leaq 8(%r12), %rax
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_cl_abort_if
.type pm_cl_abort_if, @function
.p2align 4
pm_cl_abort_if:
    testq %rsi, %rsi
    jz Lcai_no
    movzbl (%rsi), %eax
    testl %eax, %eax
    jz Lcai_no
    pushq %rbx
    movq %rdi, %rbx
    movl $CS_EMPTY, %edi
    call pm_sp
    movq %rbx, %rdi
    movq %rax, %rsi
    movl $4, %edx
    call pm_msg_assistant
    movl $1, %eax
    popq %rbx
    ret
Lcai_no:
    xorl %eax, %eax
    ret

.globl pm_cl_emit_img
.type pm_cl_emit_img, @function
.p2align 4
pm_cl_emit_img:
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $64, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movl %edx, %r13d
    movq %rsp, %rdi
    movl $1024, %esi
    call pm_buf_init
    movq %r12, %rdi
    movq %rsp, %rsi
    leaq 24(%rsp), %rdx
    call pm_load_image_b64
    testl %eax, %eax
    jnz Lcei_fail
    movl $CS_PNG, %eax
    movl $CS_JPEG, %edx
    cmpl $0, 24(%rsp)
    cmovnel %edx, %eax
    movq %rax, 32(%rsp)
    movq 0(%rsp), %rax
    movq 8(%rsp), %rdx
    movq %rax, 40(%rsp)
    movq %rdx, 48(%rsp)
    movq %rbx, %rdi
    movl %r13d, %esi
    leaq 32(%rsp), %rdx
    call pm_jemit
    xorl %r12d, %r12d
    jmp Lcei_end
Lcei_fail:
    movl $1, %r12d
Lcei_end:
    movq %rsp, %rdi
    call pm_buf_free
    movl %r12d, %eax
    addq $64, %rsp
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_cl_url_base
.type pm_cl_url_base, @function
.p2align 4
pm_cl_url_base:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movl %edx, %r12d
    movl %ecx, %r13d
    testq %rsi, %rsi
    jz Lcub_env
    movq OFF_PCFG_URL(%rsi), %rax
    testq %rax, %rax
    jz Lcub_env
    cmpb $0, (%rax)
    jne Lcub_app
Lcub_env:
    testl %r12d, %r12d
    jz Lcub_def
    movl %r12d, %edi
    call pm_senv
    testq %rax, %rax
    jz Lcub_def
    cmpb $0, (%rax)
    jne Lcub_app
Lcub_def:
    movl %r13d, %edi
    call pm_sp
Lcub_app:
    movq %rbx, %rdi
    movq %rax, %rsi
    call pm_buf_append_cstr
    movq %rbx, %rdi
    call pm_buf_strip_slash
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_cl_http_post
.type pm_cl_http_post, @function
.p2align 4
pm_cl_http_post:
    pushq %rbp
    movq %rsp, %rbp
    subq $32, %rsp
    movq 16(%rbp), %r10
    movq 24(%rbp), %r11
    movq $0, (%r10)
    movb $0, (%r11)
    movq %r9, 0(%rsp)
    movq %r10, 8(%rsp)
    movq %r11, 16(%rsp)
    movq $256, 24(%rsp)
    movq %r8, %r9
    movq %rcx, %r8
    movq OFF_BUF_LEN(%rdx), %rcx
    movq OFF_BUF_DATA(%rdx), %rdx
    call pm_http_stream
    leave
    ret

.globl pm_cl_handle_sse_json
.type pm_cl_handle_sse_json, @function
.p2align 4
pm_cl_handle_sse_json:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    movq %rdi, %rbx
    movq %rdx, %r12
    movq OFF_SSEV_DATA(%rsi), %r13
    movq OFF_SSEV_LEN(%rsi), %r14
    testq %r13, %r13
    jz Lchsj_d
    testq %r14, %r14
    jz Lchsj_d
    incl OFF_CS_EVCNT(%rbx)
    movq %r13, %rdi
    movq %r14, %rsi
    movl $CS_DONE, %edx
    call pm_seq
    testl %eax, %eax
    jnz Lchsj_d
    movq %rbx, %rdi
    movq %r13, %rsi
    movq %r14, %rdx
    call pm_cl_parse_json
    testq %rax, %rax
    jnz Lchsj_ok
    movq %rbx, %rdi
    movl $CS_ERR_BADJSON, %esi
    call pm_cl_set_err_id
    jmp Lchsj_d
Lchsj_ok:
    movq %rbx, %rdi
    movq %rax, %rsi
    call *%r12
Lchsj_d:
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_cl_sse_drain
.type pm_cl_sse_drain, @function
.p2align 4
pm_cl_sse_drain:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rcx, %r14
    xorl %r15d, %r15d
Lcsd_l:
    cmpq %r13, %r15
    jae Lcsd_d
    leaq (%r15,%r15,2), %rbp
    leaq (%r12,%rbp,8), %rbp
    movq %rbx, %rdi
    movq %rbp, %rsi
    call *%r14
    movq %rbp, %rdi
    call pm_sse_event_free
    incq %r15
    jmp Lcsd_l
Lcsd_d:
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_cl_sse_on_bytes
.type pm_cl_sse_on_bytes, @function
.p2align 4
pm_cl_sse_on_bytes:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $1544, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rcx, %r14
    movq OFF_CS_SIG(%r13), %rax
    testq %rax, %rax
    jz Lcsob_noab
    movzbl (%rax), %eax
    testl %eax, %eax
    jnz Lcsob_ab
Lcsob_noab:
    testq %r12, %r12
    jz Lcsob_ok
    cmpq $0x400000, (OFF_CS_RAW + OFF_BUF_LEN)(%r13)
    jae Lcsob_sse
    leaq OFF_CS_RAW(%r13), %rdi
    movq %rbx, %rsi
    movq %r12, %rdx
    call pm_buf_append
Lcsob_sse:
    xorl %r15d, %r15d
Lcsob_slice:
    cmpq %r12, %r15
    jae Lcsob_chkab
    movq %r12, %rbp
    subq %r15, %rbp
    movl $256, %eax
    cmpq %rax, %rbp
    cmovaq %rax, %rbp
    leaq OFF_CS_SSE(%r13), %rdi
    leaq (%rbx,%r15), %rsi
    movq %rbp, %rdx
    movq %rsp, %rcx
    movl $64, %r8d
    call pm_sse_push
    movq %r13, %rdi
    movq %rsp, %rsi
    movq %rax, %rdx
    movq %r14, %rcx
    call pm_cl_sse_drain
    addq %rbp, %r15
    jmp Lcsob_slice
Lcsob_chkab:
    movq OFF_CS_SIG(%r13), %rax
    testq %rax, %rax
    jz Lcsob_ok
    movzbl (%rax), %eax
    testl %eax, %eax
    jz Lcsob_ok
Lcsob_ab:
    movl $1, %eax
    jmp Lcsob_end
Lcsob_ok:
    xorl %eax, %eax
Lcsob_end:
    addq $1544, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_cl_sse_end
.type pm_cl_sse_end, @function
.p2align 4
pm_cl_sse_end:
    pushq %rbx
    pushq %r12
    subq $376, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    leaq OFF_CS_SSE(%rbx), %rdi
    movq %rsp, %rsi
    movl $15, %edx
    call pm_sse_end
    movq %rbx, %rdi
    movq %rsp, %rsi
    movq %rax, %rdx
    movq %r12, %rcx
    call pm_cl_sse_drain
    addq $376, %rsp
    popq %r12
    popq %rbx
    ret

.globl pm_cl_emit_http_err
.type pm_cl_emit_http_err, @function
.p2align 4
pm_cl_emit_http_err:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $48, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movl %edx, %r13d
    movq %rcx, %r14
    movq %r8, %r15
    movq %rsp, %rdi
    movl $256, %esi
    call pm_buf_init
    testq %r14, %r14
    jz Lceh_tr
    leaq -200(%r14), %rax
    cmpq $100, %rax
    jb Lceh_tr
    movq %r14, 32(%rsp)
    movq %rsp, %rdi
    movl $RS_SCR_HTTP_ERR, %esi
    leaq 32(%rsp), %rdx
    call pm_jemit
    jmp Lceh_body
Lceh_tr:
    testl %r13d, %r13d
    jz Lceh_body
    testq %r15, %r15
    jz Lceh_tr_def
    cmpb $0, (%r15)
    je Lceh_tr_def
    movq %rsp, %rdi
    movq %r15, %rsi
    call pm_buf_append_cstr
    cmpq $0, (OFF_CS_ERR + OFF_BUF_LEN)(%r12)
    je Lceh_emit
    movq %rsp, %rdi
    movl $CS_COLSP, %esi
    call pm_bcs
    jmp Lceh_body
Lceh_tr_def:
    movq %rsp, %rdi
    movl $RS_ERR_HTTP, %esi
    call pm_bcs
    jmp Lceh_emit
Lceh_body:
    movq (OFF_CS_ERR + OFF_BUF_DATA)(%r12), %rsi
    movq (OFF_CS_ERR + OFF_BUF_LEN)(%r12), %rdx
    testq %rdx, %rdx
    jnz Lceh_app
    movq (OFF_CS_RAW + OFF_BUF_DATA)(%r12), %rsi
    movq (OFF_CS_RAW + OFF_BUF_LEN)(%r12), %rdx
    testq %rdx, %rdx
    jz Lceh_emit
    movl $240, %eax
    cmpq %rax, %rdx
    cmovaq %rax, %rdx
Lceh_app:
    movq %rsp, %rdi
    call pm_buf_append
Lceh_emit:
    movq %rbx, %rdi
    movq OFF_BUF_DATA(%rsp), %rsi
    call pm_cl_make_err
    movq %rsp, %rdi
    call pm_buf_free
    addq $48, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_cl_finish
.type pm_cl_finish, @function
.p2align 4
pm_cl_finish:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    movq %rdi, %rbx
    movq %rsi, %r12
    movl %edx, %r13d
    movq %rcx, %r14
    movq %r8, %r15
    movq %rbx, %rdi
    movq OFF_CS_SIG(%r12), %rsi
    call pm_cl_abort_if
    testl %eax, %eax
    jnz Lcf_ret
    testl %r13d, %r13d
    jnz Lcf_err
    leaq -200(%r14), %rax
    cmpq $100, %rax
    jae Lcf_err
    cmpl $0, OFF_CS_HASERR(%r12)
    jne Lcf_err
    cmpl $0, OFF_CS_GOTFIN(%r12)
    jne Lcf_ok
    cmpq $0, (OFF_CS_ERR + OFF_BUF_LEN)(%r12)
    jne Lcf_err
    leaq OFF_CS_ERR(%r12), %rdi
    movl $CS_ERR_NOTERM, %esi
    call pm_bcs
Lcf_err:
    movq %rbx, %rdi
    movq %r12, %rsi
    movl %r13d, %edx
    movq %r14, %rcx
    movq %r15, %r8
    call pm_cl_emit_http_err
    jmp Lcf_ret
Lcf_ok:
    movq %rbx, %rdi
    movq %r12, %rsi
    xorl %edx, %edx
    call pm_cl_build_msg
Lcf_ret:
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_cl_build_msg
.type pm_cl_build_msg, @function
.p2align 4
pm_cl_build_msg:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $40, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movl %edx, 0(%rsp)
    movl OFF_CS_TCCNT(%r12), %eax
    movq %rax, 8(%rsp)
    movl $CS_EMPTY, %edi
    call pm_sp
    movq %rax, %r13
    movl $CS_EOBJ, %edi
    call pm_sp
    movq %rax, 24(%rsp)
    movq (OFF_CS_TEXT + OFF_BUF_DATA)(%r12), %rsi
    testq %rsi, %rsi
    cmovzq %r13, %rsi
    movq %rbx, %rdi
    movl OFF_CS_STOP(%r12), %edx
    call pm_msg_assistant
    movq OFF_CS_SLOTS(%r12), %r14
    testq %r14, %r14
    jz Lcbm_usg
    xorl %r15d, %r15d
    movl $0, 16(%rsp)
Lcbm_tc:
    cmpq 8(%rsp), %r15
    jae Lcbm_tc_stop
    imulq $SZ_CTC, %r15, %rbp
    addq %r14, %rbp
    cmpq $0, OFF_CTC_ACT(%rbp)
    je Lcbm_tcn
    cmpl $0, 0(%rsp)
    je Lcbm_tc_add
    cmpl $0, 4(%rbp)
    je Lcbm_tcn
Lcbm_tc_add:
    movl $1, 16(%rsp)
    movq (OFF_CTC_ID + OFF_BUF_DATA)(%rbp), %rsi
    cmpq $0, (OFF_CTC_ID + OFF_BUF_LEN)(%rbp)
    cmoveq %r13, %rsi
    movq (OFF_CTC_NAME + OFF_BUF_DATA)(%rbp), %rdx
    cmpq $0, (OFF_CTC_NAME + OFF_BUF_LEN)(%rbp)
    cmoveq %r13, %rdx
    movq (OFF_CTC_ARGS + OFF_BUF_DATA)(%rbp), %rcx
    cmpq $0, (OFF_CTC_ARGS + OFF_BUF_LEN)(%rbp)
    cmoveq 24(%rsp), %rcx
    movq %rbx, %rdi
    call pm_msg_add_tool_call
Lcbm_tcn:
    incq %r15
    jmp Lcbm_tc
Lcbm_tc_stop:
    movl 16(%rsp), %eax
    testl %eax, %eax
    jz Lcbm_usg
    cmpl $0, OFF_MSG_STOP(%rbx)
    jne Lcbm_usg
    movl %eax, OFF_MSG_STOP(%rbx)
Lcbm_usg:
    movq (OFF_CS_USAGE + OFF_USG_IN)(%r12), %rax
    movq (OFF_CS_USAGE + OFF_USG_OUT)(%r12), %rdx
    movq (OFF_CS_USAGE + OFF_USG_CR)(%r12), %rcx
    movq (OFF_CS_USAGE + OFF_USG_CW)(%r12), %r8
    movq (OFF_CS_USAGE + OFF_USG_TOT)(%r12), %r9
    testq %r9, %r9
    jnz Lcbm_usg_st
    leaq (%rax,%rdx), %r9
    addq %rcx, %r9
    addq %r8, %r9
Lcbm_usg_st:
    movq %rax, (OFF_MSG_USAGE + OFF_USG_IN)(%rbx)
    movq %rdx, (OFF_MSG_USAGE + OFF_USG_OUT)(%rbx)
    movq %rcx, (OFF_MSG_USAGE + OFF_USG_CR)(%rbx)
    movq %r8, (OFF_MSG_USAGE + OFF_USG_CW)(%rbx)
    movq %r9, (OFF_MSG_USAGE + OFF_USG_TOT)(%rbx)
    addq $40, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_cl_parse_raw_if
.type pm_cl_parse_raw_if, @function
.p2align 4
pm_cl_parse_raw_if:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq %rcx, %r12
    testl %esi, %esi
    jnz Lcpri_d
    leaq -200(%rdx), %rax
    cmpq $100, %rax
    jae Lcpri_go
    testl %r8d, %r8d
    jz Lcpri_d
    cmpl $0, OFF_CS_HASERR(%rbx)
    jne Lcpri_d
    cmpl $0, OFF_CS_EVCNT(%rbx)
    jne Lcpri_d
Lcpri_go:
    movq (OFF_CS_RAW + OFF_BUF_DATA)(%rbx), %rsi
    movq (OFF_CS_RAW + OFF_BUF_LEN)(%rbx), %rdx
    testq %rsi, %rsi
    jz Lcpri_d
    testq %rdx, %rdx
    jz Lcpri_d
    movq %rbx, %rdi
    call pm_cl_parse_json
    testq %rax, %rax
    jz Lcpri_d
    movq %rbx, %rdi
    movq %rax, %rsi
    call *%r12
Lcpri_d:
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_cl_check_err_fields
.type pm_cl_check_err_fields, @function
.p2align 4
pm_cl_check_err_fields:
    testq %rsi, %rsi
    jz Lccef_no
    cmpl $5, OFF_JVAL_TYPE(%rsi)
    jne Lccef_no
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %r12, %rdi
    movl $CS_K_ERROR, %esi
    call pm_jog
    movq %rbx, %rdi
    movq %rax, %rsi
    call pm_cl_set_err_obj
    testl %eax, %eax
    jnz Lccef_yes
    movq %r12, %rdi
    movl $CS_K_DETAIL, %esi
    call pm_jog
    movq %rbx, %rdi
    movq %rax, %rsi
    call pm_cl_set_err_obj
    testl %eax, %eax
    jnz Lccef_yes
    xorl %eax, %eax
    popq %r13
    popq %r12
    popq %rbx
    ret
Lccef_yes:
    movl $1, %eax
    popq %r13
    popq %r12
    popq %rbx
    ret
Lccef_no:
    movl $1, %eax
    ret

.globl pm_cl_get_env_id
.type pm_cl_get_env_id, @function
.p2align 4
pm_cl_get_env_id:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq %rdx, %r12
    movq %rcx, %r13
    movl %esi, %edi
    call pm_sp
    movq %rbx, %rdi
    movq %rax, %rsi
    movq %r12, %rdx
    movq %r13, %rcx
    popq %r13
    popq %r12
    popq %rbx
    jmp pm_cl_get_env_checked

.globl pm_cl_get_env_checked
.type pm_cl_get_env_checked, @function
.p2align 4
pm_cl_get_env_checked:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdx, %rbx
    movq %rcx, %r12
    testq %rbx, %rbx
    jz Lcgec_0
    testq %r12, %r12
    jz Lcgec_0
    movb $0, (%rbx)
    call pm_auth_get_env
    movl %eax, %r13d
    testl %r13d, %r13d
    jz Lcgec_0
    leaq -1(%r12), %rax
    cmpq %rax, %r13
    jae Lcgec_long
    movq %rbx, %rdi
    call pm_has_crlf
    testl %eax, %eax
    jnz Lcgec_crlf
    movl %r13d, %eax
    popq %r13
    popq %r12
    popq %rbx
    ret
Lcgec_long:
    movl $-1, %eax
    jmp Lcgec_clr
Lcgec_crlf:
    movl $-2, %eax
Lcgec_clr:
    movb $0, (%rbx)
    popq %r13
    popq %r12
    popq %rbx
    ret
Lcgec_0:
    xorl %eax, %eax
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_cl_resolve_key
.type pm_cl_resolve_key, @function
.p2align 4
pm_cl_resolve_key:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %rdi, %rbx
    movl %esi, %r12d
    movq %rdx, %r13
    movq %rcx, %r14
    testq %r13, %r13
    jz Lcrk_0
    testq %r14, %r14
    jz Lcrk_0
    movb $0, (%r13)
    testq %rbx, %rbx
    jz Lcrk_chk_def_env
    movq OFF_PCFG_KEYENV(%rbx), %rax
    testq %rax, %rax
    jz Lcrk_chk_def_env
    cmpb $0, (%rax)
    je Lcrk_chk_def_env
    movq %rax, %rdi
    call getenv@PLT
    jmp Lcrk_chk_len
Lcrk_chk_def_env:
    testl %r12d, %r12d
    jz Lcrk_cat
    movl %r12d, %edi
    call pm_senv
Lcrk_chk_len:
    testq %rax, %rax
    jz Lcrk_cat
    movq %rax, %rdi
    call strlen@PLT
    cmpq %r14, %rax
    jae Lcrk_too_long
Lcrk_cat:
    testq %rbx, %rbx
    jz Lcrk_def
    movq %rbx, %rdi
    movq %r13, %rsi
    movq %r14, %rdx
    call pm_catalog_resolve_key
    movl %eax, %r15d
    testl %r15d, %r15d
    jz Lcrk_fb
    leaq -1(%r14), %rax
    cmpq %rax, %r15
    jae Lcrk_too_long
    movq %r13, %rdi
    call pm_has_crlf
    testl %eax, %eax
    jnz Lcrk_crlf
    movl %r15d, %eax
    jmp Lcrk_ret
Lcrk_fb:
    movq OFF_PCFG_KEYENV(%rbx), %rax
    testq %rax, %rax
    jz Lcrk_def
    cmpb $0, (%rax)
    je Lcrk_def
    movq %rax, %rdi
    call getenv@PLT
    jmp Lcrk_copy_chk
Lcrk_def:
    testl %r12d, %r12d
    jz Lcrk_0
    movl %r12d, %edi
    call pm_senv
Lcrk_copy_chk:
    testq %rax, %rax
    jz Lcrk_0
    movq %rax, %rbp
    cmpb $0, (%rbp)
    je Lcrk_0
    movq %rbp, %rdi
    call strlen@PLT
    cmpq %r14, %rax
    jae Lcrk_too_long
    movq %rax, %r15
    movq %rbp, %rdi
    call pm_has_crlf
    testl %eax, %eax
    jnz Lcrk_crlf
    movq %r13, %rdi
    movq %rbp, %rsi
    leaq 1(%r15), %rdx
    call memcpy@PLT
    movl %r15d, %eax
    jmp Lcrk_ret
Lcrk_too_long:
    movl $-1, %eax
    jmp Lcrk_clr
Lcrk_crlf:
    movl $-2, %eax
Lcrk_clr:
    movb $0, (%r13)
    jmp Lcrk_ret
Lcrk_0:
    xorl %eax, %eax
Lcrk_ret:
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_g_valid_b64_sig:
    testq %rdi, %rdi
    jz Lgvbs_no
    testq %rsi, %rsi
    jz Lgvbs_no
    testq $3, %rsi
    jnz Lgvbs_no
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movq %rsi, %r12
    xorl %r13d, %r13d
Lgvbs_l:
    cmpq %r12, %r13
    jae Lgvbs_yes
    movzbl (%rbx,%r13), %r14d
    movl %r14d, %edi
    call pm_is_alnum
    testl %eax, %eax
    jnz Lgvbs_nx
    cmpl $0x2b, %r14d
    je Lgvbs_nx
    cmpl $0x2f, %r14d
    je Lgvbs_nx
    cmpl $0x3d, %r14d
    jne Lgvbs_no2
Lgvbs_nx:
    incq %r13
    jmp Lgvbs_l
Lgvbs_yes:
    movl $1, %eax
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lgvbs_no2:
    xorl %eax, %eax
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lgvbs_no:
    xorl %eax, %eax
    ret

.p2align 4
l_g_tsig_lock:
    leaq Lg_tsig_lock(%rip), %rcx
    movl $1, %edx
Lgtl_spin:
    xorl %eax, %eax
    lock cmpxchgl %edx, (%rcx)
    jz Lgtl_done
    pause
    jmp Lgtl_spin
Lgtl_done:
    ret

.p2align 4
l_g_tsig_unlock:
    movl $0, Lg_tsig_lock(%rip)
    ret

.p2align 4
l_g_tsig_find:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    leaq Lg_tsig_ring(%rip), %r12
    xorl %r13d, %r13d
Lgtf_l:
    cmpq $CL_TSIG_CAP, %r13
    jae Lgtf_no
    movq %r13, %r14
    shlq $4, %r14
    addq %r12, %r14
    movq (%r14), %rdi
    testq %rdi, %rdi
    jz Lgtf_nx
    movq %rbx, %rsi
    call strcmp@PLT
    testl %eax, %eax
    jz Lgtf_hit
Lgtf_nx:
    incq %r13
    jmp Lgtf_l
Lgtf_hit:
    movq %r14, %rax
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lgtf_no:
    xorl %eax, %eax
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_g_tsig_put:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rcx, %r14
    testq %rbx, %rbx
    jz Lgtp_ret
    testq %r12, %r12
    jz Lgtp_ret
    movq %r13, %rdi
    movq %r14, %rsi
    call l_g_valid_b64_sig
    testl %eax, %eax
    jz Lgtp_ret
    movq %rbx, %rdi
    movq %r12, %rsi
    call strndup@PLT
    movq %rax, %r15
    testq %r15, %r15
    jz Lgtp_ret
    movq %r13, %rdi
    movq %r14, %rsi
    call strndup@PLT
    movq %rax, %rbp
    testq %rbp, %rbp
    jz Lgtp_f1
    call l_g_tsig_lock
    movq %r15, %rdi
    call l_g_tsig_find
    testq %rax, %rax
    jz Lgtp_ins
    movq %rax, %rbx
    movq 8(%rbx), %rdi
    call free@PLT
    movq %rbp, 8(%rbx)
    call l_g_tsig_unlock
    jmp Lgtp_f1
Lgtp_ins:
    leaq Lg_tsig_ring(%rip), %rbx
    movl Lg_tsig_idx(%rip), %eax
    movl %eax, %edx
    andl $(CL_TSIG_CAP - 1), %edx
    incl %eax
    movl %eax, Lg_tsig_idx(%rip)
    shlq $4, %rdx
    addq %rdx, %rbx
    movq 0(%rbx), %rdi
    call free@PLT
    movq 8(%rbx), %rdi
    call free@PLT
    movq %r15, 0(%rbx)
    movq %rbp, 8(%rbx)
    call l_g_tsig_unlock
    jmp Lgtp_ret
Lgtp_f1:
    movq %r15, %rdi
    call free@PLT
Lgtp_ret:
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_g_tsig_get:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq %rsi, %r12
    testq %rbx, %rbx
    jz Lgtg_no
    cmpb $0, (%rbx)
    je Lgtg_no
    call l_g_tsig_lock
    movq %rbx, %rdi
    call l_g_tsig_find
    xorl %r13d, %r13d
    testq %rax, %rax
    jz Lgtg_ul
    movq 8(%rax), %rsi
    testq %rsi, %rsi
    jz Lgtg_ul
    movq %r12, %rdi
    call pm_buf_append_cstr
    movl $1, %r13d
Lgtg_ul:
    call l_g_tsig_unlock
    movl %r13d, %eax
    popq %r13
    popq %r12
    popq %rbx
    ret
Lgtg_no:
    xorl %eax, %eax
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
l_g_req_tcid:
    testq %rdi, %rdi
    jz Lgrt_no
    pushq %rbx
    movq %rdi, %rbx
    movl $CS_G_TCID_PFX, %edi
    call pm_sp
    xorl %ecx, %ecx
Lgrt_next:
    cmpb $0, (%rax)
    je Lgrt_no2
    xorl %edx, %edx
Lgrt_cmp:
    movzbl (%rax,%rdx), %r8d
    testl %r8d, %r8d
    jz Lgrt_hit
    movzbl (%rbx,%rdx), %r9d
    cmpl %r9d, %r8d
    jne Lgrt_sk
    incq %rdx
    jmp Lgrt_cmp
Lgrt_sk:
    movzbl (%rax), %r8d
    incq %rax
    testl %r8d, %r8d
    jnz Lgrt_sk
    incl %ecx
    jmp Lgrt_next
Lgrt_hit:
    cmpl $2, %ecx
    jb Lgrt_yes
    leaq (%rbx,%rdx), %rsi
    movzbl 0(%rsi), %eax
    subl $0x30, %eax
    cmpl $10, %eax
    jae Lgrt_no2
    cmpl $3, %eax
    jae Lgrt_yes
    movzbl 1(%rsi), %eax
    subl $0x30, %eax
    cmpl $10, %eax
    jb Lgrt_yes
Lgrt_no2:
    xorl %eax, %eax
    popq %rbx
    ret
Lgrt_yes:
    movl $1, %eax
    popq %rbx
    ret
Lgrt_no:
    xorl %eax, %eax
    ret

.p2align 4
l_g_is_placeholder_key:
    testq %rdi, %rdi
    jz Lgpk_yes
    cmpb $0, (%rdi)
    je Lgpk_yes
    pushq %rbx
    movq %rdi, %rbx
    movl $CS_V_MARKER, %esi
    call pm_scmp
    testl %eax, %eax
    jz Lgpk_yes2
    cmpb $0x3c, (%rbx)
    jne Lgpk_no2
    movq %rbx, %rdi
    call strlen@PLT
    cmpq $2, %rax
    jb Lgpk_no2
    cmpb $0x3e, -1(%rbx,%rax)
    je Lgpk_yes2
Lgpk_no2:
    xorl %eax, %eax
    popq %rbx
    ret
Lgpk_yes2:
    movl $1, %eax
    popq %rbx
    ret
Lgpk_yes:
    movl $1, %eax
    ret

.p2align 4
l_g_has_api_ver:
    pushq %rbx
    movq %rdi, %rbx
    movl $CS_V_P_V1, %esi
    call pm_sstrstr
    testq %rax, %rax
    jnz Lghv_yes
    movq %rbx, %rdi
    movl $CS_V_P_V1B, %esi
    call pm_sstrstr
    testq %rax, %rax
    setne %al
    movzbl %al, %eax
    popq %rbx
    ret
Lghv_yes:
    movl $1, %eax
    popq %rbx
    ret

.p2align 4
l_g_opt_tcid:
    testl %esi, %esi
    jz Lgot_r
    testq %rdx, %rdx
    jz Lgot_r
    cmpb $0, (%rdx)
    je Lgot_r
    pushq %rbx
    subq $80, %rsp
    movq %rdi, %rbx
    movq %rdx, %rdi
    movq %rsp, %rsi
    call pm_cl_san_tcid
    movq %rbx, %rdi
    movl $CS_G_J_PFC_ID, %esi
    movq %rsp, %rdx
    call pm_bkv
    addq $80, %rsp
    popq %rbx
Lgot_r:
    ret

.p2align 4
l_g_build_body:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $232, %rsp
    movq %rdi, %rbx
    movq %rsi, 192(%rsp)
    movq %rdx, %r12
    movq %rcx, %r13
    movl %r9d, %eax
    movq %rax, 104(%rsp)
    movq %r8, %rdi
    call l_g_req_tcid
    movl %eax, 96(%rsp)
    movq %rbx, %rdi
    movl $0x7b, %esi
    call pm_buf_append_char
    movq %rsp, %rdi
    movl $128, %esi
    call pm_buf_init
    movq %rsp, %rdi
    movq 192(%rsp), %rsi
    movq %r12, %rdx
    movq %r13, %rcx
    call pm_collect_sys
    movq 8(%rsp), %rcx
    testq %rcx, %rcx
    jz Lgbb_sys_fr
    movq %rbx, %rdi
    movl $CS_G_J_SYS, %esi
    movq 0(%rsp), %rdx
    call pm_bkvn
    movq %rbx, %rdi
    movl $CS_G_J_SYS_END, %esi
    call pm_bcs
Lgbb_sys_fr:
    movq %rsp, %rdi
    call pm_buf_free
    movq %r12, %rdi
    movq %r13, %rsi
    leaq 64(%rsp), %rdx
    call pm_cl_find_img_user
    movq %rax, 72(%rsp)
    movq %rbx, %rdi
    movl $CS_G_J_CONT0, %esi
    call pm_bcs
    movq $0, 32(%rsp)
    xorl %r14d, %r14d
Lgbb_mloop:
    cmpq %r13, %r14
    jae Lgbb_mend
    imulq $SZ_PM_MSG, %r14, %r15
    addq %r12, %r15
    movl OFF_MSG_ROLE(%r15), %eax
    cmpl $1, %eax
    je Lgbb_user
    cmpl $2, %eax
    je Lgbb_asst
    cmpl $3, %eax
    je Lgbb_tr
    incq %r14
    jmp Lgbb_mloop
Lgbb_user:
    movq %rbx, %rdi
    leaq 32(%rsp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $CS_G_J_U0, %esi
    call pm_bcs
    movq %rbx, %rdi
    movl $CS_G_J_PTXT, %esi
    movq OFF_MSG_TEXT(%r15), %rdx
    movq OFF_MSG_TEXT_LEN(%r15), %rcx
    call pm_bkvn
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    cmpq 64(%rsp), %r15
    jne Lgbb_u_close
    movq %rbx, %rdi
    movq 72(%rsp), %rsi
    movl $CS_SCR_G_IMG, %edx
    call pm_cl_emit_img
    testl %eax, %eax
    jnz Lgbb_ret
Lgbb_u_close:
    movq %rbx, %rdi
    movl $CS_G_J_ARR_END, %esi
    call pm_bcs
    incq %r14
    jmp Lgbb_mloop
Lgbb_asst:
    movq OFF_MSG_TC_CNT(%r15), %rax
    movq %rax, 200(%rsp)
    testq %rax, %rax
    jnz Lgbb_a_go
    cmpq $0, OFF_MSG_TEXT_LEN(%r15)
    je Lgbb_a_skip
Lgbb_a_go:
    movq %rbx, %rdi
    leaq 32(%rsp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $CS_G_J_M0, %esi
    call pm_bcs
    movq $0, 40(%rsp)
    movq OFF_MSG_TEXT(%r15), %rdx
    movq OFF_MSG_TEXT_LEN(%r15), %rcx
    testq %rdx, %rdx
    jz Lgbb_a_tcs
    testq %rcx, %rcx
    jz Lgbb_a_tcs
    movq %rbx, %rdi
    leaq 40(%rsp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $CS_G_J_PTXT, %esi
    movq OFF_MSG_TEXT(%r15), %rdx
    movq OFF_MSG_TEXT_LEN(%r15), %rcx
    call pm_bkvn
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
Lgbb_a_tcs:
    xorl %ebp, %ebp
Lgbb_a_tcl:
    cmpq 200(%rsp), %rbp
    jae Lgbb_a_end
    movq %rbx, %rdi
    leaq 40(%rsp), %rsi
    call pm_comma
    movq OFF_MSG_TCS(%r15), %rax
    movq %rbp, %rdx
    shlq $5, %rdx
    addq %rdx, %rax
    movq %rax, 48(%rsp)
    movq %rbx, %rdi
    movl $CS_G_J_PFC0, %esi
    movq OFF_TC_NAME(%rax), %rdx
    call pm_bkv
    movq %rbx, %rdi
    movl $CS_G_J_PFC_ARGS, %esi
    call pm_bcs
    movq 48(%rsp), %rax
    movq %rbx, %rdi
    movq OFF_TC_ARGS(%rax), %rsi
    movq OFF_TC_ARGS_LEN(%rax), %rdx
    call pm_append_raw_json
    movq 48(%rsp), %rax
    movq %rbx, %rdi
    movl 96(%rsp), %esi
    movq OFF_TC_ID(%rax), %rdx
    call l_g_opt_tcid
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    movq 48(%rsp), %rax
    cmpq $0, OFF_TC_ID(%rax)
    je Lgbb_a_notg
    movq %rsp, %rdi
    movl $128, %esi
    call pm_buf_init
    movq 48(%rsp), %rax
    movq OFF_TC_ID(%rax), %rdi
    movq %rsp, %rsi
    call l_g_tsig_get
    testl %eax, %eax
    jnz Lgbb_a_emittg
    movq 48(%rsp), %rax
    movq OFF_TC_ID(%rax), %rdi
    leaq 112(%rsp), %rsi
    call pm_cl_san_tcid
    leaq 112(%rsp), %rdi
    movq %rsp, %rsi
    call l_g_tsig_get
    testl %eax, %eax
    jz Lgbb_a_frtg
Lgbb_a_emittg:
    movq %rbx, %rdi
    movl $CS_G_J_TSIG, %esi
    movq 0(%rsp), %rdx
    movq 8(%rsp), %rcx
    call pm_bkvn
Lgbb_a_frtg:
    movq %rsp, %rdi
    call pm_buf_free
Lgbb_a_notg:
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    incq %rbp
    jmp Lgbb_a_tcl
Lgbb_a_end:
    movq %rbx, %rdi
    movl $CS_G_J_ARR_END, %esi
    call pm_bcs
Lgbb_a_skip:
    incq %r14
    jmp Lgbb_mloop
Lgbb_tr:
    movq %rbx, %rdi
    leaq 32(%rsp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $CS_G_J_U0, %esi
    call pm_bcs
    movq $0, 40(%rsp)
Lgbb_trl:
    cmpq %r13, %r14
    jae Lgbb_tre
    imulq $SZ_PM_MSG, %r14, %r15
    addq %r12, %r15
    cmpl $3, OFF_MSG_ROLE(%r15)
    jne Lgbb_tre
    movq %rbx, %rdi
    leaq 40(%rsp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $CS_G_J_PFR0, %esi
    movq OFF_MSG_TNAME(%r15), %rdx
    call pm_bkv
    movl $CS_G_J_PFR_OUT, %esi
    movl $CS_G_J_PFR_ERR, %eax
    cmpb $0, OFF_MSG_IS_ERR(%r15)
    cmovnel %eax, %esi
    movq %rbx, %rdi
    movq OFF_MSG_TEXT(%r15), %rdx
    movq OFF_MSG_TEXT_LEN(%r15), %rcx
    call pm_bkvn
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    movq %rbx, %rdi
    movl 96(%rsp), %esi
    movq OFF_MSG_TCID(%r15), %rdx
    call l_g_opt_tcid
    movq %rbx, %rdi
    movl $CS_G_J_CC, %esi
    call pm_bcs
    incq %r14
    jmp Lgbb_trl
Lgbb_tre:
    movq %rbx, %rdi
    movl $CS_G_J_ARR_END, %esi
    call pm_bcs
    jmp Lgbb_mloop
Lgbb_mend:
    movq %rbx, %rdi
    movl $0x5d, %esi
    call pm_buf_append_char
    movq %rbx, %rdi
    movq 192(%rsp), %rsi
    movl $TOOL_FMT_GOOGLE, %edx
    call pm_emit_tools_json
    movq %rbx, %rdi
    movl $CS_SCR_G_GEN, %esi
    leaq 104(%rsp), %rdx
    call pm_jemit
    xorl %eax, %eax
Lgbb_ret:
    addq $232, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_g_handle_obj:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $264, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    call pm_cl_check_err_fields
    testl %eax, %eax
    jnz Lgho_done
    movq %r12, %rdi
    movl $CS_K_PFEED, %esi
    call pm_jog
    testq %rax, %rax
    jz Lgho_cands
    movq %rax, %rdi
    movl $CS_K_BRSN, %esi
    leaq 16(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lgho_cands
    cmpq $0, 24(%rsp)
    je Lgho_cands
    movl $3, OFF_CS_STOP(%rbx)
    movq %rbx, %rdi
    movl $CS_G_ERR_BLK, %esi
    call pm_cl_set_err_id
    leaq OFF_CS_ERR(%rbx), %rdi
    movq 16(%rsp), %rsi
    movq 24(%rsp), %rdx
    call pm_buf_append
    jmp Lgho_done
Lgho_cands:
    movq %r12, %rdi
    movl $CS_K_CANDS, %esi
    call pm_jog
    testq %rax, %rax
    jz Lgho_usg
    cmpl $4, OFF_JVAL_TYPE(%rax)
    jne Lgho_usg
    movq OFF_JVAL_ARR_ITEMS(%rax), %rdx
    movq OFF_JVAL_ARR_COUNT(%rax), %rcx
    testq %rcx, %rcx
    jz Lgho_usg
    movq (%rdx), %rax
    testq %rax, %rax
    jz Lgho_usg
    movq %rax, 224(%rsp)
    movq %rax, %rdi
    movl $CS_K_CONTENT, %esi
    call pm_jog
    testq %rax, %rax
    jz Lgho_fin
    movq %rax, %rdi
    movl $CS_K_PARTS, %esi
    call pm_jog
    testq %rax, %rax
    jz Lgho_fin
    cmpl $4, OFF_JVAL_TYPE(%rax)
    jne Lgho_fin
    movq OFF_JVAL_ARR_ITEMS(%rax), %rdx
    movq OFF_JVAL_ARR_COUNT(%rax), %rcx
    movq %rdx, 232(%rsp)
    movq %rcx, 240(%rsp)
    xorl %r13d, %r13d
Lgho_ploop:
    cmpq 240(%rsp), %r13
    jae Lgho_fin
    movq 232(%rsp), %rax
    movq (%rax,%r13,8), %r14
    testq %r14, %r14
    jz Lgho_pnext
    movb $0, 0(%rsp)
    movq %r14, %rdi
    movl $CS_K_THOUGHT, %esi
    movq %rsp, %rdx
    call pm_jgb
    testl %eax, %eax
    jz Lgho_txt
    cmpb $0, 0(%rsp)
    jne Lgho_fc
Lgho_txt:
    movq %r14, %rdi
    movl $CS_K_TEXT, %esi
    leaq 16(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lgho_fc
    movq %rbx, %rdi
    movq 16(%rsp), %rsi
    movq 24(%rsp), %rdx
    call pm_cl_emit_text
Lgho_fc:
    movq %r14, %rdi
    movl $CS_K_FCALL, %esi
    call pm_jog
    testq %rax, %rax
    jz Lgho_pnext
    cmpl $5, OFF_JVAL_TYPE(%rax)
    jne Lgho_pnext
    movq %rax, %r15
    movl OFF_CS_TCCNT(%rbx), %eax
    movl %eax, 252(%rsp)
    movq %r15, %rdi
    movl $CS_K_NAME, %esi
    leaq 16(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jnz Lgho_fc_hasn
    movl $CS_EMPTY, %edi
    call pm_sp
    movq %rax, 16(%rsp)
    movq $0, 24(%rsp)
Lgho_fc_hasn:
    movq %r15, %rdi
    movl $CS_K_ID, %esi
    leaq 32(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lgho_fc_genid
    movq 32(%rsp), %rsi
    movq 40(%rsp), %rdx
    testq %rdx, %rdx
    jz Lgho_fc_genid
    movq %rbx, %rdi
    call pm_cl_slot_find_id
    testq %rax, %rax
    jz Lgho_fc_slot
Lgho_fc_genid:
    movl $1, %eax
    lock xaddl %eax, Lg_tc_seq(%rip)
    incl %eax
    movl %eax, 248(%rsp)
    call pm_now_ms
    movq %rax, 208(%rsp)
    movq 16(%rsp), %rsi
    movq 24(%rsp), %rdx
    movl $32, %eax
    cmpq %rax, %rdx
    cmovaq %rax, %rdx
    movq %rdx, 216(%rsp)
    leaq 128(%rsp), %rdi
    call memcpy@PLT
    movq 216(%rsp), %rax
    movb $0, 128(%rsp,%rax)
    movl $CS_G_TCID_FMT, %edi
    call pm_sp
    leaq 48(%rsp), %rdi
    movl $80, %esi
    movq %rax, %rdx
    leaq 128(%rsp), %rcx
    movq 208(%rsp), %r8
    movl 248(%rsp), %r9d
    xorl %eax, %eax
    call snprintf@PLT
    leaq 48(%rsp), %rdi
    call strlen@PLT
    leaq 48(%rsp), %rdx
    movq %rdx, 32(%rsp)
    movq %rax, 40(%rsp)
Lgho_fc_slot:
    movq %rbx, %rdi
    movl 252(%rsp), %esi
    call pm_cl_slot_get
    movq %rax, %rbp
    testq %rbp, %rbp
    jz Lgho_done
    leaq OFF_CTC_ID(%rbp), %rdi
    movq 32(%rsp), %rsi
    movq 40(%rsp), %rdx
    call pm_buf_append
    leaq OFF_CTC_NAME(%rbp), %rdi
    movq 16(%rsp), %rsi
    movq 24(%rsp), %rdx
    call pm_buf_append
    movq %r14, %rdi
    movl $CS_K_TSIG, %esi
    leaq 192(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lgho_fc_args
    movq 32(%rsp), %rdi
    movq 40(%rsp), %rsi
    movq 192(%rsp), %rdx
    movq 200(%rsp), %rcx
    call l_g_tsig_put
Lgho_fc_args:
    movq %r15, %rdi
    movl $CS_K_ARGS, %esi
    call pm_jog
    testq %rax, %rax
    jz Lgho_pnext
    movq %rax, %rdi
    leaq OFF_CTC_ARGS(%rbp), %rsi
    call pm_json_stringify
Lgho_pnext:
    incq %r13
    jmp Lgho_ploop
Lgho_fin:
    movq 224(%rsp), %rdi
    movl $CS_K_FINRSN, %esi
    leaq 16(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lgho_usg
    movl $1, OFF_CS_GOTFIN(%rbx)
    movq 16(%rsp), %r14
    movq 24(%rsp), %r15
    movq %r14, %rdi
    movq %r15, %rsi
    movl $CS_G_STOP_TBL, %edx
    call pm_str_table_match
    testl %eax, %eax
    jz Lgho_fin_set
    cmpl $1, %eax
    movl $2, %edx
    je Lgho_fin_st
    movl $3, OFF_CS_STOP(%rbx)
    movq %rbx, %rdi
    movl $CS_G_ERR_STOP, %esi
    call pm_cl_set_err_id
    leaq OFF_CS_ERR(%rbx), %rdi
    movq %r14, %rsi
    movq %r15, %rdx
    call pm_buf_append
    jmp Lgho_usg
Lgho_fin_set:
    xorl %edx, %edx
Lgho_fin_st:
    movl %edx, OFF_CS_STOP(%rbx)
Lgho_usg:
    movq %r12, %rdi
    movl $CS_K_USGMETA, %esi
    call pm_jog
    testq %rax, %rax
    jz Lgho_done
    movq %rax, %rdi
    movl $CS_G_USG_KEYS, %esi
    movq %rsp, %rdx
    call pm_jgn_u64_tbl
    movq 0(%rsp), %rax
    movq 8(%rsp), %rdx
    movq 16(%rsp), %rcx
    movq 24(%rsp), %r8
    movq 32(%rsp), %r9
    xorl %r10d, %r10d
    movq %rax, %r11
    subq %r8, %r11
    cmpq %r8, %rax
    cmovaeq %r11, %r10
    addq %rcx, %rdx
    leaq OFF_CS_USAGE(%rbx), %rax
    movq %r10, OFF_USG_IN(%rax)
    movq %rdx, OFF_USG_OUT(%rax)
    movq %r8, OFF_USG_CR(%rax)
    movq $0, OFF_USG_CW(%rax)
    testq %r9, %r9
    jnz Lgho_utot
    leaq (%r10,%rdx), %r9
    addq %r8, %r9
Lgho_utot:
    movq %r9, OFF_USG_TOT(%rax)
Lgho_done:
    addq $264, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_g_handle_val:
    testq %rsi, %rsi
    jz Lghv_ret
    movl OFF_JVAL_TYPE(%rsi), %eax
    cmpl $5, %eax
    je l_g_handle_obj
    cmpl $4, %eax
    jne Lghv_ret
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movq OFF_JVAL_ARR_ITEMS(%rsi), %r12
    movq OFF_JVAL_ARR_COUNT(%rsi), %r13
    xorl %r14d, %r14d
Lghv_al:
    cmpq %r13, %r14
    jae Lghv_end
    movq %rbx, %rdi
    movq (%r12,%r14,8), %rsi
    call l_g_handle_obj
    incq %r14
    jmp Lghv_al
Lghv_end:
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
Lghv_ret:
    ret

.p2align 4
l_g_handle_sse:
    leaq l_g_handle_val(%rip), %rdx
    jmp pm_cl_handle_sse_json

.p2align 4
l_g_on_bytes:
    leaq l_g_handle_sse(%rip), %rcx
    jmp pm_cl_sse_on_bytes

.p2align 4
l_raw_collect_cb:
    testq %rsi, %rsi
    jz Lrcc_ok
    cmpq $0x40000, OFF_BUF_LEN(%rdx)
    jae Lrcc_ok
    subq $8, %rsp
    movq %rdi, %rax
    movq %rdx, %rdi
    movq %rsi, %rdx
    movq %rax, %rsi
    call pm_buf_append
    addq $8, %rsp
Lrcc_ok:
    xorl %eax, %eax
    ret

.p2align 4
l_g_token_uri_allowed:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq %rsi, %r12
    testq %rbx, %rbx
    jz Lgtua_no
    movq %rbx, %rdi
    movl $CS_V_HTTPS, %esi
    call pm_sstarts
    testl %eax, %eax
    jnz Lgtua_yes
    testq %r12, %r12
    jz Lgtua_no
    movq %r12, %rdi
    movl $CS_V_HTTP_LB, %esi
    call pm_sstarts
    testl %eax, %eax
    jz Lgtua_no
    movq %rbx, %rdi
    movl $CS_V_HTTP_LB, %esi
    call pm_sstarts
    testl %eax, %eax
    jz Lgtua_no
    leaq 17(%rbx), %rax
    xorl %ecx, %ecx
Lgtua_dig:
    movzbl (%rax,%rcx), %edx
    leal -0x30(%rdx), %esi
    cmpl $10, %esi
    jae Lgtua_dend
    incq %rcx
    cmpq $6, %rcx
    jae Lgtua_no
    jmp Lgtua_dig
Lgtua_dend:
    testq %rcx, %rcx
    jz Lgtua_no
    testl %edx, %edx
    jz Lgtua_yes
    cmpl $0x2f, %edx
    jne Lgtua_no
Lgtua_yes:
    movl $1, %eax
    popq %r13
    popq %r12
    popq %rbx
    ret
Lgtua_no:
    xorl %eax, %eax
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
l_g_vertex_adc_token:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $1112, %rsp
    movq %rdi, 272(%rsp)
    movq %rsi, %rbx
    movq %rdx, 280(%rsp)
    movq %rcx, %r12
    movq %r8, 16(%rsp)
    movq %r9, 24(%rsp)
    movq 16(%rbp), %rax
    movq %rax, 32(%rsp)
    movq 24(%rbp), %rax
    movq %rax, 40(%rsp)
    movb $0, (%rbx)
    movb $0, (%r12)
    movl $CS_V_PROV, %edi
    call pm_sp
    movq %rax, %rdi
    movl $CS_V_ENV_CREDS, %esi
    leaq 320(%rsp), %rdx
    movl $512, %ecx
    call pm_cl_get_env_id
    testl %eax, %eax
    jg Lvat_open
    je Lvat_home
    movl %eax, %edi
    call pm_cl_err_cfg_id
    jmp Lvat_set_err
Lvat_home:
    movl $CS_HOME, %edi
    call pm_senv
    testq %rax, %rax
    jz Lvat_noadc
    movq %rax, %r13
    movq %r13, %rdi
    call strlen@PLT
    cmpq $440, %rax
    jae Lvat_vlong
    leaq 320(%rsp), %rdi
    movq %r13, %rsi
    movl $440, %edx
    call pm_strcpy_n
    movl $CS_V_ADC_REL, %edi
    call pm_sp
    leaq 320(%rsp), %rdi
    movq %rax, %rsi
    movl $70, %edx
    call strncat@PLT
Lvat_open:
    leaq 320(%rsp), %rdi
    leaq 248(%rsp), %rsi
    xorl %edx, %edx
    movl $65535, %ecx
    call pm_auth_read_file_raw
    movq %rax, %r13
    testq %r13, %r13
    jz Lvat_noadc
    movq 248(%rsp), %r14
    cmpq $2, %r14
    jl Lvat_fbuf_noadc
    leaq 48(%rsp), %rdi
    movl $0x40000, %esi
    movq %r13, %rdx
    movq %r14, %rcx
    call pm_parse_json_obj
    movq %rax, %r15
    testq %r15, %r15
    jz Lvat_fa_noadc
    movq %r15, %rdi
    movl $CS_V_K_TYPE, %esi
    leaq 80(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lvat_fa_noadc
    movq 80(%rsp), %rdi
    movq 88(%rsp), %rsi
    movl $CS_V_CREDS_TYPES, %edx
    call pm_str_table_match
    testl %eax, %eax
    jz Lvat_sa_err
    cmpl $1, %eax
    jne Lvat_fa_noadc
    movq %r15, %rdi
    movl $CS_V_K_QPROJ, %esi
    leaq 80(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lvat_noqp
    movq 80(%rsp), %rsi
    movq 88(%rsp), %rdx
    cmpq 16(%rsp), %rdx
    jae Lvat_qp_long
    movq %r12, %rdi
    call memcpy@PLT
    movq 88(%rsp), %rax
    movb $0, (%r12,%rax)
    movq %r12, %rdi
    call pm_has_crlf
    testl %eax, %eax
    jnz Lvat_qp_crlf
Lvat_noqp:
    movl $CS_V_ADC_FIELDS, %edi
    call pm_sp
    movq %rax, 256(%rsp)
    movq $0, 264(%rsp)
Lvat_jloop:
    movq 256(%rsp), %rax
    movq 264(%rsp), %rcx
    movzwl (%rax,%rcx,4), %esi
    shlq $4, %rcx
    leaq 80(%rsp,%rcx), %rdx
    movq %r15, %rdi
    call pm_jgs
    testl %eax, %eax
    jz Lvat_fa_noadc
    movq 264(%rsp), %rcx
    incq %rcx
    movq %rcx, 264(%rsp)
    cmpq $3, %rcx
    jb Lvat_jloop
    leaq 128(%rsp), %rdi
    movl $256, %esi
    call pm_buf_init
    movq %r15, %rdi
    movl $CS_V_K_TURI, %esi
    leaq 152(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lvat_defuri
    movq 152(%rsp), %rsi
    movq 160(%rsp), %rdx
    testq %rdx, %rdx
    jz Lvat_defuri
    leaq 128(%rsp), %rdi
    call pm_buf_append
    movq (128 + OFF_BUF_DATA)(%rsp), %rdi
    movq 40(%rsp), %rsi
    call l_g_token_uri_allowed
    testl %eax, %eax
    jnz Lvat_mkform
    leaq 128(%rsp), %rdi
    call pm_buf_free
    movl $CS_V_ERR_HTTPS, 288(%rsp)
    jmp Lvat_fa_custom
Lvat_defuri:
    leaq 128(%rsp), %rdi
    movl $CS_V_TOK_URL, %esi
    call pm_bcs
Lvat_mkform:
    leaq 176(%rsp), %rdi
    movl $2, %esi
    movl $512, %edx
    call pm_buf_init_n
    movq $0, 264(%rsp)
Lvat_floop:
    movq 256(%rsp), %rax
    movq 264(%rsp), %rcx
    movzwl 2(%rax,%rcx,4), %esi
    leaq 176(%rsp), %rdi
    call pm_bcs
    movq 264(%rsp), %rcx
    shlq $4, %rcx
    leaq 176(%rsp), %rdi
    movq 80(%rsp,%rcx), %rsi
    movq 88(%rsp,%rcx), %rdx
    call pm_cl_urlencode
    movq 264(%rsp), %rcx
    incq %rcx
    movq %rcx, 264(%rsp)
    cmpq $3, %rcx
    jb Lvat_floop
    leaq 48(%rsp), %rdi
    call pm_arena_destroy
    movq %r13, %rdi
    movq %r14, %rsi
    call pm_zero_free
    movl $CS_HDR_FORM, %edi
    call pm_sp
    movq %rax, 224(%rsp)
    movq $0, 232(%rsp)
    leaq 240(%rsp), %rax
    movq %rax, 0(%rsp)
    leaq 832(%rsp), %rax
    movq %rax, 8(%rsp)
    movq (128 + OFF_BUF_DATA)(%rsp), %rdi
    leaq 224(%rsp), %rsi
    leaq 176(%rsp), %rdx
    movq 272(%rsp), %rcx
    leaq l_raw_collect_cb(%rip), %r8
    leaq 200(%rsp), %r9
    call pm_cl_http_post
    movl %eax, %r14d
    leaq 176(%rsp), %rdi
    call pm_buf_zero_free
    leaq 128(%rsp), %rdi
    call pm_buf_free
    testl %r14d, %r14d
    jnz Lvat_tok_fail
    movq 240(%rsp), %rax
    subq $200, %rax
    cmpq $100, %rax
    jae Lvat_tok_fail
    leaq 48(%rsp), %rdi
    movl $0x40000, %esi
    movq 200(%rsp), %rdx
    movq 208(%rsp), %rcx
    call pm_parse_json_obj
    movq %rax, %r15
    testq %r15, %r15
    jz Lvat_tok_fa_fail
    movq %r15, %rdi
    movl $CS_V_K_ATOK, %esi
    leaq 80(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lvat_tok_fa_fail
    movq 80(%rsp), %rsi
    movq 88(%rsp), %r14
    testq %r14, %r14
    jz Lvat_tok_fa_fail
    cmpq 280(%rsp), %r14
    jae Lvat_tok_long
    movq %rbx, %rdi
    movq %r14, %rdx
    call memcpy@PLT
    movb $0, (%rbx,%r14)
    movq %rbx, %rdi
    call pm_has_crlf
    testl %eax, %eax
    jnz Lvat_tok_crlf
    leaq 48(%rsp), %rdi
    call pm_arena_destroy
    leaq 200(%rsp), %rdi
    call pm_buf_zero_free
    xorl %eax, %eax
    jmp Lvat_done
Lvat_tok_crlf:
    movb $0, (%rbx)
    movl $CS_ERR_CRLF, 288(%rsp)
    jmp Lvat_tok_fa_err
Lvat_tok_long:
    movl $CS_V_ERR_TLONG, 288(%rsp)
    jmp Lvat_tok_fa_err
Lvat_tok_fa_fail:
    movl $CS_V_ERR_TOK, 288(%rsp)
Lvat_tok_fa_err:
    leaq 48(%rsp), %rdi
    call pm_arena_destroy
    jmp Lvat_tok_err2
Lvat_tok_fail:
    movl $CS_V_ERR_TOK, 288(%rsp)
Lvat_tok_err2:
    leaq 200(%rsp), %rdi
    call pm_buf_zero_free
    movl 288(%rsp), %eax
    jmp Lvat_set_err
Lvat_qp_long:
    movl $CS_ERR_VAL_LONG, 288(%rsp)
    jmp Lvat_fa_custom
Lvat_qp_crlf:
    movb $0, (%r12)
    movl $CS_ERR_CRLF, 288(%rsp)
    jmp Lvat_fa_custom
Lvat_sa_err:
    movl $CS_V_ERR_SA, 288(%rsp)
Lvat_fa_custom:
    leaq 48(%rsp), %rdi
    call pm_arena_destroy
    movq %r13, %rdi
    movq %r14, %rsi
    call pm_zero_free
    movl 288(%rsp), %eax
    jmp Lvat_set_err
Lvat_fa_noadc:
    leaq 48(%rsp), %rdi
    call pm_arena_destroy
Lvat_fbuf_noadc:
    movq %r13, %rdi
    movq %r14, %rsi
    call pm_zero_free
    jmp Lvat_noadc
Lvat_noadc:
    movl $CS_V_ERR_ADC, %eax
    jmp Lvat_set_err
Lvat_vlong:
    movl $CS_ERR_VAL_LONG, %eax
Lvat_set_err:
    movl %eax, %edi
    call pm_sp
    movq 24(%rsp), %rdi
    movq %rax, %rsi
    movq 32(%rsp), %rdx
    decq %rdx
    call pm_strcpy_n
    movl $1, %eax
Lvat_done:
    addq $1112, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_g_append_vpath:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rcx, %r14
    cmpb $0, (%r12)
    je Lgav_pub
    cmpb $0, (%r13)
    je Lgav_pub
    movq %rbx, %rdi
    movl $CS_V_P_PROJS, %esi
    call pm_bcs
    movq %r12, %rdi
    call strlen@PLT
    movq %rbx, %rdi
    movq %r12, %rsi
    movq %rax, %rdx
    call pm_cl_urlencode
    movq %rbx, %rdi
    movl $CS_V_P_LOCS, %esi
    movq %r13, %rdx
    call pm_bcs_cstr
Lgav_pub:
    movq %rbx, %rdi
    movl $CS_V_P_PUBG, %esi
    movq %r14, %rdx
    call pm_bcs_cstr
    movq %rbx, %rdi
    movl $CS_G_P_STREAM, %esi
    call pm_bcs
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_google_stream
.type pm_google_stream, @function
.p2align 4
pm_google_stream:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $1336, %rsp
    movq %rdi, %rbx
    movq %rsi, 40(%rsp)
    movq %rdx, 48(%rsp)
    movq %rcx, %r12
    movq %r8, 16(%rsp)
    movq %r9, 24(%rsp)
    movq 16(%rbp), %r13
    call pm_str_ensure
    movq %rbx, %rdi
    movq %r12, %rsi
    call pm_cl_abort_if
    testl %eax, %eax
    jnz Lgs_exit
    movl $5, %eax
    testq %r13, %r13
    jz Lgs_model
    movl OFF_PCFG_KIND(%r13), %edx
    cmpl $6, %edx
    cmovel %edx, %eax
Lgs_model:
    movl %eax, 56(%rsp)
    movq %r13, %rdi
    movl $CS_G_DEF_MOD, %esi
    call pm_cl_resolve_model
    movq %rax, %r14
    movl %edx, 60(%rsp)
    movl $1, %edi
    movl $CL_KEY_CAP, %esi
    call calloc@PLT
    movq %rax, %r15
    testq %r15, %r15
    jz Lgs_exit
    movl $0, 32(%rsp)
    movb $0, 800(%rsp)
    leaq 64(%rsp), %rdi
    movl $256, %esi
    call pm_buf_init
    cmpl $6, 56(%rsp)
    je Lgs_vertex_auth
    movq %r13, %rdi
    movl $CS_G_ENV_KEY, %esi
    movq %r15, %rdx
    movl $CL_KEY_CAP, %ecx
    call pm_cl_resolve_key
    movl %eax, 208(%rsp)
    testl %eax, %eax
    jge Lgs_g_key_ok
    movl $CS_V_ERR_TLONG, %esi
    movl $CS_ERR_CRLF, %edx
    cmpl $-2, %eax
    cmovel %edx, %esi
    jmp Lgs_err_id
Lgs_g_key_ok:
    leaq 64(%rsp), %rdi
    movq %r13, %rsi
    xorl %edx, %edx
    movl $CS_G_DEF_URL, %ecx
    call pm_cl_url_base
    movq (64 + OFF_BUF_DATA)(%rsp), %rdi
    movl $CS_G_DEF_URL, %esi
    call pm_scmp
    testl %eax, %eax
    jnz Lgs_g_url_build
    cmpl $0, 208(%rsp)
    jne Lgs_g_url_build
    movl $CS_G_ERR_KEY, %esi
    jmp Lgs_err_id
Lgs_g_url_build:
    movq (64 + OFF_BUF_DATA)(%rsp), %rdi
    movl $CS_G_P_SC_CHK, %esi
    call pm_sstrstr
    testq %rax, %rax
    jnz Lgs_build_body
    movq %r14, %rdi
    movl $CS_G_P_MODELS_PFX, %esi
    call pm_sstarts
    testl %eax, %eax
    jz Lgs_g_add_modseg
    leaq 64(%rsp), %rdi
    movl $0x2f, %esi
    call pm_buf_append_char
    jmp Lgs_g_add_modname
Lgs_g_add_modseg:
    leaq 64(%rsp), %rdi
    movl $CS_G_P_MODELS, %esi
    call pm_bcs
Lgs_g_add_modname:
    leaq 64(%rsp), %rdi
    movq %r14, %rsi
    call pm_buf_append_cstr
    leaq 64(%rsp), %rdi
    movl $CS_G_P_STREAM, %esi
    call pm_bcs
    jmp Lgs_build_body
Lgs_vertex_auth:
    movb $0, 928(%rsp)
    movb $0, 1056(%rsp)
    movl $CS_V_PROV, %edi
    call pm_sp
    movq %rax, 208(%rsp)
    movq %rax, %rdi
    movl $CS_V_ENV_PROJ, %esi
    leaq 928(%rsp), %rdx
    movl $128, %ecx
    call pm_cl_get_env_id
    testl %eax, %eax
    jg Lgs_v_gotproj
    jl Lgs_v_env_err
    movq 208(%rsp), %rdi
    movl $CS_V_ENV_GPROJ, %esi
    leaq 928(%rsp), %rdx
    movl $128, %ecx
    call pm_cl_get_env_id
    testl %eax, %eax
    jl Lgs_v_env_err
Lgs_v_gotproj:
    movq 208(%rsp), %rdi
    movl $CS_V_ENV_LOC, %esi
    leaq 1056(%rsp), %rdx
    movl $128, %ecx
    call pm_cl_get_env_id
    testl %eax, %eax
    jl Lgs_v_env_err
    cmpb $0, 1056(%rsp)
    je Lgs_v_key_step
    leaq 1056(%rsp), %rdi
    call pm_cl_is_valid_region
    testl %eax, %eax
    jnz Lgs_v_key_step
    movl $CS_ERR_BADLOC, %esi
    jmp Lgs_err_id
Lgs_v_env_err:
    movl %eax, %edi
    call pm_cl_err_cfg_id
    movl %eax, %esi
    jmp Lgs_err_id
Lgs_v_key_step:
    movq %r13, %rdi
    movl $CS_V_ENV_KEY, %esi
    movq %r15, %rdx
    movl $CL_KEY_CAP, %ecx
    call pm_cl_resolve_key
    testl %eax, %eax
    jg Lgs_v_chk_ph
    jl Lgs_v_env_err
    movq 208(%rsp), %rdi
    movl $CS_V_ENV_KEY, %esi
    movq %r15, %rdx
    movl $CL_KEY_CAP, %ecx
    call pm_cl_get_env_id
    testl %eax, %eax
    jl Lgs_v_env_err
Lgs_v_chk_ph:
    movq %r15, %rdi
    call l_g_is_placeholder_key
    testl %eax, %eax
    jz Lgs_v_url
    movb $0, (%r15)
    movl $1, 32(%rsp)
    xorl %eax, %eax
    testq %r13, %r13
    jz Lgs_v_adc_call
    movq OFF_PCFG_URL(%r13), %rax
Lgs_v_adc_call:
    movq $256, 0(%rsp)
    movq %rax, 8(%rsp)
    movq %r12, %rdi
    movq %r15, %rsi
    movl $CL_KEY_CAP, %edx
    leaq 800(%rsp), %rcx
    movl $128, %r8d
    leaq 544(%rsp), %r9
    call l_g_vertex_adc_token
    testl %eax, %eax
    jz Lgs_v_url
    movq %rbx, %rdi
    leaq 544(%rsp), %rsi
    call pm_cl_make_err
    jmp Lgs_clean_url
Lgs_v_url:
    testq %r13, %r13
    jz Lgs_v_url_def
    movq OFF_PCFG_URL(%r13), %rax
    testq %rax, %rax
    jz Lgs_v_url_def
    cmpb $0, (%rax)
    je Lgs_v_url_def
    movq %rax, 208(%rsp)
    movq %rax, %rdi
    movl $CS_V_LOC_TPL, %esi
    call pm_sstrstr
    testq %rax, %rax
    jz Lgs_v_url_cust
Lgs_v_url_def:
    cmpb $0, 928(%rsp)
    je Lgs_v_nopl
    cmpb $0, 1056(%rsp)
    je Lgs_v_nopl
    leaq 1056(%rsp), %rdi
    movl $CS_V_GLOBAL, %esi
    call pm_scmp
    testl %eax, %eax
    jz Lgs_v_glb_host
    leaq 64(%rsp), %rdi
    movl $CS_V_HTTPS, %esi
    leaq 1056(%rsp), %rdx
    call pm_bcs_cstr
    leaq 64(%rsp), %rdi
    movl $CS_V_HOST_SFX, %esi
    call pm_bcs
    jmp Lgs_v_pl_path
Lgs_v_nopl:
    cmpl $0, 32(%rsp)
    je Lgs_v_nopl_go
    movl $CS_V_ERR_PL, %esi
    jmp Lgs_err_id
Lgs_v_nopl_go:
    movb $0, 928(%rsp)
Lgs_v_glb_host:
    leaq 64(%rsp), %rdi
    movl $CS_V_HTTPS, %esi
    call pm_bcs
    leaq 64(%rsp), %rdi
    movl $CS_V_HOST_GLB, %esi
    call pm_bcs
Lgs_v_pl_path:
    leaq 64(%rsp), %rdi
    movl $CS_V_P_V1, %esi
    call pm_bcs
    jmp Lgs_v_tail
Lgs_v_url_cust:
    leaq 64(%rsp), %rdi
    movq 208(%rsp), %rsi
    call pm_buf_append_cstr
    leaq 64(%rsp), %rdi
    call pm_buf_strip_slash
    movq (64 + OFF_BUF_DATA)(%rsp), %rdi
    movl $CS_G_P_SC_CHK, %esi
    call pm_sstrstr
    testq %rax, %rax
    jnz Lgs_build_body
    movq (64 + OFF_BUF_DATA)(%rsp), %rdi
    call l_g_has_api_ver
    testl %eax, %eax
    jnz Lgs_v_tail
    leaq 64(%rsp), %rdi
    movl $CS_V_P_V1, %esi
    call pm_bcs
Lgs_v_tail:
    leaq 64(%rsp), %rdi
    leaq 928(%rsp), %rsi
    leaq 1056(%rsp), %rdx
    movq %r14, %rcx
    call l_g_append_vpath
Lgs_build_body:
    leaq 88(%rsp), %rdi
    movl $1024, %esi
    call pm_buf_init
    leaq 88(%rsp), %rdi
    movq %r13, %rsi
    movq 40(%rsp), %rdx
    movq 48(%rsp), %rcx
    movq %r14, %r8
    movl 60(%rsp), %r9d
    call l_g_build_body
    testl %eax, %eax
    jz Lgs_do_http
    leaq 88(%rsp), %rdi
    call pm_buf_free
    movl $CS_IMAGE_ERR, %esi
Lgs_err_id:
    movq %rbx, %rdi
    call pm_cl_make_err_id
    jmp Lgs_clean_url
Lgs_do_http:
    movl 56(%rsp), %edi
    movq %r12, %rsi
    movq 16(%rsp), %rdx
    movq 24(%rsp), %rcx
    call pm_cl_state_new
    movq %rax, %r13
    leaq 112(%rsp), %rdi
    movl $2, %esi
    movl $128, %edx
    call pm_buf_init_n
    leaq 160(%rsp), %r14
    movl $CS_HDR_CT, %edi
    call pm_sp
    movq %rax, (%r14)
    addq $8, %r14
    cmpb $0, (%r15)
    je Lgs_hdr_qp
    movl $CS_HDR_GKEY, %esi
    movl $CS_HDR_AUTH, %eax
    cmpl $0, 32(%rsp)
    cmovnel %eax, %esi
    leaq 112(%rsp), %rdi
    movq %r15, %rdx
    movq %r14, %rcx
    call pm_cl_hdr_kv
    movq %rax, %r14
Lgs_hdr_qp:
    cmpb $0, 800(%rsp)
    je Lgs_hdr_null
    leaq 136(%rsp), %rdi
    movl $CS_HDR_GPROJ, %esi
    leaq 800(%rsp), %rdx
    movq %r14, %rcx
    call pm_cl_hdr_kv
    movq %rax, %r14
Lgs_hdr_null:
    movq $0, (%r14)
    leaq 200(%rsp), %rax
    movq %rax, 0(%rsp)
    leaq 544(%rsp), %rax
    movq %rax, 8(%rsp)
    movq (64 + OFF_BUF_DATA)(%rsp), %rdi
    leaq 160(%rsp), %rsi
    leaq 88(%rsp), %rdx
    movq %r12, %rcx
    leaq l_g_on_bytes(%rip), %r8
    movq %r13, %r9
    call pm_cl_http_post
    movl %eax, 60(%rsp)
    leaq 112(%rsp), %rdi
    call pm_buf_zero_free
    leaq 136(%rsp), %rdi
    call pm_buf_free
    movq %r15, %rdi
    movl $CL_KEY_CAP, %esi
    call pm_zero
    movq %r13, %rdi
    leaq l_g_handle_sse(%rip), %rsi
    call pm_cl_sse_end
    movq %r13, %rdi
    movl 60(%rsp), %esi
    movq 200(%rsp), %rdx
    leaq l_g_handle_val(%rip), %rcx
    movl $1, %r8d
    call pm_cl_parse_raw_if
    movq %rbx, %rdi
    movq %r13, %rsi
    movl 60(%rsp), %edx
    movq 200(%rsp), %rcx
    leaq 544(%rsp), %r8
    call pm_cl_finish
    movq %r13, %rdi
    call pm_cl_state_free
    leaq 88(%rsp), %rdi
    call pm_buf_free
Lgs_clean_url:
    leaq 64(%rsp), %rdi
    call pm_buf_free
    movq %r15, %rdi
    movl $CL_KEY_CAP, %esi
    call pm_zero_free
Lgs_exit:
    movq %rbx, %rax
    addq $1336, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.section .bss
.p2align 3
Lg_tc_seq:
    .zero 8
Lg_tsig_lock:
    .zero 8
Lg_tsig_idx:
    .zero 8
Lg_tsig_ring:
    .zero 1024

.section .note.GNU-stack,"",@progbits

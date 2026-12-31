.include "pm_asm_abi_linux_x86_64.inc"
.include "pm_common_defs.inc"

.section .text

.p2align 4
.Lcpy39:
    testq %rsi, %rsi
    jz .Lc39_r
    movb $0, 39(%rdi)
    movl $39, %edx
    jmp strncpy@PLT
.Lc39_r:
    ret

.p2align 4
.Lgen_id:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    call pm_now_ms@PLT
    movq %rax, %r12
    movl $SS_FMT_UUID, %edi
    call pm_sp@PLT
    movq %rax, %rdx
    movq %r12, %rcx
    shrq $16, %rcx
    movq %r12, %r8
    andl $0xffff, %r8d
    movl $1, %r9d
    lock xaddq %r9, .Lg_id_seq(%rip)
    incq %r9
    movq %rbx, %rdi
    movl $40, %esi
    xorl %eax, %eax
    call snprintf@PLT
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.p2align 4
.Liso_now:
    pushq %rbx
    pushq %r12
    subq $72, %rsp
    movq %rdi, %rbx
    call pm_now_ms@PLT
    xorl %edx, %edx
    movl $1000, %ecx
    divq %rcx
    movq %rax, 0(%rsp)
    movq %rsp, %rdi
    leaq 8(%rsp), %rsi
    call gmtime_r@PLT
    movq %rax, %r12
    movl $SS_FMT_ISO, %edi
    call pm_sp@PLT
    movq %rbx, %rdi
    movl $32, %esi
    movq %rax, %rdx
    movq %r12, %rcx
    call strftime@PLT
    addq $72, %rsp
    popq %r12
    popq %rbx
    ret

.p2align 4
.Lsession_new_entry:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movl %esi, %ebp
    movq OFF_SESS_ENTRIES(%rbx), %rax
    movq OFF_SESS_CNT(%rbx), %r12
    movq OFF_SESS_CAP(%rbx), %rcx
    cmpq %rcx, %r12
    jne .Lsne_h
    movl $16, %r13d
    testq %rcx, %rcx
    cmovnzq %rcx, %r13
    shlq $1, %r13
    movq %rax, %rdi
    movq %r13, %rsi
    imulq $SZ_PM_SESS_ENTRY, %rsi, %rsi
    call realloc@PLT
    testq %rax, %rax
    jz .Lsne_r
    movq %rax, OFF_SESS_ENTRIES(%rbx)
    movq %r13, OFF_SESS_CAP(%rbx)
.Lsne_h:
    leaq 1(%r12), %rcx
    movq %rcx, OFF_SESS_CNT(%rbx)
    imulq $SZ_PM_SESS_ENTRY, %r12, %r12
    addq %rax, %r12
    movq %r12, %rdi
    xorl %esi, %esi
    movl $SZ_PM_SESS_ENTRY, %edx
    call memset@PLT
    testl %ebp, %ebp
    jz .Lsne_ret_e
    movq %r12, %rdi
    call .Lgen_id
    leaq OFF_SE_PID(%r12), %rdi
    leaq OFF_SESS_LEAF(%rbx), %rsi
    call .Lcpy39
    movl %ebp, %edi
    call pm_sp@PLT
    leaq OFF_SE_TYPE(%r12), %rdi
    movq %rax, %rsi
    call strcpy@PLT
    leaq OFF_SE_TS(%r12), %rdi
    call .Liso_now
    leaq OFF_SESS_LEAF(%rbx), %rdi
    movq %r12, %rsi
    call .Lcpy39
.Lsne_ret_e:
    movq %r12, %rax
.Lsne_r:
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Lkv_raw:
    movq $-3, %rcx
    jmp .Lkv_str

.p2align 4
.Lkv_cstr:
    movq $-1, %rcx
    jmp .Lkv_str

.p2align 4
.Lkv_str:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movl %esi, %ebp
    movq %rdx, %r12
    movq %rcx, %r13
    movq OFF_BUF_DATA(%rbx), %rax
    movq OFF_BUF_LEN(%rbx), %rcx
    movzbl -1(%rax, %rcx), %edx
    movl $SS_CMQ, %esi
    leal 1(%rsi), %eax
    cmpl $0x7b, %edx
    cmovel %eax, %esi
    movq %rbx, %rdi
    call pm_bcs@PLT
    movq %rbx, %rdi
    movl %ebp, %esi
    call pm_bcs@PLT
    movq %rbx, %rdi
    movl $SS_QC, %esi
    call pm_bcs@PLT
    cmpq $-2, %r13
    je .Lk_u64
    cmpq $-3, %r13
    je .Lk_raw
    testq %r12, %r12
    jnz .Lk_sv
    xorl %r13d, %r13d
.Lk_sv:
    testq %r13, %r13
    jns .Lk_js
    movq %r12, %rdi
    call strlen@PLT
    movq %rax, %r13
.Lk_js:
    movq %rbx, %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    call pm_buf_append_json_str@PLT
    jmp .Lk_r
.Lk_u64:
    movq %rbx, %rdi
    movq %r12, %rsi
    call pm_buf_append_u64@PLT
    jmp .Lk_r
.Lk_raw:
    movq %rbx, %rdi
    movl %r12d, %esi
    call pm_bcs@PLT
.Lk_r:
    movq %rbx, %rax
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Lsession_finish_json:
    pushq %rbx
    pushq %rbp
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movl %edx, %esi
    call pm_bcs@PLT
    movl OFF_SESS_FD(%rbp), %edi
    testl %edi, %edi
    js .Lsfj_f
    movq OFF_BUF_DATA(%rbx), %rsi
    movq OFF_BUF_LEN(%rbx), %rdx
    call pm_write_all@PLT
.Lsfj_f:
    movq %rbx, %rdi
    call pm_buf_free@PLT
    addq $8, %rsp
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Lpersist_ret:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    subq $40, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movl %edx, %r12d
    cmpb $0, OFF_SESS_PERSIST(%rbx)
    jz .Lpr_ret
    movq %rsp, %rdi
    movl $384, %esi
    call pm_buf_init@PLT
    movq %rsp, %rdi
    movl $SS_OB, %esi
    call pm_bcs@PLT
    movq %rsp, %rdi
    movl $RS_K_TYPE, %esi
    leaq OFF_SE_TYPE(%rbp), %rdx
    call .Lkv_cstr
    movq %rsp, %rdi
    movl $RS_K_ID, %esi
    movq %rbp, %rdx
    call .Lkv_cstr
    movq %rsp, %rdi
    movl $SS_PID, %esi
    cmpb $0, OFF_SE_PID(%rbp)
    jz .Lpr_pn
    leaq OFF_SE_PID(%rbp), %rdx
    call .Lkv_cstr
    jmp .Lpr_ts
.Lpr_pn:
    movl $SS_NULL, %edx
    call .Lkv_raw
.Lpr_ts:
    movq %rsp, %rdi
    movl $SS_TS, %esi
    leaq OFF_SE_TS(%rbp), %rdx
    call .Lkv_cstr
    testl %r12d, %r12d
    jnz .Lpr_c
    leaq OFF_SE_MSG(%rbp), %r13
    movq %rsp, %rdi
    movl $SS_MESSAGE, %esi
    movl $SS_OB, %edx
    call .Lkv_raw
    movl $SS_ROFFS, %edi
    call pm_sp@PLT
    movl OFF_MSG_ROLE(%r13), %ecx
    movl $4, %edx
    cmpl $4, %ecx
    cmovael %edx, %ecx
    movzbl (%rax, %rcx), %edx
    addq %rax, %rdx
    movq %rsp, %rdi
    movl $SS_ROLE, %esi
    call .Lkv_cstr
    movq %rsp, %rdi
    movl $RS_K_CONTENT, %esi
    movq OFF_MSG_TEXT(%r13), %rdx
    movq OFF_MSG_TEXT_LEN(%r13), %rcx
    call .Lkv_str
    movq OFF_MSG_TCID(%r13), %rdx
    testq %rdx, %rdx
    jz .Lpr_tn
    movq %rsp, %rdi
    movl $SS_TCID, %esi
    call .Lkv_cstr
.Lpr_tn:
    movq OFF_MSG_TNAME(%r13), %rdx
    testq %rdx, %rdx
    jz .Lpr_ie
    movq %rsp, %rdi
    movl $RS_PM_K_TNAME, %esi
    call .Lkv_cstr
.Lpr_ie:
    cmpb $0, OFF_MSG_IS_ERR(%r13)
    jz .Lpr_mt
    movq %rsp, %rdi
    movl $SS_ISERR, %esi
    movl $RS_TRUE, %edx
    call .Lkv_raw
.Lpr_mt:
    movq %rsp, %rdi
    movl $SS_TS, %esi
    movq OFF_MSG_TS(%r13), %rdx
    movq $-2, %rcx
    call .Lkv_str
    jmp .Lpr_f2
.Lpr_c:
    cmpl $1, %r12d
    jne .Lpr_e
    movq %rsp, %rdi
    movl $SS_SUM, %esi
    movq OFF_SE_SUMMARY(%rbp), %rdx
    call .Lkv_cstr
    movq %rsp, %rdi
    movl $SS_FKEPT, %esi
    leaq OFF_SE_FKEPT(%rbp), %rdx
    call .Lkv_cstr
    movq %rsp, %rdi
    movl $SS_TOKB, %esi
    movq OFF_SE_TOK_BEF(%rbp), %rdx
    movq $-2, %rcx
    call .Lkv_str
    jmp .Lpr_f1
.Lpr_e:
    movq %rsp, %rdi
    movl $SS_TID, %esi
    leaq OFF_SE_TARGET(%rbp), %rdx
    call .Lkv_cstr
    movq %rsp, %rdi
    movl $SS_REP, %esi
    cmpb $0, OFF_SE_OMIT(%rbp)
    jz .Lpr_er
    movl $SS_NULL, %edx
    call .Lkv_raw
.Lpr_f1:
    movl $(SS_END2 + 1), %edx
    jmp .Lpr_fn
.Lpr_er:
    movl $SS_OB, %edx
    call .Lkv_raw
    movq %rsp, %rdi
    movl $RS_K_CONTENT, %esi
    movq OFF_SE_REPL(%rbp), %rdx
    call .Lkv_cstr
.Lpr_f2:
    movl $SS_END2, %edx
.Lpr_fn:
    movq %rsp, %rdi
    movq %rbx, %rsi
    call .Lsession_finish_json
.Lpr_ret:
    movq %rbp, %rax
    addq $40, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.globl pm_session_init
.type pm_session_init, @function
.p2align 4
pm_session_init:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    subq $72, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq %rdx, %r12
    movl %ecx, %r13d
    andl $1, %r13d
    call pm_str_ensure@PLT
    movq %rbx, %rdi
    xorl %esi, %esi
    movl $SZ_PM_SESSION, %edx
    call memset@PLT
    movl $-1, OFF_SESS_FD(%rbx)
    movq %rbx, %rdi
    call .Lgen_id
    testq %rbp, %rbp
    jz .Lsi_np
    leaq OFF_SESS_CWD(%rbx), %rdi
    movq %rbp, %rsi
    movl $511, %edx
    call strncpy@PLT
.Lsi_np:
    movb %r13b, OFF_SESS_PERSIST(%rbx)
    testq %r12, %r12
    jz .Lsi_d
    leaq OFF_SESS_PATH(%rbx), %rdi
    movq %r12, %rsi
    movl $511, %edx
    call strncpy@PLT
    testl %r13d, %r13d
    jz .Lsi_d
    cmpb $0, OFF_SESS_PATH(%rbx)
    jz .Lsi_d
    leaq OFF_SESS_PATH(%rbx), %rdi
    movl $(SYS_O_WRONLY | SYS_O_CREAT | SYS_O_TRUNC | SYS_O_APPEND), %esi
    movl $0x1a4, %edx
    xorl %eax, %eax
    call open@PLT
    movl %eax, OFF_SESS_FD(%rbx)
    testl %eax, %eax
    js .Lsi_d
    movq %rsp, %rdi
    call .Liso_now
    leaq 32(%rsp), %rdi
    movl $256, %esi
    call pm_buf_init@PLT
    leaq 32(%rsp), %rdi
    movl $SS_SESS_HDR, %esi
    call pm_bcs@PLT
    leaq 32(%rsp), %rdi
    movl $RS_K_ID, %esi
    movq %rbx, %rdx
    call .Lkv_cstr
    leaq 32(%rsp), %rdi
    movl $SS_TS, %esi
    movq %rsp, %rdx
    call .Lkv_cstr
    leaq 32(%rsp), %rdi
    movl $SS_CWD, %esi
    leaq OFF_SESS_CWD(%rbx), %rdx
    call .Lkv_cstr
    leaq 32(%rsp), %rdi
    movq %rbx, %rsi
    movl $(SS_END2 + 1), %edx
    call .Lsession_finish_json
.Lsi_d:
    addq $72, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.globl pm_session_destroy
.type pm_session_destroy, @function
.p2align 4
pm_session_destroy:
    pushq %rbx
    pushq %rbp
    pushq %r12
    movq %rdi, %rbx
    movl OFF_SESS_FD(%rbx), %edi
    testl %edi, %edi
    js .Lsd_nf
    call close@PLT
.Lsd_nf:
    movq OFF_SESS_CNT(%rbx), %rbp
    movq OFF_SESS_ENTRIES(%rbx), %r12
.Lsd_l:
    testq %rbp, %rbp
    jz .Lsd_d
    movq OFF_SE_PAYLOAD(%r12), %rdi
    call free@PLT
    cmpb $0, OFF_SE_HAS_MSG(%r12)
    jz .Lsd_nm
    leaq OFF_SE_MSG(%r12), %rdi
    call pm_msg_free@PLT
.Lsd_nm:
    movq OFF_SE_LABEL(%r12), %rdi
    call free@PLT
    movq OFF_SE_SUMMARY(%r12), %rdi
    call free@PLT
    movq OFF_SE_REPL(%r12), %rdi
    call free@PLT
    addq $SZ_PM_SESS_ENTRY, %r12
    decq %rbp
    jmp .Lsd_l
.Lsd_d:
    movq OFF_SESS_ENTRIES(%rbx), %rdi
    call free@PLT
    movq %rbx, %rdi
    xorl %esi, %esi
    movl $SZ_PM_SESSION, %edx
    call memset@PLT
    movl $-1, OFF_SESS_FD(%rbx)
    popq %r12
    popq %rbp
    popq %rbx
    ret

.globl pm_session_append_message
.type pm_session_append_message, @function
.p2align 4
pm_session_append_message:
    pushq %rbx
    pushq %rbp
    pushq %r12
    movq %rdi, %rbx
    movq %rsi, %rbp
    movl $SS_MESSAGE, %esi
    call .Lsession_new_entry
    testq %rax, %rax
    jz .Lsam_r
    movq %rax, %r12
    leaq OFF_SE_MSG(%r12), %rdi
    movq %rbp, %rsi
    call pm_msg_clone@PLT
    movb $1, OFF_SE_HAS_MSG(%r12)
    movq %rbx, %rdi
    movq %r12, %rsi
    xorl %edx, %edx
    call .Lpersist_ret
.Lsam_r:
    popq %r12
    popq %rbp
    popq %rbx
    ret

.globl pm_session_append_compaction
.type pm_session_append_compaction, @function
.p2align 4
pm_session_append_compaction:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq %rdx, %r12
    movq %rcx, %r13
    movl $SS_COMP, %esi
    call .Lsession_new_entry
    testq %rax, %rax
    jz .Lsac_r
    movq %rax, %r14
    movq %r13, OFF_SE_TOK_BEF(%r14)
    movq %rbp, %rdi
    testq %rdi, %rdi
    jnz .Lsac_d
    movl $CS_EMPTY, %edi
    call pm_sp@PLT
    movq %rax, %rdi
.Lsac_d:
    call strdup@PLT
    movq %rax, OFF_SE_SUMMARY(%r14)
    leaq OFF_SE_FKEPT(%r14), %rdi
    movq %r12, %rsi
    call .Lcpy39
    movq %rbx, %rdi
    movq %r14, %rsi
    movl $1, %edx
    call .Lpersist_ret
.Lsac_r:
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.globl pm_session_append_context_edit
.type pm_session_append_context_edit, @function
.p2align 4
pm_session_append_context_edit:
    movl $SS_CEDIT, %ecx
    jmp .Lappend_tgt

.globl pm_session_append_label
.type pm_session_append_label, @function
.p2align 4
pm_session_append_label:
    movl $SS_LABEL, %ecx
    jmp .Lappend_tgt

.p2align 4
.Lappend_tgt:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq %rdx, %r12
    movl %ecx, %r13d
    movl %ecx, %esi
    call .Lsession_new_entry
    testq %rax, %rax
    jz .Lat_r
    movq %rax, %r14
    leaq OFF_SE_TARGET(%r14), %rdi
    movq %rbp, %rsi
    call .Lcpy39
    xorl %eax, %eax
    testq %r12, %r12
    jz .Lat_ns
    movq %r12, %rdi
    call strdup@PLT
.Lat_ns:
    cmpl $SS_LABEL, %r13d
    jne .Lat_ce
    movq %rax, OFF_SE_LABEL(%r14)
    movq %r14, %rax
    jmp .Lat_r
.Lat_ce:
    movq %rax, OFF_SE_REPL(%r14)
    testq %r12, %r12
    sete %al
    movb %al, OFF_SE_OMIT(%r14)
    movq %rbx, %rdi
    movq %r14, %rsi
    movl $2, %edx
    call .Lpersist_ret
.Lat_r:
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.globl pm_session_branch_to
.type pm_session_branch_to, @function
.p2align 4
pm_session_branch_to:
    testq %rsi, %rsi
    jz .Lsbt_c
    cmpb $0, (%rsi)
    jnz .Lsbt_s
.Lsbt_c:
    movb $0, OFF_SESS_LEAF(%rdi)
    xorl %eax, %eax
    ret
.Lsbt_s:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq OFF_SESS_CNT(%rbx), %r12
    movq OFF_SESS_ENTRIES(%rbx), %r13
.Lsbt_l:
    testq %r12, %r12
    jz .Lsbt_m
    movq %r13, %rdi
    movq %rbp, %rsi
    call strcmp@PLT
    testl %eax, %eax
    jz .Lsbt_h
    addq $SZ_PM_SESS_ENTRY, %r13
    decq %r12
    jmp .Lsbt_l
.Lsbt_h:
    leaq OFF_SESS_LEAF(%rbx), %rdi
    movq %rbp, %rsi
    call .Lcpy39
    xorl %eax, %eax
    jmp .Lsbt_r
.Lsbt_m:
    movl $-1, %eax
.Lsbt_r:
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ljf:
    pushq %rbx
    pushq %rbp
    pushq %r12
    movq %rdx, %rbx
    movl %ecx, %ebp
    call pm_jog@PLT
    testq %rax, %rax
    jz .Ljf_r
    cmpl $3, OFF_JVAL_TYPE(%rax)
    jne .Ljf_z
    movq OFF_JVAL_STR(%rax), %rdi
    movq (OFF_JVAL_STR + 8)(%rax), %rsi
    testl %ebp, %ebp
    jnz .Ljf_cp
    testq %rdi, %rdi
    jnz .Ljf_dn
    movl $CS_EMPTY, %edi
    call pm_sp@PLT
    movq %rax, %rdi
    xorl %esi, %esi
.Ljf_dn:
    movq %rsi, %r12
    call strndup@PLT
    movq %rax, (%rbx)
    movq %r12, %rdx
    jmp .Ljf_r
.Ljf_cp:
    decl %ebp
    movl %ebp, %edx
    cmpq %rdx, %rsi
    cmovbq %rsi, %rdx
    movq %rdx, %r12
    movq %rdi, %rsi
    movq %rbx, %rdi
    call memcpy@PLT
    movb $0, (%rbx, %r12)
    movl $1, %eax
    jmp .Ljf_r
.Ljf_z:
    xorl %eax, %eax
.Ljf_r:
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Lon_session_line:
    testq %rsi, %rsi
    jz .Losl_e
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $72, %rsp
    movq %rdi, %r14
    movq %rsi, %r15
    movq %rdx, %rbx
    movq 8(%rbx), %rdi
    call pm_arena_reset@PLT
    movq $0, 0(%rsp)
    movq 8(%rbx), %rdi
    movq %r14, %rsi
    movq %r15, %rdx
    movq %rsp, %rcx
    call pm_json_parse@PLT
    movq %rax, %r12
    testq %r12, %r12
    jz .Losl_d
    cmpl $5, OFF_JVAL_TYPE(%r12)
    jne .Losl_d
    movq %r12, %rdi
    movl $RS_K_TYPE, %esi
    leaq 8(%rsp), %rdx
    movl $32, %ecx
    call .Ljf
    testl %eax, %eax
    jz .Losl_d
    leaq 8(%rsp), %rdi
    movl $SS_TYPES, %esi
    call pm_cstr_table_match@PLT
    movl %eax, %ebp
    movq 0(%rbx), %rdi
    testl %ebp, %ebp
    jz .Losl_se
    xorl %esi, %esi
    call .Lsession_new_entry
    testq %rax, %rax
    jz .Losl_d
    movq %rax, %r13
    jmp .Losl_id
.Losl_se:
    movq %rdi, %r13
.Losl_id:
    movq %r12, %rdi
    movl $RS_K_ID, %esi
    movq %r13, %rdx
    movl $40, %ecx
    call .Ljf
    testl %ebp, %ebp
    jnz .Losl_en
    movq %r12, %rdi
    movl $SS_CWD, %esi
    leaq OFF_SESS_CWD(%r13), %rdx
    movl $512, %ecx
    call .Ljf
    jmp .Losl_d
.Losl_en:
    testl %eax, %eax
    jz .Losl_pid
    movq 0(%rbx), %rdi
    addq $OFF_SESS_LEAF, %rdi
    movq %r13, %rsi
    call .Lcpy39
.Losl_pid:
    leaq OFF_SE_TYPE(%r13), %rdi
    leaq 8(%rsp), %rsi
    call strcpy@PLT
    movq %r12, %rdi
    movl $SS_PID, %esi
    leaq OFF_SE_PID(%r13), %rdx
    movl $40, %ecx
    call .Ljf
    movq %r12, %rdi
    movl $SS_TS, %esi
    leaq OFF_SE_TS(%r13), %rdx
    movl $32, %ecx
    call .Ljf
    cmpl $1, %ebp
    jne .Losl_co
    movq %r12, %rdi
    movl $SS_MESSAGE, %esi
    call pm_jog@PLT
    movq %rax, %r12
    testq %r12, %r12
    jz .Losl_d
    cmpl $5, OFF_JVAL_TYPE(%r12)
    jne .Losl_d
    movb $0, 40(%rsp)
    movq %r12, %rdi
    movl $SS_ROLE, %esi
    leaq 40(%rsp), %rdx
    movl $16, %ecx
    call .Ljf
    leaq 40(%rsp), %rdi
    movl $(SS_ROFFS + 5), %esi
    call pm_cstr_table_match@PLT
    movl $4, %ecx
    testl %eax, %eax
    cmovsl %ecx, %eax
    movl %eax, (OFF_SE_MSG + OFF_MSG_ROLE)(%r13)
    movq %r12, %rdi
    movl $RS_K_CONTENT, %esi
    leaq (OFF_SE_MSG + OFF_MSG_TEXT)(%r13), %rdx
    xorl %ecx, %ecx
    call .Ljf
    testq %rax, %rax
    jnz .Losl_mc
    movl $CS_EMPTY, %edi
    call pm_sp@PLT
    movq %rax, %rdi
    call strdup@PLT
    xorl %edx, %edx
.Losl_mc:
    movq %rax, (OFF_SE_MSG + OFF_MSG_TEXT)(%r13)
    movq %rdx, (OFF_SE_MSG + OFF_MSG_TEXT_LEN)(%r13)
    movq %r12, %rdi
    movl $SS_TCID, %esi
    leaq (OFF_SE_MSG + OFF_MSG_TCID)(%r13), %rdx
    xorl %ecx, %ecx
    call .Ljf
    movq %r12, %rdi
    movl $RS_PM_K_TNAME, %esi
    leaq (OFF_SE_MSG + OFF_MSG_TNAME)(%r13), %rdx
    xorl %ecx, %ecx
    call .Ljf
    movq %r12, %rdi
    movl $SS_ISERR, %esi
    leaq (OFF_SE_MSG + OFF_MSG_IS_ERR)(%r13), %rdx
    call pm_jgb@PLT
    movb $1, OFF_SE_HAS_MSG(%r13)
    jmp .Losl_d
.Losl_co:
    cmpl $2, %ebp
    jne .Losl_ce
    movq %r12, %rdi
    movl $SS_SUM, %esi
    leaq OFF_SE_SUMMARY(%r13), %rdx
    xorl %ecx, %ecx
    call .Ljf
    movq %r12, %rdi
    movl $SS_FKEPT, %esi
    leaq OFF_SE_FKEPT(%r13), %rdx
    movl $40, %ecx
    call .Ljf
    movq %r12, %rdi
    movl $SS_TOKB, %esi
    call pm_jog@PLT
    testq %rax, %rax
    jz .Losl_d
    cmpl $2, OFF_JVAL_TYPE(%rax)
    jne .Losl_d
    movsd OFF_JVAL_NUM(%rax), %xmm0
    pxor %xmm1, %xmm1
    ucomisd %xmm1, %xmm0
    jbe .Losl_tok0
    cvttsd2siq %xmm0, %rcx
    jmp .Losl_toks
.Losl_tok0:
    xorl %ecx, %ecx
.Losl_toks:
    movq %rcx, OFF_SE_TOK_BEF(%r13)
    jmp .Losl_d
.Losl_ce:
    cmpl $3, %ebp
    jne .Losl_d
    movq %r12, %rdi
    movl $SS_TID, %esi
    leaq OFF_SE_TARGET(%r13), %rdx
    movl $40, %ecx
    call .Ljf
    movq %r12, %rdi
    movl $SS_REP, %esi
    call pm_jog@PLT
    movq %rax, %r12
    testq %r12, %r12
    jz .Losl_om
    cmpl $0, OFF_JVAL_TYPE(%r12)
    jnz .Losl_rp
.Losl_om:
    movb $1, OFF_SE_OMIT(%r13)
    jmp .Losl_d
.Losl_rp:
    movq %r12, %rdi
    movl $RS_K_CONTENT, %esi
    leaq OFF_SE_REPL(%r13), %rdx
    xorl %ecx, %ecx
    call .Ljf
.Losl_d:
    addq $72, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
.Losl_e:
    ret

.globl pm_session_load
.type pm_session_load, @function
.p2align 4
pm_session_load:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    subq $2152, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq %rbp, %rdi
    movl $SYS_O_RDONLY, %esi
    xorl %eax, %eax
    call open@PLT
    movl %eax, %r12d
    testl %r12d, %r12d
    js .Lsl_d
    movq %rbx, %rdi
    xorl %esi, %esi
    movq %rbp, %rdx
    xorl %ecx, %ecx
    call pm_session_init
    movq %rsp, %rdi
    movl $0x200000, %esi
    call pm_arena_init@PLT
    leaq 32(%rsp), %rdi
    call pm_jsonl_init@PLT
    movq %rbx, 64(%rsp)
    movq %rsp, 72(%rsp)
    leaq .Lon_session_line(%rip), %r13
.Lsl_r:
    movl %r12d, %edi
    leaq 80(%rsp), %rsi
    movl $2048, %edx
    call read@PLT
    testq %rax, %rax
    jle .Lsl_e
    leaq 32(%rsp), %rdi
    leaq 80(%rsp), %rsi
    movq %rax, %rdx
    movq %r13, %rcx
    leaq 64(%rsp), %r8
    call pm_jsonl_push@PLT
    jmp .Lsl_r
.Lsl_e:
    leaq 32(%rsp), %rdi
    movq %r13, %rsi
    leaq 64(%rsp), %rdx
    call pm_jsonl_end@PLT
    movl %r12d, %edi
    call close@PLT
    leaq 32(%rsp), %rdi
    call pm_jsonl_free@PLT
    movq %rsp, %rdi
    call pm_arena_destroy@PLT
    movb $1, OFF_SESS_PERSIST(%rbx)
    movq %rbp, %rdi
    movl $(SYS_O_WRONLY | SYS_O_APPEND), %esi
    movl $0x1a4, %edx
    xorl %eax, %eax
    call open@PLT
    movl %eax, OFF_SESS_FD(%rbx)
    xorl %eax, %eax
.Lsl_d:
    addq $2152, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.globl pm_session_project
.type pm_session_project, @function
.p2align 4
pm_session_project:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $56, %rsp
    movq %rdi, %rbx
    movq %rsi, 0(%rsp)
    movq OFF_SESS_CNT(%rbx), %r14
    leaq 4(%r14), %rdi
    movl $SZ_PM_MSG, %esi
    call calloc@PLT
    movq %rax, 8(%rsp)
    movq %rax, %rbp
    leaq 1(%r14), %rdi
    shlq $3, %rdi
    call malloc@PLT
    movq %rax, 16(%rsp)
    leaq (%rax, %r14, 8), %r12
    movq %r12, 24(%rsp)
    leaq OFF_SESS_LEAF(%rbx), %r15
    movq OFF_SESS_ENTRIES(%rbx), %rcx
    movq %rcx, 32(%rsp)
    imulq $SZ_PM_SESS_ENTRY, %r14, %rax
    addq %rcx, %rax
    movq %rax, 40(%rsp)
.Lsp_w:
    cmpb $0, (%r15)
    jz .Lsp_lc_i
    cmpq 16(%rsp), %r12
    jbe .Lsp_lc_i
    movq 40(%rsp), %r13
.Lsp_f:
    cmpq 32(%rsp), %r13
    jbe .Lsp_lc_i
    subq $SZ_PM_SESS_ENTRY, %r13
    movq %r13, %rdi
    movq %r15, %rsi
    call strcmp@PLT
    testl %eax, %eax
    jnz .Lsp_f
    subq $8, %r12
    movq %r13, (%r12)
    leaq OFF_SE_PID(%r13), %r15
    jmp .Lsp_w
.Lsp_lc_i:
    xorl %r14d, %r14d
    movq %r12, %r13
.Lsp_lc:
    cmpq 24(%rsp), %r13
    jae .Lsp_lc_d
    movq (%r13), %rdi
    addq $8, %r13
    addq $OFF_SE_TYPE, %rdi
    movl $SS_COMP, %esi
    call pm_scmp@PLT
    testl %eax, %eax
    jnz .Lsp_lc
    movq %r13, %r14
    jmp .Lsp_lc
.Lsp_lc_d:
    testq %r14, %r14
    jz .Lsp_em
    movq -8(%r14), %r13
    movq %rbp, %rdi
    movq OFF_SE_SUMMARY(%r13), %rsi
    call pm_msg_user@PLT
    addq $SZ_PM_MSG, %rbp
    cmpb $0, OFF_SE_FKEPT(%r13)
    jz .Lsp_lc_e
.Lsp_fk:
    cmpq 24(%rsp), %r12
    jae .Lsp_lc_e
    movq (%r12), %rdi
    addq $8, %r12
    leaq OFF_SE_FKEPT(%r13), %rsi
    call strcmp@PLT
    testl %eax, %eax
    jnz .Lsp_fk
    leaq -8(%r12), %r14
.Lsp_lc_e:
    movq %r14, %r12
.Lsp_em:
    cmpq 24(%rsp), %r12
    jae .Lsp_d
    movq (%r12), %rbx
    addq $8, %r12
    cmpb $0, OFF_SE_HAS_MSG(%rbx)
    jz .Lsp_em
    xorl %r15d, %r15d
    movq %r12, %r14
.Lsp_ed:
    cmpq 24(%rsp), %r14
    jae .Lsp_ed_d
    movq (%r14), %r13
    addq $8, %r14
    leaq OFF_SE_TYPE(%r13), %rdi
    movl $SS_CEDIT, %esi
    call pm_scmp@PLT
    testl %eax, %eax
    jnz .Lsp_ed
    leaq OFF_SE_TARGET(%r13), %rdi
    movq %rbx, %rsi
    call strcmp@PLT
    testl %eax, %eax
    jnz .Lsp_ed
    movq OFF_SE_REPL(%r13), %r15
    movl $1, %eax
    cmpb $0, OFF_SE_OMIT(%r13)
    cmovnzq %rax, %r15
    jmp .Lsp_ed
.Lsp_ed_d:
    cmpq $1, %r15
    je .Lsp_em
    movq %rbp, %rdi
    leaq OFF_SE_MSG(%rbx), %rsi
    call pm_msg_clone@PLT
    testq %r15, %r15
    jz .Lsp_inc
    movq OFF_MSG_TEXT(%rbp), %rdi
    call free@PLT
    movq %r15, %rdi
    call strdup@PLT
    movq %rax, %rbx
    movq %r15, %rdi
    call strlen@PLT
    movq %rbx, OFF_MSG_TEXT(%rbp)
    movq %rax, OFF_MSG_TEXT_LEN(%rbp)
.Lsp_inc:
    addq $SZ_PM_MSG, %rbp
    jmp .Lsp_em
.Lsp_d:
    movq 16(%rsp), %rdi
    call free@PLT
    movq 8(%rsp), %rcx
    movq 0(%rsp), %rdx
    movq %rcx, (%rdx)
    movq %rbp, %rax
    subq %rcx, %rax
    xorl %edx, %edx
    movl $SZ_PM_MSG, %ecx
    divq %rcx
    addq $56, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.globl pm_estimate_tokens_msg
.type pm_estimate_tokens_msg, @function
.p2align 4
pm_estimate_tokens_msg:
    testq %rdi, %rdi
    jnz .Letm_g
    xorl %eax, %eax
    ret
.Letm_g:
    pushq %rbx
    pushq %rbp
    pushq %r12
    movq OFF_MSG_TEXT_LEN(%rdi), %rbx
    movq OFF_MSG_TC_CNT(%rdi), %rbp
    movq OFF_MSG_TCS(%rdi), %r12
.Letm_l:
    testq %rbp, %rbp
    jz .Letm_d
    addq OFF_TC_ARGS_LEN(%r12), %rbx
    movq OFF_TC_NAME(%r12), %rdi
    testq %rdi, %rdi
    jz .Letm_n
    call strlen@PLT
    addq %rax, %rbx
.Letm_n:
    addq $SZ_PM_TOOL_CALL, %r12
    decq %rbp
    jmp .Letm_l
.Letm_d:
    leaq 3(%rbx), %rax
    shrq $2, %rax
    popq %r12
    popq %rbp
    popq %rbx
    ret

.globl pm_estimate_context_tokens
.type pm_estimate_context_tokens, @function
.p2align 4
pm_estimate_context_tokens:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq %rsi, %r12
    xorl %r13d, %r13d
.Lect_b:
    testq %r12, %r12
    jz .Lect_s
    decq %r12
    imulq $SZ_PM_MSG, %r12, %rax
    addq %rbx, %rax
    cmpl $2, OFF_MSG_ROLE(%rax)
    jne .Lect_b
    movl OFF_MSG_STOP(%rax), %ecx
    subl $3, %ecx
    cmpl $2, %ecx
    jb .Lect_b
    movq (OFF_MSG_USAGE + OFF_USG_TOT)(%rax), %r13
    testq %r13, %r13
    jnz .Lect_t
    movq (OFF_MSG_USAGE + OFF_USG_IN)(%rax), %rcx
    addq (OFF_MSG_USAGE + OFF_USG_OUT)(%rax), %rcx
    addq (OFF_MSG_USAGE + OFF_USG_CR)(%rax), %rcx
    addq (OFF_MSG_USAGE + OFF_USG_CW)(%rax), %rcx
    movq %rcx, %r13
    testq %r13, %r13
    jz .Lect_b
.Lect_t:
    incq %r12
.Lect_s:
    cmpq %rbp, %r12
    jae .Lect_d
    imulq $SZ_PM_MSG, %r12, %rdi
    addq %rbx, %rdi
    call pm_estimate_tokens_msg
    addq %rax, %r13
    incq %r12
    jmp .Lect_s
.Lect_d:
    movq %r13, %rax
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.section .bss
.p2align 3
.Lg_id_seq:
    .zero 8

.section .note.GNU-stack,"",@progbits

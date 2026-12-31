.include "pm_asm_abi_linux_x86_64.inc"
.include "pm_common_defs.inc"

.equ M_KEY_CAP, 8192

.section .text

.p2align 4
l_m_norm_id:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $32, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    testq %rbx, %rbx
    jz Lmn_hash_def
    cmpb $0, (%rbx)
    je Lmn_hash_def
    xorl %r13d, %r13d
    xorl %r14d, %r14d
Lmn_scan:
    movzbl (%rbx,%r13), %ebp
    testl %ebp, %ebp
    jz Lmn_scan_done
    movl %ebp, %edi
    call pm_is_alnum
    testl %eax, %eax
    jz Lmn_scan_next
    cmpq $10, %r14
    jae Lmn_scan_inc
    movb %bpl, (%rsp,%r14)
Lmn_scan_inc:
    incq %r14
Lmn_scan_next:
    incq %r13
    jmp Lmn_scan
Lmn_scan_done:
    cmpq $9, %r14
    jne Lmn_hash
    movq %r12, %rdi
    movq %rsp, %rsi
    movl $9, %edx
    call memcpy@PLT
    movb $0, 9(%r12)
    jmp Lmn_ret
Lmn_hash_def:
    movl $CS_ALNUM36, %edi
    call pm_sp
    movq %rax, %rbx
    movl $1, %r13d
Lmn_hash:
    movq %rbx, %rdi
    movq %r13, %rsi
    call pm_fnv1a64
    movq %rax, %r14
    movl $CS_ALNUM36, %edi
    call pm_sp
    movq %rax, %r13
    xorl %ecx, %ecx
    movl $36, %r8d
Lmn_b36:
    movq %r14, %rax
    xorl %edx, %edx
    divq %r8
    movzbl (%r13,%rdx), %esi
    movb %sil, (%r12,%rcx)
    movq %rax, %r14
    incq %rcx
    cmpq $9, %rcx
    jb Lmn_b36
    movb $0, 9(%r12)
Lmn_ret:
    addq $32, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_m_build_body:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $168, %rsp
    movq %rdi, %rbx
    movq %rsi, 136(%rsp)
    movq %rdx, %r12
    movq %rcx, %r13
    movq %r8, 104(%rsp)
    movl %r9d, %eax
    movq %rax, 112(%rsp)
    movq %rbx, %rdi
    movl $CS_SCR_M_HDR, %esi
    leaq 104(%rsp), %rdx
    call pm_jemit
    movq %rbx, %rdi
    movq 136(%rsp), %rsi
    movl $TOOL_FMT_MISTRAL, %edx
    call pm_emit_tools_json
    movq %r12, %rdi
    movq %r13, %rsi
    leaq 64(%rsp), %rdx
    call pm_cl_find_img_user
    movq %rax, 72(%rsp)
    movq %rbx, %rdi
    movl $CS_M_J_MSGS, %esi
    call pm_bcs
    movq $0, 32(%rsp)
    xorl %r14d, %r14d
    xorl %ebp, %ebp
Lmbb_schk:
    cmpq %r13, %r14
    jae Lmbb_semit
    imulq $SZ_PM_MSG, %r14, %rax
    addq %r12, %rax
    cmpl $0, OFF_MSG_ROLE(%rax)
    jne Lmbb_schkn
    cmpq $0, OFF_MSG_TEXT_LEN(%rax)
    je Lmbb_schkn
    movl $1, %ebp
    jmp Lmbb_semit
Lmbb_schkn:
    incq %r14
    jmp Lmbb_schk
Lmbb_semit:
    testl %ebp, %ebp
    jnz Lmbb_ml0
    movq 136(%rsp), %rax
    testq %rax, %rax
    jz Lmbb_ml0
    movq OFF_PCFG_SYS(%rax), %r15
    testq %r15, %r15
    jz Lmbb_ml0
    cmpb $0, (%r15)
    je Lmbb_ml0
    movq %rbx, %rdi
    leaq 32(%rsp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $CS_M_J_RSYS, %esi
    movq %r15, %rdx
    call pm_bkv
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
Lmbb_ml0:
    xorl %r14d, %r14d
Lmbb_mloop:
    cmpq %r13, %r14
    jae Lmbb_end
    imulq $SZ_PM_MSG, %r14, %r15
    addq %r12, %r15
    movl OFF_MSG_ROLE(%r15), %eax
    testl %eax, %eax
    jz Lmbb_sys
    cmpl $1, %eax
    je Lmbb_user
    cmpl $2, %eax
    je Lmbb_asst
    cmpl $3, %eax
    je Lmbb_tool
    jmp Lmbb_mnext
Lmbb_sys:
    cmpq $0, OFF_MSG_TEXT_LEN(%r15)
    je Lmbb_mnext
    movq %rbx, %rdi
    leaq 32(%rsp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $CS_M_J_RSYS, %esi
    movq OFF_MSG_TEXT(%r15), %rdx
    movq OFF_MSG_TEXT_LEN(%r15), %rcx
    call pm_bkvn
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    jmp Lmbb_mnext
Lmbb_user:
    movq %rbx, %rdi
    leaq 32(%rsp), %rsi
    call pm_comma
    cmpq 64(%rsp), %r15
    je Lmbb_u_img
    movq %rbx, %rdi
    movl $CS_M_J_RUSER, %esi
    movq OFF_MSG_TEXT(%r15), %rdx
    movq OFF_MSG_TEXT_LEN(%r15), %rcx
    call pm_bkvn
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    jmp Lmbb_mnext
Lmbb_u_img:
    movq %rbx, %rdi
    movl $CS_M_J_RUARR, %esi
    movq OFF_MSG_TEXT(%r15), %rdx
    movq OFF_MSG_TEXT_LEN(%r15), %rcx
    call pm_bkvn
    movq %rbx, %rdi
    movq 72(%rsp), %rsi
    movl $CS_SCR_M_UIMG, %edx
    call pm_cl_emit_img
    testl %eax, %eax
    jz Lmbb_mnext
    jmp Lmbb_ret
Lmbb_asst:
    movq OFF_MSG_TC_CNT(%r15), %rax
    movq %rax, 144(%rsp)
    testq %rax, %rax
    jnz Lmbb_a_go
    cmpq $0, OFF_MSG_TEXT_LEN(%r15)
    je Lmbb_mnext
Lmbb_a_go:
    movq %rbx, %rdi
    leaq 32(%rsp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $CS_M_J_RASST, %esi
    call pm_bcs
    movq OFF_MSG_TEXT(%r15), %rdx
    movq OFF_MSG_TEXT_LEN(%r15), %rcx
    testq %rdx, %rdx
    jz Lmbb_a_tcs
    testq %rcx, %rcx
    jz Lmbb_a_tcs
    movq %rbx, %rdi
    movl $CS_M_J_ACONT, %esi
    call pm_bkvn
    movq %rbx, %rdi
    movl $CS_M_J_ACEND, %esi
    call pm_bcs
Lmbb_a_tcs:
    cmpq $0, 144(%rsp)
    je Lmbb_a_end
    movq %rbx, %rdi
    movl $CS_M_J_ATCS, %esi
    call pm_bcs
    xorl %ebp, %ebp
Lmbb_a_tcl:
    cmpq 144(%rsp), %rbp
    jae Lmbb_a_tce
    testq %rbp, %rbp
    jz Lmbb_a_tc0
    movq %rbx, %rdi
    movl $0x2c, %esi
    call pm_buf_append_char
Lmbb_a_tc0:
    movq OFF_MSG_TCS(%r15), %rax
    movq %rbp, %rdx
    shlq $5, %rdx
    addq %rdx, %rax
    movq %rax, 48(%rsp)
    movq OFF_TC_ID(%rax), %rdi
    leaq 88(%rsp), %rsi
    call l_m_norm_id
    movq %rsp, %rdi
    movl $128, %esi
    call pm_buf_init
    movq 48(%rsp), %rax
    movq %rsp, %rdi
    movq OFF_TC_ARGS(%rax), %rsi
    movq OFF_TC_ARGS_LEN(%rax), %rdx
    call pm_append_raw_json
    leaq 88(%rsp), %rax
    movq %rax, 104(%rsp)
    movq 48(%rsp), %rax
    movq OFF_TC_NAME(%rax), %rax
    movq %rax, 112(%rsp)
    movq 0(%rsp), %rax
    movq 8(%rsp), %rdx
    movq %rax, 120(%rsp)
    movq %rdx, 128(%rsp)
    movq %rbx, %rdi
    movl $CS_SCR_M_TC, %esi
    leaq 104(%rsp), %rdx
    call pm_jemit
    movq %rsp, %rdi
    call pm_buf_free
    incq %rbp
    jmp Lmbb_a_tcl
Lmbb_a_tce:
    movq %rbx, %rdi
    movl $0x5d, %esi
    call pm_buf_append_char
Lmbb_a_end:
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    jmp Lmbb_mnext
Lmbb_tool:
    movq %rbx, %rdi
    leaq 32(%rsp), %rsi
    call pm_comma
    movq OFF_MSG_TCID(%r15), %rdi
    leaq 88(%rsp), %rsi
    call l_m_norm_id
    movq %rbx, %rdi
    movl $CS_M_J_RTOOL, %esi
    leaq 88(%rsp), %rdx
    call pm_bkv
    movq OFF_MSG_TNAME(%r15), %rdx
    testq %rdx, %rdx
    jz Lmbb_t_noname
    cmpb $0, (%rdx)
    je Lmbb_t_noname
    movq %rbx, %rdi
    movl $CS_M_J_TNAME, %esi
    call pm_bkv
Lmbb_t_noname:
    movq %rsp, %rdi
    movl $128, %esi
    call pm_buf_init
    cmpb $0, OFF_MSG_IS_ERR(%r15)
    je Lmbb_t_noepfx
    movq %rsp, %rdi
    movl $CS_M_ERR_PFX, %esi
    call pm_bcs
Lmbb_t_noepfx:
    movq OFF_MSG_TEXT(%r15), %rsi
    movq OFF_MSG_TEXT_LEN(%r15), %rdx
    testq %rsi, %rsi
    jz Lmbb_t_empty
    testq %rdx, %rdx
    jz Lmbb_t_empty
    movq %rsp, %rdi
    call pm_buf_append
    jmp Lmbb_t_emit
Lmbb_t_empty:
    movq %rsp, %rdi
    movl $CS_M_NO_OUT, %esi
    call pm_bcs
Lmbb_t_emit:
    movq %rbx, %rdi
    movl $CS_M_J_TCONT, %esi
    movq 0(%rsp), %rdx
    movq 8(%rsp), %rcx
    call pm_bkvn
    movq %rsp, %rdi
    call pm_buf_free
    movq %rbx, %rdi
    movl $CS_M_J_TEND, %esi
    call pm_bcs
Lmbb_mnext:
    incq %r14
    jmp Lmbb_mloop
Lmbb_end:
    movq %rbx, %rdi
    movl $CS_G_J_ARR_END, %esi
    call pm_bcs
    xorl %eax, %eax
Lmbb_ret:
    addq $168, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_m_parse_chunk:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $152, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movl %edx, 44(%rsp)
    call pm_cl_check_err_fields
    testl %eax, %eax
    jnz Lmpc_done
    movq %r12, %rdi
    movl $CS_K_USAGE, %esi
    call pm_jog
    testq %rax, %rax
    jz Lmpc_choices
    movq %rax, %r13
    movq %r13, %rdi
    movl $CS_M_USG_KEYS, %esi
    movq %rsp, %rdx
    call pm_jgn_u64_tbl
    movq 0(%rsp), %rax
    movq 8(%rsp), %rcx
    movq 16(%rsp), %rdx
    movq %rax, 128(%rsp)
    movq %rcx, 136(%rsp)
    movq %rdx, 144(%rsp)
    xorl %r14d, %r14d
    movq %r13, %rdi
    movl $CS_K_PTD1, %esi
    call pm_jog
    testq %rax, %rax
    jnz Lmpc_u_ptd
    movq %r13, %rdi
    movl $CS_K_PTD2, %esi
    call pm_jog
    testq %rax, %rax
    jz Lmpc_u_nc
Lmpc_u_ptd:
    movq %rax, %rdi
    movl $CS_K_CACHED_T, %esi
    movq %rsp, %rdx
    call pm_jgn
    testl %eax, %eax
    jnz Lmpc_u_cset
Lmpc_u_nc:
    movq %r13, %rdi
    movl $CS_K_NCACHED_T, %esi
    movq %rsp, %rdx
    call pm_jgn
    testl %eax, %eax
    jz Lmpc_u_store
Lmpc_u_cset:
    movsd 0(%rsp), %xmm0
    xorpd %xmm1, %xmm1
    ucomisd %xmm1, %xmm0
    jbe Lmpc_u_store
    cvttsd2siq %xmm0, %r14
    testq %r14, %r14
    jns Lmpc_u_store
    xorl %r14d, %r14d
Lmpc_u_store:
    movq 128(%rsp), %rax
    movq 136(%rsp), %rcx
    movq 144(%rsp), %rdx
    cmpq %rax, %r14
    cmovaq %rax, %r14
    subq %r14, %rax
    leaq OFF_CS_USAGE(%rbx), %rsi
    movq %rax, OFF_USG_IN(%rsi)
    movq %rcx, OFF_USG_OUT(%rsi)
    movq %r14, OFF_USG_CR(%rsi)
    movq $0, OFF_USG_CW(%rsi)
    testq %rdx, %rdx
    jnz Lmpc_utot
    leaq (%rax,%rcx), %rdx
    addq %r14, %rdx
Lmpc_utot:
    movq %rdx, OFF_USG_TOT(%rsi)
Lmpc_choices:
    movq %r12, %rdi
    movl $CS_K_CHOICES, %esi
    call pm_jog
    testq %rax, %rax
    jz Lmpc_done
    cmpl $4, OFF_JVAL_TYPE(%rax)
    jne Lmpc_done
    movq OFF_JVAL_ARR_ITEMS(%rax), %rdx
    movq OFF_JVAL_ARR_COUNT(%rax), %rcx
    testq %rcx, %rcx
    jz Lmpc_done
    movq (%rdx), %rax
    testq %rax, %rax
    jz Lmpc_done
    movq %rax, 96(%rsp)
    movq %rax, %rdi
    movl $CS_K_FIN_RSN, %esi
    leaq 16(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lmpc_delta
    movl $1, OFF_CS_GOTFIN(%rbx)
    movq 16(%rsp), %r13
    movq 24(%rsp), %r14
    movq %r13, %rdi
    movq %r14, %rsi
    movl $CS_M_STOP_TBL, %edx
    call pm_str_table_match
    testl %eax, %eax
    js Lmpc_fin_oth
    cmpl $4, %eax
    je Lmpc_fin_srv
    movl $2, %edx
    cmpl $2, %eax
    cmovael %edx, %eax
    movl %eax, OFF_CS_STOP(%rbx)
    jmp Lmpc_delta
Lmpc_fin_srv:
    movl $3, OFF_CS_STOP(%rbx)
    movq %rbx, %rdi
    movl $CS_M_ERR_SRV, %esi
    call pm_cl_set_err_id
    jmp Lmpc_delta
Lmpc_fin_oth:
    movl $3, OFF_CS_STOP(%rbx)
    movq %rbx, %rdi
    movl $CS_G_ERR_STOP, %esi
    call pm_cl_set_err_id
    leaq OFF_CS_ERR(%rbx), %rdi
    movq %r13, %rsi
    movq %r14, %rdx
    call pm_buf_append
Lmpc_delta:
    movl $CS_K_MESSAGE, %esi
    movl $CS_K_DELTA, %eax
    cmpl $0, 44(%rsp)
    cmovnel %eax, %esi
    movq 96(%rsp), %rdi
    call pm_jog
    movq %rax, 104(%rsp)
    testq %rax, %rax
    jz Lmpc_done
    movq %rax, %rdi
    movl $CS_K_CONTENT, %esi
    call pm_jog
    testq %rax, %rax
    jz Lmpc_tcs
    movl OFF_JVAL_TYPE(%rax), %edx
    cmpl $3, %edx
    jne Lmpc_carr
    movq OFF_JVAL_STR(%rax), %rsi
    movq (OFF_JVAL_STR + 8)(%rax), %rdx
    testq %rdx, %rdx
    jz Lmpc_tcs
    movq %rbx, %rdi
    call pm_cl_emit_text
    jmp Lmpc_tcs
Lmpc_carr:
    cmpl $4, %edx
    jne Lmpc_tcs
    movq OFF_JVAL_ARR_ITEMS(%rax), %rdx
    movq OFF_JVAL_ARR_COUNT(%rax), %rcx
    movq %rdx, 112(%rsp)
    movq %rcx, 120(%rsp)
    xorl %r13d, %r13d
Lmpc_cloop:
    cmpq 120(%rsp), %r13
    jae Lmpc_tcs
    movq 112(%rsp), %rax
    movq (%rax,%r13,8), %r14
    testq %r14, %r14
    jz Lmpc_cnext
    movl OFF_JVAL_TYPE(%r14), %edx
    cmpl $3, %edx
    jne Lmpc_cobj
    movq OFF_JVAL_STR(%r14), %rsi
    movq (OFF_JVAL_STR + 8)(%r14), %rdx
    testq %rdx, %rdx
    jz Lmpc_cnext
    movq %rbx, %rdi
    call pm_cl_emit_text
    jmp Lmpc_cnext
Lmpc_cobj:
    cmpl $5, %edx
    jne Lmpc_cnext
    movq %r14, %rdi
    movl $CS_V_K_TYPE, %esi
    leaq 16(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lmpc_cnext
    movq 16(%rsp), %rdi
    movq 24(%rsp), %rsi
    movl $CS_K_TEXT, %edx
    call pm_seq
    testl %eax, %eax
    jz Lmpc_cnext
    movq %r14, %rdi
    movl $CS_K_TEXT, %esi
    leaq 16(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lmpc_cnext
    movq %rbx, %rdi
    movq 16(%rsp), %rsi
    movq 24(%rsp), %rdx
    call pm_cl_emit_text
Lmpc_cnext:
    incq %r13
    jmp Lmpc_cloop
Lmpc_tcs:
    movq 104(%rsp), %rdi
    movl $CS_K_TCALLS, %esi
    call pm_jog
    testq %rax, %rax
    jz Lmpc_done
    cmpl $4, OFF_JVAL_TYPE(%rax)
    jne Lmpc_done
    movq OFF_JVAL_ARR_ITEMS(%rax), %rdx
    movq OFF_JVAL_ARR_COUNT(%rax), %rcx
    movq %rdx, 112(%rsp)
    movq %rcx, 120(%rsp)
    xorl %r13d, %r13d
Lmpc_tcloop:
    cmpq 120(%rsp), %r13
    jae Lmpc_done
    movq 112(%rsp), %rax
    movq (%rax,%r13,8), %r15
    testq %r15, %r15
    jz Lmpc_tcnext
    movl $0, 40(%rsp)
    movq $0, 16(%rsp)
    movq $0, 24(%rsp)
    movq %r15, %rdi
    movl $CS_K_ID, %esi
    leaq 16(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lmpc_tc_idx
    movq 16(%rsp), %rdi
    movq 24(%rsp), %rsi
    testq %rsi, %rsi
    jz Lmpc_tc_idx
    movl $CS_M_NULL, %edx
    call pm_seq
    testl %eax, %eax
    jnz Lmpc_tc_idx
    movl $1, 40(%rsp)
Lmpc_tc_idx:
    cmpl $0, 44(%rsp)
    je Lmpc_tc_noidx
    movq %r15, %rdi
    movl $CS_K_INDEX, %esi
    movq %rsp, %rdx
    call pm_jgn
    testl %eax, %eax
    jz Lmpc_tc_noidx
    cvttsd2siq 0(%rsp), %rax
    movq %rax, 32(%rsp)
    movq %rbx, %rdi
    movq %rax, %rsi
    call pm_cl_slot_find_bidx
    movq %rax, %rbp
    testq %rbp, %rbp
    jnz Lmpc_tc_have
    jmp Lmpc_tc_alloc
Lmpc_tc_noidx:
    cmpl $0, 40(%rsp)
    je Lmpc_tc_new
    movq %rbx, %rdi
    movq 16(%rsp), %rsi
    movq 24(%rsp), %rdx
    call pm_cl_slot_find_id
    movq %rax, %rbp
    testq %rbp, %rbp
    jnz Lmpc_tc_have
Lmpc_tc_new:
    movl OFF_CS_TCCNT(%rbx), %eax
    movq %rax, 32(%rsp)
Lmpc_tc_alloc:
    movq %rbx, %rdi
    movl OFF_CS_TCCNT(%rbx), %esi
    call pm_cl_slot_get
    movq %rax, %rbp
    testq %rbp, %rbp
    jz Lmpc_done
    movq 32(%rsp), %rax
    movq %rax, OFF_CTC_BIDX(%rbp)
Lmpc_tc_have:
    cmpq $0, (OFF_CTC_ID + OFF_BUF_LEN)(%rbp)
    jne Lmpc_tc_fn2
    cmpl $0, 40(%rsp)
    je Lmpc_tc_genid
    leaq OFF_CTC_ID(%rbp), %rdi
    movq 16(%rsp), %rsi
    movq 24(%rsp), %rdx
    call pm_buf_append
    jmp Lmpc_tc_fn2
Lmpc_tc_genid:
    movl $CS_M_TC_SEED, %edi
    call pm_sp
    leaq 48(%rsp), %rdi
    movl $32, %esi
    movq %rax, %rdx
    movq 32(%rsp), %rcx
    xorl %eax, %eax
    call snprintf@PLT
    leaq 48(%rsp), %rdi
    leaq 80(%rsp), %rsi
    call l_m_norm_id
    leaq OFF_CTC_ID(%rbp), %rdi
    leaq 80(%rsp), %rsi
    movl $9, %edx
    call pm_buf_append
Lmpc_tc_fn2:
    movq %r15, %rdi
    movl $CS_K_FUNC, %esi
    call pm_jog
    movq %rax, %r15
    testq %r15, %r15
    jz Lmpc_tcnext
    movq %r15, %rdi
    movl $CS_K_NAME, %esi
    leaq 16(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lmpc_tc_arg
    cmpq $0, (OFF_CTC_NAME + OFF_BUF_LEN)(%rbp)
    jne Lmpc_tc_arg
    leaq OFF_CTC_NAME(%rbp), %rdi
    movq 16(%rsp), %rsi
    movq 24(%rsp), %rdx
    call pm_buf_append
Lmpc_tc_arg:
    movq %r15, %rdi
    movl $CS_K_ARGUMENTS, %esi
    call pm_jog
    testq %rax, %rax
    jz Lmpc_tcnext
    cmpl $3, OFF_JVAL_TYPE(%rax)
    jne Lmpc_tc_argobj
    movq OFF_JVAL_STR(%rax), %rsi
    movq (OFF_JVAL_STR + 8)(%rax), %rdx
    leaq OFF_CTC_ARGS(%rbp), %rdi
    call pm_buf_append
    jmp Lmpc_tcnext
Lmpc_tc_argobj:
    movq %rax, %rdi
    leaq OFF_CTC_ARGS(%rbp), %rsi
    call pm_json_stringify
Lmpc_tcnext:
    incq %r13
    jmp Lmpc_tcloop
Lmpc_done:
    addq $152, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_m_parse_raw_chunk:
    xorl %edx, %edx
    jmp l_m_parse_chunk

.p2align 4
l_m_parse_sse_chunk:
    movl $1, %edx
    jmp l_m_parse_chunk

.p2align 4
l_m_handle_sse:
    leaq l_m_parse_sse_chunk(%rip), %rdx
    jmp pm_cl_handle_sse_json

.p2align 4
l_m_on_bytes:
    leaq l_m_handle_sse(%rip), %rcx
    jmp pm_cl_sse_on_bytes

.globl pm_mistral_stream
.type pm_mistral_stream, @function
.p2align 4
pm_mistral_stream:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $840, %rsp
    movq %rdi, %rbx
    movq %rsi, 32(%rsp)
    movq %rdx, 40(%rsp)
    movq %rcx, %r12
    movq %r8, 16(%rsp)
    movq %r9, 24(%rsp)
    movq 16(%rbp), %r13
    call pm_str_ensure
    movq %rbx, %rdi
    movq %r12, %rsi
    call pm_cl_abort_if
    testl %eax, %eax
    jnz Lms_exit
    movq %r13, %rdi
    movl $CS_M_DEF_MOD, %esi
    call pm_cl_resolve_model
    movq %rax, %r14
    movl %edx, 48(%rsp)
    movl $1, %edi
    movl $M_KEY_CAP, %esi
    call calloc@PLT
    movq %rax, %r15
    testq %r15, %r15
    jz Lms_exit
    leaq 56(%rsp), %rdi
    movl $256, %esi
    call pm_buf_init
    movq %r13, %rdi
    movl $CS_M_ENV_KEY, %esi
    movq %r15, %rdx
    movl $M_KEY_CAP, %ecx
    call pm_cl_resolve_key
    movl %eax, 52(%rsp)
    testl %eax, %eax
    jge Lms_key_ok
    movl %eax, %edi
    call pm_cl_err_cfg_id
    movl %eax, %esi
    jmp Lms_err_id
Lms_key_ok:
    leaq 56(%rsp), %rdi
    movq %r13, %rsi
    xorl %edx, %edx
    movl $CS_M_DEF_URL, %ecx
    call pm_cl_url_base
    movq (56 + OFF_BUF_DATA)(%rsp), %rdi
    movl $CS_M_DEF_URL, %esi
    call pm_scmp
    testl %eax, %eax
    jnz Lms_url_path
    cmpl $0, 52(%rsp)
    jne Lms_url_path
    movl $CS_M_ERR_KEY, %esi
    jmp Lms_err_id
Lms_url_path:
    movq (56 + OFF_BUF_DATA)(%rsp), %rdi
    movq (56 + OFF_BUF_LEN)(%rsp), %rsi
    movl $CS_M_P_CHAT, %edx
    call pm_sends
    testl %eax, %eax
    jnz Lms_build
    movq (56 + OFF_BUF_DATA)(%rsp), %rdi
    movq (56 + OFF_BUF_LEN)(%rsp), %rsi
    movl $CS_V_P_V1, %edx
    call pm_sends
    movl $CS_M_P_V1CHAT, %esi
    movl $CS_M_P_CHAT, %edx
    testl %eax, %eax
    cmovnel %edx, %esi
    leaq 56(%rsp), %rdi
    call pm_bcs
Lms_build:
    leaq 80(%rsp), %rdi
    movl $1024, %esi
    call pm_buf_init
    leaq 80(%rsp), %rdi
    movq %r13, %rsi
    movq 32(%rsp), %rdx
    movq 40(%rsp), %rcx
    movq %r14, %r8
    movl 48(%rsp), %r9d
    call l_m_build_body
    testl %eax, %eax
    jz Lms_do_http
    leaq 80(%rsp), %rdi
    call pm_buf_free
    movl $CS_IMAGE_ERR, %esi
Lms_err_id:
    movq %rbx, %rdi
    call pm_cl_make_err_id
    jmp Lms_clean_url
Lms_do_http:
    movl $7, %edi
    movq %r12, %rsi
    movq 16(%rsp), %rdx
    movq 24(%rsp), %rcx
    call pm_cl_state_new
    movq %rax, %r13
    leaq 104(%rsp), %rdi
    movl $128, %esi
    call pm_buf_init
    leaq 128(%rsp), %r14
    movl $CS_HDR_CT, %edi
    call pm_sp
    movq %rax, (%r14)
    addq $8, %r14
    movl $CS_HDR_ACCEPT_SSE, %edi
    call pm_sp
    movq %rax, (%r14)
    addq $8, %r14
    cmpb $0, (%r15)
    je Lms_hdr_null
    leaq 104(%rsp), %rdi
    movl $CS_HDR_AUTH, %esi
    movq %r15, %rdx
    movq %r14, %rcx
    call pm_cl_hdr_kv
    movq %rax, %r14
Lms_hdr_null:
    movq $0, (%r14)
    leaq 168(%rsp), %rax
    movq %rax, 0(%rsp)
    leaq 544(%rsp), %rax
    movq %rax, 8(%rsp)
    movq (56 + OFF_BUF_DATA)(%rsp), %rdi
    leaq 128(%rsp), %rsi
    leaq 80(%rsp), %rdx
    movq %r12, %rcx
    leaq l_m_on_bytes(%rip), %r8
    movq %r13, %r9
    call pm_cl_http_post
    movl %eax, 48(%rsp)
    leaq 104(%rsp), %rdi
    call pm_buf_zero_free
    movq %r15, %rdi
    movl $M_KEY_CAP, %esi
    call pm_zero
    movq %r13, %rdi
    leaq l_m_handle_sse(%rip), %rsi
    call pm_cl_sse_end
    movq %r13, %rdi
    movl 48(%rsp), %esi
    movq 168(%rsp), %rdx
    leaq l_m_parse_raw_chunk(%rip), %rcx
    movl $1, %r8d
    call pm_cl_parse_raw_if
    movq %rbx, %rdi
    movq %r13, %rsi
    movl 48(%rsp), %edx
    movq 168(%rsp), %rcx
    leaq 544(%rsp), %r8
    call pm_cl_finish
    movq %r13, %rdi
    call pm_cl_state_free
    leaq 80(%rsp), %rdi
    call pm_buf_free
Lms_clean_url:
    leaq 56(%rsp), %rdi
    call pm_buf_free
    movq %r15, %rdi
    movl $M_KEY_CAP, %esi
    call pm_zero_free
Lms_exit:
    movq %rbx, %rax
    addq $840, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.section .note.GNU-stack,"",@progbits

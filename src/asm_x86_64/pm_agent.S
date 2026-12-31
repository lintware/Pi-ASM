.include "pm_asm_abi_linux_x86_64.inc"
.include "pm_common_defs.inc"

.equ OFF_GATE_AGENT, 0
.equ OFF_GATE_TC, 8
.equ OFF_GATE_SETTLED, 16
.equ OFF_GATE_LOCK, 24
.equ SZ_GATE, 32

.equ OFF_PC_AGENT, 0
.equ OFF_PC_TC, 8
.equ OFF_PC_TOOL, 16
.equ OFF_PC_ARENA, 24
.equ OFF_PC_ARGS, 56
.equ OFF_PC_RES, 64
.equ OFF_PC_IMM, 192
.equ OFF_PC_SPAWN, 193
.equ OFF_PC_THREAD, 200
.equ OFF_PC_LOCK, 208
.equ SZ_PCALL, 224

.equ OFF_DCTX_AGENT, 0
.equ OFF_DCTX_PARTIAL, 8

.text

.p2align 4
.Ll_dup_opt:
    testq %rdi, %rdi
    jz .Ldo_n
    jmp strdup@PLT
.Ldo_n:
    xorl %eax, %eax
    ret

.p2align 4
.Ll_dup_empty:
    testq %rdi, %rdi
    jnz .Lde_g
    subq $8, %rsp
    call pm_str_ensure@PLT
    movl $CS_EMPTY, %edi
    call pm_sp@PLT
    movq %rax, %rdi
    addq $8, %rsp
.Lde_g:
    jmp strdup@PLT

.p2align 4
.Ll_dup_str_len:
    pushq %rbx
    pushq %rbp
    subq $8, %rsp
    movq %rsi, %rbx
    call .Ll_dup_empty
    movq %rax, %rbp
    movq %rax, %rdi
    call strlen@PLT
    movq %rbp, (%rbx)
    movq %rax, 8(%rbx)
    addq $8, %rsp
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_make_msg:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movl %edx, %r12d
    movl %ecx, %r13d
    movq %rbx, %rdi
    movl $SZ_PM_MSG, %esi
    call pm_zero@PLT
    movl %r12d, OFF_MSG_ROLE(%rbx)
    movl %r13d, OFF_MSG_STOP(%rbx)
    movq %rbp, %rdi
    leaq OFF_MSG_TEXT(%rbx), %rsi
    call .Ll_dup_str_len
    call pm_now_ms@PLT
    movq %rax, OFF_MSG_TS(%rbx)
    movq %rbx, %rax
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.globl pm_msg_system
.type pm_msg_system, @function
.p2align 4
pm_msg_system:
    xorl %edx, %edx
    xorl %ecx, %ecx
    jmp .Ll_make_msg

.globl pm_msg_user
.type pm_msg_user, @function
.p2align 4
pm_msg_user:
    movl $1, %edx
    xorl %ecx, %ecx
    jmp .Ll_make_msg

.globl pm_msg_assistant
.type pm_msg_assistant, @function
.p2align 4
pm_msg_assistant:
    movl %edx, %ecx
    movl $2, %edx
    jmp .Ll_make_msg

.globl pm_msg_add_tool_call
.type pm_msg_add_tool_call, @function
.p2align 4
pm_msg_add_tool_call:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rcx, %r14
    movq OFF_MSG_TC_CNT(%rbx), %r15
    leaq 1(%r15), %rsi
    movq %rsi, OFF_MSG_TC_CNT(%rbx)
    shlq $5, %rsi
    movq OFF_MSG_TCS(%rbx), %rdi
    call realloc@PLT
    movq %rax, OFF_MSG_TCS(%rbx)
    movq %r15, %rbp
    shlq $5, %rbp
    addq %rax, %rbp
    movq %r12, %rdi
    call .Ll_dup_empty
    movq %rax, OFF_TC_ID(%rbp)
    movq %r13, %rdi
    call .Ll_dup_empty
    movq %rax, OFF_TC_NAME(%rbp)
    testq %r14, %r14
    jnz .Lmatc_a
    call pm_str_ensure@PLT
    movl $RS_EOBJ, %edi
    call pm_sp@PLT
    movq %rax, %r14
.Lmatc_a:
    movq %r14, %rdi
    leaq OFF_TC_ARGS(%rbp), %rsi
    call .Ll_dup_str_len
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_clone_str_list:
    testq %rsi, %rsi
    jz .Lcsl_e
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq %rbp, %rdi
    movl $8, %esi
    call calloc@PLT
    movq %rax, %r12
    movq %rax, %r13
.Lcsl_lp:
    movq (%rbx), %rdi
    addq $8, %rbx
    call strdup@PLT
    movq %rax, (%r13)
    addq $8, %r13
    decq %rbp
    jnz .Lcsl_lp
    movq %r12, %rax
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret
.Lcsl_e:
    xorl %eax, %eax
    ret

.p2align 4
.Ll_free_str_list:
    pushq %rbx
    pushq %rbp
    pushq %r12
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq %rdi, %r12
.Lfsl_lp:
    testq %rbp, %rbp
    jz .Lfsl_dn
    movq (%r12), %rdi
    addq $8, %r12
    call free@PLT
    decq %rbp
    jmp .Lfsl_lp
.Lfsl_dn:
    movq %rbx, %rdi
    call free@PLT
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_free_msgs:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movl %edx, %r12d
    movq %rdi, %r13
.Lfm_lp:
    testq %rbp, %rbp
    jz .Lfm_dn
    movq %r13, %rdi
    call pm_msg_free@PLT
    addq $SZ_PM_MSG, %r13
    decq %rbp
    jmp .Lfm_lp
.Lfm_dn:
    testl %r12d, %r12d
    jz .Lfm_end
    movq %rbx, %rdi
    call free@PLT
.Lfm_end:
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.globl pm_msg_clone
.type pm_msg_clone, @function
.p2align 4
pm_msg_clone:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movq %rsi, %rbp
    movl $SZ_PM_MSG, %edx
    call memcpy@PLT
    movq OFF_MSG_TEXT(%rbp), %rdi
    movq OFF_MSG_TEXT_LEN(%rbp), %rsi
    testq %rdi, %rdi
    jz .Lmc_nt
    call strndup@PLT
    jmp .Lmc_st
.Lmc_nt:
    xorl %eax, %eax
.Lmc_st:
    movq %rax, OFF_MSG_TEXT(%rbx)
    movq OFF_MSG_TCID(%rbp), %rdi
    call .Ll_dup_opt
    movq %rax, OFF_MSG_TCID(%rbx)
    movq OFF_MSG_TNAME(%rbp), %rdi
    call .Ll_dup_opt
    movq %rax, OFF_MSG_TNAME(%rbx)
    movq OFF_MSG_ERRMSG(%rbp), %rdi
    call .Ll_dup_opt
    movq %rax, OFF_MSG_ERRMSG(%rbx)
    movq $0, OFF_MSG_TCS(%rbx)
    movq OFF_MSG_TCS(%rbp), %r12
    movq OFF_MSG_TC_CNT(%rbp), %r13
    testq %r13, %r13
    jz .Lmc_ntc
    movq %r13, %rdi
    movl $SZ_PM_TOOL_CALL, %esi
    call calloc@PLT
    movq %rax, OFF_MSG_TCS(%rbx)
    movq %rax, %r14
.Lmc_tcl:
    movq OFF_TC_ID(%r12), %rdi
    call strdup@PLT
    movq %rax, OFF_TC_ID(%r14)
    movq OFF_TC_NAME(%r12), %rdi
    call strdup@PLT
    movq %rax, OFF_TC_NAME(%r14)
    movq OFF_TC_ARGS(%r12), %rdi
    movq OFF_TC_ARGS_LEN(%r12), %rsi
    movq %rsi, OFF_TC_ARGS_LEN(%r14)
    call strndup@PLT
    movq %rax, OFF_TC_ARGS(%r14)
    addq $SZ_PM_TOOL_CALL, %r14
    addq $SZ_PM_TOOL_CALL, %r12
    decq %r13
    jnz .Lmc_tcl
.Lmc_ntc:
    movq OFF_MSG_TADD(%rbp), %rdi
    movq OFF_MSG_TADD_CNT(%rbp), %rsi
    call .Ll_clone_str_list
    movq %rax, OFF_MSG_TADD(%rbx)
    movq OFF_MSG_TREM(%rbp), %rdi
    movq OFF_MSG_TREM_CNT(%rbp), %rsi
    call .Ll_clone_str_list
    movq %rax, OFF_MSG_TREM(%rbx)
    movq %rbx, %rax
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.globl pm_msg_free
.type pm_msg_free, @function
.p2align 4
pm_msg_free:
    pushq %rbx
    pushq %rbp
    pushq %r12
    movq %rdi, %rbx
    movq OFF_MSG_TEXT(%rbx), %rdi
    call free@PLT
    movq OFF_MSG_TCID(%rbx), %rdi
    call free@PLT
    movq OFF_MSG_TNAME(%rbx), %rdi
    call free@PLT
    movq OFF_MSG_ERRMSG(%rbx), %rdi
    call free@PLT
    movq OFF_MSG_TCS(%rbx), %rbp
    movq OFF_MSG_TC_CNT(%rbx), %r12
    testq %r12, %r12
    jz .Lmf_tcd
.Lmf_tcl:
    movq OFF_TC_ID(%rbp), %rdi
    call free@PLT
    movq OFF_TC_NAME(%rbp), %rdi
    call free@PLT
    movq OFF_TC_ARGS(%rbp), %rdi
    call free@PLT
    addq $SZ_PM_TOOL_CALL, %rbp
    decq %r12
    jnz .Lmf_tcl
.Lmf_tcd:
    movq OFF_MSG_TCS(%rbx), %rdi
    call free@PLT
    movq OFF_MSG_TADD(%rbx), %rdi
    movq OFF_MSG_TADD_CNT(%rbx), %rsi
    call .Ll_free_str_list
    movq OFF_MSG_TREM(%rbx), %rdi
    movq OFF_MSG_TREM_CNT(%rbx), %rsi
    call .Ll_free_str_list
    movq %rbx, %rdi
    movl $SZ_PM_MSG, %esi
    call pm_zero@PLT
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_emit_event:
    pushq %rbx
    pushq %rbp
    pushq %r12
    movq %rdi, %rbx
    movq %rsi, %rbp
    xorl %r12d, %r12d
.Lee_lp:
    cmpq OFF_AG_LCNT(%rbx), %r12
    jae .Lee_dn
    movq OFF_AG_LINS(%rbx, %r12, 8), %rax
    testq %rax, %rax
    jz .Lee_nx
    movq %rbp, %rdi
    leaq OFF_AG_SIG(%rbx), %rsi
    movq OFF_AG_LCTXS(%rbx, %r12, 8), %rdx
    call *%rax
.Lee_nx:
    incq %r12
    jmp .Lee_lp
.Lee_dn:
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_emit_simple:
    xorl %ecx, %ecx
.Ll_emit_msg_ev:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    subq $88, %rsp
    movq %rdi, %rbx
    movl %esi, %ebp
    movq %rdx, %r12
    movq %rcx, %r13
    movq %rsp, %rdi
    movl $80, %esi
    call pm_zero@PLT
    movl %ebp, OFF_EV_TYPE(%rsp)
    movq %r12, OFF_EV_MSG(%rsp)
    movq %r13, OFF_EV_DELTA(%rsp)
    movq %rbx, %rdi
    movq %rsp, %rsi
    call .Ll_emit_event
    addq $88, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_emit_tool_ev:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    subq $88, %rsp
    movq %rdi, %rbx
    movl %esi, %ebp
    movq %rdx, %r12
    movq %rcx, %r13
    movq %rsp, %rdi
    movl $80, %esi
    call pm_zero@PLT
    movl %ebp, OFF_EV_TYPE(%rsp)
    movq OFF_TC_ID(%r12), %rax
    movq %rax, OFF_EV_TCID(%rsp)
    movq OFF_TC_NAME(%r12), %rax
    movq %rax, OFF_EV_TNAME(%rsp)
    testq %r13, %r13
    jz .Lete_go
    movq %r13, OFF_EV_TRES(%rsp)
    cmpl $9, %ebp
    jne .Lete_go
    movzbl OFF_TRES_IS_ERR(%r13), %eax
    movb %al, OFF_EV_IS_ERR(%rsp)
    movq OFF_TRES_DUR(%r13), %rax
    movq %rax, OFF_EV_DUR(%rsp)
    movzbl OFF_TRES_HAS_DUR(%r13), %eax
    movb %al, OFF_EV_HAS_DUR(%rsp)
.Lete_go:
    movq %rbx, %rdi
    movq %rsp, %rsi
    call .Ll_emit_event
    addq $88, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_msg_vec_push:
    pushq %rbx
    pushq %rbp
    pushq %r12
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq %rdx, %r12
    movq 8(%rbx), %rax
    movq 16(%rbx), %rcx
    cmpq %rcx, %rax
    jne .Lmvp_st
    shlq $1, %rcx
    testq %rcx, %rcx
    cmovzq %r12, %rcx
    movq %rcx, %r12
    imulq $SZ_PM_MSG, %rcx, %rsi
    movq (%rbx), %rdi
    call realloc@PLT
    movq %rax, (%rbx)
    movq %r12, 16(%rbx)
.Lmvp_st:
    movq 8(%rbx), %rax
    leaq 1(%rax), %rcx
    movq %rcx, 8(%rbx)
    imulq $SZ_PM_MSG, %rax, %rdi
    addq (%rbx), %rdi
    movq %rbp, %rsi
    movl $SZ_PM_MSG, %edx
    call memcpy@PLT
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_agent_push_msg:
    leaq OFF_AG_MSGS(%rdi), %rdi
    movl $16, %edx
    jmp .Ll_msg_vec_push

.p2align 4
.Ll_push_and_emit_msg:
    pushq %rbx
    pushq %rbp
    subq $8, %rsp
    movq %rdi, %rbx
    call .Ll_agent_push_msg
    movq %rax, %rbp
    movq %rbx, %rdi
    movl $4, %esi
    movq %rbp, %rdx
    call .Ll_emit_simple
    movq %rbx, %rdi
    movl $6, %esi
    movq %rbp, %rdx
    call .Ll_emit_simple
    addq $8, %rsp
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_drain_q:
    movl %esi, %eax
    imulq $24, %rax, %rax
    leaq OFF_AG_SQ(%rdi, %rax), %r8
    cmpq $0, 8(%r8)
    jnz .Ldq_go
    movq $0, (%rdx)
    xorl %eax, %eax
    ret
.Ldq_go:
    movl %esi, %eax
    movl OFF_ACFG_SMODE(%rdi, %rax, 4), %ecx
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %r8, %rbx
    movq %rdx, %rbp
    movq 8(%rbx), %r13
    movl $1, %r14d
    cmpl $1, %ecx
    cmoveq %r13, %r14
    imulq $SZ_PM_MSG, %r14, %r12
    movq %r12, %rdi
    call malloc@PLT
    movq %rax, %r15
    movq %r15, %rdi
    movq (%rbx), %rsi
    movq %r12, %rdx
    call memcpy@PLT
    subq %r14, %r13
    movq %r13, 8(%rbx)
    testq %r13, %r13
    jz .Ldq_nm
    movq (%rbx), %rdi
    leaq (%rdi, %r12), %rsi
    imulq $SZ_PM_MSG, %r13, %rdx
    call memmove@PLT
.Ldq_nm:
    movq %r15, (%rbp)
    movq %r14, %rax
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_find_tool:
    pushq %rbx
    pushq %rbp
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq %rbp, %rdi
    call strlen@PLT
    leaq OFF_AG_TOOLS(%rbx), %rdi
    movq %rbp, %rsi
    movq %rax, %rdx
    call pm_tool_registry_find@PLT
    addq $8, %rsp
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_name_in_list:
    pushq %rbx
    pushq %rbp
    pushq %r12
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq %rdx, %r12
.Lnil_lp:
    testq %rbp, %rbp
    jz .Lnil_no
    movq (%rbx), %rdi
    addq $8, %rbx
    movq %r12, %rsi
    call strcmp@PLT
    testl %eax, %eax
    jz .Lnil_yes
    decq %rbp
    jmp .Lnil_lp
.Lnil_yes:
    movl $1, %eax
    jmp .Lnil_dn
.Lnil_no:
    xorl %eax, %eax
.Lnil_dn:
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_push_str_item:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq %rdx, %r12
    movq (%rbp), %r13
    leaq 1(%r13), %rsi
    movq %rsi, (%rbp)
    shlq $3, %rsi
    movq (%rbx), %rdi
    call realloc@PLT
    movq %rax, (%rbx)
    movq %r12, %rdi
    call strdup@PLT
    movq (%rbx), %rcx
    movq %rax, (%rcx, %r13, 8)
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_declare_tool_changes_if_needed:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $216, %rsp
    movq %rdi, %rbx
    movq $0, 0(%rsp)
    movq $0, 8(%rsp)
    movq $0, 16(%rsp)
    movq $0, 24(%rsp)
    movq (OFF_AG_TOOLS + OFF_TREG_COUNT)(%rbx), %r12
    leaq (OFF_AG_TOOLS + OFF_TREG_TOOLS)(%rbx), %r13
.Ldtc_al:
    testq %r12, %r12
    jz .Ldtc_ri
    movq OFF_TDEF_NAME(%r13), %r14
    movq OFF_AG_DECL(%rbx), %rdi
    movq OFF_AG_DECL_CNT(%rbx), %rsi
    movq %r14, %rdx
    call .Ll_name_in_list
    testl %eax, %eax
    jnz .Ldtc_an
    leaq 0(%rsp), %rdi
    leaq 16(%rsp), %rsi
    movq %r14, %rdx
    call .Ll_push_str_item
.Ldtc_an:
    addq $SZ_PM_TOOL_DEF, %r13
    decq %r12
    jmp .Ldtc_al
.Ldtc_ri:
    movq OFF_AG_DECL_CNT(%rbx), %r12
    movq OFF_AG_DECL(%rbx), %r13
.Ldtc_rl:
    testq %r12, %r12
    jz .Ldtc_chk
    movq (%r13), %r14
    addq $8, %r13
    movq %rbx, %rdi
    movq %r14, %rsi
    call .Ll_find_tool
    testq %rax, %rax
    jnz .Ldtc_rn
    leaq 8(%rsp), %rdi
    leaq 24(%rsp), %rsi
    movq %r14, %rdx
    call .Ll_push_str_item
.Ldtc_rn:
    decq %r12
    jmp .Ldtc_rl
.Ldtc_chk:
    movq 16(%rsp), %rax
    orq 24(%rsp), %rax
    jz .Ldtc_dn
    movl $CS_EMPTY, %edi
    call pm_sp@PLT
    leaq 32(%rsp), %rdi
    movq %rax, %rsi
    call pm_msg_system@PLT
    movq 0(%rsp), %rax
    movq 16(%rsp), %rcx
    movq %rax, (32 + OFF_MSG_TADD)(%rsp)
    movq %rcx, (32 + OFF_MSG_TADD_CNT)(%rsp)
    movq 8(%rsp), %rax
    movq 24(%rsp), %rcx
    movq %rax, (32 + OFF_MSG_TREM)(%rsp)
    movq %rcx, (32 + OFF_MSG_TREM_CNT)(%rsp)
    movq OFF_AG_DECL(%rbx), %rdi
    movq OFF_AG_DECL_CNT(%rbx), %rsi
    call .Ll_free_str_list
    movq (OFF_AG_TOOLS + OFF_TREG_COUNT)(%rbx), %r12
    movl $1, %eax
    testq %r12, %r12
    movq %r12, %rdi
    cmovzq %rax, %rdi
    movl $8, %esi
    call calloc@PLT
    movq %rax, OFF_AG_DECL(%rbx)
    movq %r12, OFF_AG_DECL_CNT(%rbx)
    movq %rax, %r14
    leaq (OFF_AG_TOOLS + OFF_TREG_TOOLS)(%rbx), %r13
.Ldtc_cp:
    testq %r12, %r12
    jz .Ldtc_em
    movq OFF_TDEF_NAME(%r13), %rdi
    call strdup@PLT
    movq %rax, (%r14)
    addq $8, %r14
    addq $SZ_PM_TOOL_DEF, %r13
    decq %r12
    jmp .Ldtc_cp
.Ldtc_em:
    movq %rbx, %rdi
    leaq 32(%rsp), %rsi
    call .Ll_push_and_emit_msg
.Ldtc_dn:
    addq $216, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.globl pm_agent_init
.type pm_agent_init, @function
.p2align 4
pm_agent_init:
    pushq %rbx
    pushq %rbp
    subq $184, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    call pm_str_ensure@PLT
    movq %rbx, %rdi
    movl $SZ_PM_AGENT, %esi
    call pm_zero@PLT
    testq %rbp, %rbp
    jz .Lai_nc
    movq %rbx, %rdi
    movq %rbp, %rsi
    movl $SZ_PM_AGENT_CFG, %edx
    call memcpy@PLT
.Lai_nc:
    cmpq $0, OFF_ACFG_CWD(%rbx)
    jne .Lai_cwd
    movl $TS_DOT, %edi
    call pm_sp@PLT
    movq %rax, OFF_ACFG_CWD(%rbx)
.Lai_cwd:
    cmpl $0, OFF_ACFG_TEXEC(%rbx)
    jne .Lai_tx
    movl $2, OFF_ACFG_TEXEC(%rbx)
.Lai_tx:
    leaq OFF_AG_TOOLS(%rbx), %rdi
    call pm_tool_registry_init@PLT
    movb $0, OFF_AG_SIG(%rbx)
    movb $0, OFF_AG_STREAMING(%rbx)
    movq OFF_ACFG_SYS(%rbx), %rsi
    testq %rsi, %rsi
    jz .Lai_dn
    cmpb $0, (%rsi)
    je .Lai_dn
    movq %rsp, %rdi
    call pm_msg_system@PLT
    movq $0, OFF_MSG_TS(%rsp)
    movq %rbx, %rdi
    movq %rsp, %rsi
    call .Ll_agent_push_msg
.Lai_dn:
    addq $184, %rsp
    popq %rbp
    popq %rbx
    ret

.globl pm_agent_destroy
.type pm_agent_destroy, @function
.p2align 4
pm_agent_destroy:
    pushq %rbx
    movq %rdi, %rbx
    leaq OFF_AG_TOOLS(%rbx), %rdi
    call pm_tool_registry_destroy@PLT
    movq OFF_AG_MSGS(%rbx), %rdi
    movq OFF_AG_MSG_CNT(%rbx), %rsi
    movl $1, %edx
    call .Ll_free_msgs
    movq %rbx, %rdi
    call pm_agent_clear_queues@PLT
    movq OFF_AG_SQ(%rbx), %rdi
    call free@PLT
    movq OFF_AG_FQ(%rbx), %rdi
    call free@PLT
    movq OFF_AG_DECL(%rbx), %rdi
    movq OFF_AG_DECL_CNT(%rbx), %rsi
    call .Ll_free_str_list
    movq OFF_AG_GATES(%rbx), %rdi
    movq OFF_AG_GATE_CNT(%rbx), %rsi
    call .Ll_free_str_list
    movq OFF_AG_ERRMSG(%rbx), %rdi
    call free@PLT
    movq %rbx, %rdi
    movl $SZ_PM_AGENT, %esi
    call pm_zero@PLT
    popq %rbx
    ret

.globl pm_agent_subscribe
.type pm_agent_subscribe, @function
.p2align 4
pm_agent_subscribe:
    movq OFF_AG_LCNT(%rdi), %rcx
    xorl %eax, %eax
.Las_lp:
    cmpq $16, %rax
    jae .Las_full
    cmpq %rcx, %rax
    jae .Las_use
    cmpq $0, OFF_AG_LINS(%rdi, %rax, 8)
    je .Las_use
    incq %rax
    jmp .Las_lp
.Las_full:
    movl $-1, %eax
    ret
.Las_use:
    movq %rsi, OFF_AG_LINS(%rdi, %rax, 8)
    movq %rdx, OFF_AG_LCTXS(%rdi, %rax, 8)
    cmpq %rcx, %rax
    jb .Las_r
    leaq 1(%rax), %r8
    movq %r8, OFF_AG_LCNT(%rdi)
.Las_r:
    ret

.globl pm_agent_unsubscribe
.type pm_agent_unsubscribe, @function
.p2align 4
pm_agent_unsubscribe:
    testl %esi, %esi
    js .Lau_r
    movslq %esi, %rax
    cmpq OFF_AG_LCNT(%rdi), %rax
    jae .Lau_r
    movq $0, OFF_AG_LINS(%rdi, %rax, 8)
    movq $0, OFF_AG_LCTXS(%rdi, %rax, 8)
.Lau_r:
    ret

.globl pm_agent_steer
.type pm_agent_steer, @function
.p2align 4
pm_agent_steer:
    leaq 8(%rsp), %rsi
    leaq OFF_AG_SQ(%rdi), %rdi
    movl $8, %edx
    jmp .Ll_msg_vec_push

.globl pm_agent_follow_up
.type pm_agent_follow_up, @function
.p2align 4
pm_agent_follow_up:
    leaq 8(%rsp), %rsi
    leaq OFF_AG_FQ(%rdi), %rdi
    movl $8, %edx
    jmp .Ll_msg_vec_push

.globl pm_agent_clear_queues
.type pm_agent_clear_queues, @function
.p2align 4
pm_agent_clear_queues:
    pushq %rbx
    movq %rdi, %rbx
    movq OFF_AG_SQ(%rbx), %rdi
    movq OFF_AG_SQ_CNT(%rbx), %rsi
    xorl %edx, %edx
    call .Ll_free_msgs
    movq $0, OFF_AG_SQ_CNT(%rbx)
    movq OFF_AG_FQ(%rbx), %rdi
    movq OFF_AG_FQ_CNT(%rbx), %rsi
    xorl %edx, %edx
    call .Ll_free_msgs
    movq $0, OFF_AG_FQ_CNT(%rbx)
    popq %rbx
    ret

.globl pm_agent_abort
.type pm_agent_abort, @function
.p2align 4
pm_agent_abort:
    movb $1, OFF_AG_SIG(%rdi)
    ret

.globl pm_agent_reset
.type pm_agent_reset, @function
.p2align 4
pm_agent_reset:
    cmpb $0, OFF_AG_STREAMING(%rdi)
    je .Lar_ok
    movl $-1, %eax
    ret
.Lar_ok:
    pushq %rbx
    pushq %rbp
    pushq %r12
    subq $176, %rsp
    movq %rdi, %rbx
    xorl %ebp, %ebp
    movq OFF_AG_MSGS(%rbx), %rsi
    movq OFF_AG_MSG_CNT(%rbx), %r12
    testq %r12, %r12
    jz .Lar_nb
    cmpl $0, OFF_MSG_ROLE(%rsi)
    jne .Lar_nb
    movl $1, %ebp
    movq %rsp, %rdi
    call pm_msg_clone@PLT
.Lar_nb:
    movq OFF_AG_MSGS(%rbx), %rdi
    movq %r12, %rsi
    xorl %edx, %edx
    call .Ll_free_msgs
    movq $0, OFF_AG_MSG_CNT(%rbx)
    testl %ebp, %ebp
    jz .Lar_sp
    movq %rbx, %rdi
    movq %rsp, %rsi
    call .Ll_agent_push_msg
.Lar_sp:
    movq OFF_AG_ERRMSG(%rbx), %rdi
    call free@PLT
    movq $0, OFF_AG_ERRMSG(%rbx)
    movq %rbx, %rdi
    call pm_agent_clear_queues@PLT
    xorl %eax, %eax
    addq $176, %rsp
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_opt_lock:
    testq %rdi, %rdi
    jz .Lol_r
    testl %esi, %esi
    jnz .Lol_l
    jmp pthread_mutex_unlock@PLT
.Lol_l:
    jmp pthread_mutex_lock@PLT
.Lol_r:
    ret

.p2align 4
.Ll_guarded_tool_update:
    cmpb $0, OFF_GATE_SETTLED(%rsi)
    jne .Lgtu_r
    pushq %rbx
    pushq %rbp
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq OFF_GATE_LOCK(%rbp), %rdi
    movl $1, %esi
    call .Ll_opt_lock
    cmpb $0, OFF_GATE_SETTLED(%rbp)
    jne .Lgtu_u
    movq OFF_GATE_AGENT(%rbp), %rdi
    movl $8, %esi
    movq OFF_GATE_TC(%rbp), %rdx
    movq %rbx, %rcx
    call .Ll_emit_tool_ev
.Lgtu_u:
    movq OFF_GATE_LOCK(%rbp), %rdi
    xorl %esi, %esi
    call .Ll_opt_lock
    addq $8, %rsp
    popq %rbp
    popq %rbx
.Lgtu_r:
    ret

.p2align 4
.Ll_prepare_one_call:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $296, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movl %edx, %r14d
    movq %rcx, %r12
    movq %r12, %rdi
    movl $SZ_PCALL, %esi
    call pm_zero@PLT
    movq %rbx, OFF_PC_AGENT(%r12)
    movq %rbp, OFF_PC_TC(%r12)
    leaq OFF_PC_ARENA(%r12), %rdi
    movl $65536, %esi
    call pm_arena_init@PLT
    testl %r14d, %r14d
    jz .Lpoc_ab
    movl $AG_FMT_SKIP, %edi
    movq OFF_TC_NAME(%rbp), %r15
    jmp .Lpoc_ff
.Lpoc_ab:
    cmpb $0, OFF_AG_SIG(%rbx)
    je .Lpoc_fn
    movl $TS_OP_ABORTED, %edi
    jmp .Lpoc_sf0
.Lpoc_fn:
    movq %rbx, %rdi
    movq OFF_TC_NAME(%rbp), %rsi
    call .Ll_find_tool
    movq %rax, %r13
    testq %r13, %r13
    jnz .Lpoc_ps
    movq OFF_ACFG_MISS(%rbx), %rax
    testq %rax, %rax
    jz .Lpoc_nfd
    movq OFF_TC_NAME(%rbp), %rdi
    movq OFF_ACFG_HCTX(%rbx), %rsi
    call *%rax
    testq %rax, %rax
    jnz .Lpoc_f0
.Lpoc_nfd:
    movl $AG_FMT_NF, %edi
    movq OFF_TC_NAME(%rbp), %r15
    jmp .Lpoc_ff
.Lpoc_ps:
    movq $0, 256(%rsp)
    leaq OFF_PC_ARENA(%r12), %rdi
    movq OFF_TC_ARGS(%rbp), %rsi
    movq OFF_TC_ARGS_LEN(%rbp), %rdx
    leaq 256(%rsp), %rcx
    call pm_json_parse@PLT
    movq %rax, %r14
    testq %r14, %r14
    jz .Lpoc_bj
    cmpl $5, OFF_JVAL_TYPE(%r14)
    je .Lpoc_pr
.Lpoc_bj:
    movq 256(%rsp), %rax
    testq %rax, %rax
    jnz .Lpoc_f0
    movl $AG_INV_JSON, %edi
    jmp .Lpoc_sf0
.Lpoc_pr:
    movq OFF_TDEF_PREP(%r13), %rax
    testq %rax, %rax
    jz .Lpoc_ri
    leaq OFF_PC_ARENA(%r12), %rdi
    movq %r14, %rsi
    call *%rax
    movq %rax, %r14
.Lpoc_ri:
    xorl %r15d, %r15d
.Lpoc_rl:
    cmpq OFF_TDEF_REQ_CNT(%r13), %r15
    jae .Lpoc_bf
    movq OFF_TDEF_REQ(%r13, %r15, 8), %rsi
    movq %r14, %rdi
    call pm_json_obj_get@PLT
    testq %rax, %rax
    jnz .Lpoc_rn
    movl $AG_FMT_MARG, %edi
    movq OFF_TDEF_REQ(%r13, %r15, 8), %r15
    jmp .Lpoc_ff
.Lpoc_rn:
    incq %r15
    jmp .Lpoc_rl
.Lpoc_bf:
    movq OFF_ACFG_BEFORE(%rbx), %rax
    testq %rax, %rax
    jz .Lpoc_ok
    leaq 264(%rsp), %rdi
    movq %rbp, %rsi
    movq %r14, %rdx
    leaq OFF_AG_SIG(%rbx), %rcx
    movq OFF_ACFG_HCTX(%rbx), %r8
    call *%rax
    movzbl OFF_AG_SIG(%rbx), %eax
    movzbl (264 + OFF_BTR_BLOCK)(%rsp), %ecx
    movl %eax, %edx
    orl %ecx, %edx
    jz .Lpoc_ok
    movzbl (264 + OFF_BTR_TERM)(%rsp), %r15d
    testl %eax, %eax
    jz .Lpoc_br
    movl $TS_OP_ABORTED, %edi
    jmp .Lpoc_sfl
.Lpoc_br:
    movq (264 + OFF_BTR_REASON)(%rsp), %rax
    testq %rax, %rax
    jnz .Lpoc_fl
    movl $AG_BLOCKED, %edi
.Lpoc_sfl:
    call pm_sp@PLT
    jmp .Lpoc_fl
.Lpoc_ok:
    movq %r13, OFF_PC_TOOL(%r12)
    movq %r14, OFF_PC_ARGS(%r12)
    jmp .Lpoc_r
.Lpoc_ff:
    call pm_sp@PLT
    movq %rsp, %rdi
    movl $256, %esi
    movq %rax, %rdx
    movq %r15, %rcx
    xorl %eax, %eax
    call snprintf@PLT
    movq %rsp, %rax
    jmp .Lpoc_f0
.Lpoc_sf0:
    call pm_sp@PLT
.Lpoc_f0:
    xorl %r15d, %r15d
.Lpoc_fl:
    movb $1, OFF_PC_IMM(%r12)
    leaq OFF_PC_RES(%r12), %rdi
    movq %rax, %rsi
    call pm_tool_result_err@PLT
    movb %r15b, (OFF_PC_RES + OFF_TRES_TERM)(%r12)
.Lpoc_r:
    addq $296, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_execute_and_finalize_call:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    subq $48, %rsp
    movq %rdi, %rbx
    movq OFF_PC_AGENT(%rbx), %rbp
    cmpb $0, OFF_AG_SIG(%rbp)
    je .Leaf_run
    movl $TS_OP_ABORTED, %edi
    call pm_sp@PLT
    leaq OFF_PC_RES(%rbx), %rdi
    movq %rax, %rsi
    call pm_tool_result_err@PLT
    jmp .Leaf_em
.Leaf_run:
    movl $1, %edi
    movl $SZ_GATE, %esi
    call calloc@PLT
    movq %rax, %r12
    movq %rbp, OFF_GATE_AGENT(%r12)
    movq OFF_PC_TC(%rbx), %rax
    movq %rax, OFF_GATE_TC(%r12)
    movq OFF_PC_LOCK(%rbx), %rdi
    movq %rdi, OFF_GATE_LOCK(%r12)
    movl $1, %esi
    call .Ll_opt_lock
    movq OFF_AG_GATE_CNT(%rbp), %r13
    leaq 1(%r13), %rsi
    movq %rsi, OFF_AG_GATE_CNT(%rbp)
    shlq $3, %rsi
    movq OFF_AG_GATES(%rbp), %rdi
    call realloc@PLT
    movq %rax, OFF_AG_GATES(%rbp)
    movq %r12, (%rax, %r13, 8)
    movq OFF_PC_LOCK(%rbx), %rdi
    xorl %esi, %esi
    call .Ll_opt_lock
    call pm_cntvct@PLT
    movq %rax, %r13
    movq OFF_PC_TOOL(%rbx), %r10
    movq OFF_TDEF_UDATA(%r10), %r11
    movq %r12, 0(%rsp)
    movq %r11, 8(%rsp)
    movq OFF_TDEF_EXEC(%r10), %rax
    leaq OFF_PC_RES(%rbx), %rdi
    movq OFF_PC_TC(%rbx), %rcx
    movq OFF_TC_ID(%rcx), %rsi
    movq OFF_PC_ARGS(%rbx), %rdx
    movq OFF_ACFG_CWD(%rbp), %rcx
    leaq OFF_AG_SIG(%rbp), %r8
    leaq .Ll_guarded_tool_update(%rip), %r9
    call *%rax
    call pm_cntvct@PLT
    subq %r13, %rax
    movb $1, OFF_GATE_SETTLED(%r12)
    movq %rax, %rdi
    call pm_ticks_to_ms@PLT
    movsd %xmm0, (OFF_PC_RES + OFF_TRES_DUR)(%rbx)
    movb $1, (OFF_PC_RES + OFF_TRES_HAS_DUR)(%rbx)
    movq OFF_ACFG_AFTER(%rbp), %rax
    testq %rax, %rax
    jz .Leaf_em
    leaq 16(%rsp), %rdi
    movq OFF_PC_TC(%rbx), %rsi
    leaq OFF_PC_RES(%rbx), %rdx
    leaq OFF_AG_SIG(%rbp), %rcx
    movq OFF_ACFG_HCTX(%rbp), %r8
    call *%rax
    cmpb $0, (16 + OFF_ATR_OC)(%rsp)
    je .Leaf_ce
    movq (OFF_PC_RES + OFF_TRES_TEXT)(%rbx), %rdi
    call free@PLT
    movq (16 + OFF_ATR_CONTENT)(%rsp), %rdi
    leaq (OFF_PC_RES + OFF_TRES_TEXT)(%rbx), %rsi
    call .Ll_dup_str_len
.Leaf_ce:
    cmpb $0, (16 + OFF_ATR_OE)(%rsp)
    je .Leaf_ct
    movzbl (16 + OFF_ATR_IS_ERR)(%rsp), %eax
    movb %al, (OFF_PC_RES + OFF_TRES_IS_ERR)(%rbx)
.Leaf_ct:
    cmpb $0, (16 + OFF_ATR_OT)(%rsp)
    je .Leaf_cu
    movzbl (16 + OFF_ATR_TERM)(%rsp), %eax
    movb %al, (OFF_PC_RES + OFF_TRES_TERM)(%rbx)
.Leaf_cu:
    cmpb $0, (16 + OFF_ATR_OU)(%rsp)
    je .Leaf_em
    movb $1, (OFF_PC_RES + OFF_TRES_HAS_USAGE)(%rbx)
    movq (16 + OFF_ATR_UTOT)(%rsp), %rax
    movq %rax, (OFF_PC_RES + OFF_TRES_UTOT)(%rbx)
.Leaf_em:
    movq OFF_PC_LOCK(%rbx), %rdi
    movl $1, %esi
    call .Ll_opt_lock
    movq %rbp, %rdi
    movl $9, %esi
    movq OFF_PC_TC(%rbx), %rdx
    leaq OFF_PC_RES(%rbx), %rcx
    call .Ll_emit_tool_ev
    movq OFF_PC_LOCK(%rbx), %rdi
    xorl %esi, %esi
    call .Ll_opt_lock
    xorl %eax, %eax
    addq $48, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_make_tool_result_msg:
    pushq %rbx
    pushq %rbp
    pushq %r12
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq %rdx, %r12
    movq %rbx, %rdi
    movl $SZ_PM_MSG, %esi
    call pm_zero@PLT
    movl $3, OFF_MSG_ROLE(%rbx)
    movq OFF_TC_ID(%rbp), %rdi
    call strdup@PLT
    movq %rax, OFF_MSG_TCID(%rbx)
    movq OFF_TC_NAME(%rbp), %rdi
    call strdup@PLT
    movq %rax, OFF_MSG_TNAME(%rbx)
    movq OFF_TRES_TEXT(%r12), %rdi
    movq OFF_TRES_TEXT_LEN(%r12), %rsi
    movq %rsi, OFF_MSG_TEXT_LEN(%rbx)
    testq %rdi, %rdi
    jnz .Lmtr_ht
    movl $CS_EMPTY, %edi
    call pm_sp@PLT
    movq %rax, %rdi
    xorl %esi, %esi
    movq $0, OFF_MSG_TEXT_LEN(%rbx)
.Lmtr_ht:
    call strndup@PLT
    movq %rax, OFF_MSG_TEXT(%rbx)
    movzbl OFF_TRES_IS_ERR(%r12), %eax
    movb %al, OFF_MSG_IS_ERR(%rbx)
    movq OFF_TRES_DUR(%r12), %rax
    movq %rax, OFF_MSG_DUR(%rbx)
    movzbl OFF_TRES_HAS_DUR(%r12), %eax
    movb %al, OFF_MSG_HAS_DUR(%rbx)
    cmpb $0, OFF_TRES_HAS_USAGE(%r12)
    je .Lmtr_ts
    movq OFF_TRES_UTOT(%r12), %rax
    movq %rax, (OFF_MSG_USAGE + OFF_USG_TOT)(%rbx)
.Lmtr_ts:
    call pm_now_ms@PLT
    movq %rax, OFF_MSG_TS(%rbx)
    movq %rbx, %rax
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_on_stream_delta:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq %rdx, %r12
    movq OFF_DCTX_PARTIAL(%r12), %r13
    movq OFF_MSG_TEXT(%r13), %rdi
    movq OFF_MSG_TEXT_LEN(%r13), %rax
    leaq 1(%rax, %rbp), %rsi
    call realloc@PLT
    testq %rax, %rax
    jz .Losd_dn
    movq %rax, OFF_MSG_TEXT(%r13)
    movq OFF_MSG_TEXT_LEN(%r13), %rcx
    leaq (%rax, %rcx), %rdi
    movq %rbx, %rsi
    movq %rbp, %rdx
    call memcpy@PLT
    movq OFF_MSG_TEXT(%r13), %rax
    movq OFF_MSG_TEXT_LEN(%r13), %rcx
    addq %rbp, %rcx
    movq %rcx, OFF_MSG_TEXT_LEN(%r13)
    movb $0, (%rax, %rcx)
    movq OFF_DCTX_AGENT(%r12), %rdi
    movl $5, %esi
    movq %r13, %rdx
    movq %rbx, %rcx
    call .Ll_emit_msg_ev
.Losd_dn:
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_run_loop_core:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $520, %rsp
    movq %rdi, %rbx
    movl %esi, %r12d
    movq %rdx, %r13
    movq %rcx, %r14
    movb $1, OFF_AG_STREAMING(%rbx)
    movb $0, OFF_AG_SIG(%rbx)
    movq OFF_AG_ERRMSG(%rbx), %rdi
    call free@PLT
    movq $0, OFF_AG_ERRMSG(%rbx)
    movq %rbx, %rdi
    xorl %esi, %esi
    xorl %edx, %edx
    call .Ll_emit_simple
    movq %rbx, %rdi
    movl $2, %esi
    xorl %edx, %edx
    call .Ll_emit_simple
    movq %rbx, %rdi
    call .Ll_declare_tool_changes_if_needed
    testl %r12d, %r12d
    jz .Lrlc_id
.Lrlc_il:
    testq %r14, %r14
    jz .Lrlc_id
    leaq 256(%rsp), %rdi
    movq %r13, %rsi
    call pm_msg_clone@PLT
    movq %rbx, %rdi
    leaq 256(%rsp), %rsi
    call .Ll_push_and_emit_msg
    addq $SZ_PM_MSG, %r13
    decq %r14
    jmp .Lrlc_il
.Lrlc_id:
    movq %rbx, %rdi
    xorl %esi, %esi
    leaq 8(%rsp), %rdx
    call .Ll_drain_q
    movq %rax, 488(%rsp)
    movl $1, 452(%rsp)
    movl $0, 480(%rsp)
.Lrlc_out:
    movl $1, 484(%rsp)
.Lrlc_in:
    cmpl $0, 484(%rsp)
    jne .Lrlc_ib
    cmpq $0, 488(%rsp)
    je .Lrlc_ind
.Lrlc_ib:
    cmpl $0, 452(%rsp)
    jne .Lrlc_nf
    movq %rbx, %rdi
    movl $2, %esi
    xorl %edx, %edx
    call .Ll_emit_simple
.Lrlc_nf:
    movl $0, 452(%rsp)
    movq %rbx, %rdi
    call .Ll_declare_tool_changes_if_needed
    movq 8(%rsp), %r12
    movq 488(%rsp), %r13
.Lrlc_pl:
    testq %r13, %r13
    jz .Lrlc_pd
    movq %rbx, %rdi
    movq %r12, %rsi
    call .Ll_push_and_emit_msg
    addq $SZ_PM_MSG, %r12
    decq %r13
    jmp .Lrlc_pl
.Lrlc_pd:
    movq 8(%rsp), %rdi
    call free@PLT
    movq $0, 8(%rsp)
    movq $0, 488(%rsp)
    movq $0, 456(%rsp)
    movq OFF_AG_MSGS(%rbx), %rax
    movq OFF_AG_MSG_CNT(%rbx), %rcx
    movq %rax, 464(%rsp)
    movq %rcx, 472(%rsp)
    movq OFF_ACFG_XFORM(%rbx), %rdx
    orq OFF_ACFG_FILTER(%rbx), %rdx
    jnz .Lrlc_nc
.Lrlc_cs:
    testq %rcx, %rcx
    jz .Lrlc_ds
    cmpl $4, OFF_MSG_ROLE(%rax)
    je .Lrlc_nc
    addq $SZ_PM_MSG, %rax
    decq %rcx
    jmp .Lrlc_cs
.Lrlc_nc:
    movq OFF_AG_MSG_CNT(%rbx), %r13
    movl $1, %eax
    testq %r13, %r13
    movq %r13, %rdi
    cmovzq %rax, %rdi
    movl $SZ_PM_MSG, %esi
    call calloc@PLT
    movq %rax, %r12
    movq %rax, 456(%rsp)
    movq %r12, %r14
    movq OFF_AG_MSGS(%rbx), %r15
    movq %r13, %rbp
.Lrlc_cl:
    testq %rbp, %rbp
    jz .Lrlc_xf
    movq %r14, %rdi
    movq %r15, %rsi
    call pm_msg_clone@PLT
    addq $SZ_PM_MSG, %r14
    addq $SZ_PM_MSG, %r15
    decq %rbp
    jmp .Lrlc_cl
.Lrlc_xf:
    movq OFF_ACFG_XFORM(%rbx), %rax
    testq %rax, %rax
    jz .Lrlc_fi
    movq %r12, %rdi
    movq %r13, %rsi
    leaq OFF_AG_SIG(%rbx), %rdx
    movq OFF_ACFG_HCTX(%rbx), %rcx
    call *%rax
    movq %rax, %r14
    cmpq %r13, %r14
    jae .Lrlc_xfd
    imulq $SZ_PM_MSG, %r14, %rdi
    addq %r12, %rdi
    movq %r13, %rsi
    subq %r14, %rsi
    xorl %edx, %edx
    call .Ll_free_msgs
.Lrlc_xfd:
    movq %r14, %r13
.Lrlc_fi:
    xorl %r14d, %r14d
    xorl %r15d, %r15d
.Lrlc_fl:
    cmpq %r13, %r15
    jae .Lrlc_fd
    imulq $SZ_PM_MSG, %r15, %rdi
    addq %r12, %rdi
    movq OFF_ACFG_FILTER(%rbx), %rax
    testq %rax, %rax
    jz .Lrlc_fdef
    movq OFF_ACFG_HCTX(%rbx), %rsi
    call *%rax
    jmp .Lrlc_fck
.Lrlc_fdef:
    cmpl $4, OFF_MSG_ROLE(%rdi)
    setne %al
.Lrlc_fck:
    testb %al, %al
    jz .Lrlc_fdr
    cmpq %r15, %r14
    je .Lrlc_fki
    imulq $SZ_PM_MSG, %r14, %rdi
    addq %r12, %rdi
    imulq $SZ_PM_MSG, %r15, %rsi
    addq %r12, %rsi
    movl $SZ_PM_MSG, %edx
    call memcpy@PLT
.Lrlc_fki:
    incq %r14
    jmp .Lrlc_fnx
.Lrlc_fdr:
    imulq $SZ_PM_MSG, %r15, %rdi
    addq %r12, %rdi
    call pm_msg_free@PLT
.Lrlc_fnx:
    incq %r15
    jmp .Lrlc_fl
.Lrlc_fd:
    movq %r12, 464(%rsp)
    movq %r14, 472(%rsp)
.Lrlc_ds:
    movl $CS_EMPTY, %edi
    call pm_sp@PLT
    leaq 88(%rsp), %rdi
    movq %rax, %rsi
    xorl %edx, %edx
    call pm_msg_assistant@PLT
    movq %rbx, %rdi
    movl $4, %esi
    leaq 88(%rsp), %rdx
    call .Ll_emit_simple
    movq %rbx, 24(%rsp)
    leaq 88(%rsp), %rax
    movq %rax, 32(%rsp)
    movq OFF_ACFG_STREAM(%rbx), %rax
    testq %rax, %rax
    jz .Lrlc_mk
    movq OFF_ACFG_SCTX(%rbx), %r10
    movq %r10, 0(%rsp)
    leaq 256(%rsp), %rdi
    movq 464(%rsp), %rsi
    movq 472(%rsp), %rdx
    leaq OFF_AG_SIG(%rbx), %rcx
    leaq .Ll_on_stream_delta(%rip), %r8
    leaq 24(%rsp), %r9
    call *%rax
    jmp .Lrlc_as
.Lrlc_mk:
    movl $AG_MOCK, %edi
    call pm_sp@PLT
    leaq 256(%rsp), %rdi
    movq %rax, %rsi
    xorl %edx, %edx
    call pm_msg_assistant@PLT
.Lrlc_as:
    movq 456(%rsp), %rdi
    testq %rdi, %rdi
    jz .Lrlc_fp
    movq 472(%rsp), %rsi
    movl $1, %edx
    call .Ll_free_msgs
.Lrlc_fp:
    leaq 88(%rsp), %rdi
    call pm_msg_free@PLT
    movq %rbx, %rdi
    leaq 256(%rsp), %rsi
    call .Ll_agent_push_msg
    movq %rax, %r12
    movq OFF_AG_MSG_CNT(%rbx), %rax
    decq %rax
    movq %rax, 16(%rsp)
    movq %rbx, %rdi
    movl $6, %esi
    movq %r12, %rdx
    call .Ll_emit_simple
    movl OFF_MSG_STOP(%r12), %eax
    cmpl $3, %eax
    je .Lrlc_se
    cmpl $4, %eax
    jne .Lrlc_ct
.Lrlc_se:
    cmpq $0, OFF_MSG_ERRMSG(%r12)
    je .Lrlc_eft
    movq OFF_AG_ERRMSG(%rbx), %rdi
    call free@PLT
    movq OFF_MSG_ERRMSG(%r12), %rdi
    call strdup@PLT
    movq %rax, OFF_AG_ERRMSG(%rbx)
.Lrlc_eft:
    movq OFF_ACFG_FINISH(%rbx), %rax
    testq %rax, %rax
    jz .Lrlc_ete
    movq %r12, %rdi
    xorl %esi, %esi
    leaq OFF_AG_SIG(%rbx), %rdx
    movq OFF_ACFG_HCTX(%rbx), %rcx
    call *%rax
.Lrlc_ete:
    movq %rbx, %rdi
    movl $3, %esi
    movq %r12, %rdx
    call .Ll_emit_simple
    jmp .Lrlc_dn
.Lrlc_ct:
    movq OFF_MSG_TCS(%r12), %r15
    movq OFF_MSG_TC_CNT(%r12), %r14
    movq %r14, 424(%rsp)
    movl $0, 484(%rsp)
    testq %r14, %r14
    jz .Lrlc_te
    xorl %ebp, %ebp
    cmpl $2, OFF_MSG_STOP(%r12)
    sete %bpl
    movl %ebp, 440(%rsp)
    cmpl $1, OFF_ACFG_TEXEC(%rbx)
    sete %al
    movzbl %al, %eax
    orl %eax, %ebp
    cmpq $1, %r14
    sete %al
    movzbl %al, %eax
    orl %eax, %ebp
    testl %ebp, %ebp
    jnz .Lrlc_sd
    movq %r15, %r12
    movq %r14, %r13
.Lrlc_ss:
    testq %r13, %r13
    jz .Lrlc_sd
    movq %rbx, %rdi
    movq OFF_TC_NAME(%r12), %rsi
    call .Ll_find_tool
    testq %rax, %rax
    jz .Lrlc_sn
    cmpl $1, OFF_TDEF_MODE(%rax)
    jne .Lrlc_sn
    movl $1, %ebp
    jmp .Lrlc_sd
.Lrlc_sn:
    addq $SZ_PM_TOOL_CALL, %r12
    decq %r13
    jmp .Lrlc_ss
.Lrlc_sd:
    movl %ebp, 444(%rsp)
    movq %r14, %rdi
    movl $SZ_PCALL, %esi
    call calloc@PLT
    movq %rax, 432(%rsp)
    testl %ebp, %ebp
    jnz .Lrlc_nmi
    leaq 40(%rsp), %rdi
    xorl %esi, %esi
    call pthread_mutex_init@PLT
.Lrlc_nmi:
    movl 440(%rsp), %eax
    xorl $1, %eax
    movl %eax, 448(%rsp)
    movq 432(%rsp), %r12
    movq %r14, %r13
.Lrlc_prl:
    movq %rbx, %rdi
    movl $7, %esi
    movq %r15, %rdx
    xorl %ecx, %ecx
    call .Ll_emit_tool_ev
    movq %rbx, %rdi
    movq %r15, %rsi
    movl 440(%rsp), %edx
    movq %r12, %rcx
    call .Ll_prepare_one_call
    cmpl $0, 444(%rsp)
    jne .Lrlc_pim
    leaq 40(%rsp), %rax
    movq %rax, OFF_PC_LOCK(%r12)
.Lrlc_pim:
    cmpb $0, OFF_PC_IMM(%r12)
    je .Lrlc_psq
    movq %rbx, %rdi
    movl $9, %esi
    movq %r15, %rdx
    leaq OFF_PC_RES(%r12), %rcx
    call .Ll_emit_tool_ev
    jmp .Lrlc_pnx
.Lrlc_psq:
    cmpl $0, 444(%rsp)
    je .Lrlc_pnx
    movq %r12, %rdi
    call .Ll_execute_and_finalize_call
.Lrlc_pnx:
    addq $SZ_PCALL, %r12
    addq $SZ_PM_TOOL_CALL, %r15
    decq %r13
    jnz .Lrlc_prl
    cmpl $0, 444(%rsp)
    jne .Lrlc_col
    movq 432(%rsp), %r12
    movq %r14, %r13
.Lrlc_spl:
    cmpb $0, OFF_PC_IMM(%r12)
    jne .Lrlc_spn
    leaq OFF_PC_THREAD(%r12), %rdi
    xorl %esi, %esi
    leaq .Ll_execute_and_finalize_call(%rip), %rdx
    movq %r12, %rcx
    call pthread_create@PLT
    testl %eax, %eax
    jnz .Lrlc_sfb
    movb $1, OFF_PC_SPAWN(%r12)
    jmp .Lrlc_spn
.Lrlc_sfb:
    movq %r12, %rdi
    call .Ll_execute_and_finalize_call
.Lrlc_spn:
    addq $SZ_PCALL, %r12
    decq %r13
    jnz .Lrlc_spl
    movq 432(%rsp), %r12
    movq %r14, %r13
.Lrlc_jnl:
    cmpb $0, OFF_PC_SPAWN(%r12)
    je .Lrlc_jnn
    movq OFF_PC_THREAD(%r12), %rdi
    xorl %esi, %esi
    call pthread_join@PLT
.Lrlc_jnn:
    addq $SZ_PCALL, %r12
    decq %r13
    jnz .Lrlc_jnl
    leaq 40(%rsp), %rdi
    call pthread_mutex_destroy@PLT
.Lrlc_col:
    movq 432(%rsp), %r12
    movq %r14, %r13
.Lrlc_cll:
    cmpb $0, (OFF_PC_RES + OFF_TRES_TERM)(%r12)
    jne .Lrlc_kat
    movl $0, 448(%rsp)
.Lrlc_kat:
    leaq 256(%rsp), %rdi
    movq OFF_PC_TC(%r12), %rsi
    leaq OFF_PC_RES(%r12), %rdx
    call .Ll_make_tool_result_msg
    movq %rbx, %rdi
    leaq 256(%rsp), %rsi
    call .Ll_push_and_emit_msg
    leaq OFF_PC_RES(%r12), %rdi
    call pm_tool_result_free@PLT
    leaq OFF_PC_ARENA(%r12), %rdi
    call pm_arena_destroy@PLT
    addq $SZ_PCALL, %r12
    decq %r13
    jnz .Lrlc_cll
    movl 448(%rsp), %eax
    xorl $1, %eax
    movl %eax, 484(%rsp)
    movq 432(%rsp), %rdi
    call free@PLT
.Lrlc_te:
    movq 16(%rsp), %rax
    imulq $SZ_PM_MSG, %rax, %rax
    addq OFF_AG_MSGS(%rbx), %rax
    movq %rax, %r12
    xorl %ebp, %ebp
    movq OFF_ACFG_FINISH(%rbx), %rax
    testq %rax, %rax
    jz .Lrlc_emte
    movq %r12, %rdi
    movq 424(%rsp), %rsi
    leaq OFF_AG_SIG(%rbx), %rdx
    movq OFF_ACFG_HCTX(%rbx), %rcx
    call *%rax
    movl %eax, %ebp
.Lrlc_emte:
    movq %rbx, %rdi
    movl $3, %esi
    movq %r12, %rdx
    call .Ll_emit_simple
    cmpl $2, %ebp
    je .Lrlc_dn
    xorl %eax, %eax
    cmpl $1, %ebp
    sete %al
    movl %eax, 480(%rsp)
    movq %rbx, %rdi
    xorl %esi, %esi
    leaq 8(%rsp), %rdx
    call .Ll_drain_q
    movq %rax, 488(%rsp)
    cmpl $0, 484(%rsp)
    jne .Lrlc_cc
    testq %rax, %rax
    jz .Lrlc_in
.Lrlc_cc:
    movl $0, 480(%rsp)
    jmp .Lrlc_in
.Lrlc_ind:
    movq %rbx, %rdi
    movl $1, %esi
    leaq 8(%rsp), %rdx
    call .Ll_drain_q
    movq %rax, 488(%rsp)
    testq %rax, %rax
    jnz .Lrlc_co
    cmpl $0, 480(%rsp)
    je .Lrlc_dn
.Lrlc_co:
    movl $0, 480(%rsp)
    jmp .Lrlc_out
.Lrlc_dn:
    movq %rbx, %rdi
    movl $1, %esi
    xorl %edx, %edx
    call .Ll_emit_simple
    movb $0, OFF_AG_STREAMING(%rbx)
    xorl %eax, %eax
    addq $520, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.globl pm_agent_prompt_messages
.type pm_agent_prompt_messages, @function
.p2align 4
pm_agent_prompt_messages:
    cmpb $0, OFF_AG_STREAMING(%rdi)
    je .Lapm_run
    movl $-1, %eax
    ret
.Lapm_run:
    movq %rdx, %rcx
    movq %rsi, %rdx
    movl $1, %esi
    jmp .Ll_run_loop_core

.globl pm_agent_prompt_text
.type pm_agent_prompt_text, @function
.p2align 4
pm_agent_prompt_text:
    pushq %rbx
    pushq %rbp
    subq $184, %rsp
    movq %rdi, %rbx
    movq %rsp, %rdi
    call pm_msg_user@PLT
    movq %rbx, %rdi
    movq %rsp, %rsi
    movl $1, %edx
    call pm_agent_prompt_messages@PLT
    movl %eax, %ebp
    movq %rsp, %rdi
    call pm_msg_free@PLT
    movl %ebp, %eax
    addq $184, %rsp
    popq %rbp
    popq %rbx
    ret

.globl pm_agent_continue
.type pm_agent_continue, @function
.p2align 4
pm_agent_continue:
    cmpb $0, OFF_AG_STREAMING(%rdi)
    je .Lac_nb
    movl $-1, %eax
    ret
.Lac_nb:
    movq OFF_AG_MSGS(%rdi), %rax
    movq OFF_AG_MSG_CNT(%rdi), %rcx
    testq %rcx, %rcx
    jnz .Lac_hm
    movl $-2, %eax
    ret
.Lac_hm:
    decq %rcx
    imulq $SZ_PM_MSG, %rcx, %rcx
    cmpl $2, OFF_MSG_ROLE(%rax, %rcx)
    je .Lac_aa
    xorl %esi, %esi
    xorl %edx, %edx
    xorl %ecx, %ecx
    jmp .Ll_run_loop_core
.Lac_aa:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    subq $24, %rsp
    movq %rdi, %rbx
    xorl %esi, %esi
    movq %rsp, %rdx
    call .Ll_drain_q
    testq %rax, %rax
    jnz .Lac_gq
    movq %rbx, %rdi
    movl $1, %esi
    movq %rsp, %rdx
    call .Ll_drain_q
    testq %rax, %rax
    jnz .Lac_gq
    movl $-3, %eax
    jmp .Lac_r
.Lac_gq:
    movq %rax, %r12
    movq (%rsp), %r13
    movq %rbx, %rdi
    movl $1, %esi
    movq %r13, %rdx
    movq %r12, %rcx
    call .Ll_run_loop_core
    movl %eax, %ebp
    movq %r13, %rdi
    movq %r12, %rsi
    movl $1, %edx
    call .Ll_free_msgs
    movl %ebp, %eax
.Lac_r:
    addq $24, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.section .note.GNU-stack,"",@progbits

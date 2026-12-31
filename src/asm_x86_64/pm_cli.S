.include "pm_asm_abi_linux_x86_64.inc"
.include "pm_common_defs.inc"

.section .text

.p2align 4
.Llive_sub_stream:
    subq $24, %rsp
    movq .Lg_sub_pcfg(%rip), %rax
    movq %rax, (%rsp)
    call pm_provider_stream@PLT
    addq $24, %rsp
    ret

.p2align 4
.Ljson_event_printer:
    movl OFF_EV_TYPE(%rdi), %eax
    cmpl $10, %eax
    jae .Ljep_ret0
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $104, %rsp
    movq %rdi, %rbx
    movl %eax, %ebp
    call pm_str_base@PLT
    movq %rax, %r15
    leaq CLI_EVNAMES(%r15), %rcx
    testl %ebp, %ebp
    jz .Ljep_ev0
.Ljep_sk:
    movzbl (%rcx), %eax
    incq %rcx
    testl %eax, %eax
    jnz .Ljep_sk
    decl %ebp
    jnz .Ljep_sk
.Ljep_ev0:
    movq $-1, %rax
    movq %rcx, 32(%rsp)
    movq %rax, 40(%rsp)
    movq OFF_EV_TCID(%rbx), %rcx
    movq %rcx, 48(%rsp)
    movq %rax, 56(%rsp)
    movq OFF_EV_TNAME(%rbx), %rcx
    movq %rcx, 64(%rsp)
    movq %rax, 72(%rsp)
    movq OFF_EV_MSG(%rbx), %rcx
    xorl %edx, %edx
    testq %rcx, %rcx
    jz .Ljep_nm
    movq OFF_MSG_TEXT(%rcx), %rax
    movq OFF_MSG_TEXT_LEN(%rcx), %rdx
    movq %rax, %rcx
.Ljep_nm:
    movq %rcx, 80(%rsp)
    movq %rdx, 88(%rsp)
    movq %rsp, %rdi
    movl $256, %esi
    call pm_buf_init@PLT
    leaq CLI_EVKEYS(%r15), %r12
    leaq 32(%rsp), %r13
.Ljep_fl:
    movq 0(%r13), %rbx
    movq 8(%r13), %r14
    addq $16, %r13
    testq %rbx, %rbx
    jz .Ljep_fnx
    movq %rsp, %rdi
    movq %r12, %rsi
    call pm_buf_append_cstr@PLT
    testq %r14, %r14
    jns .Ljep_fj
    movq %rbx, %rdi
    call strlen@PLT
    movq %rax, %r14
.Ljep_fj:
    movq %rsp, %rdi
    movq %rbx, %rsi
    movq %r14, %rdx
    call pm_buf_append_json_str@PLT
.Ljep_fnx:
    movzbl (%r12), %eax
    incq %r12
    testl %eax, %eax
    jnz .Ljep_fnx
    cmpb $0x7d, (%r12)
    jne .Ljep_fl
    movq %rsp, %rdi
    movq %r12, %rsi
    call pm_buf_append_cstr@PLT
    movl $1, %edi
    movq OFF_BUF_DATA(%rsp), %rsi
    movq OFF_BUF_LEN(%rsp), %rdx
    call pm_write_all@PLT
    movq %rsp, %rdi
    call pm_buf_free@PLT
    addq $104, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
.Ljep_ret0:
    ret

.p2align 4
.Lon_rpc_line:
    testq %rsi, %rsi
    jz .Lorl_ret0
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $24, %rsp
    movq %rdi, %r12
    movq %rsi, %r13
    movq %rdx, %rbx
    call pm_str_base@PLT
    movq %rax, %r15
    movq 8(%rbx), %rdi
    call pm_arena_reset@PLT
    movq 8(%rbx), %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    xorl %ecx, %ecx
    call pm_json_parse@PLT
    movq %rax, %rbp
    testq %rbp, %rbp
    jz .Lorl_inv
    cmpl $5, OFF_JVAL_TYPE(%rbp)
    jne .Lorl_inv
    movq %rbp, %rdi
    movl $CLI_TYPE, %esi
    movq %rsp, %rdx
    call pm_jgs@PLT
    testb $1, %al
    jz .Lorl_inv
    movq 0(%rsp), %rdi
    movq 8(%rsp), %rsi
    movl $CLI_RPC, %edx
    call pm_str_table_match@PLT
    testl %eax, %eax
    js .Lorl_unk
    movl %eax, %ecx
    leaq CLI_RPC(%r15), %r14
    testl %ecx, %ecx
    jz .Lorl_cmd_ok
.Lorl_cmd_sk:
    movzbl (%r14), %edx
    incq %r14
    testl %edx, %edx
    jnz .Lorl_cmd_sk
    decl %ecx
    jnz .Lorl_cmd_sk
.Lorl_cmd_ok:
    testl %eax, %eax
    jz .Lorl_pr
    cmpl $1, %eax
    je .Lorl_gs
    movq 0(%rbx), %rdi
    call pm_agent_abort@PLT
    jmp .Lorl_ok
.Lorl_pr:
    movq 16(%rbx), %r12
    cmpq $0, OFF_STCTX_POOL(%r12)
    jnz .Lorl_pr_go
    xorl %edi, %edi
    call pm_subagent_pool_create@PLT
    movq %rax, OFF_STCTX_POOL(%r12)
.Lorl_pr_go:
    movq $0, 0(%rsp)
    movq $0, 8(%rsp)
    movq %rbp, %rdi
    movl $CLI_MESSAGE, %esi
    movq %rsp, %rdx
    call pm_jgs@PLT
    movq 0(%rsp), %rdi
    leaq CS_EMPTY(%r15), %rax
    testq %rdi, %rdi
    cmovzq %rax, %rdi
    movq 8(%rsp), %rsi
    call strndup@PLT
    movq %rax, %r12
    movq 0(%rbx), %rdi
    movq %r12, %rsi
    call pm_agent_prompt_text@PLT
    movq %r12, %rdi
    call free@PLT
.Lorl_ok:
    movl $1, %edi
    leaq CLI_RPCOK(%r15), %rsi
    movq %r14, %rdx
    xorl %eax, %eax
    call dprintf@PLT
    jmp .Lorl_done
.Lorl_gs:
    movq 0(%rbx), %rax
    movq OFF_AG_MSG_CNT(%rax), %rdx
    movzbl OFF_AG_STREAMING(%rax), %ecx
    leaq CLI_FALSE(%r15), %rsi
    leaq CLI_TRUE(%r15), %rax
    testl %ecx, %ecx
    cmovnzq %rax, %rsi
    movq %rsi, %rcx
    movl $1, %edi
    leaq CLI_GSFULL(%r15), %rsi
    xorl %eax, %eax
    call dprintf@PLT
    jmp .Lorl_done
.Lorl_inv:
    leaq CLI_ERRINV(%r15), %rsi
    jmp .Lorl_emit
.Lorl_unk:
    leaq CLI_ERRUNK(%r15), %rsi
.Lorl_emit:
    movl $1, %edi
    xorl %eax, %eax
    call dprintf@PLT
.Lorl_done:
    addq $24, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
.Lorl_ret0:
    ret

.globl pm_default_mock_stream
.type pm_default_mock_stream, @function
.p2align 4
pm_default_mock_stream:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    subq $272, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq %rdx, %r12
    movq %r8, %r13
    movq %r9, %r14
    call pm_str_ensure@PLT
    movl $CLI_MOCK_FMT, %edi
    call pm_sp@PLT
    movq %rax, %rdx
    leaq 8(%rdx), %r8
    testq %r12, %r12
    jz .Ldms_fmt
    decq %r12
    imulq $SZ_PM_MSG, %r12, %rax
    movq OFF_MSG_TEXT(%rbp, %rax), %rcx
    testq %rcx, %rcx
    cmovnzq %rcx, %r8
.Ldms_fmt:
    movq %rsp, %rdi
    movl $260, %esi
    movl $220, %ecx
    xorl %eax, %eax
    call snprintf@PLT
    testq %r13, %r13
    jz .Ldms_msg
    movl %eax, %esi
    movq %rsp, %rdi
    movq %r14, %rdx
    call *%r13
.Ldms_msg:
    movq %rbx, %rdi
    movq %rsp, %rsi
    xorl %edx, %edx
    call pm_msg_assistant@PLT
    movq %rbx, %rax
    addq $272, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.globl pm_run_cli
.type pm_run_cli, @function
.p2align 4
pm_run_cli:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $12328, %rsp
    .equ CLI_SKILL_PATH, 12288
    .equ CLI_SKILL_TEXT, 12296
    movslq %edi, %rax
    leaq (%rsi, %rax, 8), %r13
    leaq 8(%rsi), %r14
    movq $0, CLI_SKILL_PATH(%rsp)
    movq $0, CLI_SKILL_TEXT(%rsp)
    call pm_str_ensure@PLT
    call pm_str_base@PLT
    movq %rax, %r15
    leaq 32(%rsp), %rbx
    movq %rbx, %rdi
    xorl %esi, %esi
    movl $304, %edx
    call memset@PLT
.Lcli_argl:
    cmpq %r13, %r14
    jae .Lcli_ad
    movq (%r14), %rbp
    addq $8, %r14
    movq %rbp, %rdi
    movl $CLI_FLAGS, %esi
    call pm_cstr_table_match@PLT
    testl %eax, %eax
    js .Lcli_pos
    movl %eax, %eax
    movzbl CLI_FOPS(%r15, %rax), %ecx
    movl %ecx, %r12d
    andl $0x1f, %r12d
    shll $2, %r12d
    shrl $5, %ecx
    testl %ecx, %ecx
    jnz .Lcli_f1
    cmpl $8, %r12d
    jne .Lcli_vh
    call pm_catalog_global@PLT
    movq %rax, %rdi
    movl $1, %esi
    call pm_catalog_print_models@PLT
    jmp .Lcli_ret_rc
.Lcli_vh:
    movl $CLI_VER, %eax
    movl $CLI_HELP, %edx
    testl %r12d, %r12d
    cmovnzq %rdx, %rax
    movl $1, %edi
    leaq (%r15, %rax), %rsi
    xorl %eax, %eax
    call dprintf@PLT
    jmp .Lcli_ret_rc
.Lcli_f1:
    cmpl $1, %ecx
    jne .Lcli_fval
    movl $1, (%rbx, %r12)
    jmp .Lcli_argl
.Lcli_fval:
    cmpq %r13, %r14
    jae .Lcli_argl
    movq (%r14), %rax
    addq $8, %r14
    cmpl $3, %ecx
    jb .Lcli_fstr
    ja .Lcli_fenum
    movq %rax, %rdi
    call atol@PLT
.Lcli_fstr:
    movq %rax, (%rbx, %r12)
    cmpl $OFF_PCFG_KEYENV, %r12d
    jne .Lcli_argl
    orb $PM_AFLAG_CLI_ENV_V, OFF_PCFG_AFLAGS(%rbx)
    jmp .Lcli_argl
.Lcli_fenum:
    movq %rax, %rdi
    movl $CLI_MODE, %esi
    call pm_cstr_table_match@PLT
    movslq %eax, %rax
    jmp .Lcli_fstr
.Lcli_pos:
    movq %rbp, %rdi
    movl $CLI_SKILL_FLAG, %esi
    call pm_scmp@PLT
    testl %eax, %eax
    jnz .Lcli_plain
    cmpq $0, CLI_SKILL_PATH(%rsp)
    jnz .Lcli_skill_error
    cmpq %r13, %r14
    jae .Lcli_skill_error
    movq (%r14), %rax
    addq $8, %r14
    cmpb $45, (%rax)
    je .Lcli_skill_error
    movq %rax, CLI_SKILL_PATH(%rsp)
    jmp .Lcli_argl
.Lcli_plain:
    cmpb $0x2d, (%rbp)
    je .Lcli_argl
    movq %rbp, 96(%rbx)
    jmp .Lcli_argl
.Lcli_skill_error:
    movl $2, %edi
    leaq CLI_SKILL_ERR(%r15), %rsi
    xorl %eax, %eax
    call dprintf@PLT
    movl $2, %eax
    jmp .Lcli_ret
.Lcli_ad:
    movq CLI_SKILL_PATH(%rsp), %rdi
    testq %rdi, %rdi
    jz .Lcli_catalog
    cmpl $0, 112(%rbx)
    jnz .Lcli_skill_error
    cmpl $2, 80(%rbx)
    je .Lcli_skill_error
    movq 96(%rbx), %rsi
    call pm_skill_prompt@PLT
    testq %rax, %rax
    jz .Lcli_skill_error
    movq %rax, CLI_SKILL_TEXT(%rsp)
    movq %rax, 96(%rbx)
.Lcli_catalog:
    cmpl $0, 124(%rbx)
    jnz .Lcli_nocat
    movq OFF_PCFG_PNAME(%rbx), %rax
    orq OFF_PCFG_MODEL(%rbx), %rax
    jz .Lcli_nocat
    call pm_catalog_global@PLT
    movq %rax, %rdi
    movq %rbx, %rsi
    call pm_catalog_apply_cfg@PLT
.Lcli_nocat:
    leaq 416(%rsp), %rbp
    movq %rbp, %rdi
    movl $512, %esi
    call getcwd@PLT
    testq %rax, %rax
    jnz .Lcli_cwdo
    movw $0x2e, (%rbp)
.Lcli_cwdo:
    movq pm_default_mock_stream@GOTPCREL(%rip), %r12
    movl 124(%rbx), %eax
    movq 104(%rbx), %r13
    testq %r13, %r13
    jz .Lcli_chk_tui
    xorl %edi, %edi
    call pm_subagent_pool_create@PLT
    movq %rax, %r14
    movq 96(%rbx), %rcx
    leaq CLI_TASK(%r15), %rdx
    testq %rcx, %rcx
    cmovzq %rdx, %rcx
    movq %rcx, 0(%rsp)
    cmpl $0, 124(%rbx)
    jnz .Lcli_sub_go
    movq 0(%rbx), %rax
    orq 8(%rbx), %rax
    orq 16(%rbx), %rax
    orq 24(%rbx), %rax
    orq OFF_PCFG_PNAME(%rbx), %rax
    jnz .Lcli_sub_live
    leaq CLI_ENVS(%r15), %rcx
    movq %rcx, 8(%rsp)
.Lcli_envl:
    movq 8(%rsp), %rdi
    cmpb $0, (%rdi)
    jz .Lcli_sub_go
    call getenv@PLT
    testq %rax, %rax
    jz .Lcli_envsk
    cmpb $0, (%rax)
    jnz .Lcli_sub_live
.Lcli_envsk:
    movq 8(%rsp), %rax
.Lcli_envsk_l:
    movzbl (%rax), %edx
    incq %rax
    testl %edx, %edx
    jnz .Lcli_envsk_l
    movq %rax, 8(%rsp)
    jmp .Lcli_envl
.Lcli_sub_live:
    movq %rbx, .Lg_sub_pcfg(%rip)
    leaq .Llive_sub_stream(%rip), %r12
.Lcli_sub_go:
    movq $0, 16(%rsp)
    movq %r14, %rdi
    movq %rbp, %rsi
    movq 0(%rsp), %rdx
    movq %r13, %rcx
    movq %r12, %r8
    leaq 16(%rsp), %r9
    call pm_subagent_run_demo@PLT
    movl $1, %edi
    leaq CLI_SUBFMT(%r15), %rsi
    movl %r13d, %edx
    movq %rax, %rcx
    movsd 16(%rsp), %xmm0
    movl $1, %eax
    call dprintf@PLT
    movq %r14, %rdi
    jmp .Lcli_des_pool
.Lcli_chk_tui:
    movq pm_provider_stream@GOTPCREL(%rip), %r13
    movq %rbx, %r14
    cmpl $0, 124(%rbx)
    jz .Lcli_str_ok
    movq %r12, %r13
    xorl %r14d, %r14d
.Lcli_str_ok:
    movl 80(%rbx), %r12d
    cmpl $0, 112(%rbx)
    jnz .Lcli_go_tui
    movl 116(%rbx), %eax
    orq 96(%rbx), %rax
    jnz .Lcli_mk_ag
    cmpl $2, %r12d
    je .Lcli_mk_ag
    xorl %edi, %edi
    call isatty@PLT
    testl %eax, %eax
    jz .Lcli_mk_ag
.Lcli_go_tui:
    movq %rbp, %rdi
    xorl %esi, %esi
    movq %r13, %rdx
    movq %r14, %rcx
    xorl %r8d, %r8d
    call pm_tui_run_interactive_cfg@PLT
    jmp .Lcli_ret
.Lcli_mk_ag:
    leaq 3072(%rsp), %rax
    movq %rax, 12304(%rsp)
    leaq 168(%rbx), %rcx
    movq OFF_PCFG_SYS(%rbx), %rdx
    movq OFF_PCFG_MODEL(%rbx), %rsi
    movq %rdx, OFF_ACFG_SYS(%rcx)
    movq %rsi, OFF_ACFG_MODEL(%rcx)
    movq %rbp, OFF_ACFG_CWD(%rcx)
    movq %r13, OFF_ACFG_STREAM(%rcx)
    movq %r14, OFF_ACFG_SCTX(%rcx)
    movq %rax, %rdi
    movq %rcx, %rsi
    call pm_agent_init@PLT
    movq 12304(%rsp), %rdi
    addq $OFF_AG_TOOLS, %rdi
    movq %rdi, OFF_PCFG_TOOLS(%rbx)
    call pm_register_builtin_tools@PLT
    leaq 136(%rbx), %rsi
    movq %r13, OFF_STCTX_SFN(%rsi)
    movq %r14, OFF_STCTX_SCTX(%rsi)
    movq %r14, OFF_STCTX_PCFG(%rsi)
    movq 12304(%rsp), %rdi
    call pm_agent_bind_subagent_tool@PLT
    cmpl $1, %r12d
    jl .Lcli_os
    movq 12304(%rsp), %rdi
    leaq .Ljson_event_printer(%rip), %rsi
    xorl %edx, %edx
    call pm_agent_subscribe@PLT
    cmpl $2, %r12d
    jne .Lcli_os
    leaq 336(%rsp), %r13
    movq %r13, %rdi
    movl $0x100000, %esi
    call pm_arena_init@PLT
    leaq 368(%rsp), %r14
    movq %r14, %rdi
    call pm_jsonl_init@PLT
    movq 12304(%rsp), %rax
    movq %rax, 0(%rsp)
    movq %r13, 8(%rsp)
    leaq 136(%rbx), %rax
    movq %rax, 16(%rsp)
.Lcli_rpcl:
    xorl %edi, %edi
    leaq 928(%rsp), %rsi
    movl $2048, %edx
    call read@PLT
    testq %rax, %rax
    jle .Lcli_rpce
    movq %r14, %rdi
    leaq 928(%rsp), %rsi
    movq %rax, %rdx
    leaq .Lon_rpc_line(%rip), %rcx
    movq %rsp, %r8
    call pm_jsonl_push@PLT
    jmp .Lcli_rpcl
.Lcli_rpce:
    movq %r14, %rdi
    leaq .Lon_rpc_line(%rip), %rsi
    movq %rsp, %rdx
    call pm_jsonl_end@PLT
    movq %r14, %rdi
    call pm_jsonl_free@PLT
    movq %r13, %rdi
    call pm_arena_destroy@PLT
    jmp .Lcli_clag
.Lcli_os:
    xorl %r13d, %r13d
    cmpl $0, 120(%rbx)
    jnz .Lcli_ospr
    movq 88(%rbx), %rdx
    testq %rdx, %rdx
    jz .Lcli_ospr
    leaq 928(%rsp), %r13
    movq %r13, %rdi
    movq %rbp, %rsi
    movl $1, %ecx
    call pm_session_init@PLT
.Lcli_ospr:
    movq 96(%rbx), %r14
    testq %r14, %r14
    jz .Lcli_oscl
    xorl %edi, %edi
    call pm_subagent_pool_create@PLT
    movq %rax, (136 + OFF_STCTX_POOL)(%rbx)
    movq 12304(%rsp), %rdi
    movq %r14, %rsi
    call pm_agent_prompt_text@PLT
    testq %r13, %r13
    jz .Lcli_ostxt
    movq 12304(%rsp), %rax
    movq OFF_AG_MSGS(%rax), %r14
    movq OFF_AG_MSG_CNT(%rax), %rbp
.Lcli_ossl:
    testq %rbp, %rbp
    jz .Lcli_ostxt
    movq %r13, %rdi
    movq %r14, %rsi
    call pm_session_append_message@PLT
    addq $SZ_PM_MSG, %r14
    decq %rbp
    jmp .Lcli_ossl
.Lcli_ostxt:
    testl %r12d, %r12d
    jnz .Lcli_oscl
    movq 12304(%rsp), %rax
    movq OFF_AG_ERRMSG(%rax), %rdx
    testq %rdx, %rdx
    jz .Lcli_osok
    movl $2, %edi
    movl $1, 128(%rbx)
    jmp .Lcli_osw
.Lcli_osok:
    movq OFF_AG_MSG_CNT(%rax), %rcx
    testq %rcx, %rcx
    jz .Lcli_oscl
    decq %rcx
    imulq $SZ_PM_MSG, %rcx, %rcx
    movq OFF_AG_MSGS(%rax), %rdx
    movq OFF_MSG_TEXT(%rdx, %rcx), %rdx
    testq %rdx, %rdx
    jz .Lcli_oscl
    movl $1, %edi
.Lcli_osw:
    leaq CLI_SNL(%r15), %rsi
    xorl %eax, %eax
    call dprintf@PLT
.Lcli_oscl:
    testq %r13, %r13
    jz .Lcli_clag
    movq %r13, %rdi
    call pm_session_destroy@PLT
.Lcli_clag:
    movq 12304(%rsp), %rdi
    call pm_agent_destroy@PLT
    movq (136 + OFF_STCTX_POOL)(%rbx), %rdi
.Lcli_des_pool:
    testq %rdi, %rdi
    jz .Lcli_ret_rc
    call pm_subagent_pool_destroy@PLT
.Lcli_ret_rc:
    movl 128(%rbx), %eax
.Lcli_ret:
    movl %eax, %ebp
    movq CLI_SKILL_TEXT(%rsp), %rdi
    call free@PLT
    movl %ebp, %eax
    addq $12328, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.section .bss
.p2align 3
.Lg_sub_pcfg:
    .zero 8

.section .note.GNU-stack,"",@progbits

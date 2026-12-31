.include "pm_asm_abi_linux_x86_64.inc"
.include "pm_common_defs.inc"

.equ OFF_JOB_SPEC, 0
.equ OFF_JOB_RES, 8
.equ OFF_JOB_SIG, 16
.equ OFF_JOB_REM, 24
.equ OFF_JOB_ACT, 32
.equ OFF_JOB_MAXC, 40
.equ OFF_JOB_DMU, 48
.equ OFF_JOB_DCV, 56
.equ SZ_JOB, 64

.equ OFF_WARG_POOL, 0
.equ OFF_WARG_WID, 8
.equ SZ_WARG, 16

.equ OFF_POOL_WCNT, 0
.equ OFF_POOL_THRS, 8
.equ OFF_POOL_WARGS, 16
.equ OFF_POOL_DEQUES, 24
.equ OFF_POOL_GQ, 128
.equ OFF_POOL_SLAB, 512
.equ OFF_POOL_SHUT, 640
.equ OFF_POOL_QHINT, 648
.equ OFF_POOL_WMU, 656
.equ OFF_POOL_WCV, (OFF_POOL_WMU + SIZEOF_PTHREAD_MUTEX)
.equ SZ_POOL, (((OFF_POOL_WCV + SIZEOF_PTHREAD_COND + PM_CACHELINE_V - 1) / PM_CACHELINE_V) * PM_CACHELINE_V)

.text

.p2align 4
.Ll_aborted:
    xorl %eax, %eax
    testq %rdi, %rdi
    jz .Lab_r
    movzbl (%rdi), %eax
.Lab_r:
    ret

.p2align 4
.Ll_wake_workers:
    leaq OFF_POOL_WCV(%rdi), %rsi
    leaq OFF_POOL_WMU(%rdi), %rdi
.Ll_cond_bcast:
    pushq %rbx
    pushq %rbp
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    call pthread_mutex_lock@PLT
    movq %rbp, %rdi
    call pthread_cond_broadcast@PLT
    movq %rbx, %rdi
    call pthread_mutex_unlock@PLT
    addq $8, %rsp
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_jdup_ne:
    subq $24, %rsp
    movq $0, 0(%rsp)
    movq $0, 8(%rsp)
    movq %rsp, %rdx
    call pm_jgs@PLT
    testb %al, %al
    jz .Ljdn_z
    movq 0(%rsp), %rdi
    movq 8(%rsp), %rsi
    testq %rdi, %rdi
    jz .Ljdn_z
    testq %rsi, %rsi
    jz .Ljdn_z
    call strndup@PLT
    addq $24, %rsp
    ret
.Ljdn_z:
    xorl %eax, %eax
    addq $24, %rsp
    ret

.p2align 4
.Ll_parse_sub_item:
    testq %rdi, %rdi
    jz .Lpsi_0
    pushq %rbx
    pushq %rbp
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movl OFF_JVAL_TYPE(%rbx), %eax
    cmpl $3, %eax
    jne .Lpsi_obj
    movq OFF_JVAL_STR(%rbx), %rdi
    movq (OFF_JVAL_STR + 8)(%rbx), %rsi
    testq %rdi, %rdi
    jz .Lpsi_no
    testq %rsi, %rsi
    jz .Lpsi_no
    call strndup@PLT
    movq %rax, OFF_SSPEC_PROMPT(%rbp)
    movl $1, %eax
    jmp .Lpsi_dn
.Lpsi_obj:
    cmpl $5, %eax
    jne .Lpsi_no
    movq %rbx, %rdi
    movl $CLI_TASK, %esi
    call .Ll_jdup_ne
    testq %rax, %rax
    jnz .Lpsi_got
    movq %rbx, %rdi
    movl $SUB_PROMPT, %esi
    call .Ll_jdup_ne
    testq %rax, %rax
    jz .Lpsi_no
.Lpsi_got:
    movq %rax, OFF_SSPEC_PROMPT(%rbp)
    movq %rbx, %rdi
    movl $RS_K_NAME, %esi
    call .Ll_jdup_ne
    movq %rax, OFF_SSPEC_NAME(%rbp)
    movl $1, %eax
    jmp .Lpsi_dn
.Lpsi_no:
    xorl %eax, %eax
.Lpsi_dn:
    addq $8, %rsp
    popq %rbp
    popq %rbx
    ret
.Lpsi_0:
    xorl %eax, %eax
    ret

.p2align 4
.Ll_execute_subagent_job:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $9000, %rsp
    movq %rdi, %rbx
    movq OFF_JOB_SPEC(%rbx), %r12
    movq OFF_JOB_RES(%rbx), %rbp
    movl OFF_SSPEC_ID(%r12), %eax
    movl %eax, OFF_SRES_ID(%rbp)
    call pm_cntvct@PLT
    movq %rax, OFF_SRES_T0(%rbp)
    movq OFF_JOB_SIG(%rbx), %rdi
    call .Ll_aborted
    testl %eax, %eax
    jz .Lesj_run
    call pm_cntvct@PLT
    movq %rax, OFF_SRES_T1(%rbp)
    movl $4, OFF_SRES_STATUS(%rbp)
    jmp .Lesj_ret
.Lesj_run:
    movl $1, OFF_SRES_STATUS(%rbp)
    leaq 128(%rsp), %rdi
    movl $SZ_PM_AGENT_CFG, %esi
    call pm_zero@PLT
    movq OFF_SSPEC_CWD(%r12), %rax
    testq %rax, %rax
    jnz .Lesj_cwd
    movl $TS_DOT, %edi
    call pm_sp@PLT
.Lesj_cwd:
    movq %rax, (128 + OFF_ACFG_CWD)(%rsp)
    movq OFF_SSPEC_SFN(%r12), %rax
    movq %rax, (128 + OFF_ACFG_STREAM)(%rsp)
    movq OFF_SSPEC_SCTX(%r12), %rax
    movq %rax, (128 + OFF_ACFG_SCTX)(%rsp)
    movl $2, (128 + OFF_ACFG_TEXEC)(%rsp)
    leaq 256(%rsp), %r13
    movq %r13, %rdi
    leaq 128(%rsp), %rsi
    call pm_agent_init@PLT
    movq OFF_SSPEC_ETOOLS(%r12), %r14
    movq OFF_SSPEC_ECNT(%r12), %r15
.Lesj_et:
    testq %r15, %r15
    jz .Lesj_et_d
    movq %rsp, %rdi
    movq %r14, %rsi
    movl $SZ_PM_TOOL_DEF, %edx
    call memcpy@PLT
    leaq OFF_AG_TOOLS(%r13), %rdi
    call pm_tool_registry_add@PLT
    addq $SZ_PM_TOOL_DEF, %r14
    decq %r15
    jmp .Lesj_et
.Lesj_et_d:
    movq OFF_JOB_SIG(%rbx), %rdi
    call .Ll_aborted
    testl %eax, %eax
    jz .Lesj_pr
    movq %r13, %rdi
    call pm_agent_abort@PLT
.Lesj_pr:
    movq OFF_SSPEC_PROMPT(%r12), %rsi
    testq %rsi, %rsi
    jnz .Lesj_hp
    movl $CS_EMPTY, %edi
    call pm_sp@PLT
    movq %rax, %rsi
.Lesj_hp:
    movq %r13, %rdi
    call pm_agent_prompt_text@PLT
    movl %eax, %r14d
    call pm_cntvct@PLT
    movq %rax, OFF_SRES_T1(%rbp)
    movq OFF_AG_MSGS(%r13), %rcx
    movq OFF_AG_MSG_CNT(%r13), %rax
    xorl %edx, %edx
    xorl %esi, %esi
    xorl %r15d, %r15d
.Lesj_sc:
    testq %rax, %rax
    jz .Lesj_scd
    cmpl $2, OFF_MSG_ROLE(%rcx)
    jne .Lesj_scn
    movq %rcx, %r15
    incl %edx
    addl OFF_MSG_TC_CNT(%rcx), %esi
.Lesj_scn:
    addq $SZ_PM_MSG, %rcx
    decq %rax
    jmp .Lesj_sc
.Lesj_scd:
    movl %edx, OFF_SRES_TURNS(%rbp)
    movl %esi, OFF_SRES_TCALLS(%rbp)
    movq OFF_AG_MSGS(%r13), %rdi
    movq OFF_AG_MSG_CNT(%r13), %rsi
    call pm_estimate_context_tokens@PLT
    movq %rax, OFF_SRES_TOK(%rbp)
    movq OFF_JOB_SIG(%rbx), %rdi
    call .Ll_aborted
    testl %eax, %eax
    jz .Lesj_cf
    movl $4, %r12d
    jmp .Lesj_des
.Lesj_cf:
    movq OFF_AG_ERRMSG(%r13), %r12
    testl %r14d, %r14d
    jnz .Lesj_fl
    testq %r12, %r12
    jnz .Lesj_fl
    testq %r15, %r15
    jz .Lesj_ok
    movq OFF_MSG_TEXT(%r15), %rdi
    movq OFF_MSG_TEXT_LEN(%r15), %r14
    testq %rdi, %rdi
    jnz .Lesj_at
    movl $CS_EMPTY, %edi
    call pm_sp@PLT
    movq %rax, %rdi
.Lesj_at:
    movq %r14, %rsi
    call strndup@PLT
    movq %rax, OFF_SRES_OUT(%rbp)
    movq %r14, OFF_SRES_OUT_LEN(%rbp)
.Lesj_ok:
    movl $2, %r12d
    jmp .Lesj_des
.Lesj_fl:
    movq %r12, %rdi
    testq %rdi, %rdi
    jnz .Lesj_em
    movl $SUB_FAIL, %edi
    call pm_sp@PLT
    movq %rax, %rdi
.Lesj_em:
    call strdup@PLT
    movq %rax, OFF_SRES_ERR(%rbp)
    movl $3, %r12d
.Lesj_des:
    movl %r12d, OFF_SRES_STATUS(%rbp)
    movq %r13, %rdi
    call pm_agent_destroy@PLT
.Lesj_ret:
    addq $9000, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_try_pop_any:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq %rdx, %r12
    imulq $SZ_PM_WS, %rbp, %rdi
    addq OFF_POOL_DEQUES(%rbx), %rdi
    movq %r12, %rsi
    call pm_ws_pop@PLT
    testl %eax, %eax
    jnz .Ltpa_y
    leaq OFF_POOL_GQ(%rbx), %rdi
    movq %r12, %rsi
    call pm_mpmc_pop@PLT
    testl %eax, %eax
    jnz .Ltpa_y
    movl $1, %r13d
.Ltpa_st:
    movq OFF_POOL_WCNT(%rbx), %rcx
    cmpq %rcx, %r13
    jae .Ltpa_n
    leaq (%rbp, %r13), %rax
    cmpq %rcx, %rax
    jb .Ltpa_nw
    subq %rcx, %rax
.Ltpa_nw:
    imulq $SZ_PM_WS, %rax, %rdi
    addq OFF_POOL_DEQUES(%rbx), %rdi
    movq %r12, %rsi
    call pm_ws_steal@PLT
    testl %eax, %eax
    jnz .Ltpa_y
    incq %r13
    jmp .Ltpa_st
.Ltpa_y:
    movl $1, %eax
    jmp .Ltpa_d
.Ltpa_n:
    xorl %eax, %eax
.Ltpa_d:
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ll_pool_worker_main:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $24, %rsp
    movq OFF_WARG_POOL(%rdi), %rbx
    movq OFF_WARG_WID(%rdi), %rbp
.Lpwm_lp:
    movq $0, (%rsp)
    movq %rbx, %rdi
    movq %rbp, %rsi
    movq %rsp, %rdx
    call .Ll_try_pop_any
    testl %eax, %eax
    jz .Lpwm_id
    lock addq $-1, OFF_POOL_QHINT(%rbx)
    movq (%rsp), %r12
    xorl %r13d, %r13d
    movq OFF_JOB_MAXC(%r12), %r14
    testq %r14, %r14
    jz .Lpwm_ex
.Lpwm_aq:
    movq OFF_JOB_SIG(%r12), %rdi
    call .Ll_aborted
    testl %eax, %eax
    jnz .Lpwm_ex
    movq OFF_JOB_ACT(%r12), %rcx
    movq (%rcx), %rax
    cmpq %r14, %rax
    jae .Lpwm_ay
    leaq 1(%rax), %rdx
    lock cmpxchgq %rdx, (%rcx)
    jne .Lpwm_ay
    movl $1, %r13d
    jmp .Lpwm_ex
.Lpwm_ay:
    call sched_yield@PLT
    jmp .Lpwm_aq
.Lpwm_ex:
    movq %r12, %rdi
    call .Ll_execute_subagent_job
    testl %r13d, %r13d
    jz .Lpwm_dr
    movq OFF_JOB_ACT(%r12), %rax
    lock addq $-1, (%rax)
.Lpwm_dr:
    movq OFF_JOB_REM(%r12), %r15
    movq OFF_JOB_DMU(%r12), %r13
    movq OFF_JOB_DCV(%r12), %r14
    leaq OFF_POOL_SLAB(%rbx), %rdi
    movq %r12, %rsi
    call pm_slab_free@PLT
.Lpwm_rem:
    movq (%r15), %rax
    cmpq $1, %rax
    je .Lpwm_last
    leaq -1(%rax), %rdx
    lock cmpxchgq %rdx, (%r15)
    jne .Lpwm_rem
    jmp .Lpwm_lp
.Lpwm_last:
    movq %r13, %rdi
    call pthread_mutex_lock@PLT
    movq $-1, %rax
    lock xaddq %rax, (%r15)
    cmpq $1, %rax
    jne .Lpwm_lu
    movq %r14, %rdi
    call pthread_cond_broadcast@PLT
.Lpwm_lu:
    movq %r13, %rdi
    call pthread_mutex_unlock@PLT
    jmp .Lpwm_lp
.Lpwm_id:
    cmpb $0, OFF_POOL_SHUT(%rbx)
    jne .Lpwm_qt
    leaq OFF_POOL_WMU(%rbx), %rdi
    call pthread_mutex_lock@PLT
    cmpb $0, OFF_POOL_SHUT(%rbx)
    jne .Lpwm_ul
    cmpq $0, OFF_POOL_QHINT(%rbx)
    jne .Lpwm_ul
    leaq OFF_POOL_WCV(%rbx), %rdi
    leaq OFF_POOL_WMU(%rbx), %rsi
    call pthread_cond_wait@PLT
.Lpwm_ul:
    leaq OFF_POOL_WMU(%rbx), %rdi
    call pthread_mutex_unlock@PLT
    jmp .Lpwm_lp
.Lpwm_qt:
    xorl %eax, %eax
    addq $24, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.globl pm_subagent_pool_create
.type pm_subagent_pool_create, @function
.p2align 4
pm_subagent_pool_create:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    subq $24, %rsp
    movq %rdi, %rbx
    call pm_str_ensure@PLT
    testq %rbx, %rbx
    jnz .Lspc_hn
    movl $SYS_SC_NPROCESSORS_ONLN, %edi
    call sysconf@PLT
    movl $4, %ecx
    testq %rax, %rax
    cmovleq %rcx, %rax
    movl $16, %ecx
    cmpq $16, %rax
    cmovaq %rcx, %rax
    movq %rax, %rbx
.Lspc_hn:
    movq $0, 0(%rsp)
    movq $0, 8(%rsp)
    movq %rsp, %rdi
    movl $PM_CACHELINE_V, %esi
    movl $SZ_POOL, %edx
    call posix_memalign@PLT
    testl %eax, %eax
    jnz .Lspc_fl
    leaq 8(%rsp), %rdi
    movl $PM_CACHELINE_V, %esi
    imulq $SZ_PM_WS, %rbx, %rdx
    call posix_memalign@PLT
    testl %eax, %eax
    jnz .Lspc_fl
    movq 0(%rsp), %rbp
    movq 8(%rsp), %r12
    movq %rbp, %rdi
    movl $SZ_POOL, %esi
    call pm_zero@PLT
    movq %rbx, %rdi
    movl $8, %esi
    call calloc@PLT
    movq %rbx, OFF_POOL_WCNT(%rbp)
    movq %rax, OFF_POOL_THRS(%rbp)
    movq %rbx, %rdi
    movl $SZ_WARG, %esi
    call calloc@PLT
    movq %rax, OFF_POOL_WARGS(%rbp)
    movq %r12, OFF_POOL_DEQUES(%rbp)
    movq %rbx, %r13
.Lspc_ws:
    movq %r12, %rdi
    movl $4096, %esi
    call pm_ws_init@PLT
    addq $SZ_PM_WS, %r12
    decq %r13
    jnz .Lspc_ws
    leaq OFF_POOL_GQ(%rbp), %rdi
    movl $16384, %esi
    call pm_mpmc_init@PLT
    leaq OFF_POOL_SLAB(%rbp), %rdi
    movl $SZ_JOB, %esi
    movl $16384, %edx
    call pm_slab_init@PLT
    leaq OFF_POOL_WMU(%rbp), %rdi
    xorl %esi, %esi
    call pthread_mutex_init@PLT
    leaq OFF_POOL_WCV(%rbp), %rdi
    xorl %esi, %esi
    call pthread_cond_init@PLT
    xorl %r13d, %r13d
.Lspc_th:
    movq OFF_POOL_WARGS(%rbp), %rcx
    movq %r13, %rax
    shlq $4, %rax
    addq %rax, %rcx
    movq %rbp, OFF_WARG_POOL(%rcx)
    movq %r13, OFF_WARG_WID(%rcx)
    movq OFF_POOL_THRS(%rbp), %rdi
    leaq (%rdi, %r13, 8), %rdi
    xorl %esi, %esi
    leaq .Ll_pool_worker_main(%rip), %rdx
    call pthread_create@PLT
    incq %r13
    cmpq %rbx, %r13
    jb .Lspc_th
    movq %rbp, %rax
    addq $24, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret
.Lspc_fl:
    movq 0(%rsp), %rdi
    call free@PLT
    movq 8(%rsp), %rdi
    call free@PLT
    xorl %eax, %eax
    addq $24, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.globl pm_subagent_pool_destroy
.type pm_subagent_pool_destroy, @function
.p2align 4
pm_subagent_pool_destroy:
    testq %rdi, %rdi
    jz .Lspd_e
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movb $1, OFF_POOL_SHUT(%rbx)
    call .Ll_wake_workers
    movq OFF_POOL_WCNT(%rbx), %r12
    movq OFF_POOL_DEQUES(%rbx), %r13
    xorl %ebp, %ebp
.Lspd_l:
    cmpq %r12, %rbp
    jae .Lspd_f
    movq OFF_POOL_THRS(%rbx), %rax
    movq (%rax, %rbp, 8), %rdi
    xorl %esi, %esi
    call pthread_join@PLT
    movq %r13, %rdi
    call pm_ws_destroy@PLT
    addq $SZ_PM_WS, %r13
    incq %rbp
    jmp .Lspd_l
.Lspd_f:
    leaq OFF_POOL_GQ(%rbx), %rdi
    call pm_mpmc_destroy@PLT
    leaq OFF_POOL_SLAB(%rbx), %rdi
    call pm_slab_destroy@PLT
    leaq OFF_POOL_WMU(%rbx), %rdi
    call pthread_mutex_destroy@PLT
    leaq OFF_POOL_WCV(%rbx), %rdi
    call pthread_cond_destroy@PLT
    movq OFF_POOL_DEQUES(%rbx), %rdi
    call free@PLT
    movq OFF_POOL_THRS(%rbx), %rdi
    call free@PLT
    movq OFF_POOL_WARGS(%rbx), %rdi
    call free@PLT
    movq %rbx, %rdi
    call free@PLT
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
.Lspd_e:
    ret

.globl pm_subagent_run_batch
.type pm_subagent_run_batch, @function
.p2align 4
pm_subagent_run_batch:
    testq %rdi, %rdi
    jz .Lsrb_e
    testq %r9, %r9
    jz .Lsrb_e
    testq %rdx, %rdx
    jnz .Lsrb_go
    xorl %eax, %eax
    ret
.Lsrb_e:
    movl $-1, %eax
    ret
.Lsrb_go:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $120, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq %rdx, %r12
    movq %rcx, 104(%rsp)
    movq %r8, %r13
    movq %r9, %r14
    movq %r14, %rdi
    movq %r12, %rsi
    shlq $6, %rsi
    call pm_zero@PLT
    movq %r13, %rdi
    call .Ll_aborted
    testl %eax, %eax
    jz .Lsrb_rn
    call pm_cntvct@PLT
    movq %rax, %r15
.Lsrb_ab:
    movl OFF_SSPEC_ID(%rbp), %eax
    movl %eax, OFF_SRES_ID(%r14)
    movq %r15, OFF_SRES_T0(%r14)
    movq %r15, OFF_SRES_T1(%r14)
    movl $4, OFF_SRES_STATUS(%r14)
    addq $SZ_PM_SUB_SPEC, %rbp
    addq $SZ_PM_SUB_RES, %r14
    decq %r12
    jnz .Lsrb_ab
    jmp .Lsrb_ok
.Lsrb_rn:
    movq %r12, 0(%rsp)
    movq $0, 8(%rsp)
    leaq 16(%rsp), %rdi
    xorl %esi, %esi
    call pthread_mutex_init@PLT
    leaq (16 + SIZEOF_PTHREAD_MUTEX)(%rsp), %rdi
    xorl %esi, %esi
    call pthread_cond_init@PLT
.Lsrb_eq:
    movl $0, OFF_SRES_STATUS(%r14)
.Lsrb_st:
    leaq OFF_POOL_SLAB(%rbx), %rdi
    call pm_slab_alloc@PLT
    testq %rax, %rax
    jnz .Lsrb_so
    movq %rbx, %rdi
    call .Ll_wake_workers
    call sched_yield@PLT
    jmp .Lsrb_st
.Lsrb_so:
    movq %rax, %r15
    movq %rbp, OFF_JOB_SPEC(%r15)
    movq %r14, OFF_JOB_RES(%r15)
    movq %r13, OFF_JOB_SIG(%r15)
    leaq 0(%rsp), %rax
    movq %rax, OFF_JOB_REM(%r15)
    leaq 8(%rsp), %rax
    movq %rax, OFF_JOB_ACT(%r15)
    movq 104(%rsp), %rax
    movq %rax, OFF_JOB_MAXC(%r15)
    leaq 16(%rsp), %rax
    movq %rax, OFF_JOB_DMU(%r15)
    leaq (16 + SIZEOF_PTHREAD_MUTEX)(%rsp), %rax
    movq %rax, OFF_JOB_DCV(%r15)
.Lsrb_pt:
    leaq OFF_POOL_GQ(%rbx), %rdi
    movq %r15, %rsi
    call pm_mpmc_push@PLT
    testl %eax, %eax
    jnz .Lsrb_po
    movq %rbx, %rdi
    call .Ll_wake_workers
    call sched_yield@PLT
    jmp .Lsrb_pt
.Lsrb_po:
    lock addq $1, OFF_POOL_QHINT(%rbx)
    addq $SZ_PM_SUB_SPEC, %rbp
    addq $SZ_PM_SUB_RES, %r14
    decq %r12
    jnz .Lsrb_eq
    movq %rbx, %rdi
    call .Ll_wake_workers
    leaq 16(%rsp), %rdi
    call pthread_mutex_lock@PLT
.Lsrb_wt:
    cmpq $0, 0(%rsp)
    je .Lsrb_wd
    leaq (16 + SIZEOF_PTHREAD_MUTEX)(%rsp), %rdi
    leaq 16(%rsp), %rsi
    call pthread_cond_wait@PLT
    jmp .Lsrb_wt
.Lsrb_wd:
    leaq 16(%rsp), %rdi
    call pthread_mutex_unlock@PLT
    leaq 16(%rsp), %rdi
    call pthread_mutex_destroy@PLT
    leaq (16 + SIZEOF_PTHREAD_MUTEX)(%rsp), %rdi
    call pthread_cond_destroy@PLT
.Lsrb_ok:
    xorl %eax, %eax
    addq $120, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.globl pm_subagent_results_free
.type pm_subagent_results_free, @function
.p2align 4
pm_subagent_results_free:
    testq %rdi, %rdi
    jz .Lsrf_e
    pushq %rbx
    pushq %rbp
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
.Lsrf_l:
    testq %rbp, %rbp
    jz .Lsrf_d
    movq OFF_SRES_OUT(%rbx), %rdi
    call free@PLT
    movq OFF_SRES_ERR(%rbx), %rdi
    call free@PLT
    addq $SZ_PM_SUB_RES, %rbx
    decq %rbp
    jmp .Lsrf_l
.Lsrf_d:
    addq $8, %rsp
    popq %rbp
    popq %rbx
.Lsrf_e:
    ret

.globl pm_subagent_run_demo
.type pm_subagent_run_demo, @function
.p2align 4
pm_subagent_run_demo:
    testq %rdi, %rdi
    jz .Lsrd_z
    testq %rcx, %rcx
    jnz .Lsrd_go
.Lsrd_z:
    xorl %eax, %eax
    ret
.Lsrd_go:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $24, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq %rdx, %r12
    movq %rcx, %r13
    movq %r8, 0(%rsp)
    movq %r9, 8(%rsp)
    movq %r13, %rdi
    movl $SZ_PM_SUB_SPEC, %esi
    call calloc@PLT
    movq %rax, %r14
    movq %r13, %rdi
    movl $SZ_PM_SUB_RES, %esi
    call calloc@PLT
    movq %rax, %r15
    movq %r14, %rdi
    movq 0(%rsp), %r8
    xorl %eax, %eax
.Lsrd_in:
    movl %eax, OFF_SSPEC_ID(%rdi)
    movq %r12, OFF_SSPEC_PROMPT(%rdi)
    movq %rbp, OFF_SSPEC_CWD(%rdi)
    movq %r8, OFF_SSPEC_SFN(%rdi)
    addq $SZ_PM_SUB_SPEC, %rdi
    incq %rax
    cmpq %r13, %rax
    jb .Lsrd_in
    call pm_cntvct@PLT
    movq %rax, 16(%rsp)
    movq %rbx, %rdi
    movq %r14, %rsi
    movq %r13, %rdx
    movq %r13, %rcx
    xorl %r8d, %r8d
    movq %r15, %r9
    call pm_subagent_run_batch@PLT
    movq 8(%rsp), %rbx
    testq %rbx, %rbx
    jz .Lsrd_cn
    call pm_cntvct@PLT
    subq 16(%rsp), %rax
    movq %rax, %rdi
    call pm_ticks_to_ms@PLT
    movsd %xmm0, (%rbx)
.Lsrd_cn:
    movq %r15, %rax
    movq %r13, %rcx
    xorl %ebx, %ebx
.Lsrd_cl:
    cmpl $2, OFF_SRES_STATUS(%rax)
    sete %dl
    movzbl %dl, %edx
    addq %rdx, %rbx
    addq $SZ_PM_SUB_RES, %rax
    decq %rcx
    jnz .Lsrd_cl
    movq %r15, %rdi
    movq %r13, %rsi
    call pm_subagent_results_free@PLT
    movq %r14, %rdi
    call free@PLT
    movq %r15, %rdi
    call free@PLT
    movq %rbx, %rax
    addq $24, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.globl pm_agent_bind_subagent_tool
.type pm_agent_bind_subagent_tool, @function
.p2align 4
pm_agent_bind_subagent_tool:
    testq %rdi, %rdi
    jz .Labst_e
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    call pm_str_ensure@PLT
    movq (OFF_AG_TOOLS + OFF_TREG_COUNT)(%rbx), %r12
    leaq (OFF_AG_TOOLS + OFF_TREG_TOOLS)(%rbx), %r13
.Labst_l:
    testq %r12, %r12
    jz .Labst_d
    movq OFF_TDEF_NAME(%r13), %rdi
    testq %rdi, %rdi
    jz .Labst_n
    movl $SUB_SUB, %esi
    call pm_scmp@PLT
    testl %eax, %eax
    jnz .Labst_n
    movq %rbp, OFF_TDEF_UDATA(%r13)
    jmp .Labst_d
.Labst_n:
    addq $SZ_PM_TOOL_DEF, %r13
    decq %r12
    jmp .Labst_l
.Labst_d:
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
.Labst_e:
    ret

.globl pm_exec_subagent_tool
.type pm_exec_subagent_tool, @function
.p2align 4
pm_exec_subagent_tool:
    movq 16(%rsp), %r10
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $120, %rsp
    movq %rdi, 80(%rsp)
    movq %rcx, 88(%rsp)
    movq %r8, 96(%rsp)
    movq $0, 104(%rsp)
    movq %rdx, %rbx
    movq %r10, %rbp
    xorl %r12d, %r12d
    xorl %r13d, %r13d
    xorl %r14d, %r14d
    call pm_str_ensure@PLT
    movq %rsp, %rdi
    movl $80, %esi
    call pm_zero@PLT
    testq %rbx, %rbx
    jz .Lest_ms
    movq %rbx, %rdi
    movl $SUB_TASKS, %esi
    call pm_jog@PLT
    testq %rax, %rax
    jz .Lest_sg
    cmpl $4, OFF_JVAL_TYPE(%rax)
    jne .Lest_sg
    movq OFF_JVAL_ARR_ITEMS(%rax), %r14
    movq OFF_JVAL_ARR_COUNT(%rax), %r15
    testq %r15, %r15
    jz .Lest_sg
    movq %r15, %rdi
    movl $SZ_PM_SUB_SPEC, %esi
    call calloc@PLT
    movq %rax, %r13
.Lest_al:
    movq (%r14), %rdi
    addq $8, %r14
    movq %r12, %rsi
    shlq $6, %rsi
    addq %r13, %rsi
    call .Ll_parse_sub_item
    movl %eax, %eax
    addq %rax, %r12
    decq %r15
    jnz .Lest_al
    xorl %r14d, %r14d
    testq %r12, %r12
    jnz .Lest_ht
    movq %r13, %rdi
    call free@PLT
    xorl %r13d, %r13d
.Lest_sg:
    xorl %r14d, %r14d
    movl $1, %edi
    movl $SZ_PM_SUB_SPEC, %esi
    call calloc@PLT
    movq %rax, %r13
    movq %rbx, %rdi
    movq %r13, %rsi
    call .Ll_parse_sub_item
    testl %eax, %eax
    jnz .Lest_sg_ok
    movq %r13, %rdi
    call free@PLT
    xorl %r13d, %r13d
    jmp .Lest_ms
.Lest_sg_ok:
    movl $1, %r12d
.Lest_ht:
    movq %rbx, %rdi
    movl $SUB_MODEL, %esi
    call .Ll_jdup_ne
    movq %rax, 32(%rsp)
    movq %rbx, %rdi
    movl $SUB_SYSTEM, %esi
    call .Ll_jdup_ne
    movq %rax, 40(%rsp)
    movq %rbx, %rdi
    movl $SUB_MC, %esi
    movq %rsp, %rdx
    call pm_jgn@PLT
    movq %r12, %rcx
    testb %al, %al
    jz .Lest_cm
    movsd 0(%rsp), %xmm0
    xorpd %xmm1, %xmm1
    ucomisd %xmm1, %xmm0
    jbe .Lest_mc1
    cvttsd2siq %xmm0, %rcx
    testq %rcx, %rcx
    js .Lest_mc64
    jmp .Lest_cm
.Lest_mc1:
    movl $1, %ecx
    jmp .Lest_cm
.Lest_mc64:
    movl $64, %ecx
.Lest_cm:
    movl $1, %eax
    cmpq $1, %rcx
    cmovbq %rax, %rcx
    movl $64, %eax
    cmpq $64, %rcx
    cmovaq %rax, %rcx
    movq %rcx, 112(%rsp)
    testq %rbp, %rbp
    jz .Lest_mk
    movq OFF_STCTX_SFN(%rbp), %rax
    testq %rax, %rax
    jz .Lest_mk
    movq OFF_STCTX_SCTX(%rbp), %rcx
    movq %rax, 64(%rsp)
    movq %rcx, 72(%rsp)
    movq 32(%rsp), %rax
    orq 40(%rsp), %rax
    jz .Lest_pc
    movq OFF_STCTX_PCFG(%rbp), %r15
    testq %r15, %r15
    jz .Lest_pc
    movl $SZ_PM_PROV_CFG, %edi
    call malloc@PLT
    testq %rax, %rax
    jz .Lest_pc
    movq %rax, 48(%rsp)
    movq %rax, %rdi
    movq %r15, %rsi
    movl $SZ_PM_PROV_CFG, %edx
    call memcpy@PLT
    movq 32(%rsp), %rcx
    testq %rcx, %rcx
    jz .Lest_os
    movq %rcx, OFF_PCFG_MODEL(%rax)
.Lest_os:
    movq 40(%rsp), %rcx
    testq %rcx, %rcx
    jz .Lest_op
    movq %rcx, OFF_PCFG_SYS(%rax)
.Lest_op:
    movq %rax, 72(%rsp)
    jmp .Lest_pc
.Lest_mk:
    movq pm_default_mock_stream@GOTPCREL(%rip), %rax
    movq %rax, 64(%rsp)
    movq $0, 72(%rsp)
.Lest_pc:
    testq %rbp, %rbp
    jz .Lest_mp
    movq OFF_STCTX_POOL(%rbp), %rax
    testq %rax, %rax
    jz .Lest_mp
    movq %rax, 104(%rsp)
    jmp .Lest_rs
.Lest_mp:
    movl $8, %eax
    movq %r12, %rdi
    cmpq $8, %rdi
    cmovaq %rax, %rdi
    call pm_subagent_pool_create@PLT
    testq %rax, %rax
    jz .Lest_pe
    movq %rax, 104(%rsp)
    movq $1, 56(%rsp)
.Lest_rs:
    movq %r12, %rdi
    movl $SZ_PM_SUB_RES, %esi
    call calloc@PLT
    movq %rax, %r14
    movq 88(%rsp), %rcx
    testq %rcx, %rcx
    jnz .Lest_fi
    movl $TS_DOT, %edi
    call pm_sp@PLT
    movq %rax, %rcx
    movq %rax, 88(%rsp)
.Lest_fi:
    movq 64(%rsp), %rdx
    movq 72(%rsp), %rsi
    movq %r13, %rdi
    xorl %eax, %eax
.Lest_fl:
    movl %eax, OFF_SSPEC_ID(%rdi)
    movq %rcx, OFF_SSPEC_CWD(%rdi)
    movq %rdx, OFF_SSPEC_SFN(%rdi)
    movq %rsi, OFF_SSPEC_SCTX(%rdi)
    addq $SZ_PM_SUB_SPEC, %rdi
    incq %rax
    cmpq %r12, %rax
    jb .Lest_fl
    movq 104(%rsp), %rdi
    movq %r13, %rsi
    movq %r12, %rdx
    movq 112(%rsp), %rcx
    movq 96(%rsp), %r8
    movq %r14, %r9
    call pm_subagent_run_batch@PLT
    leaq 8(%rsp), %rdi
    movl $512, %esi
    call pm_buf_init@PLT
    leaq 8(%rsp), %rdi
    movl $0x5b, %esi
    call pm_buf_append_char@PLT
    xorl %ebx, %ebx
    movq %r14, %r15
    xorl %ebp, %ebp
.Lest_fm:
    testq %rbp, %rbp
    jz .Lest_fo
    leaq 8(%rsp), %rdi
    movl $0x2c, %esi
    call pm_buf_append_char@PLT
.Lest_fo:
    movl OFF_SRES_STATUS(%r15), %eax
    cmpl $2, %eax
    sete %cl
    movzbl %cl, %ecx
    addq %rcx, %rbx
    movl $3, %ecx
    cmpl $5, %eax
    cmovael %ecx, %eax
    movl %eax, 0(%rsp)
    movl $SUB_ST_OFFS, %edi
    call pm_sp@PLT
    movl 0(%rsp), %ecx
    movzbl (%rax, %rcx), %edx
    leaq (%rax, %rdx), %rax
    movq %rax, 0(%rsp)
    movl $SUB_J1, %edi
    call pm_sp@PLT
    leaq 8(%rsp), %rdi
    movq %rax, %rsi
    movl OFF_SRES_ID(%r15), %edx
    movq 0(%rsp), %rcx
    xorl %eax, %eax
    call pm_buf_append_fmt@PLT
    leaq 8(%rsp), %rdi
    movq OFF_SRES_OUT(%r15), %rsi
    movq OFF_SRES_OUT_LEN(%r15), %rdx
    call pm_buf_jstrn@PLT
    movq OFF_SRES_ERR(%r15), %rdx
    testq %rdx, %rdx
    jz .Lest_ft
    leaq 8(%rsp), %rdi
    movl $SUB_JE, %esi
    call pm_bkv@PLT
.Lest_ft:
    movl $SUB_J2, %edi
    call pm_sp@PLT
    leaq 8(%rsp), %rdi
    movq %rax, %rsi
    movl OFF_SRES_TURNS(%r15), %edx
    movl OFF_SRES_TCALLS(%r15), %ecx
    xorl %eax, %eax
    call pm_buf_append_fmt@PLT
    addq $SZ_PM_SUB_RES, %r15
    incq %rbp
    cmpq %r12, %rbp
    jb .Lest_fm
    leaq 8(%rsp), %rdi
    movl $0x5d, %esi
    call pm_buf_append_char@PLT
    movq 96(%rsp), %rdi
    call .Ll_aborted
    testl %eax, %eax
    jz .Lest_ok
    testq %rbx, %rbx
    jnz .Lest_ok
    movl $TS_OP_ABORTED, %edi
    jmp .Lest_er
.Lest_ok:
    movq 80(%rsp), %rdi
    movq 8(%rsp), %rsi
    movq 16(%rsp), %rdx
    call pm_tool_result_ok@PLT
    jmp .Lest_cl
.Lest_ms:
    movl $SUB_MISSING, %edi
    jmp .Lest_er
.Lest_pe:
    movl $SUB_POOL_ERR, %edi
.Lest_er:
    call pm_sp@PLT
    movq 80(%rsp), %rdi
    movq %rax, %rsi
    call pm_tool_result_err@PLT
.Lest_cl:
    leaq 8(%rsp), %rdi
    call pm_buf_free@PLT
    testq %r14, %r14
    jz .Lest_cs
    movq %r14, %rdi
    movq %r12, %rsi
    call pm_subagent_results_free@PLT
    movq %r14, %rdi
    call free@PLT
.Lest_cs:
    testq %r13, %r13
    jz .Lest_cp
    movq %r13, %r15
.Lest_sl:
    testq %r12, %r12
    jz .Lest_sf
    movq OFF_SSPEC_PROMPT(%r15), %rdi
    call free@PLT
    movq OFF_SSPEC_NAME(%r15), %rdi
    call free@PLT
    addq $SZ_PM_SUB_SPEC, %r15
    decq %r12
    jmp .Lest_sl
.Lest_sf:
    movq %r13, %rdi
    call free@PLT
.Lest_cp:
    cmpq $0, 56(%rsp)
    je .Lest_cf
    movq 104(%rsp), %rdi
    call pm_subagent_pool_destroy@PLT
.Lest_cf:
    movq 48(%rsp), %rdi
    call free@PLT
    movq 40(%rsp), %rdi
    call free@PLT
    movq 32(%rsp), %rdi
    call free@PLT
    movq 80(%rsp), %rax
    addq $120, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.section .note.GNU-stack,"",@progbits

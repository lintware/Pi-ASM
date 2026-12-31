.include "pm_asm_abi_linux_riscv64.inc"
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
.equ OFF_POOL_WCV, 720
.equ SZ_POOL, 768

.text

.p2align 2
l_aborted:
    beqz a0, Lab_r
    lbu a0, 0(a0)
    fence r, rw
Lab_r:
    ret

.p2align 2
l_wake_workers:
    addi a1, a0, OFF_POOL_WCV
    addi a0, a0, OFF_POOL_WMU
    j l_cond_bcast

.p2align 2
l_cond_bcast:
    mv t0, ra
    call pm_pro_22m
    call pthread_mutex_lock
    mv a0, s2
    call pthread_cond_broadcast
    mv a0, s1
    call pthread_mutex_unlock
    tail pm_ep_22

.p2align 2
l_jdup_ne:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -16
    sd zero, 0(sp)
    sd zero, 8(sp)
    mv a2, sp
    call pm_jgs
    beqz a0, Ljdn_z
    ld a0, 0(sp)
    ld a1, 8(sp)
    beqz a0, Ljdn_z
    beqz a1, Ljdn_z
    call strndup
    j Ljdn_r
Ljdn_z:
    li a0, 0
Ljdn_r:
    tail pm_ep_22

.p2align 2
l_parse_sub_item:
    beqz a0, Lpsi_0
    mv t0, ra
    call pm_pro_22m
    lw t0, OFF_JVAL_TYPE(s1)
    li t1, 3
    bne t0, t1, Lpsi_obj
    ld a0, OFF_JVAL_STR(s1)
    ld a1, (OFF_JVAL_STR + 8)(s1)
    beqz a0, Lpsi_no
    beqz a1, Lpsi_no
    call strndup
    sd a0, OFF_SSPEC_PROMPT(s2)
    tail pm_ep_22_1
Lpsi_obj:
    li t1, 5
    bne t0, t1, Lpsi_no
    mv a0, s1
    li a1, CLI_TASK
    call l_jdup_ne
    bnez a0, Lpsi_got
    mv a0, s1
    li a1, SUB_PROMPT
    call l_jdup_ne
    beqz a0, Lpsi_no
Lpsi_got:
    sd a0, OFF_SSPEC_PROMPT(s2)
    mv a0, s1
    li a1, RS_K_NAME
    call l_jdup_ne
    sd a0, OFF_SSPEC_NAME(s2)
    tail pm_ep_22_1
Lpsi_no:
    tail pm_ep_22_0
Lpsi_0:
    li a0, 0
    ret

.p2align 2
l_execute_subagent_job:
    mv t0, ra
    call pm_pro_28m
    li t0, 8992
    sub sp, sp, t0
    ld s3, OFF_JOB_SPEC(s1)
    ld s2, OFF_JOB_RES(s1)
    addi s9, s2, OFF_SRES_STATUS
    lwu t0, OFF_SSPEC_ID(s3)
    sw t0, OFF_SRES_ID(s2)
    call pm_cntvct
    sd a0, OFF_SRES_T0(s2)
    ld a0, OFF_JOB_SIG(s1)
    call l_aborted
    beqz a0, Lesj_run
    call pm_cntvct
    sd a0, OFF_SRES_T1(s2)
    li t0, 4
    fence rw, w
    sw t0, 0(s9)
    tail pm_ep_28
Lesj_run:
    li t0, 1
    fence rw, w
    sw t0, 0(s9)
    addi a0, sp, 128
    li a1, SZ_PM_AGENT_CFG
    call pm_zero
    ld a1, OFF_SSPEC_CWD(s3)
    bnez a1, Lesj_cwd
    li a1, TS_DOT
    call pm_sp1
Lesj_cwd:
    addi a0, sp, 128
    sd a1, OFF_ACFG_CWD(a0)
    ld t0, OFF_SSPEC_SFN(s3)
    ld t1, OFF_SSPEC_SCTX(s3)
    sd t0, OFF_ACFG_STREAM(a0)
    sd t1, OFF_ACFG_SCTX(a0)
    li t0, 2
    sw t0, OFF_ACFG_TEXEC(a0)
    mv a1, a0
    addi s4, sp, 256
    mv a0, s4
    call pm_agent_init
    ld s6, OFF_SSPEC_ETOOLS(s3)
    ld s5, OFF_SSPEC_ECNT(s3)
Lesj_et:
    beqz s5, Lesj_et_d
    mv a0, sp
    mv a1, s6
    li a2, SZ_PM_TOOL_DEF
    call memcpy
    addi a0, s4, OFF_AG_TOOLS
    mv a1, sp
    call pm_tool_registry_add
    addi s6, s6, SZ_PM_TOOL_DEF
    addi s5, s5, -1
    j Lesj_et
Lesj_et_d:
    ld a0, OFF_JOB_SIG(s1)
    call l_aborted
    beqz a0, Lesj_pr
    mv a0, s4
    call pm_agent_abort
Lesj_pr:
    ld a1, OFF_SSPEC_PROMPT(s3)
    bnez a1, Lesj_hp
    li a1, CS_EMPTY
    call pm_sp1
Lesj_hp:
    mv a0, s4
    call pm_agent_prompt_text
    mv s5, a0
    call pm_cntvct
    sd a0, OFF_SRES_T1(s2)
    li t0, 0x2000
    add s6, s4, t0
    ld t1, (OFF_AG_MSGS - 0x2000)(s6)
    ld t0, (OFF_AG_MSG_CNT - 0x2000)(s6)
    li t2, 0
    li t3, 0
    li s7, 0
Lesj_sc:
    beqz t0, Lesj_scd
    lw t4, OFF_MSG_ROLE(t1)
    li t5, 2
    bne t4, t5, Lesj_scn
    mv s7, t1
    addiw t2, t2, 1
    ld t4, OFF_MSG_TC_CNT(t1)
    addw t3, t3, t4
Lesj_scn:
    addi t1, t1, SZ_PM_MSG
    addi t0, t0, -1
    j Lesj_sc
Lesj_scd:
    sw t2, OFF_SRES_TURNS(s2)
    sw t3, OFF_SRES_TCALLS(s2)
    ld a0, (OFF_AG_MSGS - 0x2000)(s6)
    ld a1, (OFF_AG_MSG_CNT - 0x2000)(s6)
    call pm_estimate_context_tokens
    sd a0, OFF_SRES_TOK(s2)
    ld a0, OFF_JOB_SIG(s1)
    call l_aborted
    beqz a0, Lesj_cf
    li t0, 4
    j Lesj_des
Lesj_cf:
    ld s8, (OFF_AG_ERRMSG - 0x2000)(s6)
    bnez s5, Lesj_fl
    bnez s8, Lesj_fl
    beqz s7, Lesj_ok
    ld a0, OFF_MSG_TEXT(s7)
    ld s8, OFF_MSG_TEXT_LEN(s7)
    bnez a0, Lesj_at
    li a0, CS_EMPTY
    call pm_sp
Lesj_at:
    mv a1, s8
    call strndup
    sd a0, OFF_SRES_OUT(s2)
    sd s8, OFF_SRES_OUT_LEN(s2)
Lesj_ok:
    li t0, 2
    j Lesj_des
Lesj_fl:
    mv a0, s8
    bnez a0, Lesj_em
    li a0, SUB_FAIL
    call pm_sp
Lesj_em:
    call strdup
    sd a0, OFF_SRES_ERR(s2)
    li t0, 3
Lesj_des:
    fence rw, w
    sw t0, 0(s9)
    mv a0, s4
    call pm_agent_destroy
    tail pm_ep_28

.p2align 2
l_try_pop_any:
    mv t0, ra
    call pm_pro_22m
    ld t0, OFF_POOL_DEQUES(s1)
    li t1, SZ_PM_WS
    mul t1, s2, t1
    add a0, t0, t1
    mv a1, s3
    call pm_ws_pop
    bnez a0, Ltpa_y
    addi a0, s1, OFF_POOL_GQ
    mv a1, s3
    call pm_mpmc_pop
    bnez a0, Ltpa_y
    li s4, 1
Ltpa_st:
    ld t0, OFF_POOL_WCNT(s1)
    bgeu s4, t0, Ltpa_n
    add t1, s2, s4
    bltu t1, t0, Ltpa_nw
    sub t1, t1, t0
Ltpa_nw:
    ld t2, OFF_POOL_DEQUES(s1)
    li t3, SZ_PM_WS
    mul t1, t1, t3
    add a0, t2, t1
    mv a1, s3
    call pm_ws_steal
    bnez a0, Ltpa_y
    addi s4, s4, 1
    j Ltpa_st
Ltpa_y:
    tail pm_ep_22_1
Ltpa_n:
    tail pm_ep_22_0

.p2align 2
l_pool_worker_main:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -16
    ld s1, 0(a0)
    ld s2, 8(a0)
Lpwm_lp:
    sd zero, 0(sp)
    mv a0, s1
    mv a1, s2
    mv a2, sp
    call l_try_pop_any
    beqz a0, Lpwm_id
    addi t0, s1, OFF_POOL_QHINT
    li t1, -1
    amoadd.d.aqrl zero, t1, (t0)
    ld s3, 0(sp)
    li s4, 0
    ld s7, OFF_JOB_MAXC(s3)
    beqz s7, Lpwm_ex
Lpwm_aq:
    ld a0, OFF_JOB_SIG(s3)
    call l_aborted
    bnez a0, Lpwm_ex
    ld t0, OFF_JOB_ACT(s3)
    lr.d.aqrl t1, (t0)
    bgeu t1, s7, Lpwm_ay
    addi t2, t1, 1
    sc.d.aqrl t3, t2, (t0)
    bnez t3, Lpwm_ay
    li s4, 1
    j Lpwm_ex
Lpwm_ay:
    call sched_yield
    j Lpwm_aq
Lpwm_ex:
    mv a0, s3
    call l_execute_subagent_job
    beqz s4, Lpwm_dr
    ld t0, OFF_JOB_ACT(s3)
    li t1, -1
    amoadd.d.aqrl zero, t1, (t0)
Lpwm_dr:
    ld t0, OFF_JOB_REM(s3)
    li t1, -1
    amoadd.d.aqrl s7, t1, (t0)
    ld s5, OFF_JOB_DMU(s3)
    ld s6, OFF_JOB_DCV(s3)
    addi a0, s1, OFF_POOL_SLAB
    mv a1, s3
    call pm_slab_free
    li t0, 1
    bne s7, t0, Lpwm_lp
    mv a0, s5
    mv a1, s6
    call l_cond_bcast
    j Lpwm_lp
Lpwm_id:
    lbu t0, OFF_POOL_SHUT(s1)
    fence r, rw
    bnez t0, Lpwm_qt
    addi a0, s1, OFF_POOL_WMU
    call pthread_mutex_lock
    lbu t0, OFF_POOL_SHUT(s1)
    fence r, rw
    bnez t0, Lpwm_ul
    ld t0, OFF_POOL_QHINT(s1)
    fence r, rw
    bnez t0, Lpwm_ul
    addi a0, s1, OFF_POOL_WCV
    addi a1, s1, OFF_POOL_WMU
    call pthread_cond_wait
Lpwm_ul:
    addi a0, s1, OFF_POOL_WMU
    call pthread_mutex_unlock
    j Lpwm_lp
Lpwm_qt:
    tail pm_ep_28_0

.globl pm_subagent_pool_create
.p2align 2
pm_subagent_pool_create:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -16
    call pm_str_ensure
    bnez s1, Lspc_hn
    li a0, SYS_SC_NPROCESSORS_ONLN
    call sysconf
    bgtz a0, Lspc_pos
    li a0, 4
Lspc_pos:
    mv s1, a0
    li t0, 16
    bleu s1, t0, Lspc_hn
    mv s1, t0
Lspc_hn:
    sd zero, 0(sp)
    sd zero, 8(sp)
    mv a0, sp
    li a1, PM_CACHELINE_V
    li a2, SZ_POOL
    call posix_memalign
    bnez a0, Lspc_fl
    addi a0, sp, 8
    li a1, PM_CACHELINE_V
    li t0, SZ_PM_WS
    mul a2, s1, t0
    call posix_memalign
    bnez a0, Lspc_fl
    ld s2, 0(sp)
    ld s4, 8(sp)
    mv a0, s2
    li a1, SZ_POOL
    call pm_zero
    mv a0, s1
    li a1, 8
    call calloc
    sd s1, OFF_POOL_WCNT(s2)
    sd a0, OFF_POOL_THRS(s2)
    mv a0, s1
    li a1, SZ_WARG
    call calloc
    sd a0, OFF_POOL_WARGS(s2)
    sd s4, OFF_POOL_DEQUES(s2)
    mv s3, s1
Lspc_ws:
    mv a0, s4
    li a1, 4096
    call pm_ws_init
    addi s4, s4, SZ_PM_WS
    addi s3, s3, -1
    bnez s3, Lspc_ws
    addi a0, s2, OFF_POOL_GQ
    li a1, 16384
    call pm_mpmc_init
    addi a0, s2, OFF_POOL_SLAB
    li a1, SZ_JOB
    li a2, 16384
    call pm_slab_init
    addi a0, s2, OFF_POOL_WMU
    li a1, 0
    call pthread_mutex_init
    addi a0, s2, OFF_POOL_WCV
    li a1, 0
    call pthread_cond_init
    li s3, 0
Lspc_th:
    ld t0, OFF_POOL_WARGS(s2)
    slli t1, s3, 4
    add a3, t0, t1
    sd s2, 0(a3)
    sd s3, 8(a3)
    ld t0, OFF_POOL_THRS(s2)
    slli t1, s3, 3
    add a0, t0, t1
    li a1, 0
    lla a2, l_pool_worker_main
    call pthread_create
    addi s3, s3, 1
    bltu s3, s1, Lspc_th
    mv a0, s2
    tail pm_ep_22
Lspc_fl:
    ld a0, 0(sp)
    call free
    ld a0, 8(sp)
    call free
    tail pm_ep_22_0

.globl pm_subagent_pool_destroy
.p2align 2
pm_subagent_pool_destroy:
    beqz a0, Lspd_e
    mv t0, ra
    call pm_pro_22m
    li t0, 1
    fence rw, w
    sb t0, OFF_POOL_SHUT(s1)
    mv a0, s1
    call l_wake_workers
    ld s3, OFF_POOL_WCNT(s1)
    ld s4, OFF_POOL_DEQUES(s1)
    li s2, 0
Lspd_l:
    bgeu s2, s3, Lspd_f
    ld t0, OFF_POOL_THRS(s1)
    slli t1, s2, 3
    add t0, t0, t1
    ld a0, 0(t0)
    li a1, 0
    call pthread_join
    mv a0, s4
    call pm_ws_destroy
    addi s4, s4, SZ_PM_WS
    addi s2, s2, 1
    j Lspd_l
Lspd_f:
    addi a0, s1, OFF_POOL_GQ
    call pm_mpmc_destroy
    addi a0, s1, OFF_POOL_SLAB
    call pm_slab_destroy
    addi a0, s1, OFF_POOL_WMU
    call pthread_mutex_destroy
    addi a0, s1, OFF_POOL_WCV
    call pthread_cond_destroy
    ld a0, OFF_POOL_DEQUES(s1)
    call free
    ld a0, OFF_POOL_THRS(s1)
    call free
    ld a0, OFF_POOL_WARGS(s1)
    call free
    mv a0, s1
    call free
    tail pm_ep_22
Lspd_e:
    ret

.globl pm_subagent_run_batch
.p2align 2
pm_subagent_run_batch:
    beqz a0, Lsrb_e
    beqz a5, Lsrb_e
    bnez a2, Lsrb_go
    li a0, 0
    ret
Lsrb_e:
    li a0, -1
    ret
Lsrb_go:
    mv t0, ra
    call pm_pro_28m
    mv s5, a4
    mv s6, a5
    addi sp, sp, -128
    mv a0, s6
    slli a1, s3, 6
    call pm_zero
    mv a0, s5
    call l_aborted
    beqz a0, Lsrb_rn
    call pm_cntvct
    mv s8, a0
Lsrb_ab:
    lwu t0, OFF_SSPEC_ID(s2)
    sw t0, OFF_SRES_ID(s6)
    sd s8, OFF_SRES_T0(s6)
    sd s8, OFF_SRES_T1(s6)
    li t0, 4
    fence rw, w
    sw t0, OFF_SRES_STATUS(s6)
    addi s2, s2, SZ_PM_SUB_SPEC
    addi s6, s6, SZ_PM_SUB_RES
    addi s3, s3, -1
    bnez s3, Lsrb_ab
    j Lsrb_ok
Lsrb_rn:
    fence rw, w
    sd s3, 0(sp)
    fence rw, w
    sd zero, 8(sp)
    addi s9, sp, 16
    addi s10, sp, 80
    mv a0, s9
    li a1, 0
    call pthread_mutex_init
    mv a0, s10
    li a1, 0
    call pthread_cond_init
Lsrb_eq:
    fence rw, w
    sw zero, OFF_SRES_STATUS(s6)
Lsrb_st:
    addi a0, s1, OFF_POOL_SLAB
    call pm_slab_alloc
    bnez a0, Lsrb_so
    mv a0, s1
    call l_wake_workers
    call sched_yield
    j Lsrb_st
Lsrb_so:
    mv s8, a0
    sd s2, OFF_JOB_SPEC(s8)
    sd s6, OFF_JOB_RES(s8)
    sd s5, OFF_JOB_SIG(s8)
    sd sp, OFF_JOB_REM(s8)
    addi t0, sp, 8
    sd t0, OFF_JOB_ACT(s8)
    sd s4, OFF_JOB_MAXC(s8)
    sd s9, OFF_JOB_DMU(s8)
    sd s10, OFF_JOB_DCV(s8)
Lsrb_pt:
    addi a0, s1, OFF_POOL_GQ
    mv a1, s8
    call pm_mpmc_push
    bnez a0, Lsrb_po
    mv a0, s1
    call l_wake_workers
    call sched_yield
    j Lsrb_pt
Lsrb_po:
    addi t0, s1, OFF_POOL_QHINT
    li t1, 1
    amoadd.d.aqrl zero, t1, (t0)
    addi s2, s2, SZ_PM_SUB_SPEC
    addi s6, s6, SZ_PM_SUB_RES
    addi s3, s3, -1
    bnez s3, Lsrb_eq
    mv a0, s1
    call l_wake_workers
    mv a0, s9
    call pthread_mutex_lock
Lsrb_wt:
    ld t0, 0(sp)
    fence r, rw
    beqz t0, Lsrb_wd
    mv a0, s10
    mv a1, s9
    call pthread_cond_wait
    j Lsrb_wt
Lsrb_wd:
    mv a0, s9
    call pthread_mutex_unlock
    mv a0, s9
    call pthread_mutex_destroy
    mv a0, s10
    call pthread_cond_destroy
Lsrb_ok:
    tail pm_ep_28_0

.globl pm_subagent_results_free
.p2align 2
pm_subagent_results_free:
    beqz a0, Lsrf_e
    mv t0, ra
    call pm_pro_22m
Lsrf_l:
    beqz s2, Lsrf_d
    ld a0, OFF_SRES_OUT(s1)
    call free
    ld a0, OFF_SRES_ERR(s1)
    call free
    addi s1, s1, SZ_PM_SUB_RES
    addi s2, s2, -1
    j Lsrf_l
Lsrf_d:
    tail pm_ep_22
Lsrf_e:
    ret

.globl pm_subagent_run_demo
.p2align 2
pm_subagent_run_demo:
    beqz a0, Lsrd_z
    bnez a3, Lsrd_go
Lsrd_z:
    li a0, 0
    ret
Lsrd_go:
    mv t0, ra
    call pm_pro_28m
    mv s5, a4
    mv s6, a5
    mv a0, s4
    li a1, SZ_PM_SUB_SPEC
    call calloc
    mv s7, a0
    mv a0, s4
    li a1, SZ_PM_SUB_RES
    call calloc
    mv s8, a0
    mv t0, s7
    li s9, 0
Lsrd_in:
    sw s9, OFF_SSPEC_ID(t0)
    sd s3, OFF_SSPEC_PROMPT(t0)
    sd s2, OFF_SSPEC_CWD(t0)
    sd s5, OFF_SSPEC_SFN(t0)
    addi t0, t0, SZ_PM_SUB_SPEC
    addi s9, s9, 1
    bltu s9, s4, Lsrd_in
    call pm_cntvct
    mv s10, a0
    mv a0, s1
    mv a1, s7
    mv a2, s4
    mv a3, s4
    li a4, 0
    mv a5, s8
    call pm_subagent_run_batch
    beqz s6, Lsrd_cn
    call pm_cntvct
    sub a0, a0, s10
    call pm_ticks_to_ms
    fsd fa0, 0(s6)
Lsrd_cn:
    mv s9, s8
    mv t1, s4
    li s10, 0
Lsrd_cl:
    lw t0, OFF_SRES_STATUS(s9)
    fence r, rw
    li t2, 2
    bne t0, t2, Lsrd_nc
    addi s10, s10, 1
Lsrd_nc:
    addi s9, s9, SZ_PM_SUB_RES
    addi t1, t1, -1
    bnez t1, Lsrd_cl
    mv a0, s8
    mv a1, s4
    call pm_subagent_results_free
    mv a0, s7
    call free
    mv a0, s8
    call free
    mv a0, s10
    tail pm_ep_28

.globl pm_agent_bind_subagent_tool
.p2align 2
pm_agent_bind_subagent_tool:
    beqz a0, Labst_e
    mv t0, ra
    call pm_pro_22m
    call pm_str_ensure
    li t0, 0x2000
    add t0, s1, t0
    ld s3, (OFF_AG_TOOLS + OFF_TREG_COUNT - 0x2000)(t0)
    addi s4, s1, (OFF_AG_TOOLS + OFF_TREG_TOOLS)
Labst_l:
    beqz s3, Labst_d
    ld a0, OFF_TDEF_NAME(s4)
    beqz a0, Labst_n
    li a1, SUB_SUB
    call pm_scmp
    bnez a0, Labst_n
    sd s2, OFF_TDEF_UDATA(s4)
    j Labst_d
Labst_n:
    addi s4, s4, SZ_PM_TOOL_DEF
    addi s3, s3, -1
    j Labst_l
Labst_d:
    tail pm_ep_22
Labst_e:
    ret

.globl pm_exec_subagent_tool
.p2align 2
pm_exec_subagent_tool:
    mv t0, ra
    call pm_pro_28s
    mv s2, s3
    mv s3, s4
    mv s4, s5
    mv s5, a7
    li s6, 0
    li s7, 0
    li s8, 0
    addi sp, sp, -96
    call pm_str_ensure
    mv a0, sp
    li a1, 96
    call pm_zero
    beqz s2, Lest_ms
    mv a0, s2
    li a1, SUB_TASKS
    call pm_jog
    beqz a0, Lest_sg
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 4
    bne t0, t1, Lest_sg
    ld s8, OFF_JVAL_ARR_ITEMS(a0)
    ld s9, OFF_JVAL_ARR_COUNT(a0)
    beqz s9, Lest_sg
    mv a0, s9
    li a1, SZ_PM_SUB_SPEC
    call calloc
    mv s7, a0
Lest_al:
    ld a0, 0(s8)
    addi s8, s8, 8
    slli t0, s6, 6
    add a1, s7, t0
    call l_parse_sub_item
    slli a0, a0, 32
    srli a0, a0, 32
    add s6, s6, a0
    addi s9, s9, -1
    bnez s9, Lest_al
    li s8, 0
    bnez s6, Lest_ht
    mv a0, s7
    call free
    li s7, 0
Lest_sg:
    li a0, 1
    li a1, SZ_PM_SUB_SPEC
    call calloc
    mv s7, a0
    mv a0, s2
    mv a1, s7
    call l_parse_sub_item
    bnez a0, Lest_sg_ok
    mv a0, s7
    call free
    li s7, 0
    j Lest_ms
Lest_sg_ok:
    li s6, 1
Lest_ht:
    mv a0, s2
    li a1, SUB_MODEL
    call l_jdup_ne
    sd a0, 40(sp)
    mv a0, s2
    li a1, SUB_SYSTEM
    call l_jdup_ne
    sd a0, 48(sp)
    mv a0, s2
    li a1, SUB_MC
    mv a2, sp
    call pm_jgn
    mv s2, s6
    beqz a0, Lest_cm
    fld fa0, 0(sp)
    fcvt.lu.d s2, fa0, rtz
Lest_cm:
    li t0, 1
    bgeu s2, t0, Lest_cm1
    mv s2, t0
Lest_cm1:
    li t0, 64
    bleu s2, t0, Lest_cm2
    mv s2, t0
Lest_cm2:
    beqz s5, Lest_mk
    ld t0, OFF_STCTX_SFN(s5)
    beqz t0, Lest_mk
    ld t1, OFF_STCTX_SCTX(s5)
    sd t0, 72(sp)
    sd t1, 80(sp)
    ld t2, 40(sp)
    ld t3, 48(sp)
    or t4, t2, t3
    beqz t4, Lest_pc
    ld s10, OFF_STCTX_PCFG(s5)
    beqz s10, Lest_pc
    li a0, SZ_PM_PROV_CFG
    call malloc
    beqz a0, Lest_pc
    sd a0, 56(sp)
    mv a1, s10
    li a2, SZ_PM_PROV_CFG
    call memcpy
    ld t1, 40(sp)
    ld t2, 48(sp)
    beqz t1, Lest_os
    sd t1, OFF_PCFG_MODEL(a0)
Lest_os:
    beqz t2, Lest_op
    sd t2, OFF_PCFG_SYS(a0)
Lest_op:
    sd a0, 80(sp)
    j Lest_pc
Lest_mk:
    la t0, pm_default_mock_stream
    sd t0, 72(sp)
    sd zero, 80(sp)
Lest_pc:
    beqz s5, Lest_mp
    ld s9, OFF_STCTX_POOL(s5)
    bnez s9, Lest_rs
Lest_mp:
    mv a0, s6
    li t0, 8
    bleu a0, t0, Lest_mp1
    mv a0, t0
Lest_mp1:
    call pm_subagent_pool_create
    beqz a0, Lest_pe
    mv s9, a0
    li t0, 1
    sd t0, 64(sp)
Lest_rs:
    mv a0, s6
    li a1, SZ_PM_SUB_RES
    call calloc
    mv s8, a0
    bnez s3, Lest_fi
    li a0, TS_DOT
    call pm_sp
    mv s3, a0
Lest_fi:
    ld t2, 72(sp)
    ld t3, 80(sp)
    mv t0, s7
    li t1, 0
Lest_fl:
    sw t1, OFF_SSPEC_ID(t0)
    sd s3, OFF_SSPEC_CWD(t0)
    sd t2, OFF_SSPEC_SFN(t0)
    sd t3, OFF_SSPEC_SCTX(t0)
    addi t0, t0, SZ_PM_SUB_SPEC
    addi t1, t1, 1
    bltu t1, s6, Lest_fl
    mv a0, s9
    mv a1, s7
    mv a2, s6
    mv a3, s2
    mv a4, s4
    mv a5, s8
    call pm_subagent_run_batch
    addi a0, sp, 16
    li a1, 512
    call pm_buf_init
    addi a0, sp, 16
    li a1, 0x5b
    call pm_buf_append_char
    li s2, 0
    mv s3, s8
    li s5, 0
Lest_fm:
    beqz s5, Lest_fo
    addi a0, sp, 16
    li a1, 0x2c
    call pm_buf_append_char
Lest_fo:
    lw s10, OFF_SRES_STATUS(s3)
    fence r, rw
    li t0, 2
    bne s10, t0, Lest_nc
    addi s2, s2, 1
Lest_nc:
    li t0, 5
    bltu s10, t0, Lest_sok
    li s10, 3
Lest_sok:
    li a0, SUB_ST_OFFS
    call pm_sp
    add t0, a0, s10
    lbu t1, 0(t0)
    add a3, a0, t1
    lwu a2, OFF_SRES_ID(s3)
    addi a0, sp, 16
    li a1, SUB_J1
    call pm_buf_fmt_id
    addi a0, sp, 16
    ld a1, OFF_SRES_OUT(s3)
    ld a2, OFF_SRES_OUT_LEN(s3)
    call pm_buf_jstrn
    ld s10, OFF_SRES_ERR(s3)
    beqz s10, Lest_ft
    addi a0, sp, 16
    li a1, SUB_JE
    mv a2, s10
    call pm_bkv
Lest_ft:
    lwu a2, OFF_SRES_TURNS(s3)
    lwu a3, OFF_SRES_TCALLS(s3)
    addi a0, sp, 16
    li a1, SUB_J2
    call pm_buf_fmt_id
    addi s3, s3, SZ_PM_SUB_RES
    addi s5, s5, 1
    bltu s5, s6, Lest_fm
    addi a0, sp, 16
    li a1, 0x5d
    call pm_buf_append_char
    mv a0, s4
    call l_aborted
    beqz a0, Lest_ok
    bnez s2, Lest_ok
    li a0, TS_OP_ABORTED
    j Lest_er
Lest_ok:
    mv a0, s1
    ld a1, 16(sp)
    ld a2, 24(sp)
    call pm_tool_result_ok
    j Lest_cl
Lest_ms:
    li a0, SUB_MISSING
    j Lest_er
Lest_pe:
    li a0, SUB_POOL_ERR
Lest_er:
    call pm_sp
    mv a1, a0
    mv a0, s1
    call pm_tool_result_err
Lest_cl:
    addi a0, sp, 16
    call pm_buf_free
    beqz s8, Lest_cs
    mv a0, s8
    mv a1, s6
    call pm_subagent_results_free
    mv a0, s8
    call free
Lest_cs:
    beqz s7, Lest_cp
    mv s10, s7
Lest_sl:
    beqz s6, Lest_sf
    ld a0, OFF_SSPEC_PROMPT(s10)
    call free
    ld a0, OFF_SSPEC_NAME(s10)
    call free
    addi s10, s10, SZ_PM_SUB_SPEC
    addi s6, s6, -1
    j Lest_sl
Lest_sf:
    mv a0, s7
    call free
Lest_cp:
    ld t0, 64(sp)
    beqz t0, Lest_cf
    mv a0, s9
    call pm_subagent_pool_destroy
Lest_cf:
    ld a0, 56(sp)
    call free
    ld a0, 48(sp)
    call free
    ld a0, 40(sp)
    call free
    mv a0, s1
    tail pm_ep_28

.section .note.GNU-stack,"",@progbits

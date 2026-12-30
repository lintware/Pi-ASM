.include "pm_asm_abi.inc"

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

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.p2align 2
l_sptr:
    adrp x9, l_s@PAGE
    add x9, x9, l_s@PAGEOFF
    add x0, x9, w0, uxtw
    ret

.p2align 2
l_aborted:
    cbz x0, Lab_r
    ldarb w0, [x0]
Lab_r:
    ret

.p2align 2
l_wake_workers:
    add x1, x0, #OFF_POOL_WCV
    add x0, x0, #OFF_POOL_WMU
    b l_cond_bcast

.p2align 2
l_cond_bcast:
    mov x9, x30
    bl _pm_pro_22m
    bl _pthread_mutex_lock
    mov x0, x20
    bl _pthread_cond_broadcast
    mov x0, x19
    bl _pthread_mutex_unlock
    b _pm_ep_22

.p2align 2
l_jdup_ne:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #16
    stp xzr, xzr, [sp]
    adrp x9, l_s@PAGE
    add x9, x9, l_s@PAGEOFF
    add x1, x9, w1, uxtw
    mov x2, sp
    bl _pm_json_get_str
    cbz w0, Ljdn_z
    ldp x0, x1, [sp]
    cbz x0, Ljdn_z
    cbz x1, Ljdn_z
    bl _strndup
    b Ljdn_r
Ljdn_z:
    mov x0, #0
Ljdn_r:
    b _pm_ep_22

.p2align 2
l_parse_sub_item:
    cbz x0, Lpsi_0
    mov x9, x30
    bl _pm_pro_22m
    ldr w0, [x19, #OFF_JVAL_TYPE]
    cmp w0, #3
    b.ne Lpsi_obj
    ldp x0, x1, [x19, #OFF_JVAL_STR]
    cbz x0, Lpsi_no
    cbz x1, Lpsi_no
    bl _strndup
    str x0, [x20, #OFF_SSPEC_PROMPT]
    mov w0, #1
    b _pm_ep_22
Lpsi_obj:
    cmp w0, #5
    b.ne Lpsi_no
    mov x0, x19
    mov w1, #(Ls_task - l_s)
    bl l_jdup_ne
    cbnz x0, Lpsi_got
    mov x0, x19
    mov w1, #(Ls_prompt - l_s)
    bl l_jdup_ne
    cbz x0, Lpsi_no
Lpsi_got:
    str x0, [x20, #OFF_SSPEC_PROMPT]
    mov x0, x19
    mov w1, #(Ls_name - l_s)
    bl l_jdup_ne
    str x0, [x20, #OFF_SSPEC_NAME]
    mov w0, #1
    b _pm_ep_22
Lpsi_no:
    mov w0, #0
    b _pm_ep_22
Lpsi_0:
    mov w0, #0
    ret

.p2align 2
l_execute_subagent_job:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #0x2000
    sub sp, sp, #800
    ldp x21, x20, [x19, #OFF_JOB_SPEC]
    add x27, x20, #OFF_SRES_STATUS
    ldr w0, [x21, #OFF_SSPEC_ID]
    str w0, [x20, #OFF_SRES_ID]
    bl _pm_cntvct
    str x0, [x20, #OFF_SRES_T0]
    ldr x0, [x19, #OFF_JOB_SIG]
    bl l_aborted
    cbz w0, Lesj_run
    bl _pm_cntvct
    str x0, [x20, #OFF_SRES_T1]
    mov w2, #4
    stlr w2, [x27]
    b _pm_ep_28
Lesj_run:
    mov w2, #1
    stlr w2, [x27]
    add x0, sp, #128
    mov x1, #SZ_PM_AGENT_CFG
    bl _pm_zero
    ldr x1, [x21, #OFF_SSPEC_CWD]
    cbnz x1, Lesj_cwd
    mov w0, #(Ls_dot - l_s)
    bl l_sptr
    mov x1, x0
Lesj_cwd:
    add x0, sp, #128
    str x1, [x0, #OFF_ACFG_CWD]
    ldp x1, x2, [x21, #OFF_SSPEC_SFN]
    stp x1, x2, [x0, #OFF_ACFG_STREAM]
    mov w1, #2
    str w1, [x0, #OFF_ACFG_TEXEC]
    mov x1, x0
    add x22, sp, #256
    mov x0, x22
    bl _pm_agent_init
    ldp x24, x23, [x21, #OFF_SSPEC_ETOOLS]
Lesj_et:
    cbz x23, Lesj_et_d
    mov x0, sp
    mov x1, x24
    mov x2, #SZ_PM_TOOL_DEF
    bl _memcpy
    add x0, x22, #OFF_AG_TOOLS
    mov x1, sp
    bl _pm_tool_registry_add
    add x24, x24, #SZ_PM_TOOL_DEF
    sub x23, x23, #1
    b Lesj_et
Lesj_et_d:
    ldr x0, [x19, #OFF_JOB_SIG]
    bl l_aborted
    cbz w0, Lesj_pr
    mov x0, x22
    bl _pm_agent_abort
Lesj_pr:
    ldr x1, [x21, #OFF_SSPEC_PROMPT]
    cbnz x1, Lesj_hp
    mov w0, #0
    bl l_sptr
    mov x1, x0
Lesj_hp:
    mov x0, x22
    bl _pm_agent_prompt_text
    mov w23, w0
    bl _pm_cntvct
    str x0, [x20, #OFF_SRES_T1]
    add x24, x22, #0x2000
    ldp x1, x0, [x24, #(OFF_AG_MSGS - 0x2000)]
    mov w2, #0
    mov w3, #0
    mov x25, #0
Lesj_sc:
    cbz x0, Lesj_scd
    ldr w8, [x1, #OFF_MSG_ROLE]
    cmp w8, #2
    b.ne Lesj_scn
    mov x25, x1
    add w2, w2, #1
    ldr x9, [x1, #OFF_MSG_TC_CNT]
    add w3, w3, w9
Lesj_scn:
    add x1, x1, #SZ_PM_MSG
    sub x0, x0, #1
    b Lesj_sc
Lesj_scd:
    stp w2, w3, [x20, #OFF_SRES_TURNS]
    ldp x0, x1, [x24, #(OFF_AG_MSGS - 0x2000)]
    bl _pm_estimate_context_tokens
    str x0, [x20, #OFF_SRES_TOK]
    ldr x0, [x19, #OFF_JOB_SIG]
    bl l_aborted
    cbz w0, Lesj_cf
    mov w2, #4
    b Lesj_des
Lesj_cf:
    ldr x26, [x24, #(OFF_AG_ERRMSG - 0x2000)]
    cbnz w23, Lesj_fl
    cbnz x26, Lesj_fl
    cbz x25, Lesj_ok
    ldp x0, x26, [x25, #OFF_MSG_TEXT]
    cbnz x0, Lesj_at
    mov w0, #0
    bl l_sptr
Lesj_at:
    mov x1, x26
    bl _strndup
    stp x0, x26, [x20, #OFF_SRES_OUT]
Lesj_ok:
    mov w2, #2
    b Lesj_des
Lesj_fl:
    mov x0, x26
    cbnz x0, Lesj_em
    mov w0, #(Ls_fail - l_s)
    bl l_sptr
Lesj_em:
    bl _strdup
    str x0, [x20, #OFF_SRES_ERR]
    mov w2, #3
Lesj_des:
    stlr w2, [x27]
    mov x0, x22
    bl _pm_agent_destroy
    b _pm_ep_28

.p2align 2
l_try_pop_any:
    mov x9, x30
    bl _pm_pro_22m
    ldr x3, [x19, #OFF_POOL_DEQUES]
    mov x4, #SZ_PM_WS
    madd x0, x20, x4, x3
    mov x1, x21
    bl _pm_ws_pop
    cbnz w0, Ltpa_y
    add x0, x19, #OFF_POOL_GQ
    mov x1, x21
    bl _pm_mpmc_pop
    cbnz w0, Ltpa_y
    mov x22, #1
Ltpa_st:
    ldr x3, [x19, #OFF_POOL_WCNT]
    cmp x22, x3
    b.hs Ltpa_n
    add x5, x20, x22
    cmp x5, x3
    b.lo Ltpa_nw
    sub x5, x5, x3
Ltpa_nw:
    ldr x3, [x19, #OFF_POOL_DEQUES]
    mov x4, #SZ_PM_WS
    madd x0, x5, x4, x3
    mov x1, x21
    bl _pm_ws_steal
    cbnz w0, Ltpa_y
    add x22, x22, #1
    b Ltpa_st
Ltpa_y:
    mov w0, #1
    b _pm_ep_22
Ltpa_n:
    mov w0, #0
    b _pm_ep_22

.p2align 2
l_pool_worker_main:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #16
    ldp x19, x20, [x0]
Lpwm_lp:
    str xzr, [sp]
    mov x0, x19
    mov x1, x20
    mov x2, sp
    bl l_try_pop_any
    cbz w0, Lpwm_id
    add x0, x19, #OFF_POOL_QHINT
    mov x1, #-1
    staddl x1, [x0]
    ldr x21, [sp]
    mov w22, #0
    ldr x25, [x21, #OFF_JOB_MAXC]
    cbz x25, Lpwm_ex
Lpwm_aq:
    ldr x0, [x21, #OFF_JOB_SIG]
    bl l_aborted
    cbnz w0, Lpwm_ex
    ldr x2, [x21, #OFF_JOB_ACT]
    ldar x3, [x2]
    cmp x3, x25
    b.hs Lpwm_ay
    add x4, x3, #1
    mov x5, x3
    casal x5, x4, [x2]
    cmp x5, x3
    b.ne Lpwm_ay
    mov w22, #1
    b Lpwm_ex
Lpwm_ay:
    bl _sched_yield
    b Lpwm_aq
Lpwm_ex:
    mov x0, x21
    bl l_execute_subagent_job
    cbz w22, Lpwm_dr
    ldr x0, [x21, #OFF_JOB_ACT]
    mov x1, #-1
    staddl x1, [x0]
Lpwm_dr:
    ldr x0, [x21, #OFF_JOB_REM]
    mov x1, #-1
    ldaddal x1, x25, [x0]
    ldp x23, x24, [x21, #OFF_JOB_DMU]
    add x0, x19, #OFF_POOL_SLAB
    mov x1, x21
    bl _pm_slab_free
    cmp x25, #1
    b.ne Lpwm_lp
    mov x0, x23
    mov x1, x24
    bl l_cond_bcast
    b Lpwm_lp
Lpwm_id:
    add x0, x19, #OFF_POOL_SHUT
    ldarb w0, [x0]
    cbnz w0, Lpwm_qt
    add x0, x19, #OFF_POOL_WMU
    bl _pthread_mutex_lock
    add x0, x19, #OFF_POOL_SHUT
    ldarb w0, [x0]
    cbnz w0, Lpwm_ul
    add x0, x19, #OFF_POOL_QHINT
    ldar x0, [x0]
    cbnz x0, Lpwm_ul
    add x0, x19, #OFF_POOL_WCV
    add x1, x19, #OFF_POOL_WMU
    bl _pthread_cond_wait
Lpwm_ul:
    add x0, x19, #OFF_POOL_WMU
    bl _pthread_mutex_unlock
    b Lpwm_lp
Lpwm_qt:
    mov x0, #0
    b _pm_ep_28

.globl _pm_subagent_pool_create
.p2align 2
_pm_subagent_pool_create:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #16
    cbnz x19, Lspc_hn
    mov w0, #SYS_SC_NPROCESSORS_ONLN
    bl _sysconf
    cmp x0, #0
    mov x1, #4
    csel x19, x0, x1, gt
    cmp x19, #16
    mov x1, #16
    csel x19, x1, x19, hi
Lspc_hn:
    stp xzr, xzr, [sp]
    mov x0, sp
    mov x1, #PM_CACHELINE_V
    mov x2, #SZ_POOL
    bl _posix_memalign
    cbnz w0, Lspc_fl
    add x0, sp, #8
    mov x1, #PM_CACHELINE_V
    mov x2, #SZ_PM_WS
    mul x2, x19, x2
    bl _posix_memalign
    cbnz w0, Lspc_fl
    ldp x20, x22, [sp]
    mov x0, x20
    mov x1, #SZ_POOL
    bl _pm_zero
    mov x0, x19
    mov x1, #8
    bl _calloc
    stp x19, x0, [x20, #OFF_POOL_WCNT]
    mov x0, x19
    mov x1, #SZ_WARG
    bl _calloc
    stp x0, x22, [x20, #OFF_POOL_WARGS]
    mov x21, x19
Lspc_ws:
    mov x0, x22
    mov x1, #4096
    bl _pm_ws_init
    add x22, x22, #SZ_PM_WS
    subs x21, x21, #1
    b.ne Lspc_ws
    add x0, x20, #OFF_POOL_GQ
    mov x1, #16384
    bl _pm_mpmc_init
    add x0, x20, #OFF_POOL_SLAB
    mov x1, #SZ_JOB
    mov x2, #16384
    bl _pm_slab_init
    add x0, x20, #OFF_POOL_WMU
    mov x1, #0
    bl _pthread_mutex_init
    add x0, x20, #OFF_POOL_WCV
    mov x1, #0
    bl _pthread_cond_init
    mov x21, #0
Lspc_th:
    ldr x1, [x20, #OFF_POOL_WARGS]
    add x3, x1, x21, lsl #4
    stp x20, x21, [x3]
    ldr x0, [x20, #OFF_POOL_THRS]
    add x0, x0, x21, lsl #3
    mov x1, #0
    adrp x2, l_pool_worker_main@PAGE
    add x2, x2, l_pool_worker_main@PAGEOFF
    bl _pthread_create
    add x21, x21, #1
    cmp x21, x19
    b.lo Lspc_th
    mov x0, x20
    b _pm_ep_22
Lspc_fl:
    ldr x0, [sp]
    bl _free
    ldr x0, [sp, #8]
    bl _free
    mov x0, #0
    b _pm_ep_22

.globl _pm_subagent_pool_destroy
.p2align 2
_pm_subagent_pool_destroy:
    cbz x0, Lspd_e
    mov x9, x30
    bl _pm_pro_22m
    add x1, x19, #OFF_POOL_SHUT
    mov w2, #1
    stlrb w2, [x1]
    bl l_wake_workers
    ldr x21, [x19, #OFF_POOL_WCNT]
    ldr x22, [x19, #OFF_POOL_DEQUES]
    mov x20, #0
Lspd_l:
    cmp x20, x21
    b.hs Lspd_f
    ldr x0, [x19, #OFF_POOL_THRS]
    ldr x0, [x0, x20, lsl #3]
    mov x1, #0
    bl _pthread_join
    mov x0, x22
    bl _pm_ws_destroy
    add x22, x22, #SZ_PM_WS
    add x20, x20, #1
    b Lspd_l
Lspd_f:
    add x0, x19, #OFF_POOL_GQ
    bl _pm_mpmc_destroy
    add x0, x19, #OFF_POOL_SLAB
    bl _pm_slab_destroy
    add x0, x19, #OFF_POOL_WMU
    bl _pthread_mutex_destroy
    add x0, x19, #OFF_POOL_WCV
    bl _pthread_cond_destroy
    ldr x0, [x19, #OFF_POOL_DEQUES]
    bl _free
    ldr x0, [x19, #OFF_POOL_THRS]
    bl _free
    ldr x0, [x19, #OFF_POOL_WARGS]
    bl _free
    mov x0, x19
    bl _free
    b _pm_ep_22
Lspd_e:
    ret

.globl _pm_subagent_run_batch
.p2align 2
_pm_subagent_run_batch:
    cbz x0, Lsrb_e
    cbz x5, Lsrb_e
    cbnz x2, Lsrb_go
    mov w0, #0
    ret
Lsrb_e:
    mov w0, #-1
    ret
Lsrb_go:
    mov x9, x30
    bl _pm_pro_28m
    mov x23, x4
    mov x24, x5
    sub sp, sp, #128
    mov x0, x24
    lsl x1, x21, #6
    bl _pm_zero
    mov x0, x23
    bl l_aborted
    cbz w0, Lsrb_rn
    bl _pm_cntvct
    mov x26, x0
Lsrb_ab:
    ldr w0, [x20, #OFF_SSPEC_ID]
    str w0, [x24, #OFF_SRES_ID]
    stp x26, x26, [x24, #OFF_SRES_T0]
    add x3, x24, #OFF_SRES_STATUS
    mov w4, #4
    stlr w4, [x3]
    add x20, x20, #SZ_PM_SUB_SPEC
    add x24, x24, #SZ_PM_SUB_RES
    subs x21, x21, #1
    b.ne Lsrb_ab
    b Lsrb_ok
Lsrb_rn:
    stlr x21, [sp]
    add x0, sp, #8
    stlr xzr, [x0]
    add x27, sp, #16
    add x28, sp, #80
    mov x0, x27
    mov x1, #0
    bl _pthread_mutex_init
    mov x0, x28
    mov x1, #0
    bl _pthread_cond_init
Lsrb_eq:
    add x0, x24, #OFF_SRES_STATUS
    stlr wzr, [x0]
Lsrb_st:
    add x0, x19, #OFF_POOL_SLAB
    bl _pm_slab_alloc
    cbnz x0, Lsrb_so
    mov x0, x19
    bl l_wake_workers
    bl _sched_yield
    b Lsrb_st
Lsrb_so:
    mov x26, x0
    stp x20, x24, [x26, #OFF_JOB_SPEC]
    mov x1, sp
    stp x23, x1, [x26, #OFF_JOB_SIG]
    add x1, sp, #8
    stp x1, x22, [x26, #OFF_JOB_ACT]
    stp x27, x28, [x26, #OFF_JOB_DMU]
Lsrb_pt:
    add x0, x19, #OFF_POOL_GQ
    mov x1, x26
    bl _pm_mpmc_push
    cbnz w0, Lsrb_po
    mov x0, x19
    bl l_wake_workers
    bl _sched_yield
    b Lsrb_pt
Lsrb_po:
    add x0, x19, #OFF_POOL_QHINT
    mov x1, #1
    staddl x1, [x0]
    add x20, x20, #SZ_PM_SUB_SPEC
    add x24, x24, #SZ_PM_SUB_RES
    subs x21, x21, #1
    b.ne Lsrb_eq
    mov x0, x19
    bl l_wake_workers
    mov x0, x27
    bl _pthread_mutex_lock
Lsrb_wt:
    ldar x0, [sp]
    cbz x0, Lsrb_wd
    mov x0, x28
    mov x1, x27
    bl _pthread_cond_wait
    b Lsrb_wt
Lsrb_wd:
    mov x0, x27
    bl _pthread_mutex_unlock
    mov x0, x27
    bl _pthread_mutex_destroy
    mov x0, x28
    bl _pthread_cond_destroy
Lsrb_ok:
    mov w0, #0
    b _pm_ep_28

.globl _pm_subagent_results_free
.p2align 2
_pm_subagent_results_free:
    cbz x0, Lsrf_e
    mov x9, x30
    bl _pm_pro_22m
Lsrf_l:
    cbz x20, Lsrf_d
    ldr x0, [x19, #OFF_SRES_OUT]
    bl _free
    ldr x0, [x19, #OFF_SRES_ERR]
    bl _free
    add x19, x19, #SZ_PM_SUB_RES
    sub x20, x20, #1
    b Lsrf_l
Lsrf_d:
    b _pm_ep_22
Lsrf_e:
    ret

.globl _pm_subagent_run_demo
.p2align 2
_pm_subagent_run_demo:
    cbz x0, Lsrd_z
    cbnz x3, Lsrd_go
Lsrd_z:
    mov x0, #0
    ret
Lsrd_go:
    mov x9, x30
    bl _pm_pro_28m
    mov x23, x4
    mov x24, x5
    mov x0, x22
    mov x1, #SZ_PM_SUB_SPEC
    bl _calloc
    mov x25, x0
    mov x0, x22
    mov x1, #SZ_PM_SUB_RES
    bl _calloc
    mov x26, x0
    mov x6, x25
    mov x27, #0
Lsrd_in:
    str w27, [x6, #OFF_SSPEC_ID]
    stp x21, x20, [x6, #OFF_SSPEC_PROMPT]
    str x23, [x6, #OFF_SSPEC_SFN]
    add x6, x6, #SZ_PM_SUB_SPEC
    add x27, x27, #1
    cmp x27, x22
    b.lo Lsrd_in
    bl _pm_cntvct
    mov x28, x0
    mov x0, x19
    mov x1, x25
    mov x2, x22
    mov x3, x22
    mov x4, #0
    mov x5, x26
    bl _pm_subagent_run_batch
    cbz x24, Lsrd_cn
    bl _pm_cntvct
    sub x0, x0, x28
    bl _pm_ticks_to_ms
    str d0, [x24]
Lsrd_cn:
    mov x27, x26
    mov x1, x22
    mov x28, #0
Lsrd_cl:
    add x0, x27, #OFF_SRES_STATUS
    ldar w0, [x0]
    cmp w0, #2
    cinc x28, x28, eq
    add x27, x27, #SZ_PM_SUB_RES
    subs x1, x1, #1
    b.ne Lsrd_cl
    mov x0, x26
    mov x1, x22
    bl _pm_subagent_results_free
    mov x0, x25
    bl _free
    mov x0, x26
    bl _free
    mov x0, x28
    b _pm_ep_28

.globl _pm_agent_bind_subagent_tool
.p2align 2
_pm_agent_bind_subagent_tool:
    cbz x0, Labst_e
    mov x9, x30
    bl _pm_pro_22m
    add x2, x19, #0x2000
    ldr x21, [x2, #(OFF_AG_TOOLS + OFF_TREG_COUNT - 0x2000)]
    add x22, x19, #(OFF_AG_TOOLS + OFF_TREG_TOOLS)
Labst_l:
    cbz x21, Labst_d
    ldr x0, [x22, #OFF_TDEF_NAME]
    cbz x0, Labst_n
    mov x1, x0
    mov w0, #(Ls_sub - l_s)
    bl l_sptr
    bl _strcmp
    cbnz w0, Labst_n
    str x20, [x22, #OFF_TDEF_UDATA]
    b Labst_d
Labst_n:
    add x22, x22, #SZ_PM_TOOL_DEF
    sub x21, x21, #1
    b Labst_l
Labst_d:
    b _pm_ep_22
Labst_e:
    ret

.globl _pm_exec_subagent_tool
.p2align 2
_pm_exec_subagent_tool:
    mov x9, x30
    bl _pm_pro_28m
    mov x19, x8
    mov x23, x6
    mov x24, #0
    mov x25, #0
    mov x26, #0
    sub sp, sp, #96
    mov x0, sp
    mov x1, #96
    bl _pm_zero
    cbz x20, Lest_ms
    mov w0, #(Ls_tasks - l_s)
    bl l_sptr
    mov x1, x0
    mov x0, x20
    bl _pm_json_obj_get
    cbz x0, Lest_sg
    ldr w1, [x0, #OFF_JVAL_TYPE]
    cmp w1, #4
    b.ne Lest_sg
    ldp x26, x27, [x0, #OFF_JVAL_ARR_ITEMS]
    cbz x27, Lest_sg
    mov x0, x27
    mov x1, #SZ_PM_SUB_SPEC
    bl _calloc
    mov x25, x0
Lest_al:
    ldr x0, [x26], #8
    add x1, x25, x24, lsl #6
    bl l_parse_sub_item
    add x24, x24, w0, uxtw
    subs x27, x27, #1
    b.ne Lest_al
    mov x26, #0
    cbnz x24, Lest_ht
    mov x0, x25
    bl _free
    mov x25, #0
Lest_sg:
    mov x0, #1
    mov x1, #SZ_PM_SUB_SPEC
    bl _calloc
    mov x25, x0
    mov x0, x20
    mov x1, x25
    bl l_parse_sub_item
    cbnz w0, Lest_sg_ok
    mov x0, x25
    bl _free
    mov x25, #0
    b Lest_ms
Lest_sg_ok:
    mov x24, #1
Lest_ht:
    mov x0, x20
    mov w1, #(Ls_model - l_s)
    bl l_jdup_ne
    str x0, [sp, #40]
    mov x0, x20
    mov w1, #(Ls_system - l_s)
    bl l_jdup_ne
    str x0, [sp, #48]
    mov w0, #(Ls_mc - l_s)
    bl l_sptr
    mov x1, x0
    mov x0, x20
    mov x2, sp
    bl _pm_json_get_num
    mov x20, x24
    cbz w0, Lest_cm
    ldr d0, [sp]
    fcvtzu x20, d0
Lest_cm:
    cmp x20, #1
    mov x0, #1
    csel x20, x0, x20, lo
    cmp x20, #64
    mov x0, #64
    csel x20, x0, x20, hi
    cbz x23, Lest_mk
    ldr x0, [x23, #OFF_STCTX_SFN]
    cbz x0, Lest_mk
    ldr x1, [x23, #OFF_STCTX_SCTX]
    stp x0, x1, [sp, #72]
    ldp x2, x3, [sp, #40]
    orr x4, x2, x3
    cbz x4, Lest_pc
    ldr x28, [x23, #OFF_STCTX_PCFG]
    cbz x28, Lest_pc
    mov x0, #SZ_PM_PROV_CFG
    bl _malloc
    cbz x0, Lest_pc
    str x0, [sp, #56]
    mov x1, x28
    mov x2, #SZ_PM_PROV_CFG
    bl _memcpy
    ldp x1, x2, [sp, #40]
    cbz x1, Lest_os
    str x1, [x0, #OFF_PCFG_MODEL]
Lest_os:
    cbz x2, Lest_op
    str x2, [x0, #OFF_PCFG_SYS]
Lest_op:
    str x0, [sp, #80]
    b Lest_pc
Lest_mk:
    adrp x0, _pm_default_mock_stream@GOTPAGE
    ldr x0, [x0, _pm_default_mock_stream@GOTPAGEOFF]
    stp x0, xzr, [sp, #72]
Lest_pc:
    cbz x23, Lest_mp
    ldr x27, [x23, #OFF_STCTX_POOL]
    cbnz x27, Lest_rs
Lest_mp:
    cmp x24, #8
    mov x0, #8
    csel x0, x0, x24, hi
    bl _pm_subagent_pool_create
    cbz x0, Lest_pe
    mov x27, x0
    mov x1, #1
    str x1, [sp, #64]
Lest_rs:
    mov x0, x24
    mov x1, #SZ_PM_SUB_RES
    bl _calloc
    mov x26, x0
    cbnz x21, Lest_fi
    mov w0, #(Ls_dot - l_s)
    bl l_sptr
    mov x21, x0
Lest_fi:
    ldp x2, x3, [sp, #72]
    mov x0, x25
    mov x1, #0
Lest_fl:
    str w1, [x0, #OFF_SSPEC_ID]
    str x21, [x0, #OFF_SSPEC_CWD]
    stp x2, x3, [x0, #OFF_SSPEC_SFN]
    add x0, x0, #SZ_PM_SUB_SPEC
    add x1, x1, #1
    cmp x1, x24
    b.lo Lest_fl
    mov x0, x27
    mov x1, x25
    mov x2, x24
    mov x3, x20
    mov x4, x22
    mov x5, x26
    bl _pm_subagent_run_batch
    add x0, sp, #16
    mov x1, #512
    bl _pm_buf_init
    add x0, sp, #16
    mov w1, #0x5b
    bl _pm_buf_append_char
    mov x20, #0
    mov x21, x26
    mov x23, #0
Lest_fm:
    cbz x23, Lest_fo
    add x0, sp, #16
    mov w1, #0x2c
    bl _pm_buf_append_char
Lest_fo:
    add x0, x21, #OFF_SRES_STATUS
    ldar w28, [x0]
    cmp w28, #2
    cinc x20, x20, eq
    cmp w28, #5
    mov w1, #3
    csel w28, w28, w1, lo
    mov w0, #(Ls_st_offs - l_s)
    bl l_sptr
    ldrb w2, [x0, x28]
    add x2, x0, x2
    ldr w1, [x21, #OFF_SRES_ID]
    stp x1, x2, [sp]
    mov w0, #(Ls_j1 - l_s)
    bl l_sptr
    mov x1, x0
    add x0, sp, #16
    bl _pm_buf_append_fmt
    ldp x1, x2, [x21, #OFF_SRES_OUT]
    cbnz x1, Lest_ou
    mov x2, #0
Lest_ou:
    add x0, sp, #16
    bl _pm_buf_append_json_str
    ldr x28, [x21, #OFF_SRES_ERR]
    cbz x28, Lest_ft
    mov w0, #(Ls_je - l_s)
    bl l_sptr
    mov x1, x0
    add x0, sp, #16
    bl _pm_buf_append_cstr
    mov x0, x28
    bl _strlen
    mov x2, x0
    add x0, sp, #16
    mov x1, x28
    bl _pm_buf_append_json_str
Lest_ft:
    ldr w1, [x21, #OFF_SRES_TURNS]
    ldr w2, [x21, #OFF_SRES_TCALLS]
    stp x1, x2, [sp]
    mov w0, #(Ls_j2 - l_s)
    bl l_sptr
    mov x1, x0
    add x0, sp, #16
    bl _pm_buf_append_fmt
    add x21, x21, #SZ_PM_SUB_RES
    add x23, x23, #1
    cmp x23, x24
    b.lo Lest_fm
    add x0, sp, #16
    mov w1, #0x5d
    bl _pm_buf_append_char
    mov x0, x22
    bl l_aborted
    cbz w0, Lest_ok
    cbnz x20, Lest_ok
    mov w0, #(Ls_aborted - l_s)
    b Lest_er
Lest_ok:
    mov x8, x19
    ldp x0, x1, [sp, #16]
    bl _pm_tool_result_ok
    b Lest_cl
Lest_ms:
    mov w0, #(Ls_missing - l_s)
    b Lest_er
Lest_pe:
    mov w0, #(Ls_pool_err - l_s)
Lest_er:
    bl l_sptr
    mov x8, x19
    bl _pm_tool_result_err
Lest_cl:
    add x0, sp, #16
    bl _pm_buf_free
    cbz x26, Lest_cs
    mov x0, x26
    mov x1, x24
    bl _pm_subagent_results_free
    mov x0, x26
    bl _free
Lest_cs:
    cbz x25, Lest_cp
    mov x28, x25
Lest_sl:
    cbz x24, Lest_sf
    ldr x0, [x28, #OFF_SSPEC_PROMPT]
    bl _free
    ldr x0, [x28, #OFF_SSPEC_NAME]
    bl _free
    add x28, x28, #SZ_PM_SUB_SPEC
    sub x24, x24, #1
    b Lest_sl
Lest_sf:
    mov x0, x25
    bl _free
Lest_cp:
    ldr x0, [sp, #64]
    cbz x0, Lest_cf
    mov x0, x27
    bl _pm_subagent_pool_destroy
Lest_cf:
    ldr x0, [sp, #56]
    bl _free
    ldr x0, [sp, #48]
    bl _free
    ldr x0, [sp, #40]
    bl _free
    b _pm_ep_28

.section __TEXT,__const
l_s:
    .asciz ""
Ls_missing:
    .asciz "Missing task or tasks"
Ls_tasks:
    .asciz "tasks"
Ls_task:
    .asciz "task"
Ls_prompt:
    .asciz "prompt"
Ls_name:
    .asciz "name"
Ls_model:
    .asciz "model"
Ls_system:
    .asciz "system"
Ls_aborted:
    .asciz "Operation aborted"
Ls_pool_err:
    .asciz "Failed to create subagent pool"
Ls_dot:
    .asciz "."
Ls_fail:
    .asciz "subagent failed"
Ls_sub:
    .asciz "subagent"
Ls_mc:
    .asciz "max_concurrency"
Ls_j1:
    .asciz "{\"id\":%u,\"status\":\"%s\",\"output\":"
Ls_je:
    .asciz ",\"error\":"
Ls_j2:
    .asciz ",\"turns\":%u,\"toolCalls\":%u}"
Ls_st_offs:
    .byte 5, 13, 21, 31, 38
    .asciz "pending"
    .asciz "running"
    .asciz "completed"
    .asciz "failed"
    .asciz "aborted"

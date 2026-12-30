.include "pm_asm_abi.inc"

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

.equ AS_EMPTY, 0
.equ AS_DOT, 1
.equ AS_EMPTY_OBJ, 3
.equ AS_MOCK, 6
.equ AS_ABORTED, 20
.equ AS_INV_JSON, 38
.equ AS_BLOCKED, 66
.equ AS_FMT_SKIP, 79
.equ AS_FMT_NF, 117
.equ AS_FMT_MARG, 135

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.p2align 2
l_sptr:
    adrp x9, l_astr@PAGE
    add x9, x9, l_astr@PAGEOFF
    add x0, x9, w0, uxtw
    ret

.p2align 2
l_dup_opt:
    cbz x0, Ldo_n
    b _strdup
Ldo_n:
    ret

.p2align 2
l_dup_empty:
    cbnz x0, Lde_g
    adrp x0, l_astr@PAGE
    add x0, x0, l_astr@PAGEOFF
Lde_g:
    b _strdup

.p2align 2
l_dup_str_len:
    mov x9, x30
    bl _pm_pro_20m
    bl l_dup_empty
    mov x19, x0
    bl _strlen
    stp x19, x0, [x20]
    b _pm_ep_20

.p2align 2
l_make_msg:
    mov x9, x30
    bl _pm_pro_24m
    mov x23, x8
    mov x0, x23
    mov x1, #SZ_PM_MSG
    bl _pm_zero
    str w19, [x23, #OFF_MSG_ROLE]
    str w21, [x23, #OFF_MSG_STOP]
    mov x0, x20
    add x1, x23, #OFF_MSG_TEXT
    bl l_dup_str_len
    bl _pm_now_ms
    str x0, [x23, #OFF_MSG_TS]
    b _pm_ep_24

.globl _pm_msg_system
.p2align 2
_pm_msg_system:
    mov x1, x0
    mov w0, #0
    mov w2, #0
    b l_make_msg

.globl _pm_msg_user
.p2align 2
_pm_msg_user:
    mov x1, x0
    mov w0, #1
    mov w2, #0
    b l_make_msg

.globl _pm_msg_assistant
.p2align 2
_pm_msg_assistant:
    mov w2, w1
    mov x1, x0
    mov w0, #2
    b l_make_msg

.globl _pm_msg_add_tool_call
.p2align 2
_pm_msg_add_tool_call:
    mov x9, x30
    bl _pm_pro_24m
    ldr x23, [x19, #OFF_MSG_TC_CNT]
    add x1, x23, #1
    str x1, [x19, #OFF_MSG_TC_CNT]
    lsl x1, x1, #5
    ldr x0, [x19, #OFF_MSG_TCS]
    bl _realloc
    str x0, [x19, #OFF_MSG_TCS]
    add x24, x0, x23, lsl #5
    mov x0, x20
    bl l_dup_empty
    str x0, [x24, #OFF_TC_ID]
    mov x0, x21
    bl l_dup_empty
    str x0, [x24, #OFF_TC_NAME]
    cbnz x22, Lmatc_a
    mov w0, #AS_EMPTY_OBJ
    bl l_sptr
    mov x22, x0
Lmatc_a:
    mov x0, x22
    add x1, x24, #OFF_TC_ARGS
    bl l_dup_str_len
    b _pm_ep_24

.p2align 2
l_clone_str_list:
    cbz x1, Lcsl_e
    mov x9, x30
    bl _pm_pro_24m
    mov x0, x20
    mov x1, #8
    bl _calloc
    mov x21, x0
    mov x22, x0
Lcsl_lp:
    ldr x0, [x19], #8
    bl _strdup
    str x0, [x22], #8
    subs x20, x20, #1
    b.ne Lcsl_lp
    mov x0, x21
    b _pm_ep_24
Lcsl_e:
    mov x0, #0
    ret

.p2align 2
l_free_str_list:
    mov x9, x30
    bl _pm_pro_22m
    mov x21, x19
Lfsl_lp:
    cbz x20, Lfsl_dn
    ldr x0, [x21], #8
    bl _free
    sub x20, x20, #1
    b Lfsl_lp
Lfsl_dn:
    mov x0, x19
    bl _free
    b _pm_ep_22

.p2align 2
l_free_msgs:
    mov x9, x30
    bl _pm_pro_22m
    mov x22, x19
Lfm_lp:
    cbz x20, Lfm_dn
    mov x0, x22
    bl _pm_msg_free
    add x22, x22, #SZ_PM_MSG
    sub x20, x20, #1
    b Lfm_lp
Lfm_dn:
    cbz w21, Lfm_end
    mov x0, x19
    bl _free
Lfm_end:
    b _pm_ep_22

.globl _pm_msg_clone
.p2align 2
_pm_msg_clone:
    mov x9, x30
    bl _pm_pro_24m
    mov x20, x19
    mov x19, x8
    mov x0, x19
    mov x1, x20
    mov x2, #SZ_PM_MSG
    bl _memcpy
    ldp x0, x1, [x20, #OFF_MSG_TEXT]
    cbz x0, Lmc_nt
    bl _strndup
Lmc_nt:
    str x0, [x19, #OFF_MSG_TEXT]
    ldr x0, [x20, #OFF_MSG_TCID]
    bl l_dup_opt
    str x0, [x19, #OFF_MSG_TCID]
    ldr x0, [x20, #OFF_MSG_TNAME]
    bl l_dup_opt
    str x0, [x19, #OFF_MSG_TNAME]
    ldr x0, [x20, #OFF_MSG_ERRMSG]
    bl l_dup_opt
    str x0, [x19, #OFF_MSG_ERRMSG]
    str xzr, [x19, #OFF_MSG_TCS]
    ldp x23, x21, [x20, #OFF_MSG_TCS]
    cbz x21, Lmc_ntc
    mov x0, x21
    mov x1, #SZ_PM_TOOL_CALL
    bl _calloc
    str x0, [x19, #OFF_MSG_TCS]
    mov x22, x0
Lmc_tcl:
    ldr x0, [x23, #OFF_TC_ID]
    bl _strdup
    str x0, [x22, #OFF_TC_ID]
    ldr x0, [x23, #OFF_TC_NAME]
    bl _strdup
    str x0, [x22, #OFF_TC_NAME]
    ldp x0, x1, [x23, #OFF_TC_ARGS]
    str x1, [x22, #OFF_TC_ARGS_LEN]
    bl _strndup
    str x0, [x22, #OFF_TC_ARGS]
    add x22, x22, #SZ_PM_TOOL_CALL
    add x23, x23, #SZ_PM_TOOL_CALL
    subs x21, x21, #1
    b.ne Lmc_tcl
Lmc_ntc:
    ldp x0, x1, [x20, #OFF_MSG_TADD]
    bl l_clone_str_list
    str x0, [x19, #OFF_MSG_TADD]
    ldp x0, x1, [x20, #OFF_MSG_TREM]
    bl l_clone_str_list
    str x0, [x19, #OFF_MSG_TREM]
    b _pm_ep_24

.globl _pm_msg_free
.p2align 2
_pm_msg_free:
    mov x9, x30
    bl _pm_pro_22m
    ldr x0, [x19, #OFF_MSG_TEXT]
    bl _free
    ldr x0, [x19, #OFF_MSG_TCID]
    bl _free
    ldr x0, [x19, #OFF_MSG_TNAME]
    bl _free
    ldr x0, [x19, #OFF_MSG_ERRMSG]
    bl _free
    ldp x21, x20, [x19, #OFF_MSG_TCS]
    cbz x20, Lmf_tcd
Lmf_tcl:
    ldr x0, [x21, #OFF_TC_ID]
    bl _free
    ldr x0, [x21, #OFF_TC_NAME]
    bl _free
    ldr x0, [x21, #OFF_TC_ARGS]
    bl _free
    add x21, x21, #SZ_PM_TOOL_CALL
    subs x20, x20, #1
    b.ne Lmf_tcl
Lmf_tcd:
    ldr x0, [x19, #OFF_MSG_TCS]
    bl _free
    ldp x0, x1, [x19, #OFF_MSG_TADD]
    bl l_free_str_list
    ldp x0, x1, [x19, #OFF_MSG_TREM]
    bl l_free_str_list
    mov x0, x19
    mov x1, #SZ_PM_MSG
    bl _pm_zero
    b _pm_ep_22

.p2align 2
l_emit_event:
    mov x9, x30
    bl _pm_pro_22m
    add x22, x19, #0x2000
    mov x21, #0
Lee_lp:
    ldr x2, [x22, #(OFF_AG_LCNT - 0x2000)]
    cmp x21, x2
    b.hs Lee_dn
    add x3, x22, #(OFF_AG_LINS - 0x2000)
    ldr x3, [x3, x21, lsl #3]
    cbz x3, Lee_nx
    add x4, x22, #(OFF_AG_LCTXS - 0x2000)
    ldr x2, [x4, x21, lsl #3]
    add x1, x22, #(OFF_AG_SIG - 0x2000)
    mov x0, x20
    blr x3
Lee_nx:
    add x21, x21, #1
    b Lee_lp
Lee_dn:
    b _pm_ep_22

.p2align 2
l_emit_msg_ev:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #80
    mov x0, sp
    mov x1, #80
    bl _pm_zero
    str w20, [sp, #OFF_EV_TYPE]
    str x21, [sp, #OFF_EV_MSG]
    str x22, [sp, #OFF_EV_DELTA]
    mov x0, x19
    mov x1, sp
    bl l_emit_event
    b _pm_ep_22

.p2align 2
l_emit_simple:
    mov x3, #0
    b l_emit_msg_ev

.p2align 2
l_emit19:
    mov x0, x19
    b l_emit_simple

.p2align 2
l_emit_tool_ev:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #80
    mov x0, sp
    mov x1, #80
    bl _pm_zero
    str w20, [sp, #OFF_EV_TYPE]
    ldp x4, x5, [x21, #OFF_TC_ID]
    stp x4, x5, [sp, #OFF_EV_TCID]
    cbz x22, Lete_go
    str x22, [sp, #OFF_EV_TRES]
    cmp w20, #9
    b.ne Lete_go
    ldrb w4, [x22, #OFF_TRES_IS_ERR]
    strb w4, [sp, #OFF_EV_IS_ERR]
    ldr x4, [x22, #OFF_TRES_DUR]
    str x4, [sp, #OFF_EV_DUR]
    ldrb w4, [x22, #OFF_TRES_HAS_DUR]
    strb w4, [sp, #OFF_EV_HAS_DUR]
Lete_go:
    mov x0, x19
    mov x1, sp
    bl l_emit_event
    b _pm_ep_22

.p2align 2
l_msg_vec_push:
    mov x9, x30
    bl _pm_pro_22m
    ldp x8, x9, [x19, #8]
    cmp x8, x9
    b.ne Lmvp_st
    lsl x9, x9, #1
    cbnz x9, Lmvp_re
    mov x9, x21
Lmvp_re:
    mov x21, x9
    mov x1, #SZ_PM_MSG
    mul x1, x21, x1
    ldr x0, [x19]
    bl _realloc
    str x0, [x19]
    str x21, [x19, #16]
Lmvp_st:
    ldp x0, x8, [x19]
    mov x9, #SZ_PM_MSG
    madd x0, x8, x9, x0
    add x8, x8, #1
    str x8, [x19, #8]
    mov x1, x20
    mov x2, #SZ_PM_MSG
    bl _memcpy
    b _pm_ep_22

.p2align 2
l_agent_push_msg:
    add x0, x0, #0x2000
    add x0, x0, #(OFF_AG_MSGS - 0x2000)
    mov x2, #16
    b l_msg_vec_push

.p2align 2
l_push_and_emit_msg:
    mov x9, x30
    bl _pm_pro_20m
    bl l_agent_push_msg
    mov x20, x0
    mov w1, #4
    mov x2, x20
    bl l_emit19
    mov w1, #6
    mov x2, x20
    bl l_emit19
    b _pm_ep_20

.p2align 2
l_drain_q:
    add x9, x0, #0x2000
    add x9, x9, #(OFF_AG_SQ - 0x2000)
    mov w10, #24
    madd x9, x1, x10, x9
    ldr x8, [x9, #8]
    cbnz x8, Ldq_go
    str xzr, [x2]
    mov x0, #0
    ret
Ldq_go:
    add x10, x0, #OFF_ACFG_SMODE
    ldr w3, [x10, x1, lsl #2]
    mov x0, x9
    mov x1, x2
    mov x2, x3
    mov x9, x30
    bl _pm_pro_24m
    ldr x23, [x19, #8]
    cmp w21, #1
    mov x9, #1
    csel x22, x23, x9, eq
    mov x9, #SZ_PM_MSG
    mul x24, x22, x9
    mov x0, x24
    bl _malloc
    mov x21, x0
    ldr x1, [x19]
    mov x2, x24
    bl _memcpy
    sub x10, x23, x22
    str x10, [x19, #8]
    cbz x10, Ldq_nm
    ldr x0, [x19]
    add x1, x0, x24
    mov x9, #SZ_PM_MSG
    mul x2, x10, x9
    bl _memmove
Ldq_nm:
    str x21, [x20]
    mov x0, x22
    b _pm_ep_24

.p2align 2
l_find_tool:
    mov x9, x30
    bl _pm_pro_20m
    mov x0, x20
    bl _strlen
    mov x2, x0
    add x0, x19, #OFF_AG_TOOLS
    mov x1, x20
    bl _pm_tool_registry_find
    b _pm_ep_20

.p2align 2
l_name_in_list:
    mov x9, x30
    bl _pm_pro_22m
Lnil_lp:
    cbz x20, Lnil_no
    ldr x0, [x19], #8
    mov x1, x21
    bl _strcmp
    cbz w0, Lnil_yes
    sub x20, x20, #1
    b Lnil_lp
Lnil_yes:
    mov w0, #1
    b _pm_ep_22
Lnil_no:
    mov w0, #0
    b _pm_ep_22

.p2align 2
l_push_str_item:
    mov x9, x30
    bl _pm_pro_22m
    ldr x22, [x20]
    add x1, x22, #1
    str x1, [x20]
    lsl x1, x1, #3
    ldr x0, [x19]
    bl _realloc
    str x0, [x19]
    mov x0, x21
    bl _strdup
    ldr x1, [x19]
    str x0, [x1, x22, lsl #3]
    b _pm_ep_22

.p2align 2
l_declare_tool_changes_if_needed:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #208
    add x20, x19, #0x2000
    stp xzr, xzr, [sp, #0]
    stp xzr, xzr, [sp, #16]
    ldr x21, [x20, #(OFF_AG_TOOLS + OFF_TREG_COUNT - 0x2000)]
    add x22, x19, #(OFF_AG_TOOLS + OFF_TREG_TOOLS)
Ldtc_al:
    cbz x21, Ldtc_ri
    ldr x23, [x22, #OFF_TDEF_NAME]
    ldr x0, [x20, #(OFF_AG_DECL - 0x2000)]
    ldr x1, [x20, #(OFF_AG_DECL_CNT - 0x2000)]
    mov x2, x23
    bl l_name_in_list
    cbnz w0, Ldtc_an
    add x0, sp, #0
    add x1, sp, #16
    mov x2, x23
    bl l_push_str_item
Ldtc_an:
    add x22, x22, #SZ_PM_TOOL_DEF
    sub x21, x21, #1
    b Ldtc_al
Ldtc_ri:
    ldr x21, [x20, #(OFF_AG_DECL_CNT - 0x2000)]
    ldr x22, [x20, #(OFF_AG_DECL - 0x2000)]
Ldtc_rl:
    cbz x21, Ldtc_chk
    ldr x23, [x22], #8
    mov x0, x19
    mov x1, x23
    bl l_find_tool
    cbnz x0, Ldtc_rn
    add x0, sp, #8
    add x1, sp, #24
    mov x2, x23
    bl l_push_str_item
Ldtc_rn:
    sub x21, x21, #1
    b Ldtc_rl
Ldtc_chk:
    ldp x0, x1, [sp, #16]
    orr x2, x0, x1
    cbz x2, Ldtc_dn
    add x8, sp, #32
    adrp x0, l_astr@PAGE
    add x0, x0, l_astr@PAGEOFF
    bl _pm_msg_system
    ldr x0, [sp, #0]
    ldr x1, [sp, #16]
    stp x0, x1, [sp, #(32 + OFF_MSG_TADD)]
    ldr x0, [sp, #8]
    ldr x1, [sp, #24]
    stp x0, x1, [sp, #(32 + OFF_MSG_TREM)]
    ldr x0, [x20, #(OFF_AG_DECL - 0x2000)]
    ldr x1, [x20, #(OFF_AG_DECL_CNT - 0x2000)]
    bl l_free_str_list
    ldr x21, [x20, #(OFF_AG_TOOLS + OFF_TREG_COUNT - 0x2000)]
    cmp x21, #0
    mov x0, #1
    csel x0, x21, x0, ne
    mov x1, #8
    bl _calloc
    str x0, [x20, #(OFF_AG_DECL - 0x2000)]
    str x21, [x20, #(OFF_AG_DECL_CNT - 0x2000)]
    mov x24, x0
    add x22, x19, #(OFF_AG_TOOLS + OFF_TREG_TOOLS)
Ldtc_cp:
    cbz x21, Ldtc_em
    ldr x0, [x22, #OFF_TDEF_NAME]
    bl _strdup
    str x0, [x24], #8
    add x22, x22, #SZ_PM_TOOL_DEF
    sub x21, x21, #1
    b Ldtc_cp
Ldtc_em:
    mov x0, x19
    add x1, sp, #32
    bl l_push_and_emit_msg
Ldtc_dn:
    b _pm_ep_24

.globl _pm_agent_init
.p2align 2
_pm_agent_init:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #176
    add x21, x19, #0x2000
    mov x1, #SZ_PM_AGENT
    bl _pm_zero
    cbz x20, Lai_nc
    mov x0, x19
    mov x1, x20
    mov x2, #SZ_PM_AGENT_CFG
    bl _memcpy
Lai_nc:
    ldr x0, [x19, #OFF_ACFG_CWD]
    cbnz x0, Lai_cwd
    mov w0, #AS_DOT
    bl l_sptr
    str x0, [x19, #OFF_ACFG_CWD]
Lai_cwd:
    ldr w0, [x19, #OFF_ACFG_TEXEC]
    cbnz w0, Lai_tx
    mov w0, #2
    str w0, [x19, #OFF_ACFG_TEXEC]
Lai_tx:
    add x0, x19, #OFF_AG_TOOLS
    bl _pm_tool_registry_init
    add x0, x21, #(OFF_AG_SIG - 0x2000)
    stlrb wzr, [x0]
    add x0, x21, #(OFF_AG_STREAMING - 0x2000)
    stlrb wzr, [x0]
    ldr x0, [x19, #OFF_ACFG_SYS]
    cbz x0, Lai_dn
    ldrb w1, [x0]
    cbz w1, Lai_dn
    mov x8, sp
    bl _pm_msg_system
    str xzr, [sp, #OFF_MSG_TS]
    mov x0, x19
    mov x1, sp
    bl l_agent_push_msg
Lai_dn:
    b _pm_ep_22

.globl _pm_agent_destroy
.p2align 2
_pm_agent_destroy:
    mov x9, x30
    bl _pm_pro_20m
    add x20, x19, #0x2000
    add x0, x19, #OFF_AG_TOOLS
    bl _pm_tool_registry_destroy
    ldp x0, x1, [x20, #(OFF_AG_MSGS - 0x2000)]
    mov w2, #1
    bl l_free_msgs
    mov x0, x19
    bl _pm_agent_clear_queues
    ldr x0, [x20, #(OFF_AG_SQ - 0x2000)]
    bl _free
    ldr x0, [x20, #(OFF_AG_FQ - 0x2000)]
    bl _free
    ldr x0, [x20, #(OFF_AG_DECL - 0x2000)]
    ldr x1, [x20, #(OFF_AG_DECL_CNT - 0x2000)]
    bl l_free_str_list
    ldr x0, [x20, #(OFF_AG_GATES - 0x2000)]
    ldr x1, [x20, #(OFF_AG_GATE_CNT - 0x2000)]
    bl l_free_str_list
    ldr x0, [x20, #(OFF_AG_ERRMSG - 0x2000)]
    bl _free
    mov x0, x19
    mov x1, #SZ_PM_AGENT
    bl _pm_zero
    b _pm_ep_20

.globl _pm_agent_subscribe
.p2align 2
_pm_agent_subscribe:
    add x3, x0, #0x2000
    ldr x4, [x3, #(OFF_AG_LCNT - 0x2000)]
    add x5, x3, #(OFF_AG_LINS - 0x2000)
    add x6, x3, #(OFF_AG_LCTXS - 0x2000)
    mov x7, #0
Las_lp:
    cmp x7, x4
    b.hs Las_use
    ldr x8, [x5, x7, lsl #3]
    cbz x8, Las_use
    add x7, x7, #1
    cmp x7, #16
    b.lo Las_lp
    mov w0, #-1
    ret
Las_use:
    str x1, [x5, x7, lsl #3]
    str x2, [x6, x7, lsl #3]
    cmp x7, x4
    b.lo Las_r
    add x8, x7, #1
    str x8, [x3, #(OFF_AG_LCNT - 0x2000)]
Las_r:
    mov w0, w7
    ret

.globl _pm_agent_unsubscribe
.p2align 2
_pm_agent_unsubscribe:
    tbnz w1, #31, Lau_r
    add x2, x0, #0x2000
    ldr x3, [x2, #(OFF_AG_LCNT - 0x2000)]
    sxtw x1, w1
    cmp x1, x3
    b.hs Lau_r
    add x4, x2, #(OFF_AG_LINS - 0x2000)
    str xzr, [x4, x1, lsl #3]
    add x5, x2, #(OFF_AG_LCTXS - 0x2000)
    str xzr, [x5, x1, lsl #3]
Lau_r:
    ret

.globl _pm_agent_steer
.p2align 2
_pm_agent_steer:
    add x0, x0, #0x2000
    add x0, x0, #(OFF_AG_SQ - 0x2000)
    mov x2, #8
    b l_msg_vec_push

.globl _pm_agent_follow_up
.p2align 2
_pm_agent_follow_up:
    add x0, x0, #0x2000
    add x0, x0, #(OFF_AG_FQ - 0x2000)
    mov x2, #8
    b l_msg_vec_push

.globl _pm_agent_clear_queues
.p2align 2
_pm_agent_clear_queues:
    mov x9, x30
    bl _pm_pro_20m
    add x20, x19, #0x2000
    ldp x0, x1, [x20, #(OFF_AG_SQ - 0x2000)]
    mov w2, #0
    bl l_free_msgs
    str xzr, [x20, #(OFF_AG_SQ_CNT - 0x2000)]
    ldp x0, x1, [x20, #(OFF_AG_FQ - 0x2000)]
    mov w2, #0
    bl l_free_msgs
    str xzr, [x20, #(OFF_AG_FQ_CNT - 0x2000)]
    b _pm_ep_20

.globl _pm_agent_abort
.p2align 2
_pm_agent_abort:
    add x1, x0, #0x2000
    add x1, x1, #(OFF_AG_SIG - 0x2000)
    mov w2, #1
    stlrb w2, [x1]
    ret

.globl _pm_agent_reset
.p2align 2
_pm_agent_reset:
    add x9, x0, #0x2000
    add x9, x9, #(OFF_AG_STREAMING - 0x2000)
    ldarb w9, [x9]
    cbz w9, Lar_ok
    mov w0, #-1
    ret
Lar_ok:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #176
    add x20, x19, #0x2000
    mov w21, #0
    ldp x0, x22, [x20, #(OFF_AG_MSGS - 0x2000)]
    cbz x22, Lar_nb
    ldr w1, [x0, #OFF_MSG_ROLE]
    cbnz w1, Lar_nb
    mov w21, #1
    mov x8, sp
    bl _pm_msg_clone
Lar_nb:
    ldr x0, [x20, #(OFF_AG_MSGS - 0x2000)]
    mov x1, x22
    mov w2, #0
    bl l_free_msgs
    str xzr, [x20, #(OFF_AG_MSG_CNT - 0x2000)]
    cbz w21, Lar_sp
    mov x0, x19
    mov x1, sp
    bl l_agent_push_msg
Lar_sp:
    ldr x0, [x20, #(OFF_AG_ERRMSG - 0x2000)]
    bl _free
    str xzr, [x20, #(OFF_AG_ERRMSG - 0x2000)]
    mov x0, x19
    bl _pm_agent_clear_queues
    mov w0, #0
    b _pm_ep_22

.p2align 2
l_opt_lock:
    cbz x0, Lol_r
    cbnz w1, Lol_l
    b _pthread_mutex_unlock
Lol_l:
    b _pthread_mutex_lock
Lol_r:
    ret

.p2align 2
l_guarded_tool_update:
    add x2, x1, #OFF_GATE_SETTLED
    ldarb w2, [x2]
    cbnz w2, Lgtu_r
    mov x9, x30
    bl _pm_pro_20m
    ldr x0, [x20, #OFF_GATE_LOCK]
    mov w1, #1
    bl l_opt_lock
    add x2, x20, #OFF_GATE_SETTLED
    ldarb w2, [x2]
    cbnz w2, Lgtu_u
    ldr x0, [x20, #OFF_GATE_AGENT]
    mov w1, #8
    ldr x2, [x20, #OFF_GATE_TC]
    mov x3, x19
    bl l_emit_tool_ev
Lgtu_u:
    ldr x0, [x20, #OFF_GATE_LOCK]
    mov w1, #0
    bl l_opt_lock
    b _pm_ep_20
Lgtu_r:
    ret

.p2align 2
l_prepare_one_call:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #304
    mov x0, x22
    mov x1, #SZ_PCALL
    bl _pm_zero
    stp x19, x20, [x22, #OFF_PC_AGENT]
    add x0, x22, #OFF_PC_ARENA
    mov w1, #65536
    bl _pm_arena_init
    cbz w21, Lpoc_ab
    mov w0, #AS_FMT_SKIP
    ldr x3, [x20, #OFF_TC_NAME]
    b Lpoc_ff
Lpoc_ab:
    add x28, x19, #0x2000
    add x28, x28, #(OFF_AG_SIG - 0x2000)
    ldarb w0, [x28]
    cbz w0, Lpoc_fn
    mov w0, #AS_ABORTED
    b Lpoc_sf0
Lpoc_fn:
    mov x0, x19
    ldr x1, [x20, #OFF_TC_NAME]
    bl l_find_tool
    mov x23, x0
    cbnz x23, Lpoc_ps
    ldr x2, [x19, #OFF_ACFG_MISS]
    cbz x2, Lpoc_nfd
    ldr x0, [x20, #OFF_TC_NAME]
    ldr x1, [x19, #OFF_ACFG_HCTX]
    blr x2
    cbnz x0, Lpoc_f0
Lpoc_nfd:
    mov w0, #AS_FMT_NF
    ldr x3, [x20, #OFF_TC_NAME]
    b Lpoc_ff
Lpoc_ps:
    str xzr, [sp, #272]
    add x0, x22, #OFF_PC_ARENA
    ldp x1, x2, [x20, #OFF_TC_ARGS]
    add x3, sp, #272
    bl _pm_json_parse
    mov x24, x0
    cbz x24, Lpoc_bj
    ldr w0, [x24, #OFF_JVAL_TYPE]
    cmp w0, #5
    b.eq Lpoc_pr
Lpoc_bj:
    ldr x0, [sp, #272]
    cbnz x0, Lpoc_f0
    mov w0, #AS_INV_JSON
    b Lpoc_sf0
Lpoc_pr:
    ldr x2, [x23, #OFF_TDEF_PREP]
    cbz x2, Lpoc_ri
    add x0, x22, #OFF_PC_ARENA
    mov x1, x24
    blr x2
    mov x24, x0
Lpoc_ri:
    ldr x25, [x23, #OFF_TDEF_REQ_CNT]
    add x26, x23, #OFF_TDEF_REQ
Lpoc_rl:
    cbz x25, Lpoc_bf
    ldr x27, [x26], #8
    mov x0, x24
    mov x1, x27
    bl _pm_json_obj_get
    cbnz x0, Lpoc_rn
    mov w0, #AS_FMT_MARG
    mov x3, x27
    b Lpoc_ff
Lpoc_rn:
    sub x25, x25, #1
    b Lpoc_rl
Lpoc_bf:
    ldr x4, [x19, #OFF_ACFG_BEFORE]
    cbz x4, Lpoc_ok
    add x8, sp, #280
    mov x0, x20
    mov x1, x24
    mov x2, x28
    ldr x3, [x19, #OFF_ACFG_HCTX]
    blr x4
    ldarb w0, [x28]
    ldrb w1, [sp, #(280 + OFF_BTR_BLOCK)]
    orr w2, w0, w1
    cbz w2, Lpoc_ok
    ldrb w28, [sp, #(280 + OFF_BTR_TERM)]
    cbz w0, Lpoc_br
    mov w0, #AS_ABORTED
    bl l_sptr
    b Lpoc_fl
Lpoc_br:
    ldr x0, [sp, #(280 + OFF_BTR_REASON)]
    cbnz x0, Lpoc_fl
    mov w0, #AS_BLOCKED
    bl l_sptr
    b Lpoc_fl
Lpoc_ok:
    str x23, [x22, #OFF_PC_TOOL]
    str x24, [x22, #OFF_PC_ARGS]
    b Lpoc_r
Lpoc_ff:
    str x3, [sp, #0]
    bl l_sptr
    mov x2, x0
    add x0, sp, #16
    mov x1, #256
    bl _snprintf
    add x0, sp, #16
    b Lpoc_f0
Lpoc_sf0:
    bl l_sptr
Lpoc_f0:
    mov w28, #0
Lpoc_fl:
    mov w1, #1
    strb w1, [x22, #OFF_PC_IMM]
    add x8, x22, #OFF_PC_RES
    bl _pm_tool_result_err
    strb w28, [x22, #(OFF_PC_RES + OFF_TRES_TERM)]
Lpoc_r:
    b _pm_ep_28

.p2align 2
l_execute_and_finalize_call:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #32
    ldr x20, [x19, #OFF_PC_AGENT]
    add x21, x20, #0x2000
    add x0, x21, #(OFF_AG_SIG - 0x2000)
    ldarb w0, [x0]
    cbz w0, Leaf_run
    mov w0, #AS_ABORTED
    bl l_sptr
    add x8, x19, #OFF_PC_RES
    bl _pm_tool_result_err
    b Leaf_em
Leaf_run:
    mov x0, #1
    mov x1, #SZ_GATE
    bl _calloc
    mov x22, x0
    ldr x0, [x19, #OFF_PC_TC]
    stp x20, x0, [x22, #OFF_GATE_AGENT]
    ldr x0, [x19, #OFF_PC_LOCK]
    str x0, [x22, #OFF_GATE_LOCK]
    mov w1, #1
    bl l_opt_lock
    ldr x23, [x21, #(OFF_AG_GATE_CNT - 0x2000)]
    add x1, x23, #1
    str x1, [x21, #(OFF_AG_GATE_CNT - 0x2000)]
    lsl x1, x1, #3
    ldr x0, [x21, #(OFF_AG_GATES - 0x2000)]
    bl _realloc
    str x0, [x21, #(OFF_AG_GATES - 0x2000)]
    str x22, [x0, x23, lsl #3]
    ldr x0, [x19, #OFF_PC_LOCK]
    mov w1, #0
    bl l_opt_lock
    bl _pm_cntvct
    mov x23, x0
    add x8, x19, #OFF_PC_RES
    ldr x9, [x19, #OFF_PC_TC]
    ldr x0, [x9, #OFF_TC_ID]
    ldr x1, [x19, #OFF_PC_ARGS]
    ldr x2, [x20, #OFF_ACFG_CWD]
    add x3, x21, #(OFF_AG_SIG - 0x2000)
    adrp x4, l_guarded_tool_update@PAGE
    add x4, x4, l_guarded_tool_update@PAGEOFF
    mov x5, x22
    ldr x9, [x19, #OFF_PC_TOOL]
    ldp x10, x6, [x9, #OFF_TDEF_EXEC]
    blr x10
    bl _pm_cntvct
    sub x23, x0, x23
    add x0, x22, #OFF_GATE_SETTLED
    mov w1, #1
    stlrb w1, [x0]
    mov x0, x23
    bl _pm_ticks_to_ms
    str d0, [x19, #(OFF_PC_RES + OFF_TRES_DUR)]
    mov w0, #1
    strb w0, [x19, #(OFF_PC_RES + OFF_TRES_HAS_DUR)]
    ldr x4, [x20, #OFF_ACFG_AFTER]
    cbz x4, Leaf_em
    mov x8, sp
    ldr x0, [x19, #OFF_PC_TC]
    add x1, x19, #OFF_PC_RES
    add x2, x21, #(OFF_AG_SIG - 0x2000)
    ldr x3, [x20, #OFF_ACFG_HCTX]
    blr x4
    ldrb w0, [sp, #OFF_ATR_OC]
    cbz w0, Leaf_ce
    ldr x0, [x19, #(OFF_PC_RES + OFF_TRES_TEXT)]
    bl _free
    ldr x0, [sp, #OFF_ATR_CONTENT]
    add x1, x19, #(OFF_PC_RES + OFF_TRES_TEXT)
    bl l_dup_str_len
Leaf_ce:
    ldrb w0, [sp, #OFF_ATR_OE]
    cbz w0, Leaf_ct
    ldrb w0, [sp, #OFF_ATR_IS_ERR]
    strb w0, [x19, #(OFF_PC_RES + OFF_TRES_IS_ERR)]
Leaf_ct:
    ldrb w0, [sp, #OFF_ATR_OT]
    cbz w0, Leaf_cu
    ldrb w0, [sp, #OFF_ATR_TERM]
    strb w0, [x19, #(OFF_PC_RES + OFF_TRES_TERM)]
Leaf_cu:
    ldrb w0, [sp, #OFF_ATR_OU]
    cbz w0, Leaf_em
    mov w0, #1
    strb w0, [x19, #(OFF_PC_RES + OFF_TRES_HAS_USAGE)]
    ldr x0, [sp, #OFF_ATR_UTOT]
    str x0, [x19, #(OFF_PC_RES + OFF_TRES_UTOT)]
Leaf_em:
    ldr x0, [x19, #OFF_PC_LOCK]
    mov w1, #1
    bl l_opt_lock
    mov x0, x20
    mov w1, #9
    ldr x2, [x19, #OFF_PC_TC]
    add x3, x19, #OFF_PC_RES
    bl l_emit_tool_ev
    ldr x0, [x19, #OFF_PC_LOCK]
    mov w1, #0
    bl l_opt_lock
    mov x0, #0
    b _pm_ep_24

.p2align 2
l_make_tool_result_msg:
    mov x9, x30
    bl _pm_pro_22m
    mov x21, x8
    mov x0, x21
    mov x1, #SZ_PM_MSG
    bl _pm_zero
    mov w0, #3
    str w0, [x21, #OFF_MSG_ROLE]
    ldr x0, [x19, #OFF_TC_ID]
    bl _strdup
    str x0, [x21, #OFF_MSG_TCID]
    ldr x0, [x19, #OFF_TC_NAME]
    bl _strdup
    str x0, [x21, #OFF_MSG_TNAME]
    ldp x0, x1, [x20, #OFF_TRES_TEXT]
    str x1, [x21, #OFF_MSG_TEXT_LEN]
    cbnz x0, Lmtr_ht
    adrp x0, l_astr@PAGE
    add x0, x0, l_astr@PAGEOFF
Lmtr_ht:
    bl _strndup
    str x0, [x21, #OFF_MSG_TEXT]
    ldrb w0, [x20, #OFF_TRES_IS_ERR]
    strb w0, [x21, #OFF_MSG_IS_ERR]
    ldr x0, [x20, #OFF_TRES_DUR]
    str x0, [x21, #OFF_MSG_DUR]
    ldrb w0, [x20, #OFF_TRES_HAS_DUR]
    strb w0, [x21, #OFF_MSG_HAS_DUR]
    ldrb w0, [x20, #OFF_TRES_HAS_USAGE]
    cbz w0, Lmtr_ts
    ldr x0, [x20, #OFF_TRES_UTOT]
    str x0, [x21, #(OFF_MSG_USAGE + OFF_USG_TOT)]
Lmtr_ts:
    bl _pm_now_ms
    str x0, [x21, #OFF_MSG_TS]
    b _pm_ep_22

.p2align 2
l_on_stream_delta:
    mov x9, x30
    bl _pm_pro_22m
    ldr x22, [x21, #OFF_DCTX_PARTIAL]
    ldp x0, x1, [x22, #OFF_MSG_TEXT]
    add x1, x1, x20
    add x1, x1, #1
    bl _realloc
    cbz x0, Losd_dn
    str x0, [x22, #OFF_MSG_TEXT]
    ldr x3, [x22, #OFF_MSG_TEXT_LEN]
    add x0, x0, x3
    mov x1, x19
    mov x2, x20
    bl _memcpy
    ldp x0, x3, [x22, #OFF_MSG_TEXT]
    add x3, x3, x20
    str x3, [x22, #OFF_MSG_TEXT_LEN]
    strb wzr, [x0, x3]
    ldr x0, [x21, #OFF_DCTX_AGENT]
    mov w1, #5
    mov x2, x22
    mov x3, x19
    bl l_emit_msg_ev
Losd_dn:
    b _pm_ep_22

.p2align 2
l_run_loop_core:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #512
    mov w25, w20
    mov x26, x21
    mov x27, x22
    add x20, x19, #0x2000
    add x0, x20, #(OFF_AG_STREAMING - 0x2000)
    mov w1, #1
    stlrb w1, [x0]
    add x0, x20, #(OFF_AG_SIG - 0x2000)
    stlrb wzr, [x0]
    ldr x0, [x20, #(OFF_AG_ERRMSG - 0x2000)]
    bl _free
    str xzr, [x20, #(OFF_AG_ERRMSG - 0x2000)]
    mov w1, #0
    mov x2, #0
    bl l_emit19
    mov w1, #2
    mov x2, #0
    bl l_emit19
    mov x0, x19
    bl l_declare_tool_changes_if_needed
    cbz w25, Lrlc_id
Lrlc_il:
    cbz x27, Lrlc_id
    add x8, sp, #264
    mov x0, x26
    bl _pm_msg_clone
    mov x0, x19
    add x1, sp, #264
    bl l_push_and_emit_msg
    add x26, x26, #SZ_PM_MSG
    sub x27, x27, #1
    b Lrlc_il
Lrlc_id:
    mov x0, x19
    mov w1, #0
    mov x2, sp
    bl l_drain_q
    mov x21, x0
    mov w22, #1
    mov w23, #0
Lrlc_out:
    mov w24, #1
Lrlc_in:
    cbnz w24, Lrlc_ib
    cbz x21, Lrlc_ind
Lrlc_ib:
    cbnz w22, Lrlc_nf
    mov w1, #2
    mov x2, #0
    bl l_emit19
Lrlc_nf:
    mov w22, #0
    mov x0, x19
    bl l_declare_tool_changes_if_needed
    ldr x25, [sp, #0]
Lrlc_pl:
    cbz x21, Lrlc_pd
    mov x0, x19
    mov x1, x25
    bl l_push_and_emit_msg
    add x25, x25, #SZ_PM_MSG
    sub x21, x21, #1
    b Lrlc_pl
Lrlc_pd:
    ldr x0, [sp, #0]
    bl _free
    str xzr, [sp, #0]
    str xzr, [sp, #464]
    ldp x0, x1, [x20, #(OFF_AG_MSGS - 0x2000)]
    stp x0, x1, [sp, #472]
    ldp x2, x3, [x19, #OFF_ACFG_XFORM]
    orr x2, x2, x3
    cbnz x2, Lrlc_nc
Lrlc_cs:
    cbz x1, Lrlc_ds
    ldr w5, [x0, #OFF_MSG_ROLE]
    cmp w5, #4
    b.eq Lrlc_nc
    add x0, x0, #SZ_PM_MSG
    sub x1, x1, #1
    b Lrlc_cs
Lrlc_nc:
    ldr x26, [x20, #(OFF_AG_MSG_CNT - 0x2000)]
    cmp x26, #0
    mov x0, #1
    csel x0, x26, x0, ne
    mov x1, #SZ_PM_MSG
    bl _calloc
    mov x25, x0
    str x25, [sp, #464]
    mov x27, x25
    ldr x28, [x20, #(OFF_AG_MSGS - 0x2000)]
    mov x1, x26
Lrlc_cl:
    cbz x1, Lrlc_xf
    str x1, [sp, #480]
    mov x8, x27
    mov x0, x28
    bl _pm_msg_clone
    add x27, x27, #SZ_PM_MSG
    add x28, x28, #SZ_PM_MSG
    ldr x1, [sp, #480]
    sub x1, x1, #1
    b Lrlc_cl
Lrlc_xf:
    ldr x4, [x19, #OFF_ACFG_XFORM]
    cbz x4, Lrlc_fi
    mov x0, x25
    mov x1, x26
    add x2, x20, #(OFF_AG_SIG - 0x2000)
    ldr x3, [x19, #OFF_ACFG_HCTX]
    blr x4
    mov x28, x0
    cmp x28, x26
    b.hs Lrlc_xfd
    mov x2, #SZ_PM_MSG
    madd x0, x28, x2, x25
    sub x1, x26, x28
    mov w2, #0
    bl l_free_msgs
Lrlc_xfd:
    mov x26, x28
Lrlc_fi:
    mov x28, #0
    mov x27, #0
Lrlc_fl:
    cmp x27, x26
    b.hs Lrlc_fd
    mov x2, #SZ_PM_MSG
    madd x0, x27, x2, x25
    ldr x3, [x19, #OFF_ACFG_FILTER]
    cbz x3, Lrlc_fdef
    ldr x1, [x19, #OFF_ACFG_HCTX]
    blr x3
    b Lrlc_fck
Lrlc_fdef:
    ldr w0, [x0, #OFF_MSG_ROLE]
    cmp w0, #4
    cset w0, ne
Lrlc_fck:
    cbz w0, Lrlc_fdr
    cmp x28, x27
    b.eq Lrlc_fki
    mov x2, #SZ_PM_MSG
    madd x0, x28, x2, x25
    madd x1, x27, x2, x25
    bl _memcpy
Lrlc_fki:
    add x28, x28, #1
    b Lrlc_fnx
Lrlc_fdr:
    mov x2, #SZ_PM_MSG
    madd x0, x27, x2, x25
    bl _pm_msg_free
Lrlc_fnx:
    add x27, x27, #1
    b Lrlc_fl
Lrlc_fd:
    stp x25, x28, [sp, #472]
Lrlc_ds:
    add x8, sp, #96
    adrp x0, l_astr@PAGE
    add x0, x0, l_astr@PAGEOFF
    mov w1, #0
    bl _pm_msg_assistant
    mov w1, #4
    add x2, sp, #96
    bl l_emit19
    add x0, sp, #96
    stp x19, x0, [sp, #16]
    ldr x9, [x19, #OFF_ACFG_STREAM]
    cbz x9, Lrlc_mk
    add x8, sp, #264
    ldp x0, x1, [sp, #472]
    add x2, x20, #(OFF_AG_SIG - 0x2000)
    adrp x3, l_on_stream_delta@PAGE
    add x3, x3, l_on_stream_delta@PAGEOFF
    add x4, sp, #16
    ldr x5, [x19, #OFF_ACFG_SCTX]
    blr x9
    b Lrlc_as
Lrlc_mk:
    mov w0, #AS_MOCK
    bl l_sptr
    add x8, sp, #264
    mov w1, #0
    bl _pm_msg_assistant
Lrlc_as:
    ldr x0, [sp, #464]
    cbz x0, Lrlc_fp
    ldr x1, [sp, #480]
    mov w2, #1
    bl l_free_msgs
Lrlc_fp:
    add x0, sp, #96
    bl _pm_msg_free
    mov x0, x19
    add x1, sp, #264
    bl l_agent_push_msg
    mov x26, x0
    ldr x25, [x20, #(OFF_AG_MSG_CNT - 0x2000)]
    sub x25, x25, #1
    str x25, [sp, #8]
    mov w1, #6
    mov x2, x26
    bl l_emit19
    ldr w0, [x26, #OFF_MSG_STOP]
    cmp w0, #3
    b.eq Lrlc_se
    cmp w0, #4
    b.ne Lrlc_ct
Lrlc_se:
    ldr x0, [x26, #OFF_MSG_ERRMSG]
    cbz x0, Lrlc_eft
    ldr x0, [x20, #(OFF_AG_ERRMSG - 0x2000)]
    bl _free
    ldr x0, [x26, #OFF_MSG_ERRMSG]
    bl _strdup
    str x0, [x20, #(OFF_AG_ERRMSG - 0x2000)]
Lrlc_eft:
    ldr x4, [x19, #OFF_ACFG_FINISH]
    cbz x4, Lrlc_ete
    mov x0, x26
    mov x1, #0
    add x2, x20, #(OFF_AG_SIG - 0x2000)
    ldr x3, [x19, #OFF_ACFG_HCTX]
    blr x4
Lrlc_ete:
    mov w1, #3
    mov x2, x26
    bl l_emit19
    b Lrlc_dn
Lrlc_ct:
    ldp x28, x27, [x26, #OFF_MSG_TCS]
    str x27, [sp, #432]
    mov w24, #0
    cbz x27, Lrlc_te
    ldr w0, [x26, #OFF_MSG_STOP]
    cmp w0, #2
    cset w25, eq
    str w25, [sp, #448]
    ldr w1, [x19, #OFF_ACFG_TEXEC]
    cmp w1, #1
    cset w1, eq
    orr w25, w25, w1
    cmp x27, #1
    cset w1, eq
    orr w25, w25, w1
    cbnz w25, Lrlc_sd
    mov x26, x28
    mov x0, x27
Lrlc_ss:
    cbz x0, Lrlc_sd
    str x0, [sp, #440]
    mov x0, x19
    ldr x1, [x26, #OFF_TC_NAME]
    bl l_find_tool
    cbz x0, Lrlc_sn
    ldr w1, [x0, #OFF_TDEF_MODE]
    cmp w1, #1
    b.ne Lrlc_sn
    mov w25, #1
    b Lrlc_sd
Lrlc_sn:
    add x26, x26, #SZ_PM_TOOL_CALL
    ldr x0, [sp, #440]
    sub x0, x0, #1
    b Lrlc_ss
Lrlc_sd:
    str w25, [sp, #452]
    mov x0, x27
    mov x1, #SZ_PCALL
    bl _calloc
    str x0, [sp, #440]
    cbnz w25, Lrlc_nmi
    add x0, sp, #32
    mov x1, #0
    bl _pthread_mutex_init
Lrlc_nmi:
    ldr w0, [sp, #448]
    eor w0, w0, #1
    str w0, [sp, #456]
    ldr x25, [sp, #440]
    mov x26, x27
Lrlc_prl:
    mov x0, x19
    mov w1, #7
    mov x2, x28
    mov x3, #0
    bl l_emit_tool_ev
    mov x0, x19
    mov x1, x28
    ldr w2, [sp, #448]
    mov x3, x25
    bl l_prepare_one_call
    ldr w0, [sp, #452]
    cbnz w0, Lrlc_pim
    add x1, sp, #32
    str x1, [x25, #OFF_PC_LOCK]
Lrlc_pim:
    ldrb w0, [x25, #OFF_PC_IMM]
    cbz w0, Lrlc_psq
    mov x0, x19
    mov w1, #9
    mov x2, x28
    add x3, x25, #OFF_PC_RES
    bl l_emit_tool_ev
    b Lrlc_pnx
Lrlc_psq:
    ldr w0, [sp, #452]
    cbz w0, Lrlc_pnx
    mov x0, x25
    bl l_execute_and_finalize_call
Lrlc_pnx:
    add x25, x25, #SZ_PCALL
    add x28, x28, #SZ_PM_TOOL_CALL
    subs x26, x26, #1
    b.ne Lrlc_prl
    ldr w0, [sp, #452]
    cbnz w0, Lrlc_col
    ldr x25, [sp, #440]
    mov x26, x27
Lrlc_spl:
    ldrb w0, [x25, #OFF_PC_IMM]
    cbnz w0, Lrlc_spn
    add x0, x25, #OFF_PC_THREAD
    mov x1, #0
    adrp x2, l_execute_and_finalize_call@PAGE
    add x2, x2, l_execute_and_finalize_call@PAGEOFF
    mov x3, x25
    bl _pthread_create
    cbnz w0, Lrlc_sfb
    mov w0, #1
    strb w0, [x25, #OFF_PC_SPAWN]
    b Lrlc_spn
Lrlc_sfb:
    mov x0, x25
    bl l_execute_and_finalize_call
Lrlc_spn:
    add x25, x25, #SZ_PCALL
    subs x26, x26, #1
    b.ne Lrlc_spl
    ldr x25, [sp, #440]
    mov x26, x27
Lrlc_jnl:
    ldrb w0, [x25, #OFF_PC_SPAWN]
    cbz w0, Lrlc_jnn
    ldr x0, [x25, #OFF_PC_THREAD]
    mov x1, #0
    bl _pthread_join
Lrlc_jnn:
    add x25, x25, #SZ_PCALL
    subs x26, x26, #1
    b.ne Lrlc_jnl
    add x0, sp, #32
    bl _pthread_mutex_destroy
Lrlc_col:
    ldr x25, [sp, #440]
    mov x26, x27
Lrlc_cll:
    ldrb w0, [x25, #(OFF_PC_RES + OFF_TRES_TERM)]
    cbnz w0, Lrlc_kat
    str wzr, [sp, #456]
Lrlc_kat:
    add x8, sp, #264
    ldr x0, [x25, #OFF_PC_TC]
    add x1, x25, #OFF_PC_RES
    bl l_make_tool_result_msg
    mov x0, x19
    add x1, sp, #264
    bl l_push_and_emit_msg
    add x0, x25, #OFF_PC_RES
    bl _pm_tool_result_free
    add x0, x25, #OFF_PC_ARENA
    bl _pm_arena_destroy
    add x25, x25, #SZ_PCALL
    subs x26, x26, #1
    b.ne Lrlc_cll
    ldr w0, [sp, #456]
    eor w24, w0, #1
    ldr x0, [sp, #440]
    bl _free
Lrlc_te:
    ldr x0, [x20, #(OFF_AG_MSGS - 0x2000)]
    ldr x1, [sp, #8]
    mov x2, #SZ_PM_MSG
    madd x26, x1, x2, x0
    mov w25, #0
    ldr x4, [x19, #OFF_ACFG_FINISH]
    cbz x4, Lrlc_emte
    mov x0, x26
    ldr x1, [sp, #432]
    add x2, x20, #(OFF_AG_SIG - 0x2000)
    ldr x3, [x19, #OFF_ACFG_HCTX]
    blr x4
    mov w25, w0
Lrlc_emte:
    mov w1, #3
    mov x2, x26
    bl l_emit19
    cmp w25, #2
    b.eq Lrlc_dn
    cmp w25, #1
    cset w23, eq
    mov x0, x19
    mov w1, #0
    mov x2, sp
    bl l_drain_q
    mov x21, x0
    cbnz w24, Lrlc_cc
    cbz x21, Lrlc_in
Lrlc_cc:
    mov w23, #0
    b Lrlc_in
Lrlc_ind:
    mov x0, x19
    mov w1, #1
    mov x2, sp
    bl l_drain_q
    mov x21, x0
    cbnz x21, Lrlc_co
    cbz w23, Lrlc_dn
Lrlc_co:
    mov w23, #0
    b Lrlc_out
Lrlc_dn:
    mov w1, #1
    mov x2, #0
    bl l_emit19
    add x0, x20, #(OFF_AG_STREAMING - 0x2000)
    stlrb wzr, [x0]
    mov w0, #0
    b _pm_ep_28

.globl _pm_agent_prompt_messages
.p2align 2
_pm_agent_prompt_messages:
    add x9, x0, #0x2000
    add x9, x9, #(OFF_AG_STREAMING - 0x2000)
    ldarb w9, [x9]
    cbz w9, Lapm_run
    mov w0, #-1
    ret
Lapm_run:
    mov x3, x2
    mov x2, x1
    mov w1, #1
    b l_run_loop_core

.globl _pm_agent_prompt_text
.p2align 2
_pm_agent_prompt_text:
    mov x9, x30
    bl _pm_pro_20m
    sub sp, sp, #176
    mov x8, sp
    mov x0, x20
    bl _pm_msg_user
    mov x0, x19
    mov x1, sp
    mov x2, #1
    bl _pm_agent_prompt_messages
    mov w20, w0
    mov x0, sp
    bl _pm_msg_free
    mov w0, w20
    b _pm_ep_20

.globl _pm_agent_continue
.p2align 2
_pm_agent_continue:
    add x9, x0, #0x2000
    add x10, x9, #(OFF_AG_STREAMING - 0x2000)
    ldarb w10, [x10]
    cbz w10, Lac_nb
    mov w0, #-1
    ret
Lac_nb:
    ldp x11, x10, [x9, #(OFF_AG_MSGS - 0x2000)]
    cbnz x10, Lac_hm
    mov w0, #-2
    ret
Lac_hm:
    sub x10, x10, #1
    mov x12, #SZ_PM_MSG
    madd x11, x10, x12, x11
    ldr w10, [x11, #OFF_MSG_ROLE]
    cmp w10, #2
    b.eq Lac_aa
    mov w1, #0
    mov x2, #0
    mov x3, #0
    b l_run_loop_core
Lac_aa:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #16
    mov w1, #0
    mov x2, sp
    bl l_drain_q
    cbnz x0, Lac_gq
    mov x0, x19
    mov w1, #1
    mov x2, sp
    bl l_drain_q
    cbnz x0, Lac_gq
    mov w0, #-3
    b Lac_r
Lac_gq:
    mov x21, x0
    ldr x22, [sp, #0]
    mov x0, x19
    mov w1, #1
    mov x2, x22
    mov x3, x21
    bl l_run_loop_core
    mov w20, w0
    mov x0, x22
    mov x1, x21
    mov w2, #1
    bl l_free_msgs
    mov w0, w20
Lac_r:
    b _pm_ep_22

.section __TEXT,__const
l_astr:
    .asciz ""
    .asciz "."
    .asciz "{}"
    .asciz "mock response"
    .asciz "Operation aborted"
    .asciz "Invalid tool arguments JSON"
    .asciz "Tool blocked"
    .asciz "Tool \"%s\" skipped: output token limit"
    .asciz "Tool %s not found"
    .asciz "Missing required argument: %s"

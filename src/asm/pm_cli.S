.include "pm_asm_abi.inc"
.include "pm_common_defs.inc"

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.p2align 2
l_cpro:
    mov x11, x30
    bl _pm_pro_28m
    sub sp, sp, #384
    mov x28, x11
    bl _pm_str_base
    mov x27, x0
    ret x28

.p2align 2
l_live_sub_stream:
    adrp x5, Lg_sub_pcfg@PAGE
    ldr x5, [x5, Lg_sub_pcfg@PAGEOFF]
    b _pm_provider_stream

.p2align 2
l_json_event_printer:
    ldr w2, [x0, #OFF_EV_TYPE]
    cmp w2, #10
    b.hs Ljep_ret0
    mov x9, x30
    bl l_cpro
    mov w9, #CLI_EVNAMES
    add x23, x27, x9
    cbz w21, Ljep_ev0
Ljep_sk:
    ldrb w9, [x23], #1
    cbnz w9, Ljep_sk
    subs w21, w21, #1
    b.ne Ljep_sk
Ljep_ev0:
    mov x11, #-1
    stp x23, x11, [sp, #32]
    ldp x9, x10, [x19, #OFF_EV_TCID]
    stp x9, x11, [sp, #48]
    stp x10, x11, [sp, #64]
    ldr x9, [x19, #OFF_EV_MSG]
    cbz x9, Ljep_nm
    ldp x9, x10, [x9, #OFF_MSG_TEXT]
Ljep_nm:
    stp x9, x10, [sp, #80]
    mov x0, sp
    mov w1, #256
    bl _pm_buf_init
    mov w9, #CLI_EVKEYS
    add x21, x27, x9
    add x22, sp, #32
Ljep_fl:
    ldp x19, x24, [x22], #16
    cbz x19, Ljep_fnx
    mov x0, sp
    mov x1, x21
    bl _pm_buf_append_cstr
    tbz x24, #63, Ljep_fj
    mov x0, x19
    bl _strlen
    mov x24, x0
Ljep_fj:
    mov x0, sp
    mov x1, x19
    mov x2, x24
    bl _pm_buf_append_json_str
Ljep_fnx:
    ldrb w9, [x21], #1
    cbnz w9, Ljep_fnx
    ldrb w9, [x21]
    cmp w9, #0x7d
    b.ne Ljep_fl
    mov x0, sp
    mov x1, x21
    bl _pm_buf_append_cstr
    mov w0, #1
    ldp x1, x2, [sp, #OFF_BUF_DATA]
    bl _pm_write_all
    mov x0, sp
    bl _pm_buf_free
    b _pm_ep_28
Ljep_ret0:
    ret

.p2align 2
l_on_rpc_line:
    cbz x1, Lorl_ret0
    mov x9, x30
    bl l_cpro
    ldr x0, [x21, #8]
    bl _pm_arena_reset
    ldr x0, [x21, #8]
    mov x1, x19
    mov x2, x20
    mov x3, #0
    bl _pm_json_parse
    mov x19, x0
    cbz x19, Lorl_inv
    ldr w9, [x19, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lorl_inv
    mov x0, x19
    mov w1, #CLI_TYPE
    add x2, sp, #32
    bl _pm_jgs
    tbz w0, #0, Lorl_inv
    ldp x0, x1, [sp, #32]
    mov w2, #CLI_RPC
    bl _pm_str_table_match
    tbnz w0, #31, Lorl_unk
    mov x23, x2
    cbz w0, Lorl_pr
    cmp w0, #1
    b.eq Lorl_gs
    ldr x0, [x21]
    bl _pm_agent_abort
    b Lorl_ok
Lorl_pr:
    ldr x24, [x21, #16]
    ldr x10, [x24, #OFF_STCTX_POOL]
    cbnz x10, Lorl_pr_go
    mov x0, #0
    bl _pm_subagent_pool_create
    str x0, [x24, #OFF_STCTX_POOL]
Lorl_pr_go:
    stp xzr, xzr, [sp, #32]
    mov x0, x19
    mov w1, #CLI_MESSAGE
    add x2, sp, #32
    bl _pm_jgs
    ldp x0, x1, [sp, #32]
    add x9, x27, #CS_EMPTY
    cmp x0, #0
    csel x0, x0, x9, ne
    bl _strndup
    mov x19, x0
    ldr x0, [x21]
    mov x1, x19
    bl _pm_agent_prompt_text
    mov x0, x19
    bl _free
Lorl_ok:
    str x23, [sp]
    mov w0, #CLI_RPCOK
    b Lorl_emit
Lorl_gs:
    ldr x9, [x21]
    ldr x10, [x9, #OFF_AG_MSG_CNT]
    mov w11, #OFF_AG_STREAMING
    add x11, x9, x11
    ldarb w12, [x11]
    mov w13, #CLI_FALSE
    mov w14, #CLI_TRUE
    cmp w12, #0
    csel w13, w14, w13, ne
    add x13, x27, x13
    stp x10, x13, [sp]
    mov w0, #CLI_GSFULL
    b Lorl_emit
Lorl_inv:
    mov w0, #CLI_ERRINV
    b Lorl_emit
Lorl_unk:
    mov w0, #CLI_ERRUNK
Lorl_emit:
    add x1, x27, x0
    mov w0, #1
    bl _dprintf
    b _pm_ep_28
Lorl_ret0:
    ret

.globl _pm_default_mock_stream
.p2align 2
_pm_default_mock_stream:
    mov x9, x30
    bl l_cpro
    mov x23, x8
    mov x24, x4
    bl _pm_str_ensure
    mov w9, #CLI_MOCK_FMT
    add x2, x27, x9
    add x10, x2, #8
    cbz x20, Ldms_fmt
    sub x20, x20, #1
    mov w11, #SZ_PM_MSG
    madd x12, x20, x11, x19
    ldr x13, [x12, #OFF_MSG_TEXT]
    cmp x13, #0
    csel x10, x13, x10, ne
Ldms_fmt:
    mov w11, #220
    stp x11, x10, [sp]
    add x0, sp, #16
    mov w1, #260
    bl _snprintf
    cbz x22, Ldms_msg
    mov w1, w0
    add x0, sp, #16
    mov x2, x24
    blr x22
Ldms_msg:
    mov x8, x23
    add x0, sp, #16
    mov w1, #0
    bl _pm_msg_assistant
    b _pm_ep_28

.globl _pm_run_cli
.p2align 2
_pm_run_cli:
    mov x9, x30
    bl l_cpro
    sub sp, sp, #3, lsl #12
    .equ CLI_SKILL_PATH, 12288
    .equ CLI_SKILL_TEXT, 12296
    str xzr, [sp, #CLI_SKILL_PATH]
    str xzr, [sp, #CLI_SKILL_TEXT]
    bl _pm_str_ensure
    add x28, sp, #32
    mov x0, x28
    mov x1, #304
    bl _pm_zero
    add x19, x20, w19, sxtw #3
    add x20, x20, #8
Lcli_argl:
    cmp x20, x19
    b.hs Lcli_ad
    ldr x22, [x20], #8
    mov x0, x22
    mov w1, #CLI_FLAGS
    bl _pm_cstr_table_match
    tbnz w0, #31, Lcli_pos
    mov w9, #CLI_FOPS
    add x9, x27, x9
    ldrb w24, [x9, x0]
    ubfiz w25, w24, #2, #5
    lsr w24, w24, #5
    cbnz w24, Lcli_f1
    cmp w25, #8
    b.ne Lcli_vh
    bl _pm_catalog_global
    mov w1, #1
    bl _pm_catalog_print_models
    b Lcli_ret_rc
Lcli_vh:
    mov w1, #CLI_VER
    mov w2, #CLI_HELP
    cmp w25, #0
    csel w1, w2, w1, ne
    add x1, x27, x1
    mov w0, #1
    bl _dprintf
    b Lcli_ret_rc
Lcli_f1:
    cmp w24, #1
    b.ne Lcli_fval
    str w24, [x28, x25]
    b Lcli_argl
Lcli_fval:
    cmp x20, x19
    b.hs Lcli_argl
    ldr x0, [x20], #8
    cmp w24, #3
    b.lo Lcli_fstr
    b.hi Lcli_fenum
    bl _atol
Lcli_fstr:
    str x0, [x28, x25]
    cmp w25, #OFF_PCFG_KEYENV
    b.ne Lcli_argl
    ldrb w9, [x28, #OFF_PCFG_AFLAGS]
    orr w9, w9, #PM_AFLAG_CLI_ENV_V
    strb w9, [x28, #OFF_PCFG_AFLAGS]
    b Lcli_argl
Lcli_fenum:
    mov w1, #CLI_MODE
    bl _pm_cstr_table_match
    b Lcli_fstr
Lcli_pos:
    mov x0, x22
    mov w1, #CLI_SKILL_FLAG
    bl _pm_scmp
    cbnz w0, Lcli_plain
    ldr x9, [sp, #CLI_SKILL_PATH]
    cbnz x9, Lcli_skill_error
    cmp x20, x19
    b.hs Lcli_skill_error
    ldr x9, [x20], #8
    ldrb w10, [x9]
    cmp w10, #45
    b.eq Lcli_skill_error
    str x9, [sp, #CLI_SKILL_PATH]
    b Lcli_argl
Lcli_plain:
    ldrb w9, [x22]
    cmp w9, #0x2d
    b.eq Lcli_argl
    str x22, [x28, #96]
    b Lcli_argl
Lcli_skill_error:
    mov w0, #2
    mov w9, #CLI_SKILL_ERR
    add x1, x27, x9
    bl _dprintf
    mov w0, #2
    b Lcli_ret
Lcli_ad:
    ldr x0, [sp, #CLI_SKILL_PATH]
    cbz x0, Lcli_catalog
    ldr w9, [x28, #112]
    cbnz w9, Lcli_skill_error
    ldr w9, [x28, #80]
    cmp w9, #2
    b.eq Lcli_skill_error
    ldr x1, [x28, #96]
    bl _pm_skill_prompt
    cbz x0, Lcli_skill_error
    str x0, [sp, #CLI_SKILL_TEXT]
    str x0, [x28, #96]
Lcli_catalog:
    ldr w22, [x28, #124]
    cbnz w22, Lcli_nocat
    ldr x9, [x28, #OFF_PCFG_PNAME]
    ldr x10, [x28, #OFF_PCFG_MODEL]
    orr x9, x9, x10
    cbz x9, Lcli_nocat
    bl _pm_catalog_global
    mov x1, x28
    bl _pm_catalog_apply_cfg
Lcli_nocat:
    add x19, sp, #416
    mov x0, x19
    mov w1, #512
    bl _getcwd
    cbnz x0, Lcli_cwdo
    mov w9, #0x2e
    strh w9, [x19]
Lcli_cwdo:
    adrp x24, _pm_default_mock_stream@PAGE
    add x24, x24, _pm_default_mock_stream@PAGEOFF
    ldr w22, [x28, #124]
    ldr x21, [x28, #104]
    cbz x21, Lcli_chk_tui
    mov x0, #0
    bl _pm_subagent_pool_create
    mov x23, x0
    ldr x25, [x28, #96]
    mov w9, #CLI_TASK
    add x9, x27, x9
    cmp x25, #0
    csel x25, x25, x9, ne
    cbnz w22, Lcli_sub_go
    ldp x9, x10, [x28]
    ldp x11, x12, [x28, #16]
    orr x9, x9, x10
    orr x11, x11, x12
    orr x9, x9, x11
    ldr x10, [x28, #OFF_PCFG_PNAME]
    orr x9, x9, x10
    cbnz x9, Lcli_sub_live
    mov w9, #CLI_ENVS
    add x26, x27, x9
Lcli_envl:
    ldrb w9, [x26]
    cbz w9, Lcli_sub_go
    mov x0, x26
    bl _getenv
    cbz x0, Lcli_envsk
    ldrb w9, [x0]
    cbnz w9, Lcli_sub_live
Lcli_envsk:
    ldrb w9, [x26], #1
    cbnz w9, Lcli_envsk
    b Lcli_envl
Lcli_sub_live:
    adrp x9, Lg_sub_pcfg@PAGE
    str x28, [x9, Lg_sub_pcfg@PAGEOFF]
    adrp x24, l_live_sub_stream@PAGE
    add x24, x24, l_live_sub_stream@PAGEOFF
Lcli_sub_go:
    str xzr, [sp, #16]
    mov x0, x23
    mov x1, x19
    mov x2, x25
    mov x3, x21
    mov x4, x24
    add x5, sp, #16
    bl _pm_subagent_run_demo
    stp x21, x0, [sp]
    mov w0, #1
    mov w9, #CLI_SUBFMT
    add x1, x27, x9
    bl _dprintf
    mov x0, x23
    b Lcli_des_pool
Lcli_chk_tui:
    adrp x25, _pm_provider_stream@GOTPAGE
    ldr x25, [x25, _pm_provider_stream@GOTPAGEOFF]
    cmp w22, #0
    csel x25, x24, x25, ne
    csel x26, xzr, x28, ne
    ldr w21, [x28, #80]
    ldr w9, [x28, #112]
    cbnz w9, Lcli_go_tui
    ldr w9, [x28, #116]
    ldr x10, [x28, #96]
    orr x9, x9, x10
    cbnz x9, Lcli_mk_ag
    cmp w21, #2
    b.eq Lcli_mk_ag
    mov w0, #0
    bl _isatty
    cbz w0, Lcli_mk_ag
Lcli_go_tui:
    mov x0, x19
    mov w1, #0
    mov x2, x25
    mov x3, x26
    mov x4, #0
    bl _pm_tui_run_interactive_cfg
    b Lcli_ret
Lcli_mk_ag:
    add x23, sp, #3072
    add x20, x28, #168
    ldr x9, [x28, #OFF_PCFG_SYS]
    ldr x10, [x28, #OFF_PCFG_MODEL]
    stp x9, x10, [x20]
    str x19, [x20, #OFF_ACFG_CWD]
    stp x25, x26, [x20, #OFF_ACFG_STREAM]
    mov x0, x23
    mov x1, x20
    bl _pm_agent_init
    add x0, x23, #OFF_AG_TOOLS
    str x0, [x28, #OFF_PCFG_TOOLS]
    bl _pm_register_builtin_tools
    add x20, x28, #136
    stp x25, x26, [x20, #OFF_STCTX_SFN]
    str x26, [x20, #OFF_STCTX_PCFG]
    mov x0, x23
    mov x1, x20
    bl _pm_agent_bind_subagent_tool
    cmp w21, #1
    b.lt Lcli_os
    mov x0, x23
    adrp x1, l_json_event_printer@PAGE
    add x1, x1, l_json_event_printer@PAGEOFF
    mov x2, #0
    bl _pm_agent_subscribe
    cmp w21, #2
    b.ne Lcli_os
    add x22, sp, #336
    mov x0, x22
    movz x1, #0x10, lsl #16
    bl _pm_arena_init
    add x25, sp, #368
    mov x0, x25
    bl _pm_jsonl_init
    stp x23, x22, [sp]
    str x20, [sp, #16]
    adrp x24, l_on_rpc_line@PAGE
    add x24, x24, l_on_rpc_line@PAGEOFF
Lcli_rpcl:
    mov w0, #0
    add x1, sp, #928
    mov w2, #2048
    bl _read
    cmp x0, #0
    b.le Lcli_rpce
    mov x2, x0
    mov x0, x25
    add x1, sp, #928
    mov x3, x24
    mov x4, sp
    bl _pm_jsonl_push
    b Lcli_rpcl
Lcli_rpce:
    mov x0, x25
    mov x1, x24
    mov x2, sp
    bl _pm_jsonl_end
    mov x0, x25
    bl _pm_jsonl_free
    mov x0, x22
    bl _pm_arena_destroy
    b Lcli_clag
Lcli_os:
    mov x24, #0
    ldr w9, [x28, #120]
    cbnz w9, Lcli_ospr
    ldr x2, [x28, #88]
    cbz x2, Lcli_ospr
    add x24, sp, #928
    mov x0, x24
    mov x1, x19
    mov w3, #1
    bl _pm_session_init
Lcli_ospr:
    ldr x22, [x28, #96]
    cbz x22, Lcli_oscl
    mov x0, #0
    bl _pm_subagent_pool_create
    str x0, [x20, #OFF_STCTX_POOL]
    mov x0, x23
    mov x1, x22
    bl _pm_agent_prompt_text
    cbz x24, Lcli_ostxt
    ldr x25, [x23, #OFF_AG_MSGS]
    ldr x26, [x23, #OFF_AG_MSG_CNT]
Lcli_ossl:
    cbz x26, Lcli_ostxt
    mov x0, x24
    mov x1, x25
    bl _pm_session_append_message
    add x25, x25, #SZ_PM_MSG
    sub x26, x26, #1
    b Lcli_ossl
Lcli_ostxt:
    cbnz w21, Lcli_oscl
    ldr x1, [x23, #OFF_AG_ERRMSG]
    cbz x1, Lcli_osok
    mov w0, #2
    mov w9, #1
    str w9, [x28, #128]
    b Lcli_osw
Lcli_osok:
    ldr x9, [x23, #OFF_AG_MSG_CNT]
    cbz x9, Lcli_oscl
    sub x9, x9, #1
    ldr x10, [x23, #OFF_AG_MSGS]
    mov w11, #SZ_PM_MSG
    madd x12, x9, x11, x10
    ldr x1, [x12, #OFF_MSG_TEXT]
    cbz x1, Lcli_oscl
    mov w0, #1
Lcli_osw:
    str x1, [sp]
    mov w9, #CLI_SNL
    add x1, x27, x9
    bl _dprintf
Lcli_oscl:
    cbz x24, Lcli_clag
    mov x0, x24
    bl _pm_session_destroy
Lcli_clag:
    mov x0, x23
    bl _pm_agent_destroy
    ldr x0, [x20, #OFF_STCTX_POOL]
Lcli_des_pool:
    cbz x0, Lcli_ret_rc
    bl _pm_subagent_pool_destroy
Lcli_ret_rc:
    ldr w0, [x28, #128]
Lcli_ret:
    mov w19, w0
    ldr x0, [sp, #CLI_SKILL_TEXT]
    bl _free
    mov w0, w19
    b _pm_ep_28

.zerofill __DATA,__bss,Lg_sub_pcfg,8,3

.include "pm_asm_abi.inc"

.equ OFF_S_HELP, 0
.equ OFF_S_VER, 218
.equ OFF_S_FLAGS, 225
.equ OFF_S_PROV, 381
.equ OFF_S_MODE, 399
.equ OFF_S_RPC, 414
.equ OFF_S_EVNAMES, 438
.equ OFF_S_EVKEYS, 583
.equ OFF_S_RPCOK, 632
.equ OFF_S_GSFULL, 683
.equ OFF_S_ERRINV, 786
.equ OFF_S_ERRUNK, 849
.equ OFF_S_TYPE, 912
.equ OFF_S_MESSAGE, 917
.equ OFF_S_TRUE, 925
.equ OFF_S_FALSE, 930
.equ OFF_S_SUBFMT, 936
.equ OFF_S_TASK, 980
.equ OFF_S_SNL, 985
.equ OFF_S_ENVS, 989
.equ OFF_S_FOPS, 1058
.equ CLI_RAW_LEN, 1076
.equ CLI_Z_LEN, 531

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.p2align 2
l_cpro:
    mov x11, x30
    bl _pm_pro_28m
    sub sp, sp, #384
    adrp x27, Lg_str@PAGE
    add x27, x27, Lg_str@PAGEOFF
    ret x11

.p2align 2
l_find_cstr:
    mov x2, #-1
    b l_find_str

.p2align 2
l_find_str:
    add x1, x27, x1
    mov w9, #0
Lfs_next:
    ldrb w10, [x1]
    cbz w10, Lfs_no
    mov x11, #0
Lfs_cmp:
    ldrb w12, [x1, x11]
    cmp x11, x2
    b.eq Lfs_end
    ldrb w13, [x0, x11]
    cbz w13, Lfs_end
    cmp w12, w13
    b.ne Lfs_sk
    add x11, x11, #1
    b Lfs_cmp
Lfs_end:
    cbz w12, Lfs_hit
Lfs_sk:
    ldrb w10, [x1], #1
    cbnz w10, Lfs_sk
    add w9, w9, #1
    b Lfs_next
Lfs_no:
    mov w9, #-1
Lfs_hit:
    mov w0, w9
    ret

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
    add x23, x27, #OFF_S_EVNAMES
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
    add x21, x27, #OFF_S_EVKEYS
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
    add x1, x27, #OFF_S_TYPE
    add x2, sp, #32
    bl _pm_json_get_str
    tbz w0, #0, Lorl_inv
    ldp x0, x2, [sp, #32]
    mov w1, #OFF_S_RPC
    bl l_find_str
    tbnz w0, #31, Lorl_unk
    mov x23, x1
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
    add x1, x27, #OFF_S_MESSAGE
    add x2, sp, #32
    bl _pm_json_get_str
    ldp x0, x1, [sp, #32]
    cmp x0, #0
    csel x0, x0, x27, ne
    bl _strndup
    mov x19, x0
    ldr x0, [x21]
    mov x1, x19
    bl _pm_agent_prompt_text
    mov x0, x19
    bl _free
Lorl_ok:
    str x23, [sp]
    add x1, x27, #OFF_S_RPCOK
    b Lorl_emit
Lorl_gs:
    ldr x9, [x21]
    ldr x10, [x9, #OFF_AG_MSG_CNT]
    mov w11, #OFF_AG_STREAMING
    add x11, x9, x11
    ldarb w12, [x11]
    add x13, x27, #OFF_S_FALSE
    add x14, x27, #OFF_S_TRUE
    cmp w12, #0
    csel x13, x14, x13, ne
    stp x10, x13, [sp]
    add x1, x27, #OFF_S_GSFULL
    b Lorl_emit
Lorl_inv:
    add x1, x27, #OFF_S_ERRINV
    b Lorl_emit
Lorl_unk:
    add x1, x27, #OFF_S_ERRUNK
Lorl_emit:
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
    adrp x2, Ls_mock_fmt@PAGE
    add x2, x2, Ls_mock_fmt@PAGEOFF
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
    ldrb w9, [x27]
    cbnz w9, Lcli_uok
    mov w9, #CLI_RAW_LEN
    str x9, [sp]
    mov x0, x27
    mov x1, sp
    adrp x2, Lblob_z@PAGE
    add x2, x2, Lblob_z@PAGEOFF
    mov w3, #CLI_Z_LEN
    bl _uncompress
Lcli_uok:
    add x28, sp, #32
    mov x0, x28
    mov x1, #272
    bl _pm_zero
    add x19, x20, w19, sxtw #3
    add x20, x20, #8
Lcli_argl:
    cmp x20, x19
    b.hs Lcli_ad
    ldr x22, [x20], #8
    mov x0, x22
    mov w1, #OFF_S_FLAGS
    bl l_find_cstr
    tbnz w0, #31, Lcli_pos
    add x9, x27, #OFF_S_FOPS
    ldrb w24, [x9, x0]
    ubfiz w25, w24, #2, #5
    lsr w24, w24, #5
    cbnz w24, Lcli_f1
    add x1, x27, #OFF_S_VER
    cmp w25, #0
    csel x1, x27, x1, ne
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
    b Lcli_argl
Lcli_fenum:
    cmp w24, #4
    mov w1, #OFF_S_PROV
    mov w3, #OFF_S_MODE
    csel w1, w1, w3, eq
    bl l_find_cstr
    cmp w24, #4
    b.ne Lcli_fstr
    tbnz w0, #31, Lcli_argl
    add w0, w0, #1
    b Lcli_fstr
Lcli_pos:
    ldrb w9, [x22]
    cmp w9, #0x2d
    b.eq Lcli_argl
    str x22, [x28, #72]
    b Lcli_argl
Lcli_ad:
    add x19, sp, #400
    mov x0, x19
    mov w1, #512
    bl _getcwd
    cbnz x0, Lcli_cwdo
    mov w9, #0x2e
    strh w9, [x19]
Lcli_cwdo:
    adrp x24, _pm_default_mock_stream@PAGE
    add x24, x24, _pm_default_mock_stream@PAGEOFF
    ldr w22, [x28, #100]
    ldr x21, [x28, #80]
    cbz x21, Lcli_chk_tui
    mov x0, #0
    bl _pm_subagent_pool_create
    mov x23, x0
    ldr x25, [x28, #72]
    add x9, x27, #OFF_S_TASK
    cmp x25, #0
    csel x25, x25, x9, ne
    cbnz w22, Lcli_sub_go
    ldp x9, x10, [x28]
    ldp x11, x12, [x28, #16]
    orr x9, x9, x10
    orr x11, x11, x12
    orr x9, x9, x11
    cbnz x9, Lcli_sub_live
    add x26, x27, #OFF_S_ENVS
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
    add x1, x27, #OFF_S_SUBFMT
    bl _dprintf
    mov x0, x23
    b Lcli_des_pool
Lcli_chk_tui:
    adrp x25, _pm_provider_stream@GOTPAGE
    ldr x25, [x25, _pm_provider_stream@GOTPAGEOFF]
    cmp w22, #0
    csel x25, x24, x25, ne
    csel x26, xzr, x28, ne
    ldr w21, [x28, #56]
    ldr w9, [x28, #88]
    cbnz w9, Lcli_go_tui
    ldr w9, [x28, #92]
    ldr x10, [x28, #72]
    orr x9, x9, x10
    cbnz x9, Lcli_mk_ag
    cmp w21, #2
    b.eq Lcli_mk_ag
    mov w0, #0
    bl _isatty
    cbz w0, Lcli_mk_ag
Lcli_go_tui:
    mov x0, x19
    mov w1, #1
    mov x2, x25
    mov x3, x26
    mov x4, #0
    bl _pm_tui_run_interactive_cfg
    b Lcli_ret
Lcli_mk_ag:
    add x23, sp, #3072
    add x20, x28, #144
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
    add x20, x28, #112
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
    add x22, sp, #304
    mov x0, x22
    movz x1, #0x10, lsl #16
    bl _pm_arena_init
    add x25, sp, #336
    mov x0, x25
    bl _pm_jsonl_init
    stp x23, x22, [sp]
    str x20, [sp, #16]
    adrp x24, l_on_rpc_line@PAGE
    add x24, x24, l_on_rpc_line@PAGEOFF
Lcli_rpcl:
    mov w0, #0
    add x1, sp, #912
    mov w2, #2048
    bl _read
    cmp x0, #0
    b.le Lcli_rpce
    mov x2, x0
    mov x0, x25
    add x1, sp, #912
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
    ldr w9, [x28, #96]
    cbnz w9, Lcli_ospr
    ldr x2, [x28, #64]
    cbz x2, Lcli_ospr
    add x24, sp, #912
    mov x0, x24
    mov x1, x19
    mov w3, #1
    bl _pm_session_init
Lcli_ospr:
    ldr x22, [x28, #72]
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
    str w9, [x28, #104]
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
    add x1, x27, #OFF_S_SNL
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
    ldr w0, [x28, #104]
Lcli_ret:
    b _pm_ep_28

.section __TEXT,__const
Ls_mock_fmt:
    .asciz "ok: %.*s"
Lblob_z:
    .byte 0x78, 0xda, 0x94, 0x92, 0xd5, 0xb6, 0x62, 0x31, 0x0c, 0x86, 0x73, 0xcd, 0x53, 0x74, 0x75, 0x2d
    .byte 0xee, 0xe8, 0x19, 0xbd, 0x19, 0x77, 0x77, 0x77, 0x29, 0x7b, 0xe7, 0x40, 0x87, 0xda, 0x54, 0x70
    .byte 0xde, 0x7d, 0xb2, 0x05, 0x1d, 0x47, 0x63, 0x7f, 0xf2, 0x25, 0xf0, 0x54, 0x89, 0x6b, 0x2f, 0x1e
    .byte 0xb1, 0x53, 0x47, 0x67, 0x8f, 0x4e, 0x76, 0xbc, 0x12, 0x06, 0x93, 0xd4, 0xec, 0x83, 0x18, 0x2f
    .byte 0xc5, 0x70, 0x29, 0xfc, 0x52, 0x08, 0xe3, 0x4a, 0x64, 0x09, 0xa7, 0x69, 0xf9, 0x2d, 0x3a, 0xbb
    .byte 0x0c, 0xbe, 0xa0, 0x60, 0xca, 0x8a, 0x3e, 0x63, 0xee, 0xcb, 0x01, 0xda, 0x14, 0xd9, 0xe3, 0xca
    .byte 0xc3, 0x18, 0x95, 0xb3, 0xec, 0x36, 0xd9, 0xd6, 0xad, 0x5d, 0x72, 0x7c, 0x70, 0x63, 0x55, 0x62
    .byte 0x60, 0xd2, 0xa6, 0x61, 0x70, 0x5e, 0x15, 0x4b, 0xe7, 0xd1, 0x4a, 0xd5, 0x76, 0xd7, 0xec, 0x11
    .byte 0x59, 0x7d, 0x19, 0x51, 0xe4, 0xa0, 0xd9, 0xab, 0xe7, 0x0f, 0xc9, 0x95, 0x04, 0x33, 0xc2, 0x99
    .byte 0x40, 0x3b, 0x66, 0xaf, 0xaf, 0x3d, 0xaf, 0x4a, 0xe5, 0x54, 0x24, 0x37, 0x42, 0xdb, 0x8e, 0x9b
    .byte 0xc5, 0x84, 0x86, 0x3d, 0x7d, 0xfe, 0xe4, 0xd1, 0xd3, 0x97, 0x75, 0xa7, 0x62, 0xf4, 0x89, 0x7d
    .byte 0xa0, 0x61, 0xc6, 0xa7, 0x4f, 0x1d, 0x68, 0x56, 0x02, 0x31, 0x06, 0x31, 0x04, 0xe1, 0xa1, 0x99
    .byte 0x05, 0x35, 0x3b, 0xec, 0xb0, 0xc3, 0x86, 0x1c, 0x76, 0xb9, 0x61, 0xcb, 0x0d, 0x2d, 0x26, 0x6c
    .byte 0x21, 0x61, 0x0f, 0x10, 0x76, 0xe1, 0x60, 0x8d, 0x06, 0x0d, 0x13, 0x7d, 0x8d, 0x31, 0xb4, 0x2d
    .byte 0x87, 0xa8, 0x7d, 0xdd, 0x59, 0xd9, 0x04, 0xb0, 0xb9, 0x07, 0x34, 0xf7, 0x00, 0xa8, 0xee, 0x0c
    .byte 0xd5, 0x9d, 0x81, 0xee, 0x0c, 0xd0, 0x2c, 0x03, 0x03, 0x4c, 0x5f, 0x62, 0x92, 0x09, 0x41, 0xf6
    .byte 0x5d, 0x20, 0x61, 0x4d, 0x5e, 0x85, 0xc8, 0x69, 0x6c, 0xb4, 0x25, 0xa4, 0x1c, 0x6c, 0x13, 0xac
    .byte 0xcd, 0x3a, 0x66, 0x68, 0x1b, 0xaa, 0x68, 0xc2, 0x1b, 0x2f, 0xfb, 0x92, 0xba, 0x6d, 0xdc, 0x5a
    .byte 0xec, 0x9c, 0xfe, 0x82, 0x53, 0x2c, 0x72, 0x52, 0xae, 0x6d, 0x73, 0x10, 0x6c, 0x65, 0x07, 0xd1
    .byte 0x5a, 0xbd, 0xe0, 0x69, 0xe6, 0x91, 0x9f, 0x87, 0x1e, 0xaf, 0xb2, 0x37, 0xa4, 0xd6, 0xf7, 0xca
    .byte 0x8d, 0xfb, 0x58, 0x9a, 0x36, 0x47, 0xeb, 0x91, 0xb1, 0xea, 0x6c, 0x04, 0x3c, 0x60, 0xf4, 0xce
    .byte 0x46, 0xe4, 0x3d, 0x5e, 0x38, 0x63, 0xa4, 0x25, 0x19, 0xef, 0x46, 0x72, 0x63, 0x2e, 0x0a, 0x02
    .byte 0xe4, 0xe7, 0x53, 0xc8, 0xf8, 0x57, 0xc9, 0xe6, 0x46, 0x87, 0xca, 0x1e, 0x27, 0x68, 0xc9, 0xcf
    .byte 0x2f, 0x78, 0xbb, 0xee, 0x0d, 0x97, 0x2d, 0x51, 0x74, 0xe7, 0xb9, 0xc7, 0x55, 0x7c, 0x91, 0x02
    .byte 0x4a, 0xa3, 0xec, 0x80, 0x22, 0x71, 0xf5, 0x9b, 0x31, 0x9b, 0x86, 0xc7, 0x52, 0x47, 0xea, 0x88
    .byte 0x21, 0xb8, 0x40, 0x25, 0xca, 0x8e, 0xa5, 0x56, 0x25, 0x0b, 0xf8, 0x3d, 0x63, 0x4c, 0xfc, 0x3f
    .byte 0xe5, 0xd9, 0x8e, 0xac, 0x9b, 0x58, 0xb6, 0xde, 0x82, 0xe4, 0x24, 0xde, 0xfc, 0x2e, 0x50, 0xe1
    .byte 0x43, 0xad, 0x81, 0xcd, 0xdf, 0xf5, 0x52, 0xb7, 0xac, 0xea, 0xbd, 0xc6, 0x84, 0xe5, 0x25, 0x5a
    .byte 0x82, 0xa1, 0x96, 0x3e, 0x62, 0xf9, 0xc5, 0x50, 0xee, 0xe8, 0xcc, 0x31, 0xf5, 0x90, 0x71, 0x04
    .byte 0xdd, 0xd8, 0x81, 0x1f, 0x73, 0xf4, 0x0b, 0xf1, 0x08, 0xf2, 0x0f, 0xf0, 0x74, 0x8e, 0x77, 0x0c
    .byte 0xf0, 0x8c, 0xf7, 0x76, 0x8d, 0x64, 0xf0, 0x0f, 0x70, 0xf5, 0x73, 0xf4, 0x84, 0x73, 0x11, 0x0a
    .byte 0x9c, 0x1c, 0x83, 0x5d, 0xe3, 0x81, 0x39, 0x0f, 0xaa, 0x02, 0xc1, 0x67, 0x60, 0x60, 0x34, 0x5f
    .byte 0x67, 0x56, 0x12, 0x60, 0xd1, 0xe0, 0xe2, 0xe4, 0x96, 0xe5, 0x61, 0x09, 0xe4, 0x02, 0x00, 0x2d
    .byte 0x94, 0x6a, 0x51

.zerofill __DATA,__bss,Lg_str,1280,3
.zerofill __DATA,__bss,Lg_sub_pcfg,8,3

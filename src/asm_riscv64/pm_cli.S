.include "pm_asm_abi_linux_riscv64.inc"
.include "pm_common_defs.inc"

.text

.p2align 2
l_cpro:
    mv t2, ra
    call pm_pro_28m
    addi sp, sp, -384
    mv s10, t2
    call pm_str_base
    mv s9, a0
    jr s10

.p2align 2
l_live_sub_stream:
    lla t0, Lg_sub_pcfg
    ld a6, 0(t0)
    tail pm_provider_stream

.p2align 2
l_json_event_printer:
    lwu a2, OFF_EV_TYPE(a0)
    li t0, 10
    bgeu a2, t0, Ljep_ret0
    mv t0, ra
    call l_cpro
    li t0, CLI_EVNAMES
    add s5, s9, t0
    beqz s3, Ljep_ev0
Ljep_sk:
    lbu t0, 0(s5)
    addi s5, s5, 1
    bnez t0, Ljep_sk
    addiw s3, s3, -1
    bnez s3, Ljep_sk
Ljep_ev0:
    li t2, -1
    sd s5, 32(sp)
    sd t2, 40(sp)
    ld t0, OFF_EV_TCID(s1)
    ld t1, OFF_EV_TNAME(s1)
    sd t0, 48(sp)
    sd t2, 56(sp)
    sd t1, 64(sp)
    sd t2, 72(sp)
    ld t0, OFF_EV_MSG(s1)
    li t1, 0
    beqz t0, Ljep_nm
    ld t1, OFF_MSG_TEXT_LEN(t0)
    ld t0, OFF_MSG_TEXT(t0)
Ljep_nm:
    sd t0, 80(sp)
    sd t1, 88(sp)
    mv a0, sp
    li a1, 256
    call pm_buf_init
    li t0, CLI_EVKEYS
    add s3, s9, t0
    addi s4, sp, 32
Ljep_fl:
    ld s1, 0(s4)
    ld s6, 8(s4)
    addi s4, s4, 16
    beqz s1, Ljep_fnx
    mv a0, sp
    mv a1, s3
    call pm_buf_append_cstr
    bgez s6, Ljep_fj
    mv a0, s1
    call strlen
    mv s6, a0
Ljep_fj:
    mv a0, sp
    mv a1, s1
    mv a2, s6
    call pm_buf_append_json_str
Ljep_fnx:
    lbu t0, 0(s3)
    addi s3, s3, 1
    bnez t0, Ljep_fnx
    lbu t0, 0(s3)
    li t1, 0x7d
    bne t0, t1, Ljep_fl
    mv a0, sp
    mv a1, s3
    call pm_buf_append_cstr
    li a0, 1
    ld a1, OFF_BUF_DATA(sp)
    ld a2, OFF_BUF_LEN(sp)
    call pm_write_all
    mv a0, sp
    call pm_buf_free
    tail pm_ep_28
Ljep_ret0:
    ret

.p2align 2
l_on_rpc_line:
    beqz a1, Lorl_ret0
    mv t0, ra
    call l_cpro
    ld a0, 8(s3)
    call pm_arena_reset
    ld a0, 8(s3)
    mv a1, s1
    mv a2, s2
    li a3, 0
    call pm_json_parse
    mv s1, a0
    beqz s1, Lorl_inv
    lw t0, OFF_JVAL_TYPE(s1)
    li t1, 5
    bne t0, t1, Lorl_inv
    mv a0, s1
    li a1, CLI_TYPE
    addi a2, sp, 32
    call pm_jgs
    andi t0, a0, 1
    beqz t0, Lorl_inv
    ld a0, 32(sp)
    ld a1, 40(sp)
    li a2, CLI_RPC
    call pm_str_table_match
    bltz a0, Lorl_unk
    mv s5, a2
    beqz a0, Lorl_pr
    li t0, 1
    beq a0, t0, Lorl_gs
    ld a0, 0(s3)
    call pm_agent_abort
    j Lorl_ok
Lorl_pr:
    ld s6, 16(s3)
    ld t0, OFF_STCTX_POOL(s6)
    bnez t0, Lorl_pr_go
    li a0, 0
    call pm_subagent_pool_create
    sd a0, OFF_STCTX_POOL(s6)
Lorl_pr_go:
    sd zero, 32(sp)
    sd zero, 40(sp)
    mv a0, s1
    li a1, CLI_MESSAGE
    addi a2, sp, 32
    call pm_jgs
    ld a0, 32(sp)
    ld a1, 40(sp)
    bnez a0, Lorl_pr_dup
    addi a0, s9, CS_EMPTY
Lorl_pr_dup:
    call strndup
    mv s1, a0
    ld a0, 0(s3)
    mv a1, s1
    call pm_agent_prompt_text
    mv a0, s1
    call free
Lorl_ok:
    mv a2, s5
    li t0, CLI_RPCOK
    j Lorl_emit
Lorl_gs:
    ld t0, 0(s3)
    li t1, 0x2000
    add t0, t0, t1
    ld a2, (OFF_AG_MSG_CNT - 0x2000)(t0)
    lbu t2, (OFF_AG_STREAMING - 0x2000)(t0)
    fence r, rw
    li t3, CLI_FALSE
    beqz t2, Lorl_gs_f
    li t3, CLI_TRUE
Lorl_gs_f:
    add a3, s9, t3
    li t0, CLI_GSFULL
    j Lorl_emit
Lorl_inv:
    li t0, CLI_ERRINV
    j Lorl_emit
Lorl_unk:
    li t0, CLI_ERRUNK
Lorl_emit:
    add a1, s9, t0
    li a0, 1
    call dprintf
    tail pm_ep_28
Lorl_ret0:
    ret

.globl pm_default_mock_stream
.p2align 2
pm_default_mock_stream:
    mv t0, ra
    call l_cpro
    mv s5, a4
    mv s6, a5
    call pm_str_ensure
    li t0, CLI_MOCK_FMT
    add a2, s9, t0
    addi a4, a2, 8
    beqz s3, Ldms_fmt
    addi t1, s3, -1
    li t2, SZ_PM_MSG
    mul t1, t1, t2
    add t1, s2, t1
    ld t3, OFF_MSG_TEXT(t1)
    beqz t3, Ldms_fmt
    mv a4, t3
Ldms_fmt:
    addi a0, sp, 16
    li a1, 260
    li a3, 220
    call snprintf
    beqz s5, Ldms_msg
    mv a1, a0
    addi a0, sp, 16
    mv a2, s6
    jalr s5
Ldms_msg:
    mv a0, s1
    addi a1, sp, 16
    li a2, 0
    call pm_msg_assistant
    mv a0, s1
    tail pm_ep_28

.globl pm_run_cli
.p2align 2
pm_run_cli:
    mv t0, ra
    call l_cpro
    li t0, 12288
    sub sp, sp, t0
    .equ CLI_SKILL_PATH, 12288
    .equ CLI_SKILL_TEXT, 12296
    li t0, CLI_SKILL_PATH
    add t0, sp, t0
    sd zero, 0(t0)
    sd zero, 8(t0)
    call pm_str_ensure
    addi s10, sp, 32
    mv a0, s10
    li a1, 304
    call pm_zero
    sext.w t0, s1
    slli t0, t0, 3
    add s1, s2, t0
    addi s2, s2, 8
Lcli_argl:
    bgeu s2, s1, Lcli_ad
    ld s4, 0(s2)
    addi s2, s2, 8
    mv a0, s4
    li a1, CLI_FLAGS
    call pm_cstr_table_match
    bltz a0, Lcli_pos
    li t0, CLI_FOPS
    add t0, s9, t0
    add t0, t0, a0
    lbu s6, 0(t0)
    andi s7, s6, 0x1f
    slli s7, s7, 2
    srli s6, s6, 5
    bnez s6, Lcli_f1
    li t0, 8
    bne s7, t0, Lcli_vh
    call pm_catalog_global
    li a1, 1
    call pm_catalog_print_models
    j Lcli_ret_rc
Lcli_vh:
    li a1, CLI_VER
    beqz s7, Lcli_vh_go
    li a1, CLI_HELP
Lcli_vh_go:
    li a0, 1
    call pm_dprintf_id
    j Lcli_ret_rc
Lcli_f1:
    li t0, 1
    bne s6, t0, Lcli_fval
    add t1, s10, s7
    sw s6, 0(t1)
    j Lcli_argl
Lcli_fval:
    bgeu s2, s1, Lcli_argl
    ld a0, 0(s2)
    addi s2, s2, 8
    li t0, 3
    bltu s6, t0, Lcli_fstr
    bgtu s6, t0, Lcli_fenum
    call atol
Lcli_fstr:
    add t1, s10, s7
    sd a0, 0(t1)
    li t0, OFF_PCFG_KEYENV
    bne s7, t0, Lcli_argl
    lbu t2, OFF_PCFG_AFLAGS(s10)
    ori t2, t2, PM_AFLAG_CLI_ENV_V
    sb t2, OFF_PCFG_AFLAGS(s10)
    j Lcli_argl
Lcli_fenum:
    li a1, CLI_MODE
    call pm_cstr_table_match
    j Lcli_fstr
Lcli_pos:
    mv a0, s4
    li a1, CLI_SKILL_FLAG
    call pm_scmp
    bnez a0, Lcli_plain
    li t0, CLI_SKILL_PATH
    add t0, sp, t0
    ld t1, 0(t0)
    bnez t1, Lcli_skill_error
    bgeu s2, s1, Lcli_skill_error
    ld t1, 0(s2)
    addi s2, s2, 8
    lbu t2, 0(t1)
    li t3, 45
    beq t2, t3, Lcli_skill_error
    sd t1, 0(t0)
    j Lcli_argl
Lcli_plain:
    lbu t0, 0(s4)
    li t1, 0x2d
    beq t0, t1, Lcli_argl
    sd s4, 96(s10)
    j Lcli_argl
Lcli_skill_error:
    li a0, 2
    li a1, CLI_SKILL_ERR
    call pm_dprintf_id
    li a0, 2
    j Lcli_ret
Lcli_ad:
    li t0, CLI_SKILL_PATH
    add t0, sp, t0
    ld a0, 0(t0)
    beqz a0, Lcli_catalog
    lw t1, 112(s10)
    bnez t1, Lcli_skill_error
    lw t1, 80(s10)
    li t2, 2
    beq t1, t2, Lcli_skill_error
    ld a1, 96(s10)
    call pm_skill_prompt
    beqz a0, Lcli_skill_error
    li t0, CLI_SKILL_TEXT
    add t0, sp, t0
    sd a0, 0(t0)
    sd a0, 96(s10)
Lcli_catalog:
    lw s4, 124(s10)
    bnez s4, Lcli_nocat
    ld t0, OFF_PCFG_PNAME(s10)
    ld t1, OFF_PCFG_MODEL(s10)
    or t0, t0, t1
    beqz t0, Lcli_nocat
    call pm_catalog_global
    mv a1, s10
    call pm_catalog_apply_cfg
Lcli_nocat:
    addi s1, sp, 416
    mv a0, s1
    li a1, 512
    call getcwd
    bnez a0, Lcli_cwdo
    li t0, 0x2e
    sh t0, 0(s1)
Lcli_cwdo:
    lla s6, pm_default_mock_stream
    lw s4, 124(s10)
    ld s3, 104(s10)
    beqz s3, Lcli_chk_tui
    li a0, 0
    call pm_subagent_pool_create
    mv s5, a0
    ld s7, 96(s10)
    bnez s7, Lcli_sub_ht
    li t0, CLI_TASK
    add s7, s9, t0
Lcli_sub_ht:
    bnez s4, Lcli_sub_go
    ld t0, 0(s10)
    ld t1, 8(s10)
    ld t2, 16(s10)
    ld t3, 24(s10)
    or t0, t0, t1
    or t2, t2, t3
    or t0, t0, t2
    ld t1, OFF_PCFG_PNAME(s10)
    or t0, t0, t1
    bnez t0, Lcli_sub_live
    li t0, CLI_ENVS
    add s8, s9, t0
Lcli_envl:
    lbu t0, 0(s8)
    beqz t0, Lcli_sub_go
    mv a0, s8
    call getenv
    beqz a0, Lcli_envsk
    lbu t0, 0(a0)
    bnez t0, Lcli_sub_live
Lcli_envsk:
    lbu t0, 0(s8)
    addi s8, s8, 1
    bnez t0, Lcli_envsk
    j Lcli_envl
Lcli_sub_live:
    lla t0, Lg_sub_pcfg
    sd s10, 0(t0)
    lla s6, l_live_sub_stream
Lcli_sub_go:
    sd zero, 16(sp)
    mv a0, s5
    mv a1, s1
    mv a2, s7
    mv a3, s3
    mv a4, s6
    addi a5, sp, 16
    call pm_subagent_run_demo
    mv a3, a0
    mv a2, s3
    ld a4, 16(sp)
    li a0, 1
    li a1, CLI_SUBFMT
    call pm_dprintf_id
    mv a0, s5
    j Lcli_des_pool
Lcli_chk_tui:
    la s7, pm_provider_stream
    mv s8, s10
    beqz s4, Lcli_not_mock
    mv s7, s6
    li s8, 0
Lcli_not_mock:
    lw s3, 80(s10)
    lw t0, 112(s10)
    bnez t0, Lcli_go_tui
    lwu t0, 116(s10)
    ld t1, 96(s10)
    or t0, t0, t1
    bnez t0, Lcli_mk_ag
    li t0, 2
    beq s3, t0, Lcli_mk_ag
    li a0, 0
    call isatty
    beqz a0, Lcli_mk_ag
Lcli_go_tui:
    mv a0, s1
    li a1, 0
    mv a2, s7
    mv a3, s8
    li a4, 0
    call pm_tui_run_interactive_cfg
    j Lcli_ret
Lcli_mk_ag:
    li t0, 3072
    add s5, sp, t0
    addi s2, s10, 168
    ld t0, OFF_PCFG_SYS(s10)
    ld t1, OFF_PCFG_MODEL(s10)
    sd t0, 0(s2)
    sd t1, 8(s2)
    sd s1, OFF_ACFG_CWD(s2)
    sd s7, OFF_ACFG_STREAM(s2)
    sd s8, OFF_ACFG_SCTX(s2)
    mv a0, s5
    mv a1, s2
    call pm_agent_init
    addi a0, s5, OFF_AG_TOOLS
    sd a0, OFF_PCFG_TOOLS(s10)
    call pm_register_builtin_tools
    addi s2, s10, 136
    sd s7, OFF_STCTX_SFN(s2)
    sd s8, OFF_STCTX_SCTX(s2)
    sd s8, OFF_STCTX_PCFG(s2)
    mv a0, s5
    mv a1, s2
    call pm_agent_bind_subagent_tool
    li t0, 1
    blt s3, t0, Lcli_os
    mv a0, s5
    lla a1, l_json_event_printer
    li a2, 0
    call pm_agent_subscribe
    li t0, 2
    bne s3, t0, Lcli_os
    addi s4, sp, 336
    mv a0, s4
    li a1, 0x100000
    call pm_arena_init
    addi s7, sp, 368
    mv a0, s7
    call pm_jsonl_init
    sd s5, 0(sp)
    sd s4, 8(sp)
    sd s2, 16(sp)
    lla s6, l_on_rpc_line
Lcli_rpcl:
    li a0, 0
    addi a1, sp, 928
    li a2, 2048
    call read
    blez a0, Lcli_rpce
    mv a2, a0
    mv a0, s7
    addi a1, sp, 928
    mv a3, s6
    mv a4, sp
    call pm_jsonl_push
    j Lcli_rpcl
Lcli_rpce:
    mv a0, s7
    mv a1, s6
    mv a2, sp
    call pm_jsonl_end
    mv a0, s7
    call pm_jsonl_free
    mv a0, s4
    call pm_arena_destroy
    j Lcli_clag
Lcli_os:
    li s6, 0
    lw t0, 120(s10)
    bnez t0, Lcli_ospr
    ld a2, 88(s10)
    beqz a2, Lcli_ospr
    addi s6, sp, 928
    mv a0, s6
    mv a1, s1
    li a3, 1
    call pm_session_init
Lcli_ospr:
    ld s4, 96(s10)
    beqz s4, Lcli_oscl
    li a0, 0
    call pm_subagent_pool_create
    sd a0, OFF_STCTX_POOL(s2)
    mv a0, s5
    mv a1, s4
    call pm_agent_prompt_text
    beqz s6, Lcli_ostxt
    li t0, 0x2000
    add t0, s5, t0
    ld s7, (OFF_AG_MSGS - 0x2000)(t0)
    ld s8, (OFF_AG_MSG_CNT - 0x2000)(t0)
Lcli_ossl:
    beqz s8, Lcli_ostxt
    mv a0, s6
    mv a1, s7
    call pm_session_append_message
    addi s7, s7, SZ_PM_MSG
    addi s8, s8, -1
    j Lcli_ossl
Lcli_ostxt:
    bnez s3, Lcli_oscl
    li t0, 0x2000
    add t0, s5, t0
    ld a2, (OFF_AG_ERRMSG - 0x2000)(t0)
    beqz a2, Lcli_osok
    li a0, 2
    li t1, 1
    sw t1, 128(s10)
    j Lcli_osw
Lcli_osok:
    ld t1, (OFF_AG_MSG_CNT - 0x2000)(t0)
    beqz t1, Lcli_oscl
    addi t1, t1, -1
    ld t2, (OFF_AG_MSGS - 0x2000)(t0)
    li t3, SZ_PM_MSG
    mul t1, t1, t3
    add t2, t2, t1
    ld a2, OFF_MSG_TEXT(t2)
    beqz a2, Lcli_oscl
    li a0, 1
Lcli_osw:
    li a1, CLI_SNL
    call pm_dprintf_id
Lcli_oscl:
    beqz s6, Lcli_clag
    mv a0, s6
    call pm_session_destroy
Lcli_clag:
    mv a0, s5
    call pm_agent_destroy
    ld a0, OFF_STCTX_POOL(s2)
Lcli_des_pool:
    beqz a0, Lcli_ret_rc
    call pm_subagent_pool_destroy
Lcli_ret_rc:
    lw a0, 128(s10)
Lcli_ret:
    mv s1, a0
    li t0, CLI_SKILL_TEXT
    add t0, sp, t0
    ld a0, 0(t0)
    call free
    mv a0, s1
    tail pm_ep_28

.bss
.p2align 3
Lg_sub_pcfg:
    .zero 8

.section .note.GNU-stack,"",@progbits

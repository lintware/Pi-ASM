.include "pm_asm_abi_linux_riscv64.inc"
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

.p2align 2
l_dup_opt:
    beqz a0, Ldo_n
    tail strdup
Ldo_n:
    ret

.p2align 2
l_dup_empty:
    bnez a0, Lde_g
    mv t0, ra
    call pm_pro_20
    call pm_str_ensure
    li a0, CS_EMPTY
    call pm_sp
    call strdup
    tail pm_ep_20
Lde_g:
    tail strdup

.p2align 2
l_dup_str_len:
    mv t0, ra
    call pm_pro_20m
    call l_dup_empty
    mv s1, a0
    call strlen
    sd s1, 0(s2)
    sd a0, 8(s2)
    tail pm_ep_20

.p2align 2
l_make_msg:
    mv t0, ra
    call pm_pro_22m
    mv a0, s1
    li a1, SZ_PM_MSG
    call pm_zero
    sw s2, OFF_MSG_ROLE(s1)
    sw s4, OFF_MSG_STOP(s1)
    mv a0, s3
    addi a1, s1, OFF_MSG_TEXT
    call l_dup_str_len
    call pm_now_ms
    sd a0, OFF_MSG_TS(s1)
    mv a0, s1
    tail pm_ep_22

.globl pm_msg_system
.p2align 2
pm_msg_system:
    mv a2, a1
    li a1, 0
    li a3, 0
    j l_make_msg

.globl pm_msg_user
.p2align 2
pm_msg_user:
    mv a2, a1
    li a1, 1
    li a3, 0
    j l_make_msg

.globl pm_msg_assistant
.p2align 2
pm_msg_assistant:
    mv a3, a2
    mv a2, a1
    li a1, 2
    j l_make_msg

.globl pm_msg_add_tool_call
.p2align 2
pm_msg_add_tool_call:
    mv t0, ra
    call pm_pro_24m
    ld s5, OFF_MSG_TC_CNT(s1)
    addi t0, s5, 1
    sd t0, OFF_MSG_TC_CNT(s1)
    slli a1, t0, 5
    ld a0, OFF_MSG_TCS(s1)
    call realloc
    sd a0, OFF_MSG_TCS(s1)
    slli t0, s5, 5
    add s6, a0, t0
    mv a0, s2
    call l_dup_empty
    sd a0, OFF_TC_ID(s6)
    mv a0, s3
    call l_dup_empty
    sd a0, OFF_TC_NAME(s6)
    bnez s4, Lmatc_a
    call pm_str_ensure
    li a0, RS_EOBJ
    call pm_sp
    mv s4, a0
Lmatc_a:
    mv a0, s4
    addi a1, s6, OFF_TC_ARGS
    call l_dup_str_len
    tail pm_ep_24

.p2align 2
l_clone_str_list:
    beqz a1, Lcsl_e
    mv t0, ra
    call pm_pro_24m
    mv a0, s2
    li a1, 8
    call calloc
    mv s3, a0
    mv s4, a0
Lcsl_lp:
    ld a0, 0(s1)
    addi s1, s1, 8
    call strdup
    sd a0, 0(s4)
    addi s4, s4, 8
    addi s2, s2, -1
    bnez s2, Lcsl_lp
    mv a0, s3
    tail pm_ep_24
Lcsl_e:
    li a0, 0
    ret

.p2align 2
l_free_str_list:
    mv t0, ra
    call pm_pro_22m
    mv s3, s1
Lfsl_lp:
    beqz s2, Lfsl_dn
    ld a0, 0(s3)
    addi s3, s3, 8
    call free
    addi s2, s2, -1
    j Lfsl_lp
Lfsl_dn:
    mv a0, s1
    call free
    tail pm_ep_22

.p2align 2
l_free_msgs:
    mv t0, ra
    call pm_pro_22m
    mv s4, s1
Lfm_lp:
    beqz s2, Lfm_dn
    mv a0, s4
    call pm_msg_free
    addi s4, s4, SZ_PM_MSG
    addi s2, s2, -1
    j Lfm_lp
Lfm_dn:
    beqz s3, Lfm_end
    mv a0, s1
    call free
Lfm_end:
    tail pm_ep_22

.globl pm_msg_clone
.p2align 2
pm_msg_clone:
    mv t0, ra
    call pm_pro_24m
    mv a0, s1
    mv a1, s2
    li a2, SZ_PM_MSG
    call memcpy
    ld a0, OFF_MSG_TEXT(s2)
    ld a1, OFF_MSG_TEXT_LEN(s2)
    beqz a0, Lmc_nt
    call strndup
Lmc_nt:
    sd a0, OFF_MSG_TEXT(s1)
    ld a0, OFF_MSG_TCID(s2)
    call l_dup_opt
    sd a0, OFF_MSG_TCID(s1)
    ld a0, OFF_MSG_TNAME(s2)
    call l_dup_opt
    sd a0, OFF_MSG_TNAME(s1)
    ld a0, OFF_MSG_ERRMSG(s2)
    call l_dup_opt
    sd a0, OFF_MSG_ERRMSG(s1)
    sd zero, OFF_MSG_TCS(s1)
    ld s5, OFF_MSG_TCS(s2)
    ld s3, OFF_MSG_TC_CNT(s2)
    beqz s3, Lmc_ntc
    mv a0, s3
    li a1, SZ_PM_TOOL_CALL
    call calloc
    sd a0, OFF_MSG_TCS(s1)
    mv s4, a0
Lmc_tcl:
    ld a0, OFF_TC_ID(s5)
    call strdup
    sd a0, OFF_TC_ID(s4)
    ld a0, OFF_TC_NAME(s5)
    call strdup
    sd a0, OFF_TC_NAME(s4)
    ld a0, OFF_TC_ARGS(s5)
    ld a1, OFF_TC_ARGS_LEN(s5)
    sd a1, OFF_TC_ARGS_LEN(s4)
    call strndup
    sd a0, OFF_TC_ARGS(s4)
    addi s4, s4, SZ_PM_TOOL_CALL
    addi s5, s5, SZ_PM_TOOL_CALL
    addi s3, s3, -1
    bnez s3, Lmc_tcl
Lmc_ntc:
    ld a0, OFF_MSG_TADD(s2)
    ld a1, OFF_MSG_TADD_CNT(s2)
    call l_clone_str_list
    sd a0, OFF_MSG_TADD(s1)
    ld a0, OFF_MSG_TREM(s2)
    ld a1, OFF_MSG_TREM_CNT(s2)
    call l_clone_str_list
    sd a0, OFF_MSG_TREM(s1)
    mv a0, s1
    tail pm_ep_24

.globl pm_msg_free
.p2align 2
pm_msg_free:
    mv t0, ra
    call pm_pro_22m
    ld a0, OFF_MSG_TEXT(s1)
    call free
    ld a0, OFF_MSG_TCID(s1)
    call free
    ld a0, OFF_MSG_TNAME(s1)
    call free
    ld a0, OFF_MSG_ERRMSG(s1)
    call free
    ld s3, OFF_MSG_TCS(s1)
    ld s2, OFF_MSG_TC_CNT(s1)
    beqz s2, Lmf_tcd
Lmf_tcl:
    ld a0, OFF_TC_ID(s3)
    call free
    ld a0, OFF_TC_NAME(s3)
    call free
    ld a0, OFF_TC_ARGS(s3)
    call free
    addi s3, s3, SZ_PM_TOOL_CALL
    addi s2, s2, -1
    bnez s2, Lmf_tcl
Lmf_tcd:
    ld a0, OFF_MSG_TCS(s1)
    call free
    ld a0, OFF_MSG_TADD(s1)
    ld a1, OFF_MSG_TADD_CNT(s1)
    call l_free_str_list
    ld a0, OFF_MSG_TREM(s1)
    ld a1, OFF_MSG_TREM_CNT(s1)
    call l_free_str_list
    mv a0, s1
    li a1, SZ_PM_MSG
    call pm_zero
    tail pm_ep_22

.p2align 2
l_emit_event:
    mv t0, ra
    call pm_pro_22m
    li t0, 0x2000
    add s4, s1, t0
    li s3, 0
Lee_lp:
    ld t0, (OFF_AG_LCNT - 0x2000)(s4)
    bgeu s3, t0, Lee_dn
    addi t1, s4, (OFF_AG_LINS - 0x2000)
    slli t2, s3, 3
    add t1, t1, t2
    ld t3, 0(t1)
    beqz t3, Lee_nx
    addi t1, s4, (OFF_AG_LCTXS - 0x2000)
    add t1, t1, t2
    ld a2, 0(t1)
    addi a1, s4, (OFF_AG_SIG - 0x2000)
    mv a0, s2
    jalr t3
Lee_nx:
    addi s3, s3, 1
    j Lee_lp
Lee_dn:
    tail pm_ep_22

.p2align 2
l_emit_msg_ev:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -80
    mv a0, sp
    li a1, 80
    call pm_zero
    sw s2, OFF_EV_TYPE(sp)
    sd s3, OFF_EV_MSG(sp)
    sd s4, OFF_EV_DELTA(sp)
    mv a0, s1
    mv a1, sp
    call l_emit_event
    tail pm_ep_22

.p2align 2
l_emit_simple:
    li a3, 0
    j l_emit_msg_ev

.p2align 2
l_emit19:
    mv a0, s1
    j l_emit_simple

.p2align 2
l_emit_tool_ev:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -80
    mv a0, sp
    li a1, 80
    call pm_zero
    sw s2, OFF_EV_TYPE(sp)
    ld t0, OFF_TC_ID(s3)
    ld t1, OFF_TC_NAME(s3)
    sd t0, OFF_EV_TCID(sp)
    sd t1, OFF_EV_TNAME(sp)
    beqz s4, Lete_go
    sd s4, OFF_EV_TRES(sp)
    li t0, 9
    bne s2, t0, Lete_go
    lbu t0, OFF_TRES_IS_ERR(s4)
    sb t0, OFF_EV_IS_ERR(sp)
    ld t0, OFF_TRES_DUR(s4)
    sd t0, OFF_EV_DUR(sp)
    lbu t0, OFF_TRES_HAS_DUR(s4)
    sb t0, OFF_EV_HAS_DUR(sp)
Lete_go:
    mv a0, s1
    mv a1, sp
    call l_emit_event
    tail pm_ep_22

.p2align 2
l_msg_vec_push:
    mv t0, ra
    call pm_pro_22m
    ld t0, 8(s1)
    ld t1, 16(s1)
    bne t0, t1, Lmvp_st
    slli t1, t1, 1
    bnez t1, Lmvp_re
    mv t1, s3
Lmvp_re:
    mv s3, t1
    li t2, SZ_PM_MSG
    mul a1, s3, t2
    ld a0, 0(s1)
    call realloc
    sd a0, 0(s1)
    sd s3, 16(s1)
Lmvp_st:
    ld t0, 0(s1)
    ld t1, 8(s1)
    li t2, SZ_PM_MSG
    mul t3, t1, t2
    add a0, t0, t3
    addi t1, t1, 1
    sd t1, 8(s1)
    mv a1, s2
    li a2, SZ_PM_MSG
    call memcpy
    tail pm_ep_22

.p2align 2
l_agent_push_msg:
    li t0, 0x2000
    add a0, a0, t0
    addi a0, a0, (OFF_AG_MSGS - 0x2000)
    li a2, 16
    j l_msg_vec_push

.p2align 2
l_push_and_emit_msg:
    mv t0, ra
    call pm_pro_20m
    call l_agent_push_msg
    mv s2, a0
    li a1, 4
    mv a2, s2
    call l_emit19
    li a1, 6
    mv a2, s2
    call l_emit19
    tail pm_ep_20

.p2align 2
l_drain_q:
    li t0, 0x2000
    add t1, a0, t0
    addi t1, t1, (OFF_AG_SQ - 0x2000)
    li t2, 24
    mul t3, a1, t2
    add t1, t1, t3
    ld t4, 8(t1)
    bnez t4, Ldq_go
    sd zero, 0(a2)
    li a0, 0
    ret
Ldq_go:
    addi t2, a0, OFF_ACFG_SMODE
    slli t3, a1, 2
    add t2, t2, t3
    lw a3, 0(t2)
    mv a0, t1
    mv a1, a2
    mv a2, a3
    mv t0, ra
    call pm_pro_24m
    ld s5, 8(s1)
    li s4, 1
    li t0, 1
    bne s3, t0, Ldq_one
    mv s4, s5
Ldq_one:
    li t0, SZ_PM_MSG
    mul s6, s4, t0
    mv a0, s6
    call malloc
    mv s3, a0
    ld a1, 0(s1)
    mv a2, s6
    call memcpy
    sub t0, s5, s4
    sd t0, 8(s1)
    beqz t0, Ldq_nm
    ld a0, 0(s1)
    add a1, a0, s6
    li t1, SZ_PM_MSG
    mul a2, t0, t1
    call memmove
Ldq_nm:
    sd s3, 0(s2)
    mv a0, s4
    tail pm_ep_24

.p2align 2
l_find_tool:
    mv t0, ra
    call pm_pro_20m
    mv a0, s2
    call strlen
    mv a2, a0
    addi a0, s1, OFF_AG_TOOLS
    mv a1, s2
    call pm_tool_registry_find
    tail pm_ep_20

.p2align 2
l_name_in_list:
    mv t0, ra
    call pm_pro_22m
Lnil_lp:
    beqz s2, Lnil_no
    ld a0, 0(s1)
    addi s1, s1, 8
    mv a1, s3
    call strcmp
    beqz a0, Lnil_yes
    addi s2, s2, -1
    j Lnil_lp
Lnil_yes:
    tail pm_ep_22_1
Lnil_no:
    tail pm_ep_22_0

.p2align 2
l_push_str_item:
    mv t0, ra
    call pm_pro_22m
    ld s4, 0(s2)
    addi t0, s4, 1
    sd t0, 0(s2)
    slli a1, t0, 3
    ld a0, 0(s1)
    call realloc
    sd a0, 0(s1)
    mv a0, s3
    call strdup
    ld t0, 0(s1)
    slli t1, s4, 3
    add t0, t0, t1
    sd a0, 0(t0)
    tail pm_ep_22

.p2align 2
l_declare_tool_changes_if_needed:
    mv t0, ra
    call pm_pro_24m
    addi sp, sp, -208
    li t0, 0x2000
    add s2, s1, t0
    sd zero, 0(sp)
    sd zero, 8(sp)
    sd zero, 16(sp)
    sd zero, 24(sp)
    ld s3, (OFF_AG_TOOLS + OFF_TREG_COUNT - 0x2000)(s2)
    addi s4, s1, (OFF_AG_TOOLS + OFF_TREG_TOOLS)
Ldtc_al:
    beqz s3, Ldtc_ri
    ld s5, OFF_TDEF_NAME(s4)
    ld a0, (OFF_AG_DECL - 0x2000)(s2)
    ld a1, (OFF_AG_DECL_CNT - 0x2000)(s2)
    mv a2, s5
    call l_name_in_list
    bnez a0, Ldtc_an
    mv a0, sp
    addi a1, sp, 16
    mv a2, s5
    call l_push_str_item
Ldtc_an:
    addi s4, s4, SZ_PM_TOOL_DEF
    addi s3, s3, -1
    j Ldtc_al
Ldtc_ri:
    ld s3, (OFF_AG_DECL_CNT - 0x2000)(s2)
    ld s4, (OFF_AG_DECL - 0x2000)(s2)
Ldtc_rl:
    beqz s3, Ldtc_chk
    ld s5, 0(s4)
    addi s4, s4, 8
    mv a0, s1
    mv a1, s5
    call l_find_tool
    bnez a0, Ldtc_rn
    addi a0, sp, 8
    addi a1, sp, 24
    mv a2, s5
    call l_push_str_item
Ldtc_rn:
    addi s3, s3, -1
    j Ldtc_rl
Ldtc_chk:
    ld t0, 16(sp)
    ld t1, 24(sp)
    or t2, t0, t1
    beqz t2, Ldtc_dn
    li a0, CS_EMPTY
    call pm_sp
    mv a1, a0
    addi a0, sp, 32
    call pm_msg_system
    ld t0, 0(sp)
    ld t1, 16(sp)
    sd t0, (32 + OFF_MSG_TADD)(sp)
    sd t1, (32 + OFF_MSG_TADD_CNT)(sp)
    ld t0, 8(sp)
    ld t1, 24(sp)
    sd t0, (32 + OFF_MSG_TREM)(sp)
    sd t1, (32 + OFF_MSG_TREM_CNT)(sp)
    ld a0, (OFF_AG_DECL - 0x2000)(s2)
    ld a1, (OFF_AG_DECL_CNT - 0x2000)(s2)
    call l_free_str_list
    ld s3, (OFF_AG_TOOLS + OFF_TREG_COUNT - 0x2000)(s2)
    mv a0, s3
    bnez a0, Ldtc_c1
    li a0, 1
Ldtc_c1:
    li a1, 8
    call calloc
    sd a0, (OFF_AG_DECL - 0x2000)(s2)
    sd s3, (OFF_AG_DECL_CNT - 0x2000)(s2)
    mv s6, a0
    addi s4, s1, (OFF_AG_TOOLS + OFF_TREG_TOOLS)
Ldtc_cp:
    beqz s3, Ldtc_em
    ld a0, OFF_TDEF_NAME(s4)
    call strdup
    sd a0, 0(s6)
    addi s6, s6, 8
    addi s4, s4, SZ_PM_TOOL_DEF
    addi s3, s3, -1
    j Ldtc_cp
Ldtc_em:
    mv a0, s1
    addi a1, sp, 32
    call l_push_and_emit_msg
Ldtc_dn:
    tail pm_ep_24

.globl pm_agent_init
.p2align 2
pm_agent_init:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -176
    call pm_str_ensure
    li t0, 0x2000
    add s3, s1, t0
    mv a0, s1
    li a1, SZ_PM_AGENT
    call pm_zero
    beqz s2, Lai_nc
    mv a0, s1
    mv a1, s2
    li a2, SZ_PM_AGENT_CFG
    call memcpy
Lai_nc:
    ld t0, OFF_ACFG_CWD(s1)
    bnez t0, Lai_cwd
    li a0, TS_DOT
    call pm_sp
    sd a0, OFF_ACFG_CWD(s1)
Lai_cwd:
    lw t0, OFF_ACFG_TEXEC(s1)
    bnez t0, Lai_tx
    li t0, 2
    sw t0, OFF_ACFG_TEXEC(s1)
Lai_tx:
    addi a0, s1, OFF_AG_TOOLS
    call pm_tool_registry_init
    fence rw, w
    sb zero, (OFF_AG_SIG - 0x2000)(s3)
    fence rw, w
    sb zero, (OFF_AG_STREAMING - 0x2000)(s3)
    ld a1, OFF_ACFG_SYS(s1)
    beqz a1, Lai_dn
    lbu t0, 0(a1)
    beqz t0, Lai_dn
    mv a0, sp
    call pm_msg_system
    sd zero, OFF_MSG_TS(sp)
    mv a0, s1
    mv a1, sp
    call l_agent_push_msg
Lai_dn:
    tail pm_ep_22

.globl pm_agent_destroy
.p2align 2
pm_agent_destroy:
    mv t0, ra
    call pm_pro_20m
    li t0, 0x2000
    add s2, s1, t0
    addi a0, s1, OFF_AG_TOOLS
    call pm_tool_registry_destroy
    ld a0, (OFF_AG_MSGS - 0x2000)(s2)
    ld a1, (OFF_AG_MSG_CNT - 0x2000)(s2)
    li a2, 1
    call l_free_msgs
    mv a0, s1
    call pm_agent_clear_queues
    ld a0, (OFF_AG_SQ - 0x2000)(s2)
    call free
    ld a0, (OFF_AG_FQ - 0x2000)(s2)
    call free
    ld a0, (OFF_AG_DECL - 0x2000)(s2)
    ld a1, (OFF_AG_DECL_CNT - 0x2000)(s2)
    call l_free_str_list
    ld a0, (OFF_AG_GATES - 0x2000)(s2)
    ld a1, (OFF_AG_GATE_CNT - 0x2000)(s2)
    call l_free_str_list
    ld a0, (OFF_AG_ERRMSG - 0x2000)(s2)
    call free
    mv a0, s1
    li a1, SZ_PM_AGENT
    call pm_zero
    tail pm_ep_20

.globl pm_agent_subscribe
.p2align 2
pm_agent_subscribe:
    li t0, 0x2000
    add a3, a0, t0
    ld a4, (OFF_AG_LCNT - 0x2000)(a3)
    addi a5, a3, (OFF_AG_LINS - 0x2000)
    addi a6, a3, (OFF_AG_LCTXS - 0x2000)
    li a7, 0
Las_lp:
    bgeu a7, a4, Las_use
    slli t0, a7, 3
    add t1, a5, t0
    ld t2, 0(t1)
    beqz t2, Las_use
    addi a7, a7, 1
    li t3, 16
    bltu a7, t3, Las_lp
    li a0, -1
    ret
Las_use:
    li t3, 16
    bgeu a7, t3, Las_full
    slli t0, a7, 3
    add t1, a5, t0
    sd a1, 0(t1)
    add t1, a6, t0
    sd a2, 0(t1)
    bltu a7, a4, Las_r
    addi t2, a7, 1
    sd t2, (OFF_AG_LCNT - 0x2000)(a3)
Las_r:
    sext.w a0, a7
    ret
Las_full:
    li a0, -1
    ret

.globl pm_agent_unsubscribe
.p2align 2
pm_agent_unsubscribe:
    sext.w a1, a1
    bltz a1, Lau_r
    li t0, 0x2000
    add a2, a0, t0
    ld a3, (OFF_AG_LCNT - 0x2000)(a2)
    bgeu a1, a3, Lau_r
    slli t0, a1, 3
    addi a4, a2, (OFF_AG_LINS - 0x2000)
    add a4, a4, t0
    sd zero, 0(a4)
    addi a5, a2, (OFF_AG_LCTXS - 0x2000)
    add a5, a5, t0
    sd zero, 0(a5)
Lau_r:
    ret

.globl pm_agent_steer
.p2align 2
pm_agent_steer:
    li t0, 0x2000
    add a0, a0, t0
    addi a0, a0, (OFF_AG_SQ - 0x2000)
    li a2, 8
    j l_msg_vec_push

.globl pm_agent_follow_up
.p2align 2
pm_agent_follow_up:
    li t0, 0x2000
    add a0, a0, t0
    addi a0, a0, (OFF_AG_FQ - 0x2000)
    li a2, 8
    j l_msg_vec_push

.globl pm_agent_clear_queues
.p2align 2
pm_agent_clear_queues:
    mv t0, ra
    call pm_pro_20m
    li t0, 0x2000
    add s2, s1, t0
    ld a0, (OFF_AG_SQ - 0x2000)(s2)
    ld a1, (OFF_AG_SQ_CNT - 0x2000)(s2)
    li a2, 0
    call l_free_msgs
    sd zero, (OFF_AG_SQ_CNT - 0x2000)(s2)
    ld a0, (OFF_AG_FQ - 0x2000)(s2)
    ld a1, (OFF_AG_FQ_CNT - 0x2000)(s2)
    li a2, 0
    call l_free_msgs
    sd zero, (OFF_AG_FQ_CNT - 0x2000)(s2)
    tail pm_ep_20

.globl pm_agent_abort
.p2align 2
pm_agent_abort:
    li t0, 0x2000
    add a1, a0, t0
    li t1, 1
    fence rw, w
    sb t1, (OFF_AG_SIG - 0x2000)(a1)
    ret

.globl pm_agent_reset
.p2align 2
pm_agent_reset:
    li t0, 0x2000
    add t1, a0, t0
    lbu t2, (OFF_AG_STREAMING - 0x2000)(t1)
    fence r, rw
    beqz t2, Lar_ok
    li a0, -1
    ret
Lar_ok:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -176
    li t0, 0x2000
    add s2, s1, t0
    li s3, 0
    ld a1, (OFF_AG_MSGS - 0x2000)(s2)
    ld s4, (OFF_AG_MSG_CNT - 0x2000)(s2)
    beqz s4, Lar_nb
    lw t0, OFF_MSG_ROLE(a1)
    bnez t0, Lar_nb
    li s3, 1
    mv a0, sp
    call pm_msg_clone
Lar_nb:
    ld a0, (OFF_AG_MSGS - 0x2000)(s2)
    mv a1, s4
    li a2, 0
    call l_free_msgs
    sd zero, (OFF_AG_MSG_CNT - 0x2000)(s2)
    beqz s3, Lar_sp
    mv a0, s1
    mv a1, sp
    call l_agent_push_msg
Lar_sp:
    ld a0, (OFF_AG_ERRMSG - 0x2000)(s2)
    call free
    sd zero, (OFF_AG_ERRMSG - 0x2000)(s2)
    mv a0, s1
    call pm_agent_clear_queues
    tail pm_ep_22_0

.p2align 2
l_opt_lock:
    beqz a0, Lol_r
    bnez a1, Lol_l
    tail pthread_mutex_unlock
Lol_l:
    tail pthread_mutex_lock
Lol_r:
    ret

.p2align 2
l_guarded_tool_update:
    lbu t0, OFF_GATE_SETTLED(a1)
    fence r, rw
    bnez t0, Lgtu_r
    mv t0, ra
    call pm_pro_20m
    ld a0, OFF_GATE_LOCK(s2)
    li a1, 1
    call l_opt_lock
    lbu t0, OFF_GATE_SETTLED(s2)
    fence r, rw
    bnez t0, Lgtu_u
    ld a0, OFF_GATE_AGENT(s2)
    li a1, 8
    ld a2, OFF_GATE_TC(s2)
    mv a3, s1
    call l_emit_tool_ev
Lgtu_u:
    ld a0, OFF_GATE_LOCK(s2)
    li a1, 0
    call l_opt_lock
    tail pm_ep_20
Lgtu_r:
    ret

.p2align 2
l_prepare_one_call:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -304
    mv a0, s4
    li a1, SZ_PCALL
    call pm_zero
    sd s1, OFF_PC_AGENT(s4)
    sd s2, OFF_PC_TC(s4)
    addi a0, s4, OFF_PC_ARENA
    li a1, 65536
    call pm_arena_init
    beqz s3, Lpoc_ab
    li a0, AG_FMT_SKIP
    ld a3, OFF_TC_NAME(s2)
    j Lpoc_ff
Lpoc_ab:
    li t0, 0x2000
    add s10, s1, t0
    addi s10, s10, (OFF_AG_SIG - 0x2000)
    lbu t0, 0(s10)
    fence r, rw
    beqz t0, Lpoc_fn
    li a0, TS_OP_ABORTED
    j Lpoc_sf0
Lpoc_fn:
    mv a0, s1
    ld a1, OFF_TC_NAME(s2)
    call l_find_tool
    mv s5, a0
    bnez s5, Lpoc_ps
    ld t0, OFF_ACFG_MISS(s1)
    beqz t0, Lpoc_nfd
    ld a0, OFF_TC_NAME(s2)
    ld a1, OFF_ACFG_HCTX(s1)
    jalr t0
    bnez a0, Lpoc_f0
Lpoc_nfd:
    li a0, AG_FMT_NF
    ld a3, OFF_TC_NAME(s2)
    j Lpoc_ff
Lpoc_ps:
    sd zero, 272(sp)
    addi a0, s4, OFF_PC_ARENA
    ld a1, OFF_TC_ARGS(s2)
    ld a2, OFF_TC_ARGS_LEN(s2)
    addi a3, sp, 272
    call pm_json_parse
    mv s6, a0
    beqz s6, Lpoc_bj
    lw t0, OFF_JVAL_TYPE(s6)
    li t1, 5
    beq t0, t1, Lpoc_pr
Lpoc_bj:
    ld a0, 272(sp)
    bnez a0, Lpoc_f0
    li a0, AG_INV_JSON
    j Lpoc_sf0
Lpoc_pr:
    ld t0, OFF_TDEF_PREP(s5)
    beqz t0, Lpoc_ri
    addi a0, s4, OFF_PC_ARENA
    mv a1, s6
    jalr t0
    mv s6, a0
Lpoc_ri:
    ld s7, OFF_TDEF_REQ_CNT(s5)
    addi s8, s5, OFF_TDEF_REQ
Lpoc_rl:
    beqz s7, Lpoc_bf
    ld s9, 0(s8)
    addi s8, s8, 8
    mv a0, s6
    mv a1, s9
    call pm_json_obj_get
    bnez a0, Lpoc_rn
    li a0, AG_FMT_MARG
    mv a3, s9
    j Lpoc_ff
Lpoc_rn:
    addi s7, s7, -1
    j Lpoc_rl
Lpoc_bf:
    ld t0, OFF_ACFG_BEFORE(s1)
    beqz t0, Lpoc_ok
    addi a0, sp, 280
    mv a1, s2
    mv a2, s6
    mv a3, s10
    ld a4, OFF_ACFG_HCTX(s1)
    jalr t0
    lbu t0, 0(s10)
    fence r, rw
    lbu t1, (280 + OFF_BTR_BLOCK)(sp)
    or t2, t0, t1
    beqz t2, Lpoc_ok
    lbu s10, (280 + OFF_BTR_TERM)(sp)
    beqz t0, Lpoc_br
    li a0, TS_OP_ABORTED
    j Lpoc_sfl
Lpoc_br:
    ld a0, (280 + OFF_BTR_REASON)(sp)
    bnez a0, Lpoc_fl
    li a0, AG_BLOCKED
Lpoc_sfl:
    call pm_sp
    j Lpoc_fl
Lpoc_ok:
    sd s5, OFF_PC_TOOL(s4)
    sd s6, OFF_PC_ARGS(s4)
    j Lpoc_r
Lpoc_ff:
    mv s9, a3
    call pm_sp
    mv a2, a0
    addi a0, sp, 16
    li a1, 256
    mv a3, s9
    call snprintf
    addi a0, sp, 16
    j Lpoc_f0
Lpoc_sf0:
    call pm_sp
Lpoc_f0:
    li s10, 0
Lpoc_fl:
    li t0, 1
    sb t0, OFF_PC_IMM(s4)
    mv a1, a0
    addi a0, s4, OFF_PC_RES
    call pm_tool_result_err
    sb s10, (OFF_PC_RES + OFF_TRES_TERM)(s4)
Lpoc_r:
    tail pm_ep_28

.p2align 2
l_execute_and_finalize_call:
    mv t0, ra
    call pm_pro_24m
    addi sp, sp, -32
    ld s2, OFF_PC_AGENT(s1)
    li t0, 0x2000
    add s3, s2, t0
    lbu t0, (OFF_AG_SIG - 0x2000)(s3)
    fence r, rw
    beqz t0, Leaf_run
    li a0, TS_OP_ABORTED
    call pm_sp
    mv a1, a0
    addi a0, s1, OFF_PC_RES
    call pm_tool_result_err
    j Leaf_em
Leaf_run:
    li a0, 1
    li a1, SZ_GATE
    call calloc
    mv s4, a0
    ld t0, OFF_PC_TC(s1)
    sd s2, OFF_GATE_AGENT(s4)
    sd t0, OFF_GATE_TC(s4)
    ld a0, OFF_PC_LOCK(s1)
    sd a0, OFF_GATE_LOCK(s4)
    li a1, 1
    call l_opt_lock
    ld s5, (OFF_AG_GATE_CNT - 0x2000)(s3)
    addi t0, s5, 1
    sd t0, (OFF_AG_GATE_CNT - 0x2000)(s3)
    slli a1, t0, 3
    ld a0, (OFF_AG_GATES - 0x2000)(s3)
    call realloc
    sd a0, (OFF_AG_GATES - 0x2000)(s3)
    slli t0, s5, 3
    add t0, a0, t0
    sd s4, 0(t0)
    ld a0, OFF_PC_LOCK(s1)
    li a1, 0
    call l_opt_lock
    call pm_cntvct
    mv s5, a0
    addi a0, s1, OFF_PC_RES
    ld t0, OFF_PC_TC(s1)
    ld a1, OFF_TC_ID(t0)
    ld a2, OFF_PC_ARGS(s1)
    ld a3, OFF_ACFG_CWD(s2)
    addi a4, s3, (OFF_AG_SIG - 0x2000)
    lla a5, l_guarded_tool_update
    mv a6, s4
    ld t0, OFF_PC_TOOL(s1)
    ld t1, OFF_TDEF_EXEC(t0)
    ld a7, OFF_TDEF_UDATA(t0)
    jalr t1
    call pm_cntvct
    sub s5, a0, s5
    li t0, 1
    fence rw, w
    sb t0, OFF_GATE_SETTLED(s4)
    mv a0, s5
    call pm_ticks_to_ms
    fsd fa0, (OFF_PC_RES + OFF_TRES_DUR)(s1)
    li t0, 1
    sb t0, (OFF_PC_RES + OFF_TRES_HAS_DUR)(s1)
    ld t0, OFF_ACFG_AFTER(s2)
    beqz t0, Leaf_em
    mv a0, sp
    ld a1, OFF_PC_TC(s1)
    addi a2, s1, OFF_PC_RES
    addi a3, s3, (OFF_AG_SIG - 0x2000)
    ld a4, OFF_ACFG_HCTX(s2)
    jalr t0
    lbu t0, OFF_ATR_OC(sp)
    beqz t0, Leaf_ce
    ld a0, (OFF_PC_RES + OFF_TRES_TEXT)(s1)
    call free
    ld a0, OFF_ATR_CONTENT(sp)
    addi a1, s1, (OFF_PC_RES + OFF_TRES_TEXT)
    call l_dup_str_len
Leaf_ce:
    lbu t0, OFF_ATR_OE(sp)
    beqz t0, Leaf_ct
    lbu t0, OFF_ATR_IS_ERR(sp)
    sb t0, (OFF_PC_RES + OFF_TRES_IS_ERR)(s1)
Leaf_ct:
    lbu t0, OFF_ATR_OT(sp)
    beqz t0, Leaf_cu
    lbu t0, OFF_ATR_TERM(sp)
    sb t0, (OFF_PC_RES + OFF_TRES_TERM)(s1)
Leaf_cu:
    lbu t0, OFF_ATR_OU(sp)
    beqz t0, Leaf_em
    li t0, 1
    sb t0, (OFF_PC_RES + OFF_TRES_HAS_USAGE)(s1)
    ld t0, OFF_ATR_UTOT(sp)
    sd t0, (OFF_PC_RES + OFF_TRES_UTOT)(s1)
Leaf_em:
    ld a0, OFF_PC_LOCK(s1)
    li a1, 1
    call l_opt_lock
    mv a0, s2
    li a1, 9
    ld a2, OFF_PC_TC(s1)
    addi a3, s1, OFF_PC_RES
    call l_emit_tool_ev
    ld a0, OFF_PC_LOCK(s1)
    li a1, 0
    call l_opt_lock
    tail pm_ep_24_0

.p2align 2
l_make_tool_result_msg:
    mv t0, ra
    call pm_pro_22m
    mv a0, s1
    li a1, SZ_PM_MSG
    call pm_zero
    li t0, 3
    sw t0, OFF_MSG_ROLE(s1)
    ld a0, OFF_TC_ID(s2)
    call strdup
    sd a0, OFF_MSG_TCID(s1)
    ld a0, OFF_TC_NAME(s2)
    call strdup
    sd a0, OFF_MSG_TNAME(s1)
    ld a0, OFF_TRES_TEXT(s3)
    ld a1, OFF_TRES_TEXT_LEN(s3)
    sd a1, OFF_MSG_TEXT_LEN(s1)
    bnez a0, Lmtr_ht
    li a0, CS_EMPTY
    call pm_sp
    li a1, 0
Lmtr_ht:
    call strndup
    sd a0, OFF_MSG_TEXT(s1)
    lbu t0, OFF_TRES_IS_ERR(s3)
    sb t0, OFF_MSG_IS_ERR(s1)
    ld t0, OFF_TRES_DUR(s3)
    sd t0, OFF_MSG_DUR(s1)
    lbu t0, OFF_TRES_HAS_DUR(s3)
    sb t0, OFF_MSG_HAS_DUR(s1)
    lbu t0, OFF_TRES_HAS_USAGE(s3)
    beqz t0, Lmtr_ts
    ld t0, OFF_TRES_UTOT(s3)
    sd t0, (OFF_MSG_USAGE + OFF_USG_TOT)(s1)
Lmtr_ts:
    call pm_now_ms
    sd a0, OFF_MSG_TS(s1)
    mv a0, s1
    tail pm_ep_22

.p2align 2
l_on_stream_delta:
    mv t0, ra
    call pm_pro_22m
    ld s4, OFF_DCTX_PARTIAL(s3)
    ld a0, OFF_MSG_TEXT(s4)
    ld t0, OFF_MSG_TEXT_LEN(s4)
    add a1, t0, s2
    addi a1, a1, 1
    call realloc
    beqz a0, Losd_dn
    sd a0, OFF_MSG_TEXT(s4)
    ld t0, OFF_MSG_TEXT_LEN(s4)
    add a0, a0, t0
    mv a1, s1
    mv a2, s2
    call memcpy
    ld t0, OFF_MSG_TEXT(s4)
    ld t1, OFF_MSG_TEXT_LEN(s4)
    add t1, t1, s2
    sd t1, OFF_MSG_TEXT_LEN(s4)
    add t0, t0, t1
    sb zero, 0(t0)
    ld a0, OFF_DCTX_AGENT(s3)
    li a1, 5
    mv a2, s4
    mv a3, s1
    call l_emit_msg_ev
Losd_dn:
    tail pm_ep_22

.p2align 2
l_run_loop_core:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -512
    sext.w s7, s2
    mv s8, s3
    mv s9, s4
    li t0, 0x2000
    add s2, s1, t0
    li t0, 1
    fence rw, w
    sb t0, (OFF_AG_STREAMING - 0x2000)(s2)
    fence rw, w
    sb zero, (OFF_AG_SIG - 0x2000)(s2)
    ld a0, (OFF_AG_ERRMSG - 0x2000)(s2)
    call free
    sd zero, (OFF_AG_ERRMSG - 0x2000)(s2)
    li a1, 0
    li a2, 0
    call l_emit19
    li a1, 2
    li a2, 0
    call l_emit19
    mv a0, s1
    call l_declare_tool_changes_if_needed
    beqz s7, Lrlc_id
Lrlc_il:
    beqz s9, Lrlc_id
    addi a0, sp, 264
    mv a1, s8
    call pm_msg_clone
    mv a0, s1
    addi a1, sp, 264
    call l_push_and_emit_msg
    addi s8, s8, SZ_PM_MSG
    addi s9, s9, -1
    j Lrlc_il
Lrlc_id:
    mv a0, s1
    li a1, 0
    mv a2, sp
    call l_drain_q
    mv s3, a0
    li s4, 1
    li s5, 0
Lrlc_out:
    li s6, 1
Lrlc_in:
    bnez s6, Lrlc_ib
    beqz s3, Lrlc_ind
Lrlc_ib:
    bnez s4, Lrlc_nf
    li a1, 2
    li a2, 0
    call l_emit19
Lrlc_nf:
    li s4, 0
    mv a0, s1
    call l_declare_tool_changes_if_needed
    ld s7, 0(sp)
Lrlc_pl:
    beqz s3, Lrlc_pd
    mv a0, s1
    mv a1, s7
    call l_push_and_emit_msg
    addi s7, s7, SZ_PM_MSG
    addi s3, s3, -1
    j Lrlc_pl
Lrlc_pd:
    ld a0, 0(sp)
    call free
    sd zero, 0(sp)
    sd zero, 464(sp)
    ld t0, (OFF_AG_MSGS - 0x2000)(s2)
    ld t1, (OFF_AG_MSG_CNT - 0x2000)(s2)
    sd t0, 472(sp)
    sd t1, 480(sp)
    ld t2, OFF_ACFG_XFORM(s1)
    ld t3, OFF_ACFG_FILTER(s1)
    or t2, t2, t3
    bnez t2, Lrlc_nc
Lrlc_cs:
    beqz t1, Lrlc_ds
    lw t4, OFF_MSG_ROLE(t0)
    li t5, 4
    beq t4, t5, Lrlc_nc
    addi t0, t0, SZ_PM_MSG
    addi t1, t1, -1
    j Lrlc_cs
Lrlc_nc:
    ld s8, (OFF_AG_MSG_CNT - 0x2000)(s2)
    mv a0, s8
    bnez a0, Lrlc_nc1
    li a0, 1
Lrlc_nc1:
    li a1, SZ_PM_MSG
    call calloc
    mv s7, a0
    sd s7, 464(sp)
    mv s9, s7
    ld s10, (OFF_AG_MSGS - 0x2000)(s2)
    mv t0, s8
Lrlc_cl:
    beqz t0, Lrlc_xf
    sd t0, 480(sp)
    mv a0, s9
    mv a1, s10
    call pm_msg_clone
    addi s9, s9, SZ_PM_MSG
    addi s10, s10, SZ_PM_MSG
    ld t0, 480(sp)
    addi t0, t0, -1
    j Lrlc_cl
Lrlc_xf:
    ld t0, OFF_ACFG_XFORM(s1)
    beqz t0, Lrlc_fi
    mv a0, s7
    mv a1, s8
    addi a2, s2, (OFF_AG_SIG - 0x2000)
    ld a3, OFF_ACFG_HCTX(s1)
    jalr t0
    mv s10, a0
    bgeu s10, s8, Lrlc_xfd
    li t1, SZ_PM_MSG
    mul t2, s10, t1
    add a0, s7, t2
    sub a1, s8, s10
    li a2, 0
    call l_free_msgs
Lrlc_xfd:
    mv s8, s10
Lrlc_fi:
    li s10, 0
    li s9, 0
Lrlc_fl:
    bgeu s9, s8, Lrlc_fd
    li t0, SZ_PM_MSG
    mul t1, s9, t0
    add a0, s7, t1
    ld t2, OFF_ACFG_FILTER(s1)
    beqz t2, Lrlc_fdef
    ld a1, OFF_ACFG_HCTX(s1)
    jalr t2
    j Lrlc_fck
Lrlc_fdef:
    lw t0, OFF_MSG_ROLE(a0)
    li t1, 4
    xor t0, t0, t1
    snez a0, t0
Lrlc_fck:
    beqz a0, Lrlc_fdr
    beq s10, s9, Lrlc_fki
    li a2, SZ_PM_MSG
    mul t0, s10, a2
    add a0, s7, t0
    mul t1, s9, a2
    add a1, s7, t1
    call memcpy
Lrlc_fki:
    addi s10, s10, 1
    j Lrlc_fnx
Lrlc_fdr:
    li t0, SZ_PM_MSG
    mul t1, s9, t0
    add a0, s7, t1
    call pm_msg_free
Lrlc_fnx:
    addi s9, s9, 1
    j Lrlc_fl
Lrlc_fd:
    sd s7, 472(sp)
    sd s10, 480(sp)
Lrlc_ds:
    li a0, CS_EMPTY
    call pm_sp
    mv a1, a0
    addi a0, sp, 96
    li a2, 0
    call pm_msg_assistant
    li a1, 4
    addi a2, sp, 96
    call l_emit19
    addi t0, sp, 96
    sd s1, 16(sp)
    sd t0, 24(sp)
    ld t0, OFF_ACFG_STREAM(s1)
    beqz t0, Lrlc_mk
    addi a0, sp, 264
    ld a1, 472(sp)
    ld a2, 480(sp)
    addi a3, s2, (OFF_AG_SIG - 0x2000)
    lla a4, l_on_stream_delta
    addi a5, sp, 16
    ld a6, OFF_ACFG_SCTX(s1)
    jalr t0
    j Lrlc_as
Lrlc_mk:
    li a0, AG_MOCK
    call pm_sp
    mv a1, a0
    addi a0, sp, 264
    li a2, 0
    call pm_msg_assistant
Lrlc_as:
    ld a0, 464(sp)
    beqz a0, Lrlc_fp
    ld a1, 480(sp)
    li a2, 1
    call l_free_msgs
Lrlc_fp:
    addi a0, sp, 96
    call pm_msg_free
    mv a0, s1
    addi a1, sp, 264
    call l_agent_push_msg
    mv s8, a0
    ld s7, (OFF_AG_MSG_CNT - 0x2000)(s2)
    addi s7, s7, -1
    sd s7, 8(sp)
    li a1, 6
    mv a2, s8
    call l_emit19
    lw t0, OFF_MSG_STOP(s8)
    li t1, 3
    beq t0, t1, Lrlc_se
    li t1, 4
    bne t0, t1, Lrlc_ct
Lrlc_se:
    ld a0, OFF_MSG_ERRMSG(s8)
    beqz a0, Lrlc_eft
    ld a0, (OFF_AG_ERRMSG - 0x2000)(s2)
    call free
    ld a0, OFF_MSG_ERRMSG(s8)
    call strdup
    sd a0, (OFF_AG_ERRMSG - 0x2000)(s2)
Lrlc_eft:
    ld t0, OFF_ACFG_FINISH(s1)
    beqz t0, Lrlc_ete
    mv a0, s8
    li a1, 0
    addi a2, s2, (OFF_AG_SIG - 0x2000)
    ld a3, OFF_ACFG_HCTX(s1)
    jalr t0
Lrlc_ete:
    li a1, 3
    mv a2, s8
    call l_emit19
    j Lrlc_dn
Lrlc_ct:
    ld s10, OFF_MSG_TCS(s8)
    ld s9, OFF_MSG_TC_CNT(s8)
    sd s9, 432(sp)
    li s6, 0
    beqz s9, Lrlc_te
    lw t0, OFF_MSG_STOP(s8)
    addi t0, t0, -2
    seqz s7, t0
    sw s7, 448(sp)
    lw t1, OFF_ACFG_TEXEC(s1)
    addi t1, t1, -1
    seqz t1, t1
    or s7, s7, t1
    addi t1, s9, -1
    seqz t1, t1
    or s7, s7, t1
    bnez s7, Lrlc_sd
    mv s8, s10
    mv t0, s9
Lrlc_ss:
    beqz t0, Lrlc_sd
    sd t0, 440(sp)
    mv a0, s1
    ld a1, OFF_TC_NAME(s8)
    call l_find_tool
    beqz a0, Lrlc_sn
    lw t1, OFF_TDEF_MODE(a0)
    li t2, 1
    bne t1, t2, Lrlc_sn
    li s7, 1
    j Lrlc_sd
Lrlc_sn:
    addi s8, s8, SZ_PM_TOOL_CALL
    ld t0, 440(sp)
    addi t0, t0, -1
    j Lrlc_ss
Lrlc_sd:
    sw s7, 452(sp)
    mv a0, s9
    li a1, SZ_PCALL
    call calloc
    sd a0, 440(sp)
    bnez s7, Lrlc_nmi
    addi a0, sp, 32
    li a1, 0
    call pthread_mutex_init
Lrlc_nmi:
    lw t0, 448(sp)
    xori t0, t0, 1
    sw t0, 456(sp)
    ld s7, 440(sp)
    mv s8, s9
Lrlc_prl:
    mv a0, s1
    li a1, 7
    mv a2, s10
    li a3, 0
    call l_emit_tool_ev
    mv a0, s1
    mv a1, s10
    lw a2, 448(sp)
    mv a3, s7
    call l_prepare_one_call
    lw t0, 452(sp)
    bnez t0, Lrlc_pim
    addi t1, sp, 32
    sd t1, OFF_PC_LOCK(s7)
Lrlc_pim:
    lbu t0, OFF_PC_IMM(s7)
    beqz t0, Lrlc_psq
    mv a0, s1
    li a1, 9
    mv a2, s10
    addi a3, s7, OFF_PC_RES
    call l_emit_tool_ev
    j Lrlc_pnx
Lrlc_psq:
    lw t0, 452(sp)
    beqz t0, Lrlc_pnx
    mv a0, s7
    call l_execute_and_finalize_call
Lrlc_pnx:
    addi s7, s7, SZ_PCALL
    addi s10, s10, SZ_PM_TOOL_CALL
    addi s8, s8, -1
    bnez s8, Lrlc_prl
    lw t0, 452(sp)
    bnez t0, Lrlc_col
    ld s7, 440(sp)
    mv s8, s9
Lrlc_spl:
    lbu t0, OFF_PC_IMM(s7)
    bnez t0, Lrlc_spn
    addi a0, s7, OFF_PC_THREAD
    li a1, 0
    lla a2, l_execute_and_finalize_call
    mv a3, s7
    call pthread_create
    bnez a0, Lrlc_sfb
    li t0, 1
    sb t0, OFF_PC_SPAWN(s7)
    j Lrlc_spn
Lrlc_sfb:
    mv a0, s7
    call l_execute_and_finalize_call
Lrlc_spn:
    addi s7, s7, SZ_PCALL
    addi s8, s8, -1
    bnez s8, Lrlc_spl
    ld s7, 440(sp)
    mv s8, s9
Lrlc_jnl:
    lbu t0, OFF_PC_SPAWN(s7)
    beqz t0, Lrlc_jnn
    ld a0, OFF_PC_THREAD(s7)
    li a1, 0
    call pthread_join
Lrlc_jnn:
    addi s7, s7, SZ_PCALL
    addi s8, s8, -1
    bnez s8, Lrlc_jnl
    addi a0, sp, 32
    call pthread_mutex_destroy
Lrlc_col:
    ld s7, 440(sp)
    mv s8, s9
Lrlc_cll:
    lbu t0, (OFF_PC_RES + OFF_TRES_TERM)(s7)
    bnez t0, Lrlc_kat
    sw zero, 456(sp)
Lrlc_kat:
    addi a0, sp, 264
    ld a1, OFF_PC_TC(s7)
    addi a2, s7, OFF_PC_RES
    call l_make_tool_result_msg
    mv a0, s1
    addi a1, sp, 264
    call l_push_and_emit_msg
    addi a0, s7, OFF_PC_RES
    call pm_tool_result_free
    addi a0, s7, OFF_PC_ARENA
    call pm_arena_destroy
    addi s7, s7, SZ_PCALL
    addi s8, s8, -1
    bnez s8, Lrlc_cll
    lw t0, 456(sp)
    xori s6, t0, 1
    ld a0, 440(sp)
    call free
Lrlc_te:
    ld t0, (OFF_AG_MSGS - 0x2000)(s2)
    ld t1, 8(sp)
    li t2, SZ_PM_MSG
    mul t1, t1, t2
    add s8, t0, t1
    li s7, 0
    ld t0, OFF_ACFG_FINISH(s1)
    beqz t0, Lrlc_emte
    mv a0, s8
    ld a1, 432(sp)
    addi a2, s2, (OFF_AG_SIG - 0x2000)
    ld a3, OFF_ACFG_HCTX(s1)
    jalr t0
    sext.w s7, a0
Lrlc_emte:
    li a1, 3
    mv a2, s8
    call l_emit19
    li t0, 2
    beq s7, t0, Lrlc_dn
    addi t0, s7, -1
    seqz s5, t0
    mv a0, s1
    li a1, 0
    mv a2, sp
    call l_drain_q
    mv s3, a0
    bnez s6, Lrlc_cc
    beqz s3, Lrlc_in
Lrlc_cc:
    li s5, 0
    j Lrlc_in
Lrlc_ind:
    mv a0, s1
    li a1, 1
    mv a2, sp
    call l_drain_q
    mv s3, a0
    bnez s3, Lrlc_co
    beqz s5, Lrlc_dn
Lrlc_co:
    li s5, 0
    j Lrlc_out
Lrlc_dn:
    li a1, 1
    li a2, 0
    call l_emit19
    fence rw, w
    sb zero, (OFF_AG_STREAMING - 0x2000)(s2)
    tail pm_ep_28_0

.globl pm_agent_prompt_messages
.p2align 2
pm_agent_prompt_messages:
    li t0, 0x2000
    add t1, a0, t0
    lbu t2, (OFF_AG_STREAMING - 0x2000)(t1)
    fence r, rw
    beqz t2, Lapm_run
    li a0, -1
    ret
Lapm_run:
    mv a3, a2
    mv a2, a1
    li a1, 1
    j l_run_loop_core

.globl pm_agent_prompt_text
.p2align 2
pm_agent_prompt_text:
    mv t0, ra
    call pm_pro_20m
    addi sp, sp, -176
    mv a0, sp
    mv a1, s2
    call pm_msg_user
    mv a0, s1
    mv a1, sp
    li a2, 1
    call pm_agent_prompt_messages
    mv s2, a0
    mv a0, sp
    call pm_msg_free
    mv a0, s2
    tail pm_ep_20

.globl pm_agent_continue
.p2align 2
pm_agent_continue:
    li t0, 0x2000
    add t1, a0, t0
    lbu t2, (OFF_AG_STREAMING - 0x2000)(t1)
    fence r, rw
    beqz t2, Lac_nb
    li a0, -1
    ret
Lac_nb:
    ld t2, (OFF_AG_MSGS - 0x2000)(t1)
    ld t3, (OFF_AG_MSG_CNT - 0x2000)(t1)
    bnez t3, Lac_hm
    li a0, -2
    ret
Lac_hm:
    addi t3, t3, -1
    li t4, SZ_PM_MSG
    mul t3, t3, t4
    add t2, t2, t3
    lw t3, OFF_MSG_ROLE(t2)
    li t4, 2
    beq t3, t4, Lac_aa
    li a1, 0
    li a2, 0
    li a3, 0
    j l_run_loop_core
Lac_aa:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -16
    li a1, 0
    mv a2, sp
    call l_drain_q
    bnez a0, Lac_gq
    mv a0, s1
    li a1, 1
    mv a2, sp
    call l_drain_q
    bnez a0, Lac_gq
    li a0, -3
    j Lac_r
Lac_gq:
    mv s3, a0
    ld s4, 0(sp)
    mv a0, s1
    li a1, 1
    mv a2, s4
    mv a3, s3
    call l_run_loop_core
    mv s2, a0
    mv a0, s4
    mv a1, s3
    li a2, 1
    call l_free_msgs
    mv a0, s2
Lac_r:
    tail pm_ep_22

.section .note.GNU-stack,"",@progbits

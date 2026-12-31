.include "pm_asm_abi_linux_riscv64.inc"
.include "pm_common_defs.inc"

.equ CB_FL_REQ_CID, 1
.equ CB_FL_STRICT_PFX, 2
.equ CB_FL_BARE_CODE, 4
.equ CB_FL_HASH_STATE, 8

.equ OFF_CB_FD, 0
.equ OFF_CB_PORT, 4
.equ OFF_CB_FLAGS, 6
.equ OFF_CB_PATH, 8
.equ OFF_CB_STATE, 16
.equ OFF_CB_PFX, 24
.equ OFF_CB_UI, 32
.equ OFF_CB_SIG, 40
.equ OFF_CB_TIMEOUT, 48
.equ OFF_CB_CODE, 56
.equ OFF_CB_CID, 64
.equ SZ_CB_CFG, 80

.equ OFF_DP_FN, 0
.equ OFF_DP_CTX, 8
.equ OFF_DP_SIG, 16
.equ OFF_DP_UI, 24
.equ OFF_DP_INT_S, 32
.equ OFF_DP_EXP_S, 40
.equ OFF_DP_WAIT0, 48
.equ SZ_DP_OPT, 64

.equ OFF_CDP_URL, 0
.equ OFF_CDP_DAI, 8
.equ OFF_CDP_UC, 16
.equ OFF_CDP_SIG, 24
.equ OFF_CDP_CODE, 32
.equ OFF_CDP_VERIF, 40
.equ SZ_CDP_CTX, 48

.equ OFF_SDP_URL, 0
.equ OFF_SDP_CID, 8
.equ OFF_SDP_DCODE, 16
.equ OFF_SDP_SIG, 24
.equ OFF_SDP_UI, 32
.equ OFF_SDP_CRED, 40
.equ OFF_SDP_IDTOK, 48
.equ OFF_SDP_SKEW, 56
.equ OFF_SDP_MODE, 64
.equ SZ_SDP_CTX, 80

.equ SEC_BUF_INIT_CAP, 32768

.equ SZ_DEV_DESC, 24
.equ OFF_DD_UMODE, 0
.equ OFF_DD_BASE, 2
.equ OFF_DD_DEVP, 4
.equ OFF_DD_TOKP, 6
.equ OFF_DD_CID, 8
.equ OFF_DD_SCOPE, 10
.equ OFF_DD_REF, 12
.equ OFF_DD_EXP, 14
.equ OFF_DD_INT, 16
.equ OFF_DD_SKEWS, 18
.equ OFF_DD_URIM, 20
.equ OFF_DD_WAIT0, 21
.equ OFF_DD_MODE, 22

.equ SZ_REF_DESC, 14
.equ OFF_RD_UMODE, 0
.equ OFF_RD_BASE, 2
.equ OFF_RD_TOKP, 4
.equ OFF_RD_CID, 6
.equ OFF_RD_SKEWS, 8
.equ OFF_RD_KIND, 10
.equ OFF_RD_ACCEPT, 11
.equ OFF_RD_PFLAGS, 12

.section .rodata
.p2align 1
Lstd_dev_tbl:
    .hword 0, OS_XAI_BASE, OS_XAI_DEV_P, OS_XAI_TOK_P, OS_XAI_CID, OS_XAI_SCOPE, OS_ORIGINATOR, 0, 0, 300
    .byte 0, 1, 0, 0
    .hword 1, 0, OS_KIMI_DEV_P, OS_KIMI_TOK_P, OS_KIMI_CID, 0, 0, 900, 5, 0
    .byte 1, 1, 1, 0
    .hword 0, OS_META_AUTH_BASE, OS_META_DEV_P, OS_META_TOK_P, OS_META_CID, 0, 0, 900, 0, 0
    .byte 2, 1, 2, 0
    .hword 2, 0, OS_RAD_DEV_P, OS_RAD_TOK_P, OS_RAD_CID, OS_RAD_SCOPE, 0, 0, 0, 60
    .byte 3, 0, 3, 0

.p2align 1
Lstd_ref_tbl:
    .hword 0, OS_OAI_BASE, OS_CODEX_TOK_P, OS_CODEX_CID, 0
    .byte 0, 0, 0, 0
    .hword 0, OS_OAI_BASE, OS_CGPT_TOK_P, 0, 0
    .byte 1, 1, 0, 0
    .hword 0, OS_XAI_BASE, OS_XAI_TOK_P, OS_XAI_CID, 300
    .byte 2, 1, 1, 0
    .hword 1, 0, OS_KIMI_TOK_P, OS_KIMI_CID, 0
    .byte 3, 1, 0, 0
    .hword 2, 0, OS_RAD_TOK_P, OS_RAD_CID, 60
    .byte 4, 1, 2, 0

.p2align 1
Lcf_tbl:
    .hword OFF_AC_KEY, CAP_AC_KEY
    .hword OFF_AC_REFRESH, CAP_AC_REFRESH
    .hword OFF_AC_EXTRA_ID, CAP_AC_EXTRA_ID
    .hword OFF_AC_EXTRA_SC, CAP_AC_EXTRA_SC

Lxdg_open_bin:
    .asciz "/usr/bin/xdg-open"

.text

.globl pm_oauth_test_override
.weak pm_oauth_test_override
.p2align 2
pm_oauth_test_override:
    li a0, 0
    ret

.p2align 2
l_tov:
    mv t0, ra
    call pm_pro_20
    call pm_sp
    call pm_oauth_test_override
    beqz a0, Ltov_0
    lbu t0, 0(a0)
    bnez t0, Ltov_ret
Ltov_0:
    li a0, 0
Ltov_ret:
    tail pm_ep_20

.p2align 2
l_tov_u64:
    mv t0, ra
    call pm_pro_20m
    mv a0, s1
    call l_tov
    beqz a0, Ltovu_def
    li a1, 0
    li a2, 10
    call strtoull
    bnez a0, Ltovu_ret
Ltovu_def:
    mv a0, s2
Ltovu_ret:
    tail pm_ep_20

.p2align 2
l_ui_status:
    beqz a0, Luis_ret
    ld t0, OFF_OUI_STATUS(a0)
    beqz t0, Luis_ret
    mv a2, t0
    mv t0, ra
    call pm_pro_22m
    mv a0, s2
    call pm_sp
    ld a1, OFF_OUI_CTX(s1)
    jalr s3
    tail pm_ep_22
Luis_ret:
    ret

.p2align 2
l_ui_show:
    beqz a0, Luish_ret
    ld t0, OFF_OUI_SHOW(a0)
    beqz t0, Luish_ret
    mv a3, t0
    mv t0, ra
    call pm_pro_22m
    mv a0, s2
    mv a1, s3
    ld a2, OFF_OUI_CTX(s1)
    jalr s4
    tail pm_ep_22
Luish_ret:
    ret

.p2align 2
l_is_aborted:
    beqz a0, Liab_0
    lbu a0, 0(a0)
    fence r, rw
    snez a0, a0
    ret
Liab_0:
    li a0, 0
    ret

.p2align 2
l_sec_buf_init_n:
    li a2, SEC_BUF_INIT_CAP
    tail pm_buf_init_n

.p2align 2
l_jgs_ne:
    mv t0, ra
    call pm_pro_20m
    mv s2, a2
    call pm_jgs
    beqz a0, Ljne_0
    ld t0, 8(s2)
    snez a0, t0
    tail pm_ep_20
Ljne_0:
    tail pm_ep_20_0

.p2align 2
l_cred_fill:
    mv t0, ra
    call pm_pro_24m
    mv a0, s1
    call pm_auth_zero_cred
    li t0, 2
    sw t0, OFF_AC_TYPE(s1)
    sd s3, OFF_AC_EXPIRES(s1)
    lla s5, Lcf_tbl
    li s6, 0
Lcf_l:
    li t0, 4
    bgeu s6, t0, Lcf_ok
    lhu t0, 0(s5)
    lhu t1, 2(s5)
    addi s5, s5, 4
    ld a1, 0(s4)
    ld a2, 8(s4)
    addi s4, s4, 16
    beqz a2, Lcf_nx
    bgeu a2, t1, Lcf_long
    add a0, s1, t0
    add t2, a0, a2
    sb zero, 0(t2)
    call memcpy
Lcf_nx:
    addi s6, s6, 1
    j Lcf_l
Lcf_ok:
    tail pm_ep_24_0
Lcf_long:
    mv a0, s1
    call pm_auth_zero_cred
    mv a0, s2
    li a1, OS_ST_TOKEN_LONG
    call l_ui_status
    tail pm_ep_24_m1

.p2align 2
l_base_url:
    mv t0, ra
    call pm_pro_22m
    mv a0, s3
    call l_tov
    bnez a0, Lbu_app
    mv a0, s2
    call pm_sp
Lbu_app:
    mv a1, a0
    mv a0, s1
    call pm_buf_append_cstr
    mv a0, s1
    call pm_buf_strip_slash
    tail pm_ep_22

.p2align 2
l_kimi_base_url:
    mv t0, ra
    call pm_pro_20m
    li a0, OS_TENV_BASE
    call l_tov
    bnez a0, Lkbu_app
    li a0, OS_ENV_KIMI_1
    call pm_senv
    beqz a0, Lkbu_e2
    lbu t0, 0(a0)
    bnez t0, Lkbu_app
Lkbu_e2:
    li a0, OS_ENV_KIMI_2
    call pm_senv
    beqz a0, Lkbu_def
    lbu t0, 0(a0)
    bnez t0, Lkbu_app
Lkbu_def:
    li a0, OS_KIMI_BASE
    call pm_sp
Lkbu_app:
    mv a1, a0
    mv a0, s1
    call pm_buf_append_cstr
    mv a0, s1
    call pm_buf_strip_slash
    tail pm_ep_20

.p2align 2
l_radius_base_url:
    mv t0, ra
    call pm_pro_20m
    li a0, OS_TENV_BASE
    call l_tov
    bnez a0, Lrbu_app
    li a0, OS_RAD_BASE
    call pm_sp
Lrbu_app:
    mv a1, a0
    mv a0, s1
    call pm_buf_append_cstr
    ld t0, OFF_BUF_DATA(s1)
    ld t1, OFF_BUF_LEN(s1)
    li t2, 0
Lrbu_sch:
    addi t3, t2, 2
    bgeu t3, t1, Lrbu_fin
    add t4, t0, t2
    lbu t5, 0(t4)
    li t6, 0x3a
    bne t5, t6, Lrbu_sch_nx
    lbu t5, 1(t4)
    li t6, 0x2f
    bne t5, t6, Lrbu_sch_nx
    lbu t5, 2(t4)
    bne t5, t6, Lrbu_sch_nx
    addi t2, t2, 3
Lrbu_host:
    bgeu t2, t1, Lrbu_fin
    add t4, t0, t2
    lbu t5, 0(t4)
    li t6, 0x2f
    beq t5, t6, Lrbu_cut
    li t6, 0x3f
    beq t5, t6, Lrbu_cut
    li t6, 0x23
    beq t5, t6, Lrbu_cut
    addi t2, t2, 1
    j Lrbu_host
Lrbu_sch_nx:
    addi t2, t2, 1
    j Lrbu_sch
Lrbu_cut:
    add t4, t0, t2
    sb zero, 0(t4)
    sd t2, OFF_BUF_LEN(s1)
Lrbu_fin:
    mv a0, s1
    call pm_buf_strip_slash
    tail pm_ep_20

.p2align 2
l_base_url_mode:
    mv t0, ra
    call pm_pro_24m
    mv a0, s1
    call pm_buf_clear
    mv a0, s1
    beqz s2, Lbum_std
    li t0, 1
    beq s2, t0, Lbum_kimi
    call l_radius_base_url
    j Lbum_p
Lbum_kimi:
    call l_kimi_base_url
    j Lbum_p
Lbum_std:
    mv a1, s3
    li a2, OS_TENV_BASE
    call l_base_url
Lbum_p:
    mv a1, s4
    call pm_bcs19
    tail pm_ep_24

.p2align 2
l_hdrs_form:
    li a2, OS_HDR_FORM
l_hdrs_ct:
    mv t0, ra
    call pm_pro_22m
    beqz s2, Lhf_ct
    li a0, OS_HDR_ACCEPT
    call pm_sp
    sd a0, 0(s1)
    addi s1, s1, 8
Lhf_ct:
    beqz s3, Lhf_end
    mv a0, s3
    call pm_sp
    sd a0, 0(s1)
    addi s1, s1, 8
Lhf_end:
    sd zero, 0(s1)
    tail pm_ep_22

.p2align 2
l_b64url_encode:
    mv t0, ra
    call pm_pro_22m
    li a0, OS_B64URL
    call pm_sp
    mv t0, a0
    li t1, 0
    li t2, 0
    li t3, 0
    li t4, 0
Lb64e_l:
    bgeu t1, s2, Lb64e_tail
    add t5, s1, t1
    lbu t5, 0(t5)
    addi t1, t1, 1
    slli t3, t3, 8
    or t3, t3, t5
    addi t4, t4, 8
Lb64e_emit:
    li t6, 6
    blt t4, t6, Lb64e_l
    addi t4, t4, -6
    srl t5, t3, t4
    andi t5, t5, 63
    add t5, t0, t5
    lbu t5, 0(t5)
    add t6, s3, t2
    sb t5, 0(t6)
    addi t2, t2, 1
    j Lb64e_emit
Lb64e_tail:
    beqz t4, Lb64e_done
    li t6, 6
    sub t6, t6, t4
    sll t5, t3, t6
    andi t5, t5, 63
    add t5, t0, t5
    lbu t5, 0(t5)
    add t6, s3, t2
    sb t5, 0(t6)
    addi t2, t2, 1
Lb64e_done:
    add t6, s3, t2
    sb zero, 0(t6)
    mv a0, t2
    tail pm_ep_22

.p2align 2
l_gen_uuid_v4:
    mv t0, ra
    call pm_pro_20m
    addi sp, sp, -16
    mv a0, sp
    li a1, 16
    call arc4random_buf
    lbu t0, 6(sp)
    andi t0, t0, 0x0f
    ori t0, t0, 0x40
    sb t0, 6(sp)
    lbu t0, 8(sp)
    andi t0, t0, 0x3f
    ori t0, t0, 0x80
    sb t0, 8(sp)
    mv a0, sp
    li a1, 16
    mv a2, s1
    call pm_hex_encode
    li t0, 31
    li t1, 36
    add t3, s1, t1
    sb zero, 0(t3)
    li t2, 0x2d
Luuid_d:
    addi t1, t1, -1
    add t3, s1, t0
    lbu t4, 0(t3)
    add t3, s1, t1
    sb t4, 0(t3)
    li t5, 20
    beq t0, t5, Luuid_ins
    li t5, 16
    beq t0, t5, Luuid_ins
    li t5, 12
    beq t0, t5, Luuid_ins
    li t5, 8
    bne t0, t5, Luuid_nx
Luuid_ins:
    addi t1, t1, -1
    add t3, s1, t1
    sb t2, 0(t3)
Luuid_nx:
    addi t0, t0, -1
    bgez t0, Luuid_d
    mv a0, sp
    li a1, 16
    call pm_zero
    tail pm_ep_20

.p2align 2
l_pkce_gen:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -64
    mv a0, sp
    li a1, 32
    call arc4random_buf
    mv a0, sp
    li a1, 32
    mv a2, s1
    call l_b64url_encode
    mv s3, a0
    mv a0, s1
    mv a1, s3
    addi a2, sp, 32
    call pm_sha256
    addi a0, sp, 32
    li a1, 32
    mv a2, s2
    call l_b64url_encode
    mv a0, sp
    li a1, 64
    call pm_zero
    tail pm_ep_22

.p2align 2
l_form_add:
    mv t0, ra
    call pm_pro_24m
    lw t0, 0(s2)
    li t1, 1
    sw t1, 0(s2)
    beqz t0, Lfa_k
    li a1, 0x26
    call pm_bch19
Lfa_k:
    mv a1, s3
    call pm_bcs19
    li a1, 0x3d
    call pm_bch19
    mv a0, s4
    call strlen
    mv a2, a0
    mv a0, s1
    mv a1, s4
    call pm_cl_urlencode
    tail pm_ep_24

.p2align 2
l_form_add_id:
    mv t0, ra
    call pm_pro_24m
    mv a0, s4
    call pm_sp
    mv a3, a0
    mv a0, s1
    mv a1, s2
    mv a2, s3
    call l_form_add
    tail pm_ep_24

.p2align 2
l_form_emit:
    mv t0, ra
    call pm_pro_24m
    addi sp, sp, -16
    sw zero, 0(sp)
    mv a0, s2
    call pm_sp
    mv s4, a0
Lfe_l:
    lbu t0, 0(s4)
    lbu t1, 1(s4)
    slli t1, t1, 8
    or s5, t0, t1
    addi s4, s4, 2
    beqz s5, Lfe_done
    lbu t0, 0(s4)
    lbu t1, 1(s4)
    slli t1, t1, 8
    or s6, t0, t1
    addi s4, s4, 2
    mv a0, s1
    mv a1, sp
    mv a2, s5
    li t0, 0x8000
    and t1, s6, t0
    bnez t1, Lfe_dyn
    mv a3, s6
    call l_form_add_id
    j Lfe_l
Lfe_dyn:
    li t0, 0x7fff
    and t0, s6, t0
    slli t0, t0, 3
    add t0, s3, t0
    ld a3, 0(t0)
    call l_form_add
    j Lfe_l
Lfe_done:
    tail pm_ep_24

.p2align 2
l_hex_nibble:
    andi t0, a0, 0xff
    addi t1, t0, -0x30
    li t2, 10
    bltu t1, t2, Lhn_r
    ori t1, t0, 0x20
    addi t1, t1, -0x61
    li t2, 6
    bgeu t1, t2, Lhn_no
    addi t1, t1, 10
Lhn_r:
    mv a0, t1
    ret
Lhn_no:
    li a0, -1
    ret

.p2align 2
l_url_decode:
    mv t0, ra
    call pm_pro_26m
    li s4, 0
Lud_l:
    bgeu s4, s2, Lud_done
    add t0, s1, s4
    lbu s5, 0(t0)
    li t0, 0x2b
    bne s5, t0, Lud_pct
    li a1, 0x20
    mv a0, s3
    call pm_buf_append_char
    addi s4, s4, 1
    j Lud_l
Lud_pct:
    li t0, 0x25
    bne s5, t0, Lud_lit
    addi t0, s4, 2
    bgeu t0, s2, Lud_lit
    add t0, s1, s4
    lbu a0, 1(t0)
    call l_hex_nibble
    bltz a0, Lud_lit
    mv s6, a0
    add t0, s1, s4
    lbu a0, 2(t0)
    call l_hex_nibble
    bltz a0, Lud_lit
    slli t0, s6, 4
    or a1, a0, t0
    mv a0, s3
    call pm_buf_append_char
    addi s4, s4, 3
    j Lud_l
Lud_lit:
    mv a0, s3
    mv a1, s5
    call pm_buf_append_char
    addi s4, s4, 1
    j Lud_l
Lud_done:
    tail pm_ep_26

.p2align 2
l_query_get:
    mv t0, ra
    call pm_pro_28m
    mv a0, s4
    call pm_buf_clear
    mv a0, s3
    call pm_sp
    mv s5, a0
    call strlen
    mv s6, a0
    li s7, 0
Lqg_l:
    bgeu s7, s2, Lqg_no
    mv s8, s7
Lqg_amp:
    bgeu s8, s2, Lqg_seg
    add t0, s1, s8
    lbu t0, 0(t0)
    li t1, 0x26
    beq t0, t1, Lqg_seg
    addi s8, s8, 1
    j Lqg_amp
Lqg_seg:
    mv s9, s7
Lqg_eq:
    bgeu s9, s8, Lqg_nx
    add t0, s1, s9
    lbu t0, 0(t0)
    li t1, 0x3d
    beq t0, t1, Lqg_chk
    addi s9, s9, 1
    j Lqg_eq
Lqg_chk:
    sub t0, s9, s7
    bne t0, s6, Lqg_nx
    add a0, s1, s7
    mv a1, s5
    mv a2, s6
    call memcmp
    bnez a0, Lqg_nx
    add a0, s1, s9
    addi a0, a0, 1
    sub a1, s8, s9
    addi a1, a1, -1
    mv a2, s4
    call l_url_decode
    tail pm_ep_28_1
Lqg_nx:
    addi s7, s8, 1
    j Lqg_l
Lqg_no:
    tail pm_ep_28_0

.p2align 2
l_scope_has_token:
    mv t0, ra
    call pm_pro_26m
    mv a0, s3
    call pm_sp
    mv s4, a0
    call strlen
    mv s5, a0
    li s6, 0
Lsht_skip:
    bgeu s6, s2, Lsht_no
    add t0, s1, s6
    lbu t0, 0(t0)
    li t1, 0x20
    bgtu t0, t1, Lsht_tok
    addi s6, s6, 1
    j Lsht_skip
Lsht_tok:
    mv s7, s6
Lsht_end:
    bgeu s7, s2, Lsht_cmp
    add t0, s1, s7
    lbu t0, 0(t0)
    li t1, 0x20
    bleu t0, t1, Lsht_cmp
    addi s7, s7, 1
    j Lsht_end
Lsht_cmp:
    sub t0, s7, s6
    bne t0, s5, Lsht_nx
    add a0, s1, s6
    mv a1, s4
    mv a2, s5
    call memcmp
    beqz a0, Lsht_yes
Lsht_nx:
    mv s6, s7
    j Lsht_skip
Lsht_yes:
    tail pm_ep_26_1
Lsht_no:
    tail pm_ep_26_0

.p2align 2
l_has_ctrl_chars:
    li t0, 0
Lhcc_l:
    bgeu t0, a1, Lhcc_no
    add t1, a0, t0
    lbu t2, 0(t1)
    li t3, 0x20
    bltu t2, t3, Lhcc_yes
    li t3, 0x7f
    beq t2, t3, Lhcc_yes
    addi t0, t0, 1
    j Lhcc_l
Lhcc_yes:
    li a0, 1
    ret
Lhcc_no:
    li a0, 0
    ret

.p2align 2
l_is_uuid:
    li t0, 36
    bne a1, t0, Liu_no
    li t0, 0
Liu_l:
    li t1, 36
    bgeu t0, t1, Liu_yes
    add t2, a0, t0
    lbu t3, 0(t2)
    li t1, 8
    beq t0, t1, Liu_dash
    li t1, 13
    beq t0, t1, Liu_dash
    li t1, 18
    beq t0, t1, Liu_dash
    li t1, 23
    beq t0, t1, Liu_dash
    addi t4, t3, -0x30
    li t1, 10
    bltu t4, t1, Liu_nx
    ori t4, t3, 0x20
    addi t4, t4, -0x61
    li t1, 6
    bltu t4, t1, Liu_nx
    j Liu_no
Liu_dash:
    li t1, 0x2d
    bne t3, t1, Liu_no
Liu_nx:
    addi t0, t0, 1
    j Liu_l
Liu_yes:
    li a0, 1
    ret
Liu_no:
    li a0, 0
    ret

.p2align 2
l_get_or_create_device_id:
    mv t0, ra
    call pm_pro_28m
    li t0, 6304
    sub sp, sp, t0
    addi a0, sp, 128
    li a1, 1024
    call pm_auth_agent_dir
    beqz a0, Lgcd_fb
    mv s2, a0
    li a0, OS_SET_FILE
    call pm_sp
    mv s3, a0
    call strlen
    add t0, s2, a0
    li t1, 1024
    bgeu t0, t1, Lgcd_fb
    addi t2, sp, 128
    addi a2, a0, 1
    add a0, t2, s2
    mv a1, s3
    call memcpy
    addi a0, sp, 128
    addi a1, sp, 1152
    li a2, 1056
    li a3, 15000
    call pm_auth_lock
    bnez a0, Lgcd_fb
    li s3, 0
    li s4, 0
    addi a0, sp, 128
    addi a1, sp, 88
    addi a2, sp, 96
    li a3, 0x100000
    call pm_auth_read_file_raw
    bnez a0, Lgcd_rd_ok
    lw t0, 96(sp)
    li t1, 1
    beq t0, t1, Lgcd_gen
    j Lgcd_gen_only
Lgcd_rd_ok:
    mv s3, a0
    ld s4, 88(sp)
    mv a0, sp
    li a1, 0
    mv a2, s3
    mv a3, s4
    call pm_parse_json_obj
    mv s6, a0
    beqz s6, Lgcd_free_a
    mv a0, s6
    li a1, OS_K_DEVID
    addi a2, sp, 32
    call pm_jgs
    beqz a0, Lgcd_gen_with_root
    ld a0, 32(sp)
    ld a1, 40(sp)
    call l_is_uuid
    beqz a0, Lgcd_gen_with_root
    mv a0, s1
    ld a1, 32(sp)
    ld a2, 40(sp)
    call memcpy
    sb zero, 36(s1)
    j Lgcd_noa
Lgcd_free_a:
    mv a0, sp
    call pm_arena_destroy
Lgcd_free_f:
    beqz s3, Lgcd_gen_only
    mv a0, s3
    call free
Lgcd_gen_only:
    mv a0, s1
    call l_gen_uuid_v4
    j Lgcd_unl
Lgcd_gen:
    li s6, 0
Lgcd_gen_with_root:
    mv a0, s1
    call l_gen_uuid_v4
    addi a0, sp, 48
    li a1, 512
    call pm_buf_init
    addi a0, sp, 48
    li a1, OS_J_OPEN
    call pm_bcs
    li s7, 0
    beqz s6, Lgcd_emit_id
    ld s8, OFF_JVAL_OBJ_ENTRIES(s6)
    ld s9, OFF_JVAL_OBJ_COUNT(s6)
    li s10, 0
Lgcd_el:
    bgeu s10, s9, Lgcd_emit_id
    slli t0, s10, 1
    add t0, t0, s10
    slli t0, t0, 3
    add t0, s8, t0
    sd t0, 80(sp)
    ld a0, OFF_JKV_KEY(t0)
    ld a1, (OFF_JKV_KEY + 8)(t0)
    li a2, OS_K_DEVID
    call pm_seq
    bnez a0, Lgcd_enx
    beqz s7, Lgcd_ek0
    addi a0, sp, 48
    li a1, OS_J_SEP
    call pm_bcs
Lgcd_ek0:
    ld t0, 80(sp)
    addi a0, sp, 48
    li a1, OS_J_IND2
    ld a2, OFF_JKV_KEY(t0)
    ld a3, (OFF_JKV_KEY + 8)(t0)
    call pm_bkvn
    addi a0, sp, 48
    li a1, OS_J_COL
    call pm_bcs
    ld t0, 80(sp)
    ld a0, OFF_JKV_VAL(t0)
    addi a1, sp, 48
    call pm_json_stringify
    addiw s7, s7, 1
Lgcd_enx:
    addi s10, s10, 1
    j Lgcd_el
Lgcd_emit_id:
    beqz s7, Lgcd_id0
    addi a0, sp, 48
    li a1, OS_J_SEP
    call pm_bcs
Lgcd_id0:
    addi a0, sp, 48
    li a1, OS_J_DEVID_K
    mv a2, s1
    li a3, 36
    call pm_bkvn
    addi a0, sp, 48
    li a1, OS_J_CLOSE
    call pm_bcs
    addi a0, sp, 128
    li t0, 2208
    add a1, sp, t0
    call realpath
    bnez a0, Lgcd_wtmp
    li t0, 2208
    add a0, sp, t0
    addi a1, sp, 128
    li a2, 1024
    call memcpy
Lgcd_wtmp:
    li t0, 2208
    add a0, sp, t0
    ld a1, (48 + OFF_BUF_DATA)(sp)
    ld a2, (48 + OFF_BUF_LEN)(sp)
    call pm_auth_atomic_write
    addi a0, sp, 48
    call pm_buf_free
Lgcd_noa:
    beqz s6, Lgcd_nof
    mv a0, sp
    call pm_arena_destroy
Lgcd_nof:
    beqz s3, Lgcd_unl
    mv a0, s3
    call free
Lgcd_unl:
    addi a0, sp, 1152
    call pm_auth_unlock
    tail pm_ep_28
Lgcd_fb:
    mv a0, s1
    call l_gen_uuid_v4
    tail pm_ep_28

.p2align 2
l_url_is_trusted:
    mv t0, ra
    call pm_pro_22m
    beqz s1, Luit_no
    mv a0, s1
    call strlen
    mv a1, a0
    mv a0, s1
    call l_has_ctrl_chars
    bnez a0, Luit_no
    mv a0, s1
    li a1, OS_HTTPS_PFX
    call pm_sstarts
    bnez a0, Luit_yes
    bnez s2, Luit_test_http
    mv a0, s1
    li a1, OS_HTTP_PFX
    call pm_sstarts
    bnez a0, Luit_yes
    j Luit_no
Luit_test_http:
    li a0, OS_TENV_BASE
    call l_tov
    beqz a0, Luit_no
    mv a0, s1
    li a1, OS_HTTP_LOOP
    call pm_sstarts
    bnez a0, Luit_yes
Luit_no:
    tail pm_ep_22_0
Luit_yes:
    tail pm_ep_22_1

.p2align 2
l_open_browser:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -112
    li a0, OS_TENV_NOBROWSER
    call l_tov
    bnez a0, Lob_ret
    mv a0, s1
    li a1, 0
    call l_url_is_trusted
    beqz a0, Lob_ret
    mv a0, sp
    call posix_spawn_file_actions_init
    li a0, OS_DEVNULL
    call pm_sp
    mv s2, a0
    li s3, 0
Lob_fd:
    mv a0, sp
    mv a1, s3
    mv a2, s2
    li a3, SYS_O_RDONLY
    beqz s3, Lob_fd_m
    li a3, SYS_O_WRONLY
Lob_fd_m:
    li a4, 0
    call posix_spawn_file_actions_addopen
    addi s3, s3, 1
    li t0, 3
    bltu s3, t0, Lob_fd
    lla s3, Lxdg_open_bin
    sd s3, 80(sp)
    sd s1, 88(sp)
    sd zero, 96(sp)
    la t0, environ
    ld a5, 0(t0)
    addi a0, sp, 104
    mv a1, s3
    mv a2, sp
    li a3, 0
    addi a4, sp, 80
    call posix_spawn
    mv s4, a0
    mv a0, sp
    call posix_spawn_file_actions_destroy
    bnez s4, Lob_ret
    lw a0, 104(sp)
    addi a1, sp, 108
    li a2, 0
    call waitpid
Lob_ret:
    tail pm_ep_22

.p2align 2
l_abortable_sleep:
    mv t0, ra
    call pm_pro_22m
    call pm_now_ms
    add s3, a0, s1
Lasl_l:
    mv a0, s2
    call l_is_aborted
    bnez a0, Lasl_ab
    call pm_now_ms
    sub t0, s3, a0
    blez t0, Lasl_ok
    li t1, 25
    bleu t0, t1, Lasl_u
    mv t0, t1
Lasl_u:
    li t1, 1000
    mulw a0, t0, t1
    call usleep
    j Lasl_l
Lasl_ok:
    tail pm_ep_22_0
Lasl_ab:
    li a0, -2
    tail pm_ep_22

.p2align 2
l_http_collect:
    mv t0, ra
    call pm_pro_26m
    ld s4, OFF_BUF_LEN(s3)
    add s5, s4, s2
    li t0, 0x40000
    bgtu s5, t0, Lhc_err
    ld s6, OFF_BUF_CAP(s3)
    addi t0, s5, 1
    bleu t0, s6, Lhc_copy
    slli s7, s6, 1
    bgeu s7, t0, Lhc_alloc
    mv s7, t0
Lhc_alloc:
    mv a0, s7
    call malloc
    beqz a0, Lhc_err
    mv s8, a0
    ld a1, OFF_BUF_DATA(s3)
    beqz a1, Lhc_swap
    beqz s4, Lhc_zero_old
    mv a2, s4
    call memcpy
Lhc_zero_old:
    ld a0, OFF_BUF_DATA(s3)
    mv a1, s6
    call pm_zero_free
Lhc_swap:
    sd s8, OFF_BUF_DATA(s3)
    sd s7, OFF_BUF_CAP(s3)
Lhc_copy:
    ld t0, OFF_BUF_DATA(s3)
    beqz t0, Lhc_err
    beqz s2, Lhc_nul
    add a0, t0, s4
    mv a1, s1
    mv a2, s2
    call memcpy
Lhc_nul:
    ld t0, OFF_BUF_DATA(s3)
    add t0, t0, s5
    sb zero, 0(t0)
    sd s5, OFF_BUF_LEN(s3)
    tail pm_ep_26_0
Lhc_err:
    tail pm_ep_26_1

.p2align 2
l_http_to_watch:
    mv t0, ra
    call pm_pro_20m
Lhtw_l:
    lw t0, 4(s1)
    fence r, rw
    bnez t0, Lhtw_done
    ld a0, 8(s1)
    call l_is_aborted
    bnez a0, Lhtw_trig
    call pm_now_ms
    ld t0, 16(s1)
    bgeu a0, t0, Lhtw_trig
    li a0, 20000
    call usleep
    j Lhtw_l
Lhtw_trig:
    li t0, 1
    fence rw, w
    sb t0, 0(s1)
Lhtw_done:
    tail pm_ep_20_0

.p2align 2
l_http_do_to:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -352
    mv s5, a4
    mv s6, a5
    mv s7, a6
    mv s8, a7
    sd zero, 0(s7)
    mv a0, s6
    call pm_buf_clear
    mv a0, s5
    call l_is_aborted
    bnez a0, Lhdt_ab
    beqz s8, Lhdt_err
    sd zero, 288(sp)
    sd s5, 296(sp)
    call pm_now_ms
    add t0, a0, s8
    sd t0, 304(sp)
    sd zero, 320(sp)
    addi a0, sp, 320
    li a1, 0
    lla a2, l_http_to_watch
    addi a3, sp, 288
    call pthread_create
    mv s9, a0
    mv a0, s1
    mv a1, s2
    mv a2, s3
    mv a3, s4
    addi a4, sp, 288
    lla a5, l_http_collect
    mv a6, s6
    mv a7, s7
    addi t0, sp, 32
    li t1, 256
    sd t0, 0(sp)
    sd t1, 8(sp)
    call pm_http_stream
    mv s10, a0
    li t0, 1
    fence rw, w
    sw t0, 292(sp)
    bnez s9, Lhdt_nojoin
    ld a0, 320(sp)
    li a1, 0
    call pthread_join
Lhdt_nojoin:
    addi a0, sp, 32
    li a1, 256
    call pm_zero
    mv a0, s5
    call l_is_aborted
    bnez a0, Lhdt_ab
    bnez s10, Lhdt_err
    lbu t0, 288(sp)
    fence r, rw
    bnez t0, Lhdt_err
    tail pm_ep_28_0
Lhdt_ab:
    li a0, -2
    tail pm_ep_28
Lhdt_err:
    tail pm_ep_28_m1

.p2align 2
l_http_do:
    mv t0, ra
    call pm_pro_28m
    mv s5, a4
    mv s6, a5
    mv s7, a6
    li a0, OS_TENV_TIMEOUT
    li a1, 30000
    call l_tov_u64
    mv a7, a0
    mv a0, s1
    mv a1, s2
    mv a2, s3
    mv a3, s4
    mv a4, s5
    mv a5, s6
    mv a6, s7
    call l_http_do_to
    tail pm_ep_28

.p2align 2
l_http_do_2xx:
    mv t0, ra
    call pm_pro_20
    addi sp, sp, -16
    mv a6, sp
    call l_http_do
    bnez a0, Lhd2_ret
    ld t0, 0(sp)
    addi t0, t0, -200
    li t1, 100
    sltu t2, t0, t1
    addi a0, t2, -1
Lhd2_ret:
    tail pm_ep_20

.p2align 2
l_json_parse_resp:
    ld a2, OFF_BUF_DATA(a1)
    ld a3, OFF_BUF_LEN(a1)
    li a1, 0
    tail pm_parse_json_obj

.p2align 2
l_json_pos_num:
    li a3, 0
l_json_num_checked:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -16
    mv a0, s1
    mv a1, s2
    mv a2, sp
    call pm_jgn
    beqz a0, Ljpn_no
    ld t0, 0(sp)
    srli t1, t0, 52
    andi t1, t1, 0x7ff
    li t2, 0x7ff
    beq t1, t2, Ljpn_no
    fld fa0, 0(sp)
    fcvt.d.w ft0, zero
    flt.d t0, fa0, ft0
    bnez t0, Ljpn_no
    flt.d t0, ft0, fa0
    bnez t0, Ljpn_ok
    beqz s4, Ljpn_no
Ljpn_ok:
    fcvt.l.d t0, fa0, rtz
    sd t0, 0(s3)
    tail pm_ep_22_1
Ljpn_no:
    tail pm_ep_22_0

.p2align 2
l_json_nonneg_num_or_str:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -16
    li a3, 1
    call l_json_num_checked
    bnez a0, Ljnns_ok
    mv a0, s1
    mv a1, s2
    mv a2, sp
    call pm_jgs
    beqz a0, Ljnns_no
    ld t0, 0(sp)
    ld t1, 8(sp)
    beqz t1, Ljnns_no
    li t2, 0
Ljnns_ws:
    bgeu t2, t1, Ljnns_no
    add t3, t0, t2
    lbu t3, 0(t3)
    li t4, 0x20
    bgtu t3, t4, Ljnns_dig
    addi t2, t2, 1
    j Ljnns_ws
Ljnns_dig:
    li t5, 0
    li t6, 0
Ljnns_dl:
    bgeu t2, t1, Ljnns_end
    add t3, t0, t2
    lbu t3, 0(t3)
    li t4, 0x20
    bleu t3, t4, Ljnns_trail
    addi t3, t3, -0x30
    li t4, 10
    bgeu t3, t4, Ljnns_no
    mul t5, t5, t4
    add t5, t5, t3
    li t6, 1
    addi t2, t2, 1
    j Ljnns_dl
Ljnns_trail:
    bgeu t2, t1, Ljnns_end
    add t3, t0, t2
    lbu t3, 0(t3)
    li t4, 0x20
    bgtu t3, t4, Ljnns_no
    addi t2, t2, 1
    j Ljnns_trail
Ljnns_end:
    beqz t6, Ljnns_no
    sd t5, 0(s3)
Ljnns_ok:
    tail pm_ep_22_1
Ljnns_no:
    tail pm_ep_22_0

.p2align 2
l_cb_host_port:
    mv t0, ra
    call pm_pro_22m
    li a0, OS_ENV_CB_HOST
    call pm_senv
    beqz a0, Lchp_defh
    lbu t0, 0(a0)
    bnez t0, Lchp_st
Lchp_defh:
    li a0, OS_LOOPBACK
    call pm_sp
Lchp_st:
    sd a0, 0(s2)
    beqz s3, Lchp_done
    li a0, OS_TENV_PORT
    mv a1, s1
    call l_tov_u64
    sw a0, 0(s3)
Lchp_done:
    tail pm_ep_22

.p2align 2
l_build_redir_uri:
    mv t0, ra
    call pm_pro_24m
    li a1, OS_HTTP_PFX
    call pm_bcs19
    mv a0, s1
    mv a1, s2
    call pm_buf_append_cstr
    li a1, 0x3a
    call pm_bch19
    mv a0, s1
    mv a1, s3
    call pm_buf_append_u64
    mv a0, s1
    mv a1, s4
    call pm_buf_append_cstr
    tail pm_ep_24

.p2align 2
l_dev_show:
    mv t0, ra
    call pm_pro_22m
    call l_ui_show
    mv a0, s2
    call l_open_browser
    mv a0, s1
    li a1, OS_ST_WAIT_DEV
    call l_ui_status
    tail pm_ep_22

.p2align 2
l_cb_show_and_wait:
    mv t0, ra
    call pm_pro_24m
    mv s5, a4
    sd s1, OFF_CB_UI(s3)
    sd s4, OFF_CB_SIG(s3)
    li t0, 1000
    mul t0, s5, t0
    sd t0, OFF_CB_TIMEOUT(s3)
    mv a0, s1
    mv a1, s2
    li a2, 0
    call l_ui_show
    mv a0, s2
    call l_open_browser
    mv a0, s1
    li a1, OS_ST_WAIT
    call l_ui_status
    mv a0, s3
    call l_cb_wait
    mv s4, a0
    lw a0, OFF_CB_FD(s3)
    bltz a0, Lcsw_nocl
    call close
Lcsw_nocl:
    bnez s4, Lcsw_ret
    mv a0, s1
    li a1, OS_ST_EXCH
    call l_ui_status
Lcsw_ret:
    mv a0, s4
    tail pm_ep_24

.p2align 2
l_poll_fd:
    addi sp, sp, -32
    sd ra, 24(sp)
    sw a0, 0(sp)
    li t0, SYS_POLLIN
    sw t0, 4(sp)
    mv a0, sp
    mv a2, a1
    li a1, 1
    call poll
    ld ra, 24(sp)
    addi sp, sp, 32
    ret

.p2align 2
l_sock_setup:
    li a1, SYS_F_SETFD
    li a2, SYS_FD_CLOEXEC
    tail fcntl

.p2align 2
l_cb_start:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -48
    mv s5, a4
    li t0, -1
    sw t0, 0(s3)
    sh zero, 0(s4)
    beqz s5, Lcbs_sock
    sw zero, 0(s5)
Lcbs_sock:
    li a0, SYS_AF_INET
    li a1, SYS_SOCK_STREAM
    li a2, 0
    call socket
    bltz a0, Lcbs_err
    mv s6, a0
    call l_sock_setup
    li t0, 1
    sw t0, 0(sp)
    mv a0, s6
    li a1, SYS_SOL_SOCKET
    li a2, SYS_SO_REUSEADDR
    mv a3, sp
    li a4, 4
    call setsockopt
    addi a0, sp, 16
    li a1, SIZEOF_SOCKADDR_IN
    call pm_zero
    li t0, SYS_AF_INET
    sh t0, (16 + OFF_SIN_FAMILY)(sp)
    srli t0, s2, 8
    andi t0, t0, 0xff
    andi t1, s2, 0xff
    slli t1, t1, 8
    or t0, t0, t1
    sh t0, (16 + OFF_SIN_PORT)(sp)
    li a0, SYS_AF_INET
    mv a1, s1
    addi a2, sp, (16 + OFF_SIN_ADDR)
    call inet_pton
    li t0, 1
    beq a0, t0, Lcbs_bind
    li t0, 0x0100007f
    sw t0, (16 + OFF_SIN_ADDR)(sp)
Lcbs_bind:
    mv a0, s6
    addi a1, sp, 16
    li a2, SIZEOF_SOCKADDR_IN
    call bind
    bnez a0, Lcbs_close_err
    mv a0, s6
    li a1, 8
    call listen
    bnez a0, Lcbs_close_err
    li t0, SIZEOF_SOCKADDR_IN
    sw t0, 4(sp)
    mv a0, s6
    addi a1, sp, 16
    addi a2, sp, 4
    call getsockname
    bnez a0, Lcbs_close_err
    lhu t0, (16 + OFF_SIN_PORT)(sp)
    srli t1, t0, 8
    andi t2, t0, 0xff
    slli t2, t2, 8
    or t1, t1, t2
    sh t1, 0(s4)
    mv a0, s6
    li a1, SYS_F_SETFL
    li a2, SYS_O_NONBLOCK
    call fcntl
    sw s6, 0(s3)
    tail pm_ep_26_0
Lcbs_close_err:
    call __errno_location
    lw s7, 0(a0)
    mv a0, s6
    call close
    j Lcbs_sterr
Lcbs_err:
    call __errno_location
    lw s7, 0(a0)
Lcbs_sterr:
    beqz s5, Lcbs_retm1
    sw s7, 0(s5)
Lcbs_retm1:
    tail pm_ep_26_m1

.p2align 2
l_send_http_cstr:
    mv t0, ra
    call pm_pro_24m
    mv a0, s2
    call pm_sp
    mv s2, a0
    call strlen
    mv s3, a0
    li s4, 0
Lshc_loop:
    bgeu s4, s3, Lshc_done
    mv a0, s1
    add a1, s2, s4
    sub a2, s3, s4
    li a3, SYS_MSG_NOSIGNAL
    call send
    bgtz a0, Lshc_adv
    beqz a0, Lshc_done
    call __errno_location
    lw t0, 0(a0)
    li t1, SYS_EINTR
    beq t0, t1, Lshc_loop
    j Lshc_done
Lshc_adv:
    add s4, s4, a0
    j Lshc_loop
Lshc_done:
    tail pm_ep_24

.p2align 2
l_cb_drain_headers:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -528
    li s4, 0
    li s5, 0
    mv s6, s2
    mv s7, s3
Lcdh_scan:
    li s8, 0
Lcdh_sl:
    bgeu s8, s7, Lcdh_poll
    add t0, s6, s8
    lbu t0, 0(t0)
    addi s8, s8, 1
    li t1, 0x0a
    bne t0, t1, Lcdh_cr
    bnez s5, Lcdh_done
    li s5, 1
    j Lcdh_sl
Lcdh_cr:
    li t1, 0x0d
    beq t0, t1, Lcdh_sl
    li s5, 0
    j Lcdh_sl
Lcdh_poll:
    li t0, 0x10000
    bgeu s4, t0, Lcdh_done
    mv a0, s1
    li a1, 100
    call l_poll_fd
    blez a0, Lcdh_done
    mv a0, s1
    addi a1, sp, 16
    li a2, 512
    call read
    blez a0, Lcdh_done
    add s4, s4, a0
    addi s6, sp, 16
    mv s7, a0
    j Lcdh_scan
Lcdh_done:
    addi a0, sp, 16
    li a1, 512
    call pm_zero
    tail pm_ep_26

.p2align 2
l_cb_report_err_str:
    mv t0, ra
    call pm_pro_22m
    mv a0, s2
    mv a1, s3
    li a2, OS_ERR_DENIED
    call pm_seq
    bnez a0, Lcre_den
    mv a0, s2
    mv a1, s3
    li a2, OS_ERR_ADENIED
    call pm_seq
    li a1, OS_ST_DENIED
    bnez a0, Lcre_send
    li a1, OS_ST_FAILED
    j Lcre_send
Lcre_den:
    li a1, OS_ST_DENIED
Lcre_send:
    mv a0, s1
    call l_ui_status
    tail pm_ep_22

.p2align 2
l_cb_chk_state:
    mv t0, ra
    call pm_pro_24m
    mv s5, a4
    ld s6, OFF_CB_STATE(s3)
    beqz s6, Lccs_ok
    mv a0, s1
    mv a1, s2
    li a2, OS_P_STATE
    mv a3, s5
    call l_query_get
    bnez a0, Lccs_cmp
    bnez s4, Lccs_bad
    j Lccs_ok
Lccs_cmp:
    ld a0, OFF_BUF_DATA(s5)
    ld a1, OFF_BUF_LEN(s5)
    mv a2, s6
    call pm_str_eq_c
    beqz a0, Lccs_bad
Lccs_ok:
    tail pm_ep_24_0
Lccs_bad:
    tail pm_ep_24_m1

.p2align 2
l_cb_chk_err:
    mv t0, ra
    call pm_pro_24m
    mv a0, s1
    mv a1, s2
    li a2, OS_P_ERROR
    mv a3, s4
    call l_query_get
    beqz a0, Lcce_no
    ld t0, OFF_BUF_LEN(s4)
    beqz t0, Lcce_no
    ld a0, OFF_CB_UI(s3)
    ld a1, OFF_BUF_DATA(s4)
    ld a2, OFF_BUF_LEN(s4)
    call l_cb_report_err_str
    tail pm_ep_24_1
Lcce_no:
    tail pm_ep_24_0

.p2align 2
l_cb_get_code_cid:
    mv t0, ra
    call pm_pro_22m
    mv a0, s1
    mv a1, s2
    li a2, OS_P_CODE
    ld a3, OFF_CB_CODE(s3)
    call l_query_get
    beqz a0, Lcgcc_bad
    ld t0, OFF_CB_CODE(s3)
    ld t0, OFF_BUF_LEN(t0)
    beqz t0, Lcgcc_bad
    lhu t0, OFF_CB_FLAGS(s3)
    andi t0, t0, CB_FL_REQ_CID
    beqz t0, Lcgcc_ok
    mv a0, s1
    mv a1, s2
    li a2, OS_P_CID
    ld a3, OFF_CB_CID(s3)
    call l_query_get
    beqz a0, Lcgcc_bad
    ld t0, OFF_CB_CID(s3)
    ld t0, OFF_BUF_LEN(t0)
    beqz t0, Lcgcc_bad
Lcgcc_ok:
    tail pm_ep_22_0
Lcgcc_bad:
    tail pm_ep_22_m1

.p2align 2
l_cb_handle_client:
    mv t0, ra
    call pm_pro_28m
    li t0, 4224
    sub sp, sp, t0
    mv a0, s1
    call l_sock_setup
    call pm_now_ms
    addi s3, a0, 2000
    li s4, 0
Lchc_rd:
    ld a0, OFF_CB_SIG(s2)
    call l_is_aborted
    bnez a0, Lchc_keep
    call pm_now_ms
    sub t0, s3, a0
    blez t0, Lchc_keep
    li t1, 50
    bleu t0, t1, Lchc_poll
    mv t0, t1
Lchc_poll:
    mv a0, s1
    mv a1, t0
    call l_poll_fd
    bltz a0, Lchc_keep
    beqz a0, Lchc_rd
    mv a0, s1
    addi a1, sp, 128
    add a1, a1, s4
    li t0, 4095
    sub a2, t0, s4
    call read
    blez a0, Lchc_got_eof
    add s4, s4, a0
    addi t0, sp, 128
    add t1, t0, s4
    sb zero, 0(t1)
    li s5, 0
Lchc_fcr:
    bgeu s5, s4, Lchc_chk_full
    add t1, t0, s5
    lbu t2, 0(t1)
    li t3, 0x0a
    beq t2, t3, Lchc_parse
    addi s5, s5, 1
    j Lchc_fcr
Lchc_chk_full:
    li t0, 4090
    bltu s4, t0, Lchc_rd
Lchc_got_eof:
    beqz s4, Lchc_keep
Lchc_parse:
    mv a0, s1
    addi a1, sp, 128
    mv a2, s4
    call l_cb_drain_headers
    addi s6, sp, 128
    li t0, 6
    bltu s4, t0, Lchc_404
    lwu t0, 0(s6)
    li t1, 0x20544547
    bne t0, t1, Lchc_404
    addi s6, s6, 4
    li s7, 0
Lchc_sp:
    add t0, s6, s7
    sub t0, t0, sp
    addi t0, t0, -128
    bgeu t0, s4, Lchc_404
    add t1, s6, s7
    lbu t2, 0(t1)
    li t3, 0x20
    beq t2, t3, Lchc_end_t
    li t3, 0x0d
    beq t2, t3, Lchc_end_t
    li t3, 0x0a
    beq t2, t3, Lchc_end_t
    addi s7, s7, 1
    j Lchc_sp
Lchc_end_t:
    li s8, 0
Lchc_fq:
    bgeu s8, s7, Lchc_noq
    add t0, s6, s8
    lbu t0, 0(t0)
    li t1, 0x3f
    beq t0, t1, Lchc_hasq
    addi s8, s8, 1
    j Lchc_fq
Lchc_hasq:
    add s9, s6, s8
    addi s9, s9, 1
    sub s10, s7, s8
    addi s10, s10, -1
    j Lchc_chk_path
Lchc_noq:
    mv s8, s7
    mv s9, s6
    li s10, 0
Lchc_chk_path:
    mv a0, s6
    mv a1, s8
    ld a2, OFF_CB_PATH(s2)
    call pm_str_eq_c
    beqz a0, Lchc_404
    addi a0, sp, 16
    li a1, 128
    call pm_buf_init
    mv a0, s9
    mv a1, s10
    mv a2, s2
    li a3, 1
    addi a4, sp, 16
    call l_cb_chk_state
    bnez a0, Lchc_400_state
    mv a0, s9
    mv a1, s10
    mv a2, s2
    addi a3, sp, 16
    call l_cb_chk_err
    beqz a0, Lchc_get_code
    li a1, OS_HTTP_400_BAD
    li s8, -1
    j Lchc_send_free
Lchc_get_code:
    mv a0, s9
    mv a1, s10
    mv a2, s2
    call l_cb_get_code_cid
    bnez a0, Lchc_400_bad
    li a1, OS_HTTP_200
    li s8, 0
    j Lchc_send_free
Lchc_400_state:
    li a1, OS_HTTP_400_STATE
    li s8, 1
    j Lchc_send_free
Lchc_400_bad:
    li a1, OS_HTTP_400_BAD
    li s8, 1
Lchc_send_free:
    mv a0, s1
    call l_send_http_cstr
    addi a0, sp, 16
    call pm_buf_zero_free
    j Lchc_fin
Lchc_404:
    mv a0, s1
    li a1, OS_HTTP_404
    call l_send_http_cstr
Lchc_keep:
    li s8, 1
Lchc_fin:
    mv a0, s1
    li a1, SYS_SHUT_WR
    call shutdown
    mv a0, s1
    li a1, 50
    call l_poll_fd
    blez a0, Lchc_cl
    mv a0, s1
    addi a1, sp, 128
    li a2, 256
    call read
Lchc_cl:
    mv a0, s1
    call close
    addi a0, sp, 128
    li a1, 4096
    call pm_zero
    mv a0, s8
    tail pm_ep_28

.p2align 2
l_cb_parse_manual:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -48
Lpm_tr0:
    lbu t0, 0(s1)
    beqz t0, Lpm_err
    li t1, 0x20
    bgtu t0, t1, Lpm_tr1
    addi s1, s1, 1
    j Lpm_tr0
Lpm_tr1:
    mv a0, s1
    call strlen
    mv s3, a0
Lpm_tr2:
    beqz s3, Lpm_err
    addi t0, s3, -1
    add t1, s1, t0
    lbu t2, 0(t1)
    li t3, 0x20
    bgtu t2, t3, Lpm_go
    mv s3, t0
    j Lpm_tr2
Lpm_go:
    mv a0, sp
    li a1, 128
    call pm_buf_init
    mv a0, s1
    li a1, OS_HTTP_PFX
    call pm_sstarts
    bnez a0, Lpm_url
    mv a0, s1
    li a1, OS_HTTPS_PFX
    call pm_sstarts
    bnez a0, Lpm_url
    lhu s4, OFF_CB_FLAGS(s2)
    andi t0, s4, CB_FL_STRICT_PFX
    bnez t0, Lpm_bad_url
    andi t0, s4, CB_FL_HASH_STATE
    beqz t0, Lpm_chk_ceq
    li s5, 0
Lpm_fh:
    bgeu s5, s3, Lpm_chk_ceq
    add t0, s1, s5
    lbu t0, 0(t0)
    li t1, 0x23
    beq t0, t1, Lpm_hash
    addi s5, s5, 1
    j Lpm_fh
Lpm_hash:
    beqz s5, Lpm_err_buf
    ld s6, OFF_CB_STATE(s2)
    beqz s6, Lpm_hash_cp
    addi s7, s5, 1
    sub s8, s3, s7
    beqz s8, Lpm_hash_cp
    add a0, s1, s7
    mv a1, s8
    mv a2, s6
    call pm_str_eq_c
    beqz a0, Lpm_state_err
Lpm_hash_cp:
    ld a0, OFF_CB_CODE(s2)
    mv a1, s1
    mv a2, s5
    call pm_buf_set
    j Lpm_ok
Lpm_chk_ceq:
    mv a0, s1
    mv a1, s3
    li a2, OS_P_CODE
    ld a3, OFF_CB_CODE(s2)
    call l_query_get
    beqz a0, Lpm_bare
    ld s6, OFF_CB_STATE(s2)
    beqz s6, Lpm_chk_clen
    mv a0, s1
    mv a1, s3
    li a2, OS_P_STATE
    mv a3, sp
    call l_query_get
    beqz a0, Lpm_chk_clen
    ld a0, OFF_BUF_DATA(sp)
    ld a1, OFF_BUF_LEN(sp)
    beqz a1, Lpm_chk_clen
    mv a2, s6
    call pm_str_eq_c
    beqz a0, Lpm_state_err
    j Lpm_chk_clen
Lpm_bare:
    andi t0, s4, CB_FL_BARE_CODE
    beqz t0, Lpm_err_buf
    ld a0, OFF_CB_CODE(s2)
    mv a1, s1
    mv a2, s3
    call pm_buf_set
    j Lpm_ok
Lpm_url:
    lhu s4, OFF_CB_FLAGS(s2)
    andi t0, s4, CB_FL_STRICT_PFX
    beqz t0, Lpm_url_q
    ld s5, OFF_CB_PFX(s2)
    beqz s5, Lpm_url_q
    mv a0, s5
    call strlen
    mv s6, a0
    bleu s3, s6, Lpm_bad_url
    mv a0, s1
    mv a1, s5
    mv a2, s6
    call memcmp
    bnez a0, Lpm_bad_url
    add t0, s1, s6
    lbu t0, 0(t0)
    li t1, 0x3f
    bne t0, t1, Lpm_bad_url
Lpm_url_q:
    li s5, 0
Lpm_uq_f:
    bgeu s5, s3, Lpm_err_buf
    add t0, s1, s5
    lbu t0, 0(t0)
    li t1, 0x3f
    beq t0, t1, Lpm_uq_found
    addi s5, s5, 1
    j Lpm_uq_f
Lpm_uq_found:
    add s6, s1, s5
    addi s6, s6, 1
    sub s7, s3, s5
    addi s7, s7, -1
    li s8, 0
Lpm_uq_h:
    bgeu s8, s7, Lpm_uq_go
    add t0, s6, s8
    lbu t0, 0(t0)
    li t1, 0x23
    beq t0, t1, Lpm_uq_tr
    addi s8, s8, 1
    j Lpm_uq_h
Lpm_uq_tr:
    mv s7, s8
Lpm_uq_go:
    mv a0, s6
    mv a1, s7
    mv a2, s2
    mv a3, sp
    call l_cb_chk_err
    bnez a0, Lpm_err_buf
    mv a0, s6
    mv a1, s7
    mv a2, s2
    andi a3, s4, CB_FL_STRICT_PFX
    mv a4, sp
    call l_cb_chk_state
    bnez a0, Lpm_state_err
    mv a0, s6
    mv a1, s7
    mv a2, s2
    call l_cb_get_code_cid
    bnez a0, Lpm_err_buf
    j Lpm_ok
Lpm_chk_clen:
    ld t0, OFF_CB_CODE(s2)
    ld t0, OFF_BUF_LEN(t0)
    beqz t0, Lpm_err_buf
Lpm_ok:
    mv a0, sp
    call pm_buf_zero_free
    tail pm_ep_28_0
Lpm_state_err:
    li a1, OS_ST_STATE_ERR
    j Lpm_ui_err
Lpm_bad_url:
    li a1, OS_ST_BAD_URL
Lpm_ui_err:
    ld a0, OFF_CB_UI(s2)
    call l_ui_status
Lpm_err_buf:
    mv a0, sp
    call pm_buf_zero_free
Lpm_err:
    tail pm_ep_28_m1

.p2align 2
l_cb_wait:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -32
    li a0, 1
    li a1, 8192
    call calloc
    mv s7, a0
    beqz s7, Lcbw_err0
    li a0, OS_TENV_TIMEOUT
    ld a1, OFF_CB_TIMEOUT(s1)
    call l_tov_u64
    mv s2, a0
    call pm_now_ms
    add s3, a0, s2
Lcbw_l:
    ld a0, OFF_CB_SIG(s1)
    call l_is_aborted
    bnez a0, Lcbw_cancel
    ld s4, OFF_CB_UI(s1)
    beqz s4, Lcbw_poll
    ld s5, OFF_OUI_PASTED(s4)
    beqz s5, Lcbw_poll
    sb zero, 0(s7)
    mv a0, s7
    li a1, 8192
    ld a2, OFF_OUI_CTX(s4)
    jalr s5
    beqz a0, Lcbw_poll
    mv a0, s7
    call strlen
    li t0, 8191
    bgeu a0, t0, Lcbw_plong
    mv a0, s7
    mv a1, s1
    call l_cb_parse_manual
    mv s6, a0
    j Lcbw_ret
Lcbw_plong:
    ld a0, OFF_CB_UI(s1)
    li a1, OS_ST_PASTE_LONG
    call l_ui_status
    j Lcbw_err
Lcbw_poll:
    lw s6, OFF_CB_FD(s1)
    bltz s6, Lcbw_sleep
    mv a0, s6
    li a1, 50
    call l_poll_fd
    blez a0, Lcbw_time
    mv a0, s6
    li a1, 0
    li a2, 0
    call accept
    bltz a0, Lcbw_time
    mv a1, s1
    call l_cb_handle_client
    beqz a0, Lcbw_ok
    bltz a0, Lcbw_err
    j Lcbw_time
Lcbw_sleep:
    li a0, 50000
    call usleep
Lcbw_time:
    call pm_now_ms
    bltu a0, s3, Lcbw_l
    ld a0, OFF_CB_UI(s1)
    li a1, OS_ST_TIMEOUT
    call l_ui_status
    j Lcbw_err
Lcbw_cancel:
    ld a0, OFF_CB_UI(s1)
    li a1, OS_ST_CANCEL
    call l_ui_status
    li s6, -2
    j Lcbw_ret
Lcbw_ok:
    li s6, 0
    j Lcbw_ret
Lcbw_err:
    li s6, -1
Lcbw_ret:
    mv a0, s7
    li a1, 8192
    call pm_zero_free
    mv a0, s6
    tail pm_ep_28
Lcbw_err0:
    tail pm_ep_28_m1

.p2align 2
l_device_poll:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -16
    li a0, OS_TENV_POLLMIN
    li a1, 1000
    call l_tov_u64
    mv s2, a0
    li a0, OS_TENV_POLLMIN
    call l_tov
    li s3, 5000
    beqz a0, Ldp_step_ok
    mv s3, s2
Ldp_step_ok:
    ld t0, OFF_DP_INT_S(s1)
    bgtz t0, Ldp_int_ok
    li t0, 5
Ldp_int_ok:
    li t1, 1000
    mul s4, t0, t1
    bgeu s4, s2, Ldp_int_hi
    mv s4, s2
Ldp_int_hi:
    li a0, OS_TENV_POLLMIN
    call l_tov
    beqz a0, Ldp_dl
    bleu s4, s2, Ldp_dl
    mv s4, s2
Ldp_dl:
    ld t0, OFF_DP_EXP_S(s1)
    bgtz t0, Ldp_exp_ok
    li t0, 900
Ldp_exp_ok:
    li t1, 1000
    mul s5, t0, t1
    li a0, OS_TENV_TIMEOUT
    mv a1, s5
    call l_tov_u64
    mv s5, a0
    call pm_now_ms
    add s6, a0, s5
    ld t0, OFF_DP_WAIT0(s1)
    bnez t0, Ldp_wait
Ldp_loop:
    call pm_now_ms
    bgeu a0, s6, Ldp_to
    ld a0, OFF_DP_SIG(s1)
    call l_is_aborted
    bnez a0, Ldp_ab
    sd zero, 0(sp)
    ld t0, OFF_DP_FN(s1)
    ld a0, OFF_DP_CTX(s1)
    mv a1, sp
    jalr t0
    beqz a0, Ldp_ok
    li t0, -2
    beq a0, t0, Ldp_ab
    bltz a0, Ldp_err
    li t0, 2
    bne a0, t0, Ldp_wait
    ld t0, 0(sp)
    blez t0, Ldp_inc
    li t1, 1000
    mul s4, t0, t1
    bgeu s4, s2, Ldp_wait
    mv s4, s2
    j Ldp_wait
Ldp_inc:
    add s4, s4, s3
Ldp_wait:
    call pm_now_ms
    sub t0, s6, a0
    blez t0, Ldp_to
    mv a0, s4
    bltu s4, t0, Ldp_slp
    mv a0, t0
Ldp_slp:
    ld a1, OFF_DP_SIG(s1)
    call l_abortable_sleep
    beqz a0, Ldp_loop
Ldp_ab:
    ld a0, OFF_DP_UI(s1)
    li a1, OS_ST_CANCEL
    call l_ui_status
    li a0, -2
    tail pm_ep_28
Ldp_to:
    ld a0, OFF_DP_UI(s1)
    li a1, OS_ST_TIMEOUT
    call l_ui_status
Ldp_err:
    tail pm_ep_28_m1
Ldp_ok:
    tail pm_ep_28_0

.p2align 2
l_codex_parse_token:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -368
    mv a0, sp
    mv a1, s1
    call l_json_parse_resp
    mv s5, a0
    beqz s5, Lcpt_err_a
    mv a0, s5
    li a1, OS_JK_ACCESS
    addi a2, sp, 32
    call l_jgs_ne
    beqz a0, Lcpt_err_a
    mv a0, s5
    li a1, OS_JK_REFRESH
    addi a2, sp, 48
    call l_jgs_ne
    beqz a0, Lcpt_err_a
    mv a0, s5
    li a1, OS_JK_EXPIRES
    addi a2, sp, 352
    call l_json_pos_num
    beqz a0, Lcpt_err_a
    ld a0, 32(sp)
    ld a1, 40(sp)
    addi a2, sp, 96
    li a3, CAP_AC_EXTRA_ID
    call pm_extract_chatgpt_acct
    beqz a0, Lcpt_err_a
    addi t0, sp, 96
    sd t0, 64(sp)
    sd a0, 72(sp)
    sd zero, 80(sp)
    sd zero, 88(sp)
    call pm_now_ms
    ld t0, 352(sp)
    li t1, 1000
    mul t0, t0, t1
    add a2, t0, a0
    mv a0, s2
    mv a1, s3
    addi a3, sp, 32
    call l_cred_fill
    mv s4, a0
    addi a0, sp, 96
    li a1, CAP_AC_EXTRA_ID
    call pm_zero
    j Lcpt_fin_a
Lcpt_err_a:
    li s4, -1
Lcpt_fin_a:
    mv a0, sp
    call pm_arena_zero_destroy
    mv a0, s4
    tail pm_ep_28

.p2align 2
l_codex_exchange:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -128
    mv s5, a4
    mv s6, a5
    mv a0, sp
    li a1, 256
    call pm_buf_init
    addi a0, sp, 24
    li a1, 2
    call l_sec_buf_init_n
    mv a0, sp
    li a1, 0
    li a2, OS_OAI_BASE
    li a3, OS_CODEX_TOK_P
    call l_base_url_mode
    sd s1, 96(sp)
    sd s2, 104(sp)
    sd s3, 112(sp)
    addi a0, sp, 24
    li a1, OS_F_CODEX_EXCH
    addi a2, sp, 96
    call l_form_emit
    addi a0, sp, 72
    li a1, 0
    call l_hdrs_form
    ld a0, (0 + OFF_BUF_DATA)(sp)
    addi a1, sp, 72
    ld a2, (24 + OFF_BUF_DATA)(sp)
    ld a3, (24 + OFF_BUF_LEN)(sp)
    mv a4, s4
    addi a5, sp, 48
    call l_http_do_2xx
    mv s7, a0
    bnez s7, Lce_fin
    addi a0, sp, 48
    mv a1, s6
    mv a2, s5
    call l_codex_parse_token
    mv s7, a0
Lce_fin:
    mv a0, sp
    li a1, 3
    call pm_buf_zero_free_n
    mv a0, s7
    tail pm_ep_28

.p2align 2
l_login_codex_browser:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -400
    mv a0, sp
    li a1, 3
    li a2, 256
    call pm_buf_init_n
    addi a0, sp, 192
    addi a1, sp, 240
    call l_pkce_gen
    addi a0, sp, 288
    li a1, 16
    call arc4random_buf
    addi a0, sp, 288
    li a1, 16
    addi a2, sp, 304
    call pm_hex_encode
    addi a0, sp, 288
    li a1, 16
    call pm_zero
    li a0, 1455
    addi a1, sp, 352
    addi a2, sp, 360
    call l_cb_host_port
    ld a0, 352(sp)
    lwu s5, 360(sp)
    mv a1, s5
    addi a2, sp, 72
    addi a3, sp, 76
    addi a4, sp, 368
    call l_cb_start
    beqz a0, Llcb_redir
    li t0, -1
    sw t0, 72(sp)
    sh s5, 76(sp)
Llcb_redir:
    li a0, OS_LOCALHOST
    call pm_sp
    mv s4, a0
    li a0, OS_CODEX_CB_PATH
    call pm_sp
    mv a3, a0
    addi a0, sp, 24
    mv a1, s4
    lhu a2, 76(sp)
    call l_build_redir_uri
    mv a0, sp
    li a1, 0
    li a2, OS_OAI_BASE
    li a3, OS_CODEX_AUTH_P
    call l_base_url_mode
    mv a0, sp
    li a1, 0x3f
    call pm_buf_append_char
    ld t0, (24 + OFF_BUF_DATA)(sp)
    addi t1, sp, 240
    sd t0, 376(sp)
    sd t1, 384(sp)
    addi t0, sp, 304
    sd t0, 392(sp)
    mv a0, sp
    li a1, OS_F_CODEX_AUTH
    addi a2, sp, 376
    call l_form_emit
    li t0, (CB_FL_BARE_CODE | CB_FL_HASH_STATE)
    sh t0, (72 + OFF_CB_FLAGS)(sp)
    li a0, OS_CODEX_CB_PATH
    call pm_sp
    sd a0, (72 + OFF_CB_PATH)(sp)
    addi t0, sp, 304
    sd t0, (72 + OFF_CB_STATE)(sp)
    sd zero, (72 + OFF_CB_PFX)(sp)
    addi t0, sp, 48
    sd t0, (72 + OFF_CB_CODE)(sp)
    sd zero, (72 + OFF_CB_CID)(sp)
    mv a0, s1
    ld a1, (0 + OFF_BUF_DATA)(sp)
    addi a2, sp, 72
    mv a3, s2
    li a4, 900
    call l_cb_show_and_wait
    mv s6, a0
    bnez s6, Llcb_fin
    ld a0, (48 + OFF_BUF_DATA)(sp)
    addi a1, sp, 192
    ld a2, (24 + OFF_BUF_DATA)(sp)
    mv a3, s2
    mv a4, s1
    mv a5, s3
    call l_codex_exchange
    mv s6, a0
Llcb_fin:
    addi a0, sp, 192
    li a1, 160
    call pm_zero
    mv a0, sp
    li a1, 3
    call pm_buf_zero_free_n
    mv a0, s6
    tail pm_ep_28

.p2align 2
l_codex_dev_poll_cb:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -144
    mv a0, sp
    li a1, 2
    li a2, 256
    call pm_buf_init_n
    mv a0, sp
    li a1, OS_J_DAI0
    ld a2, OFF_CDP_DAI(s1)
    call pm_bkv
    mv a0, sp
    li a1, OS_J_UC
    ld a2, OFF_CDP_UC(s1)
    call pm_bkv
    mv a0, sp
    li a1, 0x7d
    call pm_buf_append_char
    addi a0, sp, 48
    li a1, 0
    li a2, OS_HDR_JSON
    call l_hdrs_ct
    ld a0, OFF_CDP_URL(s1)
    addi a1, sp, 48
    ld a2, (0 + OFF_BUF_DATA)(sp)
    ld a3, (0 + OFF_BUF_LEN)(sp)
    ld a4, OFF_CDP_SIG(s1)
    addi a5, sp, 24
    addi a6, sp, 64
    call l_http_do
    mv s4, a0
    bnez s4, Lcdpc_fin
    ld s5, 64(sp)
    addi t0, s5, -200
    li t1, 100
    bgeu t0, t1, Lcdpc_chk_pend
    addi a0, sp, 72
    addi a1, sp, 24
    call l_json_parse_resp
    mv s6, a0
    beqz s6, Lcdpc_err_a
    mv a0, s6
    li a1, OS_JK_AUTH_CODE
    addi a2, sp, 104
    call l_jgs_ne
    beqz a0, Lcdpc_err_a
    mv a0, s6
    li a1, OS_JK_CODE_VERIF
    addi a2, sp, 120
    call l_jgs_ne
    beqz a0, Lcdpc_err_a
    ld a0, OFF_CDP_CODE(s1)
    ld a1, 104(sp)
    ld a2, 112(sp)
    call pm_buf_set
    ld a0, OFF_CDP_VERIF(s1)
    ld a1, 120(sp)
    ld a2, 128(sp)
    call pm_buf_set
    li s4, 0
    j Lcdpc_fin_a
Lcdpc_chk_pend:
    li t0, 403
    beq s5, t0, Lcdpc_pend
    li t0, 404
    beq s5, t0, Lcdpc_pend
    addi a0, sp, 72
    addi a1, sp, 24
    call l_json_parse_resp
    mv s6, a0
    beqz s6, Lcdpc_err_a
    mv a0, s6
    li a1, OS_JK_ERROR
    call pm_jog
    beqz a0, Lcdpc_err_a
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 3
    beq t0, t1, Lcdpc_estr
    li t1, 5
    bne t0, t1, Lcdpc_err_a
    li a1, OS_JK_CODE
    addi a2, sp, 104
    call pm_jgs
    beqz a0, Lcdpc_err_a
    ld s7, 104(sp)
    ld s8, 112(sp)
    j Lcdpc_ecmp
Lcdpc_estr:
    ld s7, OFF_JVAL_STR(a0)
    ld s8, (OFF_JVAL_STR + 8)(a0)
Lcdpc_ecmp:
    mv a0, s7
    mv a1, s8
    li a2, OS_ERR_CODEX_PEND
    call pm_seq
    bnez a0, Lcdpc_pend_a
    mv a0, s7
    mv a1, s8
    li a2, OS_ERR_SLOW
    call pm_seq
    bnez a0, Lcdpc_slow_a
Lcdpc_err_a:
    li s4, -1
    j Lcdpc_fin_a
Lcdpc_pend_a:
    li s4, 1
    j Lcdpc_fin_a
Lcdpc_slow_a:
    li s4, 2
Lcdpc_fin_a:
    addi a0, sp, 72
    call pm_arena_zero_destroy
    j Lcdpc_fin
Lcdpc_pend:
    li s4, 1
Lcdpc_fin:
    mv a0, sp
    li a1, 2
    call pm_buf_zero_free_n
    mv a0, s4
    tail pm_ep_28

.p2align 2
l_login_codex_device:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -400
    mv a0, sp
    li a1, 7
    li a2, 128
    call pm_buf_init_n
    mv a0, sp
    li a1, 0
    li a2, OS_OAI_BASE
    li a3, OS_CODEX_DEV_UC_P
    call l_base_url_mode
    li a0, OS_CODEX_CID
    call pm_sp
    mv a2, a0
    addi a0, sp, 24
    li a1, OS_J_CID0
    call pm_bkv
    addi a0, sp, 24
    li a1, 0x7d
    call pm_buf_append_char
    addi a0, sp, 168
    li a1, 0
    li a2, OS_HDR_JSON
    call l_hdrs_ct
    ld a0, (0 + OFF_BUF_DATA)(sp)
    addi a1, sp, 168
    ld a2, (24 + OFF_BUF_DATA)(sp)
    ld a3, (24 + OFF_BUF_LEN)(sp)
    mv a4, s2
    addi a5, sp, 48
    call l_http_do_2xx
    mv s4, a0
    bnez s4, Llcd_fin
    addi a0, sp, 192
    addi a1, sp, 48
    call l_json_parse_resp
    mv s5, a0
    beqz s5, Llcd_err_a
    mv a0, s5
    li a1, OS_JK_DEV_AUTH_ID
    addi a2, sp, 224
    call l_jgs_ne
    beqz a0, Llcd_err_a
    mv a0, s5
    li a1, OS_JK_USER_CODE
    addi a2, sp, 240
    call l_jgs_ne
    beqz a0, Llcd_err_a
    ld a0, 240(sp)
    ld a1, 248(sp)
    call l_has_ctrl_chars
    bnez a0, Llcd_err_a
    mv a0, s5
    li a1, OS_JK_INTERVAL
    addi a2, sp, 256
    call l_json_nonneg_num_or_str
    beqz a0, Llcd_err_a
    addi a0, sp, 72
    ld a1, 224(sp)
    ld a2, 232(sp)
    call pm_buf_append
    addi a0, sp, 96
    ld a1, 240(sp)
    ld a2, 248(sp)
    call pm_buf_append
    addi a0, sp, 192
    call pm_arena_zero_destroy
    mv a0, sp
    li a1, 0
    li a2, OS_OAI_BASE
    li a3, OS_CODEX_DEV_VR_P
    call l_base_url_mode
    mv a0, s1
    ld a1, (0 + OFF_BUF_DATA)(sp)
    ld a2, (96 + OFF_BUF_DATA)(sp)
    call l_dev_show
    mv a0, sp
    li a1, 0
    li a2, OS_OAI_BASE
    li a3, OS_CODEX_DEV_TK_P
    call l_base_url_mode
    ld t0, (0 + OFF_BUF_DATA)(sp)
    sd t0, (264 + OFF_CDP_URL)(sp)
    ld t0, (72 + OFF_BUF_DATA)(sp)
    sd t0, (264 + OFF_CDP_DAI)(sp)
    ld t0, (96 + OFF_BUF_DATA)(sp)
    sd t0, (264 + OFF_CDP_UC)(sp)
    sd s2, (264 + OFF_CDP_SIG)(sp)
    addi t0, sp, 120
    sd t0, (264 + OFF_CDP_CODE)(sp)
    addi t0, sp, 144
    sd t0, (264 + OFF_CDP_VERIF)(sp)
    lla t0, l_codex_dev_poll_cb
    sd t0, (312 + OFF_DP_FN)(sp)
    addi t0, sp, 264
    sd t0, (312 + OFF_DP_CTX)(sp)
    sd s2, (312 + OFF_DP_SIG)(sp)
    sd s1, (312 + OFF_DP_UI)(sp)
    ld t0, 256(sp)
    sd t0, (312 + OFF_DP_INT_S)(sp)
    li t0, 900
    sd t0, (312 + OFF_DP_EXP_S)(sp)
    sd zero, (312 + OFF_DP_WAIT0)(sp)
    addi a0, sp, 312
    call l_device_poll
    mv s4, a0
    bnez s4, Llcd_fin
    mv a0, s1
    li a1, OS_ST_EXCH
    call l_ui_status
    mv a0, sp
    li a1, 0
    li a2, OS_OAI_BASE
    li a3, OS_CODEX_DEV_RD_P
    call l_base_url_mode
    ld a0, (120 + OFF_BUF_DATA)(sp)
    ld a1, (144 + OFF_BUF_DATA)(sp)
    ld a2, (0 + OFF_BUF_DATA)(sp)
    mv a3, s2
    mv a4, s1
    mv a5, s3
    call l_codex_exchange
    mv s4, a0
    j Llcd_fin
Llcd_err_a:
    addi a0, sp, 192
    call pm_arena_zero_destroy
    li s4, -1
Llcd_fin:
    mv a0, sp
    li a1, 7
    call pm_buf_zero_free_n
    mv a0, s4
    tail pm_ep_28

.p2align 2
l_chatgpt_parse_token:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -112
    mv s5, a4
    mv a0, sp
    mv a1, s1
    call l_json_parse_resp
    mv s6, a0
    beqz s6, Lcgpt_err
    beqz s3, Lcgpt_acc
    mv a0, s6
    li a1, OS_JK_ID_TOKEN
    addi a2, sp, 32
    call l_jgs_ne
    beqz a0, Lcgpt_err
Lcgpt_acc:
    mv a0, s6
    li a1, OS_JK_ACCESS
    addi a2, sp, 32
    call l_jgs_ne
    beqz a0, Lcgpt_err
    mv a0, s6
    li a1, OS_JK_REFRESH
    addi a2, sp, 48
    call l_jgs_ne
    beqz a0, Lcgpt_err
    mv a0, s6
    li a1, OS_JK_SCOPE
    addi a2, sp, 80
    call pm_jgs
    beqz a0, Lcgpt_err
    ld a0, 80(sp)
    ld a1, 88(sp)
    li a2, OS_CGPT_DIRECT_SC
    call l_scope_has_token
    beqz a0, Lcgpt_err
    mv a0, s6
    li a1, OS_JK_EXPIRES
    addi a2, sp, 96
    call l_json_pos_num
    beqz a0, Lcgpt_err
    mv a0, s2
    call strlen
    sd s2, 64(sp)
    sd a0, 72(sp)
    call pm_now_ms
    ld t0, 96(sp)
    li t1, 1000
    mul t0, t0, t1
    add a2, t0, a0
    li t1, 180000
    sub a2, a2, t1
    mv a0, s4
    mv a1, s5
    addi a3, sp, 32
    call l_cred_fill
    mv s6, a0
    j Lcgpt_fin
Lcgpt_err:
    li s6, -1
Lcgpt_fin:
    mv a0, sp
    call pm_arena_zero_destroy
    mv a0, s6
    tail pm_ep_28

.p2align 2
l_login_chatgpt:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -624
    mv a0, sp
    li a1, 4
    li a2, 256
    call pm_buf_init_n
    addi a0, sp, 96
    li a1, 2
    call l_sec_buf_init_n
    addi a0, sp, 224
    addi a1, sp, 272
    call l_pkce_gen
    addi a0, sp, 320
    li a1, 32
    call arc4random_buf
    addi a0, sp, 320
    li a1, 32
    addi a2, sp, 352
    call l_b64url_encode
    addi a0, sp, 320
    li a1, 32
    call arc4random_buf
    addi a0, sp, 320
    li a1, 32
    addi a2, sp, 400
    call l_b64url_encode
    addi a0, sp, 320
    li a1, 32
    call pm_zero
    li a0, OS_URN_UUID
    call pm_sp
    mv a1, a0
    addi a0, sp, 448
    li a2, 9
    call memcpy
    addi a0, sp, 457
    call l_get_or_create_device_id
    li a0, 1455
    addi a1, sp, 560
    addi a2, sp, 568
    call l_cb_host_port
    ld a0, 560(sp)
    lwu a1, 568(sp)
    addi a2, sp, 144
    addi a3, sp, 148
    addi a4, sp, 512
    call l_cb_start
    beqz a0, Llcg_redir
    mv a0, s1
    li a1, OS_ST_PORT_BUSY
    call l_ui_status
    li s6, -1
    j Llcg_fin
Llcg_redir:
    li a0, OS_LOOPBACK
    call pm_sp
    mv s4, a0
    li a0, OS_CODEX_CB_PATH
    call pm_sp
    mv a3, a0
    addi a0, sp, 24
    mv a1, s4
    lhu a2, 148(sp)
    call l_build_redir_uri
    mv a0, sp
    li a1, 0
    li a2, OS_OAI_BASE
    li a3, OS_CGPT_AUTH_P
    call l_base_url_mode
    mv a0, sp
    li a1, 0x3f
    call pm_buf_append_char
    addi a2, sp, 576
    addi t0, sp, 448
    ld t1, (24 + OFF_BUF_DATA)(sp)
    sd t0, 0(a2)
    sd t1, 8(a2)
    addi t0, sp, 352
    addi t1, sp, 272
    sd t0, 16(a2)
    sd t1, 24(a2)
    addi t0, sp, 400
    sd t0, 32(a2)
    mv a0, sp
    li a1, OS_F_CGPT_AUTH
    call l_form_emit
    li t0, (CB_FL_REQ_CID | CB_FL_STRICT_PFX)
    sh t0, (144 + OFF_CB_FLAGS)(sp)
    li a0, OS_CODEX_CB_PATH
    call pm_sp
    sd a0, (144 + OFF_CB_PATH)(sp)
    addi t0, sp, 352
    sd t0, (144 + OFF_CB_STATE)(sp)
    ld t0, (24 + OFF_BUF_DATA)(sp)
    sd t0, (144 + OFF_CB_PFX)(sp)
    addi t0, sp, 48
    sd t0, (144 + OFF_CB_CODE)(sp)
    addi t0, sp, 72
    sd t0, (144 + OFF_CB_CID)(sp)
    mv a0, s1
    ld a1, (0 + OFF_BUF_DATA)(sp)
    addi a2, sp, 144
    mv a3, s2
    li a4, 900
    call l_cb_show_and_wait
    mv s6, a0
    bnez s6, Llcg_fin
    mv a0, sp
    li a1, 0
    li a2, OS_OAI_BASE
    li a3, OS_CGPT_TOK_P
    call l_base_url_mode
    addi a2, sp, 576
    ld t0, (72 + OFF_BUF_DATA)(sp)
    ld t1, (48 + OFF_BUF_DATA)(sp)
    sd t0, 0(a2)
    sd t1, 8(a2)
    addi t0, sp, 224
    ld t1, (24 + OFF_BUF_DATA)(sp)
    sd t0, 16(a2)
    sd t1, 24(a2)
    addi a0, sp, 96
    li a1, OS_F_CGPT_EXCH
    call l_form_emit
    addi a0, sp, 528
    li a1, 1
    call l_hdrs_form
    ld a0, (0 + OFF_BUF_DATA)(sp)
    addi a1, sp, 528
    ld a2, (96 + OFF_BUF_DATA)(sp)
    ld a3, (96 + OFF_BUF_LEN)(sp)
    mv a4, s2
    addi a5, sp, 120
    call l_http_do_2xx
    mv s6, a0
    bnez s6, Llcg_fin
    addi a0, sp, 120
    ld a1, (72 + OFF_BUF_DATA)(sp)
    li a2, 1
    mv a3, s3
    mv a4, s1
    call l_chatgpt_parse_token
    mv s6, a0
Llcg_fin:
    addi a0, sp, 224
    li a1, 288
    call pm_zero
    mv a0, sp
    li a1, 6
    call pm_buf_zero_free_n
    mv a0, s6
    tail pm_ep_28

.p2align 2
l_parse_std_token:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -128
    mv s5, a4
    mv s6, a5
    mv s7, a6
    mv a0, sp
    mv a1, s1
    call l_json_parse_resp
    mv s8, a0
    beqz s8, Lpst_err
    mv a0, s8
    li a1, OS_JK_ACCESS
    addi a2, sp, 32
    call l_jgs_ne
    beqz a0, Lpst_err
    mv a0, s8
    li a1, OS_JK_REFRESH
    addi a2, sp, 48
    call pm_jgs
    bnez a0, Lpst_ref_ok
    beqz s4, Lpst_err
    mv a0, s4
    call strlen
    beqz a0, Lpst_err
    sd s4, 48(sp)
    sd a0, 56(sp)
    j Lpst_exp
Lpst_ref_ok:
    ld t0, 56(sp)
    beqz t0, Lpst_err
Lpst_exp:
    mv a0, s8
    li a1, OS_JK_EXPIRES
    addi a2, sp, 96
    call l_json_pos_num
    bnez a0, Lpst_scope
    andi t0, s7, 1
    beqz t0, Lpst_err
    mv a0, s8
    li a1, OS_JK_EXPIRES
    call pm_jog
    bnez a0, Lpst_err
    li t0, 3600
    sd t0, 96(sp)
Lpst_scope:
    sd zero, 64(sp)
    sd zero, 72(sp)
    sd zero, 80(sp)
    sd zero, 88(sp)
    andi t0, s7, 2
    beqz t0, Lpst_fill
    mv a0, s8
    li a1, OS_JK_SCOPE
    addi a2, sp, 80
    call pm_jgs
Lpst_fill:
    call pm_now_ms
    ld t0, 96(sp)
    li t1, 1000
    mul t0, t0, t1
    add a2, t0, a0
    sub a2, a2, s5
    mv a0, s2
    mv a1, s3
    addi a3, sp, 32
    call l_cred_fill
    mv s8, a0
    j Lpst_fin
Lpst_err:
    li s8, -1
Lpst_fin:
    mv a0, sp
    call pm_arena_zero_destroy
    mv a0, s8
    tail pm_ep_28

.p2align 2
l_std_dev_poll_cb:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -160
    mv a0, sp
    li a1, 2
    call l_sec_buf_init_n
    ld t0, OFF_SDP_CID(s1)
    ld t1, OFF_SDP_DCODE(s1)
    sd t0, 144(sp)
    sd t1, 152(sp)
    mv a0, sp
    li a1, OS_F_STD_POLL
    addi a2, sp, 144
    call l_form_emit
    addi a0, sp, 48
    li a1, 1
    call l_hdrs_form
    ld a0, OFF_SDP_URL(s1)
    addi a1, sp, 48
    ld a2, (0 + OFF_BUF_DATA)(sp)
    ld a3, (0 + OFF_BUF_LEN)(sp)
    ld a4, OFF_SDP_SIG(s1)
    addi a5, sp, 24
    addi a6, sp, 72
    call l_http_do
    mv s3, a0
    bnez s3, Lsdpc_fin
    ld s4, 72(sp)
    lw s5, OFF_SDP_MODE(s1)
    li t0, 1
    bne s5, t0, Lsdpc_chk2xx
    li t0, 500
    bge s4, t0, Lsdpc_fail
Lsdpc_chk2xx:
    addi t0, s4, -200
    li t1, 100
    bgeu t0, t1, Lsdpc_err_parse
    li t0, 1
    beq s5, t0, Lsdpc_chk_acc
    li t0, 2
    bne s5, t0, Lsdpc_std_tok
Lsdpc_chk_acc:
    addi a0, sp, 88
    addi a1, sp, 24
    call l_json_parse_resp
    mv s6, a0
    beqz s6, Lsdpc_err_a
    mv a0, s6
    li a1, OS_JK_ACCESS
    addi a2, sp, 120
    call l_jgs_ne
    beqz a0, Lsdpc_200_to_err
    li t0, 1
    beq s5, t0, Lsdpc_kimi_ok
    ld a0, OFF_SDP_IDTOK(s1)
    ld a1, 120(sp)
    ld a2, 128(sp)
    call pm_buf_set
    li s3, 0
    j Lsdpc_fin_a
Lsdpc_kimi_ok:
    addi a0, sp, 88
    call pm_arena_zero_destroy
    j Lsdpc_std_tok
Lsdpc_200_to_err:
    addi a0, sp, 88
    call pm_arena_zero_destroy
    j Lsdpc_err_parse
Lsdpc_std_tok:
    li a6, 0
    bnez s5, Lsdpc_pf_rad
    li a6, 1
    j Lsdpc_pf_go
Lsdpc_pf_rad:
    li t0, 3
    bne s5, t0, Lsdpc_pf_go
    li a6, 2
Lsdpc_pf_go:
    addi a0, sp, 24
    ld a1, OFF_SDP_CRED(s1)
    ld a2, OFF_SDP_UI(s1)
    li a3, 0
    ld a4, OFF_SDP_SKEW(s1)
    li a5, 0
    call l_parse_std_token
    mv s3, a0
    j Lsdpc_fin
Lsdpc_err_parse:
    addi a0, sp, 88
    addi a1, sp, 24
    call l_json_parse_resp
    mv s6, a0
    beqz s6, Lsdpc_err_a
    mv a0, s6
    li a1, OS_JK_ERROR
    addi a2, sp, 120
    call pm_jgs
    beqz a0, Lsdpc_err_a
    ld a0, 120(sp)
    ld a1, 128(sp)
    li a2, OS_DEV_ERR_TBL
    call pm_str_table_match
    beqz a0, Lsdpc_pend_a
    li t0, 1
    beq a0, t0, Lsdpc_slow_a
    li t0, 4
    beq a0, t0, Lsdpc_exp_a
    li t0, 2
    beq a0, t0, Lsdpc_den_a
    li t0, 3
    bne a0, t0, Lsdpc_err_a
Lsdpc_den_a:
    li a1, OS_ST_DENIED
    j Lsdpc_ui_err
Lsdpc_exp_a:
    li a1, OS_ST_EXPIRED
Lsdpc_ui_err:
    ld a0, OFF_SDP_UI(s1)
    call l_ui_status
Lsdpc_err_a:
    li s3, -1
    j Lsdpc_fin_a
Lsdpc_slow_a:
    mv a0, s6
    li a1, OS_JK_INTERVAL
    addi a2, sp, 136
    call l_json_pos_num
    beqz a0, Lsdpc_slow_ret
    ld t0, 136(sp)
    sd t0, 0(s2)
Lsdpc_slow_ret:
    li s3, 2
    j Lsdpc_fin_a
Lsdpc_pend_a:
    li s3, 1
Lsdpc_fin_a:
    addi a0, sp, 88
    call pm_arena_zero_destroy
    j Lsdpc_fin
Lsdpc_fail:
    li s3, -1
Lsdpc_fin:
    mv a0, sp
    li a1, 2
    call pm_buf_zero_free_n
    mv a0, s3
    tail pm_ep_28

.p2align 2
l_meta_mint_key:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -224
    mv s7, a4
    mv a0, sp
    li a1, 256
    call pm_buf_init
    addi a0, sp, 24
    li a1, 2
    call l_sec_buf_init_n
    li a0, OS_TENV_MINT
    call l_tov
    bnez a0, Lmmk_app
    li a0, OS_TENV_BASE
    call l_tov
    bnez a0, Lmmk_app
    li a0, OS_META_MINT_BASE
    call pm_sp
Lmmk_app:
    mv a1, a0
    mv a0, sp
    call pm_buf_append_cstr
    mv a0, sp
    call pm_buf_strip_slash
    mv a0, sp
    li a1, OS_META_MINT_P
    call pm_bcs
    addi a0, sp, 24
    li a1, OS_HDR_AUTH_BR
    mv a2, s1
    call pm_bcs_cstr
    li a0, OS_HDR_ACCEPT
    call pm_sp
    sd a0, 72(sp)
    ld a0, (24 + OFF_BUF_DATA)(sp)
    sd a0, 80(sp)
    li a0, OS_HDR_JSON
    call pm_sp
    sd a0, 88(sp)
    li a0, OS_HDR_META_VER
    call pm_sp
    sd a0, 96(sp)
    sd zero, 104(sp)
    li a0, OS_EOBJ
    call pm_sp
    mv a2, a0
    ld a0, (0 + OFF_BUF_DATA)(sp)
    addi a1, sp, 72
    li a3, 2
    mv a4, s2
    addi a5, sp, 48
    addi a6, sp, 112
    mv a7, s7
    call l_http_do_to
    mv s5, a0
    addi a0, sp, 24
    call pm_buf_zero_free
    bnez s5, Lmmk_fin
    ld t0, 112(sp)
    addi t0, t0, -200
    li t1, 100
    bgeu t0, t1, Lmmk_err
    addi a0, sp, 120
    addi a1, sp, 48
    call l_json_parse_resp
    mv s6, a0
    beqz s6, Lmmk_err_a
    mv a0, s6
    li a1, OS_JK_API_KEY
    addi a2, sp, 152
    call l_jgs_ne
    beqz a0, Lmmk_err_a
    mv a0, s1
    call strlen
    sd s1, 168(sp)
    sd a0, 176(sp)
    sd zero, 184(sp)
    sd zero, 192(sp)
    sd zero, 200(sp)
    sd zero, 208(sp)
    call pm_now_ms
    li t0, 86400000
    add a2, a0, t0
    mv a0, s4
    mv a1, s3
    addi a3, sp, 152
    call l_cred_fill
    mv s5, a0
    j Lmmk_fin_a
Lmmk_err_a:
    li s5, -1
Lmmk_fin_a:
    addi a0, sp, 120
    call pm_arena_zero_destroy
    j Lmmk_fin
Lmmk_err:
    li s5, -1
Lmmk_fin:
    addi a0, sp, 48
    call pm_buf_zero_free
    mv a0, sp
    call pm_buf_zero_free
    mv a0, s5
    tail pm_ep_28

.p2align 2
l_try_uri:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -16
    mv a2, sp
    call pm_jgs
    beqz a0, Ltu_miss
    ld a1, 0(sp)
    ld a2, 8(sp)
    beqz a2, Ltu_emp
    mv a0, s3
    call pm_buf_set
    ld a0, OFF_BUF_DATA(s3)
    mv a1, s4
    call l_url_is_trusted
    li t0, 2
    bnez a0, Ltu_ret
    li t0, -1
Ltu_ret:
    mv a0, t0
    tail pm_ep_22
Ltu_emp:
    tail pm_ep_22_1
Ltu_miss:
    tail pm_ep_22_0

.p2align 2
l_login_std_device:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -496
    lla s6, Lstd_dev_tbl
    li t0, SZ_DEV_DESC
    mul t0, s4, t0
    add s6, s6, t0
    mv a0, sp
    li a1, 7
    li a2, 256
    call pm_buf_init_n
    mv a0, sp
    lhu a1, OFF_DD_UMODE(s6)
    lhu a2, OFF_DD_BASE(s6)
    lhu a3, OFF_DD_DEVP(s6)
    call l_base_url_mode
    sw zero, 168(sp)
    addi a0, sp, 24
    addi a1, sp, 168
    li a2, OS_P_CID
    lhu a3, OFF_DD_CID(s6)
    call l_form_add_id
    lhu a3, OFF_DD_SCOPE(s6)
    beqz a3, Llsd_chk_ref
    addi a0, sp, 24
    addi a1, sp, 168
    li a2, OS_P_SCOPE
    call l_form_add_id
Llsd_chk_ref:
    lhu a3, OFF_DD_REF(s6)
    beqz a3, Llsd_post
    addi a0, sp, 24
    addi a1, sp, 168
    li a2, OS_P_REFERRER
    call l_form_add_id
Llsd_post:
    addi a0, sp, 176
    li a1, 1
    call l_hdrs_form
    ld a0, (0 + OFF_BUF_DATA)(sp)
    addi a1, sp, 176
    ld a2, (24 + OFF_BUF_DATA)(sp)
    ld a3, (24 + OFF_BUF_LEN)(sp)
    mv a4, s2
    addi a5, sp, 48
    call l_http_do_2xx
    mv s4, a0
    bnez s4, Llsd_fin
    addi a0, sp, 208
    addi a1, sp, 48
    call l_json_parse_resp
    mv s5, a0
    beqz s5, Llsd_err_a
    mv a0, s5
    li a1, OS_JK_DEV_CODE
    addi a2, sp, 240
    call l_jgs_ne
    beqz a0, Llsd_err_a
    mv a0, s5
    li a1, OS_JK_USER_CODE
    addi a2, sp, 256
    call l_jgs_ne
    beqz a0, Llsd_err_a
    ld a0, 256(sp)
    ld a1, 264(sp)
    call l_has_ctrl_chars
    bnez a0, Llsd_bad_uri
    lbu s7, OFF_DD_URIM(s6)
    li t0, 2
    beq s7, t0, Llsd_uri_meta
    seqz s8, s7
    mv a0, s5
    li a1, OS_JK_VERIF_URI
    addi a2, sp, 120
    mv a3, s8
    call l_try_uri
    beqz a0, Llsd_err_a
    bltz a0, Llsd_bad_uri
    li t0, 1
    bne a0, t0, Llsd_uri_c
    beqz s7, Llsd_err_a
    j Llsd_bad_uri
Llsd_uri_c:
    li t0, 3
    beq s7, t0, Llsd_uri_ok
    mv a0, s5
    li a1, OS_JK_VERIF_URIC
    addi a2, sp, 120
    mv a3, s8
    call l_try_uri
    bltz a0, Llsd_bad_uri
    bnez a0, Llsd_uri_c1
    li t0, 1
    beq s7, t0, Llsd_err_a
    j Llsd_uri_ok
Llsd_uri_c1:
    li t0, 1
    bne a0, t0, Llsd_uri_ok
    beqz s7, Llsd_uri_ok
    j Llsd_bad_uri
Llsd_uri_meta:
    mv a0, s5
    li a1, OS_JK_VERIF_URIC
    addi a2, sp, 120
    li a3, 0
    call l_try_uri
    li t0, 2
    beq a0, t0, Llsd_uri_ok
    mv a0, s5
    li a1, OS_JK_VERIF_URI
    addi a2, sp, 120
    li a3, 0
    call l_try_uri
    li t0, 2
    bne a0, t0, Llsd_bad_uri
Llsd_uri_ok:
    lhu t0, OFF_DD_EXP(s6)
    sd t0, 296(sp)
    mv a0, s5
    li a1, OS_JK_EXPIRES
    addi a2, sp, 296
    call l_json_pos_num
    bnez a0, Llsd_int
    lhu t0, OFF_DD_EXP(s6)
    beqz t0, Llsd_err_a
Llsd_int:
    lhu t0, OFF_DD_INT(s6)
    sd t0, 304(sp)
    mv a0, s5
    li a1, OS_JK_INTERVAL
    addi a2, sp, 304
    call l_json_pos_num
    addi a0, sp, 72
    ld a1, 240(sp)
    ld a2, 248(sp)
    call pm_buf_append
    addi a0, sp, 96
    ld a1, 256(sp)
    ld a2, 264(sp)
    call pm_buf_append
    addi a0, sp, 208
    call pm_arena_zero_destroy
    mv a0, s1
    ld a1, (120 + OFF_BUF_DATA)(sp)
    ld a2, (96 + OFF_BUF_DATA)(sp)
    call l_dev_show
    mv a0, sp
    lhu a1, OFF_DD_UMODE(s6)
    lhu a2, OFF_DD_BASE(s6)
    lhu a3, OFF_DD_TOKP(s6)
    call l_base_url_mode
    ld t0, (0 + OFF_BUF_DATA)(sp)
    sd t0, (320 + OFF_SDP_URL)(sp)
    lhu a0, OFF_DD_CID(s6)
    call pm_sp
    sd a0, (320 + OFF_SDP_CID)(sp)
    ld t0, (72 + OFF_BUF_DATA)(sp)
    sd t0, (320 + OFF_SDP_DCODE)(sp)
    sd s2, (320 + OFF_SDP_SIG)(sp)
    sd s1, (320 + OFF_SDP_UI)(sp)
    lbu s7, OFF_DD_MODE(s6)
    li t1, 2
    mv t0, s3
    bne s7, t1, Llsd_st_cred
    li t0, 0
Llsd_st_cred:
    sd t0, (320 + OFF_SDP_CRED)(sp)
    li t0, 0
    bne s7, t1, Llsd_st_idtok
    addi t0, sp, 144
Llsd_st_idtok:
    sd t0, (320 + OFF_SDP_IDTOK)(sp)
    lhu t0, OFF_DD_SKEWS(s6)
    li t1, 1000
    mul t0, t0, t1
    sd t0, (320 + OFF_SDP_SKEW)(sp)
    sw s7, (320 + OFF_SDP_MODE)(sp)
    lla t0, l_std_dev_poll_cb
    sd t0, (400 + OFF_DP_FN)(sp)
    addi t0, sp, 320
    sd t0, (400 + OFF_DP_CTX)(sp)
    sd s2, (400 + OFF_DP_SIG)(sp)
    sd s1, (400 + OFF_DP_UI)(sp)
    ld t0, 304(sp)
    sd t0, (400 + OFF_DP_INT_S)(sp)
    ld t0, 296(sp)
    sd t0, (400 + OFF_DP_EXP_S)(sp)
    lbu t0, OFF_DD_WAIT0(s6)
    sd t0, (400 + OFF_DP_WAIT0)(sp)
    addi a0, sp, 400
    call l_device_poll
    mv s4, a0
    bnez s4, Llsd_fin
    li t0, 2
    bne s7, t0, Llsd_fin
    mv a0, s1
    li a1, OS_ST_MINT
    call l_ui_status
    li a0, OS_TENV_TIMEOUT
    li a1, 30000
    call l_tov_u64
    mv a4, a0
    ld a0, (144 + OFF_BUF_DATA)(sp)
    mv a1, s2
    mv a2, s1
    mv a3, s3
    call l_meta_mint_key
    mv s4, a0
    j Llsd_fin
Llsd_bad_uri:
    mv a0, s1
    li a1, OS_ST_BAD_URI
    call l_ui_status
Llsd_err_a:
    addi a0, sp, 208
    call pm_arena_zero_destroy
    li s4, -1
Llsd_fin:
    mv a0, sp
    li a1, 7
    call pm_buf_zero_free_n
    mv a0, s4
    tail pm_ep_28

.p2align 2
l_refresh_meta:
    mv t0, ra
    call pm_pro_26m
    mv s5, s2
    mv s6, s3
    li t0, OFF_AC_REFRESH
    add t0, s1, t0
    lbu t0, 0(t0)
    beqz t0, Lrm_err0
    li a0, 1
    li a1, SZ_PM_AUTH_CRED
    call calloc
    mv s2, a0
    beqz s2, Lrm_err0
    call pm_now_ms
    sub a4, s6, a0
    blez a4, Lrm_err
    li t0, OFF_AC_REFRESH
    add a0, s1, t0
    mv a1, s5
    li a2, 0
    mv a3, s2
    call l_meta_mint_key
    mv s3, a0
    bnez s3, Lrm_fin
    mv a0, s1
    mv a1, s2
    li a2, SZ_PM_AUTH_CRED
    call memcpy
    j Lrm_fin
Lrm_err:
    li s3, -1
Lrm_fin:
    mv a0, s2
    call pm_auth_zero_cred
    mv a0, s2
    call free
    mv a0, s3
    tail pm_ep_26
Lrm_err0:
    tail pm_ep_26_m1

.p2align 2
l_refresh_std:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -144
    lla s7, Lstd_ref_tbl
    li t0, SZ_REF_DESC
    mul t0, s4, t0
    add s7, s7, t0
    mv s5, s2
    mv s6, s3
    li t0, OFF_AC_REFRESH
    add t0, s1, t0
    lbu t0, 0(t0)
    beqz t0, Lrs_err0
    lbu s8, OFF_RD_KIND(s7)
    li t0, 1
    bne s8, t0, Lrs_alloc
    li t0, OFF_AC_EXTRA_ID
    add t0, s1, t0
    lbu t0, 0(t0)
    beqz t0, Lrs_err0
Lrs_alloc:
    li a0, 1
    li a1, SZ_PM_AUTH_CRED
    call calloc
    mv s2, a0
    beqz s2, Lrs_err0
    mv a0, sp
    li a1, 256
    call pm_buf_init
    addi a0, sp, 24
    li a1, 2
    call l_sec_buf_init_n
    mv a0, sp
    lhu a1, OFF_RD_UMODE(s7)
    lhu a2, OFF_RD_BASE(s7)
    lhu a3, OFF_RD_TOKP(s7)
    call l_base_url_mode
    sw zero, 104(sp)
    addi a0, sp, 24
    addi a1, sp, 104
    li a2, OS_P_GRANT
    li a3, OS_P_GT_REF
    call l_form_add_id
    lhu a3, OFF_RD_CID(s7)
    beqz a3, Lrs_cid_extra
    addi a0, sp, 24
    addi a1, sp, 104
    li a2, OS_P_CID
    call l_form_add_id
    j Lrs_add_ref
Lrs_cid_extra:
    li t0, OFF_AC_EXTRA_ID
    add a3, s1, t0
    addi a0, sp, 24
    addi a1, sp, 104
    li a2, OS_P_CID
    call l_form_add
Lrs_add_ref:
    li t0, OFF_AC_REFRESH
    add a3, s1, t0
    addi a0, sp, 24
    addi a1, sp, 104
    li a2, OS_P_GT_REF
    call l_form_add
    li t0, 1
    bne s8, t0, Lrs_hdrs
    addi a0, sp, 24
    addi a1, sp, 104
    li a2, OS_P_RES
    li a3, OS_CGPT_RES
    call l_form_add_id
Lrs_hdrs:
    addi a0, sp, 72
    lbu a1, OFF_RD_ACCEPT(s7)
    call l_hdrs_form
    li s9, 0
    li s10, 0
    li s3, -1
    li t0, 3
    bne s8, t0, Lrs_req
    li a0, OS_TENV_POLLMIN
    li a1, 1000
    call l_tov_u64
    mv s9, a0
Lrs_try:
    beqz s10, Lrs_req
    call pm_now_ms
    sub t0, s6, a0
    blez t0, Lrs_fin
    addi t1, s10, -1
    sll a0, s9, t1
    bltu a0, t0, Lrs_slp
    mv a0, t0
Lrs_slp:
    mv a1, s5
    call l_abortable_sleep
    beqz a0, Lrs_req
    mv s3, a0
    j Lrs_fin
Lrs_req:
    call pm_now_ms
    sub a7, s6, a0
    blez a7, Lrs_fin
    ld a0, (0 + OFF_BUF_DATA)(sp)
    addi a1, sp, 72
    ld a2, (24 + OFF_BUF_DATA)(sp)
    ld a3, (24 + OFF_BUF_LEN)(sp)
    mv a4, s5
    addi a5, sp, 48
    addi a6, sp, 96
    call l_http_do_to
    li t0, -2
    bne a0, t0, Lrs_chk_rc
    li s3, -2
    j Lrs_fin
Lrs_chk_rc:
    bnez a0, Lrs_retry_chk
    ld t0, 96(sp)
    addi t1, t0, -200
    li t2, 100
    bgeu t1, t2, Lrs_http_fail
    beqz s8, Lrs_p_codex
    li t0, 1
    beq s8, t0, Lrs_p_cgpt
    li a3, 0
    li t0, 2
    bne s8, t0, Lrs_p_std
    li t0, OFF_AC_REFRESH
    add a3, s1, t0
Lrs_p_std:
    lhu a4, OFF_RD_SKEWS(s7)
    li t1, 1000
    mul a4, a4, t1
    addi a0, sp, 48
    mv a1, s2
    li a2, 0
    li a5, 0
    lbu a6, OFF_RD_PFLAGS(s7)
    call l_parse_std_token
    j Lrs_p_done
Lrs_p_codex:
    addi a0, sp, 48
    mv a1, s2
    li a2, 0
    call l_codex_parse_token
    j Lrs_p_done
Lrs_p_cgpt:
    addi a0, sp, 48
    li t0, OFF_AC_EXTRA_ID
    add a1, s1, t0
    li a2, 0
    mv a3, s2
    li a4, 0
    call l_chatgpt_parse_token
Lrs_p_done:
    mv s3, a0
    bnez s3, Lrs_fin
    mv a0, s1
    mv a1, s2
    li a2, SZ_PM_AUTH_CRED
    call memcpy
    j Lrs_fin
Lrs_http_fail:
    li t1, 3
    bne s8, t1, Lrs_fin
    li t1, 401
    beq t0, t1, Lrs_fin
    li t1, 403
    beq t0, t1, Lrs_fin
    li t1, 429
    beq t0, t1, Lrs_retry
    li t1, 500
    blt t0, t1, Lrs_fin
Lrs_retry_chk:
    li t1, 3
    bne s8, t1, Lrs_fin
Lrs_retry:
    addiw s10, s10, 1
    li t1, 4
    bltu s10, t1, Lrs_try
Lrs_fin:
    mv a0, sp
    li a1, 3
    call pm_buf_zero_free_n
    mv a0, s2
    call pm_auth_zero_cred
    mv a0, s2
    call free
    mv a0, s3
    tail pm_ep_28
Lrs_err0:
    tail pm_ep_28_m1

.p2align 2
l_login_openrouter:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -512
    mv a0, sp
    li a1, 4
    li a2, 256
    call pm_buf_init_n
    addi a0, sp, 96
    li a1, 2
    call l_sec_buf_init_n
    addi a0, sp, 224
    addi a1, sp, 272
    call l_pkce_gen
    addi a0, sp, 320
    call l_gen_uuid_v4
    addi a0, sp, 72
    li a1, OS_OR_CB_PFX
    addi a2, sp, 320
    call pm_bcs_cstr
    li a0, 0
    addi a1, sp, 472
    li a2, 0
    call l_cb_host_port
    ld s4, 472(sp)
    mv a0, s4
    li a1, 0
    addi a2, sp, 144
    addi a3, sp, 148
    addi a4, sp, 368
    call l_cb_start
    bnez a0, Llor_err
    addi a0, sp, 24
    mv a1, s4
    lhu a2, 148(sp)
    ld a3, (72 + OFF_BUF_DATA)(sp)
    call l_build_redir_uri
    mv a0, sp
    li a1, 0
    li a2, OS_OR_BASE
    li a3, OS_OR_AUTH_P
    call l_base_url_mode
    mv a0, sp
    li a1, 0x3f
    call pm_buf_append_char
    ld t0, (24 + OFF_BUF_DATA)(sp)
    addi t1, sp, 272
    sd t0, 480(sp)
    sd t1, 488(sp)
    mv a0, sp
    li a1, OS_F_OR_AUTH
    addi a2, sp, 480
    call l_form_emit
    li t0, CB_FL_BARE_CODE
    sh t0, (144 + OFF_CB_FLAGS)(sp)
    ld t0, (72 + OFF_BUF_DATA)(sp)
    sd t0, (144 + OFF_CB_PATH)(sp)
    sd zero, (144 + OFF_CB_STATE)(sp)
    sd zero, (144 + OFF_CB_PFX)(sp)
    addi t0, sp, 48
    sd t0, (144 + OFF_CB_CODE)(sp)
    sd zero, (144 + OFF_CB_CID)(sp)
    mv a0, s1
    ld a1, (0 + OFF_BUF_DATA)(sp)
    addi a2, sp, 144
    mv a3, s2
    li a4, 300
    call l_cb_show_and_wait
    mv s6, a0
    bnez s6, Llor_fin
    mv a0, sp
    li a1, 0
    li a2, OS_OR_BASE
    li a3, OS_OR_TOK_P
    call l_base_url_mode
    addi a0, sp, 96
    li a1, OS_J_OR0
    ld a2, (48 + OFF_BUF_DATA)(sp)
    ld a3, (48 + OFF_BUF_LEN)(sp)
    call pm_bkvn
    addi a0, sp, 96
    li a1, OS_J_OR1
    addi a2, sp, 224
    call pm_bkv
    addi a0, sp, 96
    li a1, OS_J_OR2
    call pm_bcs
    addi a0, sp, 384
    li a1, 1
    li a2, OS_HDR_JSON
    call l_hdrs_ct
    ld a0, (0 + OFF_BUF_DATA)(sp)
    addi a1, sp, 384
    ld a2, (96 + OFF_BUF_DATA)(sp)
    ld a3, (96 + OFF_BUF_LEN)(sp)
    mv a4, s2
    addi a5, sp, 120
    call l_http_do_2xx
    mv s6, a0
    bnez s6, Llor_fin
    addi a0, sp, 416
    addi a1, sp, 120
    call l_json_parse_resp
    mv s7, a0
    beqz s7, Llor_err_a
    mv a0, s7
    li a1, OS_JK_KEY
    addi a2, sp, 448
    call l_jgs_ne
    beqz a0, Llor_err_a
    sd zero, 464(sp)
    sd zero, 472(sp)
    sd zero, 480(sp)
    sd zero, 488(sp)
    sd zero, 496(sp)
    sd zero, 504(sp)
    li a2, 0x001fffffffffffff
    mv a0, s3
    mv a1, s1
    addi a3, sp, 448
    call l_cred_fill
    mv s6, a0
    j Llor_fin_a
Llor_err_a:
    li s6, -1
Llor_fin_a:
    addi a0, sp, 416
    call pm_arena_zero_destroy
    j Llor_fin
Llor_err:
    li s6, -1
Llor_fin:
    addi a0, sp, 224
    li a1, 144
    call pm_zero
    mv a0, sp
    li a1, 6
    call pm_buf_zero_free_n
    mv a0, s6
    tail pm_ep_28

.p2align 2
l_login_radius_browser:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -576
    mv a0, sp
    li a1, 4
    li a2, 256
    call pm_buf_init_n
    addi a0, sp, 96
    li a1, 2
    call l_sec_buf_init_n
    mv a0, sp
    li a1, 2
    li a2, 0
    li a3, OS_RAD_DISC_P
    call l_base_url_mode
    addi a0, sp, 384
    li a1, 1
    li a2, 0
    call l_hdrs_ct
    ld a0, (0 + OFF_BUF_DATA)(sp)
    addi a1, sp, 384
    li a2, 0
    li a3, 0
    mv a4, s2
    addi a5, sp, 120
    call l_http_do_2xx
    mv s6, a0
    bnez s6, Llrb_fin
    addi a0, sp, 416
    addi a1, sp, 120
    call l_json_parse_resp
    mv s7, a0
    beqz s7, Llrb_err_a
    mv a0, s7
    li a1, OS_JK_AUTH_EP
    addi a2, sp, 448
    call l_jgs_ne
    beqz a0, Llrb_err_a
    addi a0, sp, 72
    ld a1, 448(sp)
    ld a2, 456(sp)
    call pm_buf_append
    addi a0, sp, 416
    call pm_arena_zero_destroy
    ld a0, (72 + OFF_BUF_DATA)(sp)
    li a1, 0
    call l_url_is_trusted
    beqz a0, Llrb_bad_uri
    addi a0, sp, 224
    addi a1, sp, 272
    call l_pkce_gen
    addi a0, sp, 320
    call l_gen_uuid_v4
    li a0, OS_TENV_PORT
    li a1, 1456
    call l_tov_u64
    mv s5, a0
    li a0, OS_LOOPBACK
    call pm_sp
    mv s4, a0
    mv a1, s5
    addi a2, sp, 144
    addi a3, sp, 148
    addi a4, sp, 464
    call l_cb_start
    beqz a0, Llrb_redir
    mv a0, s1
    li a1, OS_ST_PORT_BUSY
    call l_ui_status
    j Llrb_err
Llrb_redir:
    li a0, OS_RAD_CB_PATH
    call pm_sp
    mv a3, a0
    addi a0, sp, 24
    mv a1, s4
    lhu a2, 148(sp)
    call l_build_redir_uri
    mv a0, sp
    call pm_buf_clear
    mv a0, sp
    ld a1, (72 + OFF_BUF_DATA)(sp)
    ld a2, (72 + OFF_BUF_LEN)(sp)
    li t0, 0
Llrb_cutq:
    bgeu t0, a2, Llrb_cutq_d
    add t1, a1, t0
    lbu t2, 0(t1)
    li t3, 0x3f
    beq t2, t3, Llrb_cutq_d
    li t3, 0x23
    beq t2, t3, Llrb_cutq_d
    addi t0, t0, 1
    j Llrb_cutq
Llrb_cutq_d:
    mv a2, t0
    call pm_buf_append
    mv a0, sp
    li a1, 0x3f
    call pm_buf_append_char
    ld t0, (24 + OFF_BUF_DATA)(sp)
    addi t1, sp, 272
    sd t0, 480(sp)
    sd t1, 488(sp)
    addi t0, sp, 320
    sd t0, 496(sp)
    mv a0, sp
    li a1, OS_F_RAD_AUTH
    addi a2, sp, 480
    call l_form_emit
    li t0, CB_FL_BARE_CODE
    sh t0, (144 + OFF_CB_FLAGS)(sp)
    li a0, OS_RAD_CB_PATH
    call pm_sp
    sd a0, (144 + OFF_CB_PATH)(sp)
    addi t0, sp, 320
    sd t0, (144 + OFF_CB_STATE)(sp)
    sd zero, (144 + OFF_CB_PFX)(sp)
    addi t0, sp, 48
    sd t0, (144 + OFF_CB_CODE)(sp)
    sd zero, (144 + OFF_CB_CID)(sp)
    mv a0, s1
    ld a1, (0 + OFF_BUF_DATA)(sp)
    addi a2, sp, 144
    mv a3, s2
    li a4, 900
    call l_cb_show_and_wait
    mv s6, a0
    bnez s6, Llrb_fin
    mv a0, sp
    li a1, 2
    li a2, 0
    li a3, OS_RAD_TOK_P
    call l_base_url_mode
    ld t0, (24 + OFF_BUF_DATA)(sp)
    ld t1, (48 + OFF_BUF_DATA)(sp)
    sd t0, 480(sp)
    sd t1, 488(sp)
    addi t0, sp, 224
    sd t0, 496(sp)
    addi a0, sp, 96
    li a1, OS_F_RAD_EXCH
    addi a2, sp, 480
    call l_form_emit
    addi a0, sp, 384
    li a1, 1
    call l_hdrs_form
    ld a0, (0 + OFF_BUF_DATA)(sp)
    addi a1, sp, 384
    ld a2, (96 + OFF_BUF_DATA)(sp)
    ld a3, (96 + OFF_BUF_LEN)(sp)
    mv a4, s2
    addi a5, sp, 120
    call l_http_do_2xx
    mv s6, a0
    bnez s6, Llrb_fin
    addi a0, sp, 120
    mv a1, s3
    mv a2, s1
    li a3, 0
    li a4, 60000
    li a5, 0
    li a6, 2
    call l_parse_std_token
    mv s6, a0
    j Llrb_fin
Llrb_bad_uri:
    mv a0, s1
    li a1, OS_ST_BAD_URI
    call l_ui_status
    j Llrb_err
Llrb_err_a:
    addi a0, sp, 416
    call pm_arena_zero_destroy
Llrb_err:
    li s6, -1
Llrb_fin:
    addi a0, sp, 224
    li a1, 144
    call pm_zero
    mv a0, sp
    li a1, 6
    call pm_buf_zero_free_n
    mv a0, s6
    tail pm_ep_28

.globl pm_oauth_login
.p2align 2
pm_oauth_login:
    mv t0, ra
    call pm_pro_24m
    beqz s1, Loal_err
    beqz s4, Loal_err
    mv a0, s4
    call pm_auth_zero_cred
    call pm_str_ensure
    mv a0, s3
    call l_is_aborted
    beqz a0, Loal_disp
    mv a0, s2
    li a1, OS_ST_CANCEL
    call l_ui_status
    li a0, -2
    tail pm_ep_24
Loal_disp:
    mv a0, s1
    li a1, OS_PID_TBL
    call pm_cstr_table_match
    bltz a0, Loal_unsup
    mv s5, a0
    mv a0, s2
    mv a1, s3
    mv a2, s4
    beqz s5, Loal_codex
    li t0, 1
    beq s5, t0, Loal_cdev
    li t0, 4
    bltu s5, t0, Loal_cgpt
    li t0, 7
    bltu s5, t0, Loal_sdev
    beq s5, t0, Loal_or
    li t0, 8
    beq s5, t0, Loal_rad
    li a3, 3
    call l_login_std_device
    tail pm_ep_24
Loal_sdev:
    addi a3, s5, -4
    call l_login_std_device
    tail pm_ep_24
Loal_codex:
    call l_login_codex_browser
    tail pm_ep_24
Loal_cdev:
    call l_login_codex_device
    tail pm_ep_24
Loal_cgpt:
    call l_login_chatgpt
    tail pm_ep_24
Loal_or:
    call l_login_openrouter
    tail pm_ep_24
Loal_rad:
    call l_login_radius_browser
    tail pm_ep_24
Loal_unsup:
    mv a0, s2
    li a1, OS_ST_UNSUP
    call l_ui_status
Loal_err:
    tail pm_ep_24_m1

.globl pm_oauth_refresh
.p2align 2
pm_oauth_refresh:
    li a2, 0
    tail pm_oauth_refresh_sig

.globl pm_oauth_refresh_sig
.p2align 2
pm_oauth_refresh_sig:
    mv t0, ra
    call pm_pro_24m
    beqz s1, Loar_err
    beqz s2, Loar_err
    call pm_str_ensure
    mv a0, s3
    call l_is_aborted
    beqz a0, Loar_dl
    li a0, -2
    tail pm_ep_24
Loar_dl:
    li a0, OS_TENV_TIMEOUT
    li a1, 15000
    call l_tov_u64
    mv s4, a0
    call pm_now_ms
    add s4, a0, s4
    mv a0, s1
    li a1, OS_PID_TBL
    call pm_cstr_table_match
    bltz a0, Loar_err
    mv s5, a0
    mv a0, s2
    mv a1, s3
    mv a2, s4
    li t0, 2
    bltu s5, t0, Loar_codex
    li t0, 4
    bltu s5, t0, Loar_cgpt
    li t0, 6
    bltu s5, t0, Loar_xk
    beq s5, t0, Loar_meta
    li t0, 7
    beq s5, t0, Loar_or
    li a3, 4
    call l_refresh_std
    tail pm_ep_24
Loar_codex:
    li a3, 0
    call l_refresh_std
    tail pm_ep_24
Loar_cgpt:
    li a3, 1
    call l_refresh_std
    tail pm_ep_24
Loar_xk:
    addi a3, s5, -2
    call l_refresh_std
    tail pm_ep_24
Loar_meta:
    call l_refresh_meta
    tail pm_ep_24
Loar_or:
    tail pm_ep_24_0
Loar_err:
    tail pm_ep_24_m1

.section .note.GNU-stack,"",@progbits

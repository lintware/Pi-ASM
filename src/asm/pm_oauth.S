.include "pm_asm_abi.inc"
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
.equ SYS_SO_NOSIGPIPE, 4130
.equ SYS_SHUT_WR, 1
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

.section __TEXT,__const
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

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.globl _pm_oauth_test_override
.weak_definition _pm_oauth_test_override
.p2align 2
_pm_oauth_test_override:
    mov x0, #0
    ret

.p2align 2
l_tov:
    mov x9, x30
    bl _pm_pro_20
    bl _pm_sp
    bl _pm_oauth_test_override
    cbz x0, Ltov_0
    ldrb w9, [x0]
    cbnz w9, Ltov_ret
Ltov_0:
    mov x0, #0
Ltov_ret:
    b _pm_ep_20

.p2align 2
l_tov_u64:
    mov x9, x30
    bl _pm_pro_20m
    mov w0, w19
    bl l_tov
    cbz x0, Ltovu_def
    mov x1, #0
    mov w2, #10
    bl _strtoull
    cbnz x0, Ltovu_ret
Ltovu_def:
    mov x0, x20
Ltovu_ret:
    b _pm_ep_20

.p2align 2
l_ui_status:
    cbz x0, Luis_ret
    ldr x9, [x0, #OFF_OUI_STATUS]
    cbz x9, Luis_ret
    mov x2, x9
    mov x9, x30
    bl _pm_pro_22m
    mov w0, w20
    bl _pm_sp
    ldr x1, [x19, #OFF_OUI_CTX]
    blr x21
    b _pm_ep_22
Luis_ret:
    ret

.p2align 2
l_ui_show:
    cbz x0, Luish_ret
    ldr x9, [x0, #OFF_OUI_SHOW]
    cbz x9, Luish_ret
    mov x3, x9
    mov x9, x30
    bl _pm_pro_22m
    mov x0, x20
    mov x1, x21
    ldr x2, [x19, #OFF_OUI_CTX]
    blr x22
    b _pm_ep_22
Luish_ret:
    ret

.p2align 2
l_is_aborted:
    cbz x0, Liab_0
    ldarb w0, [x0]
    cmp w0, #0
    cset w0, ne
    ret
Liab_0:
    mov w0, #0
    ret

.p2align 2
l_sec_buf_init_n:
    mov x2, #SEC_BUF_INIT_CAP
    b _pm_buf_init_n

.p2align 2
l_jgs_ne:
    mov x9, x30
    bl _pm_pro_20m
    mov x20, x2
    bl _pm_jgs
    cbz w0, Ljne_0
    ldr x9, [x20, #8]
    cmp x9, #0
    cset w0, ne
    b _pm_ep_20
Ljne_0:
    mov w0, #0
    b _pm_ep_20

.p2align 2
l_cred_copy_strict:
    cmp x3, x1
    b.hs Lccs_err
    mov x9, x30
    bl _pm_pro_22m
    cbz x22, Lccs_nul
    mov x0, x19
    mov x1, x21
    mov x2, x22
    bl _memcpy
Lccs_nul:
    strb wzr, [x19, x22]
    mov w0, #0
    b _pm_ep_22
Lccs_err:
    mov w0, #-1
    ret

.p2align 2
l_base_url:
    mov x9, x30
    bl _pm_pro_22m
    mov w0, w21
    bl l_tov
    cbnz x0, Lbu_app
    mov w0, w20
    bl _pm_sp
Lbu_app:
    mov x1, x0
    mov x0, x19
    bl _pm_buf_append_cstr
    mov x0, x19
    bl _pm_buf_strip_slash
    b _pm_ep_22

.p2align 2
l_kimi_base_url:
    mov x9, x30
    bl _pm_pro_20m
    mov w0, #OS_TENV_BASE
    bl l_tov
    cbnz x0, Lkbu_app
    mov w0, #OS_ENV_KIMI_1
    bl _pm_senv
    cbz x0, Lkbu_e2
    ldrb w9, [x0]
    cbnz w9, Lkbu_app
Lkbu_e2:
    mov w0, #OS_ENV_KIMI_2
    bl _pm_senv
    cbz x0, Lkbu_def
    ldrb w9, [x0]
    cbnz w9, Lkbu_app
Lkbu_def:
    mov w0, #OS_KIMI_BASE
    bl _pm_sp
Lkbu_app:
    mov x1, x0
    mov x0, x19
    bl _pm_buf_append_cstr
    mov x0, x19
    bl _pm_buf_strip_slash
    b _pm_ep_20

.p2align 2
l_radius_base_url:
    mov x9, x30
    bl _pm_pro_20m
    mov w0, #OS_TENV_BASE
    bl l_tov
    cbnz x0, Lrbu_app
    mov w0, #OS_RAD_BASE
    bl _pm_sp
Lrbu_app:
    mov x1, x0
    mov x0, x19
    bl _pm_buf_append_cstr
    ldp x9, x10, [x19, #OFF_BUF_DATA]
    mov x11, #0
Lrbu_sch:
    add x12, x11, #2
    cmp x12, x10
    b.hs Lrbu_fin
    ldrb w13, [x9, x11]
    cmp w13, #0x3a
    b.ne Lrbu_sch_nx
    add x12, x11, #1
    ldrb w13, [x9, x12]
    cmp w13, #0x2f
    b.ne Lrbu_sch_nx
    add x12, x11, #2
    ldrb w13, [x9, x12]
    cmp w13, #0x2f
    b.ne Lrbu_sch_nx
    add x11, x11, #3
Lrbu_host:
    cmp x11, x10
    b.hs Lrbu_fin
    ldrb w13, [x9, x11]
    cmp w13, #0x2f
    b.eq Lrbu_cut
    cmp w13, #0x3f
    b.eq Lrbu_cut
    cmp w13, #0x23
    b.eq Lrbu_cut
    add x11, x11, #1
    b Lrbu_host
Lrbu_sch_nx:
    add x11, x11, #1
    b Lrbu_sch
Lrbu_cut:
    strb wzr, [x9, x11]
    str x11, [x19, #OFF_BUF_LEN]
Lrbu_fin:
    mov x0, x19
    bl _pm_buf_strip_slash
    b _pm_ep_20

.p2align 2
l_base_url_mode:
    mov x9, x30
    bl _pm_pro_24m
    mov x0, x19
    bl _pm_buf_clear
    mov x0, x19
    cbz w20, Lbum_std
    cmp w20, #1
    b.eq Lbum_kimi
    bl l_radius_base_url
    b Lbum_p
Lbum_kimi:
    bl l_kimi_base_url
    b Lbum_p
Lbum_std:
    mov w1, w21
    mov w2, #OS_TENV_BASE
    bl l_base_url
Lbum_p:
    mov w1, w22
    bl _pm_bcs19
    b _pm_ep_24

.p2align 2
l_hdrs_form:
    mov x9, x30
    bl _pm_pro_20m
    cbz w20, Lhf_ct
    mov w0, #OS_HDR_ACCEPT
    bl _pm_sp
    str x0, [x19], #8
Lhf_ct:
    mov w0, #OS_HDR_FORM
    bl _pm_sp
    str x0, [x19], #8
    str xzr, [x19]
    b _pm_ep_20

.p2align 2
l_b64url_encode:
    mov x9, x30
    bl _pm_pro_24m
    mov w0, #OS_B64URL
    bl _pm_sp
    mov x22, x0
    mov x23, #0
    mov x24, #0
Lb64e_l:
    sub x9, x20, x23
    cmp x9, #3
    b.lo Lb64e_rem
    ldrb w10, [x19, x23]
    add x11, x23, #1
    ldrb w11, [x19, x11]
    add x12, x23, #2
    ldrb w12, [x19, x12]
    orr w13, w12, w11, lsl #8
    orr w13, w13, w10, lsl #16
    ubfx w14, w13, #18, #6
    ldrb w14, [x22, w14, uxtw]
    strb w14, [x21, x24]
    add x24, x24, #1
    ubfx w14, w13, #12, #6
    ldrb w14, [x22, w14, uxtw]
    strb w14, [x21, x24]
    add x24, x24, #1
    ubfx w14, w13, #6, #6
    ldrb w14, [x22, w14, uxtw]
    strb w14, [x21, x24]
    add x24, x24, #1
    and w14, w13, #63
    ldrb w14, [x22, w14, uxtw]
    strb w14, [x21, x24]
    add x24, x24, #1
    add x23, x23, #3
    b Lb64e_l
Lb64e_rem:
    cbz x9, Lb64e_done
    ldrb w10, [x19, x23]
    lsr w14, w10, #2
    ldrb w14, [x22, w14, uxtw]
    strb w14, [x21, x24]
    add x24, x24, #1
    cmp x9, #1
    b.ne Lb64e_r2
    and w14, w10, #3
    lsl w14, w14, #4
    ldrb w14, [x22, w14, uxtw]
    strb w14, [x21, x24]
    add x24, x24, #1
    b Lb64e_done
Lb64e_r2:
    add x11, x23, #1
    ldrb w11, [x19, x11]
    and w14, w10, #3
    lsl w14, w14, #4
    orr w14, w14, w11, lsr #4
    ldrb w14, [x22, w14, uxtw]
    strb w14, [x21, x24]
    add x24, x24, #1
    and w14, w11, #15
    lsl w14, w14, #2
    ldrb w14, [x22, w14, uxtw]
    strb w14, [x21, x24]
    add x24, x24, #1
Lb64e_done:
    strb wzr, [x21, x24]
    mov x0, x24
    b _pm_ep_24

.p2align 2
l_b64url_decode:
    mov x9, x30
    bl _pm_pro_26m
    mov x22, #0
    mov w23, #0
    mov w24, #0
Lb64d_l:
    cmp x22, x20
    b.hs Lb64d_ok
    ldrb w0, [x19, x22]
    add x22, x22, #1
    cmp w0, #0x3d
    b.eq Lb64d_ok
    bl _pm_b64_val
    tbnz w0, #31, Lb64d_err
    lsl w23, w23, #6
    orr w23, w23, w0
    add w24, w24, #6
    cmp w24, #8
    b.lt Lb64d_l
    sub w24, w24, #8
    lsr w1, w23, w24
    and w1, w1, #0xff
    mov x0, x21
    bl _pm_buf_append_char
    b Lb64d_l
Lb64d_ok:
    mov w0, #0
    b _pm_ep_26
Lb64d_err:
    mov w0, #-1
    b _pm_ep_26

.p2align 2
l_hex_encode:
    mov x9, x30
    bl _pm_pro_22m
    mov w0, #OS_HEX_LO
    bl _pm_sp
    mov x9, x0
    mov x10, #0
    mov x11, #0
Lhe_l:
    cmp x10, x20
    b.hs Lhe_done
    ldrb w12, [x19, x10]
    lsr w13, w12, #4
    ldrb w13, [x9, w13, uxtw]
    strb w13, [x21, x11]
    add x11, x11, #1
    and w13, w12, #15
    ldrb w13, [x9, w13, uxtw]
    strb w13, [x21, x11]
    add x11, x11, #1
    add x10, x10, #1
    b Lhe_l
Lhe_done:
    strb wzr, [x21, x11]
    mov x0, x11
    b _pm_ep_22

.p2align 2
l_gen_uuid_v4:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #32
    mov x0, sp
    mov x1, #16
    bl _arc4random_buf
    ldrb w9, [sp, #6]
    and w9, w9, #0x0f
    orr w9, w9, #0x40
    strb w9, [sp, #6]
    ldrb w9, [sp, #8]
    and w9, w9, #0x3f
    orr w9, w9, #0x80
    strb w9, [sp, #8]
    mov w0, #OS_HEX_LO
    bl _pm_sp
    mov x20, x0
    mov x21, #0
    mov x22, #0
Luuid_l:
    cmp x21, #16
    b.hs Luuid_done
    cmp x21, #4
    b.eq Luuid_dash
    cmp x21, #6
    b.eq Luuid_dash
    cmp x21, #8
    b.eq Luuid_dash
    cmp x21, #10
    b.ne Luuid_byte
Luuid_dash:
    mov w9, #0x2d
    strb w9, [x19, x22]
    add x22, x22, #1
Luuid_byte:
    ldrb w9, [sp, x21]
    lsr w10, w9, #4
    ldrb w10, [x20, w10, uxtw]
    strb w10, [x19, x22]
    add x22, x22, #1
    and w10, w9, #15
    ldrb w10, [x20, w10, uxtw]
    strb w10, [x19, x22]
    add x22, x22, #1
    add x21, x21, #1
    b Luuid_l
Luuid_done:
    strb wzr, [x19, x22]
    mov x0, sp
    mov x1, #16
    bl _pm_zero
    b _pm_ep_22

.p2align 2
l_pkce_gen:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #64
    mov x0, sp
    mov x1, #32
    bl _arc4random_buf
    mov x0, sp
    mov x1, #32
    mov x2, x19
    bl l_b64url_encode
    mov x21, x0
    mov x0, x19
    mov w1, w21
    add x2, sp, #32
    bl _CC_SHA256
    add x0, sp, #32
    mov x1, #32
    mov x2, x20
    bl l_b64url_encode
    mov x0, sp
    mov x1, #64
    bl _pm_zero
    b _pm_ep_22

.p2align 2
l_form_add:
    mov x9, x30
    bl _pm_pro_24m
    ldr w9, [x20]
    mov w10, #1
    str w10, [x20]
    cbz w9, Lfa_k
    mov w1, #0x26
    bl _pm_bch19
Lfa_k:
    mov w1, w21
    bl _pm_bcs19
    mov w1, #0x3d
    bl _pm_bch19
    mov x0, x22
    bl _strlen
    mov x2, x0
    mov x0, x19
    mov x1, x22
    bl _pm_cl_urlencode
    b _pm_ep_24

.p2align 2
l_form_add_id:
    mov x9, x30
    bl _pm_pro_24m
    mov w0, w22
    bl _pm_sp
    mov x3, x0
    mov x0, x19
    mov x1, x20
    mov w2, w21
    bl l_form_add
    b _pm_ep_24

.p2align 2
l_hex_nibble:
    sub w1, w0, #0x30
    cmp w1, #10
    b.lo Lhn_r
    orr w1, w0, #0x20
    sub w1, w1, #0x61
    cmp w1, #6
    b.hs Lhn_no
    add w1, w1, #10
Lhn_r:
    mov w0, w1
    ret
Lhn_no:
    mov w0, #-1
    ret

.p2align 2
l_url_decode:
    mov x9, x30
    bl _pm_pro_26m
    mov x22, #0
Lud_l:
    cmp x22, x20
    b.hs Lud_done
    ldrb w23, [x19, x22]
    cmp w23, #0x2b
    b.ne Lud_pct
    mov w1, #0x20
    mov x0, x21
    bl _pm_buf_append_char
    add x22, x22, #1
    b Lud_l
Lud_pct:
    cmp w23, #0x25
    b.ne Lud_lit
    add x9, x22, #2
    cmp x9, x20
    b.hs Lud_lit
    add x9, x22, #1
    ldrb w0, [x19, x9]
    bl l_hex_nibble
    tbnz w0, #31, Lud_lit
    mov w24, w0
    add x9, x22, #2
    ldrb w0, [x19, x9]
    bl l_hex_nibble
    tbnz w0, #31, Lud_lit
    orr w1, w0, w24, lsl #4
    mov x0, x21
    bl _pm_buf_append_char
    add x22, x22, #3
    b Lud_l
Lud_lit:
    mov x0, x21
    mov w1, w23
    bl _pm_buf_append_char
    add x22, x22, #1
    b Lud_l
Lud_done:
    b _pm_ep_26

.p2align 2
l_query_get:
    mov x9, x30
    bl _pm_pro_28m
    mov x0, x22
    bl _pm_buf_clear
    mov w0, w21
    bl _pm_sp
    mov x23, x0
    bl _strlen
    mov x24, x0
    mov x25, #0
Lqg_l:
    cmp x25, x20
    b.hs Lqg_no
    mov x26, x25
Lqg_amp:
    cmp x26, x20
    b.hs Lqg_seg
    ldrb w9, [x19, x26]
    cmp w9, #0x26
    b.eq Lqg_seg
    add x26, x26, #1
    b Lqg_amp
Lqg_seg:
    mov x27, x25
Lqg_eq:
    cmp x27, x26
    b.hs Lqg_nx
    ldrb w9, [x19, x27]
    cmp w9, #0x3d
    b.eq Lqg_chk
    add x27, x27, #1
    b Lqg_eq
Lqg_chk:
    sub x9, x27, x25
    cmp x9, x24
    b.ne Lqg_nx
    add x0, x19, x25
    mov x1, x23
    mov x2, x24
    bl _memcmp
    cbnz w0, Lqg_nx
    add x0, x19, x27
    add x0, x0, #1
    sub x1, x26, x27
    sub x1, x1, #1
    mov x2, x22
    bl l_url_decode
    mov w0, #1
    b _pm_ep_28
Lqg_nx:
    add x25, x26, #1
    b Lqg_l
Lqg_no:
    mov w0, #0
    b _pm_ep_28

.p2align 2
l_scope_has_token:
    mov x9, x30
    bl _pm_pro_26m
    mov w0, w21
    bl _pm_sp
    mov x22, x0
    bl _strlen
    mov x23, x0
    mov x24, #0
Lsht_skip:
    cmp x24, x20
    b.hs Lsht_no
    ldrb w9, [x19, x24]
    cmp w9, #0x20
    b.hi Lsht_tok
    add x24, x24, #1
    b Lsht_skip
Lsht_tok:
    mov x25, x24
Lsht_end:
    cmp x25, x20
    b.hs Lsht_cmp
    ldrb w9, [x19, x25]
    cmp w9, #0x20
    b.ls Lsht_cmp
    add x25, x25, #1
    b Lsht_end
Lsht_cmp:
    sub x9, x25, x24
    cmp x9, x23
    b.ne Lsht_nx
    add x0, x19, x24
    mov x1, x22
    mov x2, x23
    bl _memcmp
    cbz w0, Lsht_yes
Lsht_nx:
    mov x24, x25
    b Lsht_skip
Lsht_yes:
    mov w0, #1
    b _pm_ep_26
Lsht_no:
    mov w0, #0
    b _pm_ep_26

.p2align 2
l_has_ctrl_chars:
    mov x2, #0
Lhcc_l:
    cmp x2, x1
    b.hs Lhcc_no
    ldrb w3, [x0, x2]
    cmp w3, #0x20
    b.lo Lhcc_yes
    cmp w3, #0x7f
    b.eq Lhcc_yes
    add x2, x2, #1
    b Lhcc_l
Lhcc_yes:
    mov w0, #1
    ret
Lhcc_no:
    mov w0, #0
    ret

.p2align 2
l_is_uuid:
    cmp x1, #36
    b.ne Liu_no
    mov x2, #0
Liu_l:
    cmp x2, #36
    b.hs Liu_yes
    ldrb w3, [x0, x2]
    cmp x2, #8
    b.eq Liu_dash
    cmp x2, #13
    b.eq Liu_dash
    cmp x2, #18
    b.eq Liu_dash
    cmp x2, #23
    b.eq Liu_dash
    sub w4, w3, #0x30
    cmp w4, #10
    b.lo Liu_nx
    orr w4, w3, #0x20
    sub w4, w4, #0x61
    cmp w4, #6
    b.lo Liu_nx
    b Liu_no
Liu_dash:
    cmp w3, #0x2d
    b.ne Liu_no
Liu_nx:
    add x2, x2, #1
    b Liu_l
Liu_yes:
    mov w0, #1
    ret
Liu_no:
    mov w0, #0
    ret

.p2align 2
l_get_or_create_device_id:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #4096
    sub sp, sp, #512
    add x0, sp, #128
    mov w1, #1024
    bl _pm_auth_agent_dir
    cbz w0, Lgcd_fb
    mov x20, x0
    mov w0, #OS_SET_FILE
    bl _pm_sp
    mov x21, x0
    bl _strlen
    add x9, x20, x0
    cmp x9, #1024
    b.hs Lgcd_fb
    add x10, sp, #128
    add x2, x0, #1
    add x0, x10, x20
    mov x1, x21
    bl _memcpy
    add x0, sp, #128
    add x1, sp, #1152
    mov w2, #1056
    mov w3, #15000
    bl _pm_auth_lock
    cbnz w0, Lgcd_fb
    mov x21, #0
    mov x22, #0
    add x0, sp, #128
    mov w1, #(SYS_O_RDONLY | SYS_O_CLOEXEC)
    sub sp, sp, #16
    str xzr, [sp]
    bl _open
    add sp, sp, #16
    cmp w0, #0
    b.ge Lgcd_rd_open
    bl ___error
    ldr w9, [x0]
    cmp w9, #SYS_ENOENT
    b.eq Lgcd_gen
    b Lgcd_gen_only
Lgcd_rd_open:
    mov w24, w0
    add x1, sp, #2208
    bl _fstat
    cbnz w0, Lgcd_cl_ro
    ldr x25, [sp, #(2208 + OFF_STAT_SIZE)]
    cbnz x25, Lgcd_sz_nz
    mov w0, w24
    bl _close
    b Lgcd_gen
Lgcd_sz_nz:
    cmp x25, #0
    b.lt Lgcd_cl_ro
    movz x9, #0x10, lsl #16
    cmp x25, x9
    b.hi Lgcd_cl_ro
    add x0, x25, #1
    bl _malloc
    cbz x0, Lgcd_cl_ro
    mov x21, x0
    mov x22, #0
Lgcd_rdl:
    cmp x22, x25
    b.hs Lgcd_rdeof
    mov w0, w24
    add x1, x21, x22
    sub x2, x25, x22
    bl _read
    cmp x0, #0
    b.gt Lgcd_rdadv
    b.eq Lgcd_rdeof
    bl ___error
    ldr w9, [x0]
    cmp w9, #SYS_EINTR
    b.eq Lgcd_rdl
    mov w0, w24
    bl _close
    mov x0, x21
    bl _free
    b Lgcd_gen_only
Lgcd_rdadv:
    add x22, x22, x0
    b Lgcd_rdl
Lgcd_rdeof:
    strb wzr, [x21, x22]
    mov w0, w24
    bl _close
    add x0, sp, #0
    lsl x1, x22, #4
    movz x9, #1, lsl #16
    add x1, x1, x9
    bl _pm_arena_init
    cbnz w0, Lgcd_free_f
    add x0, sp, #0
    mov x1, x21
    mov x2, x22
    mov x3, #0
    bl _pm_json_parse
    mov x24, x0
    cbz x24, Lgcd_free_a
    ldr w9, [x24, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lgcd_free_a
    mov x0, x24
    mov w1, #OS_K_DEVID
    add x2, sp, #32
    bl _pm_jgs
    cbz w0, Lgcd_gen_with_root
    ldp x0, x1, [sp, #32]
    bl l_is_uuid
    cbz w0, Lgcd_gen_with_root
    mov x0, x19
    ldp x1, x2, [sp, #32]
    bl _memcpy
    strb wzr, [x19, #36]
    b Lgcd_noa
Lgcd_cl_ro:
    mov w0, w24
    bl _close
    b Lgcd_gen_only
Lgcd_free_a:
    add x0, sp, #0
    bl _pm_arena_destroy
Lgcd_free_f:
    cbz x21, Lgcd_gen_only
    mov x0, x21
    bl _free
Lgcd_gen_only:
    mov x0, x19
    bl l_gen_uuid_v4
    b Lgcd_unl
Lgcd_gen:
    mov x24, #0
Lgcd_gen_with_root:
    mov x0, x19
    bl l_gen_uuid_v4
    add x0, sp, #48
    mov x1, #512
    bl _pm_buf_init
    add x0, sp, #48
    mov w1, #OS_J_OPEN
    bl _pm_bcs
    mov w25, #0
    cbz x24, Lgcd_emit_id
    ldp x26, x27, [x24, #OFF_JVAL_OBJ_ENTRIES]
    mov x28, #0
Lgcd_el:
    cmp x28, x27
    b.hs Lgcd_emit_id
    add x9, x28, x28, lsl #1
    add x9, x26, x9, lsl #3
    str x9, [sp, #80]
    ldp x0, x1, [x9, #OFF_JKV_KEY]
    mov w2, #OS_K_DEVID
    bl _pm_seq
    cbnz w0, Lgcd_enx
    cbz w25, Lgcd_ek0
    add x0, sp, #48
    mov w1, #OS_J_SEP
    bl _pm_bcs
Lgcd_ek0:
    ldr x9, [sp, #80]
    add x0, sp, #48
    mov w1, #OS_J_IND2
    ldp x2, x3, [x9, #OFF_JKV_KEY]
    bl _pm_bkvn
    add x0, sp, #48
    mov w1, #OS_J_COL
    bl _pm_bcs
    ldr x9, [sp, #80]
    ldr x0, [x9, #OFF_JKV_VAL]
    add x1, sp, #48
    bl _pm_json_stringify
    add w25, w25, #1
Lgcd_enx:
    add x28, x28, #1
    b Lgcd_el
Lgcd_emit_id:
    cbz w25, Lgcd_id0
    add x0, sp, #48
    mov w1, #OS_J_SEP
    bl _pm_bcs
Lgcd_id0:
    add x0, sp, #48
    mov w1, #OS_J_DEVID_K
    mov x2, x19
    mov x3, #36
    bl _pm_bkvn
    add x0, sp, #48
    mov w1, #OS_J_CLOSE
    bl _pm_bcs
    add x0, sp, #128
    add x1, sp, #2368
    bl _realpath
    cbnz x0, Lgcd_wtmp
    add x0, sp, #2368
    add x1, sp, #128
    mov w2, #1024
    bl _memcpy
Lgcd_wtmp:
    bl _getpid
    mov w26, w0
    bl _arc4random
    mov w27, w0
    add x9, sp, #2368
    sub sp, sp, #32
    stp x9, x26, [sp, #0]
    str x27, [sp, #16]
    add x0, sp, #(3392 + 32)
    mov w1, #1088
    mov w2, #OS_TMP_FMT
    bl _pm_snpr_id
    add sp, sp, #32
    cmp w0, #0
    b.le Lgcd_wclean
    cmp w0, #1088
    b.ge Lgcd_wclean
    add x0, sp, #3392
    movz w1, #(SYS_O_WRONLY | SYS_O_CREAT | SYS_O_EXCL)
    movk w1, #0x0100, lsl #16
    sub sp, sp, #16
    mov x9, #0x180
    str x9, [sp, #0]
    bl _open
    add sp, sp, #16
    mov w26, w0
    cmp w26, #0
    b.lt Lgcd_wclean
    mov w0, w26
    mov w1, #0x180
    bl _fchmod
    mov w0, w26
    ldp x1, x2, [sp, #(48 + OFF_BUF_DATA)]
    bl _pm_write_all
    mov w27, w0
    mov w0, w26
    bl _fsync
    mov w0, w26
    bl _close
    cbnz w27, Lgcd_unltmp
    add x0, sp, #3392
    add x1, sp, #2368
    bl _rename
    cbz w0, Lgcd_wclean
Lgcd_unltmp:
    add x0, sp, #3392
    bl _unlink
Lgcd_wclean:
    add x0, sp, #48
    bl _pm_buf_free
Lgcd_noa:
    cbz x24, Lgcd_nof
    add x0, sp, #0
    bl _pm_arena_destroy
Lgcd_nof:
    cbz x21, Lgcd_unl
    mov x0, x21
    bl _free
Lgcd_unl:
    add x0, sp, #1152
    bl _pm_auth_unlock
    b _pm_ep_28
Lgcd_fb:
    mov x0, x19
    bl l_gen_uuid_v4
    b _pm_ep_28

.p2align 2
l_url_is_trusted:
    mov x9, x30
    bl _pm_pro_22m
    cbz x19, Luit_no
    mov x0, x19
    bl _strlen
    mov x1, x0
    mov x0, x19
    bl l_has_ctrl_chars
    cbnz w0, Luit_no
    mov x0, x19
    mov w1, #OS_HTTPS_PFX
    bl _pm_sstarts
    cbnz w0, Luit_yes
    cbnz w20, Luit_test_http
    mov x0, x19
    mov w1, #OS_HTTP_PFX
    bl _pm_sstarts
    cbnz w0, Luit_yes
    b Luit_no
Luit_test_http:
    mov w0, #OS_TENV_BASE
    bl l_tov
    cbz x0, Luit_no
    mov x0, x19
    mov w1, #OS_HTTP_LOOP
    bl _pm_sstarts
    cbnz w0, Luit_yes
Luit_no:
    mov w0, #0
    b _pm_ep_22
Luit_yes:
    mov w0, #1
    b _pm_ep_22

.p2align 2
l_open_browser:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #80
    mov w0, #OS_TENV_NOBROWSER
    bl l_tov
    cbnz x0, Lob_ret
    mov x0, x19
    mov w1, #0
    bl l_url_is_trusted
    cbz w0, Lob_ret
    add x0, sp, #0
    bl _posix_spawn_file_actions_init
    mov w0, #OS_DEVNULL
    bl _pm_sp
    mov x20, x0
    add x0, sp, #0
    mov w1, #0
    mov x2, x20
    mov w3, #SYS_O_RDONLY
    mov w4, #0
    bl _posix_spawn_file_actions_addopen
    add x0, sp, #0
    mov w1, #1
    mov x2, x20
    mov w3, #SYS_O_WRONLY
    mov w4, #0
    bl _posix_spawn_file_actions_addopen
    add x0, sp, #0
    mov w1, #2
    mov x2, x20
    mov w3, #SYS_O_WRONLY
    mov w4, #0
    bl _posix_spawn_file_actions_addopen
    mov w0, #OS_OPEN_BIN
    bl _pm_sp
    mov x21, x0
    stp x21, x19, [sp, #16]
    str xzr, [sp, #32]
    adrp x9, _environ@GOTPAGE
    ldr x9, [x9, _environ@GOTPAGEOFF]
    ldr x5, [x9]
    add x0, sp, #48
    mov x1, x21
    add x2, sp, #0
    mov x3, #0
    add x4, sp, #16
    bl _posix_spawn
    mov w22, w0
    add x0, sp, #0
    bl _posix_spawn_file_actions_destroy
    cbnz w22, Lob_ret
    ldr w0, [sp, #48]
    add x1, sp, #52
    mov w2, #0
    bl _waitpid
Lob_ret:
    b _pm_ep_22

.p2align 2
l_abortable_sleep:
    mov x9, x30
    bl _pm_pro_22m
    bl _pm_now_ms
    add x21, x0, x19
Lasl_l:
    mov x0, x20
    bl l_is_aborted
    cbnz w0, Lasl_ab
    bl _pm_now_ms
    subs x9, x21, x0
    b.le Lasl_ok
    mov x10, #25
    cmp x9, x10
    csel x9, x10, x9, hi
    mov w10, #1000
    mul w0, w9, w10
    bl _usleep
    b Lasl_l
Lasl_ok:
    mov w0, #0
    b _pm_ep_22
Lasl_ab:
    mov w0, #-2
    b _pm_ep_22

.p2align 2
l_http_collect:
    mov x9, x30
    bl _pm_pro_26m
    ldr x22, [x21, #OFF_BUF_LEN]
    add x23, x22, x20
    movz x10, #4, lsl #16
    cmp x23, x10
    b.hi Lhc_err
    ldr x24, [x21, #OFF_BUF_CAP]
    add x9, x23, #1
    cmp x9, x24
    b.ls Lhc_copy
    lsl x25, x24, #1
    cmp x25, x9
    csel x25, x9, x25, lo
    mov x0, x25
    bl _malloc
    cbz x0, Lhc_err
    mov x26, x0
    ldr x1, [x21, #OFF_BUF_DATA]
    cbz x1, Lhc_swap
    cbz x22, Lhc_zero_old
    mov x2, x22
    bl _memcpy
Lhc_zero_old:
    ldr x0, [x21, #OFF_BUF_DATA]
    mov x1, x24
    bl _pm_zero_free
Lhc_swap:
    str x26, [x21, #OFF_BUF_DATA]
    str x25, [x21, #OFF_BUF_CAP]
Lhc_copy:
    ldr x9, [x21, #OFF_BUF_DATA]
    cbz x9, Lhc_err
    cbz x20, Lhc_nul
    add x0, x9, x22
    mov x1, x19
    mov x2, x20
    bl _memcpy
Lhc_nul:
    ldr x9, [x21, #OFF_BUF_DATA]
    strb wzr, [x9, x23]
    str x23, [x21, #OFF_BUF_LEN]
    mov w0, #0
    b _pm_ep_26
Lhc_err:
    mov w0, #1
    b _pm_ep_26

.p2align 2
l_http_to_watch:
    mov x9, x30
    bl _pm_pro_20m
Lhtw_l:
    add x9, x19, #4
    ldar w10, [x9]
    cbnz w10, Lhtw_done
    ldr x0, [x19, #8]
    bl l_is_aborted
    cbnz w0, Lhtw_trig
    bl _pm_now_ms
    ldr x9, [x19, #16]
    cmp x0, x9
    b.hs Lhtw_trig
    mov w0, #20000
    bl _usleep
    b Lhtw_l
Lhtw_trig:
    mov w10, #1
    stlrb w10, [x19]
Lhtw_done:
    mov x0, #0
    b _pm_ep_20

.p2align 2
l_http_do_to:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #352
    mov x23, x4
    mov x24, x5
    mov x25, x6
    mov x26, x7
    str xzr, [x25]
    mov x0, x24
    bl _pm_buf_clear
    mov x0, x23
    bl l_is_aborted
    cbnz w0, Lhdt_ab
    cbz x26, Lhdt_err
    str xzr, [sp, #288]
    str x23, [sp, #296]
    bl _pm_now_ms
    add x9, x0, x26
    str x9, [sp, #304]
    str xzr, [sp, #320]
    add x0, sp, #320
    mov x1, #0
    adrp x2, l_http_to_watch@PAGE
    add x2, x2, l_http_to_watch@PAGEOFF
    add x3, sp, #288
    bl _pthread_create
    mov w27, w0
    mov x0, x19
    mov x1, x20
    mov x2, x21
    mov x3, x22
    add x4, sp, #288
    adrp x5, l_http_collect@PAGE
    add x5, x5, l_http_collect@PAGEOFF
    mov x6, x24
    mov x7, x25
    add x9, sp, #32
    mov x10, #256
    stp x9, x10, [sp, #0]
    bl _pm_http_stream
    mov w28, w0
    add x9, sp, #292
    mov w10, #1
    stlr w10, [x9]
    cbnz w27, Lhdt_nojoin
    ldr x0, [sp, #320]
    mov x1, #0
    bl _pthread_join
Lhdt_nojoin:
    add x0, sp, #32
    mov x1, #256
    bl _pm_zero
    mov x0, x23
    bl l_is_aborted
    cbnz w0, Lhdt_ab
    cbnz w28, Lhdt_err
    add x9, sp, #288
    ldarb w10, [x9]
    cbnz w10, Lhdt_err
    mov w0, #0
    b _pm_ep_28
Lhdt_ab:
    mov w0, #-2
    b _pm_ep_28
Lhdt_err:
    mov w0, #-1
    b _pm_ep_28

.p2align 2
l_http_do:
    mov x9, x30
    bl _pm_pro_28m
    mov x23, x4
    mov x24, x5
    mov x25, x6
    mov w0, #OS_TENV_TIMEOUT
    mov w1, #30000
    bl l_tov_u64
    mov x7, x0
    mov x0, x19
    mov x1, x20
    mov x2, x21
    mov x3, x22
    mov x4, x23
    mov x5, x24
    mov x6, x25
    bl l_http_do_to
    b _pm_ep_28

.p2align 2
l_http_do_2xx:
    mov x9, x30
    bl _pm_pro_20
    sub sp, sp, #16
    mov x6, sp
    bl l_http_do
    cbnz w0, Lhd2_ret
    ldr x9, [sp]
    sub x9, x9, #200
    cmp x9, #100
    csetm w0, hs
Lhd2_ret:
    b _pm_ep_20

.p2align 2
l_json_parse_resp:
    mov x9, x30
    bl _pm_pro_22m
    ldr x9, [x20, #OFF_BUF_LEN]
    lsl x1, x9, #4
    movz x10, #1, lsl #16
    add x1, x1, x10
    mov x0, x19
    bl _pm_arena_init
    cbnz w0, Ljpr_null
    mov x0, x19
    ldp x1, x2, [x20, #OFF_BUF_DATA]
    mov x3, #0
    bl _pm_json_parse
    cbz x0, Ljpr_null
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Ljpr_null
    b _pm_ep_22
Ljpr_null:
    mov x0, #0
    b _pm_ep_22

.p2align 2
l_json_pos_num:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #16
    mov x0, x19
    mov w1, w20
    mov x2, sp
    bl _pm_jgn
    cbz w0, Ljpn_no
    ldr d0, [sp]
    fmov x9, d0
    ubfx x10, x9, #52, #11
    cmp x10, #0x7ff
    b.eq Ljpn_no
    fcmp d0, #0.0
    b.le Ljpn_no
    fcvtzs x9, d0
    str x9, [x21]
    mov w0, #1
    b _pm_ep_22
Ljpn_no:
    mov w0, #0
    b _pm_ep_22

.p2align 2
l_json_nonneg_num_or_str:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #32
    mov x0, x19
    mov w1, w20
    mov x2, sp
    bl _pm_jgn
    cbz w0, Ljnns_str
    ldr d0, [sp]
    fmov x9, d0
    ubfx x10, x9, #52, #11
    cmp x10, #0x7ff
    b.eq Ljnns_no
    fcmp d0, #0.0
    b.lt Ljnns_no
    fcvtzs x9, d0
    str x9, [x21]
    mov w0, #1
    b _pm_ep_22
Ljnns_str:
    mov x0, x19
    mov w1, w20
    mov x2, sp
    bl _pm_jgs
    cbz w0, Ljnns_no
    ldp x9, x10, [sp]
    cbz x10, Ljnns_no
    mov x11, #0
Ljnns_ws:
    cmp x11, x10
    b.hs Ljnns_no
    ldrb w12, [x9, x11]
    cmp w12, #0x20
    b.hi Ljnns_dig
    add x11, x11, #1
    b Ljnns_ws
Ljnns_dig:
    mov x13, #0
    mov w14, #0
Ljnns_dl:
    cmp x11, x10
    b.hs Ljnns_end
    ldrb w12, [x9, x11]
    cmp w12, #0x20
    b.ls Ljnns_trail
    sub w12, w12, #0x30
    cmp w12, #10
    b.hs Ljnns_no
    mov w15, #10
    madd x13, x13, x15, x12
    mov w14, #1
    add x11, x11, #1
    b Ljnns_dl
Ljnns_trail:
    cmp x11, x10
    b.hs Ljnns_end
    ldrb w12, [x9, x11]
    cmp w12, #0x20
    b.hi Ljnns_no
    add x11, x11, #1
    b Ljnns_trail
Ljnns_end:
    cbz w14, Ljnns_no
    str x13, [x21]
    mov w0, #1
    b _pm_ep_22
Ljnns_no:
    mov w0, #0
    b _pm_ep_22

.p2align 2
l_cb_host_port:
    mov x9, x30
    bl _pm_pro_22m
    mov w0, #OS_ENV_CB_HOST
    bl _pm_senv
    cbz x0, Lchp_defh
    ldrb w9, [x0]
    cbnz w9, Lchp_st
Lchp_defh:
    mov w0, #OS_LOOPBACK
    bl _pm_sp
Lchp_st:
    str x0, [x20]
    cbz x21, Lchp_done
    mov w0, #OS_TENV_PORT
    mov x1, x19
    bl l_tov_u64
    str w0, [x21]
Lchp_done:
    b _pm_ep_22

.p2align 2
l_build_redir_uri:
    mov x9, x30
    bl _pm_pro_24m
    mov w1, #OS_HTTP_PFX
    bl _pm_bcs19
    mov x0, x19
    mov x1, x20
    bl _pm_buf_append_cstr
    mov w1, #0x3a
    bl _pm_bch19
    mov x0, x19
    mov w1, w21
    bl _pm_buf_append_u64
    mov x0, x19
    mov x1, x22
    bl _pm_buf_append_cstr
    b _pm_ep_24

.p2align 2
l_cb_show_and_wait:
    mov x9, x30
    bl _pm_pro_24m
    mov x0, x19
    mov x1, x20
    mov x2, #0
    bl l_ui_show
    mov x0, x20
    bl l_open_browser
    mov x0, x19
    mov w1, #OS_ST_WAIT
    bl l_ui_status
    mov x0, x21
    bl l_cb_wait
    mov w22, w0
    ldr w0, [x21, #OFF_CB_FD]
    tbnz w0, #31, Lcsw_nocl
    bl _close
Lcsw_nocl:
    cbnz w22, Lcsw_ret
    mov x0, x19
    mov w1, #OS_ST_EXCH
    bl l_ui_status
Lcsw_ret:
    mov w0, w22
    b _pm_ep_24

.p2align 2
l_cb_start:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #48
    mov x23, x4
    mov w9, #-1
    str w9, [x21]
    strh wzr, [x22]
    cbz x23, Lcbs_sock
    str wzr, [x23]
Lcbs_sock:
    mov w0, #SYS_AF_INET
    mov w1, #SYS_SOCK_STREAM
    mov w2, #0
    bl _socket
    cmp w0, #0
    b.lt Lcbs_err
    mov w24, w0
    mov w1, #SYS_F_SETFD
    sub sp, sp, #16
    mov x9, #SYS_FD_CLOEXEC
    str x9, [sp, #0]
    bl _fcntl
    add sp, sp, #16
    mov w9, #1
    str w9, [sp, #0]
    mov w0, w24
    mov w1, #SYS_SOL_SOCKET
    mov w2, #SYS_SO_REUSEADDR
    add x3, sp, #0
    mov w4, #4
    bl _setsockopt
    mov w0, w24
    mov w1, #SYS_SOL_SOCKET
    mov w2, #SYS_SO_NOSIGPIPE
    add x3, sp, #0
    mov w4, #4
    bl _setsockopt
    add x0, sp, #16
    mov x1, #16
    bl _pm_zero
    mov w9, #0x0210
    strh w9, [sp, #16]
    rev16 w9, w20
    strh w9, [sp, #(16 + OFF_SIN_PORT)]
    mov w0, #SYS_AF_INET
    mov x1, x19
    add x2, sp, #(16 + OFF_SIN_ADDR)
    bl _inet_pton
    cmp w0, #1
    b.eq Lcbs_bind
    movz w9, #0x007f
    movk w9, #0x0100, lsl #16
    str w9, [sp, #(16 + OFF_SIN_ADDR)]
Lcbs_bind:
    mov w0, w24
    add x1, sp, #16
    mov w2, #SIZEOF_SOCKADDR_IN
    bl _bind
    cbnz w0, Lcbs_close_err
    mov w0, w24
    mov w1, #8
    bl _listen
    cbnz w0, Lcbs_close_err
    mov w9, #SIZEOF_SOCKADDR_IN
    str w9, [sp, #4]
    mov w0, w24
    add x1, sp, #16
    add x2, sp, #4
    bl _getsockname
    cbnz w0, Lcbs_close_err
    ldrh w9, [sp, #(16 + OFF_SIN_PORT)]
    rev16 w9, w9
    strh w9, [x22]
    mov w0, w24
    mov w1, #SYS_F_SETFL
    sub sp, sp, #16
    mov x9, #SYS_O_NONBLOCK
    str x9, [sp, #0]
    bl _fcntl
    add sp, sp, #16
    str w24, [x21]
    mov w0, #0
    b _pm_ep_26
Lcbs_close_err:
    bl ___error
    ldr w25, [x0]
    mov w0, w24
    bl _close
    b Lcbs_sterr
Lcbs_err:
    bl ___error
    ldr w25, [x0]
Lcbs_sterr:
    cbz x23, Lcbs_retm1
    str w25, [x23]
Lcbs_retm1:
    mov w0, #-1
    b _pm_ep_26

.p2align 2
l_send_http_cstr:
    mov x9, x30
    bl _pm_pro_20m
    mov w0, w20
    bl _pm_sp
    mov x20, x0
    bl _strlen
    mov x2, x0
    mov w0, w19
    mov x1, x20
    bl _pm_write_all
    b _pm_ep_20

.p2align 2
l_cb_drain_headers:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #528
    mov x22, #0
    mov w23, #0
    mov x24, #0
Lcdh_scan0:
    cmp x24, x21
    b.hs Lcdh_poll
    ldrb w9, [x20, x24]
    cmp w9, #0x0a
    b.ne Lcdh_s0_cr
    cmp w23, #1
    b.eq Lcdh_done
    mov w23, #1
    b Lcdh_s0_nx
Lcdh_s0_cr:
    cmp w9, #0x0d
    b.eq Lcdh_s0_nx
    mov w23, #0
Lcdh_s0_nx:
    add x24, x24, #1
    b Lcdh_scan0
Lcdh_poll:
    movz x9, #1, lsl #16
    cmp x22, x9
    b.hs Lcdh_done
    str w19, [sp, #0]
    mov w9, #SYS_POLLIN
    str w9, [sp, #4]
    add x0, sp, #0
    mov w1, #1
    mov w2, #100
    bl _poll
    cmp w0, #0
    b.le Lcdh_done
    mov w0, w19
    add x1, sp, #16
    mov x2, #512
    bl _read
    cmp x0, #0
    b.le Lcdh_done
    mov x25, x0
    add x22, x22, x25
    mov x24, #0
Lcdh_scan1:
    cmp x24, x25
    b.hs Lcdh_poll
    add x9, sp, #16
    ldrb w10, [x9, x24]
    cmp w10, #0x0a
    b.ne Lcdh_s1_cr
    cmp w23, #1
    b.eq Lcdh_done
    mov w23, #1
    b Lcdh_s1_nx
Lcdh_s1_cr:
    cmp w10, #0x0d
    b.eq Lcdh_s1_nx
    mov w23, #0
Lcdh_s1_nx:
    add x24, x24, #1
    b Lcdh_scan1
Lcdh_done:
    add x0, sp, #16
    mov x1, #512
    bl _pm_zero
    b _pm_ep_26

.p2align 2
l_cb_report_err_str:
    mov x9, x30
    bl _pm_pro_22m
    mov x0, x20
    mov x1, x21
    mov w2, #OS_ERR_DENIED
    bl _pm_seq
    cbnz w0, Lcre_den
    mov x0, x20
    mov x1, x21
    mov w2, #OS_ERR_ADENIED
    bl _pm_seq
    mov w1, #OS_ST_DENIED
    mov w2, #OS_ST_FAILED
    cmp w0, #0
    csel w1, w1, w2, ne
    b Lcre_send
Lcre_den:
    mov w1, #OS_ST_DENIED
Lcre_send:
    mov x0, x19
    bl l_ui_status
    b _pm_ep_22

.p2align 2
l_cb_handle_client:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #4096
    sub sp, sp, #128
    mov w0, w19
    mov w1, #SYS_F_SETFD
    sub sp, sp, #16
    mov x9, #SYS_FD_CLOEXEC
    str x9, [sp, #0]
    bl _fcntl
    mov w9, #1
    str w9, [sp, #0]
    mov w0, w19
    mov w1, #SYS_SOL_SOCKET
    mov w2, #SYS_SO_NOSIGPIPE
    add x3, sp, #0
    mov w4, #4
    bl _setsockopt
    add sp, sp, #16
    bl _pm_now_ms
    add x21, x0, #2000
    mov x22, #0
Lchc_rd:
    ldr x0, [x20, #OFF_CB_SIG]
    bl l_is_aborted
    cbnz w0, Lchc_keep
    bl _pm_now_ms
    subs x9, x21, x0
    b.le Lchc_keep
    mov x10, #50
    cmp x9, x10
    csel x9, x10, x9, hi
    str w19, [sp, #0]
    mov w10, #SYS_POLLIN
    str w10, [sp, #4]
    add x0, sp, #0
    mov w1, #1
    mov w2, w9
    bl _poll
    cmp w0, #0
    b.lt Lchc_keep
    b.eq Lchc_rd
    mov w0, w19
    add x1, sp, #128
    add x1, x1, x22
    mov x2, #4095
    sub x2, x2, x22
    bl _read
    cmp x0, #0
    b.le Lchc_got_eof
    add x22, x22, x0
    add x9, sp, #128
    strb wzr, [x9, x22]
    mov x23, #0
Lchc_fcr:
    cmp x23, x22
    b.hs Lchc_chk_full
    ldrb w10, [x9, x23]
    cmp w10, #0x0a
    b.eq Lchc_parse
    add x23, x23, #1
    b Lchc_fcr
Lchc_chk_full:
    cmp x22, #4090
    b.lo Lchc_rd
Lchc_got_eof:
    cbz x22, Lchc_keep
Lchc_parse:
    mov w0, w19
    add x1, sp, #128
    mov x2, x22
    bl l_cb_drain_headers
    add x24, sp, #128
    cmp x22, #6
    b.lo Lchc_404
    ldr w9, [x24]
    movz w10, #0x4547
    movk w10, #0x2054, lsl #16
    cmp w9, w10
    b.ne Lchc_404
    add x24, x24, #4
    mov x25, #0
Lchc_sp:
    add x9, x24, x25
    mov x10, sp
    sub x10, x9, x10
    sub x10, x10, #128
    cmp x10, x22
    b.hs Lchc_404
    ldrb w11, [x24, x25]
    cmp w11, #0x20
    b.eq Lchc_end_t
    cmp w11, #0x0d
    b.eq Lchc_end_t
    cmp w11, #0x0a
    b.eq Lchc_end_t
    add x25, x25, #1
    b Lchc_sp
Lchc_end_t:
    mov x26, #0
Lchc_fq:
    cmp x26, x25
    b.hs Lchc_noq
    ldrb w9, [x24, x26]
    cmp w9, #0x3f
    b.eq Lchc_hasq
    add x26, x26, #1
    b Lchc_fq
Lchc_hasq:
    add x27, x24, x26
    add x27, x27, #1
    sub x28, x25, x26
    sub x28, x28, #1
    b Lchc_chk_path
Lchc_noq:
    mov x26, x25
    mov x27, x24
    mov x28, #0
Lchc_chk_path:
    mov x0, x24
    mov x1, x26
    ldr x2, [x20, #OFF_CB_PATH]
    bl _pm_str_eq_c
    cbz w0, Lchc_404
    add x0, sp, #16
    mov x1, #128
    bl _pm_buf_init
    ldr x26, [x20, #OFF_CB_STATE]
    cbz x26, Lchc_chk_err
    mov x0, x27
    mov x1, x28
    mov w2, #OS_P_STATE
    add x3, sp, #16
    bl l_query_get
    cbz w0, Lchc_400_state
    ldp x0, x1, [sp, #(16 + OFF_BUF_DATA)]
    mov x2, x26
    bl _pm_str_eq_c
    cbz w0, Lchc_400_state
Lchc_chk_err:
    mov x0, x27
    mov x1, x28
    mov w2, #OS_P_ERROR
    add x3, sp, #16
    bl l_query_get
    cbz w0, Lchc_get_code
    ldr x9, [sp, #(16 + OFF_BUF_LEN)]
    cbz x9, Lchc_get_code
    ldr x0, [x20, #OFF_CB_UI]
    ldp x1, x2, [sp, #(16 + OFF_BUF_DATA)]
    bl l_cb_report_err_str
    mov w1, #OS_HTTP_400_BAD
    mov w26, #-1
    b Lchc_send_free
Lchc_get_code:
    mov x0, x27
    mov x1, x28
    mov w2, #OS_P_CODE
    ldr x3, [x20, #OFF_CB_CODE]
    bl l_query_get
    cbz w0, Lchc_400_bad
    ldr x9, [x20, #OFF_CB_CODE]
    ldr x9, [x9, #OFF_BUF_LEN]
    cbz x9, Lchc_400_bad
    ldrh w9, [x20, #OFF_CB_FLAGS]
    tst w9, #CB_FL_REQ_CID
    b.eq Lchc_200
    mov x0, x27
    mov x1, x28
    mov w2, #OS_P_CID
    ldr x3, [x20, #OFF_CB_CID]
    bl l_query_get
    cbz w0, Lchc_400_bad
    ldr x9, [x20, #OFF_CB_CID]
    ldr x9, [x9, #OFF_BUF_LEN]
    cbz x9, Lchc_400_bad
Lchc_200:
    mov w1, #OS_HTTP_200
    mov w26, #0
    b Lchc_send_free
Lchc_400_state:
    mov w1, #OS_HTTP_400_STATE
    mov w26, #1
    b Lchc_send_free
Lchc_400_bad:
    mov w1, #OS_HTTP_400_BAD
    mov w26, #1
Lchc_send_free:
    mov w0, w19
    bl l_send_http_cstr
    add x0, sp, #16
    bl _pm_buf_zero_free
    b Lchc_fin
Lchc_404:
    mov w0, w19
    mov w1, #OS_HTTP_404
    bl l_send_http_cstr
Lchc_keep:
    mov w26, #1
Lchc_fin:
    mov w0, w19
    mov w1, #SYS_SHUT_WR
    bl _shutdown
    str w19, [sp, #0]
    mov w9, #SYS_POLLIN
    str w9, [sp, #4]
    add x0, sp, #0
    mov w1, #1
    mov w2, #50
    bl _poll
    cmp w0, #0
    b.le Lchc_cl
    mov w0, w19
    add x1, sp, #128
    mov x2, #256
    bl _read
Lchc_cl:
    mov w0, w19
    bl _close
    add x0, sp, #128
    mov x1, #4096
    bl _pm_zero
    mov w0, w26
    b _pm_ep_28

.p2align 2
l_cb_parse_manual:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #48
Lpm_tr0:
    ldrb w9, [x19]
    cbz w9, Lpm_err
    cmp w9, #0x20
    b.hi Lpm_tr1
    add x19, x19, #1
    b Lpm_tr0
Lpm_tr1:
    mov x0, x19
    bl _strlen
    mov x21, x0
Lpm_tr2:
    cbz x21, Lpm_err
    sub x9, x21, #1
    ldrb w10, [x19, x9]
    cmp w10, #0x20
    b.hi Lpm_go
    mov x21, x9
    b Lpm_tr2
Lpm_go:
    add x0, sp, #0
    mov x1, #128
    bl _pm_buf_init
    mov x0, x19
    mov w1, #OS_HTTP_PFX
    bl _pm_sstarts
    cbnz w0, Lpm_url
    mov x0, x19
    mov w1, #OS_HTTPS_PFX
    bl _pm_sstarts
    cbnz w0, Lpm_url
    ldrh w22, [x20, #OFF_CB_FLAGS]
    tst w22, #CB_FL_STRICT_PFX
    b.ne Lpm_bad_url
    tst w22, #CB_FL_HASH_STATE
    b.eq Lpm_chk_ceq
    mov x23, #0
Lpm_fh:
    cmp x23, x21
    b.hs Lpm_chk_ceq
    ldrb w9, [x19, x23]
    cmp w9, #0x23
    b.eq Lpm_hash
    add x23, x23, #1
    b Lpm_fh
Lpm_hash:
    cbz x23, Lpm_err_buf
    ldr x24, [x20, #OFF_CB_STATE]
    cbz x24, Lpm_hash_cp
    add x25, x23, #1
    sub x26, x21, x25
    cbz x26, Lpm_hash_cp
    add x0, x19, x25
    mov x1, x26
    mov x2, x24
    bl _pm_str_eq_c
    cbz w0, Lpm_state_err
Lpm_hash_cp:
    ldr x0, [x20, #OFF_CB_CODE]
    mov x1, x19
    mov x2, x23
    bl _pm_buf_set
    b Lpm_ok
Lpm_chk_ceq:
    mov x0, x19
    mov x1, x21
    mov w2, #OS_P_CODE
    ldr x3, [x20, #OFF_CB_CODE]
    bl l_query_get
    cbz w0, Lpm_bare
    ldr x24, [x20, #OFF_CB_STATE]
    cbz x24, Lpm_chk_clen
    mov x0, x19
    mov x1, x21
    mov w2, #OS_P_STATE
    add x3, sp, #0
    bl l_query_get
    cbz w0, Lpm_chk_clen
    ldp x0, x1, [sp, #OFF_BUF_DATA]
    cbz x1, Lpm_chk_clen
    mov x2, x24
    bl _pm_str_eq_c
    cbz w0, Lpm_state_err
    b Lpm_chk_clen
Lpm_bare:
    tst w22, #CB_FL_BARE_CODE
    b.eq Lpm_err_buf
    ldr x0, [x20, #OFF_CB_CODE]
    mov x1, x19
    mov x2, x21
    bl _pm_buf_set
    b Lpm_ok
Lpm_url:
    ldrh w22, [x20, #OFF_CB_FLAGS]
    tst w22, #CB_FL_STRICT_PFX
    b.eq Lpm_url_q
    ldr x23, [x20, #OFF_CB_PFX]
    cbz x23, Lpm_url_q
    mov x0, x23
    bl _strlen
    mov x24, x0
    cmp x21, x24
    b.ls Lpm_bad_url
    mov x0, x19
    mov x1, x23
    mov x2, x24
    bl _memcmp
    cbnz w0, Lpm_bad_url
    ldrb w9, [x19, x24]
    cmp w9, #0x3f
    b.ne Lpm_bad_url
Lpm_url_q:
    mov x23, #0
Lpm_uq_f:
    cmp x23, x21
    b.hs Lpm_err_buf
    ldrb w9, [x19, x23]
    cmp w9, #0x3f
    b.eq Lpm_uq_found
    add x23, x23, #1
    b Lpm_uq_f
Lpm_uq_found:
    add x24, x19, x23
    add x24, x24, #1
    sub x25, x21, x23
    sub x25, x25, #1
    mov x26, #0
Lpm_uq_h:
    cmp x26, x25
    b.hs Lpm_uq_go
    ldrb w9, [x24, x26]
    cmp w9, #0x23
    b.eq Lpm_uq_tr
    add x26, x26, #1
    b Lpm_uq_h
Lpm_uq_tr:
    mov x25, x26
Lpm_uq_go:
    mov x0, x24
    mov x1, x25
    mov w2, #OS_P_ERROR
    add x3, sp, #0
    bl l_query_get
    cbz w0, Lpm_uq_st
    ldr x9, [sp, #OFF_BUF_LEN]
    cbz x9, Lpm_uq_st
    ldr x0, [x20, #OFF_CB_UI]
    ldp x1, x2, [sp, #OFF_BUF_DATA]
    bl l_cb_report_err_str
    b Lpm_err_buf
Lpm_uq_st:
    ldr x26, [x20, #OFF_CB_STATE]
    cbz x26, Lpm_uq_code
    mov x0, x24
    mov x1, x25
    mov w2, #OS_P_STATE
    add x3, sp, #0
    bl l_query_get
    cbnz w0, Lpm_uq_stcmp
    tst w22, #CB_FL_STRICT_PFX
    b.ne Lpm_state_err
    b Lpm_uq_code
Lpm_uq_stcmp:
    ldp x0, x1, [sp, #OFF_BUF_DATA]
    mov x2, x26
    bl _pm_str_eq_c
    cbz w0, Lpm_state_err
Lpm_uq_code:
    mov x0, x24
    mov x1, x25
    mov w2, #OS_P_CODE
    ldr x3, [x20, #OFF_CB_CODE]
    bl l_query_get
    cbz w0, Lpm_err_buf
    tst w22, #CB_FL_REQ_CID
    b.eq Lpm_chk_clen
    mov x0, x24
    mov x1, x25
    mov w2, #OS_P_CID
    ldr x3, [x20, #OFF_CB_CID]
    bl l_query_get
    cbz w0, Lpm_err_buf
    ldr x9, [x20, #OFF_CB_CID]
    ldr x9, [x9, #OFF_BUF_LEN]
    cbz x9, Lpm_err_buf
Lpm_chk_clen:
    ldr x9, [x20, #OFF_CB_CODE]
    ldr x9, [x9, #OFF_BUF_LEN]
    cbz x9, Lpm_err_buf
Lpm_ok:
    add x0, sp, #0
    bl _pm_buf_zero_free
    mov w0, #0
    b _pm_ep_28
Lpm_state_err:
    mov w1, #OS_ST_STATE_ERR
    b Lpm_ui_err
Lpm_bad_url:
    mov w1, #OS_ST_BAD_URL
Lpm_ui_err:
    ldr x0, [x20, #OFF_CB_UI]
    bl l_ui_status
Lpm_err_buf:
    add x0, sp, #0
    bl _pm_buf_zero_free
Lpm_err:
    mov w0, #-1
    b _pm_ep_28

.p2align 2
l_cb_wait:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #32
    mov x0, #1
    mov x1, #8192
    bl _calloc
    mov x25, x0
    cbz x25, Lcbw_err0
    mov w0, #OS_TENV_TIMEOUT
    ldr x1, [x19, #OFF_CB_TIMEOUT]
    bl l_tov_u64
    mov x20, x0
    bl _pm_now_ms
    add x21, x0, x20
Lcbw_l:
    ldr x0, [x19, #OFF_CB_SIG]
    bl l_is_aborted
    cbnz w0, Lcbw_cancel
    ldr x22, [x19, #OFF_CB_UI]
    cbz x22, Lcbw_poll
    ldr x23, [x22, #OFF_OUI_PASTED]
    cbz x23, Lcbw_poll
    strb wzr, [x25]
    mov x0, x25
    mov x1, #8192
    ldr x2, [x22, #OFF_OUI_CTX]
    blr x23
    cbz w0, Lcbw_poll
    mov x0, x25
    bl _strlen
    mov w9, #8191
    cmp x0, x9
    b.hs Lcbw_plong
    mov x0, x25
    mov x1, x19
    bl l_cb_parse_manual
    mov w24, w0
    b Lcbw_ret
Lcbw_plong:
    ldr x0, [x19, #OFF_CB_UI]
    mov w1, #OS_ST_PASTE_LONG
    bl l_ui_status
    b Lcbw_err
Lcbw_poll:
    ldr w24, [x19, #OFF_CB_FD]
    tbnz w24, #31, Lcbw_sleep
    str w24, [sp, #0]
    mov w9, #SYS_POLLIN
    str w9, [sp, #4]
    add x0, sp, #0
    mov w1, #1
    mov w2, #50
    bl _poll
    cmp w0, #0
    b.le Lcbw_time
    mov w0, w24
    mov x1, #0
    mov x2, #0
    bl _accept
    cmp w0, #0
    b.lt Lcbw_time
    mov x1, x19
    bl l_cb_handle_client
    cbz w0, Lcbw_ok
    tbnz w0, #31, Lcbw_err
    b Lcbw_time
Lcbw_sleep:
    mov w0, #50000
    bl _usleep
Lcbw_time:
    bl _pm_now_ms
    cmp x0, x21
    b.lo Lcbw_l
    ldr x0, [x19, #OFF_CB_UI]
    mov w1, #OS_ST_TIMEOUT
    bl l_ui_status
    b Lcbw_err
Lcbw_cancel:
    ldr x0, [x19, #OFF_CB_UI]
    mov w1, #OS_ST_CANCEL
    bl l_ui_status
    mov w24, #-2
    b Lcbw_ret
Lcbw_ok:
    mov w24, #0
    b Lcbw_ret
Lcbw_err:
    mov w24, #-1
Lcbw_ret:
    mov x0, x25
    mov x1, #8192
    bl _pm_zero_free
    mov w0, w24
    b _pm_ep_28
Lcbw_err0:
    mov w0, #-1
    b _pm_ep_28

.p2align 2
l_device_poll:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #16
    mov w0, #OS_TENV_POLLMIN
    mov x1, #1000
    bl l_tov_u64
    mov x20, x0
    mov w0, #OS_TENV_POLLMIN
    bl l_tov
    mov x21, #5000
    cmp x0, #0
    csel x21, x20, x21, ne
    ldr x9, [x19, #OFF_DP_INT_S]
    cmp x9, #0
    mov x10, #5
    csel x9, x9, x10, gt
    mov w10, #1000
    mul x22, x9, x10
    cmp x22, x20
    csel x22, x20, x22, lo
    mov w0, #OS_TENV_POLLMIN
    bl l_tov
    cbz x0, Ldp_dl
    cmp x22, x20
    csel x22, x20, x22, hi
Ldp_dl:
    ldr x9, [x19, #OFF_DP_EXP_S]
    cmp x9, #0
    mov w10, #900
    csel x9, x9, x10, gt
    mov w10, #1000
    mul x23, x9, x10
    mov w0, #OS_TENV_TIMEOUT
    mov x1, x23
    bl l_tov_u64
    mov x23, x0
    bl _pm_now_ms
    add x24, x0, x23
    ldr x9, [x19, #OFF_DP_WAIT0]
    cbnz x9, Ldp_wait
Ldp_loop:
    bl _pm_now_ms
    cmp x0, x24
    b.hs Ldp_to
    ldr x0, [x19, #OFF_DP_SIG]
    bl l_is_aborted
    cbnz w0, Ldp_ab
    str xzr, [sp, #0]
    ldr x9, [x19, #OFF_DP_FN]
    ldr x0, [x19, #OFF_DP_CTX]
    add x1, sp, #0
    blr x9
    cbz w0, Ldp_ok
    cmp w0, #-2
    b.eq Ldp_ab
    tbnz w0, #31, Ldp_err
    cmp w0, #2
    b.ne Ldp_wait
    ldr x9, [sp, #0]
    cmp x9, #0
    b.le Ldp_inc
    mov w10, #1000
    mul x22, x9, x10
    cmp x22, x20
    csel x22, x20, x22, lo
    b Ldp_wait
Ldp_inc:
    add x22, x22, x21
Ldp_wait:
    bl _pm_now_ms
    subs x9, x24, x0
    b.le Ldp_to
    cmp x22, x9
    csel x0, x22, x9, lo
    ldr x1, [x19, #OFF_DP_SIG]
    bl l_abortable_sleep
    cbz w0, Ldp_loop
Ldp_ab:
    ldr x0, [x19, #OFF_DP_UI]
    mov w1, #OS_ST_CANCEL
    bl l_ui_status
    mov w0, #-2
    b _pm_ep_28
Ldp_to:
    ldr x0, [x19, #OFF_DP_UI]
    mov w1, #OS_ST_TIMEOUT
    bl l_ui_status
Ldp_err:
    mov w0, #-1
    b _pm_ep_28
Ldp_ok:
    mov w0, #0
    b _pm_ep_28

.p2align 2
l_codex_extract_acct:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #80
    mov x23, #0
Lcea_d1:
    cmp x23, x20
    b.hs Lcea_err
    ldrb w9, [x19, x23]
    cmp w9, #0x2e
    b.eq Lcea_f1
    add x23, x23, #1
    b Lcea_d1
Lcea_f1:
    add x24, x23, #1
    mov x25, x24
Lcea_d2:
    cmp x25, x20
    b.hs Lcea_err
    ldrb w9, [x19, x25]
    cmp w9, #0x2e
    b.eq Lcea_f2
    add x25, x25, #1
    b Lcea_d2
Lcea_f2:
    sub x26, x25, x24
    cbz x26, Lcea_err
    add x9, x25, #1
    cmp x9, x20
    b.hs Lcea_err
Lcea_d3:
    cmp x9, x20
    b.hs Lcea_dec
    ldrb w10, [x19, x9]
    cmp w10, #0x2e
    b.eq Lcea_err
    add x9, x9, #1
    b Lcea_d3
Lcea_dec:
    add x0, sp, #0
    mov w1, #1
    bl l_sec_buf_init_n
    add x0, x19, x24
    mov x1, x26
    add x2, sp, #0
    bl l_b64url_decode
    cbnz w0, Lcea_err_b
    add x0, sp, #24
    add x1, sp, #0
    bl l_json_parse_resp
    mov x27, x0
    cbz x27, Lcea_err_a
    mov x0, x27
    mov w1, #OS_CODEX_JWT_CLAIM
    bl _pm_jog
    cbz x0, Lcea_err_a
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lcea_err_a
    mov w1, #OS_CODEX_JWT_ACCT
    add x2, sp, #56
    bl l_jgs_ne
    cbz w0, Lcea_err_a
    mov x0, x21
    ldp x1, x2, [sp, #56]
    bl _pm_buf_set
    mov w22, #0
    b Lcea_fin_a
Lcea_err_a:
    mov w22, #-1
Lcea_fin_a:
    add x0, sp, #24
    bl _pm_arena_zero_destroy
    add x0, sp, #0
    bl _pm_buf_zero_free
    mov w0, w22
    b _pm_ep_28
Lcea_err_b:
    add x0, sp, #0
    bl _pm_buf_zero_free
Lcea_err:
    mov w0, #-1
    b _pm_ep_28

.p2align 2
l_codex_parse_token:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #128
    add x0, sp, #0
    mov x1, x19
    bl l_json_parse_resp
    mov x23, x0
    cbz x23, Lcpt_err_a
    mov x0, x23
    mov w1, #OS_JK_ACCESS
    add x2, sp, #32
    bl l_jgs_ne
    cbz w0, Lcpt_err_a
    mov x0, x23
    mov w1, #OS_JK_REFRESH
    add x2, sp, #48
    bl l_jgs_ne
    cbz w0, Lcpt_err_a
    mov x0, x23
    mov w1, #OS_JK_EXPIRES
    add x2, sp, #64
    bl l_json_pos_num
    cbz w0, Lcpt_err_a
    add x0, sp, #72
    mov x1, #128
    bl _pm_buf_init
    ldp x0, x1, [sp, #32]
    add x2, sp, #72
    bl l_codex_extract_acct
    cbnz w0, Lcpt_err_b
    mov x0, x20
    bl _pm_auth_zero_cred
    mov w9, #2
    str w9, [x20, #OFF_AC_TYPE]
    bl _pm_now_ms
    ldr x9, [sp, #64]
    mov w10, #1000
    madd x9, x9, x10, x0
    str x9, [x20, #OFF_AC_EXPIRES]
    add x0, x20, #OFF_AC_KEY
    mov x1, #CAP_AC_KEY
    ldp x2, x3, [sp, #32]
    bl l_cred_copy_strict
    cbnz w0, Lcpt_long
    mov w9, #OFF_AC_REFRESH
    add x0, x20, x9
    mov x1, #CAP_AC_REFRESH
    ldp x2, x3, [sp, #48]
    bl l_cred_copy_strict
    cbnz w0, Lcpt_long
    mov w9, #OFF_AC_EXTRA_ID
    add x0, x20, x9
    mov x1, #CAP_AC_EXTRA_ID
    ldp x2, x3, [sp, #(72 + OFF_BUF_DATA)]
    bl l_cred_copy_strict
    cbnz w0, Lcpt_long
    mov w22, #0
    b Lcpt_fin_b
Lcpt_long:
    mov x0, x20
    bl _pm_auth_zero_cred
    mov x0, x21
    mov w1, #OS_ST_TOKEN_LONG
    bl l_ui_status
Lcpt_err_b:
    mov w22, #-1
Lcpt_fin_b:
    add x0, sp, #72
    bl _pm_buf_zero_free
    b Lcpt_fin_a
Lcpt_err_a:
    mov w22, #-1
Lcpt_fin_a:
    add x0, sp, #0
    bl _pm_arena_zero_destroy
    mov w0, w22
    b _pm_ep_28

.p2align 2
l_codex_exchange:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #112
    mov x23, x4
    mov x24, x5
    add x0, sp, #0
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #24
    mov w1, #2
    bl l_sec_buf_init_n
    add x0, sp, #0
    mov w1, #0
    mov w2, #OS_OAI_BASE
    mov w3, #OS_CODEX_TOK_P
    bl l_base_url_mode
    str wzr, [sp, #96]
    add x0, sp, #24
    add x1, sp, #96
    mov w2, #OS_P_GRANT
    mov w3, #OS_P_GT_CODE
    bl l_form_add_id
    add x0, sp, #24
    add x1, sp, #96
    mov w2, #OS_P_CID
    mov w3, #OS_CODEX_CID
    bl l_form_add_id
    add x0, sp, #24
    add x1, sp, #96
    mov w2, #OS_P_CODE
    mov x3, x19
    bl l_form_add
    add x0, sp, #24
    add x1, sp, #96
    mov w2, #OS_P_VERIF
    mov x3, x20
    bl l_form_add
    add x0, sp, #24
    add x1, sp, #96
    mov w2, #OS_P_REDIR
    mov x3, x21
    bl l_form_add
    add x0, sp, #72
    mov w1, #0
    bl l_hdrs_form
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #72
    ldp x2, x3, [sp, #(24 + OFF_BUF_DATA)]
    mov x4, x22
    add x5, sp, #48
    bl l_http_do_2xx
    mov w25, w0
    cbnz w25, Lce_fin
    add x0, sp, #48
    mov x1, x24
    mov x2, x23
    bl l_codex_parse_token
    mov w25, w0
Lce_fin:
    add x0, sp, #0
    mov w1, #3
    bl _pm_buf_zero_free_n
    mov w0, w25
    b _pm_ep_28

.p2align 2
l_login_codex_browser:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #400
    add x0, sp, #0
    mov w1, #3
    mov x2, #256
    bl _pm_buf_init_n
    add x0, sp, #192
    add x1, sp, #240
    bl l_pkce_gen
    add x0, sp, #288
    mov x1, #16
    bl _arc4random_buf
    add x0, sp, #288
    mov x1, #16
    add x2, sp, #304
    bl l_hex_encode
    add x0, sp, #288
    mov x1, #16
    bl _pm_zero
    mov w0, #1455
    add x1, sp, #352
    add x2, sp, #360
    bl l_cb_host_port
    ldr x0, [sp, #352]
    ldr w23, [sp, #360]
    mov w1, w23
    add x2, sp, #72
    add x3, sp, #76
    add x4, sp, #368
    bl l_cb_start
    cbz w0, Llcb_redir
    mov w9, #-1
    str w9, [sp, #72]
    strh w23, [sp, #76]
Llcb_redir:
    mov w0, #OS_LOCALHOST
    bl _pm_sp
    mov x22, x0
    mov w0, #OS_CODEX_CB_PATH
    bl _pm_sp
    mov x3, x0
    add x0, sp, #24
    mov x1, x22
    ldrh w2, [sp, #76]
    bl l_build_redir_uri
    add x0, sp, #0
    mov w1, #0
    mov w2, #OS_OAI_BASE
    mov w3, #OS_CODEX_AUTH_P
    bl l_base_url_mode
    add x0, sp, #0
    mov w1, #0x3f
    bl _pm_buf_append_char
    str wzr, [sp, #372]
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_RESP_TYPE
    mov w3, #OS_P_CODE
    bl l_form_add_id
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_CID
    mov w3, #OS_CODEX_CID
    bl l_form_add_id
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_REDIR
    ldr x3, [sp, #(24 + OFF_BUF_DATA)]
    bl l_form_add
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_SCOPE
    mov w3, #OS_CODEX_SCOPE
    bl l_form_add_id
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_CHAL
    add x3, sp, #240
    bl l_form_add
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_CHAL_M
    mov w3, #OS_P_S256
    bl l_form_add_id
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_STATE
    add x3, sp, #304
    bl l_form_add
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_ID_ORG
    mov w3, #OS_P_TRUE
    bl l_form_add_id
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_CODEX_SIMP
    mov w3, #OS_P_TRUE
    bl l_form_add_id
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_ORIG
    mov w3, #OS_ORIGINATOR
    bl l_form_add_id
    mov w9, #(CB_FL_BARE_CODE | CB_FL_HASH_STATE)
    strh w9, [sp, #(72 + OFF_CB_FLAGS)]
    mov w0, #OS_CODEX_CB_PATH
    bl _pm_sp
    str x0, [sp, #(72 + OFF_CB_PATH)]
    add x9, sp, #304
    str x9, [sp, #(72 + OFF_CB_STATE)]
    str xzr, [sp, #(72 + OFF_CB_PFX)]
    str x19, [sp, #(72 + OFF_CB_UI)]
    str x20, [sp, #(72 + OFF_CB_SIG)]
    movz x9, #0x000d, lsl #16
    movk x9, #0xbba0
    str x9, [sp, #(72 + OFF_CB_TIMEOUT)]
    add x9, sp, #48
    str x9, [sp, #(72 + OFF_CB_CODE)]
    str xzr, [sp, #(72 + OFF_CB_CID)]
    mov x0, x19
    ldr x1, [sp, #(0 + OFF_BUF_DATA)]
    add x2, sp, #72
    bl l_cb_show_and_wait
    mov w24, w0
    cbnz w24, Llcb_fin
    ldr x0, [sp, #(48 + OFF_BUF_DATA)]
    add x1, sp, #192
    ldr x2, [sp, #(24 + OFF_BUF_DATA)]
    mov x3, x20
    mov x4, x19
    mov x5, x21
    bl l_codex_exchange
    mov w24, w0
Llcb_fin:
    add x0, sp, #192
    mov x1, #160
    bl _pm_zero
    add x0, sp, #0
    mov w1, #3
    bl _pm_buf_zero_free_n
    mov w0, w24
    b _pm_ep_28

.p2align 2
l_codex_dev_poll_cb:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #144
    add x0, sp, #0
    mov w1, #2
    mov x2, #256
    bl _pm_buf_init_n
    add x0, sp, #0
    mov w1, #OS_J_DAI0
    ldr x2, [x19, #OFF_CDP_DAI]
    bl _pm_bkv
    add x0, sp, #0
    mov w1, #OS_J_UC
    ldr x2, [x19, #OFF_CDP_UC]
    bl _pm_bkv
    add x0, sp, #0
    mov w1, #0x7d
    bl _pm_buf_append_char
    mov w0, #OS_HDR_JSON
    bl _pm_sp
    str x0, [sp, #48]
    str xzr, [sp, #56]
    ldr x0, [x19, #OFF_CDP_URL]
    add x1, sp, #48
    ldp x2, x3, [sp, #(0 + OFF_BUF_DATA)]
    ldr x4, [x19, #OFF_CDP_SIG]
    add x5, sp, #24
    add x6, sp, #64
    bl l_http_do
    mov w22, w0
    cbnz w22, Lcdpc_fin
    ldr x23, [sp, #64]
    sub x9, x23, #200
    cmp x9, #100
    b.hs Lcdpc_chk_pend
    add x0, sp, #72
    add x1, sp, #24
    bl l_json_parse_resp
    mov x24, x0
    cbz x24, Lcdpc_err_a
    mov x0, x24
    mov w1, #OS_JK_AUTH_CODE
    add x2, sp, #104
    bl l_jgs_ne
    cbz w0, Lcdpc_err_a
    mov x0, x24
    mov w1, #OS_JK_CODE_VERIF
    add x2, sp, #120
    bl l_jgs_ne
    cbz w0, Lcdpc_err_a
    ldr x0, [x19, #OFF_CDP_CODE]
    ldp x1, x2, [sp, #104]
    bl _pm_buf_set
    ldr x0, [x19, #OFF_CDP_VERIF]
    ldp x1, x2, [sp, #120]
    bl _pm_buf_set
    mov w22, #0
    b Lcdpc_fin_a
Lcdpc_chk_pend:
    cmp x23, #403
    b.eq Lcdpc_pend
    cmp x23, #404
    b.eq Lcdpc_pend
    add x0, sp, #72
    add x1, sp, #24
    bl l_json_parse_resp
    mov x24, x0
    cbz x24, Lcdpc_err_a
    mov x0, x24
    mov w1, #OS_JK_ERROR
    bl _pm_jog
    cbz x0, Lcdpc_err_a
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #3
    b.eq Lcdpc_estr
    cmp w9, #5
    b.ne Lcdpc_err_a
    mov w1, #OS_JK_CODE
    add x2, sp, #104
    bl _pm_jgs
    cbz w0, Lcdpc_err_a
    ldp x25, x26, [sp, #104]
    b Lcdpc_ecmp
Lcdpc_estr:
    ldp x25, x26, [x0, #OFF_JVAL_STR]
Lcdpc_ecmp:
    mov x0, x25
    mov x1, x26
    mov w2, #OS_ERR_CODEX_PEND
    bl _pm_seq
    cbnz w0, Lcdpc_pend_a
    mov x0, x25
    mov x1, x26
    mov w2, #OS_ERR_SLOW
    bl _pm_seq
    cbnz w0, Lcdpc_slow_a
Lcdpc_err_a:
    mov w22, #-1
    b Lcdpc_fin_a
Lcdpc_pend_a:
    mov w22, #1
    b Lcdpc_fin_a
Lcdpc_slow_a:
    mov w22, #2
Lcdpc_fin_a:
    add x0, sp, #72
    bl _pm_arena_zero_destroy
    b Lcdpc_fin
Lcdpc_pend:
    mov w22, #1
Lcdpc_fin:
    add x0, sp, #0
    mov w1, #2
    bl _pm_buf_zero_free_n
    mov w0, w22
    b _pm_ep_28

.p2align 2
l_login_codex_device:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #400
    add x0, sp, #0
    mov w1, #7
    mov x2, #128
    bl _pm_buf_init_n
    add x0, sp, #0
    mov w1, #0
    mov w2, #OS_OAI_BASE
    mov w3, #OS_CODEX_DEV_UC_P
    bl l_base_url_mode
    mov w0, #OS_CODEX_CID
    bl _pm_sp
    mov x2, x0
    add x0, sp, #24
    mov w1, #OS_J_CID0
    bl _pm_bkv
    add x0, sp, #24
    mov w1, #0x7d
    bl _pm_buf_append_char
    mov w0, #OS_HDR_JSON
    bl _pm_sp
    str x0, [sp, #168]
    str xzr, [sp, #176]
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #168
    ldp x2, x3, [sp, #(24 + OFF_BUF_DATA)]
    mov x4, x20
    add x5, sp, #48
    bl l_http_do_2xx
    mov w22, w0
    cbnz w22, Llcd_fin
    add x0, sp, #192
    add x1, sp, #48
    bl l_json_parse_resp
    mov x23, x0
    cbz x23, Llcd_err_a
    mov x0, x23
    mov w1, #OS_JK_DEV_AUTH_ID
    add x2, sp, #224
    bl l_jgs_ne
    cbz w0, Llcd_err_a
    mov x0, x23
    mov w1, #OS_JK_USER_CODE
    add x2, sp, #240
    bl l_jgs_ne
    cbz w0, Llcd_err_a
    ldp x0, x1, [sp, #240]
    bl l_has_ctrl_chars
    cbnz w0, Llcd_err_a
    mov x0, x23
    mov w1, #OS_JK_INTERVAL
    add x2, sp, #256
    bl l_json_nonneg_num_or_str
    cbz w0, Llcd_err_a
    add x0, sp, #72
    ldp x1, x2, [sp, #224]
    bl _pm_buf_append
    add x0, sp, #96
    ldp x1, x2, [sp, #240]
    bl _pm_buf_append
    add x0, sp, #192
    bl _pm_arena_zero_destroy
    add x0, sp, #0
    mov w1, #0
    mov w2, #OS_OAI_BASE
    mov w3, #OS_CODEX_DEV_VR_P
    bl l_base_url_mode
    mov x0, x19
    ldr x1, [sp, #(0 + OFF_BUF_DATA)]
    ldr x2, [sp, #(96 + OFF_BUF_DATA)]
    bl l_ui_show
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    bl l_open_browser
    mov x0, x19
    mov w1, #OS_ST_WAIT_DEV
    bl l_ui_status
    add x0, sp, #0
    mov w1, #0
    mov w2, #OS_OAI_BASE
    mov w3, #OS_CODEX_DEV_TK_P
    bl l_base_url_mode
    ldr x9, [sp, #(0 + OFF_BUF_DATA)]
    str x9, [sp, #(264 + OFF_CDP_URL)]
    ldr x9, [sp, #(72 + OFF_BUF_DATA)]
    str x9, [sp, #(264 + OFF_CDP_DAI)]
    ldr x9, [sp, #(96 + OFF_BUF_DATA)]
    str x9, [sp, #(264 + OFF_CDP_UC)]
    str x20, [sp, #(264 + OFF_CDP_SIG)]
    add x9, sp, #120
    str x9, [sp, #(264 + OFF_CDP_CODE)]
    add x9, sp, #144
    str x9, [sp, #(264 + OFF_CDP_VERIF)]
    adrp x9, l_codex_dev_poll_cb@PAGE
    add x9, x9, l_codex_dev_poll_cb@PAGEOFF
    str x9, [sp, #(312 + OFF_DP_FN)]
    add x9, sp, #264
    str x9, [sp, #(312 + OFF_DP_CTX)]
    str x20, [sp, #(312 + OFF_DP_SIG)]
    str x19, [sp, #(312 + OFF_DP_UI)]
    ldr x9, [sp, #256]
    str x9, [sp, #(312 + OFF_DP_INT_S)]
    mov x9, #900
    str x9, [sp, #(312 + OFF_DP_EXP_S)]
    str xzr, [sp, #(312 + OFF_DP_WAIT0)]
    add x0, sp, #312
    bl l_device_poll
    mov w22, w0
    cbnz w22, Llcd_fin
    mov x0, x19
    mov w1, #OS_ST_EXCH
    bl l_ui_status
    add x0, sp, #0
    mov w1, #0
    mov w2, #OS_OAI_BASE
    mov w3, #OS_CODEX_DEV_RD_P
    bl l_base_url_mode
    ldr x0, [sp, #(120 + OFF_BUF_DATA)]
    ldr x1, [sp, #(144 + OFF_BUF_DATA)]
    ldr x2, [sp, #(0 + OFF_BUF_DATA)]
    mov x3, x20
    mov x4, x19
    mov x5, x21
    bl l_codex_exchange
    mov w22, w0
    b Llcd_fin
Llcd_err_a:
    add x0, sp, #192
    bl _pm_arena_zero_destroy
    mov w22, #-1
Llcd_fin:
    add x0, sp, #0
    mov w1, #7
    bl _pm_buf_zero_free_n
    mov w0, w22
    b _pm_ep_28

.p2align 2
l_chatgpt_parse_token:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #128
    mov x23, x4
    add x0, sp, #0
    mov x1, x19
    bl l_json_parse_resp
    mov x24, x0
    cbz x24, Lcgpt_err
    cbz w21, Lcgpt_acc
    mov x0, x24
    mov w1, #OS_JK_ID_TOKEN
    add x2, sp, #32
    bl l_jgs_ne
    cbz w0, Lcgpt_err
Lcgpt_acc:
    mov x0, x24
    mov w1, #OS_JK_ACCESS
    add x2, sp, #32
    bl l_jgs_ne
    cbz w0, Lcgpt_err
    mov x0, x24
    mov w1, #OS_JK_REFRESH
    add x2, sp, #48
    bl l_jgs_ne
    cbz w0, Lcgpt_err
    mov x0, x24
    mov w1, #OS_JK_SCOPE
    add x2, sp, #64
    bl _pm_jgs
    cbz w0, Lcgpt_err
    ldp x0, x1, [sp, #64]
    mov w2, #OS_CGPT_DIRECT_SC
    bl l_scope_has_token
    cbz w0, Lcgpt_err
    mov x0, x24
    mov w1, #OS_JK_EXPIRES
    add x2, sp, #80
    bl l_json_pos_num
    cbz w0, Lcgpt_err
    mov x0, x22
    bl _pm_auth_zero_cred
    mov w9, #2
    str w9, [x22, #OFF_AC_TYPE]
    bl _pm_now_ms
    ldr x9, [sp, #80]
    mov w10, #1000
    madd x9, x9, x10, x0
    movz x10, #0x0002, lsl #16
    movk x10, #0xbf20
    sub x9, x9, x10
    str x9, [x22, #OFF_AC_EXPIRES]
    add x0, x22, #OFF_AC_KEY
    mov x1, #CAP_AC_KEY
    ldp x2, x3, [sp, #32]
    bl l_cred_copy_strict
    cbnz w0, Lcgpt_long
    mov w9, #OFF_AC_REFRESH
    add x0, x22, x9
    mov x1, #CAP_AC_REFRESH
    ldp x2, x3, [sp, #48]
    bl l_cred_copy_strict
    cbnz w0, Lcgpt_long
    mov x0, x20
    bl _strlen
    mov x3, x0
    mov w9, #OFF_AC_EXTRA_ID
    add x0, x22, x9
    mov x1, #CAP_AC_EXTRA_ID
    mov x2, x20
    bl l_cred_copy_strict
    cbnz w0, Lcgpt_long
    mov w9, #OFF_AC_EXTRA_SC
    add x0, x22, x9
    mov x1, #CAP_AC_EXTRA_SC
    ldp x2, x3, [sp, #64]
    bl l_cred_copy_strict
    cbnz w0, Lcgpt_long
    mov w24, #0
    b Lcgpt_fin
Lcgpt_long:
    mov x0, x22
    bl _pm_auth_zero_cred
    mov x0, x23
    mov w1, #OS_ST_TOKEN_LONG
    bl l_ui_status
Lcgpt_err:
    mov w24, #-1
Lcgpt_fin:
    add x0, sp, #0
    bl _pm_arena_zero_destroy
    mov w0, w24
    b _pm_ep_28

.p2align 2
l_login_chatgpt:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #624
    add x0, sp, #0
    mov w1, #4
    mov x2, #256
    bl _pm_buf_init_n
    add x0, sp, #96
    mov w1, #2
    bl l_sec_buf_init_n
    add x0, sp, #224
    add x1, sp, #272
    bl l_pkce_gen
    add x0, sp, #320
    mov x1, #32
    bl _arc4random_buf
    add x0, sp, #320
    mov x1, #32
    add x2, sp, #352
    bl l_b64url_encode
    add x0, sp, #320
    mov x1, #32
    bl _arc4random_buf
    add x0, sp, #320
    mov x1, #32
    add x2, sp, #400
    bl l_b64url_encode
    add x0, sp, #320
    mov x1, #32
    bl _pm_zero
    mov w0, #OS_URN_UUID
    bl _pm_sp
    mov x1, x0
    add x0, sp, #448
    mov x2, #9
    bl _memcpy
    add x0, sp, #457
    bl l_get_or_create_device_id
    mov w0, #1455
    add x1, sp, #560
    add x2, sp, #568
    bl l_cb_host_port
    ldr x0, [sp, #560]
    ldr w1, [sp, #568]
    add x2, sp, #144
    add x3, sp, #148
    add x4, sp, #512
    bl l_cb_start
    cbz w0, Llcg_redir
    mov x0, x19
    mov w1, #OS_ST_PORT_BUSY
    bl l_ui_status
    mov w24, #-1
    b Llcg_fin
Llcg_redir:
    mov w0, #OS_LOOPBACK
    bl _pm_sp
    mov x22, x0
    mov w0, #OS_CODEX_CB_PATH
    bl _pm_sp
    mov x3, x0
    add x0, sp, #24
    mov x1, x22
    ldrh w2, [sp, #148]
    bl l_build_redir_uri
    add x0, sp, #0
    mov w1, #0
    mov w2, #OS_OAI_BASE
    mov w3, #OS_CGPT_AUTH_P
    bl l_base_url_mode
    add x0, sp, #0
    mov w1, #0x3f
    bl _pm_buf_append_char
    str wzr, [sp, #516]
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_CID
    mov w3, #OS_CGPT_CID
    bl l_form_add_id
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_AGENT_HINT
    mov w3, #OS_ORIGINATOR
    bl l_form_add_id
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_HOST_ID
    add x3, sp, #448
    bl l_form_add
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_RESP_TYPE
    mov w3, #OS_P_CODE
    bl l_form_add_id
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_REDIR
    ldr x3, [sp, #(24 + OFF_BUF_DATA)]
    bl l_form_add
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_RES
    mov w3, #OS_CGPT_RES
    bl l_form_add_id
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_SCOPE
    mov w3, #OS_CGPT_SCOPE
    bl l_form_add_id
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_STATE
    add x3, sp, #352
    bl l_form_add
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_CHAL
    add x3, sp, #272
    bl l_form_add
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_CHAL_M
    mov w3, #OS_P_S256
    bl l_form_add_id
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_NONCE
    add x3, sp, #400
    bl l_form_add
    mov w9, #(CB_FL_REQ_CID | CB_FL_STRICT_PFX)
    strh w9, [sp, #(144 + OFF_CB_FLAGS)]
    mov w0, #OS_CODEX_CB_PATH
    bl _pm_sp
    str x0, [sp, #(144 + OFF_CB_PATH)]
    add x9, sp, #352
    str x9, [sp, #(144 + OFF_CB_STATE)]
    ldr x9, [sp, #(24 + OFF_BUF_DATA)]
    str x9, [sp, #(144 + OFF_CB_PFX)]
    str x19, [sp, #(144 + OFF_CB_UI)]
    str x20, [sp, #(144 + OFF_CB_SIG)]
    movz x9, #0x000d, lsl #16
    movk x9, #0xbba0
    str x9, [sp, #(144 + OFF_CB_TIMEOUT)]
    add x9, sp, #48
    str x9, [sp, #(144 + OFF_CB_CODE)]
    add x9, sp, #72
    str x9, [sp, #(144 + OFF_CB_CID)]
    mov x0, x19
    ldr x1, [sp, #(0 + OFF_BUF_DATA)]
    add x2, sp, #144
    bl l_cb_show_and_wait
    mov w24, w0
    cbnz w24, Llcg_fin
    add x0, sp, #0
    mov w1, #0
    mov w2, #OS_OAI_BASE
    mov w3, #OS_CGPT_TOK_P
    bl l_base_url_mode
    str wzr, [sp, #516]
    add x0, sp, #96
    add x1, sp, #516
    mov w2, #OS_P_GRANT
    mov w3, #OS_P_GT_CODE
    bl l_form_add_id
    add x0, sp, #96
    add x1, sp, #516
    mov w2, #OS_P_CID
    ldr x3, [sp, #(72 + OFF_BUF_DATA)]
    bl l_form_add
    add x0, sp, #96
    add x1, sp, #516
    mov w2, #OS_P_CODE
    ldr x3, [sp, #(48 + OFF_BUF_DATA)]
    bl l_form_add
    add x0, sp, #96
    add x1, sp, #516
    mov w2, #OS_P_VERIF
    add x3, sp, #224
    bl l_form_add
    add x0, sp, #96
    add x1, sp, #516
    mov w2, #OS_P_REDIR
    ldr x3, [sp, #(24 + OFF_BUF_DATA)]
    bl l_form_add
    add x0, sp, #96
    add x1, sp, #516
    mov w2, #OS_P_RES
    mov w3, #OS_CGPT_RES
    bl l_form_add_id
    add x0, sp, #528
    mov w1, #1
    bl l_hdrs_form
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #528
    ldp x2, x3, [sp, #(96 + OFF_BUF_DATA)]
    mov x4, x20
    add x5, sp, #120
    bl l_http_do_2xx
    mov w24, w0
    cbnz w24, Llcg_fin
    add x0, sp, #120
    ldr x1, [sp, #(72 + OFF_BUF_DATA)]
    mov w2, #1
    mov x3, x21
    mov x4, x19
    bl l_chatgpt_parse_token
    mov w24, w0
Llcg_fin:
    add x0, sp, #224
    mov x1, #288
    bl _pm_zero
    add x0, sp, #0
    mov w1, #6
    bl _pm_buf_zero_free_n
    mov w0, w24
    b _pm_ep_28

.p2align 2
l_parse_std_token:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #128
    mov x23, x4
    mov x24, x5
    mov x25, x6
    add x0, sp, #0
    mov x1, x19
    bl l_json_parse_resp
    mov x26, x0
    cbz x26, Lpst_err
    mov x0, x26
    mov w1, #OS_JK_ACCESS
    add x2, sp, #32
    bl l_jgs_ne
    cbz w0, Lpst_err
    mov x0, x26
    mov w1, #OS_JK_REFRESH
    add x2, sp, #48
    bl _pm_jgs
    cbnz w0, Lpst_ref_ok
    cbz x22, Lpst_err
    mov x0, x22
    bl _strlen
    cbz x0, Lpst_err
    stp x22, x0, [sp, #48]
    b Lpst_exp
Lpst_ref_ok:
    ldr x9, [sp, #56]
    cbz x9, Lpst_err
Lpst_exp:
    mov x0, x26
    mov w1, #OS_JK_EXPIRES
    add x2, sp, #64
    bl l_json_pos_num
    cbnz w0, Lpst_scope
    tst w25, #1
    b.eq Lpst_err
    mov x0, x26
    mov w1, #OS_JK_EXPIRES
    bl _pm_jog
    cbnz x0, Lpst_err
    mov x9, #3600
    str x9, [sp, #64]
Lpst_scope:
    stp xzr, xzr, [sp, #80]
    tst w25, #2
    b.eq Lpst_fill
    mov x0, x26
    mov w1, #OS_JK_SCOPE
    add x2, sp, #80
    bl _pm_jgs
Lpst_fill:
    mov x0, x20
    bl _pm_auth_zero_cred
    mov w9, #2
    str w9, [x20, #OFF_AC_TYPE]
    bl _pm_now_ms
    ldr x9, [sp, #64]
    mov w10, #1000
    madd x9, x9, x10, x0
    sub x9, x9, x23
    str x9, [x20, #OFF_AC_EXPIRES]
    add x0, x20, #OFF_AC_KEY
    mov x1, #CAP_AC_KEY
    ldp x2, x3, [sp, #32]
    bl l_cred_copy_strict
    cbnz w0, Lpst_long
    mov w9, #OFF_AC_REFRESH
    add x0, x20, x9
    mov x1, #CAP_AC_REFRESH
    ldp x2, x3, [sp, #48]
    bl l_cred_copy_strict
    cbnz w0, Lpst_long
    ldp x2, x3, [sp, #80]
    cbz x3, Lpst_ok
    mov w9, #OFF_AC_EXTRA_SC
    add x0, x20, x9
    mov x1, #CAP_AC_EXTRA_SC
    bl l_cred_copy_strict
    cbnz w0, Lpst_long
Lpst_ok:
    mov w26, #0
    b Lpst_fin
Lpst_long:
    mov x0, x20
    bl _pm_auth_zero_cred
    mov x0, x21
    mov w1, #OS_ST_TOKEN_LONG
    bl l_ui_status
Lpst_err:
    mov w26, #-1
Lpst_fin:
    add x0, sp, #0
    bl _pm_arena_zero_destroy
    mov w0, w26
    b _pm_ep_28

.p2align 2
l_std_dev_poll_cb:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #160
    add x0, sp, #0
    mov w1, #2
    bl l_sec_buf_init_n
    str wzr, [sp, #80]
    add x0, sp, #0
    add x1, sp, #80
    mov w2, #OS_P_GRANT
    mov w3, #OS_P_GT_DEV
    bl l_form_add_id
    add x0, sp, #0
    add x1, sp, #80
    mov w2, #OS_P_CID
    ldr x3, [x19, #OFF_SDP_CID]
    bl l_form_add
    add x0, sp, #0
    add x1, sp, #80
    mov w2, #OS_P_DEV_CODE
    ldr x3, [x19, #OFF_SDP_DCODE]
    bl l_form_add
    add x0, sp, #48
    mov w1, #1
    bl l_hdrs_form
    ldr x0, [x19, #OFF_SDP_URL]
    add x1, sp, #48
    ldp x2, x3, [sp, #(0 + OFF_BUF_DATA)]
    ldr x4, [x19, #OFF_SDP_SIG]
    add x5, sp, #24
    add x6, sp, #72
    bl l_http_do
    mov w21, w0
    cbnz w21, Lsdpc_fin
    ldr x22, [sp, #72]
    ldr w23, [x19, #OFF_SDP_MODE]
    cmp w23, #1
    b.ne Lsdpc_chk2xx
    cmp x22, #500
    b.ge Lsdpc_fail
Lsdpc_chk2xx:
    sub x9, x22, #200
    cmp x9, #100
    b.hs Lsdpc_err_parse
    cmp w23, #1
    b.eq Lsdpc_chk_acc
    cmp w23, #2
    b.ne Lsdpc_std_tok
Lsdpc_chk_acc:
    add x0, sp, #88
    add x1, sp, #24
    bl l_json_parse_resp
    mov x24, x0
    cbz x24, Lsdpc_err_a
    mov x0, x24
    mov w1, #OS_JK_ACCESS
    add x2, sp, #120
    bl l_jgs_ne
    cbz w0, Lsdpc_200_to_err
    cmp w23, #1
    b.eq Lsdpc_kimi_ok
    ldr x0, [x19, #OFF_SDP_IDTOK]
    ldp x1, x2, [sp, #120]
    bl _pm_buf_set
    mov w21, #0
    b Lsdpc_fin_a
Lsdpc_kimi_ok:
    add x0, sp, #88
    bl _pm_arena_zero_destroy
    b Lsdpc_std_tok
Lsdpc_200_to_err:
    add x0, sp, #88
    bl _pm_arena_zero_destroy
    b Lsdpc_err_parse
Lsdpc_std_tok:
    mov w6, #0
    cmp w23, #0
    mov w9, #1
    csel w6, w9, w6, eq
    cmp w23, #3
    mov w9, #2
    csel w6, w9, w6, eq
    add x0, sp, #24
    ldr x1, [x19, #OFF_SDP_CRED]
    ldr x2, [x19, #OFF_SDP_UI]
    mov x3, #0
    ldr x4, [x19, #OFF_SDP_SKEW]
    mov x5, #0
    bl l_parse_std_token
    mov w21, w0
    b Lsdpc_fin
Lsdpc_err_parse:
    add x0, sp, #88
    add x1, sp, #24
    bl l_json_parse_resp
    mov x24, x0
    cbz x24, Lsdpc_err_a
    mov x0, x24
    mov w1, #OS_JK_ERROR
    add x2, sp, #120
    bl _pm_jgs
    cbz w0, Lsdpc_err_a
    ldp x0, x1, [sp, #120]
    mov w2, #OS_DEV_ERR_TBL
    bl _pm_str_table_match
    cbz w0, Lsdpc_pend_a
    cmp w0, #1
    b.eq Lsdpc_slow_a
    cmp w0, #4
    b.eq Lsdpc_exp_a
    cmp w0, #2
    ccmp w0, #3, #4, ne
    b.ne Lsdpc_err_a
    mov w1, #OS_ST_DENIED
    b Lsdpc_ui_err
Lsdpc_exp_a:
    mov w1, #OS_ST_EXPIRED
Lsdpc_ui_err:
    ldr x0, [x19, #OFF_SDP_UI]
    bl l_ui_status
Lsdpc_err_a:
    mov w21, #-1
    b Lsdpc_fin_a
Lsdpc_slow_a:
    mov x0, x24
    mov w1, #OS_JK_INTERVAL
    add x2, sp, #136
    bl l_json_pos_num
    cbz w0, Lsdpc_slow_ret
    ldr x9, [sp, #136]
    str x9, [x20]
Lsdpc_slow_ret:
    mov w21, #2
    b Lsdpc_fin_a
Lsdpc_pend_a:
    mov w21, #1
Lsdpc_fin_a:
    add x0, sp, #88
    bl _pm_arena_zero_destroy
    b Lsdpc_fin
Lsdpc_fail:
    mov w21, #-1
Lsdpc_fin:
    add x0, sp, #0
    mov w1, #2
    bl _pm_buf_zero_free_n
    mov w0, w21
    b _pm_ep_28

.p2align 2
l_meta_mint_key:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #208
    mov x25, x4
    add x0, sp, #0
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #24
    mov w1, #2
    bl l_sec_buf_init_n
    mov w0, #OS_TENV_MINT
    bl l_tov
    cbnz x0, Lmmk_app
    mov w0, #OS_TENV_BASE
    bl l_tov
    cbnz x0, Lmmk_app
    mov w0, #OS_META_MINT_BASE
    bl _pm_sp
Lmmk_app:
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    add x0, sp, #0
    bl _pm_buf_strip_slash
    add x0, sp, #0
    mov w1, #OS_META_MINT_P
    bl _pm_bcs
    add x0, sp, #24
    mov w1, #OS_HDR_AUTH_BR
    mov x2, x19
    bl _pm_bcs_cstr
    mov w0, #OS_HDR_ACCEPT
    bl _pm_sp
    str x0, [sp, #72]
    ldr x0, [sp, #(24 + OFF_BUF_DATA)]
    str x0, [sp, #80]
    mov w0, #OS_HDR_JSON
    bl _pm_sp
    str x0, [sp, #88]
    mov w0, #OS_HDR_META_VER
    bl _pm_sp
    str x0, [sp, #96]
    str xzr, [sp, #104]
    mov w0, #OS_EOBJ
    bl _pm_sp
    mov x2, x0
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #72
    mov x3, #2
    mov x4, x20
    add x5, sp, #48
    add x6, sp, #112
    mov x7, x25
    bl l_http_do_to
    mov w23, w0
    add x0, sp, #24
    bl _pm_buf_zero_free
    cbnz w23, Lmmk_fin
    ldr x9, [sp, #112]
    sub x9, x9, #200
    cmp x9, #100
    b.hs Lmmk_err
    add x0, sp, #120
    add x1, sp, #48
    bl l_json_parse_resp
    mov x24, x0
    cbz x24, Lmmk_err_a
    mov x0, x24
    mov w1, #OS_JK_API_KEY
    add x2, sp, #152
    bl l_jgs_ne
    cbz w0, Lmmk_err_a
    mov x0, x22
    bl _pm_auth_zero_cred
    mov w9, #2
    str w9, [x22, #OFF_AC_TYPE]
    bl _pm_now_ms
    movz x9, #0x0526, lsl #16
    movk x9, #0x5c00
    add x9, x0, x9
    str x9, [x22, #OFF_AC_EXPIRES]
    add x0, x22, #OFF_AC_KEY
    mov x1, #CAP_AC_KEY
    ldp x2, x3, [sp, #152]
    bl l_cred_copy_strict
    cbnz w0, Lmmk_long
    mov x0, x19
    bl _strlen
    mov x3, x0
    mov w9, #OFF_AC_REFRESH
    add x0, x22, x9
    mov x1, #CAP_AC_REFRESH
    mov x2, x19
    bl l_cred_copy_strict
    cbnz w0, Lmmk_long
    mov w23, #0
    b Lmmk_fin_a
Lmmk_long:
    mov x0, x22
    bl _pm_auth_zero_cred
    mov x0, x21
    mov w1, #OS_ST_TOKEN_LONG
    bl l_ui_status
Lmmk_err_a:
    mov w23, #-1
Lmmk_fin_a:
    add x0, sp, #120
    bl _pm_arena_zero_destroy
    b Lmmk_fin
Lmmk_err:
    mov w23, #-1
Lmmk_fin:
    add x0, sp, #48
    bl _pm_buf_zero_free
    add x0, sp, #0
    bl _pm_buf_zero_free
    mov w0, w23
    b _pm_ep_28

.p2align 2
l_login_std_device:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #496
    adrp x24, Lstd_dev_tbl@PAGE
    add x24, x24, Lstd_dev_tbl@PAGEOFF
    mov w9, #SZ_DEV_DESC
    madd x24, x22, x9, x24
    add x0, sp, #0
    mov w1, #7
    mov x2, #256
    bl _pm_buf_init_n
    add x0, sp, #0
    ldrh w1, [x24, #OFF_DD_UMODE]
    ldrh w2, [x24, #OFF_DD_BASE]
    ldrh w3, [x24, #OFF_DD_DEVP]
    bl l_base_url_mode
    str wzr, [sp, #168]
    add x0, sp, #24
    add x1, sp, #168
    mov w2, #OS_P_CID
    ldrh w3, [x24, #OFF_DD_CID]
    bl l_form_add_id
    ldrh w3, [x24, #OFF_DD_SCOPE]
    cbz w3, Llsd_chk_ref
    add x0, sp, #24
    add x1, sp, #168
    mov w2, #OS_P_SCOPE
    bl l_form_add_id
Llsd_chk_ref:
    ldrh w3, [x24, #OFF_DD_REF]
    cbz w3, Llsd_post
    add x0, sp, #24
    add x1, sp, #168
    mov w2, #OS_P_REFERRER
    bl l_form_add_id
Llsd_post:
    add x0, sp, #176
    mov w1, #1
    bl l_hdrs_form
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #176
    ldp x2, x3, [sp, #(24 + OFF_BUF_DATA)]
    mov x4, x20
    add x5, sp, #48
    bl l_http_do_2xx
    mov w22, w0
    cbnz w22, Llsd_fin
    add x0, sp, #208
    add x1, sp, #48
    bl l_json_parse_resp
    mov x23, x0
    cbz x23, Llsd_err_a
    mov x0, x23
    mov w1, #OS_JK_DEV_CODE
    add x2, sp, #240
    bl l_jgs_ne
    cbz w0, Llsd_err_a
    mov x0, x23
    mov w1, #OS_JK_USER_CODE
    add x2, sp, #256
    bl l_jgs_ne
    cbz w0, Llsd_err_a
    ldp x0, x1, [sp, #256]
    bl l_has_ctrl_chars
    cbnz w0, Llsd_bad_uri
    ldrb w25, [x24, #OFF_DD_URIM]
    cmp w25, #2
    b.eq Llsd_uri_meta
    mov x0, x23
    mov w1, #OS_JK_VERIF_URI
    add x2, sp, #272
    bl _pm_jgs
    cbz w0, Llsd_err_a
    cbnz w25, Llsd_uri_app0
    ldr x9, [sp, #280]
    cbz x9, Llsd_err_a
Llsd_uri_app0:
    add x0, sp, #120
    ldp x1, x2, [sp, #272]
    bl _pm_buf_set
    ldr x0, [sp, #(120 + OFF_BUF_DATA)]
    cmp w25, #0
    cset w1, eq
    bl l_url_is_trusted
    cbz w0, Llsd_bad_uri
    cmp w25, #3
    b.eq Llsd_uri_ok
    mov x0, x23
    mov w1, #OS_JK_VERIF_URIC
    add x2, sp, #272
    bl _pm_jgs
    cbnz w0, Llsd_uri_cgot
    cmp w25, #1
    b.eq Llsd_err_a
    b Llsd_uri_ok
Llsd_uri_cgot:
    cbnz w25, Llsd_uri_cset
    ldr x9, [sp, #280]
    cbz x9, Llsd_uri_ok
Llsd_uri_cset:
    add x0, sp, #120
    ldp x1, x2, [sp, #272]
    bl _pm_buf_set
    ldr x0, [sp, #(120 + OFF_BUF_DATA)]
    cmp w25, #0
    cset w1, eq
    bl l_url_is_trusted
    cbz w0, Llsd_bad_uri
    b Llsd_uri_ok
Llsd_uri_meta:
    mov x0, x23
    mov w1, #OS_JK_VERIF_URIC
    add x2, sp, #272
    bl l_jgs_ne
    cbz w0, Llsd_meta_vu
    add x0, sp, #120
    ldp x1, x2, [sp, #272]
    bl _pm_buf_set
    ldr x0, [sp, #(120 + OFF_BUF_DATA)]
    mov w1, #0
    bl l_url_is_trusted
    cbnz w0, Llsd_uri_ok
Llsd_meta_vu:
    mov x0, x23
    mov w1, #OS_JK_VERIF_URI
    add x2, sp, #272
    bl _pm_jgs
    cbz w0, Llsd_bad_uri
    add x0, sp, #120
    ldp x1, x2, [sp, #272]
    bl _pm_buf_set
    ldr x0, [sp, #(120 + OFF_BUF_DATA)]
    mov w1, #0
    bl l_url_is_trusted
    cbz w0, Llsd_bad_uri
Llsd_uri_ok:
    ldrh w9, [x24, #OFF_DD_EXP]
    str x9, [sp, #296]
    mov x0, x23
    mov w1, #OS_JK_EXPIRES
    add x2, sp, #296
    bl l_json_pos_num
    cbnz w0, Llsd_int
    ldrh w9, [x24, #OFF_DD_EXP]
    cbz w9, Llsd_err_a
Llsd_int:
    ldrh w9, [x24, #OFF_DD_INT]
    str x9, [sp, #304]
    mov x0, x23
    mov w1, #OS_JK_INTERVAL
    add x2, sp, #304
    bl l_json_pos_num
    add x0, sp, #72
    ldp x1, x2, [sp, #240]
    bl _pm_buf_append
    add x0, sp, #96
    ldp x1, x2, [sp, #256]
    bl _pm_buf_append
    add x0, sp, #208
    bl _pm_arena_zero_destroy
    mov x0, x19
    ldr x1, [sp, #(120 + OFF_BUF_DATA)]
    ldr x2, [sp, #(96 + OFF_BUF_DATA)]
    bl l_ui_show
    ldr x0, [sp, #(120 + OFF_BUF_DATA)]
    bl l_open_browser
    mov x0, x19
    mov w1, #OS_ST_WAIT_DEV
    bl l_ui_status
    add x0, sp, #0
    ldrh w1, [x24, #OFF_DD_UMODE]
    ldrh w2, [x24, #OFF_DD_BASE]
    ldrh w3, [x24, #OFF_DD_TOKP]
    bl l_base_url_mode
    ldr x9, [sp, #(0 + OFF_BUF_DATA)]
    str x9, [sp, #(320 + OFF_SDP_URL)]
    ldrh w0, [x24, #OFF_DD_CID]
    bl _pm_sp
    str x0, [sp, #(320 + OFF_SDP_CID)]
    ldr x9, [sp, #(72 + OFF_BUF_DATA)]
    str x9, [sp, #(320 + OFF_SDP_DCODE)]
    str x20, [sp, #(320 + OFF_SDP_SIG)]
    str x19, [sp, #(320 + OFF_SDP_UI)]
    ldrb w25, [x24, #OFF_DD_MODE]
    cmp w25, #2
    csel x9, xzr, x21, eq
    str x9, [sp, #(320 + OFF_SDP_CRED)]
    add x10, sp, #144
    csel x9, x10, xzr, eq
    str x9, [sp, #(320 + OFF_SDP_IDTOK)]
    ldrh w9, [x24, #OFF_DD_SKEWS]
    mov w10, #1000
    mul x9, x9, x10
    str x9, [sp, #(320 + OFF_SDP_SKEW)]
    str w25, [sp, #(320 + OFF_SDP_MODE)]
    adrp x9, l_std_dev_poll_cb@PAGE
    add x9, x9, l_std_dev_poll_cb@PAGEOFF
    str x9, [sp, #(400 + OFF_DP_FN)]
    add x9, sp, #320
    str x9, [sp, #(400 + OFF_DP_CTX)]
    str x20, [sp, #(400 + OFF_DP_SIG)]
    str x19, [sp, #(400 + OFF_DP_UI)]
    ldr x9, [sp, #304]
    str x9, [sp, #(400 + OFF_DP_INT_S)]
    ldr x9, [sp, #296]
    str x9, [sp, #(400 + OFF_DP_EXP_S)]
    ldrb w9, [x24, #OFF_DD_WAIT0]
    str x9, [sp, #(400 + OFF_DP_WAIT0)]
    add x0, sp, #400
    bl l_device_poll
    mov w22, w0
    cbnz w22, Llsd_fin
    cmp w25, #2
    b.ne Llsd_fin
    mov x0, x19
    mov w1, #OS_ST_MINT
    bl l_ui_status
    mov w0, #OS_TENV_TIMEOUT
    mov w1, #30000
    bl l_tov_u64
    mov x4, x0
    ldr x0, [sp, #(144 + OFF_BUF_DATA)]
    mov x1, x20
    mov x2, x19
    mov x3, x21
    bl l_meta_mint_key
    mov w22, w0
    b Llsd_fin
Llsd_bad_uri:
    mov x0, x19
    mov w1, #OS_ST_BAD_URI
    bl l_ui_status
Llsd_err_a:
    add x0, sp, #208
    bl _pm_arena_zero_destroy
    mov w22, #-1
Llsd_fin:
    add x0, sp, #0
    mov w1, #7
    bl _pm_buf_zero_free_n
    mov w0, w22
    b _pm_ep_28

.p2align 2
l_refresh_meta:
    mov x9, x30
    bl _pm_pro_26m
    mov x23, x20
    mov x24, x21
    mov w9, #OFF_AC_REFRESH
    ldrb w9, [x19, x9]
    cbz w9, Lrm_err0
    mov x0, #1
    mov x1, #SZ_PM_AUTH_CRED
    bl _calloc
    mov x20, x0
    cbz x20, Lrm_err0
    bl _pm_now_ms
    subs x4, x24, x0
    b.le Lrm_err
    mov w9, #OFF_AC_REFRESH
    add x0, x19, x9
    mov x1, x23
    mov x2, #0
    mov x3, x20
    bl l_meta_mint_key
    mov w21, w0
    cbnz w21, Lrm_fin
    mov x0, x19
    mov x1, x20
    mov x2, #SZ_PM_AUTH_CRED
    bl _memcpy
    b Lrm_fin
Lrm_err:
    mov w21, #-1
Lrm_fin:
    mov x0, x20
    bl _pm_auth_zero_cred
    mov x0, x20
    bl _free
    mov w0, w21
    b _pm_ep_26
Lrm_err0:
    mov w0, #-1
    b _pm_ep_26

.p2align 2
l_refresh_std:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #144
    adrp x25, Lstd_ref_tbl@PAGE
    add x25, x25, Lstd_ref_tbl@PAGEOFF
    mov w9, #SZ_REF_DESC
    madd x25, x22, x9, x25
    mov x23, x20
    mov x24, x21
    mov w9, #OFF_AC_REFRESH
    ldrb w9, [x19, x9]
    cbz w9, Lrs_err0
    ldrb w26, [x25, #OFF_RD_KIND]
    cmp w26, #1
    b.ne Lrs_alloc
    mov w9, #OFF_AC_EXTRA_ID
    ldrb w9, [x19, x9]
    cbz w9, Lrs_err0
Lrs_alloc:
    mov x0, #1
    mov x1, #SZ_PM_AUTH_CRED
    bl _calloc
    mov x20, x0
    cbz x20, Lrs_err0
    add x0, sp, #0
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #24
    mov w1, #2
    bl l_sec_buf_init_n
    add x0, sp, #0
    ldrh w1, [x25, #OFF_RD_UMODE]
    ldrh w2, [x25, #OFF_RD_BASE]
    ldrh w3, [x25, #OFF_RD_TOKP]
    bl l_base_url_mode
    str wzr, [sp, #104]
    add x0, sp, #24
    add x1, sp, #104
    mov w2, #OS_P_GRANT
    mov w3, #OS_P_GT_REF
    bl l_form_add_id
    ldrh w3, [x25, #OFF_RD_CID]
    cbz w3, Lrs_cid_extra
    add x0, sp, #24
    add x1, sp, #104
    mov w2, #OS_P_CID
    bl l_form_add_id
    b Lrs_add_ref
Lrs_cid_extra:
    mov w9, #OFF_AC_EXTRA_ID
    add x3, x19, x9
    add x0, sp, #24
    add x1, sp, #104
    mov w2, #OS_P_CID
    bl l_form_add
Lrs_add_ref:
    mov w9, #OFF_AC_REFRESH
    add x3, x19, x9
    add x0, sp, #24
    add x1, sp, #104
    mov w2, #OS_P_GT_REF
    bl l_form_add
    cmp w26, #1
    b.ne Lrs_hdrs
    add x0, sp, #24
    add x1, sp, #104
    mov w2, #OS_P_RES
    mov w3, #OS_CGPT_RES
    bl l_form_add_id
Lrs_hdrs:
    add x0, sp, #72
    ldrb w1, [x25, #OFF_RD_ACCEPT]
    bl l_hdrs_form
    mov x27, #0
    mov w28, #0
    mov w21, #-1
    cmp w26, #3
    b.ne Lrs_req
    mov w0, #OS_TENV_POLLMIN
    mov x1, #1000
    bl l_tov_u64
    mov x27, x0
Lrs_try:
    cbz w28, Lrs_req
    bl _pm_now_ms
    subs x9, x24, x0
    b.le Lrs_fin
    sub w10, w28, #1
    lsl x0, x27, x10
    cmp x0, x9
    csel x0, x0, x9, lo
    mov x1, x23
    bl l_abortable_sleep
    cbz w0, Lrs_req
    mov w21, w0
    b Lrs_fin
Lrs_req:
    bl _pm_now_ms
    subs x7, x24, x0
    b.le Lrs_fin
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #72
    ldp x2, x3, [sp, #(24 + OFF_BUF_DATA)]
    mov x4, x23
    add x5, sp, #48
    add x6, sp, #96
    bl l_http_do_to
    cmp w0, #-2
    b.ne Lrs_chk_rc
    mov w21, #-2
    b Lrs_fin
Lrs_chk_rc:
    cbnz w0, Lrs_retry_chk
    ldr x9, [sp, #96]
    sub x10, x9, #200
    cmp x10, #100
    b.hs Lrs_http_fail
    cbz w26, Lrs_p_codex
    cmp w26, #1
    b.eq Lrs_p_cgpt
    mov x3, #0
    cmp w26, #2
    b.ne Lrs_p_std
    mov w9, #OFF_AC_REFRESH
    add x3, x19, x9
Lrs_p_std:
    ldrh w4, [x25, #OFF_RD_SKEWS]
    mov w10, #1000
    mul x4, x4, x10
    add x0, sp, #48
    mov x1, x20
    mov x2, #0
    mov x5, #0
    ldrb w6, [x25, #OFF_RD_PFLAGS]
    bl l_parse_std_token
    b Lrs_p_done
Lrs_p_codex:
    add x0, sp, #48
    mov x1, x20
    mov x2, #0
    bl l_codex_parse_token
    b Lrs_p_done
Lrs_p_cgpt:
    add x0, sp, #48
    mov w9, #OFF_AC_EXTRA_ID
    add x1, x19, x9
    mov w2, #0
    mov x3, x20
    mov x4, #0
    bl l_chatgpt_parse_token
Lrs_p_done:
    mov w21, w0
    cbnz w21, Lrs_fin
    mov x0, x19
    mov x1, x20
    mov x2, #SZ_PM_AUTH_CRED
    bl _memcpy
    b Lrs_fin
Lrs_http_fail:
    cmp w26, #3
    b.ne Lrs_fin
    cmp x9, #401
    b.eq Lrs_fin
    cmp x9, #403
    b.eq Lrs_fin
    cmp x9, #429
    b.eq Lrs_retry
    cmp x9, #500
    b.lt Lrs_fin
Lrs_retry_chk:
    cmp w26, #3
    b.ne Lrs_fin
Lrs_retry:
    add w28, w28, #1
    cmp w28, #4
    b.lo Lrs_try
Lrs_fin:
    add x0, sp, #0
    mov w1, #3
    bl _pm_buf_zero_free_n
    mov x0, x20
    bl _pm_auth_zero_cred
    mov x0, x20
    bl _free
    mov w0, w21
    b _pm_ep_28
Lrs_err0:
    mov w0, #-1
    b _pm_ep_28

.p2align 2
l_login_openrouter:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #496
    add x0, sp, #0
    mov w1, #4
    mov x2, #256
    bl _pm_buf_init_n
    add x0, sp, #96
    mov w1, #2
    bl l_sec_buf_init_n
    add x0, sp, #224
    add x1, sp, #272
    bl l_pkce_gen
    add x0, sp, #320
    bl l_gen_uuid_v4
    add x0, sp, #72
    mov w1, #OS_OR_CB_PFX
    add x2, sp, #320
    bl _pm_bcs_cstr
    mov w0, #0
    add x1, sp, #472
    mov x2, #0
    bl l_cb_host_port
    ldr x22, [sp, #472]
    mov x0, x22
    mov w1, #0
    add x2, sp, #144
    add x3, sp, #148
    add x4, sp, #368
    bl l_cb_start
    cbnz w0, Llor_err
    add x0, sp, #24
    mov x1, x22
    ldrh w2, [sp, #148]
    ldr x3, [sp, #(72 + OFF_BUF_DATA)]
    bl l_build_redir_uri
    add x0, sp, #0
    mov w1, #0
    mov w2, #OS_OR_BASE
    mov w3, #OS_OR_AUTH_P
    bl l_base_url_mode
    add x0, sp, #0
    mov w1, #0x3f
    bl _pm_buf_append_char
    str wzr, [sp, #372]
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_CB_URL
    ldr x3, [sp, #(24 + OFF_BUF_DATA)]
    bl l_form_add
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_CHAL
    add x3, sp, #272
    bl l_form_add
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_CHAL_M
    mov w3, #OS_P_S256
    bl l_form_add_id
    mov w9, #CB_FL_BARE_CODE
    strh w9, [sp, #(144 + OFF_CB_FLAGS)]
    ldr x9, [sp, #(72 + OFF_BUF_DATA)]
    str x9, [sp, #(144 + OFF_CB_PATH)]
    str xzr, [sp, #(144 + OFF_CB_STATE)]
    str xzr, [sp, #(144 + OFF_CB_PFX)]
    str x19, [sp, #(144 + OFF_CB_UI)]
    str x20, [sp, #(144 + OFF_CB_SIG)]
    movz x9, #0x0004, lsl #16
    movk x9, #0x93e0
    str x9, [sp, #(144 + OFF_CB_TIMEOUT)]
    add x9, sp, #48
    str x9, [sp, #(144 + OFF_CB_CODE)]
    str xzr, [sp, #(144 + OFF_CB_CID)]
    mov x0, x19
    ldr x1, [sp, #(0 + OFF_BUF_DATA)]
    add x2, sp, #144
    bl l_cb_show_and_wait
    mov w24, w0
    cbnz w24, Llor_fin
    add x0, sp, #0
    mov w1, #0
    mov w2, #OS_OR_BASE
    mov w3, #OS_OR_TOK_P
    bl l_base_url_mode
    add x0, sp, #96
    mov w1, #OS_J_OR0
    ldp x2, x3, [sp, #(48 + OFF_BUF_DATA)]
    bl _pm_bkvn
    add x0, sp, #96
    mov w1, #OS_J_OR1
    add x2, sp, #224
    bl _pm_bkv
    add x0, sp, #96
    mov w1, #OS_J_OR2
    bl _pm_bcs
    mov w0, #OS_HDR_ACCEPT
    bl _pm_sp
    str x0, [sp, #384]
    mov w0, #OS_HDR_JSON
    bl _pm_sp
    str x0, [sp, #392]
    str xzr, [sp, #400]
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #384
    ldp x2, x3, [sp, #(96 + OFF_BUF_DATA)]
    mov x4, x20
    add x5, sp, #120
    bl l_http_do_2xx
    mov w24, w0
    cbnz w24, Llor_fin
    add x0, sp, #416
    add x1, sp, #120
    bl l_json_parse_resp
    mov x25, x0
    cbz x25, Llor_err_a
    mov x0, x25
    mov w1, #OS_JK_KEY
    add x2, sp, #448
    bl l_jgs_ne
    cbz w0, Llor_err_a
    mov x0, x21
    bl _pm_auth_zero_cred
    mov w9, #2
    str w9, [x21, #OFF_AC_TYPE]
    movz x9, #0x001f, lsl #48
    movk x9, #0xffff, lsl #32
    movk x9, #0xffff, lsl #16
    movk x9, #0xffff
    str x9, [x21, #OFF_AC_EXPIRES]
    add x0, x21, #OFF_AC_KEY
    mov x1, #CAP_AC_KEY
    ldp x2, x3, [sp, #448]
    bl l_cred_copy_strict
    cbnz w0, Llor_long
    mov w24, #0
    b Llor_fin_a
Llor_long:
    mov x0, x21
    bl _pm_auth_zero_cred
    mov x0, x19
    mov w1, #OS_ST_TOKEN_LONG
    bl l_ui_status
Llor_err_a:
    mov w24, #-1
Llor_fin_a:
    add x0, sp, #416
    bl _pm_arena_zero_destroy
    b Llor_fin
Llor_err:
    mov w24, #-1
Llor_fin:
    add x0, sp, #224
    mov x1, #144
    bl _pm_zero
    add x0, sp, #0
    mov w1, #6
    bl _pm_buf_zero_free_n
    mov w0, w24
    b _pm_ep_28

.p2align 2
l_login_radius_browser:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #576
    add x0, sp, #0
    mov w1, #4
    mov x2, #256
    bl _pm_buf_init_n
    add x0, sp, #96
    mov w1, #2
    bl l_sec_buf_init_n
    add x0, sp, #0
    mov w1, #2
    mov w2, #0
    mov w3, #OS_RAD_DISC_P
    bl l_base_url_mode
    mov w0, #OS_HDR_ACCEPT
    bl _pm_sp
    str x0, [sp, #384]
    str xzr, [sp, #392]
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #384
    mov x2, #0
    mov x3, #0
    mov x4, x20
    add x5, sp, #120
    bl l_http_do_2xx
    mov w24, w0
    cbnz w24, Llrb_fin
    add x0, sp, #416
    add x1, sp, #120
    bl l_json_parse_resp
    mov x25, x0
    cbz x25, Llrb_err_a
    mov x0, x25
    mov w1, #OS_JK_AUTH_EP
    add x2, sp, #448
    bl l_jgs_ne
    cbz w0, Llrb_err_a
    add x0, sp, #72
    ldp x1, x2, [sp, #448]
    bl _pm_buf_append
    add x0, sp, #416
    bl _pm_arena_zero_destroy
    ldr x0, [sp, #(72 + OFF_BUF_DATA)]
    mov w1, #0
    bl l_url_is_trusted
    cbz w0, Llrb_bad_uri
    add x0, sp, #224
    add x1, sp, #272
    bl l_pkce_gen
    add x0, sp, #320
    bl l_gen_uuid_v4
    mov w0, #OS_TENV_PORT
    mov x1, #1456
    bl l_tov_u64
    mov w23, w0
    mov w0, #OS_LOOPBACK
    bl _pm_sp
    mov x22, x0
    mov w1, w23
    add x2, sp, #144
    add x3, sp, #148
    add x4, sp, #464
    bl l_cb_start
    cbz w0, Llrb_redir
    mov x0, x19
    mov w1, #OS_ST_PORT_BUSY
    bl l_ui_status
    b Llrb_err
Llrb_redir:
    mov w0, #OS_RAD_CB_PATH
    bl _pm_sp
    mov x3, x0
    add x0, sp, #24
    mov x1, x22
    ldrh w2, [sp, #148]
    bl l_build_redir_uri
    add x0, sp, #0
    bl _pm_buf_clear
    add x0, sp, #0
    ldp x1, x2, [sp, #(72 + OFF_BUF_DATA)]
    mov x9, #0
Llrb_cutq:
    cmp x9, x2
    b.hs Llrb_cutq_d
    ldrb w10, [x1, x9]
    cmp w10, #0x3f
    b.eq Llrb_cutq_d
    cmp w10, #0x23
    b.eq Llrb_cutq_d
    add x9, x9, #1
    b Llrb_cutq
Llrb_cutq_d:
    mov x2, x9
    bl _pm_buf_append
    add x0, sp, #0
    mov w1, #0x3f
    bl _pm_buf_append_char
    str wzr, [sp, #468]
    add x0, sp, #0
    add x1, sp, #468
    mov w2, #OS_P_RESP_TYPE
    mov w3, #OS_P_CODE
    bl l_form_add_id
    add x0, sp, #0
    add x1, sp, #468
    mov w2, #OS_P_CID
    mov w3, #OS_RAD_CID
    bl l_form_add_id
    add x0, sp, #0
    add x1, sp, #468
    mov w2, #OS_P_REDIR
    ldr x3, [sp, #(24 + OFF_BUF_DATA)]
    bl l_form_add
    add x0, sp, #0
    add x1, sp, #468
    mov w2, #OS_P_SCOPE
    mov w3, #OS_RAD_SCOPE
    bl l_form_add_id
    add x0, sp, #0
    add x1, sp, #468
    mov w2, #OS_P_CHAL
    add x3, sp, #272
    bl l_form_add
    add x0, sp, #0
    add x1, sp, #468
    mov w2, #OS_P_CHAL_M
    mov w3, #OS_P_S256
    bl l_form_add_id
    add x0, sp, #0
    add x1, sp, #468
    mov w2, #OS_P_HANDOFF
    mov w3, #OS_P_URL
    bl l_form_add_id
    add x0, sp, #0
    add x1, sp, #468
    mov w2, #OS_P_STATE
    add x3, sp, #320
    bl l_form_add
    mov w9, #CB_FL_BARE_CODE
    strh w9, [sp, #(144 + OFF_CB_FLAGS)]
    mov w0, #OS_RAD_CB_PATH
    bl _pm_sp
    str x0, [sp, #(144 + OFF_CB_PATH)]
    add x9, sp, #320
    str x9, [sp, #(144 + OFF_CB_STATE)]
    str xzr, [sp, #(144 + OFF_CB_PFX)]
    str x19, [sp, #(144 + OFF_CB_UI)]
    str x20, [sp, #(144 + OFF_CB_SIG)]
    movz x9, #0x000d, lsl #16
    movk x9, #0xbba0
    str x9, [sp, #(144 + OFF_CB_TIMEOUT)]
    add x9, sp, #48
    str x9, [sp, #(144 + OFF_CB_CODE)]
    str xzr, [sp, #(144 + OFF_CB_CID)]
    mov x0, x19
    ldr x1, [sp, #(0 + OFF_BUF_DATA)]
    add x2, sp, #144
    bl l_cb_show_and_wait
    mov w24, w0
    cbnz w24, Llrb_fin
    add x0, sp, #0
    mov w1, #2
    mov w2, #0
    mov w3, #OS_RAD_TOK_P
    bl l_base_url_mode
    str wzr, [sp, #468]
    add x0, sp, #96
    add x1, sp, #468
    mov w2, #OS_P_GRANT
    mov w3, #OS_P_GT_CODE
    bl l_form_add_id
    add x0, sp, #96
    add x1, sp, #468
    mov w2, #OS_P_CID
    mov w3, #OS_RAD_CID
    bl l_form_add_id
    add x0, sp, #96
    add x1, sp, #468
    mov w2, #OS_P_REDIR
    ldr x3, [sp, #(24 + OFF_BUF_DATA)]
    bl l_form_add
    add x0, sp, #96
    add x1, sp, #468
    mov w2, #OS_P_CODE
    ldr x3, [sp, #(48 + OFF_BUF_DATA)]
    bl l_form_add
    add x0, sp, #96
    add x1, sp, #468
    mov w2, #OS_P_VERIF
    add x3, sp, #224
    bl l_form_add
    add x0, sp, #384
    mov w1, #1
    bl l_hdrs_form
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #384
    ldp x2, x3, [sp, #(96 + OFF_BUF_DATA)]
    mov x4, x20
    add x5, sp, #120
    bl l_http_do_2xx
    mov w24, w0
    cbnz w24, Llrb_fin
    add x0, sp, #120
    mov x1, x21
    mov x2, x19
    mov x3, #0
    mov x4, #60000
    mov x5, #0
    mov w6, #2
    bl l_parse_std_token
    mov w24, w0
    b Llrb_fin
Llrb_bad_uri:
    mov x0, x19
    mov w1, #OS_ST_BAD_URI
    bl l_ui_status
    b Llrb_err
Llrb_err_a:
    add x0, sp, #416
    bl _pm_arena_zero_destroy
Llrb_err:
    mov w24, #-1
Llrb_fin:
    add x0, sp, #224
    mov x1, #144
    bl _pm_zero
    add x0, sp, #0
    mov w1, #6
    bl _pm_buf_zero_free_n
    mov w0, w24
    b _pm_ep_28

.globl _pm_oauth_login
.p2align 2
_pm_oauth_login:
    mov x9, x30
    bl _pm_pro_24m
    cbz x19, Loal_err
    cbz x22, Loal_err
    mov x0, x22
    bl _pm_auth_zero_cred
    bl _pm_str_ensure
    mov x0, x21
    bl l_is_aborted
    cbz w0, Loal_disp
    mov x0, x20
    mov w1, #OS_ST_CANCEL
    bl l_ui_status
    mov w0, #-2
    b _pm_ep_24
Loal_disp:
    mov x0, x19
    mov w1, #OS_PID_TBL
    bl _pm_cstr_table_match
    tbnz w0, #31, Loal_unsup
    mov w23, w0
    mov x0, x20
    mov x1, x21
    mov x2, x22
    cbz w23, Loal_codex
    cmp w23, #1
    b.eq Loal_cdev
    cmp w23, #4
    b.lo Loal_cgpt
    cmp w23, #7
    b.lo Loal_sdev
    b.eq Loal_or
    cmp w23, #8
    b.eq Loal_rad
    mov w3, #3
    bl l_login_std_device
    b _pm_ep_24
Loal_sdev:
    sub w3, w23, #4
    bl l_login_std_device
    b _pm_ep_24
Loal_codex:
    bl l_login_codex_browser
    b _pm_ep_24
Loal_cdev:
    bl l_login_codex_device
    b _pm_ep_24
Loal_cgpt:
    bl l_login_chatgpt
    b _pm_ep_24
Loal_or:
    bl l_login_openrouter
    b _pm_ep_24
Loal_rad:
    bl l_login_radius_browser
    b _pm_ep_24
Loal_unsup:
    mov x0, x20
    mov w1, #OS_ST_UNSUP
    bl l_ui_status
Loal_err:
    mov w0, #-1
    b _pm_ep_24

.globl _pm_oauth_refresh
.p2align 2
_pm_oauth_refresh:
    mov x2, #0
    b _pm_oauth_refresh_sig

.globl _pm_oauth_refresh_sig
.p2align 2
_pm_oauth_refresh_sig:
    mov x9, x30
    bl _pm_pro_24m
    cbz x19, Loar_err
    cbz x20, Loar_err
    bl _pm_str_ensure
    mov x0, x21
    bl l_is_aborted
    cbz w0, Loar_dl
    mov w0, #-2
    b _pm_ep_24
Loar_dl:
    mov w0, #OS_TENV_TIMEOUT
    mov w1, #15000
    bl l_tov_u64
    mov x22, x0
    bl _pm_now_ms
    add x22, x0, x22
    mov x0, x19
    mov w1, #OS_PID_TBL
    bl _pm_cstr_table_match
    tbnz w0, #31, Loar_err
    mov w23, w0
    mov x0, x20
    mov x1, x21
    mov x2, x22
    cmp w23, #2
    b.lo Loar_codex
    cmp w23, #4
    b.lo Loar_cgpt
    cmp w23, #6
    b.lo Loar_xk
    b.eq Loar_meta
    cmp w23, #7
    b.eq Loar_or
    mov w3, #4
    bl l_refresh_std
    b _pm_ep_24
Loar_codex:
    mov w3, #0
    bl l_refresh_std
    b _pm_ep_24
Loar_cgpt:
    mov w3, #1
    bl l_refresh_std
    b _pm_ep_24
Loar_xk:
    sub w3, w23, #2
    bl l_refresh_std
    b _pm_ep_24
Loar_meta:
    bl l_refresh_meta
    b _pm_ep_24
Loar_or:
    mov w0, #0
    b _pm_ep_24
Loar_err:
    mov w0, #-1
    b _pm_ep_24

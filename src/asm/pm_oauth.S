.include "pm_asm_abi.inc"
.include "pm_oauth_blob_z.inc"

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

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.globl _pm_oauth_test_override
.weak_definition _pm_oauth_test_override
.p2align 2
_pm_oauth_test_override:
    mov x0, #0
    ret

.p2align 2
l_ostr_ensure:
    adrp x17, Loauth_bss@PAGE
    add x17, x17, Loauth_bss@PAGEOFF
    ldar x16, [x17]
    cmp x16, #2
    b.eq Loe_done
    mov x16, #PM_OAUTH_BLOB_RAW_LEN
    adrp x15, Lpm_oauth_blob_z@PAGE
    add x15, x15, Lpm_oauth_blob_z@PAGEOFF
    mov x14, #PM_OAUTH_BLOB_Z_LEN
    b _pm_zlib_unpack_once
Loe_done:
    ret

.p2align 2
l_os:
    adrp x9, Loauth_bss@PAGE
    add x9, x9, Loauth_bss@PAGEOFF
    add x0, x9, w0, uxtw
    ret

.p2align 2
l_tov:
    mov x9, x30
    bl _pm_pro_20
    bl l_os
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
    bl l_os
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
l_buf_zero_free:
    mov x9, x30
    bl _pm_pro_20m
    ldr x0, [x19, #OFF_BUF_DATA]
    ldr x1, [x19, #OFF_BUF_CAP]
    cbz x0, Lbzf_fr
    cbz x1, Lbzf_fr
    bl _pm_zero
Lbzf_fr:
    mov x0, x19
    bl _pm_buf_free
    b _pm_ep_20

.p2align 2
l_arena_zero_destroy:
    mov x9, x30
    bl _pm_pro_20m
    ldr x0, [x19, #OFF_ARENA_BASE]
    ldr x1, [x19, #OFF_ARENA_CAP]
    cbz x0, Lazd_fr
    cbz x1, Lazd_fr
    bl _pm_zero
Lazd_fr:
    mov x0, x19
    bl _pm_arena_destroy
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
l_str_eq_c:
    mov x3, #0
Lseq_l:
    ldrb w4, [x2, x3]
    cbz w4, Lseq_e
    cmp x3, x1
    b.hs Lseq_n
    ldrb w5, [x0, x3]
    cmp w4, w5
    b.ne Lseq_n
    add x3, x3, #1
    b Lseq_l
Lseq_e:
    cmp x3, x1
    cset w0, eq
    ret
Lseq_n:
    mov w0, #0
    ret

.p2align 2
l_buf_strip_slash:
    ldp x8, x9, [x0, #OFF_BUF_DATA]
Lbss_l:
    cbz x9, Lbss_done
    sub x10, x9, #1
    ldrb w11, [x8, x10]
    cmp w11, #0x2f
    b.ne Lbss_done
    strb wzr, [x8, x10]
    mov x9, x10
    str x9, [x0, #OFF_BUF_LEN]
    b Lbss_l
Lbss_done:
    ret

.p2align 2
l_base_url:
    mov x9, x30
    bl _pm_pro_22m
    mov w0, w21
    bl l_tov
    cbnz x0, Lbu_app
    mov w0, w20
    bl l_os
Lbu_app:
    mov x1, x0
    mov x0, x19
    bl _pm_buf_append_cstr
    mov x0, x19
    bl l_buf_strip_slash
    b _pm_ep_22

.p2align 2
l_b64url_encode:
    mov x9, x30
    bl _pm_pro_24m
    mov w0, #OS_B64URL
    bl l_os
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
l_b64_val:
    sub w1, w0, #0x41
    cmp w1, #26
    b.lo Lb64v_r
    sub w1, w0, #0x61
    cmp w1, #26
    b.hs Lb64v_dig
    add w1, w1, #26
    b Lb64v_r
Lb64v_dig:
    sub w1, w0, #0x30
    cmp w1, #10
    b.hs Lb64v_sp
    add w1, w1, #52
    b Lb64v_r
Lb64v_sp:
    cmp w0, #0x2b
    b.eq Lb64v_62
    cmp w0, #0x2d
    b.eq Lb64v_62
    cmp w0, #0x2f
    b.eq Lb64v_63
    cmp w0, #0x5f
    b.eq Lb64v_63
    mov w0, #-1
    ret
Lb64v_62:
    mov w0, #62
    ret
Lb64v_63:
    mov w0, #63
    ret
Lb64v_r:
    mov w0, w1
    ret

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
    bl l_b64_val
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
    bl l_os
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
    bl l_os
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
l_is_unreserved:
    sub w1, w0, #0x41
    cmp w1, #26
    b.lo Liur_y
    sub w1, w0, #0x61
    cmp w1, #26
    b.lo Liur_y
    sub w1, w0, #0x30
    cmp w1, #10
    b.lo Liur_y
    cmp w0, #0x2d
    b.eq Liur_y
    cmp w0, #0x2e
    b.eq Liur_y
    cmp w0, #0x5f
    b.eq Liur_y
    cmp w0, #0x7e
    cset w0, eq
    ret
Liur_y:
    mov w0, #1
    ret

.p2align 2
l_url_encode:
    mov x9, x30
    bl _pm_pro_26m
    mov w0, #OS_HEX_HI
    bl l_os
    mov x23, x0
    mov x24, #0
Lue_l:
    cmp x24, x21
    b.hs Lue_done
    ldrb w25, [x20, x24]
    mov w0, w25
    bl l_is_unreserved
    cbz w0, Lue_pct
    mov x0, x19
    mov w1, w25
    bl _pm_buf_append_char
    b Lue_nx
Lue_pct:
    mov x0, x19
    mov w1, #0x25
    bl _pm_buf_append_char
    lsr w9, w25, #4
    ldrb w1, [x23, w9, uxtw]
    mov x0, x19
    bl _pm_buf_append_char
    and w9, w25, #15
    ldrb w1, [x23, w9, uxtw]
    mov x0, x19
    bl _pm_buf_append_char
Lue_nx:
    add x24, x24, #1
    b Lue_l
Lue_done:
    b _pm_ep_26

.p2align 2
l_form_add:
    mov x9, x30
    bl _pm_pro_24m
    ldr w9, [x20]
    mov w10, #1
    str w10, [x20]
    cbz w9, Lfa_k
    mov x0, x19
    mov w1, #0x26
    bl _pm_buf_append_char
Lfa_k:
    mov w0, w21
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _pm_buf_append_cstr
    mov x0, x19
    mov w1, #0x3d
    bl _pm_buf_append_char
    mov x0, x22
    bl _strlen
    mov x2, x0
    mov x0, x19
    mov x1, x22
    bl l_url_encode
    b _pm_ep_24

.p2align 2
l_hex_nibble:
    sub w1, w0, #0x30
    cmp w1, #10
    b.lo Lhn_r
    sub w1, w0, #0x41
    cmp w1, #6
    b.hs Lhn_lo
    add w1, w1, #10
    b Lhn_r
Lhn_lo:
    sub w1, w0, #0x61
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
    bl l_os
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
    bl l_os
    mov x22, x0
    bl _strlen
    mov x23, x0
    mov x24, #0
Lsht_skip:
    cmp x24, x20
    b.hs Lsht_no
    ldrb w9, [x19, x24]
    cmp w9, #0x20
    b.ls Lsht_s1
    b Lsht_tok
Lsht_s1:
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
l_sec_buf_init:
    mov x1, #SEC_BUF_INIT_CAP
    b _pm_buf_init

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
    bl l_os
    mov x21, x0
    bl _strlen
    add x9, x20, x0
    cmp x9, #1024
    b.hs Lgcd_fb
    add x10, sp, #128
    add x0, x10, x20
    mov x1, x21
    add x2, x0, #0
    mov x0, x21
    bl _strlen
    add x2, x0, #1
    add x10, sp, #128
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
    mov w23, #0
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
    b.ne Lgcd_gen_only
    mov w23, #1
    b Lgcd_gen
Lgcd_rd_open:
    mov w24, w0
    mov w0, w24
    add x1, sp, #2208
    bl _fstat
    cbnz w0, Lgcd_cl_ro
    ldr x25, [sp, #(2208 + OFF_STAT_SIZE)]
    cbnz x25, Lgcd_sz_nz
    mov w0, w24
    bl _close
    mov w23, #1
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
    mov x21, #0
    b Lgcd_gen_only
Lgcd_rdadv:
    add x22, x22, x0
    b Lgcd_rdl
Lgcd_rdeof:
    strb wzr, [x21, x22]
    mov w0, w24
    bl _close
    b Lgcd_parse
Lgcd_cl_ro:
    mov w0, w24
    bl _close
    b Lgcd_gen_only
Lgcd_parse:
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
    mov w0, #OS_K_DEVID
    bl l_os
    mov x1, x0
    mov x0, x24
    add x2, sp, #32
    bl _pm_json_get_str
    cbz w0, Lgcd_need_wr
    ldp x0, x1, [sp, #32]
    bl l_is_uuid
    cbz w0, Lgcd_need_wr
    mov x0, x19
    ldp x1, x2, [sp, #32]
    bl _memcpy
    strb wzr, [x19, #36]
    add x0, sp, #0
    bl _pm_arena_destroy
    mov x0, x21
    bl _free
    add x0, sp, #1152
    bl _pm_auth_unlock
    b _pm_ep_28
Lgcd_need_wr:
    mov w23, #1
    b Lgcd_gen_with_root
Lgcd_free_a:
    add x0, sp, #0
    bl _pm_arena_destroy
Lgcd_free_f:
    cbz x21, Lgcd_gen_only
    mov x0, x21
    bl _free
    mov x21, #0
Lgcd_gen_only:
    mov x0, x19
    bl l_gen_uuid_v4
    add x0, sp, #1152
    bl _pm_auth_unlock
    b _pm_ep_28
Lgcd_gen:
    mov x24, #0
Lgcd_gen_with_root:
    mov x0, x19
    bl l_gen_uuid_v4
    add x0, sp, #48
    mov x1, #512
    bl _pm_buf_init
    mov w0, #OS_J_OPEN
    bl l_os
    mov x1, x0
    add x0, sp, #48
    bl _pm_buf_append_cstr
    mov w25, #0
    cbz x24, Lgcd_emit_id
    ldr x26, [x24, #OFF_JVAL_OBJ_ENTRIES]
    ldr x27, [x24, #OFF_JVAL_OBJ_COUNT]
    mov x28, #0
Lgcd_el:
    cmp x28, x27
    b.hs Lgcd_emit_id
    add x9, x28, x28, lsl #1
    add x9, x26, x9, lsl #3
    str x9, [sp, #80]
    mov w0, #OS_K_DEVID
    bl l_os
    mov x2, x0
    ldr x9, [sp, #80]
    ldp x0, x1, [x9, #OFF_JKV_KEY]
    bl l_str_eq_c
    cbnz w0, Lgcd_enx
    cbz w25, Lgcd_ek0
    mov w0, #OS_J_SEP
    bl l_os
    mov x1, x0
    add x0, sp, #48
    bl _pm_buf_append_cstr
Lgcd_ek0:
    mov w0, #OS_J_IND2
    bl l_os
    mov x1, x0
    add x0, sp, #48
    bl _pm_buf_append_cstr
    ldr x9, [sp, #80]
    add x0, sp, #48
    ldp x1, x2, [x9, #OFF_JKV_KEY]
    bl _pm_buf_append_json_str
    mov w0, #OS_J_COL
    bl l_os
    mov x1, x0
    add x0, sp, #48
    bl _pm_buf_append_cstr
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
    mov w0, #OS_J_SEP
    bl l_os
    mov x1, x0
    add x0, sp, #48
    bl _pm_buf_append_cstr
Lgcd_id0:
    mov w0, #OS_J_DEVID_K
    bl l_os
    mov x1, x0
    add x0, sp, #48
    bl _pm_buf_append_cstr
    add x0, sp, #48
    mov x1, x19
    mov x2, #36
    bl _pm_buf_append_json_str
    mov w0, #OS_J_CLOSE
    bl l_os
    mov x1, x0
    add x0, sp, #48
    bl _pm_buf_append_cstr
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
    mov w0, #OS_TMP_FMT
    bl l_os
    mov x2, x0
    add x9, sp, #2368
    sub sp, sp, #32
    stp x9, x26, [sp, #0]
    str x27, [sp, #16]
    add x0, sp, #(3392 + 32)
    mov w1, #1088
    bl _snprintf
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
    cbz x24, Lgcd_noa
    add x0, sp, #0
    bl _pm_arena_destroy
Lgcd_noa:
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
    mov w0, #OS_HTTPS_PFX
    bl l_os
    mov x1, x0
    mov x0, x19
    mov x2, #8
    bl _strncmp
    cbz w0, Luit_yes
    cbnz w20, Luit_test_http
    mov w0, #OS_HTTP_PFX
    bl l_os
    mov x1, x0
    mov x0, x19
    mov x2, #7
    bl _strncmp
    cbz w0, Luit_yes
    b Luit_no
Luit_test_http:
    mov w0, #OS_TENV_BASE
    bl l_tov
    cbz x0, Luit_no
    mov w0, #OS_HTTP_LOOP
    bl l_os
    mov x1, x0
    mov x0, x19
    mov x2, #16
    bl _strncmp
    cbz w0, Luit_yes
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
    bl l_os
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
    bl l_os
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
    bl _pm_zero
    ldr x0, [x21, #OFF_BUF_DATA]
    bl _free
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
    mov w0, w20
    bl l_os
    mov x1, x0
    mov x0, x19
    mov x2, sp
    bl _pm_json_get_num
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
    mov w0, w20
    bl l_os
    mov x1, x0
    mov x0, x19
    mov x2, sp
    bl _pm_json_get_num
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
    mov w0, w20
    bl l_os
    mov x1, x0
    mov x0, x19
    mov x2, sp
    bl _pm_json_get_str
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
    mov w0, w24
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
    mov w9, #1
    str w9, [sp, #0]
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
    cbz x23, Lcbs_retm1
    str w25, [x23]
    b Lcbs_retm1
Lcbs_err:
    bl ___error
    ldr w25, [x0]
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
    bl l_os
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
    mov w0, #OS_ERR_DENIED
    bl l_os
    mov x2, x0
    mov x0, x20
    mov x1, x21
    bl l_str_eq_c
    cbnz w0, Lcre_den
    mov w0, #OS_ERR_ADENIED
    bl l_os
    mov x2, x0
    mov x0, x20
    mov x1, x21
    bl l_str_eq_c
    cbnz w0, Lcre_den
    mov x0, x19
    mov w1, #OS_ST_FAILED
    bl l_ui_status
    b _pm_ep_22
Lcre_den:
    mov x0, x19
    mov w1, #OS_ST_DENIED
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
    ldrb w9, [x24, #0]
    cmp w9, #0x47
    b.ne Lchc_404
    ldrb w9, [x24, #1]
    cmp w9, #0x45
    b.ne Lchc_404
    ldrb w9, [x24, #2]
    cmp w9, #0x54
    b.ne Lchc_404
    ldrb w9, [x24, #3]
    cmp w9, #0x20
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
    bl l_str_eq_c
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
    bl l_str_eq_c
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
    mov w0, w19
    mov w1, #OS_HTTP_400_BAD
    bl l_send_http_cstr
    add x0, sp, #16
    bl l_buf_zero_free
    mov w26, #-1
    b Lchc_fin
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
    mov w0, w19
    mov w1, #OS_HTTP_200
    bl l_send_http_cstr
    add x0, sp, #16
    bl l_buf_zero_free
    mov w26, #0
    b Lchc_fin
Lchc_400_state:
    mov w0, w19
    mov w1, #OS_HTTP_400_STATE
    bl l_send_http_cstr
    add x0, sp, #16
    bl l_buf_zero_free
    mov w26, #1
    b Lchc_fin
Lchc_400_bad:
    mov w0, w19
    mov w1, #OS_HTTP_400_BAD
    bl l_send_http_cstr
    add x0, sp, #16
    bl l_buf_zero_free
    mov w26, #1
    b Lchc_fin
Lchc_404:
    mov w0, w19
    mov w1, #OS_HTTP_404
    bl l_send_http_cstr
    mov w26, #1
    b Lchc_fin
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
    mov w0, #OS_HTTP_PFX
    bl l_os
    mov x1, x0
    mov x0, x19
    mov x2, #7
    bl _strncmp
    cbz w0, Lpm_url
    mov w0, #OS_HTTPS_PFX
    bl l_os
    mov x1, x0
    mov x0, x19
    mov x2, #8
    bl _strncmp
    cbz w0, Lpm_url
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
    bl l_str_eq_c
    cbz w0, Lpm_state_err
Lpm_hash_cp:
    ldr x0, [x20, #OFF_CB_CODE]
    bl _pm_buf_clear
    ldr x0, [x20, #OFF_CB_CODE]
    mov x1, x19
    mov x2, x23
    bl _pm_buf_append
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
    bl l_str_eq_c
    cbz w0, Lpm_state_err
    b Lpm_chk_clen
Lpm_bare:
    tst w22, #CB_FL_BARE_CODE
    b.eq Lpm_err_buf
    ldr x0, [x20, #OFF_CB_CODE]
    bl _pm_buf_clear
    ldr x0, [x20, #OFF_CB_CODE]
    mov x1, x19
    mov x2, x21
    bl _pm_buf_append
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
    b.lo Lpm_bad_url
    mov x0, x19
    mov x1, x23
    mov x2, x24
    bl _memcmp
    cbnz w0, Lpm_bad_url
    cmp x21, x24
    b.eq Lpm_bad_url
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
    bl l_str_eq_c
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
    bl l_buf_zero_free
    mov w0, #0
    b _pm_ep_28
Lpm_state_err:
    ldr x0, [x20, #OFF_CB_UI]
    mov w1, #OS_ST_STATE_ERR
    bl l_ui_status
    b Lpm_err_buf
Lpm_bad_url:
    ldr x0, [x20, #OFF_CB_UI]
    mov w1, #OS_ST_BAD_URL
    bl l_ui_status
Lpm_err_buf:
    add x0, sp, #0
    bl l_buf_zero_free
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
    mov w24, #-1
    b Lcbw_ret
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
    bl _pm_zero
    mov x0, x25
    bl _free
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
    cbz x9, Ldp_loop
    bl _pm_now_ms
    subs x9, x24, x0
    b.le Ldp_to
    cmp x22, x9
    csel x0, x22, x9, lo
    ldr x1, [x19, #OFF_DP_SIG]
    bl l_abortable_sleep
    cbnz w0, Ldp_ab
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
    bl l_sec_buf_init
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
    mov w0, #OS_CODEX_JWT_CLAIM
    bl l_os
    mov x1, x0
    mov x0, x27
    bl _pm_json_obj_get
    cbz x0, Lcea_err_a
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lcea_err_a
    mov x27, x0
    mov w0, #OS_CODEX_JWT_ACCT
    bl l_os
    mov x1, x0
    mov x0, x27
    add x2, sp, #56
    bl _pm_json_get_str
    cbz w0, Lcea_err_a
    ldp x9, x10, [sp, #56]
    cbz x10, Lcea_err_a
    mov x0, x21
    bl _pm_buf_clear
    mov x0, x21
    ldp x1, x2, [sp, #56]
    bl _pm_buf_append
    add x0, sp, #24
    bl l_arena_zero_destroy
    add x0, sp, #0
    bl l_buf_zero_free
    mov w0, #0
    b _pm_ep_28
Lcea_err_a:
    add x0, sp, #24
    bl l_arena_zero_destroy
Lcea_err_b:
    add x0, sp, #0
    bl l_buf_zero_free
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
    mov w0, #OS_JK_ACCESS
    bl l_os
    mov x1, x0
    mov x0, x23
    add x2, sp, #32
    bl _pm_json_get_str
    cbz w0, Lcpt_err_a
    ldr x9, [sp, #40]
    cbz x9, Lcpt_err_a
    mov w0, #OS_JK_REFRESH
    bl l_os
    mov x1, x0
    mov x0, x23
    add x2, sp, #48
    bl _pm_json_get_str
    cbz w0, Lcpt_err_a
    ldr x9, [sp, #56]
    cbz x9, Lcpt_err_a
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
    add x0, sp, #72
    bl l_buf_zero_free
    add x0, sp, #0
    bl l_arena_zero_destroy
    mov w0, #0
    b _pm_ep_28
Lcpt_long:
    mov x0, x20
    bl _pm_auth_zero_cred
    mov x0, x21
    mov w1, #OS_ST_TOKEN_LONG
    bl l_ui_status
Lcpt_err_b:
    add x0, sp, #72
    bl l_buf_zero_free
Lcpt_err_a:
    add x0, sp, #0
    bl l_arena_zero_destroy
    mov w0, #-1
    b _pm_ep_28

.p2align 2
l_codex_exchange:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #128
    mov x23, x4
    mov x24, x5
    add x0, sp, #0
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #24
    bl l_sec_buf_init
    add x0, sp, #48
    bl l_sec_buf_init
    add x0, sp, #0
    mov w1, #OS_OAI_BASE
    mov w2, #OS_TENV_BASE
    bl l_base_url
    mov w0, #OS_CODEX_TOK_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    str wzr, [sp, #96]
    mov w0, #OS_P_GT_CODE
    bl l_os
    mov x3, x0
    add x0, sp, #24
    add x1, sp, #96
    mov w2, #OS_P_GRANT
    bl l_form_add
    mov w0, #OS_CODEX_CID
    bl l_os
    mov x3, x0
    add x0, sp, #24
    add x1, sp, #96
    mov w2, #OS_P_CID
    bl l_form_add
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
    mov w0, #OS_HDR_FORM
    bl l_os
    str x0, [sp, #72]
    str xzr, [sp, #80]
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #72
    ldp x2, x3, [sp, #(24 + OFF_BUF_DATA)]
    mov x4, x22
    add x5, sp, #48
    add x6, sp, #88
    bl l_http_do
    mov w25, w0
    cbnz w25, Lce_fin
    ldr x9, [sp, #88]
    cmp x9, #200
    b.lt Lce_err
    cmp x9, #300
    b.ge Lce_err
    add x0, sp, #48
    mov x1, x24
    mov x2, x23
    bl l_codex_parse_token
    mov w25, w0
    b Lce_fin
Lce_err:
    mov w25, #-1
Lce_fin:
    add x0, sp, #48
    bl l_buf_zero_free
    add x0, sp, #24
    bl l_buf_zero_free
    add x0, sp, #0
    bl l_buf_zero_free
    mov w0, w25
    b _pm_ep_28

.p2align 2
l_login_codex_browser:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #400
    add x0, sp, #0
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #24
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #48
    mov x1, #128
    bl _pm_buf_init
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
    mov w0, #OS_ENV_CB_HOST
    bl l_os
    bl _getenv
    mov x22, x0
    cbz x22, Llcb_defh
    ldrb w9, [x22]
    cbnz w9, Llcb_port
Llcb_defh:
    mov w0, #OS_LOOPBACK
    bl l_os
    mov x22, x0
Llcb_port:
    mov w0, #OS_TENV_PORT
    bl l_tov
    mov w23, #1455
    cbz x0, Llcb_bind
    mov x1, #0
    mov w2, #10
    bl _strtoull
    mov w23, w0
Llcb_bind:
    mov x0, x22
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
    mov w0, #OS_HTTP_PFX
    bl l_os
    mov x1, x0
    add x0, sp, #24
    bl _pm_buf_append_cstr
    mov w0, #OS_LOCALHOST
    bl l_os
    mov x1, x0
    add x0, sp, #24
    bl _pm_buf_append_cstr
    add x0, sp, #24
    mov w1, #0x3a
    bl _pm_buf_append_char
    ldrh w1, [sp, #76]
    add x0, sp, #24
    bl _pm_buf_append_u64
    mov w0, #OS_CODEX_CB_PATH
    bl l_os
    mov x1, x0
    add x0, sp, #24
    bl _pm_buf_append_cstr
    add x0, sp, #0
    mov w1, #OS_OAI_BASE
    mov w2, #OS_TENV_BASE
    bl l_base_url
    mov w0, #OS_CODEX_AUTH_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    add x0, sp, #0
    mov w1, #0x3f
    bl _pm_buf_append_char
    str wzr, [sp, #372]
    mov w0, #OS_P_CODE
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_RESP_TYPE
    bl l_form_add
    mov w0, #OS_CODEX_CID
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_CID
    bl l_form_add
    ldr x3, [sp, #(24 + OFF_BUF_DATA)]
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_REDIR
    bl l_form_add
    mov w0, #OS_CODEX_SCOPE
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_SCOPE
    bl l_form_add
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_CHAL
    add x3, sp, #240
    bl l_form_add
    mov w0, #OS_P_S256
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_CHAL_M
    bl l_form_add
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_STATE
    add x3, sp, #304
    bl l_form_add
    mov w0, #OS_P_TRUE
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_ID_ORG
    bl l_form_add
    mov w0, #OS_P_TRUE
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_CODEX_SIMP
    bl l_form_add
    mov w0, #OS_ORIGINATOR
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_ORIG
    bl l_form_add
    mov x0, x19
    ldr x1, [sp, #(0 + OFF_BUF_DATA)]
    mov x2, #0
    bl l_ui_show
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    bl l_open_browser
    mov x0, x19
    mov w1, #OS_ST_WAIT
    bl l_ui_status
    mov w9, #(CB_FL_BARE_CODE | CB_FL_HASH_STATE)
    strh w9, [sp, #(72 + OFF_CB_FLAGS)]
    mov w0, #OS_CODEX_CB_PATH
    bl l_os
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
    add x0, sp, #72
    bl l_cb_wait
    mov w24, w0
    ldr w0, [sp, #72]
    tbnz w0, #31, Llcb_nocl
    bl _close
Llcb_nocl:
    cbnz w24, Llcb_fin
    mov x0, x19
    mov w1, #OS_ST_EXCH
    bl l_ui_status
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
    add x0, sp, #48
    bl l_buf_zero_free
    add x0, sp, #24
    bl l_buf_zero_free
    add x0, sp, #0
    bl l_buf_zero_free
    mov w0, w24
    b _pm_ep_28

.p2align 2
l_codex_dev_poll_cb:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #144
    add x0, sp, #0
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #24
    mov x1, #256
    bl _pm_buf_init
    mov w0, #OS_J_DAI0
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    ldr x21, [x19, #OFF_CDP_DAI]
    mov x0, x21
    bl _strlen
    mov x2, x0
    add x0, sp, #0
    mov x1, x21
    bl _pm_buf_append_json_str
    mov w0, #OS_J_UC
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    ldr x21, [x19, #OFF_CDP_UC]
    mov x0, x21
    bl _strlen
    mov x2, x0
    add x0, sp, #0
    mov x1, x21
    bl _pm_buf_append_json_str
    add x0, sp, #0
    mov w1, #0x7d
    bl _pm_buf_append_char
    mov w0, #OS_HDR_JSON
    bl l_os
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
    cmp x23, #200
    b.lt Lcdpc_chk_pend
    cmp x23, #300
    b.ge Lcdpc_chk_pend
    add x0, sp, #72
    add x1, sp, #24
    bl l_json_parse_resp
    mov x24, x0
    cbz x24, Lcdpc_err_a
    mov w0, #OS_JK_AUTH_CODE
    bl l_os
    mov x1, x0
    mov x0, x24
    add x2, sp, #104
    bl _pm_json_get_str
    cbz w0, Lcdpc_err_a
    ldr x9, [sp, #112]
    cbz x9, Lcdpc_err_a
    mov w0, #OS_JK_CODE_VERIF
    bl l_os
    mov x1, x0
    mov x0, x24
    add x2, sp, #120
    bl _pm_json_get_str
    cbz w0, Lcdpc_err_a
    ldr x9, [sp, #128]
    cbz x9, Lcdpc_err_a
    ldr x0, [x19, #OFF_CDP_CODE]
    bl _pm_buf_clear
    ldr x0, [x19, #OFF_CDP_CODE]
    ldp x1, x2, [sp, #104]
    bl _pm_buf_append
    ldr x0, [x19, #OFF_CDP_VERIF]
    bl _pm_buf_clear
    ldr x0, [x19, #OFF_CDP_VERIF]
    ldp x1, x2, [sp, #120]
    bl _pm_buf_append
    add x0, sp, #72
    bl l_arena_zero_destroy
    mov w22, #0
    b Lcdpc_fin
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
    mov w0, #OS_JK_ERROR
    bl l_os
    mov x1, x0
    mov x0, x24
    bl _pm_json_obj_get
    cbz x0, Lcdpc_err_a
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #3
    b.eq Lcdpc_estr
    cmp w9, #5
    b.ne Lcdpc_err_a
    mov x24, x0
    mov w0, #OS_JK_CODE
    bl l_os
    mov x1, x0
    mov x0, x24
    add x2, sp, #104
    bl _pm_json_get_str
    cbz w0, Lcdpc_err_a
    ldp x25, x26, [sp, #104]
    b Lcdpc_ecmp
Lcdpc_estr:
    ldp x25, x26, [x0, #OFF_JVAL_STR]
Lcdpc_ecmp:
    mov w0, #OS_ERR_CODEX_PEND
    bl l_os
    mov x2, x0
    mov x0, x25
    mov x1, x26
    bl l_str_eq_c
    cbnz w0, Lcdpc_pend_a
    mov w0, #OS_ERR_SLOW
    bl l_os
    mov x2, x0
    mov x0, x25
    mov x1, x26
    bl l_str_eq_c
    cbnz w0, Lcdpc_slow_a
Lcdpc_err_a:
    add x0, sp, #72
    bl l_arena_zero_destroy
    mov w22, #-1
    b Lcdpc_fin
Lcdpc_pend_a:
    add x0, sp, #72
    bl l_arena_zero_destroy
Lcdpc_pend:
    mov w22, #1
    b Lcdpc_fin
Lcdpc_slow_a:
    add x0, sp, #72
    bl l_arena_zero_destroy
    mov w22, #2
Lcdpc_fin:
    add x0, sp, #24
    bl l_buf_zero_free
    add x0, sp, #0
    bl l_buf_zero_free
    mov w0, w22
    b _pm_ep_28

.p2align 2
l_login_codex_device:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #400
    add x0, sp, #0
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #24
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #48
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #72
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #96
    mov x1, #64
    bl _pm_buf_init
    add x0, sp, #120
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #144
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #0
    mov w1, #OS_OAI_BASE
    mov w2, #OS_TENV_BASE
    bl l_base_url
    mov w0, #OS_CODEX_DEV_UC_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    mov w0, #OS_J_CID0
    bl l_os
    mov x1, x0
    add x0, sp, #24
    bl _pm_buf_append_cstr
    mov w0, #OS_CODEX_CID
    bl l_os
    mov x22, x0
    bl _strlen
    mov x2, x0
    add x0, sp, #24
    mov x1, x22
    bl _pm_buf_append_json_str
    add x0, sp, #24
    mov w1, #0x7d
    bl _pm_buf_append_char
    mov w0, #OS_HDR_JSON
    bl l_os
    str x0, [sp, #168]
    str xzr, [sp, #176]
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #168
    ldp x2, x3, [sp, #(24 + OFF_BUF_DATA)]
    mov x4, x20
    add x5, sp, #48
    add x6, sp, #184
    bl l_http_do
    mov w22, w0
    cbnz w22, Llcd_fin
    ldr x9, [sp, #184]
    cmp x9, #200
    b.lt Llcd_err
    cmp x9, #300
    b.ge Llcd_err
    add x0, sp, #192
    add x1, sp, #48
    bl l_json_parse_resp
    mov x23, x0
    cbz x23, Llcd_err_a
    mov w0, #OS_JK_DEV_AUTH_ID
    bl l_os
    mov x1, x0
    mov x0, x23
    add x2, sp, #224
    bl _pm_json_get_str
    cbz w0, Llcd_err_a
    ldr x9, [sp, #232]
    cbz x9, Llcd_err_a
    mov w0, #OS_JK_USER_CODE
    bl l_os
    mov x1, x0
    mov x0, x23
    add x2, sp, #240
    bl _pm_json_get_str
    cbz w0, Llcd_err_a
    ldr x9, [sp, #248]
    cbz x9, Llcd_err_a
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
    bl l_arena_zero_destroy
    add x0, sp, #0
    bl _pm_buf_clear
    add x0, sp, #0
    mov w1, #OS_OAI_BASE
    mov w2, #OS_TENV_BASE
    bl l_base_url
    mov w0, #OS_CODEX_DEV_VR_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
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
    bl _pm_buf_clear
    add x0, sp, #0
    mov w1, #OS_OAI_BASE
    mov w2, #OS_TENV_BASE
    bl l_base_url
    mov w0, #OS_CODEX_DEV_TK_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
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
    bl _pm_buf_clear
    add x0, sp, #0
    mov w1, #OS_OAI_BASE
    mov w2, #OS_TENV_BASE
    bl l_base_url
    mov w0, #OS_CODEX_DEV_RD_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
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
    bl l_arena_zero_destroy
Llcd_err:
    mov w22, #-1
Llcd_fin:
    add x0, sp, #144
    bl l_buf_zero_free
    add x0, sp, #120
    bl l_buf_zero_free
    add x0, sp, #96
    bl l_buf_zero_free
    add x0, sp, #72
    bl l_buf_zero_free
    add x0, sp, #48
    bl l_buf_zero_free
    add x0, sp, #24
    bl l_buf_zero_free
    add x0, sp, #0
    bl l_buf_zero_free
    mov w0, w22
    b _pm_ep_28

.p2align 2
l_refresh_codex:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #112
    mov x23, x20
    mov x24, x21
    mov w9, #OFF_AC_REFRESH
    ldrb w9, [x19, x9]
    cbz w9, Lrcx_err0
    mov x0, #1
    mov x1, #SZ_PM_AUTH_CRED
    bl _calloc
    mov x20, x0
    cbz x20, Lrcx_err0
    add x0, sp, #0
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #24
    bl l_sec_buf_init
    add x0, sp, #48
    bl l_sec_buf_init
    add x0, sp, #0
    mov w1, #OS_OAI_BASE
    mov w2, #OS_TENV_BASE
    bl l_base_url
    mov w0, #OS_CODEX_TOK_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    str wzr, [sp, #96]
    mov w0, #OS_P_GT_REF
    bl l_os
    mov x3, x0
    add x0, sp, #24
    add x1, sp, #96
    mov w2, #OS_P_GRANT
    bl l_form_add
    mov w9, #OFF_AC_REFRESH
    add x3, x19, x9
    add x0, sp, #24
    add x1, sp, #96
    mov w2, #OS_P_GT_REF
    bl l_form_add
    mov w0, #OS_CODEX_CID
    bl l_os
    mov x3, x0
    add x0, sp, #24
    add x1, sp, #96
    mov w2, #OS_P_CID
    bl l_form_add
    mov w0, #OS_HDR_FORM
    bl l_os
    str x0, [sp, #72]
    str xzr, [sp, #80]
    bl _pm_now_ms
    subs x7, x24, x0
    b.le Lrcx_err
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #72
    ldp x2, x3, [sp, #(24 + OFF_BUF_DATA)]
    mov x4, x23
    add x5, sp, #48
    add x6, sp, #88
    bl l_http_do_to
    mov w21, w0
    cbnz w21, Lrcx_fin
    ldr x9, [sp, #88]
    cmp x9, #200
    b.lt Lrcx_err
    cmp x9, #300
    b.ge Lrcx_err
    add x0, sp, #48
    mov x1, x20
    mov x2, #0
    bl l_codex_parse_token
    mov w21, w0
    cbnz w21, Lrcx_fin
    mov x0, x19
    mov x1, x20
    mov x2, #SZ_PM_AUTH_CRED
    bl _memcpy
    b Lrcx_fin
Lrcx_err:
    mov w21, #-1
Lrcx_fin:
    add x0, sp, #48
    bl l_buf_zero_free
    add x0, sp, #24
    bl l_buf_zero_free
    add x0, sp, #0
    bl l_buf_zero_free
    mov x0, x20
    bl _pm_auth_zero_cred
    mov x0, x20
    bl _free
    mov w0, w21
    b _pm_ep_28
Lrcx_err0:
    mov w0, #-1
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
    mov w0, #OS_JK_ID_TOKEN
    bl l_os
    mov x1, x0
    mov x0, x24
    add x2, sp, #32
    bl _pm_json_get_str
    cbz w0, Lcgpt_err
    ldr x9, [sp, #40]
    cbz x9, Lcgpt_err
Lcgpt_acc:
    mov w0, #OS_JK_ACCESS
    bl l_os
    mov x1, x0
    mov x0, x24
    add x2, sp, #32
    bl _pm_json_get_str
    cbz w0, Lcgpt_err
    ldr x9, [sp, #40]
    cbz x9, Lcgpt_err
    mov w0, #OS_JK_REFRESH
    bl l_os
    mov x1, x0
    mov x0, x24
    add x2, sp, #48
    bl _pm_json_get_str
    cbz w0, Lcgpt_err
    ldr x9, [sp, #56]
    cbz x9, Lcgpt_err
    mov w0, #OS_JK_SCOPE
    bl l_os
    mov x1, x0
    mov x0, x24
    add x2, sp, #64
    bl _pm_json_get_str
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
    add x0, sp, #0
    bl l_arena_zero_destroy
    mov w0, #0
    b _pm_ep_28
Lcgpt_long:
    mov x0, x22
    bl _pm_auth_zero_cred
    mov x0, x23
    mov w1, #OS_ST_TOKEN_LONG
    bl l_ui_status
Lcgpt_err:
    add x0, sp, #0
    bl l_arena_zero_destroy
    mov w0, #-1
    b _pm_ep_28

.p2align 2
l_login_chatgpt:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #624
    add x0, sp, #0
    mov x1, #384
    bl _pm_buf_init
    add x0, sp, #24
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #48
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #72
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #96
    bl l_sec_buf_init
    add x0, sp, #120
    bl l_sec_buf_init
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
    bl l_os
    mov x1, x0
    add x0, sp, #448
    mov x2, #9
    bl _memcpy
    add x0, sp, #457
    bl l_get_or_create_device_id
    mov w0, #OS_ENV_CB_HOST
    bl l_os
    bl _getenv
    mov x22, x0
    cbz x22, Llcg_defh
    ldrb w9, [x22]
    cbnz w9, Llcg_port
Llcg_defh:
    mov w0, #OS_LOOPBACK
    bl l_os
    mov x22, x0
Llcg_port:
    mov w0, #OS_TENV_PORT
    bl l_tov
    mov w23, #1455
    cbz x0, Llcg_bind
    mov x1, #0
    mov w2, #10
    bl _strtoull
    mov w23, w0
Llcg_bind:
    mov x0, x22
    mov w1, w23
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
    mov w0, #OS_HTTP_PFX
    bl l_os
    mov x1, x0
    add x0, sp, #24
    bl _pm_buf_append_cstr
    mov w0, #OS_LOOPBACK
    bl l_os
    mov x1, x0
    add x0, sp, #24
    bl _pm_buf_append_cstr
    add x0, sp, #24
    mov w1, #0x3a
    bl _pm_buf_append_char
    ldrh w1, [sp, #148]
    add x0, sp, #24
    bl _pm_buf_append_u64
    mov w0, #OS_CODEX_CB_PATH
    bl l_os
    mov x1, x0
    add x0, sp, #24
    bl _pm_buf_append_cstr
    add x0, sp, #0
    mov w1, #OS_OAI_BASE
    mov w2, #OS_TENV_BASE
    bl l_base_url
    mov w0, #OS_CGPT_AUTH_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    add x0, sp, #0
    mov w1, #0x3f
    bl _pm_buf_append_char
    str wzr, [sp, #516]
    mov w0, #OS_CGPT_CID
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_CID
    bl l_form_add
    mov w0, #OS_ORIGINATOR
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_AGENT_HINT
    bl l_form_add
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_HOST_ID
    add x3, sp, #448
    bl l_form_add
    mov w0, #OS_P_CODE
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_RESP_TYPE
    bl l_form_add
    ldr x3, [sp, #(24 + OFF_BUF_DATA)]
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_REDIR
    bl l_form_add
    mov w0, #OS_CGPT_RES
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_RES
    bl l_form_add
    mov w0, #OS_CGPT_SCOPE
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_SCOPE
    bl l_form_add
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
    mov w0, #OS_P_S256
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_CHAL_M
    bl l_form_add
    add x0, sp, #0
    add x1, sp, #516
    mov w2, #OS_P_NONCE
    add x3, sp, #400
    bl l_form_add
    mov x0, x19
    ldr x1, [sp, #(0 + OFF_BUF_DATA)]
    mov x2, #0
    bl l_ui_show
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    bl l_open_browser
    mov x0, x19
    mov w1, #OS_ST_WAIT
    bl l_ui_status
    mov w9, #(CB_FL_REQ_CID | CB_FL_STRICT_PFX)
    strh w9, [sp, #(144 + OFF_CB_FLAGS)]
    mov w0, #OS_CODEX_CB_PATH
    bl l_os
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
    add x0, sp, #144
    bl l_cb_wait
    mov w24, w0
    ldr w0, [sp, #144]
    tbnz w0, #31, Llcg_nocl
    bl _close
Llcg_nocl:
    cbnz w24, Llcg_fin
    mov x0, x19
    mov w1, #OS_ST_EXCH
    bl l_ui_status
    add x0, sp, #0
    bl _pm_buf_clear
    add x0, sp, #0
    mov w1, #OS_OAI_BASE
    mov w2, #OS_TENV_BASE
    bl l_base_url
    mov w0, #OS_CGPT_TOK_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    str wzr, [sp, #516]
    mov w0, #OS_P_GT_CODE
    bl l_os
    mov x3, x0
    add x0, sp, #96
    add x1, sp, #516
    mov w2, #OS_P_GRANT
    bl l_form_add
    ldr x3, [sp, #(72 + OFF_BUF_DATA)]
    add x0, sp, #96
    add x1, sp, #516
    mov w2, #OS_P_CID
    bl l_form_add
    ldr x3, [sp, #(48 + OFF_BUF_DATA)]
    add x0, sp, #96
    add x1, sp, #516
    mov w2, #OS_P_CODE
    bl l_form_add
    add x0, sp, #96
    add x1, sp, #516
    mov w2, #OS_P_VERIF
    add x3, sp, #224
    bl l_form_add
    ldr x3, [sp, #(24 + OFF_BUF_DATA)]
    add x0, sp, #96
    add x1, sp, #516
    mov w2, #OS_P_REDIR
    bl l_form_add
    mov w0, #OS_CGPT_RES
    bl l_os
    mov x3, x0
    add x0, sp, #96
    add x1, sp, #516
    mov w2, #OS_P_RES
    bl l_form_add
    mov w0, #OS_HDR_ACCEPT
    bl l_os
    str x0, [sp, #528]
    mov w0, #OS_HDR_FORM
    bl l_os
    str x0, [sp, #536]
    str xzr, [sp, #544]
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #528
    ldp x2, x3, [sp, #(96 + OFF_BUF_DATA)]
    mov x4, x20
    add x5, sp, #120
    add x6, sp, #552
    bl l_http_do
    mov w24, w0
    cbnz w24, Llcg_fin
    ldr x9, [sp, #552]
    cmp x9, #200
    b.lt Llcg_err
    cmp x9, #300
    b.ge Llcg_err
    add x0, sp, #120
    ldr x1, [sp, #(72 + OFF_BUF_DATA)]
    mov w2, #1
    mov x3, x21
    mov x4, x19
    bl l_chatgpt_parse_token
    mov w24, w0
    b Llcg_fin
Llcg_err:
    mov w24, #-1
Llcg_fin:
    add x0, sp, #224
    mov x1, #288
    bl _pm_zero
    add x0, sp, #120
    bl l_buf_zero_free
    add x0, sp, #96
    bl l_buf_zero_free
    add x0, sp, #72
    bl l_buf_zero_free
    add x0, sp, #48
    bl l_buf_zero_free
    add x0, sp, #24
    bl l_buf_zero_free
    add x0, sp, #0
    bl l_buf_zero_free
    mov w0, w24
    b _pm_ep_28

.p2align 2
l_refresh_chatgpt:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #128
    mov x23, x20
    mov x24, x21
    mov w9, #OFF_AC_REFRESH
    ldrb w9, [x19, x9]
    cbz w9, Lrcg_err0
    mov w9, #OFF_AC_EXTRA_ID
    ldrb w9, [x19, x9]
    cbz w9, Lrcg_err0
    mov x0, #1
    mov x1, #SZ_PM_AUTH_CRED
    bl _calloc
    mov x20, x0
    cbz x20, Lrcg_err0
    add x0, sp, #0
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #24
    bl l_sec_buf_init
    add x0, sp, #48
    bl l_sec_buf_init
    add x0, sp, #0
    mov w1, #OS_OAI_BASE
    mov w2, #OS_TENV_BASE
    bl l_base_url
    mov w0, #OS_CGPT_TOK_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    str wzr, [sp, #104]
    mov w0, #OS_P_GT_REF
    bl l_os
    mov x3, x0
    add x0, sp, #24
    add x1, sp, #104
    mov w2, #OS_P_GRANT
    bl l_form_add
    mov w9, #OFF_AC_EXTRA_ID
    add x3, x19, x9
    add x0, sp, #24
    add x1, sp, #104
    mov w2, #OS_P_CID
    bl l_form_add
    mov w9, #OFF_AC_REFRESH
    add x3, x19, x9
    add x0, sp, #24
    add x1, sp, #104
    mov w2, #OS_P_GT_REF
    bl l_form_add
    mov w0, #OS_CGPT_RES
    bl l_os
    mov x3, x0
    add x0, sp, #24
    add x1, sp, #104
    mov w2, #OS_P_RES
    bl l_form_add
    mov w0, #OS_HDR_ACCEPT
    bl l_os
    str x0, [sp, #72]
    mov w0, #OS_HDR_FORM
    bl l_os
    str x0, [sp, #80]
    str xzr, [sp, #88]
    bl _pm_now_ms
    subs x7, x24, x0
    b.le Lrcg_err
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #72
    ldp x2, x3, [sp, #(24 + OFF_BUF_DATA)]
    mov x4, x23
    add x5, sp, #48
    add x6, sp, #96
    bl l_http_do_to
    mov w21, w0
    cbnz w21, Lrcg_fin
    ldr x9, [sp, #96]
    cmp x9, #200
    b.lt Lrcg_err
    cmp x9, #300
    b.ge Lrcg_err
    add x0, sp, #48
    mov w9, #OFF_AC_EXTRA_ID
    add x1, x19, x9
    mov w2, #0
    mov x3, x20
    mov x4, #0
    bl l_chatgpt_parse_token
    mov w21, w0
    cbnz w21, Lrcg_fin
    mov x0, x19
    mov x1, x20
    mov x2, #SZ_PM_AUTH_CRED
    bl _memcpy
    b Lrcg_fin
Lrcg_err:
    mov w21, #-1
Lrcg_fin:
    add x0, sp, #48
    bl l_buf_zero_free
    add x0, sp, #24
    bl l_buf_zero_free
    add x0, sp, #0
    bl l_buf_zero_free
    mov x0, x20
    bl _pm_auth_zero_cred
    mov x0, x20
    bl _free
    mov w0, w21
    b _pm_ep_28
Lrcg_err0:
    mov w0, #-1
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
    mov w0, #OS_JK_ACCESS
    bl l_os
    mov x1, x0
    mov x0, x26
    add x2, sp, #32
    bl _pm_json_get_str
    cbz w0, Lpst_err
    ldr x9, [sp, #40]
    cbz x9, Lpst_err
    mov w0, #OS_JK_REFRESH
    bl l_os
    mov x1, x0
    mov x0, x26
    add x2, sp, #48
    bl _pm_json_get_str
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
    mov w0, #OS_JK_EXPIRES
    bl l_os
    mov x1, x0
    mov x0, x26
    bl _pm_json_obj_get
    cbnz x0, Lpst_err
    mov x9, #3600
    str x9, [sp, #64]
Lpst_scope:
    stp xzr, xzr, [sp, #80]
    tst w25, #2
    b.eq Lpst_fill
    mov w0, #OS_JK_SCOPE
    bl l_os
    mov x1, x0
    mov x0, x26
    add x2, sp, #80
    bl _pm_json_get_str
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
    add x0, sp, #0
    bl l_arena_zero_destroy
    mov w0, #0
    b _pm_ep_28
Lpst_long:
    mov x0, x20
    bl _pm_auth_zero_cred
    mov x0, x21
    mov w1, #OS_ST_TOKEN_LONG
    bl l_ui_status
Lpst_err:
    add x0, sp, #0
    bl l_arena_zero_destroy
    mov w0, #-1
    b _pm_ep_28

.p2align 2
l_std_dev_poll_cb:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #160
    add x0, sp, #0
    bl l_sec_buf_init
    add x0, sp, #24
    bl l_sec_buf_init
    str wzr, [sp, #80]
    mov w0, #OS_P_GT_DEV
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #80
    mov w2, #OS_P_GRANT
    bl l_form_add
    ldr x3, [x19, #OFF_SDP_CID]
    add x0, sp, #0
    add x1, sp, #80
    mov w2, #OS_P_CID
    bl l_form_add
    ldr x3, [x19, #OFF_SDP_DCODE]
    add x0, sp, #0
    add x1, sp, #80
    mov w2, #OS_P_DEV_CODE
    bl l_form_add
    mov w0, #OS_HDR_ACCEPT
    bl l_os
    str x0, [sp, #48]
    mov w0, #OS_HDR_FORM
    bl l_os
    str x0, [sp, #56]
    str xzr, [sp, #64]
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
    cmp x22, #200
    b.lt Lsdpc_err_parse
    cmp x22, #300
    b.ge Lsdpc_err_parse
    cmp w23, #2
    b.ne Lsdpc_chk_kimi200
    add x0, sp, #88
    add x1, sp, #24
    bl l_json_parse_resp
    mov x24, x0
    cbz x24, Lsdpc_err_a
    mov w0, #OS_JK_ACCESS
    bl l_os
    mov x1, x0
    mov x0, x24
    add x2, sp, #120
    bl _pm_json_get_str
    cbz w0, Lsdpc_200_to_err
    ldr x9, [sp, #128]
    cbz x9, Lsdpc_200_to_err
    ldr x0, [x19, #OFF_SDP_IDTOK]
    bl _pm_buf_clear
    ldr x0, [x19, #OFF_SDP_IDTOK]
    ldp x1, x2, [sp, #120]
    bl _pm_buf_append
    add x0, sp, #88
    bl l_arena_zero_destroy
    mov w21, #0
    b Lsdpc_fin
Lsdpc_chk_kimi200:
    cmp w23, #1
    b.ne Lsdpc_std_tok
    add x0, sp, #88
    add x1, sp, #24
    bl l_json_parse_resp
    mov x24, x0
    cbz x24, Lsdpc_err_a
    mov w0, #OS_JK_ACCESS
    bl l_os
    mov x1, x0
    mov x0, x24
    add x2, sp, #120
    bl _pm_json_get_str
    cbz w0, Lsdpc_200_to_err
    ldr x9, [sp, #128]
    cbz x9, Lsdpc_200_to_err
    add x0, sp, #88
    bl l_arena_zero_destroy
    b Lsdpc_std_tok
Lsdpc_200_to_err:
    add x0, sp, #88
    bl l_arena_zero_destroy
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
    mov w0, #OS_JK_ERROR
    bl l_os
    mov x1, x0
    mov x0, x24
    add x2, sp, #120
    bl _pm_json_get_str
    cbz w0, Lsdpc_err_a
    mov w0, #OS_ERR_PEND
    bl l_os
    mov x2, x0
    ldp x0, x1, [sp, #120]
    bl l_str_eq_c
    cbnz w0, Lsdpc_pend_a
    mov w0, #OS_ERR_SLOW
    bl l_os
    mov x2, x0
    ldp x0, x1, [sp, #120]
    bl l_str_eq_c
    cbnz w0, Lsdpc_slow_a
    mov w0, #OS_ERR_DENIED
    bl l_os
    mov x2, x0
    ldp x0, x1, [sp, #120]
    bl l_str_eq_c
    cbnz w0, Lsdpc_denied_a
    mov w0, #OS_ERR_ADENIED
    bl l_os
    mov x2, x0
    ldp x0, x1, [sp, #120]
    bl l_str_eq_c
    cbnz w0, Lsdpc_denied_a
    mov w0, #OS_ERR_EXPIRED
    bl l_os
    mov x2, x0
    ldp x0, x1, [sp, #120]
    bl l_str_eq_c
    cbnz w0, Lsdpc_exp_a
    b Lsdpc_err_a
Lsdpc_slow_a:
    mov x0, x24
    mov w1, #OS_JK_INTERVAL
    add x2, sp, #136
    bl l_json_pos_num
    cbz w0, Lsdpc_slow_done
    ldr x9, [sp, #136]
    str x9, [x20]
Lsdpc_slow_done:
    add x0, sp, #88
    bl l_arena_zero_destroy
    mov w21, #2
    b Lsdpc_fin
Lsdpc_pend_a:
    add x0, sp, #88
    bl l_arena_zero_destroy
    mov w21, #1
    b Lsdpc_fin
Lsdpc_denied_a:
    ldr x0, [x19, #OFF_SDP_UI]
    mov w1, #OS_ST_DENIED
    bl l_ui_status
    b Lsdpc_err_a
Lsdpc_exp_a:
    ldr x0, [x19, #OFF_SDP_UI]
    mov w1, #OS_ST_EXPIRED
    bl l_ui_status
Lsdpc_err_a:
    add x0, sp, #88
    bl l_arena_zero_destroy
Lsdpc_fail:
    mov w21, #-1
Lsdpc_fin:
    add x0, sp, #24
    bl l_buf_zero_free
    add x0, sp, #0
    bl l_buf_zero_free
    mov w0, w21
    b _pm_ep_28

.p2align 2
l_login_xai:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #464
    add x0, sp, #0
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #24
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #48
    mov x1, #512
    bl _pm_buf_init
    add x0, sp, #72
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #96
    mov x1, #64
    bl _pm_buf_init
    add x0, sp, #120
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #0
    mov w1, #OS_XAI_BASE
    mov w2, #OS_TENV_BASE
    bl l_base_url
    mov w0, #OS_XAI_DEV_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    str wzr, [sp, #144]
    mov w0, #OS_XAI_CID
    bl l_os
    mov x3, x0
    add x0, sp, #24
    add x1, sp, #144
    mov w2, #OS_P_CID
    bl l_form_add
    mov w0, #OS_XAI_SCOPE
    bl l_os
    mov x3, x0
    add x0, sp, #24
    add x1, sp, #144
    mov w2, #OS_P_SCOPE
    bl l_form_add
    mov w0, #OS_ORIGINATOR
    bl l_os
    mov x3, x0
    add x0, sp, #24
    add x1, sp, #144
    mov w2, #OS_P_REFERRER
    bl l_form_add
    mov w0, #OS_HDR_ACCEPT
    bl l_os
    str x0, [sp, #152]
    mov w0, #OS_HDR_FORM
    bl l_os
    str x0, [sp, #160]
    str xzr, [sp, #168]
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #152
    ldp x2, x3, [sp, #(24 + OFF_BUF_DATA)]
    mov x4, x20
    add x5, sp, #48
    add x6, sp, #176
    bl l_http_do
    mov w22, w0
    cbnz w22, Llx_fin
    ldr x9, [sp, #176]
    cmp x9, #200
    b.lt Llx_err
    cmp x9, #300
    b.ge Llx_err
    add x0, sp, #184
    add x1, sp, #48
    bl l_json_parse_resp
    mov x23, x0
    cbz x23, Llx_err_a
    mov w0, #OS_JK_DEV_CODE
    bl l_os
    mov x1, x0
    mov x0, x23
    add x2, sp, #216
    bl _pm_json_get_str
    cbz w0, Llx_err_a
    ldr x9, [sp, #224]
    cbz x9, Llx_err_a
    mov w0, #OS_JK_USER_CODE
    bl l_os
    mov x1, x0
    mov x0, x23
    add x2, sp, #232
    bl _pm_json_get_str
    cbz w0, Llx_err_a
    ldr x9, [sp, #240]
    cbz x9, Llx_err_a
    ldp x0, x1, [sp, #232]
    bl l_has_ctrl_chars
    cbnz w0, Llx_bad_uri
    mov w0, #OS_JK_VERIF_URI
    bl l_os
    mov x1, x0
    mov x0, x23
    add x2, sp, #248
    bl _pm_json_get_str
    cbz w0, Llx_err_a
    ldr x9, [sp, #256]
    cbz x9, Llx_err_a
    add x0, sp, #120
    ldp x1, x2, [sp, #248]
    bl _pm_buf_append
    ldr x0, [sp, #(120 + OFF_BUF_DATA)]
    mov w1, #1
    bl l_url_is_trusted
    cbz w0, Llx_bad_uri
    mov w0, #OS_JK_VERIF_URIC
    bl l_os
    mov x1, x0
    mov x0, x23
    add x2, sp, #264
    bl _pm_json_get_str
    cbz w0, Llx_chk_exp
    ldr x9, [sp, #272]
    cbz x9, Llx_chk_exp
    add x0, sp, #120
    bl _pm_buf_clear
    add x0, sp, #120
    ldp x1, x2, [sp, #264]
    bl _pm_buf_append
    ldr x0, [sp, #(120 + OFF_BUF_DATA)]
    mov w1, #1
    bl l_url_is_trusted
    cbz w0, Llx_bad_uri
Llx_chk_exp:
    mov x0, x23
    mov w1, #OS_JK_EXPIRES
    add x2, sp, #280
    bl l_json_pos_num
    cbz w0, Llx_err_a
    str xzr, [sp, #288]
    mov x0, x23
    mov w1, #OS_JK_INTERVAL
    add x2, sp, #288
    bl l_json_pos_num
    add x0, sp, #72
    ldp x1, x2, [sp, #216]
    bl _pm_buf_append
    add x0, sp, #96
    ldp x1, x2, [sp, #232]
    bl _pm_buf_append
    add x0, sp, #184
    bl l_arena_zero_destroy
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
    bl _pm_buf_clear
    add x0, sp, #0
    mov w1, #OS_XAI_BASE
    mov w2, #OS_TENV_BASE
    bl l_base_url
    mov w0, #OS_XAI_TOK_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    ldr x9, [sp, #(0 + OFF_BUF_DATA)]
    str x9, [sp, #(304 + OFF_SDP_URL)]
    mov w0, #OS_XAI_CID
    bl l_os
    str x0, [sp, #(304 + OFF_SDP_CID)]
    ldr x9, [sp, #(72 + OFF_BUF_DATA)]
    str x9, [sp, #(304 + OFF_SDP_DCODE)]
    str x20, [sp, #(304 + OFF_SDP_SIG)]
    str x19, [sp, #(304 + OFF_SDP_UI)]
    str x21, [sp, #(304 + OFF_SDP_CRED)]
    str xzr, [sp, #(304 + OFF_SDP_IDTOK)]
    movz x9, #0x0004, lsl #16
    movk x9, #0x93e0
    str x9, [sp, #(304 + OFF_SDP_SKEW)]
    str wzr, [sp, #(304 + OFF_SDP_MODE)]
    adrp x9, l_std_dev_poll_cb@PAGE
    add x9, x9, l_std_dev_poll_cb@PAGEOFF
    str x9, [sp, #(384 + OFF_DP_FN)]
    add x9, sp, #304
    str x9, [sp, #(384 + OFF_DP_CTX)]
    str x20, [sp, #(384 + OFF_DP_SIG)]
    str x19, [sp, #(384 + OFF_DP_UI)]
    ldr x9, [sp, #288]
    str x9, [sp, #(384 + OFF_DP_INT_S)]
    ldr x9, [sp, #280]
    str x9, [sp, #(384 + OFF_DP_EXP_S)]
    mov x9, #1
    str x9, [sp, #(384 + OFF_DP_WAIT0)]
    add x0, sp, #384
    bl l_device_poll
    mov w22, w0
    b Llx_fin
Llx_bad_uri:
    mov x0, x19
    mov w1, #OS_ST_BAD_URI
    bl l_ui_status
Llx_err_a:
    add x0, sp, #184
    bl l_arena_zero_destroy
Llx_err:
    mov w22, #-1
Llx_fin:
    add x0, sp, #120
    bl l_buf_zero_free
    add x0, sp, #96
    bl l_buf_zero_free
    add x0, sp, #72
    bl l_buf_zero_free
    add x0, sp, #48
    bl l_buf_zero_free
    add x0, sp, #24
    bl l_buf_zero_free
    add x0, sp, #0
    bl l_buf_zero_free
    mov w0, w22
    b _pm_ep_28

.p2align 2
l_refresh_xai:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #128
    mov x23, x20
    mov x24, x21
    mov w9, #OFF_AC_REFRESH
    ldrb w9, [x19, x9]
    cbz w9, Lrx_err0
    mov x0, #1
    mov x1, #SZ_PM_AUTH_CRED
    bl _calloc
    mov x20, x0
    cbz x20, Lrx_err0
    add x0, sp, #0
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #24
    bl l_sec_buf_init
    add x0, sp, #48
    bl l_sec_buf_init
    add x0, sp, #0
    mov w1, #OS_XAI_BASE
    mov w2, #OS_TENV_BASE
    bl l_base_url
    mov w0, #OS_XAI_TOK_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    str wzr, [sp, #104]
    mov w0, #OS_P_GT_REF
    bl l_os
    mov x3, x0
    add x0, sp, #24
    add x1, sp, #104
    mov w2, #OS_P_GRANT
    bl l_form_add
    mov w0, #OS_XAI_CID
    bl l_os
    mov x3, x0
    add x0, sp, #24
    add x1, sp, #104
    mov w2, #OS_P_CID
    bl l_form_add
    mov w9, #OFF_AC_REFRESH
    add x3, x19, x9
    add x0, sp, #24
    add x1, sp, #104
    mov w2, #OS_P_GT_REF
    bl l_form_add
    mov w0, #OS_HDR_ACCEPT
    bl l_os
    str x0, [sp, #72]
    mov w0, #OS_HDR_FORM
    bl l_os
    str x0, [sp, #80]
    str xzr, [sp, #88]
    bl _pm_now_ms
    subs x7, x24, x0
    b.le Lrx_err
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #72
    ldp x2, x3, [sp, #(24 + OFF_BUF_DATA)]
    mov x4, x23
    add x5, sp, #48
    add x6, sp, #96
    bl l_http_do_to
    mov w21, w0
    cbnz w21, Lrx_fin
    ldr x9, [sp, #96]
    cmp x9, #200
    b.lt Lrx_err
    cmp x9, #300
    b.ge Lrx_err
    add x0, sp, #48
    mov x1, x20
    mov x2, #0
    mov w9, #OFF_AC_REFRESH
    add x3, x19, x9
    movz x4, #0x0004, lsl #16
    movk x4, #0x93e0
    mov x5, #0
    mov w6, #1
    bl l_parse_std_token
    mov w21, w0
    cbnz w21, Lrx_fin
    mov x0, x19
    mov x1, x20
    mov x2, #SZ_PM_AUTH_CRED
    bl _memcpy
    b Lrx_fin
Lrx_err:
    mov w21, #-1
Lrx_fin:
    add x0, sp, #48
    bl l_buf_zero_free
    add x0, sp, #24
    bl l_buf_zero_free
    add x0, sp, #0
    bl l_buf_zero_free
    mov x0, x20
    bl _pm_auth_zero_cred
    mov x0, x20
    bl _free
    mov w0, w21
    b _pm_ep_28
Lrx_err0:
    mov w0, #-1
    b _pm_ep_28

.p2align 2
l_kimi_base_url:
    mov x9, x30
    bl _pm_pro_20m
    mov w0, #OS_TENV_BASE
    bl l_tov
    cbnz x0, Lkbu_app
    mov w0, #OS_ENV_KIMI_1
    bl l_os
    bl _getenv
    cbz x0, Lkbu_e2
    ldrb w9, [x0]
    cbnz w9, Lkbu_app
Lkbu_e2:
    mov w0, #OS_ENV_KIMI_2
    bl l_os
    bl _getenv
    cbz x0, Lkbu_def
    ldrb w9, [x0]
    cbnz w9, Lkbu_app
Lkbu_def:
    mov w0, #OS_KIMI_BASE
    bl l_os
Lkbu_app:
    mov x1, x0
    mov x0, x19
    bl _pm_buf_append_cstr
    mov x0, x19
    bl l_buf_strip_slash
    b _pm_ep_20

.p2align 2
l_login_kimi:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #464
    add x0, sp, #0
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #24
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #48
    mov x1, #512
    bl _pm_buf_init
    add x0, sp, #72
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #96
    mov x1, #64
    bl _pm_buf_init
    add x0, sp, #120
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #0
    bl l_kimi_base_url
    mov w0, #OS_KIMI_DEV_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    str wzr, [sp, #144]
    mov w0, #OS_KIMI_CID
    bl l_os
    mov x3, x0
    add x0, sp, #24
    add x1, sp, #144
    mov w2, #OS_P_CID
    bl l_form_add
    mov w0, #OS_HDR_ACCEPT
    bl l_os
    str x0, [sp, #152]
    mov w0, #OS_HDR_FORM
    bl l_os
    str x0, [sp, #160]
    str xzr, [sp, #168]
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #152
    ldp x2, x3, [sp, #(24 + OFF_BUF_DATA)]
    mov x4, x20
    add x5, sp, #48
    add x6, sp, #176
    bl l_http_do
    mov w22, w0
    cbnz w22, Llk_fin
    ldr x9, [sp, #176]
    cmp x9, #200
    b.lt Llk_err
    cmp x9, #300
    b.ge Llk_err
    add x0, sp, #184
    add x1, sp, #48
    bl l_json_parse_resp
    mov x23, x0
    cbz x23, Llk_err_a
    mov w0, #OS_JK_DEV_CODE
    bl l_os
    mov x1, x0
    mov x0, x23
    add x2, sp, #216
    bl _pm_json_get_str
    cbz w0, Llk_err_a
    ldr x9, [sp, #224]
    cbz x9, Llk_err_a
    mov w0, #OS_JK_USER_CODE
    bl l_os
    mov x1, x0
    mov x0, x23
    add x2, sp, #232
    bl _pm_json_get_str
    cbz w0, Llk_err_a
    ldr x9, [sp, #240]
    cbz x9, Llk_err_a
    ldp x0, x1, [sp, #232]
    bl l_has_ctrl_chars
    cbnz w0, Llk_bad_uri
    mov w0, #OS_JK_VERIF_URI
    bl l_os
    mov x1, x0
    mov x0, x23
    add x2, sp, #248
    bl _pm_json_get_str
    cbz w0, Llk_err_a
    add x0, sp, #120
    ldp x1, x2, [sp, #248]
    bl _pm_buf_append
    ldr x0, [sp, #(120 + OFF_BUF_DATA)]
    mov w1, #0
    bl l_url_is_trusted
    cbz w0, Llk_bad_uri
    mov w0, #OS_JK_VERIF_URIC
    bl l_os
    mov x1, x0
    mov x0, x23
    add x2, sp, #264
    bl _pm_json_get_str
    cbz w0, Llk_err_a
    add x0, sp, #120
    bl _pm_buf_clear
    add x0, sp, #120
    ldp x1, x2, [sp, #264]
    bl _pm_buf_append
    ldr x0, [sp, #(120 + OFF_BUF_DATA)]
    mov w1, #0
    bl l_url_is_trusted
    cbz w0, Llk_bad_uri
    mov x9, #900
    str x9, [sp, #280]
    mov x0, x23
    mov w1, #OS_JK_EXPIRES
    add x2, sp, #280
    bl l_json_pos_num
    mov x9, #5
    str x9, [sp, #288]
    mov x0, x23
    mov w1, #OS_JK_INTERVAL
    add x2, sp, #288
    bl l_json_pos_num
    add x0, sp, #72
    ldp x1, x2, [sp, #216]
    bl _pm_buf_append
    add x0, sp, #96
    ldp x1, x2, [sp, #232]
    bl _pm_buf_append
    add x0, sp, #184
    bl l_arena_zero_destroy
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
    bl _pm_buf_clear
    add x0, sp, #0
    bl l_kimi_base_url
    mov w0, #OS_KIMI_TOK_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    ldr x9, [sp, #(0 + OFF_BUF_DATA)]
    str x9, [sp, #(304 + OFF_SDP_URL)]
    mov w0, #OS_KIMI_CID
    bl l_os
    str x0, [sp, #(304 + OFF_SDP_CID)]
    ldr x9, [sp, #(72 + OFF_BUF_DATA)]
    str x9, [sp, #(304 + OFF_SDP_DCODE)]
    str x20, [sp, #(304 + OFF_SDP_SIG)]
    str x19, [sp, #(304 + OFF_SDP_UI)]
    str x21, [sp, #(304 + OFF_SDP_CRED)]
    str xzr, [sp, #(304 + OFF_SDP_IDTOK)]
    str xzr, [sp, #(304 + OFF_SDP_SKEW)]
    mov w9, #1
    str w9, [sp, #(304 + OFF_SDP_MODE)]
    adrp x9, l_std_dev_poll_cb@PAGE
    add x9, x9, l_std_dev_poll_cb@PAGEOFF
    str x9, [sp, #(384 + OFF_DP_FN)]
    add x9, sp, #304
    str x9, [sp, #(384 + OFF_DP_CTX)]
    str x20, [sp, #(384 + OFF_DP_SIG)]
    str x19, [sp, #(384 + OFF_DP_UI)]
    ldr x9, [sp, #288]
    str x9, [sp, #(384 + OFF_DP_INT_S)]
    ldr x9, [sp, #280]
    str x9, [sp, #(384 + OFF_DP_EXP_S)]
    mov x9, #1
    str x9, [sp, #(384 + OFF_DP_WAIT0)]
    add x0, sp, #384
    bl l_device_poll
    mov w22, w0
    b Llk_fin
Llk_bad_uri:
    mov x0, x19
    mov w1, #OS_ST_BAD_URI
    bl l_ui_status
Llk_err_a:
    add x0, sp, #184
    bl l_arena_zero_destroy
Llk_err:
    mov w22, #-1
Llk_fin:
    add x0, sp, #120
    bl l_buf_zero_free
    add x0, sp, #96
    bl l_buf_zero_free
    add x0, sp, #72
    bl l_buf_zero_free
    add x0, sp, #48
    bl l_buf_zero_free
    add x0, sp, #24
    bl l_buf_zero_free
    add x0, sp, #0
    bl l_buf_zero_free
    mov w0, w22
    b _pm_ep_28

.p2align 2
l_refresh_kimi:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #176
    mov x25, x20
    mov x26, x21
    mov w9, #OFF_AC_REFRESH
    ldrb w9, [x19, x9]
    cbz w9, Lrk_err0
    mov x0, #1
    mov x1, #SZ_PM_AUTH_CRED
    bl _calloc
    mov x20, x0
    cbz x20, Lrk_err0
    add x0, sp, #0
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #24
    bl l_sec_buf_init
    add x0, sp, #48
    bl l_sec_buf_init
    add x0, sp, #0
    bl l_kimi_base_url
    mov w0, #OS_KIMI_TOK_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    str wzr, [sp, #104]
    mov w0, #OS_KIMI_CID
    bl l_os
    mov x3, x0
    add x0, sp, #24
    add x1, sp, #104
    mov w2, #OS_P_CID
    bl l_form_add
    mov w0, #OS_P_GT_REF
    bl l_os
    mov x3, x0
    add x0, sp, #24
    add x1, sp, #104
    mov w2, #OS_P_GRANT
    bl l_form_add
    mov w9, #OFF_AC_REFRESH
    add x3, x19, x9
    add x0, sp, #24
    add x1, sp, #104
    mov w2, #OS_P_GT_REF
    bl l_form_add
    mov w0, #OS_HDR_ACCEPT
    bl l_os
    str x0, [sp, #72]
    mov w0, #OS_HDR_FORM
    bl l_os
    str x0, [sp, #80]
    str xzr, [sp, #88]
    mov w0, #OS_TENV_POLLMIN
    mov x1, #1000
    bl l_tov_u64
    mov x22, x0
    mov w23, #0
    mov w21, #-1
Lrk_try:
    cbz w23, Lrk_req
    bl _pm_now_ms
    subs x9, x26, x0
    b.le Lrk_fin
    sub w10, w23, #1
    lsl x0, x22, x10
    cmp x0, x9
    csel x0, x0, x9, lo
    mov x1, x25
    bl l_abortable_sleep
    cbz w0, Lrk_req
    mov w21, w0
    b Lrk_fin
Lrk_req:
    bl _pm_now_ms
    subs x7, x26, x0
    b.le Lrk_fin
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #72
    ldp x2, x3, [sp, #(24 + OFF_BUF_DATA)]
    mov x4, x25
    add x5, sp, #48
    add x6, sp, #96
    bl l_http_do_to
    cmp w0, #-2
    b.ne Lrk_chk_rc
    mov w21, #-2
    b Lrk_fin
Lrk_chk_rc:
    cbnz w0, Lrk_retry
    ldr x24, [sp, #96]
    cmp x24, #200
    b.lt Lrk_chk_fail
    cmp x24, #300
    b.ge Lrk_chk_fail
    add x0, sp, #48
    mov x1, x20
    mov x2, #0
    mov x3, #0
    mov x4, #0
    mov x5, #0
    mov w6, #0
    bl l_parse_std_token
    mov w21, w0
    cbnz w21, Lrk_fin
    mov x0, x19
    mov x1, x20
    mov x2, #SZ_PM_AUTH_CRED
    bl _memcpy
    b Lrk_fin
Lrk_chk_fail:
    cmp x24, #401
    b.eq Lrk_fin
    cmp x24, #403
    b.eq Lrk_fin
    cmp x24, #429
    b.eq Lrk_retry
    cmp x24, #500
    b.ge Lrk_retry
    b Lrk_fin
Lrk_retry:
    add w23, w23, #1
    cmp w23, #4
    b.lo Lrk_try
Lrk_fin:
    add x0, sp, #48
    bl l_buf_zero_free
    add x0, sp, #24
    bl l_buf_zero_free
    add x0, sp, #0
    bl l_buf_zero_free
    mov x0, x20
    bl _pm_auth_zero_cred
    mov x0, x20
    bl _free
    mov w0, w21
    b _pm_ep_28
Lrk_err0:
    mov w0, #-1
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
    bl l_sec_buf_init
    add x0, sp, #48
    bl l_sec_buf_init
    mov w0, #OS_TENV_MINT
    bl l_tov
    cbnz x0, Lmmk_app
    mov w0, #OS_TENV_BASE
    bl l_tov
    cbnz x0, Lmmk_app
    mov w0, #OS_META_MINT_BASE
    bl l_os
Lmmk_app:
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    add x0, sp, #0
    bl l_buf_strip_slash
    mov w0, #OS_META_MINT_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    mov w0, #OS_HDR_AUTH_BR
    bl l_os
    mov x1, x0
    add x0, sp, #24
    bl _pm_buf_append_cstr
    add x0, sp, #24
    mov x1, x19
    bl _pm_buf_append_cstr
    mov w0, #OS_HDR_ACCEPT
    bl l_os
    str x0, [sp, #72]
    ldr x0, [sp, #(24 + OFF_BUF_DATA)]
    str x0, [sp, #80]
    mov w0, #OS_HDR_JSON
    bl l_os
    str x0, [sp, #88]
    mov w0, #OS_HDR_META_VER
    bl l_os
    str x0, [sp, #96]
    str xzr, [sp, #104]
    mov w0, #OS_EOBJ
    bl l_os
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
    bl l_buf_zero_free
    cbnz w23, Lmmk_fin_n24
    ldr x9, [sp, #112]
    cmp x9, #200
    b.lt Lmmk_err_n24
    cmp x9, #300
    b.ge Lmmk_err_n24
    add x0, sp, #120
    add x1, sp, #48
    bl l_json_parse_resp
    mov x24, x0
    cbz x24, Lmmk_err_a
    mov w0, #OS_JK_API_KEY
    bl l_os
    mov x1, x0
    mov x0, x24
    add x2, sp, #152
    bl _pm_json_get_str
    cbz w0, Lmmk_err_a
    ldr x9, [sp, #160]
    cbz x9, Lmmk_err_a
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
    add x0, sp, #120
    bl l_arena_zero_destroy
    mov w23, #0
    b Lmmk_fin_n24
Lmmk_long:
    mov x0, x22
    bl _pm_auth_zero_cred
    mov x0, x21
    mov w1, #OS_ST_TOKEN_LONG
    bl l_ui_status
Lmmk_err_a:
    add x0, sp, #120
    bl l_arena_zero_destroy
Lmmk_err_n24:
    mov w23, #-1
Lmmk_fin_n24:
    add x0, sp, #48
    bl l_buf_zero_free
    add x0, sp, #0
    bl l_buf_zero_free
    mov w0, w23
    b _pm_ep_28

.p2align 2
l_login_meta:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #496
    add x0, sp, #0
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #24
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #48
    mov x1, #512
    bl _pm_buf_init
    add x0, sp, #72
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #96
    mov x1, #64
    bl _pm_buf_init
    add x0, sp, #120
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #144
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #0
    mov w1, #OS_META_AUTH_BASE
    mov w2, #OS_TENV_BASE
    bl l_base_url
    mov w0, #OS_META_DEV_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    str wzr, [sp, #168]
    mov w0, #OS_META_CID
    bl l_os
    mov x3, x0
    add x0, sp, #24
    add x1, sp, #168
    mov w2, #OS_P_CID
    bl l_form_add
    mov w0, #OS_HDR_ACCEPT
    bl l_os
    str x0, [sp, #176]
    mov w0, #OS_HDR_FORM
    bl l_os
    str x0, [sp, #184]
    str xzr, [sp, #192]
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #176
    ldp x2, x3, [sp, #(24 + OFF_BUF_DATA)]
    mov x4, x20
    add x5, sp, #48
    add x6, sp, #200
    bl l_http_do
    mov w22, w0
    cbnz w22, Llm_fin
    ldr x9, [sp, #200]
    cmp x9, #200
    b.lt Llm_err
    cmp x9, #300
    b.ge Llm_err
    add x0, sp, #208
    add x1, sp, #48
    bl l_json_parse_resp
    mov x23, x0
    cbz x23, Llm_err_a
    mov w0, #OS_JK_DEV_CODE
    bl l_os
    mov x1, x0
    mov x0, x23
    add x2, sp, #240
    bl _pm_json_get_str
    cbz w0, Llm_err_a
    ldr x9, [sp, #248]
    cbz x9, Llm_err_a
    mov w0, #OS_JK_USER_CODE
    bl l_os
    mov x1, x0
    mov x0, x23
    add x2, sp, #256
    bl _pm_json_get_str
    cbz w0, Llm_err_a
    ldr x9, [sp, #264]
    cbz x9, Llm_err_a
    ldp x0, x1, [sp, #256]
    bl l_has_ctrl_chars
    cbnz w0, Llm_bad_uri
    mov w0, #OS_JK_VERIF_URIC
    bl l_os
    mov x1, x0
    mov x0, x23
    add x2, sp, #272
    bl _pm_json_get_str
    cbz w0, Llm_try_vu
    ldr x9, [sp, #280]
    cbz x9, Llm_try_vu
    add x0, sp, #120
    ldp x1, x2, [sp, #272]
    bl _pm_buf_append
    ldr x0, [sp, #(120 + OFF_BUF_DATA)]
    mov w1, #0
    bl l_url_is_trusted
    cbnz w0, Llm_uri_ok
    add x0, sp, #120
    bl _pm_buf_clear
Llm_try_vu:
    mov w0, #OS_JK_VERIF_URI
    bl l_os
    mov x1, x0
    mov x0, x23
    add x2, sp, #272
    bl _pm_json_get_str
    cbz w0, Llm_bad_uri
    add x0, sp, #120
    ldp x1, x2, [sp, #272]
    bl _pm_buf_append
    ldr x0, [sp, #(120 + OFF_BUF_DATA)]
    mov w1, #0
    bl l_url_is_trusted
    cbz w0, Llm_bad_uri
Llm_uri_ok:
    mov x9, #900
    str x9, [sp, #296]
    mov x0, x23
    mov w1, #OS_JK_EXPIRES
    add x2, sp, #296
    bl l_json_pos_num
    str xzr, [sp, #304]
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
    bl l_arena_zero_destroy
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
    bl _pm_buf_clear
    add x0, sp, #0
    mov w1, #OS_META_AUTH_BASE
    mov w2, #OS_TENV_BASE
    bl l_base_url
    mov w0, #OS_META_TOK_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    ldr x9, [sp, #(0 + OFF_BUF_DATA)]
    str x9, [sp, #(320 + OFF_SDP_URL)]
    mov w0, #OS_META_CID
    bl l_os
    str x0, [sp, #(320 + OFF_SDP_CID)]
    ldr x9, [sp, #(72 + OFF_BUF_DATA)]
    str x9, [sp, #(320 + OFF_SDP_DCODE)]
    str x20, [sp, #(320 + OFF_SDP_SIG)]
    str x19, [sp, #(320 + OFF_SDP_UI)]
    str xzr, [sp, #(320 + OFF_SDP_CRED)]
    add x9, sp, #144
    str x9, [sp, #(320 + OFF_SDP_IDTOK)]
    str xzr, [sp, #(320 + OFF_SDP_SKEW)]
    mov w9, #2
    str w9, [sp, #(320 + OFF_SDP_MODE)]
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
    mov x9, #1
    str x9, [sp, #(400 + OFF_DP_WAIT0)]
    add x0, sp, #400
    bl l_device_poll
    mov w22, w0
    cbnz w22, Llm_fin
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
    b Llm_fin
Llm_bad_uri:
    mov x0, x19
    mov w1, #OS_ST_BAD_URI
    bl l_ui_status
Llm_err_a:
    add x0, sp, #208
    bl l_arena_zero_destroy
Llm_err:
    mov w22, #-1
Llm_fin:
    add x0, sp, #144
    bl l_buf_zero_free
    add x0, sp, #120
    bl l_buf_zero_free
    add x0, sp, #96
    bl l_buf_zero_free
    add x0, sp, #72
    bl l_buf_zero_free
    add x0, sp, #48
    bl l_buf_zero_free
    add x0, sp, #24
    bl l_buf_zero_free
    add x0, sp, #0
    bl l_buf_zero_free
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
l_login_openrouter:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #496
    add x0, sp, #0
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #24
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #48
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #72
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #96
    bl l_sec_buf_init
    add x0, sp, #120
    bl l_sec_buf_init
    add x0, sp, #224
    add x1, sp, #272
    bl l_pkce_gen
    mov w0, #OS_OR_CB_PFX
    bl l_os
    mov x1, x0
    add x0, sp, #72
    bl _pm_buf_append_cstr
    add x0, sp, #320
    bl l_gen_uuid_v4
    add x0, sp, #72
    add x1, sp, #320
    bl _pm_buf_append_cstr
    mov w0, #OS_ENV_CB_HOST
    bl l_os
    bl _getenv
    mov x22, x0
    cbz x22, Llor_defh
    ldrb w9, [x22]
    cbnz w9, Llor_bind
Llor_defh:
    mov w0, #OS_LOOPBACK
    bl l_os
    mov x22, x0
Llor_bind:
    mov x0, x22
    mov w1, #0
    add x2, sp, #144
    add x3, sp, #148
    add x4, sp, #368
    bl l_cb_start
    cbnz w0, Llor_err
    mov w0, #OS_HTTP_PFX
    bl l_os
    mov x1, x0
    add x0, sp, #24
    bl _pm_buf_append_cstr
    add x0, sp, #24
    mov x1, x22
    bl _pm_buf_append_cstr
    add x0, sp, #24
    mov w1, #0x3a
    bl _pm_buf_append_char
    ldrh w1, [sp, #148]
    add x0, sp, #24
    bl _pm_buf_append_u64
    add x0, sp, #24
    ldr x1, [sp, #(72 + OFF_BUF_DATA)]
    bl _pm_buf_append_cstr
    add x0, sp, #0
    mov w1, #OS_OR_BASE
    mov w2, #OS_TENV_BASE
    bl l_base_url
    mov w0, #OS_OR_AUTH_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    add x0, sp, #0
    mov w1, #0x3f
    bl _pm_buf_append_char
    str wzr, [sp, #372]
    ldr x3, [sp, #(24 + OFF_BUF_DATA)]
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_CB_URL
    bl l_form_add
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_CHAL
    add x3, sp, #272
    bl l_form_add
    mov w0, #OS_P_S256
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #372
    mov w2, #OS_P_CHAL_M
    bl l_form_add
    mov x0, x19
    ldr x1, [sp, #(0 + OFF_BUF_DATA)]
    mov x2, #0
    bl l_ui_show
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    bl l_open_browser
    mov x0, x19
    mov w1, #OS_ST_WAIT
    bl l_ui_status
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
    add x0, sp, #144
    bl l_cb_wait
    mov w24, w0
    ldr w0, [sp, #144]
    tbnz w0, #31, Llor_nocl
    bl _close
Llor_nocl:
    cbnz w24, Llor_fin
    mov x0, x19
    mov w1, #OS_ST_EXCH
    bl l_ui_status
    add x0, sp, #0
    bl _pm_buf_clear
    add x0, sp, #0
    mov w1, #OS_OR_BASE
    mov w2, #OS_TENV_BASE
    bl l_base_url
    mov w0, #OS_OR_TOK_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    mov w0, #OS_J_OR0
    bl l_os
    mov x1, x0
    add x0, sp, #96
    bl _pm_buf_append_cstr
    add x0, sp, #96
    ldp x1, x2, [sp, #(48 + OFF_BUF_DATA)]
    bl _pm_buf_append_json_str
    mov w0, #OS_J_OR1
    bl l_os
    mov x1, x0
    add x0, sp, #96
    bl _pm_buf_append_cstr
    add x0, sp, #224
    bl _strlen
    mov x2, x0
    add x0, sp, #96
    add x1, sp, #224
    bl _pm_buf_append_json_str
    mov w0, #OS_J_OR2
    bl l_os
    mov x1, x0
    add x0, sp, #96
    bl _pm_buf_append_cstr
    mov w0, #OS_HDR_ACCEPT
    bl l_os
    str x0, [sp, #384]
    mov w0, #OS_HDR_JSON
    bl l_os
    str x0, [sp, #392]
    str xzr, [sp, #400]
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #384
    ldp x2, x3, [sp, #(96 + OFF_BUF_DATA)]
    mov x4, x20
    add x5, sp, #120
    add x6, sp, #408
    bl l_http_do
    mov w24, w0
    cbnz w24, Llor_fin
    ldr x9, [sp, #408]
    cmp x9, #200
    b.lt Llor_err
    cmp x9, #300
    b.ge Llor_err
    add x0, sp, #416
    add x1, sp, #120
    bl l_json_parse_resp
    mov x25, x0
    cbz x25, Llor_err_a
    mov w0, #OS_JK_KEY
    bl l_os
    mov x1, x0
    mov x0, x25
    add x2, sp, #448
    bl _pm_json_get_str
    cbz w0, Llor_err_a
    ldr x9, [sp, #456]
    cbz x9, Llor_err_a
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
    add x0, sp, #416
    bl l_arena_zero_destroy
    mov w24, #0
    b Llor_fin
Llor_long:
    mov x0, x21
    bl _pm_auth_zero_cred
    mov x0, x19
    mov w1, #OS_ST_TOKEN_LONG
    bl l_ui_status
Llor_err_a:
    add x0, sp, #416
    bl l_arena_zero_destroy
Llor_err:
    mov w24, #-1
Llor_fin:
    add x0, sp, #224
    mov x1, #144
    bl _pm_zero
    add x0, sp, #120
    bl l_buf_zero_free
    add x0, sp, #96
    bl l_buf_zero_free
    add x0, sp, #72
    bl l_buf_zero_free
    add x0, sp, #48
    bl l_buf_zero_free
    add x0, sp, #24
    bl l_buf_zero_free
    add x0, sp, #0
    bl l_buf_zero_free
    mov w0, w24
    b _pm_ep_28

.p2align 2
l_radius_base_url:
    mov x9, x30
    bl _pm_pro_22m
    mov w0, #OS_TENV_BASE
    bl l_tov
    cbnz x0, Lrbu_app
    mov w0, #OS_RAD_BASE
    bl l_os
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
    bl l_buf_strip_slash
    b _pm_ep_22

.p2align 2
l_login_radius_browser:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #576
    add x0, sp, #0
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #24
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #48
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #72
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #96
    bl l_sec_buf_init
    add x0, sp, #120
    bl l_sec_buf_init
    add x0, sp, #0
    bl l_radius_base_url
    mov w0, #OS_RAD_DISC_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    mov w0, #OS_HDR_ACCEPT
    bl l_os
    str x0, [sp, #384]
    str xzr, [sp, #392]
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #384
    mov x2, #0
    mov x3, #0
    mov x4, x20
    add x5, sp, #120
    add x6, sp, #408
    bl l_http_do
    mov w24, w0
    cbnz w24, Llrb_fin
    ldr x9, [sp, #408]
    cmp x9, #200
    b.lt Llrb_err
    cmp x9, #300
    b.ge Llrb_err
    add x0, sp, #416
    add x1, sp, #120
    bl l_json_parse_resp
    mov x25, x0
    cbz x25, Llrb_err_a
    mov w0, #OS_JK_AUTH_EP
    bl l_os
    mov x1, x0
    mov x0, x25
    add x2, sp, #448
    bl _pm_json_get_str
    cbz w0, Llrb_err_a
    ldr x9, [sp, #456]
    cbz x9, Llrb_err_a
    add x0, sp, #72
    ldp x1, x2, [sp, #448]
    bl _pm_buf_append
    add x0, sp, #416
    bl l_arena_zero_destroy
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
    bl l_tov
    mov w23, #1456
    cbz x0, Llrb_bind
    mov x1, #0
    mov w2, #10
    bl _strtoull
    mov w23, w0
Llrb_bind:
    mov w0, #OS_LOOPBACK
    bl l_os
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
    mov w0, #OS_HTTP_PFX
    bl l_os
    mov x1, x0
    add x0, sp, #24
    bl _pm_buf_append_cstr
    mov w0, #OS_LOOPBACK
    bl l_os
    mov x1, x0
    add x0, sp, #24
    bl _pm_buf_append_cstr
    add x0, sp, #24
    mov w1, #0x3a
    bl _pm_buf_append_char
    ldrh w1, [sp, #148]
    add x0, sp, #24
    bl _pm_buf_append_u64
    mov w0, #OS_RAD_CB_PATH
    bl l_os
    mov x1, x0
    add x0, sp, #24
    bl _pm_buf_append_cstr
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
    mov w0, #OS_P_CODE
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #468
    mov w2, #OS_P_RESP_TYPE
    bl l_form_add
    mov w0, #OS_RAD_CID
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #468
    mov w2, #OS_P_CID
    bl l_form_add
    ldr x3, [sp, #(24 + OFF_BUF_DATA)]
    add x0, sp, #0
    add x1, sp, #468
    mov w2, #OS_P_REDIR
    bl l_form_add
    mov w0, #OS_RAD_SCOPE
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #468
    mov w2, #OS_P_SCOPE
    bl l_form_add
    add x0, sp, #0
    add x1, sp, #468
    mov w2, #OS_P_CHAL
    add x3, sp, #272
    bl l_form_add
    mov w0, #OS_P_S256
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #468
    mov w2, #OS_P_CHAL_M
    bl l_form_add
    mov w0, #OS_P_URL
    bl l_os
    mov x3, x0
    add x0, sp, #0
    add x1, sp, #468
    mov w2, #OS_P_HANDOFF
    bl l_form_add
    add x0, sp, #0
    add x1, sp, #468
    mov w2, #OS_P_STATE
    add x3, sp, #320
    bl l_form_add
    mov x0, x19
    ldr x1, [sp, #(0 + OFF_BUF_DATA)]
    mov x2, #0
    bl l_ui_show
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    bl l_open_browser
    mov x0, x19
    mov w1, #OS_ST_WAIT
    bl l_ui_status
    mov w9, #CB_FL_BARE_CODE
    strh w9, [sp, #(144 + OFF_CB_FLAGS)]
    mov w0, #OS_RAD_CB_PATH
    bl l_os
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
    add x0, sp, #144
    bl l_cb_wait
    mov w24, w0
    ldr w0, [sp, #144]
    tbnz w0, #31, Llrb_nocl
    bl _close
Llrb_nocl:
    cbnz w24, Llrb_fin
    mov x0, x19
    mov w1, #OS_ST_EXCH
    bl l_ui_status
    add x0, sp, #0
    bl _pm_buf_clear
    add x0, sp, #0
    bl l_radius_base_url
    mov w0, #OS_RAD_TOK_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    str wzr, [sp, #468]
    mov w0, #OS_P_GT_CODE
    bl l_os
    mov x3, x0
    add x0, sp, #96
    add x1, sp, #468
    mov w2, #OS_P_GRANT
    bl l_form_add
    mov w0, #OS_RAD_CID
    bl l_os
    mov x3, x0
    add x0, sp, #96
    add x1, sp, #468
    mov w2, #OS_P_CID
    bl l_form_add
    ldr x3, [sp, #(24 + OFF_BUF_DATA)]
    add x0, sp, #96
    add x1, sp, #468
    mov w2, #OS_P_REDIR
    bl l_form_add
    ldr x3, [sp, #(48 + OFF_BUF_DATA)]
    add x0, sp, #96
    add x1, sp, #468
    mov w2, #OS_P_CODE
    bl l_form_add
    add x0, sp, #96
    add x1, sp, #468
    mov w2, #OS_P_VERIF
    add x3, sp, #224
    bl l_form_add
    mov w0, #OS_HDR_ACCEPT
    bl l_os
    str x0, [sp, #384]
    mov w0, #OS_HDR_FORM
    bl l_os
    str x0, [sp, #392]
    str xzr, [sp, #400]
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #384
    ldp x2, x3, [sp, #(96 + OFF_BUF_DATA)]
    mov x4, x20
    add x5, sp, #120
    add x6, sp, #408
    bl l_http_do
    mov w24, w0
    cbnz w24, Llrb_fin
    ldr x9, [sp, #408]
    cmp x9, #200
    b.lt Llrb_err
    cmp x9, #300
    b.ge Llrb_err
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
    bl l_arena_zero_destroy
Llrb_err:
    mov w24, #-1
Llrb_fin:
    add x0, sp, #224
    mov x1, #144
    bl _pm_zero
    add x0, sp, #120
    bl l_buf_zero_free
    add x0, sp, #96
    bl l_buf_zero_free
    add x0, sp, #72
    bl l_buf_zero_free
    add x0, sp, #48
    bl l_buf_zero_free
    add x0, sp, #24
    bl l_buf_zero_free
    add x0, sp, #0
    bl l_buf_zero_free
    mov w0, w24
    b _pm_ep_28

.p2align 2
l_login_radius_device:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #464
    add x0, sp, #0
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #24
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #48
    mov x1, #512
    bl _pm_buf_init
    add x0, sp, #72
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #96
    mov x1, #64
    bl _pm_buf_init
    add x0, sp, #120
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #0
    bl l_radius_base_url
    mov w0, #OS_RAD_DEV_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    str wzr, [sp, #144]
    mov w0, #OS_RAD_CID
    bl l_os
    mov x3, x0
    add x0, sp, #24
    add x1, sp, #144
    mov w2, #OS_P_CID
    bl l_form_add
    mov w0, #OS_RAD_SCOPE
    bl l_os
    mov x3, x0
    add x0, sp, #24
    add x1, sp, #144
    mov w2, #OS_P_SCOPE
    bl l_form_add
    mov w0, #OS_HDR_ACCEPT
    bl l_os
    str x0, [sp, #152]
    mov w0, #OS_HDR_FORM
    bl l_os
    str x0, [sp, #160]
    str xzr, [sp, #168]
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #152
    ldp x2, x3, [sp, #(24 + OFF_BUF_DATA)]
    mov x4, x20
    add x5, sp, #48
    add x6, sp, #176
    bl l_http_do
    mov w22, w0
    cbnz w22, Llrd_fin
    ldr x9, [sp, #176]
    cmp x9, #200
    b.lt Llrd_err
    cmp x9, #300
    b.ge Llrd_err
    add x0, sp, #184
    add x1, sp, #48
    bl l_json_parse_resp
    mov x23, x0
    cbz x23, Llrd_err_a
    mov w0, #OS_JK_DEV_CODE
    bl l_os
    mov x1, x0
    mov x0, x23
    add x2, sp, #216
    bl _pm_json_get_str
    cbz w0, Llrd_err_a
    ldr x9, [sp, #224]
    cbz x9, Llrd_err_a
    mov w0, #OS_JK_USER_CODE
    bl l_os
    mov x1, x0
    mov x0, x23
    add x2, sp, #232
    bl _pm_json_get_str
    cbz w0, Llrd_err_a
    ldr x9, [sp, #240]
    cbz x9, Llrd_err_a
    ldp x0, x1, [sp, #232]
    bl l_has_ctrl_chars
    cbnz w0, Llrd_bad_uri
    mov w0, #OS_JK_VERIF_URI
    bl l_os
    mov x1, x0
    mov x0, x23
    add x2, sp, #248
    bl _pm_json_get_str
    cbz w0, Llrd_err_a
    add x0, sp, #120
    ldp x1, x2, [sp, #248]
    bl _pm_buf_append
    ldr x0, [sp, #(120 + OFF_BUF_DATA)]
    mov w1, #0
    bl l_url_is_trusted
    cbz w0, Llrd_bad_uri
    mov x0, x23
    mov w1, #OS_JK_EXPIRES
    add x2, sp, #280
    bl l_json_pos_num
    cbz w0, Llrd_err_a
    str xzr, [sp, #288]
    mov x0, x23
    mov w1, #OS_JK_INTERVAL
    add x2, sp, #288
    bl l_json_pos_num
    add x0, sp, #72
    ldp x1, x2, [sp, #216]
    bl _pm_buf_append
    add x0, sp, #96
    ldp x1, x2, [sp, #232]
    bl _pm_buf_append
    add x0, sp, #184
    bl l_arena_zero_destroy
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
    bl _pm_buf_clear
    add x0, sp, #0
    bl l_radius_base_url
    mov w0, #OS_RAD_TOK_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    ldr x9, [sp, #(0 + OFF_BUF_DATA)]
    str x9, [sp, #(304 + OFF_SDP_URL)]
    mov w0, #OS_RAD_CID
    bl l_os
    str x0, [sp, #(304 + OFF_SDP_CID)]
    ldr x9, [sp, #(72 + OFF_BUF_DATA)]
    str x9, [sp, #(304 + OFF_SDP_DCODE)]
    str x20, [sp, #(304 + OFF_SDP_SIG)]
    str x19, [sp, #(304 + OFF_SDP_UI)]
    str x21, [sp, #(304 + OFF_SDP_CRED)]
    str xzr, [sp, #(304 + OFF_SDP_IDTOK)]
    mov x9, #60000
    str x9, [sp, #(304 + OFF_SDP_SKEW)]
    mov w9, #3
    str w9, [sp, #(304 + OFF_SDP_MODE)]
    adrp x9, l_std_dev_poll_cb@PAGE
    add x9, x9, l_std_dev_poll_cb@PAGEOFF
    str x9, [sp, #(384 + OFF_DP_FN)]
    add x9, sp, #304
    str x9, [sp, #(384 + OFF_DP_CTX)]
    str x20, [sp, #(384 + OFF_DP_SIG)]
    str x19, [sp, #(384 + OFF_DP_UI)]
    ldr x9, [sp, #288]
    str x9, [sp, #(384 + OFF_DP_INT_S)]
    ldr x9, [sp, #280]
    str x9, [sp, #(384 + OFF_DP_EXP_S)]
    str xzr, [sp, #(384 + OFF_DP_WAIT0)]
    add x0, sp, #384
    bl l_device_poll
    mov w22, w0
    b Llrd_fin
Llrd_bad_uri:
    mov x0, x19
    mov w1, #OS_ST_BAD_URI
    bl l_ui_status
Llrd_err_a:
    add x0, sp, #184
    bl l_arena_zero_destroy
Llrd_err:
    mov w22, #-1
Llrd_fin:
    add x0, sp, #120
    bl l_buf_zero_free
    add x0, sp, #96
    bl l_buf_zero_free
    add x0, sp, #72
    bl l_buf_zero_free
    add x0, sp, #48
    bl l_buf_zero_free
    add x0, sp, #24
    bl l_buf_zero_free
    add x0, sp, #0
    bl l_buf_zero_free
    mov w0, w22
    b _pm_ep_28

.p2align 2
l_refresh_radius:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #128
    mov x23, x20
    mov x24, x21
    mov w9, #OFF_AC_REFRESH
    ldrb w9, [x19, x9]
    cbz w9, Lrr_err0
    mov x0, #1
    mov x1, #SZ_PM_AUTH_CRED
    bl _calloc
    mov x20, x0
    cbz x20, Lrr_err0
    add x0, sp, #0
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #24
    bl l_sec_buf_init
    add x0, sp, #48
    bl l_sec_buf_init
    add x0, sp, #0
    bl l_radius_base_url
    mov w0, #OS_RAD_TOK_P
    bl l_os
    mov x1, x0
    add x0, sp, #0
    bl _pm_buf_append_cstr
    str wzr, [sp, #104]
    mov w0, #OS_P_GT_REF
    bl l_os
    mov x3, x0
    add x0, sp, #24
    add x1, sp, #104
    mov w2, #OS_P_GRANT
    bl l_form_add
    mov w0, #OS_RAD_CID
    bl l_os
    mov x3, x0
    add x0, sp, #24
    add x1, sp, #104
    mov w2, #OS_P_CID
    bl l_form_add
    mov w9, #OFF_AC_REFRESH
    add x3, x19, x9
    add x0, sp, #24
    add x1, sp, #104
    mov w2, #OS_P_GT_REF
    bl l_form_add
    mov w0, #OS_HDR_ACCEPT
    bl l_os
    str x0, [sp, #72]
    mov w0, #OS_HDR_FORM
    bl l_os
    str x0, [sp, #80]
    str xzr, [sp, #88]
    bl _pm_now_ms
    subs x7, x24, x0
    b.le Lrr_err
    ldr x0, [sp, #(0 + OFF_BUF_DATA)]
    add x1, sp, #72
    ldp x2, x3, [sp, #(24 + OFF_BUF_DATA)]
    mov x4, x23
    add x5, sp, #48
    add x6, sp, #96
    bl l_http_do_to
    mov w21, w0
    cbnz w21, Lrr_fin
    ldr x9, [sp, #96]
    cmp x9, #200
    b.lt Lrr_err
    cmp x9, #300
    b.ge Lrr_err
    add x0, sp, #48
    mov x1, x20
    mov x2, #0
    mov x3, #0
    mov x4, #60000
    mov x5, #0
    mov w6, #2
    bl l_parse_std_token
    mov w21, w0
    cbnz w21, Lrr_fin
    mov x0, x19
    mov x1, x20
    mov x2, #SZ_PM_AUTH_CRED
    bl _memcpy
    b Lrr_fin
Lrr_err:
    mov w21, #-1
Lrr_fin:
    add x0, sp, #48
    bl l_buf_zero_free
    add x0, sp, #24
    bl l_buf_zero_free
    add x0, sp, #0
    bl l_buf_zero_free
    mov x0, x20
    bl _pm_auth_zero_cred
    mov x0, x20
    bl _free
    mov w0, w21
    b _pm_ep_28
Lrr_err0:
    mov w0, #-1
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
    bl l_ostr_ensure
    mov x0, x21
    bl l_is_aborted
    cbz w0, Loal_disp
    mov x0, x20
    mov w1, #OS_ST_CANCEL
    bl l_ui_status
    mov w0, #-2
    b _pm_ep_24
Loal_disp:
    mov w0, #OS_PID_CODEX
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbnz w0, Loal_chk_cdev
    mov x0, x20
    mov x1, x21
    mov x2, x22
    bl l_login_codex_browser
    b _pm_ep_24
Loal_chk_cdev:
    mov w0, #OS_PID_CODEX_DEV
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbnz w0, Loal_chk_oai
    mov x0, x20
    mov x1, x21
    mov x2, x22
    bl l_login_codex_device
    b _pm_ep_24
Loal_chk_oai:
    mov w0, #OS_PID_OPENAI
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbz w0, Loal_do_cgpt
    mov w0, #OS_PID_CHATGPT
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbnz w0, Loal_chk_xai
Loal_do_cgpt:
    mov x0, x20
    mov x1, x21
    mov x2, x22
    bl l_login_chatgpt
    b _pm_ep_24
Loal_chk_xai:
    mov w0, #OS_PID_XAI
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbnz w0, Loal_chk_kimi
    mov x0, x20
    mov x1, x21
    mov x2, x22
    bl l_login_xai
    b _pm_ep_24
Loal_chk_kimi:
    mov w0, #OS_PID_KIMI
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbnz w0, Loal_chk_meta
    mov x0, x20
    mov x1, x21
    mov x2, x22
    bl l_login_kimi
    b _pm_ep_24
Loal_chk_meta:
    mov w0, #OS_PID_META
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbnz w0, Loal_chk_or
    mov x0, x20
    mov x1, x21
    mov x2, x22
    bl l_login_meta
    b _pm_ep_24
Loal_chk_or:
    mov w0, #OS_PID_OPENROUTER
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbnz w0, Loal_chk_rad
    mov x0, x20
    mov x1, x21
    mov x2, x22
    bl l_login_openrouter
    b _pm_ep_24
Loal_chk_rad:
    mov w0, #OS_PID_RADIUS
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbnz w0, Loal_chk_rdev
    mov x0, x20
    mov x1, x21
    mov x2, x22
    bl l_login_radius_browser
    b _pm_ep_24
Loal_chk_rdev:
    mov w0, #OS_PID_RADIUS_DEV
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbnz w0, Loal_unsup
    mov x0, x20
    mov x1, x21
    mov x2, x22
    bl l_login_radius_device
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
    bl l_ostr_ensure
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
    mov w0, #OS_PID_CODEX
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbz w0, Loar_codex
    mov w0, #OS_PID_CODEX_DEV
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbnz w0, Loar_chk_oai
Loar_codex:
    mov x0, x20
    mov x1, x21
    mov x2, x22
    bl l_refresh_codex
    b _pm_ep_24
Loar_chk_oai:
    mov w0, #OS_PID_OPENAI
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbz w0, Loar_cgpt
    mov w0, #OS_PID_CHATGPT
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbnz w0, Loar_chk_xai
Loar_cgpt:
    mov x0, x20
    mov x1, x21
    mov x2, x22
    bl l_refresh_chatgpt
    b _pm_ep_24
Loar_chk_xai:
    mov w0, #OS_PID_XAI
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbnz w0, Loar_chk_kimi
    mov x0, x20
    mov x1, x21
    mov x2, x22
    bl l_refresh_xai
    b _pm_ep_24
Loar_chk_kimi:
    mov w0, #OS_PID_KIMI
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbnz w0, Loar_chk_meta
    mov x0, x20
    mov x1, x21
    mov x2, x22
    bl l_refresh_kimi
    b _pm_ep_24
Loar_chk_meta:
    mov w0, #OS_PID_META
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbnz w0, Loar_chk_or
    mov x0, x20
    mov x1, x21
    mov x2, x22
    bl l_refresh_meta
    b _pm_ep_24
Loar_chk_or:
    mov w0, #OS_PID_OPENROUTER
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbnz w0, Loar_chk_rad
    mov w0, #0
    b _pm_ep_24
Loar_chk_rad:
    mov w0, #OS_PID_RADIUS
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbz w0, Loar_rad
    mov w0, #OS_PID_RADIUS_DEV
    bl l_os
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbnz w0, Loar_err
Loar_rad:
    mov x0, x20
    mov x1, x21
    mov x2, x22
    bl l_refresh_radius
    b _pm_ep_24
Loar_err:
    mov w0, #-1
    b _pm_ep_24

.zerofill __DATA,__bss,Loauth_bss,PM_OAUTH_BLOB_BSS_LEN,3

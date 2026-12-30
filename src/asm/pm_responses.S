.include "pm_asm_abi.inc"
.include "pm_common_defs.inc"

.equ RESP_KEY_CAP, 16384
.equ RESP_IMAGE_MAX, 0x300000
.equ RESP_IMAGE_OPEN_FLAGS, 0x104
.equ RESP_MODE_OAI, 0
.equ RESP_MODE_CODEX, 1
.equ RESP_MODE_AZURE, 2
.equ RESP_MODE_RADIUS, 3
.equ RESP_AZ_URL_CAP, 2048
.equ RESP_AZ_MAP_CAP, 4096

.equ OFF_RTC_ACT, 0
.equ OFF_RTC_DONE, 4
.equ OFF_RTC_OUTIDX, 8
.equ OFF_RTC_ID, 16
.equ OFF_RTC_NAME, 40
.equ OFF_RTC_ARGS, 64
.equ SZ_RTC, 88

.equ OFF_RS_MODE, 0
.equ OFF_RS_STOP, 4
.equ OFF_RS_HASERR, 8
.equ OFF_RS_SSECNT, 12
.equ OFF_RS_SIG, 16
.equ OFF_RS_ONDELTA, 24
.equ OFF_RS_DCTX, 32
.equ OFF_RS_TCCNT, 40
.equ OFF_RS_SAW_TERM, 44
.equ OFF_RS_SAW_TDELTA, 48
.equ OFF_RS_TCCAP, 52
.equ OFF_RS_SSE, 56
.equ OFF_RS_ARENA, 136
.equ OFF_RS_TEXT, 168
.equ OFF_RS_RAW, 192
.equ OFF_RS_ERR, 216
.equ OFF_RS_USAGE, 240
.equ OFF_RS_SLOTS, 280
.equ SZ_RESP_STATE, 288

.section __TEXT,__const
.p2align 2
Lrty_ch:
    .byte 0x2a, 0x23, 0x3f, 0x5b
.p2align 1
Lrty_offs:
    .hword RS_TY_STR, RS_TY_INT, RS_TY_BOOL, RS_TY_ARR
Lrmod_defs:
    .hword RS_OAI_DEF_MOD, RS_CODEX_DEF_MOD, RS_AZ_DEF_MOD, RS_RAD_DEF_MOD

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.p2align 2
l_rbcs19:
    mov x0, x19
    b _pm_bcs

.p2align 2
l_rbch19:
    mov x0, x19
    b _pm_buf_append_char

.p2align 2
l_rbkv19:
    mov x0, x19
    b _pm_bkv

.p2align 2
l_rbkvn19:
    mov x0, x19
    b _pm_bkvn

.p2align 2
l_rcomma19:
    mov x0, x19
    b _pm_comma

.p2align 2
l_rsplit_pipe:
    cbz x0, Lrsp_empty
    mov x9, x0
Lrsp_l:
    ldrb w10, [x9]
    cbz w10, Lrsp_none
    cmp w10, #0x7c
    b.eq Lrsp_hit
    add x9, x9, #1
    b Lrsp_l
Lrsp_hit:
    sub x10, x9, x0
    stp x0, x10, [x1]
    add x9, x9, #1
    mov x11, x9
Lrsp_l2:
    ldrb w10, [x11]
    cbz w10, Lrsp_end2
    add x11, x11, #1
    b Lrsp_l2
Lrsp_end2:
    sub x10, x11, x9
    stp x9, x10, [x2]
    ret
Lrsp_none:
    sub x10, x9, x0
    stp x0, x10, [x1]
    stp xzr, xzr, [x2]
    ret
Lrsp_empty:
    stp xzr, xzr, [x1]
    stp xzr, xzr, [x2]
    ret

.p2align 2
l_looks_like_jwt:
    cbz x0, Lljwt_no
    mov w10, #0
    mov x11, #0
Lljwt_l:
    ldrb w12, [x0], #1
    cbz w12, Lljwt_end
    cmp w12, #0x2e
    b.ne Lljwt_ch
    cbz x11, Lljwt_no
    add w10, w10, #1
    mov x11, #0
    b Lljwt_l
Lljwt_ch:
    add x11, x11, #1
    b Lljwt_l
Lljwt_end:
    cmp w10, #2
    ccmp x11, #0, #4, eq
    cset w0, ne
    ret
Lljwt_no:
    mov w0, #0
    ret

.p2align 2
l_extract_chatgpt_acct:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #64
    cbz x19, Leca_fail0
    cbz x20, Leca_fail0
    cbz x21, Leca_fail0
    strb wzr, [x20]
    mov x0, x19
    mov w1, #0x2e
    bl _strchr
    cbz x0, Leca_fail0
    cmp x0, x19
    b.eq Leca_fail0
    add x22, x0, #1
    mov x0, x22
    mov w1, #0x2e
    bl _strchr
    cbz x0, Leca_fail0
    sub x23, x0, x22
    cbz x23, Leca_fail0
    mov x10, #1
    lsl x10, x10, #16
    cmp x23, x10
    b.hi Leca_fail0
    add x24, x0, #1
    ldrb w10, [x24]
    cbz w10, Leca_fail0
    mov x0, x24
    mov w1, #0x2e
    bl _strchr
    cbnz x0, Leca_fail0
    add x0, x23, #16
    bl _malloc
    mov x24, x0
    cbz x24, Leca_fail0
    mov x25, #0
    mov x26, #0
    mov w27, #0
    mov w28, #0
Leca_b64:
    cmp x25, x23
    b.hs Leca_b64_end
    ldrb w0, [x22, x25]
    bl _pm_b64_val
    cmp w0, #-2
    b.eq Leca_b64_end
    cmp w0, #0
    b.lt Leca_free_dec
    lsl w27, w27, #6
    orr w27, w27, w0
    add w28, w28, #6
    cmp w28, #8
    b.lt Leca_b64_nx
    sub w28, w28, #8
    lsr w9, w27, w28
    strb w9, [x24, x26]
    add x26, x26, #1
Leca_b64_nx:
    add x25, x25, #1
    b Leca_b64
Leca_b64_end:
    strb wzr, [x24, x26]
    cbz x26, Leca_free_dec
    add x0, sp, #16
    mov x1, #1
    lsl x1, x1, #16
    bl _pm_arena_init
    cbnz w0, Leca_free_dec
    add x0, sp, #16
    mov x1, x24
    mov x2, x26
    mov x3, #0
    bl _pm_json_parse
    cbz x0, Leca_free_ar
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Leca_free_ar
    mov w1, #RS_JWT_CLAIM
    bl _pm_jog
    cbz x0, Leca_free_ar
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Leca_free_ar
    mov w1, #RS_JWT_ACCT
    mov x2, sp
    bl _pm_jgs
    cbz w0, Leca_free_ar
    ldp x27, x28, [sp]
    cbz x27, Leca_free_ar
    cbz x28, Leca_free_ar
    cmp x28, x21
    b.hs Leca_free_ar
    mov x9, #0
Leca_vchk:
    cmp x9, x28
    b.hs Leca_vok
    ldrb w10, [x27, x9]
    sub w10, w10, #0x20
    cmp w10, #0x5f
    b.hs Leca_free_ar
    add x9, x9, #1
    b Leca_vchk
Leca_vok:
    mov x0, x20
    mov x1, x27
    mov x2, x28
    bl _memcpy
    strb wzr, [x20, x28]
    mov w22, #1
    b Leca_cl_ar
Leca_free_ar:
    mov w22, #0
Leca_cl_ar:
    add x0, sp, #16
    bl _pm_arena_destroy
    b Leca_cl_dec
Leca_free_dec:
    mov w22, #0
Leca_cl_dec:
    mov x0, x24
    mov x1, x26
    bl _pm_zero_free
    mov w0, w22
    b _pm_ep_28
Leca_fail0:
    mov w0, #0
    b _pm_ep_28

.p2align 2
l_load_image_b64:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #160
    mov x24, #0
    mov x0, x19
    mov w1, #RESP_IMAGE_OPEN_FLAGS
    bl _open
    tbnz w0, #31, Llib_fail
    mov w22, w0
    mov x1, sp
    bl _fstat
    cbnz w0, Llib_close
    ldrh w9, [sp, #OFF_STAT_MODE]
    and w9, w9, #0xf000
    cmp w9, #8, lsl #12
    b.ne Llib_close
    ldr x23, [sp, #OFF_STAT_SIZE]
    cmp x23, #8
    b.lo Llib_close
    mov x9, #RESP_IMAGE_MAX
    cmp x23, x9
    b.hi Llib_close
    add x0, x23, x23, lsl #1
    add x0, x0, #16
    bl _malloc
    mov x24, x0
    cbz x24, Llib_close
    mov w0, w22
    mov x1, x24
    add x2, x23, #1
    bl _read
    cmp x0, x23
    b.ne Llib_close
    mov w0, w22
    bl _close
    ldr x9, [x24]
    mov x10, #0x5089
    movk x10, #0x474e, lsl #16
    movk x10, #0x0a0d, lsl #32
    movk x10, #0x0a1a, lsl #48
    mov w25, #0
    cmp x9, x10
    b.eq Llib_valid
    and w9, w9, #0xffffff
    mov w10, #0xd8ff
    movk w10, #0xff, lsl #16
    cmp w9, w10
    b.ne Llib_free
    mov w25, #1
Llib_valid:
    str w25, [x21]
    mov w0, #RS_BASE64
    bl _pm_sp
    mov x9, x24
    add x10, x24, x23
    str wzr, [x10]
    add x1, x10, #4
    mov x11, x1
Llib_enc:
    ldr w12, [x9], #3
    rev w12, w12
    mov w14, #26
Llib_4c:
    lsr w13, w12, w14
    and w13, w13, #63
    ldrb w13, [x0, x13]
    strb w13, [x11], #1
    subs w14, w14, #6
    cmp w14, #8
    b.ge Llib_4c
    cmp x9, x10
    b.lo Llib_enc
    b.eq Llib_app
    mov w12, #61
    strb w12, [x11, #-1]
    sub x9, x9, #1
    cmp x9, x10
    b.eq Llib_app
    strb w12, [x11, #-2]
Llib_app:
    sub x2, x11, x1
    mov x0, x20
    bl _pm_buf_append
    mov x0, x24
    bl _free
    mov w0, #0
    b _pm_ep_28
Llib_close:
    mov w0, w22
    bl _close
Llib_free:
    mov x0, x24
    bl _free
Llib_fail:
    mov w0, #1
    b _pm_ep_28

.p2align 2
l_remit_tool_schema:
    mov x9, x30
    bl _pm_pro_26m
    mov w1, #RS_SC_HEAD
    bl l_rbcs19
    cbz x20, Lrts_close
    ldr x25, [x20, #OFF_TDEF_NAME]
    cbz x25, Lrts_close
    mov w0, #RS_SCHEMA_TBL
    bl _pm_sp
    mov x21, x0
Lrts_find:
    ldrb w9, [x21]
    cbz w9, Lrts_custom
    mov x0, x25
    mov x1, x21
    bl _strcmp
    mov w22, w0
    mov x0, x21
    bl _pm_cstr_next
    mov x21, x0
    cbz w22, Lrts_props
Lrts_skip:
    ldrb w9, [x21]
    cbz w9, Lrts_skip1
    mov x0, x21
    bl _pm_cstr_next
    mov x21, x0
    b Lrts_skip
Lrts_skip1:
    add x21, x21, #1
    b Lrts_find
Lrts_props:
    mov x22, x21
    mov w23, #0
Lrts_ploop:
    ldrb w24, [x21]
    cbz w24, Lrts_pend
    cbz w23, Lrts_p0
    mov w1, #0x2c
    bl l_rbch19
Lrts_p0:
    mov w23, #1
    mov x25, x21
    mov w26, #RS_TY_STR
    adrp x9, Lrty_ch@PAGE
    add x9, x9, Lrty_ch@PAGEOFF
    mov x10, #0
Lrts_tchk:
    ldrb w11, [x9, x10]
    cmp w24, w11
    b.eq Lrts_thit
    add x10, x10, #1
    cmp x10, #4
    b.lo Lrts_tchk
    b Lrts_p_emit
Lrts_thit:
    add x25, x21, #1
    add x9, x9, #4
    ldrh w26, [x9, x10, lsl #1]
Lrts_p_emit:
    mov x0, x19
    mov x1, x25
    bl _pm_buf_jstr_cstr
    mov w1, w26
    bl l_rbcs19
    mov x0, x21
    bl _pm_cstr_next
    mov x21, x0
    b Lrts_ploop
Lrts_pend:
    mov w1, #0x7d
    bl l_rbch19
    mov x21, x22
    mov w23, #0
Lrts_rloop:
    ldrb w24, [x21]
    cbz w24, Lrts_rend
    cmp w24, #0x2a
    b.ne Lrts_rnext
    mov w1, #RS_SC_REQ
    mov w2, #RS_COMMA
    cmp w23, #0
    csel w1, w1, w2, eq
    mov w23, #1
    add x2, x21, #1
    bl l_rbkv19
Lrts_rnext:
    mov x0, x21
    bl _pm_cstr_next
    mov x21, x0
    b Lrts_rloop
Lrts_rend:
    cbz w23, Lrts_fin
    mov w1, #0x5d
    bl l_rbch19
    b Lrts_fin
Lrts_custom:
    ldr x22, [x20, #OFF_TDEF_REQ_CNT]
    cbz x22, Lrts_close
    cmp x22, #8
    mov x9, #8
    csel x22, x22, x9, ls
    mov w24, #0
Lrts_cpass:
    mov x23, #0
Lrts_cloop:
    cmp x23, x22
    b.hs Lrts_cend
    cbz x23, Lrts_c0
    mov w1, #0x2c
    bl l_rbch19
Lrts_c0:
    add x9, x20, #OFF_TDEF_REQ
    ldr x1, [x9, x23, lsl #3]
    mov x0, x19
    bl _pm_buf_jstr_cstr
    cbnz w24, Lrts_cnx
    mov w1, #RS_TY_STR
    bl l_rbcs19
Lrts_cnx:
    add x23, x23, #1
    b Lrts_cloop
Lrts_cend:
    cbnz w24, Lrts_crend
    mov w1, #0x7d
    bl l_rbch19
    mov w1, #RS_SC_REQ
    bl l_rbcs19
    mov w24, #1
    b Lrts_cpass
Lrts_crend:
    mov w1, #0x5d
    bl l_rbch19
    b Lrts_fin
Lrts_close:
    mov w1, #0x7d
    bl l_rbch19
Lrts_fin:
    mov w1, #0x7d
    bl l_rbch19
    b _pm_ep_26

.p2align 2
l_valid_az_res:
    cbz x0, Lvar_no
    ldrb w9, [x0]
    cbz w9, Lvar_no
    cmp w9, #0x2d
    b.eq Lvar_no
    mov x11, x0
    mov w10, #0
    mov x12, x30
Lvar_l:
    ldrb w0, [x11], #1
    cbz w0, Lvar_end
    mov w10, w0
    cmp w0, #0x2d
    b.eq Lvar_l
    bl _pm_is_alnum
    cbnz w0, Lvar_l
    mov w0, #0
    ret x12
Lvar_end:
    cmp w10, #0x2d
    cset w0, ne
    ret x12
Lvar_no:
    mov w0, #0
    ret

.p2align 2
l_normalize_id:
    mov x9, x30
    bl _pm_pro_24m
    mov x23, #0
    cbz x19, Lnid_def
    cbz x20, Lnid_def
    sub x9, x22, #1
    cmp x9, #64
    mov x10, #64
    csel x9, x9, x10, lo
    cmp x20, x9
    csel x20, x20, x9, lo
Lnid_l:
    cmp x23, x20
    b.hs Lnid_trim
    ldrb w24, [x19, x23]
    cmp w24, #0x5f
    b.eq Lnid_keep
    cmp w24, #0x2d
    b.eq Lnid_keep
    mov w0, w24
    bl _pm_is_alnum
    cbnz w0, Lnid_keep
    mov w24, #0x5f
Lnid_keep:
    strb w24, [x21, x23]
    add x23, x23, #1
    b Lnid_l
Lnid_trim:
    cbz x23, Lnid_def
    sub x9, x23, #1
    ldrb w10, [x21, x9]
    cmp w10, #0x5f
    b.ne Lnid_ok
    mov x23, x9
    b Lnid_trim
Lnid_def:
    mov w0, #RS_CALL_DEF
    bl _pm_sp
    mov x1, x0
    mov x0, x21
    mov x2, #4
    bl _memcpy
    mov x23, #4
Lnid_ok:
    strb wzr, [x21, x23]
    mov x0, x23
    b _pm_ep_24

.p2align 2
l_rs_parse_json:
    mov x9, x30
    bl _pm_pro_26m
    cbz x20, Lrpj_null
    cbz x21, Lrpj_null
    lsl x22, x21, #3
    movz x9, #0x1, lsl #16
    add x22, x22, x9
    movz x9, #0x4, lsl #16
    cmp x22, x9
    csel x22, x9, x22, lo
    movz x23, #0x100, lsl #16
    cmp x22, x23
    csel x22, x23, x22, hi
    ldr x24, [x19, #(OFF_RS_ARENA + OFF_ARENA_CAP)]
    cmp x24, x22
    b.hs Lrpj_try
Lrpj_reinit:
    add x0, x19, #OFF_RS_ARENA
    bl _pm_arena_destroy
    add x0, x19, #OFF_RS_ARENA
    mov x1, x22
    bl _pm_arena_init
    cbnz w0, Lrpj_null
Lrpj_try:
    add x0, x19, #OFF_RS_ARENA
    bl _pm_arena_reset
    add x0, x19, #OFF_RS_ARENA
    mov x1, x20
    mov x2, x21
    mov x3, #0
    bl _pm_json_parse
    cbnz x0, Lrpj_ret
    ldr x24, [x19, #(OFF_RS_ARENA + OFF_ARENA_CAP)]
    ldr x25, [x19, #(OFF_RS_ARENA + OFF_ARENA_OFFSET)]
    cmp x24, x23
    b.hs Lrpj_null
    add x9, x25, x21
    add x9, x9, #8192
    cmp x9, x24
    b.lo Lrpj_null
    lsl x22, x24, #2
    cmp x22, x23
    csel x22, x23, x22, hi
    b Lrpj_reinit
Lrpj_null:
    mov x0, #0
Lrpj_ret:
    b _pm_ep_26

.p2align 2
l_rs_find_slot:
    ldr x11, [x0, #OFF_RS_SLOTS]
    cbz x11, Lrfs_miss
    ldr w9, [x0, #OFF_RS_TCCNT]
    mov w10, #0
    mov x12, #SZ_RTC
Lrfs_l:
    cmp w10, w9
    b.hs Lrfs_miss
    madd x13, x10, x12, x11
    ldr w14, [x13, #OFF_RTC_ACT]
    cbz w14, Lrfs_nx
    ldr x14, [x13, #OFF_RTC_OUTIDX]
    cmp x14, x1
    b.eq Lrfs_hit
Lrfs_nx:
    add w10, w10, #1
    b Lrfs_l
Lrfs_hit:
    mov x0, x13
    ret
Lrfs_miss:
    mov x0, #0
    ret

.p2align 2
l_rs_ensure_slot:
    mov x9, x30
    bl _pm_pro_24m
    bl l_rs_find_slot
    cbnz x0, Lres_ret
    ldr w21, [x19, #OFF_RS_TCCNT]
    ldr w22, [x19, #OFF_RS_TCCAP]
    cmp w21, w22
    b.lo Lres_alloc
    mov w23, #32
    lsl w9, w22, #1
    cmp w22, #0
    csel w23, w9, w23, ne
    mov x9, #SZ_RTC
    mul x1, x23, x9
    ldr x0, [x19, #OFF_RS_SLOTS]
    bl _realloc
    cbz x0, Lres_oom
    str x0, [x19, #OFF_RS_SLOTS]
    str w23, [x19, #OFF_RS_TCCAP]
Lres_alloc:
    add w9, w21, #1
    str w9, [x19, #OFF_RS_TCCNT]
    mov x9, #SZ_RTC
    ldr x10, [x19, #OFF_RS_SLOTS]
    madd x22, x21, x9, x10
    mov x0, x22
    mov x1, #SZ_RTC
    bl _pm_zero
    mov w9, #1
    str w9, [x22, #OFF_RTC_ACT]
    str x20, [x22, #OFF_RTC_OUTIDX]
    add x0, x22, #OFF_RTC_ID
    mov w1, #3
    mov x2, #128
    bl _pm_buf_init_n
    mov x0, x22
    b Lres_ret
Lres_oom:
    mov w9, #1
    str w9, [x19, #OFF_RS_HASERR]
    mov x0, #0
Lres_ret:
    b _pm_ep_24

.p2align 2
l_rs_emit_text:
    cbz x1, Lret_r0
    cbz x2, Lret_r0
    mov x9, x30
    bl _pm_pro_22m
    mov w9, #1
    str w9, [x19, #OFF_RS_SAW_TDELTA]
    add x0, x19, #OFF_RS_TEXT
    bl _pm_buf_append
    ldr x9, [x19, #OFF_RS_ONDELTA]
    cbz x9, Lret_done
    mov x0, x20
    mov x1, x21
    ldr x2, [x19, #OFF_RS_DCTX]
    blr x9
Lret_done:
    b _pm_ep_22
Lret_r0:
    ret

.p2align 2
l_rs_set_err_str:
    cbz x1, Lrse_r0
    cbz x2, Lrse_r0
    mov w9, #1
    str w9, [x0, #OFF_RS_HASERR]
    add x0, x0, #OFF_RS_ERR
    b _pm_buf_set
Lrse_r0:
    ret

.p2align 2
l_rs_set_err_rs:
    mov x9, x30
    bl _pm_pro_20m
    mov w0, w20
    bl _pm_sp
    mov x20, x0
    bl _strlen
    mov x2, x0
    mov x0, x19
    mov x1, x20
    bl l_rs_set_err_str
    b _pm_ep_20

.p2align 2
l_rs_jgs_err:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #16
    mov x0, x20
    mov w1, w21
    mov x2, sp
    bl _pm_jgs
    cbz w0, Lrje_ret
    mov x0, x19
    ldp x1, x2, [sp]
    bl l_rs_set_err_str
    mov w0, #1
Lrje_ret:
    b _pm_ep_22

.p2align 2
l_rs_extract_err_obj:
    cbz x1, Lreeo_no
    ldr w9, [x1, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lreeo_str
    mov x9, x30
    bl _pm_pro_20m
    mov w9, #1
    str w9, [x19, #OFF_RS_HASERR]
    mov w2, #RS_K_MESSAGE
    bl l_rs_jgs_err
    cbnz w0, Lreeo_yes
    mov x0, x19
    mov x1, x20
    mov w2, #RS_K_CODE
    bl l_rs_jgs_err
Lreeo_yes:
    mov w0, #1
    b _pm_ep_20
Lreeo_str:
    cmp w9, #3
    b.ne Lreeo_no
    mov x9, x30
    bl _pm_pro_20m
    ldp x1, x2, [x20, #OFF_JVAL_STR]
    bl l_rs_set_err_str
    mov w0, #1
    b _pm_ep_20
Lreeo_no:
    mov w0, #0
    ret

.p2align 2
l_rs_try_err_obj:
    mov x9, x30
    bl _pm_pro_20m
    mov x0, x20
    mov w1, #RS_K_ERROR
    bl _pm_jog
    mov x1, x0
    mov x0, x19
    bl l_rs_extract_err_obj
    b _pm_ep_20

.p2align 2
l_rs_fill_fc_slot:
    mov x9, x30
    bl _pm_pro_24m
    mov x1, x21
    bl l_rs_ensure_slot
    mov x23, x0
    cbz x23, Lrffs_ret
    mov x0, x20
    mov w1, #RS_K_CALL_ID
    add x2, x23, #OFF_RTC_ID
    mov w3, #3
    bl _pm_jgs_to_buf
    cbnz w0, Lrffs_name
    mov x0, x20
    mov w1, #RS_K_ID
    add x2, x23, #OFF_RTC_ID
    mov w3, #2
    bl _pm_jgs_to_buf
Lrffs_name:
    mov x0, x20
    mov w1, #RS_K_NAME
    add x2, x23, #OFF_RTC_NAME
    mov w3, #3
    bl _pm_jgs_to_buf
    mov x0, x20
    mov w1, #RS_K_ARGS
    add x2, x23, #OFF_RTC_ARGS
    mov w3, #3
    bl _pm_jgs_to_buf
    cbz w22, Lrffs_ret
    mov w9, #1
    str w9, [x23, #OFF_RTC_DONE]
Lrffs_ret:
    mov x0, x23
    b _pm_ep_24

.p2align 2
l_rs_parse_resp_usage:
    cbz x1, Lrpru_r0
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #48
    mov x0, x20
    mov w1, #RS_K_USAGE
    bl _pm_jog
    mov x20, x0
    cbz x20, Lrpru_done
    mov w1, #RS_RESP_USG_KEYS
    mov x2, sp
    bl _pm_jgn_u64_tbl
    stp xzr, xzr, [sp, #24]
    mov x0, x20
    mov w1, #RS_K_IN_DET
    bl _pm_jog
    cbz x0, Lrpru_store
    mov w1, #RS_RESP_DET_KEYS
    add x2, sp, #24
    bl _pm_jgn_u64_tbl
Lrpru_store:
    ldp x9, x10, [sp, #0]
    ldr x11, [sp, #16]
    ldp x12, x13, [sp, #24]
    add x14, x12, x13
    cmp x9, x14
    sub x15, x9, x14
    csel x9, x15, xzr, hi
    add x15, x19, #OFF_RS_USAGE
    stp x9, x10, [x15, #OFF_USG_IN]
    stp x12, x13, [x15, #OFF_USG_CR]
    str x11, [x15, #OFF_USG_TOT]
Lrpru_done:
    b _pm_ep_22
Lrpru_r0:
    ret

.p2align 2
l_rs_finalize_resp_obj:
    cbz x1, Lrfro_r0
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #16
    mov w9, #1
    str w9, [x19, #OFF_RS_SAW_TERM]
    bl l_rs_parse_resp_usage
    mov x0, x20
    mov w1, #RS_K_STATUS
    mov x2, sp
    bl _pm_jgs
    cbz w0, Lrfro_done
    ldp x0, x1, [sp]
    mov w2, #RS_STATUS_TBL
    bl _pm_str_table_match
    cbz w0, Lrfro_stop0
    cmp w0, #1
    b.eq Lrfro_incomp
    cmp w0, #2
    b.lt Lrfro_done
    mov w9, #3
    str w9, [x19, #OFF_RS_STOP]
    mov x0, x19
    mov x1, x20
    bl l_rs_try_err_obj
    cbnz w0, Lrfro_done
    mov x0, x19
    mov w1, #RS_ERR_FAIL
    bl l_rs_set_err_rs
    b Lrfro_done
Lrfro_incomp:
    mov x0, x20
    mov w1, #RS_K_INCOMP_D
    bl _pm_jog
    cbz x0, Lrfro_inc_err0
    mov w1, #RS_K_REASON
    mov x2, sp
    bl _pm_jgs
    cbz w0, Lrfro_inc_err0
    ldp x21, x22, [sp]
    mov x0, x21
    mov x1, x22
    mov w2, #RS_ST_MAX_OUT
    bl _pm_seq
    cbz w0, Lrfro_inc_err_r
    mov w9, #2
    str w9, [x19, #OFF_RS_STOP]
    b Lrfro_done
Lrfro_inc_err_r:
    mov w9, #3
    str w9, [x19, #OFF_RS_STOP]
    mov x0, x19
    mov w1, #RS_ERR_INCOMP_P
    bl l_rs_set_err_rs
    add x0, x19, #OFF_RS_ERR
    mov x1, x21
    mov x2, x22
    bl _pm_buf_append
    b Lrfro_done
Lrfro_inc_err0:
    mov w9, #3
    str w9, [x19, #OFF_RS_STOP]
    mov x0, x19
    mov w1, #RS_ERR_INCOMP
    bl l_rs_set_err_rs
    b Lrfro_done
Lrfro_stop0:
    str wzr, [x19, #OFF_RS_STOP]
Lrfro_done:
    b _pm_ep_24
Lrfro_r0:
    ret

.p2align 2
l_rs_emit_msg_content:
    cbz x1, Lremc_r0
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #16
    mov x0, x20
    mov w1, #RS_K_CONTENT
    bl _pm_jog
    cbz x0, Lremc_done
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #4
    b.ne Lremc_done
    ldp x21, x22, [x0, #OFF_JVAL_ARR_ITEMS]
    mov x23, #0
Lremc_loop:
    cmp x23, x22
    b.hs Lremc_done
    ldr x24, [x21, x23, lsl #3]
    cbz x24, Lremc_nx
    mov x0, x24
    mov w1, #RS_K_TYPE
    mov x2, sp
    bl _pm_jgs
    cbz w0, Lremc_nx
    ldp x25, x26, [sp]
    mov x0, x25
    mov x1, x26
    mov w2, #RS_T_OUT_TXT
    bl _pm_seq
    mov w1, #RS_K_TEXT
    cbnz w0, Lremc_get
    mov x0, x25
    mov x1, x26
    mov w2, #RS_K_REFUSAL
    bl _pm_seq
    cbz w0, Lremc_nx
    mov w1, #RS_K_REFUSAL
Lremc_get:
    mov x0, x24
    mov x2, sp
    bl _pm_jgs
    cbz w0, Lremc_nx
    mov x0, x19
    ldp x1, x2, [sp]
    bl l_rs_emit_text
Lremc_nx:
    add x23, x23, #1
    b Lremc_loop
Lremc_done:
    b _pm_ep_26
Lremc_r0:
    ret

.p2align 2
l_rs_slot_by_key:
    mov x9, x30
    bl _pm_pro_20m
    mov x0, x20
    mov w1, w2
    bl _pm_jgn_i64
    mov x1, x0
    mov x0, x19
    bl l_rs_ensure_slot
    b _pm_ep_20

.p2align 2
l_handle_resp_sse:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #16
    mov x0, x21
    mov x1, x22
    mov w2, #RS_RESP_EV_TBL
    bl _pm_str_table_match
    tbnz w0, #31, Lhrs_done
    mov w23, w0
    cmp w23, #2
    b.hs Lhrs_c2
    mov x0, x20
    mov w1, #RS_K_DELTA
    mov x2, sp
    bl _pm_jgs
    cbz w0, Lhrs_done
    mov x0, x19
    ldp x1, x2, [sp]
    bl l_rs_emit_text
    b Lhrs_done
Lhrs_c2:
    cmp w23, #4
    b.hs Lhrs_c4
    mov x0, x19
    mov x1, x20
    mov w2, #RS_K_OUTIDX
    bl l_rs_slot_by_key
    cbz x0, Lhrs_done
    add x2, x0, #OFF_RTC_ARGS
    mov w1, #RS_K_DELTA
    mov w3, #0
    cmp w23, #3
    b.ne Lhrs_fc_go
    mov w1, #RS_K_ARGS
    mov w3, #3
Lhrs_fc_go:
    mov x0, x20
    bl _pm_jgs_to_buf
    b Lhrs_done
Lhrs_c4:
    cmp w23, #6
    b.hs Lhrs_c6
    mov x0, x20
    mov w1, #RS_K_ITEM
    bl _pm_jog
    mov x24, x0
    cbz x24, Lhrs_done
    mov w1, #RS_K_TYPE
    mov x2, sp
    bl _pm_jgs
    cbz w0, Lhrs_done
    ldp x25, x26, [sp]
    mov x0, x25
    mov x1, x26
    mov w2, #RS_T_FC
    bl _pm_seq
    cbz w0, Lhrs_id_msg
    mov x0, x20
    mov w1, #RS_K_OUTIDX
    bl _pm_jgn_i64
    mov x2, x0
    mov x0, x19
    mov x1, x24
    sub w3, w23, #4
    bl l_rs_fill_fc_slot
    b Lhrs_done
Lhrs_id_msg:
    cmp w23, #5
    b.ne Lhrs_done
    mov x0, x25
    mov x1, x26
    mov w2, #RS_T_MSG
    bl _pm_seq
    cbz w0, Lhrs_done
    ldr w9, [x19, #OFF_RS_SAW_TDELTA]
    cbnz w9, Lhrs_done
    mov x0, x19
    mov x1, x24
    bl l_rs_emit_msg_content
    b Lhrs_done
Lhrs_c6:
    cmp w23, #9
    b.hs Lhrs_c9
    mov x0, x20
    mov w1, #RS_K_RESP
    bl _pm_jog
    mov x1, x0
    mov x0, x19
    bl l_rs_finalize_resp_obj
    b Lhrs_done
Lhrs_c9:
    mov w9, #1
    str w9, [x19, #OFF_RS_HASERR]
    cmp w23, #10
    b.eq Lhrs_err
    str w9, [x19, #OFF_RS_SAW_TERM]
    mov x0, x20
    mov w1, #RS_K_RESP
    bl _pm_jog
    cbz x0, Lhrs_f_def
    mov x1, x0
    mov x0, x19
    bl l_rs_try_err_obj
    cbnz w0, Lhrs_done
Lhrs_f_def:
    mov x0, x19
    mov w1, #RS_ERR_FAIL
    bl l_rs_set_err_rs
    b Lhrs_done
Lhrs_err:
    mov x0, x19
    mov x1, x20
    mov w2, #RS_K_MESSAGE
    bl l_rs_jgs_err
    cbnz w0, Lhrs_done
    mov x0, x19
    mov x1, x20
    bl l_rs_try_err_obj
    cbnz w0, Lhrs_done
    mov x0, x19
    mov x1, x20
    mov w2, #RS_K_CODE
    bl l_rs_jgs_err
Lhrs_done:
    b _pm_ep_26

.p2align 2
l_rs_parse_pm_usage:
    cbz x1, Lrppu_r0
    mov x9, x30
    bl _pm_pro_20m
    mov x0, x20
    mov w1, #RS_K_USAGE
    bl _pm_jog
    cbz x0, Lrppu_done
    mov w1, #RS_PM_USG_KEYS
    add x2, x19, #OFF_RS_USAGE
    bl _pm_jgn_u64_tbl
Lrppu_done:
    b _pm_ep_20
Lrppu_r0:
    ret

.p2align 2
l_handle_pm_sse:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #16
    mov x0, x21
    mov x1, x22
    mov w2, #RS_PM_EV_TBL
    bl _pm_str_table_match
    tbnz w0, #31, Lhps_done
    mov w23, w0
    cmp w23, #2
    b.hs Lhps_c2
    cbz w23, Lhps_td
    ldr w9, [x19, #OFF_RS_SAW_TDELTA]
    cbnz w9, Lhps_done
Lhps_td:
    mov w1, #RS_K_DELTA
    mov w9, #RS_K_CONTENT
    cmp w23, #0
    csel w1, w1, w9, eq
    mov x0, x20
    mov x2, sp
    bl _pm_jgs
    cbz w0, Lhps_done
    mov x0, x19
    ldp x1, x2, [sp]
    bl l_rs_emit_text
    b Lhps_done
Lhps_c2:
    cmp w23, #5
    b.hs Lhps_c5
    mov x0, x19
    mov x1, x20
    mov w2, #RS_PM_K_CIDX
    bl l_rs_slot_by_key
    mov x24, x0
    cbz x24, Lhps_done
    cmp w23, #3
    b.eq Lhps_tcd
    b.hi Lhps_tce
    mov x0, x20
    mov w1, #RS_K_ID
    add x2, x24, #OFF_RTC_ID
    mov w3, #2
    bl _pm_jgs_to_buf
    mov x0, x20
    mov w1, #RS_PM_K_TNAME
    add x2, x24, #OFF_RTC_NAME
    mov w3, #2
    bl _pm_jgs_to_buf
    add x0, x24, #OFF_RTC_ARGS
    bl _pm_buf_clear
    b Lhps_done
Lhps_tcd:
    mov x0, x20
    mov w1, #RS_K_DELTA
    add x2, x24, #OFF_RTC_ARGS
    mov w3, #0
    bl _pm_jgs_to_buf
    b Lhps_done
Lhps_tce:
    mov w9, #1
    str w9, [x24, #OFF_RTC_DONE]
    mov x0, x20
    mov w1, #RS_PM_K_TCALL
    bl _pm_jog
    mov x25, x0
    cbz x25, Lhps_done
    mov w1, #RS_K_ID
    add x2, x24, #OFF_RTC_ID
    mov w3, #3
    bl _pm_jgs_to_buf
    mov x0, x25
    mov w1, #RS_K_NAME
    add x2, x24, #OFF_RTC_NAME
    mov w3, #3
    bl _pm_jgs_to_buf
    mov x0, x25
    mov w1, #RS_K_ARGS
    bl _pm_jog
    cbz x0, Lhps_done
    mov x26, x0
    add x0, x24, #OFF_RTC_ARGS
    bl _pm_buf_clear
    mov x0, x26
    add x1, x24, #OFF_RTC_ARGS
    bl _pm_json_stringify
    b Lhps_done
Lhps_c5:
    mov w9, #1
    str w9, [x19, #OFF_RS_SAW_TERM]
    mov x0, x19
    mov x1, x20
    bl l_rs_parse_pm_usage
    cmp w23, #6
    b.eq Lhps_err
    mov x0, x20
    mov w1, #RS_K_REASON
    mov x2, sp
    bl _pm_jgs
    cbz w0, Lhps_done
    ldp x0, x1, [sp]
    mov w2, #RS_PM_REASON_TBL
    bl _pm_str_table_match
    add w9, w0, #1
    cmp w0, #0
    csel w9, w9, wzr, ge
    str w9, [x19, #OFF_RS_STOP]
    b Lhps_done
Lhps_err:
    mov w9, #1
    str w9, [x19, #OFF_RS_HASERR]
    mov x0, x19
    mov x1, x20
    mov w2, #RS_PM_K_ERRMSG
    bl l_rs_jgs_err
    cbnz w0, Lhps_done
    mov x0, x19
    mov x1, x20
    bl l_rs_try_err_obj
    cbnz w0, Lhps_done
    mov x0, x19
    mov x1, x20
    mov w2, #RS_K_MESSAGE
    bl l_rs_jgs_err
    cbnz w0, Lhps_done
    mov x0, x19
    mov w1, #RS_ERR_FAIL
    bl l_rs_set_err_rs
Lhps_done:
    b _pm_ep_26

.p2align 2
l_resp_handle_sse:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #16
    ldp x21, x22, [x20, #OFF_SSEV_DATA]
    cbz x21, Lrhs_done
    cbz x22, Lrhs_done
    ldr w9, [x19, #OFF_RS_SSECNT]
    add w9, w9, #1
    str w9, [x19, #OFF_RS_SSECNT]
    mov x0, x21
    mov x1, x22
    mov w2, #RS_DONE
    bl _pm_seq
    cbnz w0, Lrhs_done
    mov x0, x19
    mov x1, x21
    mov x2, x22
    bl l_rs_parse_json
    cbz x0, Lrhs_bad
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lrhs_bad
    mov x23, x0
    mov w1, #RS_K_TYPE
    mov x2, sp
    bl _pm_jgs
    cbnz w0, Lrhs_ev_ok
    ldr x24, [x20, #OFF_SSEV_EVENT]
    cbz x24, Lrhs_done
    mov x0, x24
    bl _strlen
    mov x25, x0
    b Lrhs_disp
Lrhs_ev_ok:
    ldp x24, x25, [sp]
Lrhs_disp:
    mov x0, x19
    mov x1, x23
    mov x2, x24
    mov x3, x25
    ldr w9, [x19, #OFF_RS_MODE]
    cmp w9, #RESP_MODE_RADIUS
    b.eq Lrhs_disp_pm
    bl l_handle_resp_sse
    b Lrhs_done
Lrhs_disp_pm:
    bl l_handle_pm_sse
    b Lrhs_done
Lrhs_bad:
    mov x0, x19
    mov w1, #RS_ERR_BAD_JSON
    bl l_rs_set_err_rs
Lrhs_done:
    b _pm_ep_26

.p2align 2
l_rs_drain_evs:
    mov x9, x30
    bl _pm_pro_24m
    mov x22, #0
Lrde_l:
    cmp x22, x21
    b.hs Lrde_d
    add x9, x22, x22, lsl #1
    add x23, x20, x9, lsl #3
    mov x0, x19
    mov x1, x23
    bl l_resp_handle_sse
    mov x0, x23
    bl _pm_sse_event_free
    add x22, x22, #1
    b Lrde_l
Lrde_d:
    b _pm_ep_24

.p2align 2
l_resp_parse_non_sse:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #16
    ldp x1, x2, [x19, #OFF_RS_RAW]
    bl l_rs_parse_json
    cbz x0, Lrpns_done
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lrpns_done
    mov x22, x0
    mov x0, x19
    mov x1, x22
    bl l_rs_try_err_obj
    cbnz w0, Lrpns_done
    mov x0, x19
    mov x1, x22
    mov w2, #RS_K_DETAIL
    bl l_rs_jgs_err
    cbnz w0, Lrpns_done
    ldr w9, [x19, #OFF_RS_MODE]
    cmp w9, #RESP_MODE_RADIUS
    b.eq Lrpns_done
    mov x0, x22
    mov w1, #RS_K_OUTPUT
    bl _pm_jog
    cbz x0, Lrpns_chk_st
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #4
    b.ne Lrpns_chk_st
    ldp x23, x24, [x0, #OFF_JVAL_ARR_ITEMS]
    mov x25, #0
Lrpns_loop:
    cmp x25, x24
    b.hs Lrpns_fin
    ldr x26, [x23, x25, lsl #3]
    cbz x26, Lrpns_nx
    mov x0, x26
    mov w1, #RS_K_TYPE
    mov x2, sp
    bl _pm_jgs
    cbz w0, Lrpns_nx
    ldp x20, x21, [sp]
    mov x0, x20
    mov x1, x21
    mov w2, #RS_T_MSG
    bl _pm_seq
    cbz w0, Lrpns_fc
    mov x0, x19
    mov x1, x26
    bl l_rs_emit_msg_content
    b Lrpns_nx
Lrpns_fc:
    mov x0, x20
    mov x1, x21
    mov w2, #RS_T_FC
    bl _pm_seq
    cbz w0, Lrpns_nx
    mov x0, x19
    mov x1, x26
    mov x2, x25
    mov w3, #1
    bl l_rs_fill_fc_slot
Lrpns_nx:
    add x25, x25, #1
    b Lrpns_loop
Lrpns_chk_st:
    mov x0, x22
    mov w1, #RS_K_STATUS
    mov x2, sp
    bl _pm_jgs
    cbz w0, Lrpns_done
Lrpns_fin:
    mov x0, x19
    mov x1, x22
    bl l_rs_finalize_resp_obj
Lrpns_done:
    b _pm_ep_26

.p2align 2
l_resp_parse_http_err:
    mov x9, x30
    bl _pm_pro_22m
    ldr x9, [x19, #(OFF_RS_ERR + OFF_BUF_LEN)]
    cbnz x9, Lrphe_done
    ldp x1, x2, [x19, #OFF_RS_RAW]
    bl l_rs_parse_json
    cbz x0, Lrphe_done
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lrphe_done
    mov x22, x0
    mov x0, x19
    mov x1, x22
    bl l_rs_try_err_obj
    cbnz w0, Lrphe_done
    mov x0, x19
    mov x1, x22
    mov w2, #RS_K_MESSAGE
    bl l_rs_jgs_err
    cbnz w0, Lrphe_done
    mov x0, x19
    mov x1, x22
    mov w2, #RS_K_DETAIL
    bl l_rs_jgs_err
Lrphe_done:
    b _pm_ep_22

.p2align 2
l_resp_on_bytes:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #1536
    ldr x9, [x21, #OFF_RS_SIG]
    cbz x9, Lrob_noab0
    ldarb w10, [x9]
    cbnz w10, Lrob_abort
Lrob_noab0:
    cbz x20, Lrob_ok
    ldr x9, [x21, #(OFF_RS_RAW + OFF_BUF_LEN)]
    movz x10, #0x40, lsl #16
    cmp x9, x10
    b.hs Lrob_sse
    add x0, x21, #OFF_RS_RAW
    mov x1, x19
    mov x2, x20
    bl _pm_buf_append
Lrob_sse:
    mov x22, #0
Lrob_slice:
    cmp x22, x20
    b.hs Lrob_chkab
    sub x23, x20, x22
    cmp x23, #256
    mov x9, #256
    csel x23, x23, x9, ls
    add x0, x21, #OFF_RS_SSE
    add x1, x19, x22
    mov x2, x23
    mov x3, sp
    mov x4, #64
    bl _pm_sse_push
    mov x2, x0
    mov x0, x21
    mov x1, sp
    bl l_rs_drain_evs
    add x22, x22, x23
    b Lrob_slice
Lrob_chkab:
    ldr x9, [x21, #OFF_RS_SIG]
    cbz x9, Lrob_ok
    ldarb w10, [x9]
    cbnz w10, Lrob_abort
Lrob_ok:
    mov w0, #0
    b _pm_ep_26
Lrob_abort:
    mov w0, #1
    b _pm_ep_26

.p2align 2
l_append_tools:
    mov x9, x30
    bl _pm_pro_24m
    cbz x21, Lrat_done
    mov w9, #OFF_TREG_COUNT
    ldr x22, [x21, x9]
    cbz x22, Lrat_done
    mov w1, #RS_J_TOOLS
    mov w9, #RS_PM_J_TADD
    cmp w20, #RESP_MODE_RADIUS
    csel w1, w9, w1, eq
    bl l_rbcs19
    mov x23, #0
Lrat_loop:
    cmp x23, x22
    b.hs Lrat_end
    cbz x23, Lrat_noc
    mov w1, #0x2c
    bl l_rbch19
Lrat_noc:
    add x24, x21, #OFF_TREG_TOOLS
    add x24, x24, x23, lsl #7
    mov w1, #RS_J_RT0
    mov w9, #RS_J_PMT0
    cmp w20, #RESP_MODE_RADIUS
    csel w1, w9, w1, eq
    ldr x2, [x24, #OFF_TDEF_NAME]
    bl l_rbkv19
    ldr x2, [x24, #OFF_TDEF_DESC]
    ldr x3, [x24, #OFF_TDEF_NAME]
    cmp x2, #0
    csel x2, x2, x3, ne
    mov w1, #RS_J_DESC
    bl l_rbkv19
    mov w1, #RS_J_PARAMS
    bl l_rbcs19
    mov x0, x19
    mov x1, x24
    bl l_remit_tool_schema
    cmp w20, #RESP_MODE_CODEX
    b.ne Lrat_cl
    mov w1, #RS_J_STRICT_N
    bl l_rbcs19
Lrat_cl:
    mov w1, #0x7d
    bl l_rbch19
    add x23, x23, #1
    b Lrat_loop
Lrat_end:
    mov w1, #0x5d
    bl l_rbch19
Lrat_done:
    b _pm_ep_24

.p2align 2
l_collect_sys:
    mov x9, x30
    bl _pm_pro_28m
    cbz x20, Lcs_msgs
    ldr x24, [x20, #OFF_PCFG_SYS]
    cbz x24, Lcs_msgs
    ldrb w9, [x24]
    cbz w9, Lcs_msgs
    mov x0, x19
    mov x1, x24
    bl _pm_buf_append_cstr
Lcs_msgs:
    mov x24, #0
Lcs_loop:
    cmp x24, x22
    b.hs Lcs_done
    mov x9, #SZ_PM_MSG
    madd x25, x24, x9, x21
    ldr w10, [x25, #OFF_MSG_ROLE]
    cbnz w10, Lcs_nx
    ldp x26, x27, [x25, #OFF_MSG_TEXT]
    cbz x26, Lcs_nx
    cbz x27, Lcs_nx
    ldr x12, [x19, #OFF_BUF_LEN]
    cbz x12, Lcs_app
    cmp x12, x27
    b.ne Lcs_nl
    ldr x0, [x19, #OFF_BUF_DATA]
    mov x1, x26
    mov x2, x27
    bl _memcmp
    cbz w0, Lcs_nx
Lcs_nl:
    mov w1, #RS_NL2
    bl l_rbcs19
Lcs_app:
    mov x0, x19
    mov x1, x26
    mov x2, x27
    bl _pm_buf_append
Lcs_nx:
    add x24, x24, #1
    b Lcs_loop
Lcs_done:
    b _pm_ep_28

.p2align 2
l_rappend_raw_json:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #48
    cbz x20, Lrarj_empty
    cbz x21, Lrarj_empty
    lsl x22, x21, #3
    add x22, x22, #4096
    movz x9, #0x100, lsl #16
    cmp x22, x9
    csel x22, x9, x22, hi
    mov x0, sp
    mov x1, x22
    bl _pm_arena_init
    cbnz w0, Lrarj_empty
    mov x0, sp
    mov x1, x20
    mov x2, x21
    mov x3, #0
    bl _pm_json_parse
    cbz x0, Lrarj_dest_empty
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lrarj_dest_empty
    mov x1, x19
    bl _pm_json_stringify
    mov x0, sp
    bl _pm_arena_destroy
    b _pm_ep_24
Lrarj_dest_empty:
    mov x0, sp
    bl _pm_arena_destroy
Lrarj_empty:
    mov w1, #RS_EOBJ
    bl l_rbcs19
    b _pm_ep_24

.p2align 2
l_rappend_valid_args_str:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #32
    mov x0, sp
    mov x1, #128
    bl _pm_buf_init
    mov x0, sp
    mov x1, x20
    mov x2, x21
    bl l_rappend_raw_json
    mov x0, x19
    ldp x1, x2, [sp]
    bl _pm_buf_append_json_str
    mov x0, sp
    bl _pm_buf_free
    b _pm_ep_24

.p2align 2
l_norm_pipe_id:
    mov x9, x30
    bl _pm_pro_20m
    sub sp, sp, #32
    mov x1, sp
    add x2, sp, #16
    bl l_rsplit_pipe
    ldp x0, x1, [sp]
    mov x2, x20
    mov x3, #80
    bl l_normalize_id
    b _pm_ep_20

.p2align 2
l_build_resp_body:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #240
    str x4, [sp, #0]
    str x5, [sp, #8]
    str w6, [sp, #16]
    str w7, [sp, #20]
    ldr x9, [x29, #16]
    str x9, [sp, #24]
    ldr w9, [x29, #24]
    str w9, [sp, #32]
    mov w1, #RS_J_MODEL
    ldr x2, [sp, #8]
    bl l_rbkv19
    mov w1, #RS_J_STORE_F
    bl l_rbcs19
    cmp w20, #RESP_MODE_CODEX
    b.ne Lbrb_maxtok
    add x0, sp, #48
    mov x1, #128
    bl _pm_buf_init
    ldr x3, [sp, #0]
    cmp x3, #1
    mov x9, #1
    csel x3, x9, x3, hi
    add x0, sp, #48
    mov x1, x21
    mov x2, x22
    bl l_collect_sys
    ldp x2, x3, [sp, #48]
    cbnz x3, Lbrb_csys_out
    mov w0, #RS_DEF_SYS
    bl _pm_sp
    mov x24, x0
    bl _strlen
    mov x2, x24
    mov x3, x0
Lbrb_csys_out:
    mov w1, #RS_J_INSTR
    bl l_rbkvn19
    add x0, sp, #48
    bl _pm_buf_free
    mov w1, #RS_J_CODEX_EXT
    bl l_rbcs19
    b Lbrb_tools
Lbrb_maxtok:
    ldr w9, [sp, #20]
    cbnz w9, Lbrb_tools
    ldr w24, [sp, #16]
    cbz w24, Lbrb_tools
    cmp w24, #16
    mov w9, #16
    csel w24, w9, w24, lo
    mov w1, #RS_J_MAXOUT
    bl l_rbcs19
    mov x0, x19
    mov w1, w24
    bl _pm_buf_append_u64
Lbrb_tools:
    mov x2, #0
    cbz x21, Lbrb_tcall
    ldr x2, [x21, #OFF_PCFG_TOOLS]
Lbrb_tcall:
    mov x0, x19
    mov w1, w20
    bl l_append_tools
    mov w1, #RS_J_INPUT
    bl l_rbcs19
    ldr x23, [sp, #0]
    mov x24, #-1
    ldr x9, [sp, #24]
    cbz x9, Lbrb_sys_in
    mov x0, x22
    mov x1, x23
    mov w2, #1
    bl _pm_find_last_role
    mov x24, x0
Lbrb_sys_in:
    str x24, [sp, #40]
    str xzr, [sp, #72]
    cmp w20, #RESP_MODE_CODEX
    b.eq Lbrb_mloop0
    cbz x23, Lbrb_cfg_sys
    ldr w9, [x22, #OFF_MSG_ROLE]
    cbnz w9, Lbrb_cfg_sys
    ldr x9, [x22, #OFF_MSG_TEXT_LEN]
    cbnz x9, Lbrb_mloop0
Lbrb_cfg_sys:
    cbz x21, Lbrb_mloop0
    ldr x26, [x21, #OFF_PCFG_SYS]
    cbz x26, Lbrb_mloop0
    ldrb w9, [x26]
    cbz w9, Lbrb_mloop0
    add x1, sp, #72
    bl l_rcomma19
    mov w1, #RS_J_RSYS
    mov x2, x26
    bl l_rbkv19
    mov w1, #0x7d
    bl l_rbch19
Lbrb_mloop0:
    mov x25, #0
Lbrb_mloop:
    cmp x25, x23
    b.hs Lbrb_end
    mov x9, #SZ_PM_MSG
    madd x26, x25, x9, x22
    ldr w10, [x26, #OFF_MSG_ROLE]
    cbz w10, Lbrb_m_sys
    cmp w10, #1
    b.eq Lbrb_m_user
    cmp w10, #2
    b.eq Lbrb_m_asst
    cmp w10, #3
    b.eq Lbrb_m_tr
    b Lbrb_mnext
Lbrb_m_sys:
    cmp w20, #RESP_MODE_CODEX
    b.ne Lbrb_m_sys_go
    cbz x25, Lbrb_mnext
Lbrb_m_sys_go:
    ldr x9, [x26, #OFF_MSG_TEXT_LEN]
    cbz x9, Lbrb_mnext
    add x1, sp, #72
    bl l_rcomma19
    mov w1, #RS_J_RSYS
    ldp x2, x3, [x26, #OFF_MSG_TEXT]
    bl l_rbkvn19
    mov w1, #0x7d
    bl l_rbch19
    b Lbrb_mnext
Lbrb_m_user:
    add x1, sp, #72
    bl l_rcomma19
    mov w1, #RS_J_RUSER0
    ldp x2, x3, [x26, #OFF_MSG_TEXT]
    bl l_rbkvn19
    ldr x9, [sp, #40]
    cmp x25, x9
    b.ne Lbrb_m_user_noimg
    ldr x27, [sp, #24]
    cbz x27, Lbrb_m_user_noimg
    ldr w9, [sp, #32]
    mov w10, #RS_JPEG
    mov w11, #RS_PNG
    cmp w9, #0
    csel w10, w10, w11, ne
    str x10, [sp, #80]
    ldp x9, x10, [x27, #OFF_BUF_DATA]
    stp x9, x10, [sp, #88]
    mov x0, x19
    mov w1, #RS_SCR_RUSER_IMG
    add x2, sp, #80
    bl _pm_jemit
    b Lbrb_mnext
Lbrb_m_user_noimg:
    mov w1, #RS_J_RUSER_END
    bl l_rbcs19
    b Lbrb_mnext
Lbrb_m_asst:
    ldp x2, x3, [x26, #OFF_MSG_TEXT]
    cbz x2, Lbrb_m_atc
    cbz x3, Lbrb_m_atc
    add x1, sp, #72
    bl l_rcomma19
    mov x0, x19
    mov w1, #RS_SCR_RASST
    add x2, x26, #OFF_MSG_TEXT
    bl _pm_jemit
Lbrb_m_atc:
    ldr x27, [x26, #OFF_MSG_TC_CNT]
    cbz x27, Lbrb_mnext
    mov x28, #0
Lbrb_tcl:
    cmp x28, x27
    b.hs Lbrb_mnext
    add x1, sp, #72
    bl l_rcomma19
    ldr x10, [x26, #OFF_MSG_TCS]
    add x10, x10, x28, lsl #5
    str x10, [sp, #128]
    ldr x0, [x10, #OFF_TC_ID]
    add x1, sp, #144
    bl l_norm_pipe_id
    add x9, sp, #144
    stp x9, x0, [sp, #80]
    ldr x10, [sp, #128]
    ldr x9, [x10, #OFF_TC_NAME]
    str x9, [sp, #96]
    mov x0, x19
    mov w1, #RS_SCR_RFC
    add x2, sp, #80
    bl _pm_jemit
    ldr x10, [sp, #128]
    mov x0, x19
    ldp x1, x2, [x10, #OFF_TC_ARGS]
    bl l_rappend_valid_args_str
    mov w1, #0x7d
    bl l_rbch19
    add x28, x28, #1
    b Lbrb_tcl
Lbrb_m_tr:
    add x1, sp, #72
    bl l_rcomma19
    ldr x0, [x26, #OFF_MSG_TCID]
    add x1, sp, #144
    bl l_norm_pipe_id
    add x9, sp, #144
    stp x9, x0, [sp, #80]
    ldp x2, x3, [x26, #OFF_MSG_TEXT]
    cbz x2, Lbrb_tr_def
    cbnz x3, Lbrb_tr_ok
Lbrb_tr_def:
    mov w0, #RS_NO_TOUT
    bl _pm_sp
    mov x27, x0
    bl _strlen
    mov x2, x27
    mov x3, x0
Lbrb_tr_ok:
    stp x2, x3, [sp, #96]
    mov x0, x19
    mov w1, #RS_SCR_RFCOUT
    add x2, sp, #80
    bl _pm_jemit
Lbrb_mnext:
    add x25, x25, #1
    b Lbrb_mloop
Lbrb_end:
    mov w1, #RS_J_ARR_END
    bl l_rbcs19
    b _pm_ep_28

.p2align 2
l_build_pm_body:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #160
    str x4, [sp, #0]
    str x5, [sp, #8]
    str w6, [sp, #16]
    ldr x9, [x29, #16]
    str x9, [sp, #24]
    ldr w9, [x29, #24]
    str w9, [sp, #32]
    mov w1, #RS_J_MODEL
    ldr x2, [sp, #8]
    bl l_rbkv19
    mov w1, #RS_PM_J_CTX0
    bl l_rbcs19
    str xzr, [sp, #48]
    add x0, sp, #64
    mov x1, #128
    bl _pm_buf_init
    ldr x23, [sp, #0]
    add x0, sp, #64
    mov x1, x21
    mov x2, x22
    mov x3, x23
    bl l_collect_sys
    mov x24, #0
    cbz x21, Lbpm_sys_has
    ldr x24, [x21, #OFF_PCFG_TOOLS]
Lbpm_sys_has:
    mov x25, #0
    cbz x24, Lbpm_sys_emit_chk
    mov w9, #OFF_TREG_COUNT
    ldr x25, [x24, x9]
Lbpm_sys_emit_chk:
    ldr x9, [sp, #(64 + OFF_BUF_LEN)]
    orr x10, x9, x25
    cbz x10, Lbpm_sys_free
    add x1, sp, #48
    bl l_rcomma19
    mov w1, #RS_PM_J_SYS0
    ldp x2, x3, [sp, #64]
    bl l_rbkvn19
    cbz x25, Lbpm_sys_ts
    mov x0, x19
    mov w1, #RESP_MODE_RADIUS
    mov x2, x24
    bl l_append_tools
Lbpm_sys_ts:
    mov w1, #RS_PM_J_TS
    bl l_rbcs19
    mov w1, #0x30
    bl l_rbch19
    mov w1, #0x7d
    bl l_rbch19
Lbpm_sys_free:
    add x0, sp, #64
    bl _pm_buf_free
    mov x24, #-1
    ldr x9, [sp, #24]
    cbz x9, Lbpm_lu_done
    mov x0, x22
    mov x1, x23
    mov w2, #1
    bl _pm_find_last_role
    mov x24, x0
Lbpm_lu_done:
    str x24, [sp, #40]
    mov x25, #0
Lbpm_mloop:
    cmp x25, x23
    b.hs Lbpm_end
    mov x9, #SZ_PM_MSG
    madd x26, x25, x9, x22
    ldr w10, [x26, #OFF_MSG_ROLE]
    cmp w10, #1
    b.eq Lbpm_m_user
    cmp w10, #2
    b.eq Lbpm_m_asst
    cmp w10, #3
    b.eq Lbpm_m_tr
    b Lbpm_mnext
Lbpm_m_user:
    add x1, sp, #48
    bl l_rcomma19
    ldr x9, [sp, #40]
    cmp x25, x9
    b.ne Lbpm_u_plain
    ldr x27, [sp, #24]
    cbz x27, Lbpm_u_plain
    ldp x9, x10, [x26, #OFF_MSG_TEXT]
    stp x9, x10, [sp, #96]
    ldp x9, x10, [x27, #OFF_BUF_DATA]
    stp x9, x10, [sp, #112]
    ldr w9, [sp, #32]
    mov w10, #RS_JPEG
    mov w11, #RS_PNG
    cmp w9, #0
    csel w10, w10, w11, ne
    str x10, [sp, #128]
    mov x0, x19
    mov w1, #RS_SCR_PM_USRI
    add x2, sp, #96
    bl _pm_jemit
    b Lbpm_u_ts
Lbpm_u_plain:
    mov w1, #RS_PM_J_USR0
    ldp x2, x3, [x26, #OFF_MSG_TEXT]
    bl l_rbkvn19
Lbpm_u_ts:
    mov w1, #RS_PM_J_TS
    bl l_rbcs19
    mov x0, x19
    ldr x1, [x26, #OFF_MSG_TS]
    bl _pm_buf_append_u64
    mov w1, #0x7d
    bl l_rbch19
    b Lbpm_mnext
Lbpm_m_asst:
    add x1, sp, #48
    bl l_rcomma19
    mov w1, #RS_PM_J_AST0
    bl l_rbcs19
    str xzr, [sp, #56]
    ldp x2, x3, [x26, #OFF_MSG_TEXT]
    cbz x2, Lbpm_a_tcs
    cbz x3, Lbpm_a_tcs
    add x1, sp, #56
    bl l_rcomma19
    mov w1, #RS_PM_J_BTXT
    ldp x2, x3, [x26, #OFF_MSG_TEXT]
    bl l_rbkvn19
    mov w1, #0x7d
    bl l_rbch19
Lbpm_a_tcs:
    ldr x27, [x26, #OFF_MSG_TC_CNT]
    mov x28, #0
Lbpm_a_tcl:
    cmp x28, x27
    b.hs Lbpm_a_tail
    add x1, sp, #56
    bl l_rcomma19
    ldr x10, [x26, #OFF_MSG_TCS]
    add x10, x10, x28, lsl #5
    str x10, [sp, #144]
    mov x0, x19
    mov w1, #RS_SCR_PM_BTC
    mov x2, x10
    bl _pm_jemit
    ldr x10, [sp, #144]
    mov x0, x19
    ldp x1, x2, [x10, #OFF_TC_ARGS]
    bl l_rappend_raw_json
    mov w1, #0x7d
    bl l_rbch19
    add x28, x28, #1
    b Lbpm_a_tcl
Lbpm_a_tail:
    mov x28, #0
    cbz x21, Lbpm_a_pdef
    ldr x28, [x21, #OFF_PCFG_PNAME]
    cbz x28, Lbpm_a_pdef
    ldrb w9, [x28]
    cbnz w9, Lbpm_a_pok
Lbpm_a_pdef:
    mov w0, #RS_RAD_PROV
    bl _pm_sp
    mov x28, x0
Lbpm_a_pok:
    ldr x9, [sp, #8]
    stp x28, x9, [sp, #96]
    mov w10, #RS_PM_R_TU
    mov w11, #RS_PM_R_STOP
    cmp x27, #0
    csel w10, w10, w11, ne
    str x10, [sp, #112]
    mov x0, x19
    mov w1, #RS_SCR_PM_ATAIL
    add x2, sp, #96
    bl _pm_jemit
    b Lbpm_u_ts
Lbpm_m_tr:
    add x1, sp, #48
    bl l_rcomma19
    ldp x9, x10, [x26, #OFF_MSG_TCID]
    stp x9, x10, [sp, #96]
    ldp x9, x10, [x26, #OFF_MSG_TEXT]
    stp x9, x10, [sp, #112]
    ldrb w9, [x26, #OFF_MSG_IS_ERR]
    mov w10, #RS_TRUE
    mov w11, #RS_FALSE
    cmp w9, #0
    csel w10, w10, w11, ne
    str x10, [sp, #128]
    mov x0, x19
    mov w1, #RS_SCR_PM_TR
    add x2, sp, #96
    bl _pm_jemit
    b Lbpm_u_ts
Lbpm_mnext:
    add x25, x25, #1
    b Lbpm_mloop
Lbpm_end:
    ldr w9, [sp, #16]
    str x9, [sp, #96]
    mov x0, x19
    mov w1, #RS_SCR_PM_END
    add x2, sp, #96
    bl _pm_jemit
    b _pm_ep_28

.p2align 2
l_is_codex_req:
    cbz x0, Licr_no
    mov x9, x30
    bl _pm_pro_20m
    ldr x20, [x19, #OFF_PCFG_PNAME]
    cbz x20, Licr_url
    mov x0, x20
    mov w1, #RS_CODEX_PROV
    bl _pm_scmp
    cbz w0, Licr_yes
Licr_url:
    ldr x20, [x19, #OFF_PCFG_URL]
    cbz x20, Licr_no2
    mov w0, #RS_CODEX_HOST
    bl _pm_sp
    mov x1, x0
    mov x0, x20
    bl _strstr
    cbnz x0, Licr_yes
    mov x0, x20
    bl _strlen
    mov x19, x0
    mov x0, x20
    mov x1, x19
    mov w2, #RS_CODEX_SFX_FULL
    bl _pm_sends
    cbnz w0, Licr_yes
    mov x0, x20
    mov x1, x19
    mov w2, #RS_CODEX_SFX_PART
    bl _pm_sends
    cbnz w0, Licr_yes
Licr_no2:
    mov w0, #0
    b _pm_ep_20
Licr_yes:
    mov w0, #1
    b _pm_ep_20
Licr_no:
    mov w0, #0
    ret

.p2align 2
l_strip_slashes:
    mov w1, #0x2f
    b _pm_buf_strip_char

.p2align 2
l_resolve_codex_url:
    mov x9, x30
    bl _pm_pro_22m
    mov x21, #0
    cbz x20, Lrcu_def
    ldr x21, [x20, #OFF_PCFG_URL]
    cbz x21, Lrcu_def
    ldrb w9, [x21]
    cbnz w9, Lrcu_have
Lrcu_def:
    mov w0, #RS_CODEX_DEF_URL
    bl _pm_sp
    mov x21, x0
Lrcu_have:
    mov x0, x19
    mov x1, x21
    bl _pm_buf_append_cstr
    mov x0, x19
    bl l_strip_slashes
    ldp x0, x1, [x19, #OFF_BUF_DATA]
    mov w2, #RS_CODEX_SFX_FULL
    bl _pm_sends
    cbnz w0, Lrcu_done
    ldp x0, x1, [x19, #OFF_BUF_DATA]
    mov w2, #RS_CODEX_SFX_PART
    bl _pm_sends
    mov w1, #RS_P_RESP
    mov w2, #RS_CODEX_SFX_FULL
    cmp w0, #0
    csel w1, w1, w2, ne
    bl l_rbcs19
Lrcu_done:
    b _pm_ep_22

.p2align 2
l_resolve_simple_url:
    mov x9, x30
    bl _pm_pro_26m
    mov w24, w4
    mov w25, w5
    mov w26, w6
    mov x22, #0
    cbz x20, Lrsu_env
    ldr x22, [x20, #OFF_PCFG_URL]
    cbz x22, Lrsu_env
    ldrb w9, [x22]
    cbnz w9, Lrsu_have
Lrsu_env:
    cbz w23, Lrsu_def
    mov w0, w23
    bl _pm_senv
    mov x22, x0
    cbz x22, Lrsu_def
    ldrb w9, [x22]
    cbnz w9, Lrsu_have
Lrsu_def:
    mov w0, w24
    bl _pm_sp
    mov x22, x0
Lrsu_have:
    mov x0, x19
    mov x1, x22
    bl _pm_buf_append_cstr
    mov x0, x19
    bl l_strip_slashes
    ldr x0, [x19, #OFF_BUF_DATA]
    mov w1, w25
    bl _pm_sstarts
    str w0, [x21]
    ldp x0, x1, [x19, #OFF_BUF_DATA]
    mov w2, w26
    bl _pm_sends
    cbnz w0, Lrsu_done
    mov w1, w26
    bl l_rbcs19
Lrsu_done:
    b _pm_ep_26

.p2align 2
l_az_prov_id:
    cbz x0, Lazp_def
    ldr x9, [x0, #OFF_PCFG_PNAME]
    cbz x9, Lazp_def
    ldrb w10, [x9]
    cbz w10, Lazp_def
    mov x0, x9
    ret
Lazp_def:
    mov w0, #RS_AZ_PROV
    b _pm_sp

.p2align 2
l_is_az_host:
    mov x9, x30
    bl _pm_pro_22m
    mov w0, #RS_AZ_HOSTS_TBL
    bl _pm_sp
    mov x21, x0
Liah_l:
    ldrb w9, [x21]
    cbz w9, Liah_no
    mov x0, x19
    mov x1, x20
    mov x2, x21
    bl _pm_ends_with
    cbnz w0, Liah_ret
    mov x0, x21
    bl _pm_cstr_next
    mov x21, x0
    b Liah_l
Liah_no:
    mov w0, #0
Liah_ret:
    b _pm_ep_22

.p2align 2
l_az_get_env:
    mov x9, x30
    bl _pm_pro_22m
    mov w0, w20
    bl _pm_sp
    mov x1, x0
    mov x0, x19
    mov x2, x21
    mov x3, x22
    bl _pm_auth_get_env
    b _pm_ep_22

.p2align 2
l_resolve_azure_url:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #48
    mov x0, #RESP_AZ_URL_CAP
    bl _malloc
    mov x28, x0
    cbz x28, Lrau_miss
    mov x0, x20
    bl l_az_prov_id
    mov x21, x0
    mov x0, x21
    mov w1, #RS_AZ_ENV_URL
    mov x2, x28
    mov x3, #RESP_AZ_URL_CAP
    bl l_az_get_env
    cbz w0, Lrau_res
    mov w9, #(RESP_AZ_URL_CAP - 1)
    cmp w0, w9
    b.hs Lrau_long
    mov x0, x19
    mov x1, x28
    bl _pm_buf_append_cstr
    b Lrau_chk_tmpl
Lrau_res:
    mov x0, x21
    mov w1, #RS_AZ_ENV_RES
    mov x2, x28
    mov x3, #RESP_AZ_URL_CAP
    bl l_az_get_env
    cbz w0, Lrau_cfg
    mov w9, #(RESP_AZ_URL_CAP - 1)
    cmp w0, w9
    b.hs Lrau_long
    mov x0, x28
    bl l_valid_az_res
    cbz w0, Lrau_badres
    mov w1, #RS_AZ_HTTPS
    bl l_rbcs19
    mov x0, x19
    mov x1, x28
    bl _pm_buf_append_cstr
    mov w1, #RS_AZ_DOMAIN
    bl l_rbcs19
    b Lrau_chk_tmpl
Lrau_cfg:
    cbz x20, Lrau_miss
    ldr x22, [x20, #OFF_PCFG_URL]
    cbz x22, Lrau_miss
    ldrb w9, [x22]
    cbz w9, Lrau_miss
    mov x0, x19
    mov x1, x22
    bl _pm_buf_append_cstr
Lrau_chk_tmpl:
    ldr x0, [x19, #OFF_BUF_DATA]
    mov w1, #0x7b
    bl _strchr
    cbnz x0, Lrau_miss
    mov x0, x19
    bl l_strip_slashes
    ldp x22, x23, [x19, #OFF_BUF_DATA]
    mov w0, #RS_SCHEME
    bl _pm_sp
    mov x1, x0
    mov x0, x22
    bl _strstr
    cbz x0, Lrau_resp
    sub x24, x0, x22
    add x24, x24, #3
    mov x25, x24
Lrau_hend:
    cmp x25, x23
    b.hs Lrau_hchk
    ldrb w10, [x22, x25]
    cmp w10, #0x2f
    b.eq Lrau_hchk
    cmp w10, #0x3f
    b.eq Lrau_hchk
    cmp w10, #0x3a
    b.eq Lrau_hchk
    add x25, x25, #1
    b Lrau_hend
Lrau_hchk:
    add x0, x22, x24
    sub x1, x25, x24
    bl l_is_az_host
    cbz w0, Lrau_resp
    mov x26, x25
Lrau_pstart:
    cmp x26, x23
    b.hs Lrau_pend
    ldrb w10, [x22, x26]
    cmp w10, #0x2f
    b.eq Lrau_pend
    cmp w10, #0x3f
    b.eq Lrau_pend
    add x26, x26, #1
    b Lrau_pstart
Lrau_pend:
    mov x27, x26
Lrau_pq:
    cmp x27, x23
    b.hs Lrau_ptrim
    ldrb w10, [x22, x27]
    cmp w10, #0x3f
    b.eq Lrau_ptrim
    add x27, x27, #1
    b Lrau_pq
Lrau_ptrim:
    cmp x27, x26
    b.ls Lrau_pmatch
    sub x9, x27, #1
    ldrb w10, [x22, x9]
    cmp w10, #0x2f
    b.ne Lrau_pmatch
    mov x27, x9
    b Lrau_ptrim
Lrau_pmatch:
    sub x25, x27, x26
    cbz x25, Lrau_rewrite
    add x0, x22, x26
    mov x1, x25
    mov w2, #RS_AZ_OPENAI_P
    bl _pm_seq
    cbnz w0, Lrau_rewrite
    add x0, x22, x26
    mov x1, x25
    mov w2, #RS_AZ_OAI_V1R
    bl _pm_seq
    cbz w0, Lrau_resp
Lrau_rewrite:
    str x26, [x19, #OFF_BUF_LEN]
    strb wzr, [x22, x26]
    mov w1, #RS_AZ_OAI_V1
    bl l_rbcs19
Lrau_resp:
    mov x0, x19
    bl l_strip_slashes
    ldr x0, [x19, #OFF_BUF_DATA]
    mov w1, #0x3f
    bl _strchr
    mov x22, x0
    cbnz x22, Lrau_resp_q
    ldp x0, x1, [x19, #OFF_BUF_DATA]
    mov w2, #RS_P_RESP
    bl _pm_sends
    cbnz w0, Lrau_ver
    mov w1, #RS_P_RESP
    bl l_rbcs19
    b Lrau_ver
Lrau_resp_q:
    ldr x23, [x19, #OFF_BUF_DATA]
    sub x24, x22, x23
    mov x0, x23
    mov x1, x24
    mov w2, #RS_P_RESP
    bl _pm_sends
    cbnz w0, Lrau_ver
    mov x0, sp
    mov x1, #64
    bl _pm_buf_init
    mov x0, sp
    mov x1, x22
    bl _pm_buf_append_cstr
    str x24, [x19, #OFF_BUF_LEN]
    strb wzr, [x23, x24]
    mov x0, x19
    bl l_strip_slashes
    mov w1, #RS_P_RESP
    bl l_rbcs19
    mov x0, x19
    ldp x1, x2, [sp]
    bl _pm_buf_append
    mov x0, sp
    bl _pm_buf_free
Lrau_ver:
    mov w0, #RS_AZ_APIVER_Q
    bl _pm_sp
    mov x1, x0
    ldr x0, [x19, #OFF_BUF_DATA]
    bl _strstr
    cbnz x0, Lrau_ok
    mov x0, x21
    mov w1, #RS_AZ_ENV_VER
    mov x2, x28
    mov x3, #RESP_AZ_URL_CAP
    bl l_az_get_env
    cbnz w0, Lrau_vhave
    mov w0, #RS_V1
    bl _pm_sp
    mov x22, x0
    b Lrau_vapp
Lrau_vhave:
    mov w9, #(RESP_AZ_URL_CAP - 1)
    cmp w0, w9
    b.hs Lrau_long
    mov x22, x28
Lrau_vapp:
    ldr x0, [x19, #OFF_BUF_DATA]
    mov w1, #0x3f
    bl _strchr
    mov w1, #RS_AZ_A_VER
    mov w2, #RS_AZ_Q_VER
    cmp x0, #0
    csel w1, w1, w2, ne
    bl l_rbcs19
    mov x0, x19
    mov x1, x22
    bl _pm_buf_append_cstr
Lrau_ok:
    mov w22, #0
    b Lrau_ret
Lrau_badres:
    mov w22, #2
    b Lrau_ret
Lrau_long:
    mov w22, #3
    b Lrau_ret
Lrau_miss:
    mov w22, #1
Lrau_ret:
    mov x0, x28
    bl _free
    mov w0, w22
    b _pm_ep_28

.p2align 2
l_trim_ws_right:
    cmp x1, x0
    b.ls Ltwr_d
    sub x9, x1, #1
    ldrb w10, [x9]
    cmp w10, #0x20
    ccmp w10, #0x09, #4, ne
    b.ne Ltwr_d
    mov x1, x9
    b l_trim_ws_right
Ltwr_d:
    mov x0, x1
    ret

.p2align 2
l_resolve_azure_deploy:
    mov x9, x30
    bl _pm_pro_28m
    mov x0, #RESP_AZ_MAP_CAP
    bl _malloc
    mov x26, x0
    cbz x26, Lrad_def_nf
    mov x0, x20
    bl l_az_prov_id
    mov w1, #RS_AZ_ENV_MAP
    mov x2, x26
    mov x3, #RESP_AZ_MAP_CAP
    bl l_az_get_env
    cbz w0, Lrad_def
    mov w9, #(RESP_AZ_MAP_CAP - 1)
    cmp w0, w9
    b.hs Lrad_err
    mov x23, x26
Lrad_loop:
    ldrb w9, [x23]
    cbz w9, Lrad_def
    cmp w9, #0x20
    ccmp w9, #0x09, #4, ne
    b.eq Lrad_sk
    cmp w9, #0x2c
    b.ne Lrad_ent
Lrad_sk:
    add x23, x23, #1
    b Lrad_loop
Lrad_ent:
    mov x24, x23
    mov x25, #0
Lrad_scan:
    ldrb w9, [x24]
    cbz w9, Lrad_eend
    cmp w9, #0x2c
    b.eq Lrad_eend
    cmp w9, #0x3d
    b.ne Lrad_snx
    cbnz x25, Lrad_snx
    mov x25, x24
Lrad_snx:
    add x24, x24, #1
    b Lrad_scan
Lrad_eend:
    cbz x25, Lrad_nxent
    mov x0, x23
    mov x1, x25
    bl l_trim_ws_right
    cmp x0, x23
    b.ls Lrad_nxent
    sub x1, x0, x23
    mov x0, x23
    mov x2, x19
    bl _pm_str_eq_c
    cbz w0, Lrad_nxent
    add x27, x25, #1
Lrad_vl:
    cmp x27, x24
    b.hs Lrad_nxent
    ldrb w10, [x27]
    cmp w10, #0x20
    ccmp w10, #0x09, #4, ne
    b.ne Lrad_vr0
    add x27, x27, #1
    b Lrad_vl
Lrad_vr0:
    mov x0, x27
    mov x1, x24
    bl l_trim_ws_right
    cmp x0, x27
    b.ls Lrad_nxent
    sub x25, x0, x27
    cmp x25, x22
    b.hs Lrad_err
    mov x0, x21
    mov x1, x27
    mov x2, x25
    bl _memcpy
    strb wzr, [x21, x25]
    mov x19, x21
    b Lrad_def
Lrad_nxent:
    ldrb w9, [x24]
    cbz w9, Lrad_def
    add x23, x24, #1
    b Lrad_loop
Lrad_err:
    mov x19, #0
Lrad_def:
    mov x0, x26
    bl _free
Lrad_def_nf:
    mov x0, x19
    b _pm_ep_28

.p2align 2
l_resolve_key_large:
    mov x9, x30
    bl _pm_pro_26m
    mov w23, w3
    strb wzr, [x20]
    cbz x19, Lrkl_def_env
    ldr x24, [x19, #OFF_PCFG_KEYENV]
    cbz x24, Lrkl_cat
    ldrb w9, [x24]
    cbz w9, Lrkl_cat
    mov x0, x24
    bl _getenv
    cbz x0, Lrkl_cat
    bl _strlen
    cmp x0, x21
    b.hs Lrkl_toolong
Lrkl_cat:
    mov x0, x19
    mov x1, x20
    mov x2, x21
    bl _pm_catalog_resolve_key
    cmp w0, #0
    b.lt Lrkl_toolong
    cbz w0, Lrkl_fb
    sub x9, x21, #1
    cmp w0, w9
    b.hs Lrkl_toolong
    mov w0, #1
    b _pm_ep_26
Lrkl_fb:
    ldr x9, [x19, #OFF_PCFG_KEYENV]
    cbz x9, Lrkl_def_env
    ldrb w10, [x9]
    cbnz w10, Lrkl_env_direct
Lrkl_def_env:
    cmp w23, #RESP_MODE_CODEX
    b.eq Lrkl_none
    cmp w23, #RESP_MODE_AZURE
    b.eq Lrkl_def_az
    cmp w23, #RESP_MODE_RADIUS
    b.eq Lrkl_def_rad
    cbz x19, Lrkl_def_oai
    ldr x0, [x19, #OFF_PCFG_PNAME]
    cbz x0, Lrkl_def_oai
    ldrb w9, [x0]
    cbz w9, Lrkl_def_oai
    mov w1, #RS_OAI_PROV
    bl _pm_scmp
    cbnz w0, Lrkl_none
Lrkl_def_oai:
    mov w0, #RS_OAI_ENV_KEY
    b Lrkl_def_sp
Lrkl_def_az:
    mov w0, #RS_AZ_ENV_KEY
    b Lrkl_def_sp
Lrkl_def_rad:
    mov w0, #RS_RAD_ENV_KEY
Lrkl_def_sp:
    bl _pm_sp
    mov x9, x0
Lrkl_env_direct:
    mov x0, x9
    bl _getenv
    cbz x0, Lrkl_none
    mov x25, x0
    ldrb w9, [x25]
    cbz w9, Lrkl_none
    bl _strlen
    cmp x0, x21
    b.hs Lrkl_toolong
    add x2, x0, #1
    mov x0, x20
    mov x1, x25
    bl _memcpy
    mov w0, #1
    b _pm_ep_26
Lrkl_none:
    mov w0, #0
    b _pm_ep_26
Lrkl_toolong:
    mov w0, #-1
    b _pm_ep_26

.p2align 2
l_rs_state_destroy:
    cbz x0, Lrssd_r0
    mov x9, x30
    bl _pm_pro_24m
    ldr x22, [x19, #OFF_RS_SLOTS]
    cbz x22, Lrssd_bufs
    ldr w23, [x19, #OFF_RS_TCCNT]
    mov x20, #0
Lrssd_sloop:
    cmp w20, w23
    b.hs Lrssd_fslots
    mov x9, #SZ_RTC
    madd x21, x20, x9, x22
    ldr w10, [x21, #OFF_RTC_ACT]
    cbz w10, Lrssd_snx
    add x0, x21, #OFF_RTC_ID
    mov w1, #3
    bl _pm_buf_free_n
Lrssd_snx:
    add x20, x20, #1
    b Lrssd_sloop
Lrssd_fslots:
    mov x0, x22
    bl _free
Lrssd_bufs:
    add x0, x19, #OFF_RS_SSE
    bl _pm_sse_free
    add x0, x19, #OFF_RS_ARENA
    bl _pm_arena_destroy
    add x0, x19, #OFF_RS_TEXT
    mov w1, #3
    bl _pm_buf_free_n
    mov x0, x19
    bl _free
    b _pm_ep_24
Lrssd_r0:
    ret

.p2align 2
l_rs_make_err:
    mov x9, x30
    bl _pm_pro_20m
    mov x8, x19
    mov w0, #RS_EMPTY
    bl _pm_sp
    mov w1, #3
    bl _pm_msg_assistant
    mov x0, x20
    bl _strdup
    str x0, [x19, #OFF_MSG_ERRMSG]
    b _pm_ep_20

.p2align 2
l_rs_err_rs:
    mov x9, x30
    bl _pm_pro_20m
    mov w0, w20
    bl _pm_sp
    mov x1, x0
    mov x0, x19
    bl l_rs_make_err
    b _pm_ep_20

.p2align 2
l_run_responses:
    mov x9, x30
    bl _pm_pro_28
    sub sp, sp, #1024
    mov x19, x8
    stp x0, x1, [sp, #0]
    stp x2, x3, [sp, #16]
    stp x4, x5, [sp, #32]
    mov x22, x2
    mov x23, x5
    mov w24, w6
    bl _pm_str_ensure
    tbnz w24, #31, Lrr_detect
    b Lrr_init
Lrr_detect:
    mov x0, x23
    bl l_is_codex_req
    mov w24, #RESP_MODE_CODEX
    cbnz w0, Lrr_init
    mov w24, #RESP_MODE_OAI
    cbz x23, Lrr_init
    ldr w9, [x23, #OFF_PCFG_KIND]
    cmp w9, #PM_PROV_AZURE_RESPONSES_V
    mov w10, #RESP_MODE_AZURE
    csel w24, w10, w24, eq
Lrr_init:
    stp xzr, xzr, [sp, #56]
    stp xzr, xzr, [sp, #72]
    add x0, sp, #96
    mov w1, #5
    mov x2, #128
    bl _pm_buf_init_n
    cbz x22, Lrr_noab0
    ldarb w9, [x22]
    cbnz w9, Lrr_aborted
Lrr_noab0:
    mov w0, #RS_IMAGE_ENV
    bl _pm_senv
    cbz x0, Lrr_url
    ldrb w9, [x0]
    cbz w9, Lrr_url
    add x1, sp, #192
    add x2, sp, #84
    bl l_load_image_b64
    cbz w0, Lrr_img_ok
    mov w1, #RS_ERR_IMAGE
    b Lrr_err_id
Lrr_img_ok:
    add x9, sp, #192
    str x9, [sp, #64]
Lrr_url:
    cmp w24, #RESP_MODE_CODEX
    b.ne Lrr_url_az
    add x0, sp, #96
    mov x1, x23
    bl l_resolve_codex_url
    mov w9, #1
    str w9, [sp, #80]
    b Lrr_key
Lrr_url_az:
    cmp w24, #RESP_MODE_AZURE
    b.ne Lrr_url_simp
    add x0, sp, #96
    mov x1, x23
    bl l_resolve_azure_url
    cbz w0, Lrr_url_az_ok
    cmp w0, #2
    mov w1, #RS_ERR_AZ_URL
    mov w9, #RS_ERR_AZ_RES
    csel w1, w9, w1, eq
    cmp w0, #3
    mov w9, #RS_ERR_VAL_LONG
    csel w1, w9, w1, eq
    b Lrr_err_id
Lrr_url_az_ok:
    mov w9, #1
    str w9, [sp, #80]
    b Lrr_key
Lrr_url_simp:
    add x0, sp, #96
    mov x1, x23
    add x2, sp, #80
    cmp w24, #RESP_MODE_RADIUS
    b.eq Lrr_url_rad
    mov w3, #RS_OAI_ENV_URL
    mov w4, #RS_OAI_DEF_URL
    mov w5, #RS_OAI_HOST
    mov w6, #RS_P_RESP
    b Lrr_url_sgo
Lrr_url_rad:
    mov w3, #0
    mov w4, #RS_RAD_DEF_URL
    mov w5, #RS_RAD_DEF_URL
    mov w6, #RS_P_MSGS
Lrr_url_sgo:
    bl l_resolve_simple_url
Lrr_key:
    mov x0, #RESP_KEY_CAP
    bl _malloc
    mov x25, x0
    str x25, [sp, #56]
    cbz x25, Lrr_key_err
    mov x0, x23
    mov x1, x25
    mov x2, #RESP_KEY_CAP
    mov w3, w24
    bl l_resolve_key_large
    cmp w0, #0
    b.lt Lrr_key_long
    cbnz w0, Lrr_have_key
    mov x25, #0
    ldr w9, [sp, #80]
    cbz w9, Lrr_model
Lrr_key_err:
    mov w1, #RS_ERR_KEY
    b Lrr_err_id
Lrr_key_long:
    mov w1, #RS_ERR_KEY_LONG
    b Lrr_err_id
Lrr_have_key:
    mov x0, x25
    bl _pm_has_crlf
    cbz w0, Lrr_key_ctl_ok
    mov w1, #RS_ERR_KEY_CTRL
    b Lrr_err_id
Lrr_key_ctl_ok:
    cmp w24, #RESP_MODE_CODEX
    b.ne Lrr_model
    mov x0, x25
    add x1, sp, #384
    mov x2, #128
    bl l_extract_chatgpt_acct
    cbnz w0, Lrr_model
    mov w1, #RS_ERR_ACCT
    b Lrr_err_id
Lrr_model:
    mov x26, #0
    cbz x23, Lrr_mod_env
    ldr x26, [x23, #OFF_PCFG_MODEL]
    cbz x26, Lrr_mod_env
    ldrb w9, [x26]
    cbnz w9, Lrr_mod_ok
Lrr_mod_env:
    mov w0, #RS_ENV_MOD
    bl _pm_senv
    mov x26, x0
    cbz x26, Lrr_mod_def
    ldrb w9, [x26]
    cbnz w9, Lrr_mod_ok
Lrr_mod_def:
    adrp x9, Lrmod_defs@PAGE
    add x9, x9, Lrmod_defs@PAGEOFF
    ldrh w0, [x9, w24, uxtw #1]
    bl _pm_sp
    mov x26, x0
Lrr_mod_ok:
    cmp w24, #RESP_MODE_AZURE
    b.ne Lrr_maxtok_cfg
    mov x0, x26
    mov x1, x23
    add x2, sp, #384
    mov x3, #128
    bl l_resolve_azure_deploy
    cbnz x0, Lrr_az_dep_ok
    mov w1, #RS_ERR_VAL_LONG
    b Lrr_err_id
Lrr_az_dep_ok:
    mov x26, x0
Lrr_maxtok_cfg:
    mov w27, #4096
    cbz x23, Lrr_cgpt_chk
    ldr w9, [x23, #OFF_PCFG_MAXTOK]
    cbz w9, Lrr_cgpt_chk
    mov w27, w9
Lrr_cgpt_chk:
    mov w28, #0
    cmp w24, #RESP_MODE_OAI
    b.ne Lrr_build
    cbz x25, Lrr_build
    cbz x23, Lrr_build
    ldr x0, [x23, #OFF_PCFG_PNAME]
    cbz x0, Lrr_build
    mov w1, #RS_OAI_PROV
    bl _pm_scmp
    cbnz w0, Lrr_build
    mov x0, x25
    mov w1, #RS_SK_PFX
    bl _pm_sstarts
    cbnz w0, Lrr_build
    ldr w9, [sp, #80]
    cbnz w9, Lrr_is_cgpt
    mov x0, x25
    bl l_looks_like_jwt
    cbz w0, Lrr_build
Lrr_is_cgpt:
    mov w28, #1
Lrr_build:
    sub sp, sp, #16
    ldr x9, [sp, #(16 + 64)]
    ldr w10, [sp, #(16 + 84)]
    stp x9, x10, [sp, #0]
    add x0, sp, #(16 + 120)
    mov w1, w24
    mov x2, x23
    ldp x3, x4, [sp, #(16 + 0)]
    mov x5, x26
    mov w6, w27
    mov w7, w28
    cmp w24, #RESP_MODE_RADIUS
    b.eq Lrr_build_pm
    bl l_build_resp_body
    b Lrr_build_done
Lrr_build_pm:
    bl l_build_pm_body
Lrr_build_done:
    add sp, sp, #16
    mov x0, #1
    mov x1, #SZ_RESP_STATE
    bl _calloc
    mov x28, x0
    str x28, [sp, #72]
    str w24, [x28, #OFF_RS_MODE]
    str x22, [x28, #OFF_RS_SIG]
    ldr x9, [sp, #24]
    ldr x10, [sp, #32]
    stp x9, x10, [x28, #OFF_RS_ONDELTA]
    add x0, x28, #OFF_RS_SSE
    bl _pm_sse_init
    add x0, x28, #OFF_RS_ARENA
    movz x1, #0x4, lsl #16
    bl _pm_arena_init
    add x0, x28, #OFF_RS_TEXT
    mov w1, #3
    mov x2, #512
    bl _pm_buf_init_n
    add x26, sp, #256
    mov w0, #RS_HDR_CT
    bl _pm_sp
    str x0, [x26], #8
    mov w0, #RS_HDR_ACCEPT
    bl _pm_sp
    str x0, [x26], #8
    cmp w24, #RESP_MODE_CODEX
    b.ne Lrr_hdr_auth
    mov w0, #RS_HDR_OAI_BETA
    bl _pm_sp
    str x0, [x26], #8
    mov w0, #RS_HDR_ORIG
    bl _pm_sp
    str x0, [x26], #8
    add x0, sp, #168
    mov w1, #RS_HDR_CGPT_ACCT
    bl _pm_bcs
    add x0, sp, #168
    add x1, sp, #384
    bl _pm_buf_append_cstr
    ldr x0, [sp, #(168 + OFF_BUF_DATA)]
    str x0, [x26], #8
Lrr_hdr_auth:
    cbz x25, Lrr_hdr_end
    mov w1, #RS_HDR_AUTH
    cmp w24, #RESP_MODE_AZURE
    mov w10, #RS_HDR_AZKEY
    csel w1, w10, w1, eq
    b.eq Lrr_hdr_auth_set
    cbz x23, Lrr_hdr_auth_set
    ldrb w9, [x23, #OFF_PCFG_AFLAGS]
    tst w9, #PM_AFLAG_CF_AIG_V
    mov w10, #RS_HDR_CFAIG
    csel w1, w10, w1, ne
Lrr_hdr_auth_set:
    add x0, sp, #144
    bl _pm_bcs
    add x0, sp, #144
    mov x1, x25
    bl _pm_buf_append_cstr
    ldr x0, [sp, #(144 + OFF_BUF_DATA)]
    str x0, [x26], #8
Lrr_hdr_end:
    str xzr, [x26]
    str xzr, [sp, #240]
    add x9, sp, #512
    strb wzr, [x9]
    sub sp, sp, #16
    mov x10, #256
    stp x9, x10, [sp, #0]
    ldr x0, [sp, #(16 + 96 + OFF_BUF_DATA)]
    add x1, sp, #(16 + 256)
    ldp x2, x3, [sp, #(16 + 120)]
    mov x4, x22
    adrp x5, l_resp_on_bytes@PAGE
    add x5, x5, l_resp_on_bytes@PAGEOFF
    mov x6, x28
    add x7, sp, #(16 + 240)
    bl _pm_http_stream
    add sp, sp, #16
    mov w27, w0
    ldp x0, x1, [sp, #144]
    cbz x0, Lrr_z_acct
    bl _pm_zero
Lrr_z_acct:
    add x0, sp, #384
    mov x1, #128
    bl _pm_zero
    add x0, x28, #OFF_RS_SSE
    add x1, sp, #768
    mov x2, #10
    bl _pm_sse_end
    mov x2, x0
    mov x0, x28
    add x1, sp, #768
    bl l_rs_drain_evs
    cbz x22, Lrr_chk_err
    ldarb w9, [x22]
    cbz w9, Lrr_chk_err
Lrr_aborted:
    mov x8, x19
    mov w0, #RS_EMPTY
    bl _pm_sp
    mov w1, #4
    bl _pm_msg_assistant
    b Lrr_cleanup
Lrr_err_id:
    mov x0, x19
    bl l_rs_err_rs
    b Lrr_cleanup
Lrr_chk_err:
    ldr x25, [sp, #240]
    cbz x25, Lrr_chk_rc
    sub x9, x25, #200
    cmp x9, #100
    b.lo Lrr_chk_rc
    mov x0, x28
    bl l_resp_parse_http_err
    b Lrr_do_err
Lrr_chk_rc:
    cbnz w27, Lrr_do_err
    cbz x25, Lrr_do_err
    ldr w9, [x28, #OFF_RS_HASERR]
    cbnz w9, Lrr_do_err
    ldr w9, [x28, #OFF_RS_SSECNT]
    cbnz w9, Lrr_chk_term
    mov x0, x28
    bl l_resp_parse_non_sse
    ldr w9, [x28, #OFF_RS_HASERR]
    cbnz w9, Lrr_do_err
Lrr_chk_term:
    ldr w9, [x28, #OFF_RS_SAW_TERM]
    cbnz w9, Lrr_chk_tcs
    mov x0, x28
    mov w1, #RS_ERR_NOTERM
    bl l_rs_set_err_rs
    b Lrr_do_err
Lrr_chk_tcs:
    ldr w20, [x28, #OFF_RS_TCCNT]
    cbz w20, Lrr_fin
    ldr w9, [x28, #OFF_RS_STOP]
    cmp w9, #2
    b.eq Lrr_fin
    ldr x22, [x28, #OFF_RS_SLOTS]
    cbz x22, Lrr_fin
    mov w21, #0
Lrr_tc_vloop:
    cmp w21, w20
    b.hs Lrr_fin
    mov x9, #SZ_RTC
    madd x11, x21, x9, x22
    ldr w12, [x11, #OFF_RTC_ACT]
    cbz w12, Lrr_tc_vnx
    ldr w12, [x11, #OFF_RTC_DONE]
    cbnz w12, Lrr_tc_vnx
    mov x0, x28
    mov w1, #RS_ERR_UNFIN_TC
    bl l_rs_set_err_rs
    b Lrr_do_err
Lrr_tc_vnx:
    add w21, w21, #1
    b Lrr_tc_vloop
Lrr_do_err:
    add x0, sp, #216
    mov x1, #256
    bl _pm_buf_init
    cbz x25, Lrr_err_xport
    sub x9, x25, #200
    cmp x9, #100
    b.lo Lrr_err_xport
    add x0, sp, #216
    mov w1, #RS_SCR_HTTP_ERR
    add x2, sp, #240
    bl _pm_jemit
    b Lrr_err_body
Lrr_err_xport:
    cbz w27, Lrr_err_body
    add x1, sp, #512
    ldrb w10, [x1]
    cbz w10, Lrr_err_xdef
    add x0, sp, #216
    bl _pm_buf_append_cstr
    b Lrr_err_emit
Lrr_err_xdef:
    add x0, sp, #216
    mov w1, #RS_ERR_HTTP
    bl _pm_bcs
    b Lrr_err_emit
Lrr_err_body:
    ldp x1, x2, [x28, #OFF_RS_ERR]
    cbnz x2, Lrr_err_app
    ldp x1, x2, [x28, #OFF_RS_RAW]
    cbz x2, Lrr_err_emit
    cmp x2, #240
    mov x9, #240
    csel x2, x2, x9, ls
Lrr_err_app:
    add x0, sp, #216
    bl _pm_buf_append
Lrr_err_emit:
    mov x0, x19
    ldr x1, [sp, #(216 + OFF_BUF_DATA)]
    bl l_rs_make_err
    add x0, sp, #216
    bl _pm_buf_free
    b Lrr_cleanup
Lrr_fin:
    ldr w24, [x28, #OFF_RS_TCCNT]
    ldr x25, [x28, #OFF_RS_SLOTS]
    mov w21, #0
    mov w20, #0
    cbz x25, Lrr_fin_cntd
Lrr_fin_cnt:
    cmp w20, w24
    b.hs Lrr_fin_cntd
    mov x9, #SZ_RTC
    madd x10, x20, x9, x25
    ldr w11, [x10, #OFF_RTC_ACT]
    cbz w11, Lrr_fin_cn
    ldr w11, [x10, #OFF_RTC_DONE]
    cbz w11, Lrr_fin_cn
    add w21, w21, #1
Lrr_fin_cn:
    add w20, w20, #1
    b Lrr_fin_cnt
Lrr_fin_cntd:
    mov w0, #RS_EMPTY
    bl _pm_sp
    mov x22, x0
    mov w0, #RS_EOBJ
    bl _pm_sp
    mov x23, x0
    mov x8, x19
    ldr x0, [x28, #(OFF_RS_TEXT + OFF_BUF_DATA)]
    cmp x0, #0
    csel x0, x0, x22, ne
    ldr w1, [x28, #OFF_RS_STOP]
    cbz w21, Lrr_mk
    cbnz w1, Lrr_mk
    mov w1, #1
Lrr_mk:
    bl _pm_msg_assistant
    cbz x25, Lrr_usage
    mov w20, #0
Lrr_add_tc:
    cmp w20, w24
    b.hs Lrr_usage
    mov x9, #SZ_RTC
    madd x21, x20, x9, x25
    ldr w10, [x21, #OFF_RTC_ACT]
    cbz w10, Lrr_add_nx
    ldr w10, [x21, #OFF_RTC_DONE]
    cbz w10, Lrr_add_nx
    ldp x1, x9, [x21, #OFF_RTC_ID]
    cmp x9, #0
    csel x1, x1, x22, ne
    ldp x2, x9, [x21, #OFF_RTC_NAME]
    cmp x9, #0
    csel x2, x2, x22, ne
    ldp x3, x9, [x21, #OFF_RTC_ARGS]
    cmp x9, #0
    csel x3, x3, x23, ne
    mov x0, x19
    bl _pm_msg_add_tool_call
Lrr_add_nx:
    add w20, w20, #1
    b Lrr_add_tc
Lrr_usage:
    add x14, x28, #OFF_RS_USAGE
    ldp x9, x10, [x14, #OFF_USG_IN]
    ldp x11, x12, [x14, #OFF_USG_CR]
    ldr x13, [x14, #OFF_USG_TOT]
    cbnz x13, Lrr_usg_st
    add x13, x9, x10
    add x13, x13, x11
    add x13, x13, x12
Lrr_usg_st:
    add x14, x19, #OFF_MSG_USAGE
    stp x9, x10, [x14, #OFF_USG_IN]
    stp x11, x12, [x14, #OFF_USG_CR]
    str x13, [x14, #OFF_USG_TOT]
Lrr_cleanup:
    ldr x0, [sp, #56]
    mov x1, #RESP_KEY_CAP
    bl _pm_zero_free
    ldr x0, [sp, #72]
    bl l_rs_state_destroy
    ldp x0, x1, [sp, #144]
    cbz x0, Lrr_cl_b1
    bl _pm_zero
Lrr_cl_b1:
    add x0, sp, #96
    mov w1, #5
    bl _pm_buf_free_n
    b _pm_ep_28

.globl _pm_responses_stream
.p2align 2
_pm_responses_stream:
    mov w6, #-1
    b l_run_responses

.globl _pm_pi_messages_stream
.p2align 2
_pm_pi_messages_stream:
    mov w6, #RESP_MODE_RADIUS
    b l_run_responses

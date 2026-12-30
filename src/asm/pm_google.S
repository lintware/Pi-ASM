.include "pm_asm_abi.inc"
.set PM_CLOUDS_DEFINE_BLOB, 1
.include "pm_clouds_blob_z.inc"

.equ CL_IMAGE_MAX, 0x300000
.equ CL_IMAGE_OFLAGS, 0x104
.equ CL_KEY_CAP, 8192
.equ CL_INIT_SCAP, 32
.equ CL_TSIG_CAP, 64

.section __TEXT,__const
.p2align 2
Lcl_ty_ch:
    .byte 0x2a, 0x23, 0x3f, 0x5b
.p2align 1
Lcl_ty_offs:
    .hword CS_TY_STR, CS_TY_INT, CS_TY_BOOL, CS_TY_ARR

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.globl _pm_cl_ensure
.p2align 2
_pm_cl_ensure:
    adrp x17, Lclouds_bss@PAGE
    add x17, x17, Lclouds_bss@PAGEOFF
    ldar x16, [x17]
    cmp x16, #2
    b.eq Lce_done
    mov x16, #PM_CLOUDS_BLOB_RAW_LEN
    adrp x15, Lpm_clouds_blob_z@PAGE
    add x15, x15, Lpm_clouds_blob_z@PAGEOFF
    mov x14, #PM_CLOUDS_BLOB_Z_LEN
    b _pm_zlib_unpack_once
Lce_done:
    ret

.globl _pm_cl_str
.p2align 2
_pm_cl_str:
    adrp x9, Lclouds_bss@PAGE
    add x9, x9, Lclouds_bss@PAGEOFF
    add x0, x9, w0, uxtw
    ret

.globl _pm_cl_cstr_next
.p2align 2
_pm_cl_cstr_next:
    ldrb w9, [x0], #1
    cbnz w9, _pm_cl_cstr_next
    ret

.globl _pm_cl_streq_raw
.p2align 2
_pm_cl_streq_raw:
    mov x3, #0
Lcsr_l:
    ldrb w4, [x2, x3]
    cbz w4, Lcsr_e
    cmp x3, x1
    b.hs Lcsr_n
    ldrb w5, [x0, x3]
    cmp w4, w5
    b.ne Lcsr_n
    add x3, x3, #1
    b Lcsr_l
Lcsr_e:
    cmp x3, x1
    cset w0, eq
    ret
Lcsr_n:
    mov w0, #0
    ret

.globl _pm_cl_streq
.p2align 2
_pm_cl_streq:
    adrp x9, Lclouds_bss@PAGE
    add x9, x9, Lclouds_bss@PAGEOFF
    add x2, x9, w2, uxtw
    b _pm_cl_streq_raw

.globl _pm_cl_ends_with
.p2align 2
_pm_cl_ends_with:
    adrp x9, Lclouds_bss@PAGE
    add x9, x9, Lclouds_bss@PAGEOFF
    add x2, x9, w2, uxtw
    mov x9, x2
Lcew_sl:
    ldrb w11, [x9], #1
    cbnz w11, Lcew_sl
    sub x9, x9, x2
    sub x9, x9, #1
    cmp x1, x9
    b.lo Lcew_no
    sub x11, x1, x9
    add x0, x0, x11
    mov x1, x9
    b _pm_cl_streq_raw
Lcew_no:
    mov w0, #0
    ret

.globl _pm_cl_is_valid_region
.p2align 2
_pm_cl_is_valid_region:
    cbz x0, Lcvr_no
    ldrb w9, [x0]
    cbz w9, Lcvr_no
    mov x10, #0
Lcvr_l:
    ldrb w9, [x0, x10]
    cbz w9, Lcvr_yes
    sub w11, w9, #0x61
    cmp w11, #26
    b.lo Lcvr_nx
    sub w11, w9, #0x30
    cmp w11, #10
    b.lo Lcvr_nx
    cmp w9, #0x2d
    b.ne Lcvr_no
Lcvr_nx:
    add x10, x10, #1
    b Lcvr_l
Lcvr_yes:
    mov w0, #1
    ret
Lcvr_no:
    mov w0, #0
    ret

.globl _pm_cl_has_crlf
.p2align 2
_pm_cl_has_crlf:
    cbz x0, Lchc_no
Lchc_l:
    ldrb w9, [x0], #1
    cbz w9, Lchc_no
    cmp w9, #0x0d
    b.eq Lchc_yes
    cmp w9, #0x0a
    b.ne Lchc_l
Lchc_yes:
    mov w0, #1
    ret
Lchc_no:
    mov w0, #0
    ret

.globl _pm_cl_san_tcid
.p2align 2
_pm_cl_san_tcid:
    cbz x0, Lcst_empty
    mov x9, #0
    mov x10, #0
Lcst_l:
    cmp x10, #64
    b.hs Lcst_end
    ldrb w11, [x0, x9]
    cbz w11, Lcst_end
    sub w12, w11, #0x30
    cmp w12, #10
    b.lo Lcst_ok
    sub w12, w11, #0x41
    cmp w12, #26
    b.lo Lcst_ok
    sub w12, w11, #0x61
    cmp w12, #26
    b.lo Lcst_ok
    cmp w11, #0x5f
    b.eq Lcst_ok
    cmp w11, #0x2d
    b.eq Lcst_ok
    mov w11, #0x5f
Lcst_ok:
    strb w11, [x1, x10]
    add x10, x10, #1
    add x9, x9, #1
    b Lcst_l
Lcst_end:
    strb wzr, [x1, x10]
    ret
Lcst_empty:
    strb wzr, [x1]
    ret

.globl _pm_cl_bcs
.p2align 2
_pm_cl_bcs:
    adrp x9, Lclouds_bss@PAGE
    add x9, x9, Lclouds_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_buf_append_cstr

.globl _pm_cl_bjstr
.p2align 2
_pm_cl_bjstr:
    cbnz x1, Lcbj_l0
    adrp x1, Lclouds_bss@PAGE
    add x1, x1, Lclouds_bss@PAGEOFF
    add x1, x1, #CS_EMPTY
Lcbj_l0:
    mov x2, x1
Lcbj_l1:
    ldrb w9, [x2], #1
    cbnz w9, Lcbj_l1
    sub x2, x2, x1
    sub x2, x2, #1
    b _pm_buf_append_json_str

.globl _pm_cl_bkv
.p2align 2
_pm_cl_bkv:
    mov x9, x30
    bl _pm_pro_22m
    mov x0, x19
    mov w1, w20
    bl _pm_cl_bcs
    mov x0, x19
    mov x1, x21
    bl _pm_cl_bjstr
    b _pm_ep_22

.globl _pm_cl_bkvn
.p2align 2
_pm_cl_bkvn:
    mov x9, x30
    bl _pm_pro_22m
    mov x0, x19
    mov w1, w20
    bl _pm_cl_bcs
    mov x0, x19
    mov x1, x21
    mov x2, x22
    cbnz x1, Lcbkvn_go
    mov w0, #CS_EMPTY
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    mov x2, #0
Lcbkvn_go:
    bl _pm_buf_append_json_str
    b _pm_ep_22

.globl _pm_cl_comma
.p2align 2
_pm_cl_comma:
    ldr x9, [x1]
    mov x10, #1
    str x10, [x1]
    cbz x9, Lcc_ret
    mov w1, #0x2c
    b _pm_buf_append_char
Lcc_ret:
    ret

.globl _pm_cl_strip_slash
.p2align 2
_pm_cl_strip_slash:
    ldp x10, x9, [x0]
Lcss_l:
    cbz x9, Lcss_d
    sub x11, x9, #1
    ldrb w12, [x10, x11]
    cmp w12, #0x2f
    b.ne Lcss_d
    strb wzr, [x10, x11]
    mov x9, x11
    str x9, [x0, #OFF_BUF_LEN]
    b Lcss_l
Lcss_d:
    ret

.globl _pm_cl_jog
.p2align 2
_pm_cl_jog:
    adrp x9, Lclouds_bss@PAGE
    add x9, x9, Lclouds_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_json_obj_get

.globl _pm_cl_jgs
.p2align 2
_pm_cl_jgs:
    adrp x9, Lclouds_bss@PAGE
    add x9, x9, Lclouds_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_json_get_str

.globl _pm_cl_jgn
.p2align 2
_pm_cl_jgn:
    adrp x9, Lclouds_bss@PAGE
    add x9, x9, Lclouds_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_json_get_num

.globl _pm_cl_jgb
.p2align 2
_pm_cl_jgb:
    adrp x9, Lclouds_bss@PAGE
    add x9, x9, Lclouds_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_json_get_bool

.globl _pm_cl_parse_json
.p2align 2
_pm_cl_parse_json:
    mov x9, x30
    bl _pm_pro_24m
    cbz x20, Lcpj_null
    cbz x21, Lcpj_null
    lsl x22, x21, #3
    add x22, x22, #4096
    ldr x9, [x19, #(OFF_CS_ARENA + OFF_ARENA_CAP)]
    cmp x22, x9
    b.ls Lcpj_go
    add x0, x19, #OFF_CS_ARENA
    bl _pm_arena_destroy
    add x0, x19, #OFF_CS_ARENA
    mov x1, x22
    bl _pm_arena_init
    cbnz w0, Lcpj_null
Lcpj_go:
    add x0, x19, #OFF_CS_ARENA
    bl _pm_arena_reset
    add x0, x19, #OFF_CS_ARENA
    mov x1, x20
    mov x2, x21
    mov x3, #0
    bl _pm_json_parse
    b _pm_ep_24
Lcpj_null:
    mov x0, #0
    b _pm_ep_24

.globl _pm_cl_raw_json
.p2align 2
_pm_cl_raw_json:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #32
    cbz x20, Lcrj_empty
    cbz x21, Lcrj_empty
    lsl x1, x21, #2
    add x1, x1, #4096
    mov x0, sp
    bl _pm_arena_init
    cbnz w0, Lcrj_empty
    mov x0, sp
    mov x1, x20
    mov x2, x21
    mov x3, #0
    bl _pm_json_parse
    cbz x0, Lcrj_bad
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lcrj_bad
    mov x1, x19
    bl _pm_json_stringify
    mov x0, sp
    bl _pm_arena_destroy
    b _pm_ep_22
Lcrj_bad:
    mov x0, sp
    bl _pm_arena_destroy
Lcrj_empty:
    mov x0, x19
    mov w1, #CS_EOBJ
    bl _pm_cl_bcs
    b _pm_ep_22

.globl _pm_cl_emit_schema
.p2align 2
_pm_cl_emit_schema:
    mov x9, x30
    bl _pm_pro_26m
    mov x0, x19
    mov w1, #CS_SC_HEAD
    bl _pm_cl_bcs
    cbz x20, Lces_close
    ldr x25, [x20, #OFF_TDEF_NAME]
    cbz x25, Lces_close
    mov w0, #CS_SCHEMA_TBL
    bl _pm_cl_str
    mov x21, x0
Lces_find:
    ldrb w9, [x21]
    cbz w9, Lces_custom
    mov x0, x25
    mov x1, x21
    bl _strcmp
    mov w22, w0
    mov x0, x21
    bl _pm_cl_cstr_next
    mov x21, x0
    cbz w22, Lces_props
Lces_skip:
    ldrb w9, [x21]
    cbz w9, Lces_skip1
    mov x0, x21
    bl _pm_cl_cstr_next
    mov x21, x0
    b Lces_skip
Lces_skip1:
    add x21, x21, #1
    b Lces_find
Lces_props:
    mov x22, x21
    mov w23, #0
Lces_ploop:
    ldrb w24, [x21]
    cbz w24, Lces_pend
    cbz w23, Lces_p0
    mov x0, x19
    mov w1, #0x2c
    bl _pm_buf_append_char
Lces_p0:
    mov w23, #1
    mov x25, x21
    mov w26, #CS_TY_STR
    adrp x9, Lcl_ty_ch@PAGE
    add x9, x9, Lcl_ty_ch@PAGEOFF
    mov x10, #0
Lces_tchk:
    ldrb w11, [x9, x10]
    cmp w24, w11
    b.eq Lces_thit
    add x10, x10, #1
    cmp x10, #4
    b.lo Lces_tchk
    b Lces_pemit
Lces_thit:
    add x25, x21, #1
    adrp x9, Lcl_ty_offs@PAGE
    add x9, x9, Lcl_ty_offs@PAGEOFF
    ldrh w26, [x9, x10, lsl #1]
Lces_pemit:
    mov x0, x19
    mov x1, x25
    bl _pm_cl_bjstr
    mov x0, x19
    mov w1, w26
    bl _pm_cl_bcs
    mov x0, x21
    bl _pm_cl_cstr_next
    mov x21, x0
    b Lces_ploop
Lces_pend:
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    mov x21, x22
    mov w23, #0
Lces_rloop:
    ldrb w24, [x21]
    cbz w24, Lces_rend
    cmp w24, #0x2a
    b.ne Lces_rnext
    mov w1, #CS_SC_REQ
    mov w2, #CS_COMMA
    cmp w23, #0
    csel w1, w1, w2, eq
    mov w23, #1
    mov x0, x19
    add x2, x21, #1
    bl _pm_cl_bkv
Lces_rnext:
    mov x0, x21
    bl _pm_cl_cstr_next
    mov x21, x0
    b Lces_rloop
Lces_rend:
    cbz w23, Lces_fin
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
    b Lces_fin
Lces_custom:
    ldr x22, [x20, #OFF_TDEF_REQ_CNT]
    cbz x22, Lces_close
    cmp x22, #8
    mov x9, #8
    csel x22, x22, x9, ls
    mov x23, #0
Lces_cloop:
    cmp x23, x22
    b.hs Lces_cend
    cbz x23, Lces_c0
    mov x0, x19
    mov w1, #0x2c
    bl _pm_buf_append_char
Lces_c0:
    add x9, x20, #OFF_TDEF_REQ
    ldr x1, [x9, x23, lsl #3]
    mov x0, x19
    bl _pm_cl_bjstr
    mov x0, x19
    mov w1, #CS_TY_STR
    bl _pm_cl_bcs
    add x23, x23, #1
    b Lces_cloop
Lces_cend:
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #CS_SC_REQ
    bl _pm_cl_bcs
    mov x23, #0
Lces_crloop:
    cmp x23, x22
    b.hs Lces_crend
    cbz x23, Lces_cr0
    mov x0, x19
    mov w1, #0x2c
    bl _pm_buf_append_char
Lces_cr0:
    add x9, x20, #OFF_TDEF_REQ
    ldr x1, [x9, x23, lsl #3]
    mov x0, x19
    bl _pm_cl_bjstr
    add x23, x23, #1
    b Lces_crloop
Lces_crend:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
    b Lces_fin
Lces_close:
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
Lces_fin:
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    b _pm_ep_26

.globl _pm_cl_load_image
.p2align 2
_pm_cl_load_image:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #160
    mov x24, #0
    mov x0, x19
    mov w1, #CL_IMAGE_OFLAGS
    bl _open
    tbnz w0, #31, Lcli_fail
    mov w22, w0
    mov x1, sp
    bl _fstat
    cbnz w0, Lcli_close
    ldrh w9, [sp, #OFF_STAT_MODE]
    and w9, w9, #0xf000
    cmp w9, #8, lsl #12
    b.ne Lcli_close
    ldr x23, [sp, #OFF_STAT_SIZE]
    cmp x23, #8
    b.lo Lcli_close
    cmp x23, #CL_IMAGE_MAX
    b.hi Lcli_close
    add x0, x23, x23, lsl #1
    add x0, x0, #16
    bl _malloc
    mov x24, x0
    cbz x0, Lcli_close
    mov w0, w22
    mov x1, x24
    add x2, x23, #1
    bl _read
    cmp x0, x23
    b.ne Lcli_close
    mov w0, w22
    bl _close
    ldr x9, [x24]
    mov x10, #0x5089
    movk x10, #0x474e, lsl #16
    movk x10, #0x0a0d, lsl #32
    movk x10, #0x0a1a, lsl #48
    mov w25, #0
    cmp x9, x10
    b.eq Lcli_valid
    and w9, w9, #0xffffff
    mov w10, #0xd8ff
    movk w10, #0xff, lsl #16
    cmp w9, w10
    b.ne Lcli_free
    mov w25, #1
Lcli_valid:
    str w25, [x21]
    mov w0, #CS_BASE64
    bl _pm_cl_str
    mov x9, x24
    add x10, x24, x23
    str wzr, [x10]
    add x1, x10, #4
    mov x11, x1
Lcli_enc:
    ldr w12, [x9], #3
    rev w12, w12
    ubfx w13, w12, #26, #6
    ldrb w13, [x0, x13]
    strb w13, [x11], #1
    ubfx w13, w12, #20, #6
    ldrb w13, [x0, x13]
    strb w13, [x11], #1
    ubfx w13, w12, #14, #6
    ldrb w13, [x0, x13]
    strb w13, [x11], #1
    ubfx w13, w12, #8, #6
    ldrb w13, [x0, x13]
    strb w13, [x11], #1
    cmp x9, x10
    b.lo Lcli_enc
    b.eq Lcli_app
    mov w12, #61
    strb w12, [x11, #-1]
    sub x9, x9, #1
    cmp x9, x10
    b.eq Lcli_app
    strb w12, [x11, #-2]
Lcli_app:
    sub x2, x11, x1
    mov x0, x20
    bl _pm_buf_append
    mov x0, x24
    bl _free
    mov w0, #0
    b _pm_ep_26
Lcli_close:
    mov w0, w22
    bl _close
Lcli_free:
    mov x0, x24
    bl _free
Lcli_fail:
    mov w0, #1
    b _pm_ep_26

.globl _pm_cl_find_img_user
.p2align 2
_pm_cl_find_img_user:
    mov x9, x30
    bl _pm_pro_22m
    str xzr, [x21]
    mov w0, #CS_IMAGE_ENV
    bl _pm_cl_str
    bl _getenv
    cbz x0, Lcfiu_none
    ldrb w9, [x0]
    cbz w9, Lcfiu_none
    mov x22, x0
    mov x9, x20
    mov x10, #SZ_PM_MSG
Lcfiu_l:
    cbz x9, Lcfiu_ret
    sub x9, x9, #1
    madd x11, x9, x10, x19
    ldr w12, [x11, #OFF_MSG_ROLE]
    cmp w12, #1
    b.ne Lcfiu_l
    str x11, [x21]
Lcfiu_ret:
    mov x0, x22
    b _pm_ep_22
Lcfiu_none:
    mov x0, #0
    b _pm_ep_22

.globl _pm_cl_collect_sys
.p2align 2
_pm_cl_collect_sys:
    mov x9, x30
    bl _pm_pro_26m
    cbz x20, Lccs_l0
    ldr x23, [x20, #OFF_PCFG_SYS]
    cbz x23, Lccs_l0
    ldrb w9, [x23]
    cbz w9, Lccs_l0
    mov x0, x19
    mov x1, x23
    bl _pm_buf_append_cstr
Lccs_l0:
    mov x23, #0
Lccs_loop:
    cmp x23, x22
    b.hs Lccs_done
    mov x9, #SZ_PM_MSG
    madd x24, x23, x9, x21
    ldr w10, [x24, #OFF_MSG_ROLE]
    cbnz w10, Lccs_next
    ldp x25, x26, [x24, #OFF_MSG_TEXT]
    cbz x25, Lccs_next
    cbz x26, Lccs_next
    ldr x12, [x19, #OFF_BUF_LEN]
    cbz x12, Lccs_app
    cmp x12, x26
    b.ne Lccs_nl
    ldr x0, [x19, #OFF_BUF_DATA]
    mov x1, x25
    mov x2, x26
    bl _memcmp
    cbz w0, Lccs_next
Lccs_nl:
    mov x0, x19
    mov w1, #CS_NL2
    bl _pm_cl_bcs
Lccs_app:
    mov x0, x19
    mov x1, x25
    mov x2, x26
    bl _pm_buf_append
Lccs_next:
    add x23, x23, #1
    b Lccs_loop
Lccs_done:
    b _pm_ep_26

.globl _pm_cl_urlencode
.p2align 2
_pm_cl_urlencode:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #16
    mov w0, #CS_HEX_UP
    bl _pm_cl_str
    mov x23, x0
    mov x22, #0
Lcue_l:
    cmp x22, x21
    b.hs Lcue_d
    ldrb w9, [x20, x22]
    sub w10, w9, #0x41
    cmp w10, #26
    b.lo Lcue_lit
    sub w10, w9, #0x61
    cmp w10, #26
    b.lo Lcue_lit
    sub w10, w9, #0x30
    cmp w10, #10
    b.lo Lcue_lit
    cmp w9, #0x2d
    b.eq Lcue_lit
    cmp w9, #0x2e
    b.eq Lcue_lit
    cmp w9, #0x5f
    b.eq Lcue_lit
    cmp w9, #0x7e
    b.eq Lcue_lit
    mov w10, #0x25
    strb w10, [sp, #0]
    lsr w11, w9, #4
    and w11, w11, #15
    ldrb w11, [x23, x11]
    strb w11, [sp, #1]
    and w11, w9, #15
    ldrb w11, [x23, x11]
    strb w11, [sp, #2]
    mov x0, x19
    mov x1, sp
    mov x2, #3
    bl _pm_buf_append
    b Lcue_n
Lcue_lit:
    mov x0, x19
    mov w1, w9
    bl _pm_buf_append_char
Lcue_n:
    add x22, x22, #1
    b Lcue_l
Lcue_d:
    b _pm_ep_24

.globl _pm_cl_state_new
.p2align 2
_pm_cl_state_new:
    mov x9, x30
    bl _pm_pro_24m
    mov x0, #1
    mov x1, #SZ_CLOUD_STATE
    bl _calloc
    mov x23, x0
    cbz x23, Lcsn_ret
    str w19, [x23, #OFF_CS_KIND]
    str x20, [x23, #OFF_CS_SIG]
    stp x21, x22, [x23, #OFF_CS_ONDELTA]
    mov x0, #CL_INIT_SCAP
    mov x1, #SZ_CTC
    bl _calloc
    str x0, [x23, #OFF_CS_SLOTS]
    mov w9, #CL_INIT_SCAP
    cmp x0, #0
    csel w9, w9, wzr, ne
    str w9, [x23, #OFF_CS_SCAP]
    add x0, x23, #OFF_CS_SSE
    bl _pm_sse_init
    add x0, x23, #OFF_CS_ARENA
    movz x1, #0x4, lsl #16
    bl _pm_arena_init
    add x0, x23, #OFF_CS_TEXT
    mov x1, #512
    bl _pm_buf_init
    add x0, x23, #OFF_CS_RAW
    mov x1, #1024
    bl _pm_buf_init
    add x0, x23, #OFF_CS_ERR
    mov x1, #128
    bl _pm_buf_init
Lcsn_ret:
    mov x0, x23
    b _pm_ep_24

.globl _pm_cl_state_free
.p2align 2
_pm_cl_state_free:
    cbz x0, Lcsf_ret
    mov x9, x30
    bl _pm_pro_24m
    ldr x22, [x19, #OFF_CS_SLOTS]
    cbz x22, Lcsf_bufs
    ldr w23, [x19, #OFF_CS_TCCNT]
    mov x20, #0
Lcsf_sl:
    cmp x20, x23
    b.hs Lcsf_sfree
    mov x9, #SZ_CTC
    madd x21, x20, x9, x22
    ldr x10, [x21, #OFF_CTC_ACT]
    cbz x10, Lcsf_sn
    add x0, x21, #OFF_CTC_ID
    bl _pm_buf_free
    add x0, x21, #OFF_CTC_NAME
    bl _pm_buf_free
    add x0, x21, #OFF_CTC_ARGS
    bl _pm_buf_free
Lcsf_sn:
    add x20, x20, #1
    b Lcsf_sl
Lcsf_sfree:
    mov x0, x22
    bl _free
Lcsf_bufs:
    add x0, x19, #OFF_CS_SSE
    bl _pm_sse_free
    add x0, x19, #OFF_CS_ARENA
    bl _pm_arena_destroy
    add x0, x19, #OFF_CS_TEXT
    bl _pm_buf_free
    add x0, x19, #OFF_CS_RAW
    bl _pm_buf_free
    add x0, x19, #OFF_CS_ERR
    bl _pm_buf_free
    mov x0, x19
    bl _free
    b _pm_ep_24
Lcsf_ret:
    ret

.globl _pm_cl_slot_get
.p2align 2
_pm_cl_slot_get:
    mov x9, x30
    bl _pm_pro_24m
    cmp w20, #CLOUD_MAX_TCS
    b.hs Lcsg_oom
    ldr w21, [x19, #OFF_CS_SCAP]
    cmp w20, w21
    b.lo Lcsg_have
    mov w22, w21
    cbnz w22, Lcsg_grow_l
    mov w22, #CL_INIT_SCAP
Lcsg_grow_l:
    cmp w20, w22
    b.lo Lcsg_grow_alloc
    lsl w22, w22, #1
    cmp w22, #CLOUD_MAX_TCS
    mov w9, #CLOUD_MAX_TCS
    csel w22, w22, w9, ls
    b Lcsg_grow_l
Lcsg_grow_alloc:
    mov w0, w22
    mov x1, #SZ_CTC
    bl _calloc
    mov x23, x0
    cbz x23, Lcsg_oom
    ldr x24, [x19, #OFF_CS_SLOTS]
    cbz x24, Lcsg_grow_st
    mov x9, #SZ_CTC
    mul x2, x21, x9
    mov x0, x23
    mov x1, x24
    bl _memcpy
    mov x0, x24
    bl _free
Lcsg_grow_st:
    str x23, [x19, #OFF_CS_SLOTS]
    str w22, [x19, #OFF_CS_SCAP]
Lcsg_have:
    ldr x11, [x19, #OFF_CS_SLOTS]
    cbz x11, Lcsg_oom
    mov w9, w20
    mov x10, #SZ_CTC
    madd x11, x9, x10, x11
    ldr x12, [x11, #OFF_CTC_ACT]
    mov w13, w20
    mov x20, x11
    cbnz x12, Lcsg_done
    mov x12, #1
    str x12, [x20, #OFF_CTC_ACT]
    mov x12, #-1
    str x12, [x20, #OFF_CTC_BIDX]
    add w12, w13, #1
    ldr w13, [x19, #OFF_CS_TCCNT]
    cmp w12, w13
    csel w13, w12, w13, hi
    str w13, [x19, #OFF_CS_TCCNT]
    add x0, x20, #OFF_CTC_ID
    mov x1, #64
    bl _pm_buf_init
    add x0, x20, #OFF_CTC_NAME
    mov x1, #64
    bl _pm_buf_init
    add x0, x20, #OFF_CTC_ARGS
    mov x1, #128
    bl _pm_buf_init
Lcsg_done:
    mov x0, x20
    b _pm_ep_24
Lcsg_oom:
    mov w9, #1
    str w9, [x19, #OFF_CS_HASERR]
    mov x0, #0
    b _pm_ep_24

.globl _pm_cl_slot_find_bidx
.p2align 2
_pm_cl_slot_find_bidx:
    ldr x11, [x0, #OFF_CS_SLOTS]
    cbz x11, Lcsfb_no
    ldr w9, [x0, #OFF_CS_TCCNT]
    mov x10, #0
    mov x12, #SZ_CTC
Lcsfb_l:
    cmp x10, x9
    b.hs Lcsfb_no
    madd x13, x10, x12, x11
    ldr x14, [x13, #OFF_CTC_ACT]
    cbz x14, Lcsfb_n
    ldr x14, [x13, #OFF_CTC_BIDX]
    cmp x14, x1
    b.eq Lcsfb_hit
Lcsfb_n:
    add x10, x10, #1
    b Lcsfb_l
Lcsfb_hit:
    mov x0, x13
    ret
Lcsfb_no:
    mov x0, #0
    ret

.globl _pm_cl_slot_find_id
.p2align 2
_pm_cl_slot_find_id:
    mov x9, x30
    bl _pm_pro_26m
    cbz x20, Lcsfi_no
    cbz x21, Lcsfi_no
    ldr x22, [x19, #OFF_CS_SLOTS]
    cbz x22, Lcsfi_no
    ldr w23, [x19, #OFF_CS_TCCNT]
    mov x24, #0
Lcsfi_l:
    cmp x24, x23
    b.hs Lcsfi_no
    mov x9, #SZ_CTC
    madd x25, x24, x9, x22
    ldr x10, [x25, #OFF_CTC_ACT]
    cbz x10, Lcsfi_n
    ldp x0, x10, [x25, #OFF_CTC_ID]
    cmp x10, x21
    b.ne Lcsfi_n
    mov x1, x20
    mov x2, x21
    bl _memcmp
    cbz w0, Lcsfi_hit
Lcsfi_n:
    add x24, x24, #1
    b Lcsfi_l
Lcsfi_hit:
    mov x0, x25
    b _pm_ep_26
Lcsfi_no:
    mov x0, #0
    b _pm_ep_26

.globl _pm_cl_emit_text
.p2align 2
_pm_cl_emit_text:
    cbz x1, Lcet_ret
    cbz x2, Lcet_ret
    mov x9, x30
    bl _pm_pro_22m
    add x0, x19, #OFF_CS_TEXT
    bl _pm_buf_append
    ldr x9, [x19, #OFF_CS_ONDELTA]
    cbz x9, Lcet_done
    mov x0, x20
    mov x1, x21
    ldr x2, [x19, #OFF_CS_DCTX]
    blr x9
Lcet_done:
    b _pm_ep_22
Lcet_ret:
    ret

.globl _pm_cl_set_err_obj
.p2align 2
_pm_cl_set_err_obj:
    cbz x1, Lcseo_no
    ldr w9, [x1, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.eq Lcseo_obj
    cmp w9, #3
    b.ne Lcseo_no
    mov x9, x30
    bl _pm_pro_20m
    mov w9, #1
    str w9, [x19, #OFF_CS_HASERR]
    add x0, x19, #OFF_CS_ERR
    bl _pm_buf_clear
    add x0, x19, #OFF_CS_ERR
    ldp x1, x2, [x20, #OFF_JVAL_STR]
    bl _pm_buf_append
    mov w0, #1
    b _pm_ep_20
Lcseo_obj:
    mov x9, x30
    bl _pm_pro_20m
    sub sp, sp, #16
    mov w9, #1
    str w9, [x19, #OFF_CS_HASERR]
    mov x0, x20
    mov w1, #CS_K_MESSAGE
    mov x2, sp
    bl _pm_cl_jgs
    cbnz w0, Lcseo_set
    mov x0, x20
    mov w1, #CS_B_K_MSG_CAP
    mov x2, sp
    bl _pm_cl_jgs
    cbnz w0, Lcseo_set
    mov x0, x20
    mov w1, #CS_K_DETAIL
    mov x2, sp
    bl _pm_cl_jgs
    cbz w0, Lcseo_yes
Lcseo_set:
    add x0, x19, #OFF_CS_ERR
    bl _pm_buf_clear
    add x0, x19, #OFF_CS_ERR
    ldp x1, x2, [sp]
    bl _pm_buf_append
Lcseo_yes:
    mov w0, #1
    b _pm_ep_20
Lcseo_no:
    mov w0, #0
    ret

.globl _pm_cl_make_err
.p2align 2
_pm_cl_make_err:
    mov x9, x30
    bl _pm_pro_20m
    mov x8, x19
    mov w0, #CS_EMPTY
    bl _pm_cl_str
    mov w1, #3
    bl _pm_msg_assistant
    mov x0, x20
    bl _strdup
    str x0, [x19, #OFF_MSG_ERRMSG]
    b _pm_ep_20

.globl _pm_cl_finish
.p2align 2
_pm_cl_finish:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #32
    mov x23, x4
    ldr x9, [x20, #OFF_CS_SIG]
    cbz x9, Lcf_noab
    ldarb w10, [x9]
    cbz w10, Lcf_noab
    mov x8, x19
    mov w0, #CS_EMPTY
    bl _pm_cl_str
    mov w1, #4
    bl _pm_msg_assistant
    b _pm_ep_28
Lcf_noab:
    cbnz w21, Lcf_err
    cmp x22, #200
    b.lt Lcf_http_bad
    cmp x22, #300
    b.ge Lcf_http_bad
    ldr w9, [x20, #OFF_CS_HASERR]
    cbnz w9, Lcf_err
    ldr w9, [x20, #OFF_CS_GOTFIN]
    cbnz w9, Lcf_ok
    ldr x9, [x20, #(OFF_CS_ERR + OFF_BUF_LEN)]
    cbnz x9, Lcf_err
    add x0, x20, #OFF_CS_ERR
    mov w1, #CS_ERR_NOTERM
    bl _pm_cl_bcs
    b Lcf_err
Lcf_http_bad:
Lcf_err:
    mov x0, sp
    mov x1, #256
    bl _pm_buf_init
    cbz x22, Lcf_err_tr
    cmp x22, #200
    b.lt Lcf_err_http
    cmp x22, #300
    b.lt Lcf_err_tr
Lcf_err_http:
    mov x0, sp
    mov w1, #CS_HTTP
    bl _pm_cl_bcs
    mov x0, sp
    mov x1, x22
    bl _pm_buf_append_u64
    mov x0, sp
    mov w1, #CS_COLSP
    bl _pm_cl_bcs
    b Lcf_err_body
Lcf_err_tr:
    cbz w21, Lcf_err_body
    cbz x23, Lcf_err_body
    ldrb w9, [x23]
    cbz w9, Lcf_err_body
    mov x0, sp
    mov x1, x23
    bl _pm_buf_append_cstr
    ldr x9, [x20, #(OFF_CS_ERR + OFF_BUF_LEN)]
    cbz x9, Lcf_err_emit
    mov x0, sp
    mov w1, #CS_COLSP
    bl _pm_cl_bcs
Lcf_err_body:
    ldp x1, x2, [x20, #OFF_CS_ERR]
    cbnz x2, Lcf_err_app
    ldp x1, x2, [x20, #OFF_CS_RAW]
    cbz x2, Lcf_err_emit
    cmp x2, #240
    mov x9, #240
    csel x2, x2, x9, ls
Lcf_err_app:
    mov x0, sp
    bl _pm_buf_append
Lcf_err_emit:
    mov x0, x19
    ldr x1, [sp, #OFF_BUF_DATA]
    bl _pm_cl_make_err
    mov x0, sp
    bl _pm_buf_free
    b _pm_ep_28
Lcf_ok:
    ldr w24, [x20, #OFF_CS_TCCNT]
    mov w0, #CS_EMPTY
    bl _pm_cl_str
    mov x25, x0
    mov w0, #CS_EOBJ
    bl _pm_cl_str
    mov x26, x0
    mov x8, x19
    ldr x0, [x20, #(OFF_CS_TEXT + OFF_BUF_DATA)]
    cmp x0, #0
    csel x0, x0, x25, ne
    ldr w1, [x20, #OFF_CS_STOP]
    cbz w24, Lcf_mk
    cbnz w1, Lcf_mk
    mov w1, #1
Lcf_mk:
    bl _pm_msg_assistant
    ldr x27, [x20, #OFF_CS_SLOTS]
    cbz x27, Lcf_usg
    mov x21, #0
Lcf_tc:
    cmp x21, x24
    b.hs Lcf_usg
    mov x9, #SZ_CTC
    madd x22, x21, x9, x27
    ldr x10, [x22, #OFF_CTC_ACT]
    cbz x10, Lcf_tcn
    ldp x1, x9, [x22, #OFF_CTC_ID]
    cmp x9, #0
    csel x1, x1, x25, ne
    ldp x2, x9, [x22, #OFF_CTC_NAME]
    cmp x9, #0
    csel x2, x2, x25, ne
    ldp x3, x9, [x22, #OFF_CTC_ARGS]
    cmp x9, #0
    csel x3, x3, x26, ne
    mov x0, x19
    bl _pm_msg_add_tool_call
Lcf_tcn:
    add x21, x21, #1
    b Lcf_tc
Lcf_usg:
    ldp x9, x10, [x20, #(OFF_CS_USAGE + OFF_USG_IN)]
    ldp x11, x12, [x20, #(OFF_CS_USAGE + OFF_USG_CR)]
    ldr x13, [x20, #(OFF_CS_USAGE + OFF_USG_TOT)]
    cbnz x13, Lcf_usg_st
    add x13, x9, x10
    add x13, x13, x11
    add x13, x13, x12
Lcf_usg_st:
    stp x9, x10, [x19, #(OFF_MSG_USAGE + OFF_USG_IN)]
    stp x11, x12, [x19, #(OFF_MSG_USAGE + OFF_USG_CR)]
    str x13, [x19, #(OFF_MSG_USAGE + OFF_USG_TOT)]
    b _pm_ep_28

.globl _pm_cl_get_env_checked
.p2align 2
_pm_cl_get_env_checked:
    mov x9, x30
    bl _pm_pro_24m
    cbz x21, Lcgec_0
    cbz x22, Lcgec_0
    strb wzr, [x21]
    mov x0, x19
    mov x1, x20
    mov x2, x21
    mov x3, x22
    bl _pm_auth_get_env
    mov w23, w0
    cbz w23, Lcgec_0
    sub x9, x22, #1
    cmp x23, x9
    b.hs Lcgec_long
    mov x0, x21
    bl _pm_cl_has_crlf
    cbnz w0, Lcgec_crlf
    mov w0, w23
    b _pm_ep_24
Lcgec_long:
    strb wzr, [x21]
    mov w0, #-1
    b _pm_ep_24
Lcgec_crlf:
    strb wzr, [x21]
    mov w0, #-2
    b _pm_ep_24
Lcgec_0:
    mov w0, #0
    b _pm_ep_24

.globl _pm_cl_resolve_key
.p2align 2
_pm_cl_resolve_key:
    mov x9, x30
    bl _pm_pro_26m
    cbz x21, Lcrk_0
    cbz x22, Lcrk_0
    strb wzr, [x21]
    cbz x19, Lcrk_chk_def_env
    ldr x23, [x19, #OFF_PCFG_KEYENV]
    cbz x23, Lcrk_chk_def_env
    ldrb w9, [x23]
    cbz w9, Lcrk_chk_def_env
    mov x0, x23
    bl _getenv
    cbz x0, Lcrk_cat
    bl _strlen
    cmp x0, x22
    b.hs Lcrk_too_long
    b Lcrk_cat
Lcrk_chk_def_env:
    cbz w20, Lcrk_cat
    mov w0, w20
    bl _pm_cl_str
    bl _getenv
    cbz x0, Lcrk_cat
    bl _strlen
    cmp x0, x22
    b.hs Lcrk_too_long
Lcrk_cat:
    cbz x19, Lcrk_def
    mov x0, x19
    mov x1, x21
    mov x2, x22
    bl _pm_catalog_resolve_key
    mov w24, w0
    cbz w24, Lcrk_fb
    sub x9, x22, #1
    cmp x24, x9
    b.hs Lcrk_too_long
    mov x0, x21
    bl _pm_cl_has_crlf
    cbnz w0, Lcrk_crlf
    mov w0, w24
    b Lcrk_ret
Lcrk_fb:
    ldr x23, [x19, #OFF_PCFG_KEYENV]
    cbz x23, Lcrk_def
    ldrb w9, [x23]
    cbz w9, Lcrk_def
    mov x0, x23
    bl _getenv
    cbz x0, Lcrk_0
    ldrb w9, [x0]
    cbz w9, Lcrk_0
    b Lcrk_copy
Lcrk_def:
    cbz w20, Lcrk_0
    mov w0, w20
    bl _pm_cl_str
    bl _getenv
    cbz x0, Lcrk_0
    ldrb w9, [x0]
    cbz w9, Lcrk_0
Lcrk_copy:
    mov x23, x0
    bl _strlen
    cmp x0, x22
    b.hs Lcrk_too_long
    mov x25, x0
    mov x0, x23
    bl _pm_cl_has_crlf
    cbnz w0, Lcrk_crlf
    mov x1, x23
    add x2, x25, #1
    mov x0, x21
    bl _memcpy
    mov w0, w25
    b Lcrk_ret
Lcrk_too_long:
    strb wzr, [x21]
    mov w0, #-1
    b Lcrk_ret
Lcrk_crlf:
    strb wzr, [x21]
    mov w0, #-2
    b Lcrk_ret
Lcrk_0:
    mov w0, #0
Lcrk_ret:
    b _pm_ep_26

.p2align 2
l_g_valid_b64_sig:
    cbz x0, Lgvbs_no
    cbz x1, Lgvbs_no
    tst x1, #3
    b.ne Lgvbs_no
    mov x9, #0
Lgvbs_l:
    cmp x9, x1
    b.hs Lgvbs_yes
    ldrb w10, [x0, x9]
    sub w11, w10, #0x41
    cmp w11, #26
    b.lo Lgvbs_nx
    sub w11, w10, #0x61
    cmp w11, #26
    b.lo Lgvbs_nx
    sub w11, w10, #0x30
    cmp w11, #10
    b.lo Lgvbs_nx
    cmp w10, #0x2b
    b.eq Lgvbs_nx
    cmp w10, #0x2f
    b.eq Lgvbs_nx
    cmp w10, #0x3d
    b.ne Lgvbs_no
Lgvbs_nx:
    add x9, x9, #1
    b Lgvbs_l
Lgvbs_yes:
    mov w0, #1
    ret
Lgvbs_no:
    mov w0, #0
    ret

.p2align 2
l_g_tsig_lock:
    adrp x9, Lg_tsig_lock@PAGE
    add x9, x9, Lg_tsig_lock@PAGEOFF
Lgtl_spin:
    mov w10, #0
    mov w11, #1
    casal w10, w11, [x9]
    cbz w10, Lgtl_done
    yield
    b Lgtl_spin
Lgtl_done:
    ret

.p2align 2
l_g_tsig_unlock:
    adrp x9, Lg_tsig_lock@PAGE
    add x9, x9, Lg_tsig_lock@PAGEOFF
    stlr wzr, [x9]
    ret

.p2align 2
l_g_tsig_put:
    mov x9, x30
    bl _pm_pro_28m
    cbz x19, Lgtp_ret
    cbz x20, Lgtp_ret
    mov x0, x21
    mov x1, x22
    bl l_g_valid_b64_sig
    cbz w0, Lgtp_ret
    mov x0, x19
    mov x1, x20
    bl _strndup
    mov x23, x0
    cbz x23, Lgtp_ret
    mov x0, x21
    mov x1, x22
    bl _strndup
    mov x24, x0
    cbz x24, Lgtp_f1
    bl l_g_tsig_lock
    adrp x25, Lg_tsig_ring@PAGE
    add x25, x25, Lg_tsig_ring@PAGEOFF
    mov x26, #0
Lgtp_find:
    cmp x26, #CL_TSIG_CAP
    b.hs Lgtp_ins
    add x27, x25, x26, lsl #4
    ldr x0, [x27]
    cbz x0, Lgtp_fnx
    mov x1, x23
    bl _strcmp
    cbnz w0, Lgtp_fnx
    ldr x0, [x27, #8]
    bl _free
    str x24, [x27, #8]
    bl l_g_tsig_unlock
    mov x0, x23
    bl _free
    b Lgtp_ret
Lgtp_fnx:
    add x26, x26, #1
    b Lgtp_find
Lgtp_ins:
    adrp x26, Lg_tsig_idx@PAGE
    add x26, x26, Lg_tsig_idx@PAGEOFF
    ldr w27, [x26]
    and w28, w27, #(CL_TSIG_CAP - 1)
    add w27, w27, #1
    str w27, [x26]
    add x27, x25, w28, uxtw #4
    ldr x0, [x27, #0]
    cbz x0, Lgtp_f2
    bl _free
Lgtp_f2:
    ldr x0, [x27, #8]
    cbz x0, Lgtp_st
    bl _free
Lgtp_st:
    stp x23, x24, [x27]
    bl l_g_tsig_unlock
    b Lgtp_ret
Lgtp_f1:
    mov x0, x23
    bl _free
Lgtp_ret:
    b _pm_ep_28

.p2align 2
l_g_tsig_get:
    mov x9, x30
    bl _pm_pro_26m
    cbz x19, Lgtg_no
    ldrb w9, [x19]
    cbz w9, Lgtg_no
    bl l_g_tsig_lock
    adrp x21, Lg_tsig_ring@PAGE
    add x21, x21, Lg_tsig_ring@PAGEOFF
    mov x22, #0
Lgtg_l:
    cmp x22, #CL_TSIG_CAP
    b.hs Lgtg_miss
    add x23, x21, x22, lsl #4
    ldr x0, [x23, #0]
    cbz x0, Lgtg_nx
    mov x1, x19
    bl _strcmp
    cbnz w0, Lgtg_nx
    ldr x24, [x23, #8]
    cbz x24, Lgtg_nx
    mov x0, x20
    mov x1, x24
    bl _pm_buf_append_cstr
    bl l_g_tsig_unlock
    mov w0, #1
    b _pm_ep_26
Lgtg_nx:
    add x22, x22, #1
    b Lgtg_l
Lgtg_miss:
    bl l_g_tsig_unlock
Lgtg_no:
    mov w0, #0
    b _pm_ep_26

.p2align 2
l_g_req_tcid:
    cbz x0, Lgrt_no
    mov x9, x30
    bl _pm_pro_20m
    mov w0, #CS_G_CLAUDE_PFX
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    mov x2, #7
    bl _strncmp
    cbz w0, Lgrt_yes
    mov w0, #CS_G_GPTOSS_PFX
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    mov x2, #8
    bl _strncmp
    cbz w0, Lgrt_yes
    mov w0, #CS_G_GEMINI_PFX
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    mov x2, #7
    bl _strncmp
    cbnz w0, Lgrt_no2
    ldrb w9, [x19, #7]
    sub w9, w9, #0x30
    cmp w9, #10
    b.hs Lgrt_no2
    cmp w9, #3
    b.hs Lgrt_yes
    ldrb w10, [x19, #8]
    sub w10, w10, #0x30
    cmp w10, #10
    b.lo Lgrt_yes
Lgrt_no2:
    mov w0, #0
    b _pm_ep_20
Lgrt_yes:
    mov w0, #1
    b _pm_ep_20
Lgrt_no:
    mov w0, #0
    ret

.p2align 2
l_g_is_placeholder_key:
    cbz x0, Lgpk_yes
    ldrb w9, [x0]
    cbz w9, Lgpk_yes
    mov x9, x30
    bl _pm_pro_20m
    mov w0, #CS_V_MARKER
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    bl _strcmp
    cbz w0, Lgpk_yes2
    ldrb w9, [x19]
    cmp w9, #0x3c
    b.ne Lgpk_no2
    mov x0, x19
    bl _strlen
    cmp x0, #2
    b.lo Lgpk_no2
    sub x0, x0, #1
    ldrb w9, [x19, x0]
    cmp w9, #0x3e
    b.eq Lgpk_yes2
Lgpk_no2:
    mov w0, #0
    b _pm_ep_20
Lgpk_yes2:
    mov w0, #1
    b _pm_ep_20
Lgpk_yes:
    mov w0, #1
    ret

.p2align 2
l_g_has_api_ver:
    mov x9, x30
    bl _pm_pro_20m
    mov w0, #CS_V_P_V1
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    bl _strstr
    cbnz x0, Lghv_yes
    mov w0, #CS_V_P_V1B
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    bl _strstr
    cmp x0, #0
    cset w0, ne
    b _pm_ep_20
Lghv_yes:
    mov w0, #1
    b _pm_ep_20

.p2align 2
l_g_build_body:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #192
    mov x23, x4
    mov w24, w5
    mov x0, x23
    bl l_g_req_tcid
    str w0, [sp, #96]
    mov x0, x19
    mov w1, #0x7b
    bl _pm_buf_append_char
    mov x0, sp
    mov x1, #128
    bl _pm_buf_init
    mov x0, sp
    mov x1, x20
    mov x2, x21
    mov x3, x22
    bl _pm_cl_collect_sys
    ldp x2, x3, [sp]
    cbz x3, Lgbb_sys_fr
    mov x0, x19
    mov w1, #CS_G_J_SYS
    bl _pm_cl_bkvn
    mov x0, x19
    mov w1, #CS_G_J_SYS_END
    bl _pm_cl_bcs
Lgbb_sys_fr:
    mov x0, sp
    bl _pm_buf_free
    mov x0, x21
    mov x1, x22
    add x2, sp, #64
    bl _pm_cl_find_img_user
    str x0, [sp, #72]
    mov x0, x19
    mov w1, #CS_G_J_CONT0
    bl _pm_cl_bcs
    str xzr, [sp, #32]
    mov x25, #0
Lgbb_mloop:
    cmp x25, x22
    b.hs Lgbb_mend
    mov x9, #SZ_PM_MSG
    madd x26, x25, x9, x21
    ldr w10, [x26, #OFF_MSG_ROLE]
    cmp w10, #1
    b.eq Lgbb_user
    cmp w10, #2
    b.eq Lgbb_asst
    cmp w10, #3
    b.eq Lgbb_tr
    add x25, x25, #1
    b Lgbb_mloop
Lgbb_user:
    mov x0, x19
    add x1, sp, #32
    bl _pm_cl_comma
    mov x0, x19
    mov w1, #CS_G_J_U0
    bl _pm_cl_bcs
    mov x0, x19
    mov w1, #CS_G_J_PTXT
    ldp x2, x3, [x26, #OFF_MSG_TEXT]
    bl _pm_cl_bkvn
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    ldr x9, [sp, #64]
    cmp x26, x9
    b.ne Lgbb_u_close
    mov x0, sp
    mov x1, #1024
    bl _pm_buf_init
    ldr x0, [sp, #72]
    mov x1, sp
    add x2, sp, #80
    bl _pm_cl_load_image
    cbz w0, Lgbb_u_imgok
    mov x0, sp
    bl _pm_buf_free
    mov w0, #1
    b _pm_ep_28
Lgbb_u_imgok:
    mov x0, x19
    mov w1, #0x2c
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #CS_G_J_PIMG0
    bl _pm_cl_bcs
    ldr w9, [sp, #80]
    mov w1, #CS_PNG
    mov w2, #CS_JPEG
    cmp w9, #0
    csel w1, w1, w2, eq
    mov x0, x19
    bl _pm_cl_bcs
    mov x0, x19
    mov w1, #CS_G_J_PIMG1
    bl _pm_cl_bcs
    mov x0, x19
    ldp x1, x2, [sp]
    bl _pm_buf_append
    mov x0, x19
    mov w1, #CS_G_J_PIMG2
    bl _pm_cl_bcs
    mov x0, sp
    bl _pm_buf_free
Lgbb_u_close:
    mov x0, x19
    mov w1, #CS_G_J_ARR_END
    bl _pm_cl_bcs
    add x25, x25, #1
    b Lgbb_mloop
Lgbb_asst:
    ldr x27, [x26, #OFF_MSG_TC_CNT]
    ldp x9, x10, [x26, #OFF_MSG_TEXT]
    cbnz x27, Lgbb_a_go
    cbz x10, Lgbb_a_skip
Lgbb_a_go:
    mov x0, x19
    add x1, sp, #32
    bl _pm_cl_comma
    mov x0, x19
    mov w1, #CS_G_J_M0
    bl _pm_cl_bcs
    str xzr, [sp, #40]
    ldp x2, x3, [x26, #OFF_MSG_TEXT]
    cbz x2, Lgbb_a_tcs
    cbz x3, Lgbb_a_tcs
    mov x0, x19
    add x1, sp, #40
    bl _pm_cl_comma
    mov x0, x19
    mov w1, #CS_G_J_PTXT
    ldp x2, x3, [x26, #OFF_MSG_TEXT]
    bl _pm_cl_bkvn
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
Lgbb_a_tcs:
    mov x28, #0
Lgbb_a_tcl:
    cmp x28, x27
    b.hs Lgbb_a_end
    mov x0, x19
    add x1, sp, #40
    bl _pm_cl_comma
    ldr x10, [x26, #OFF_MSG_TCS]
    add x10, x10, x28, lsl #5
    str x10, [sp, #48]
    mov x0, x19
    mov w1, #CS_G_J_PFC0
    ldr x2, [x10, #OFF_TC_NAME]
    bl _pm_cl_bkv
    mov x0, x19
    mov w1, #CS_G_J_PFC_ARGS
    bl _pm_cl_bcs
    ldr x10, [sp, #48]
    mov x0, x19
    ldp x1, x2, [x10, #OFF_TC_ARGS]
    bl _pm_cl_raw_json
    ldr w9, [sp, #96]
    cbz w9, Lgbb_a_noid
    ldr x10, [sp, #48]
    ldr x0, [x10, #OFF_TC_ID]
    cbz x0, Lgbb_a_noid
    ldrb w9, [x0]
    cbz w9, Lgbb_a_noid
    add x1, sp, #112
    bl _pm_cl_san_tcid
    mov x0, x19
    mov w1, #CS_G_J_PFC_ID
    add x2, sp, #112
    bl _pm_cl_bkv
Lgbb_a_noid:
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    ldr x10, [sp, #48]
    ldr x11, [x10, #OFF_TC_ID]
    cbz x11, Lgbb_a_notg
    mov x0, sp
    mov x1, #128
    bl _pm_buf_init
    ldr x10, [sp, #48]
    ldr x0, [x10, #OFF_TC_ID]
    mov x1, sp
    bl l_g_tsig_get
    cbnz w0, Lgbb_a_emittg
    ldr x10, [sp, #48]
    ldr x0, [x10, #OFF_TC_ID]
    add x1, sp, #112
    bl _pm_cl_san_tcid
    add x0, sp, #112
    mov x1, sp
    bl l_g_tsig_get
    cbz w0, Lgbb_a_frtg
Lgbb_a_emittg:
    mov x0, x19
    mov w1, #CS_G_J_TSIG
    ldp x2, x3, [sp]
    bl _pm_cl_bkvn
Lgbb_a_frtg:
    mov x0, sp
    bl _pm_buf_free
Lgbb_a_notg:
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    add x28, x28, #1
    b Lgbb_a_tcl
Lgbb_a_end:
    mov x0, x19
    mov w1, #CS_G_J_ARR_END
    bl _pm_cl_bcs
Lgbb_a_skip:
    add x25, x25, #1
    b Lgbb_mloop
Lgbb_tr:
    mov x0, x19
    add x1, sp, #32
    bl _pm_cl_comma
    mov x0, x19
    mov w1, #CS_G_J_U0
    bl _pm_cl_bcs
    str xzr, [sp, #40]
Lgbb_trl:
    cmp x25, x22
    b.hs Lgbb_tre
    mov x9, #SZ_PM_MSG
    madd x26, x25, x9, x21
    ldr w10, [x26, #OFF_MSG_ROLE]
    cmp w10, #3
    b.ne Lgbb_tre
    mov x0, x19
    add x1, sp, #40
    bl _pm_cl_comma
    mov x0, x19
    mov w1, #CS_G_J_PFR0
    ldr x2, [x26, #OFF_MSG_TNAME]
    bl _pm_cl_bkv
    ldrb w9, [x26, #OFF_MSG_IS_ERR]
    mov w1, #CS_G_J_PFR_ERR
    mov w2, #CS_G_J_PFR_OUT
    cmp w9, #0
    csel w1, w1, w2, ne
    mov x0, x19
    ldp x2, x3, [x26, #OFF_MSG_TEXT]
    bl _pm_cl_bkvn
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    ldr w9, [sp, #96]
    cbz w9, Lgbb_tr_noid
    ldr x0, [x26, #OFF_MSG_TCID]
    cbz x0, Lgbb_tr_noid
    ldrb w9, [x0]
    cbz w9, Lgbb_tr_noid
    add x1, sp, #112
    bl _pm_cl_san_tcid
    mov x0, x19
    mov w1, #CS_G_J_PFC_ID
    add x2, sp, #112
    bl _pm_cl_bkv
Lgbb_tr_noid:
    mov x0, x19
    mov w1, #CS_G_J_CC
    bl _pm_cl_bcs
    add x25, x25, #1
    b Lgbb_trl
Lgbb_tre:
    mov x0, x19
    mov w1, #CS_G_J_ARR_END
    bl _pm_cl_bcs
    b Lgbb_mloop
Lgbb_mend:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
    cbz x20, Lgbb_gen
    ldr x26, [x20, #OFF_PCFG_TOOLS]
    cbz x26, Lgbb_gen
    mov w9, #OFF_TREG_COUNT
    ldr x27, [x26, x9]
    cbz x27, Lgbb_gen
    mov x0, x19
    mov w1, #CS_G_J_TOOLS0
    bl _pm_cl_bcs
    mov x28, #0
Lgbb_tloop:
    cmp x28, x27
    b.hs Lgbb_tend
    cbz x28, Lgbb_t0
    mov x0, x19
    mov w1, #0x2c
    bl _pm_buf_append_char
Lgbb_t0:
    add x25, x26, #OFF_TREG_TOOLS
    add x25, x25, x28, lsl #7
    mov x0, x19
    mov w1, #CS_G_J_TD0
    ldr x2, [x25, #OFF_TDEF_NAME]
    bl _pm_cl_bkv
    ldr x2, [x25, #OFF_TDEF_DESC]
    ldr x3, [x25, #OFF_TDEF_NAME]
    cmp x2, #0
    csel x2, x2, x3, ne
    mov x0, x19
    mov w1, #CS_G_J_TD_DESC
    bl _pm_cl_bkv
    mov x0, x19
    mov w1, #CS_G_J_TD_SCH
    bl _pm_cl_bcs
    mov x0, x19
    mov x1, x25
    bl _pm_cl_emit_schema
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    add x28, x28, #1
    b Lgbb_tloop
Lgbb_tend:
    mov x0, x19
    mov w1, #CS_G_J_TOOLS_END
    bl _pm_cl_bcs
Lgbb_gen:
    mov x0, x19
    mov w1, #CS_G_J_GENCFG
    bl _pm_cl_bcs
    mov x0, x19
    mov w1, w24
    bl _pm_buf_append_u64
    mov x0, x19
    mov w1, #CS_G_J_CC
    bl _pm_cl_bcs
    mov w0, #0
    b _pm_ep_28

.p2align 2
l_g_handle_obj:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #240
    cbz x20, Lgho_done
    ldr w9, [x20, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lgho_done
    mov x0, x20
    mov w1, #CS_K_ERROR
    bl _pm_cl_jog
    mov x1, x0
    mov x0, x19
    bl _pm_cl_set_err_obj
    cbnz w0, Lgho_done
    mov x0, x20
    mov w1, #CS_K_DETAIL
    bl _pm_cl_jog
    mov x1, x0
    mov x0, x19
    bl _pm_cl_set_err_obj
    cbnz w0, Lgho_done
    mov x0, x20
    mov w1, #CS_K_PFEED
    bl _pm_cl_jog
    cbz x0, Lgho_cands
    mov w1, #CS_K_BRSN
    add x2, sp, #16
    bl _pm_cl_jgs
    cbz w0, Lgho_cands
    ldr x9, [sp, #24]
    cbz x9, Lgho_cands
    mov w9, #3
    str w9, [x19, #OFF_CS_STOP]
    mov w9, #1
    str w9, [x19, #OFF_CS_HASERR]
    add x0, x19, #OFF_CS_ERR
    bl _pm_buf_clear
    add x0, x19, #OFF_CS_ERR
    mov w1, #CS_G_ERR_BLK
    bl _pm_cl_bcs
    add x0, x19, #OFF_CS_ERR
    ldp x1, x2, [sp, #16]
    bl _pm_buf_append
    b Lgho_done
Lgho_cands:
    mov x0, x20
    mov w1, #CS_K_CANDS
    bl _pm_cl_jog
    cbz x0, Lgho_usg
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #4
    b.ne Lgho_usg
    ldp x10, x11, [x0, #OFF_JVAL_ARR_ITEMS]
    cbz x11, Lgho_usg
    ldr x21, [x10]
    cbz x21, Lgho_usg
    mov x0, x21
    mov w1, #CS_K_CONTENT
    bl _pm_cl_jog
    cbz x0, Lgho_fin
    mov w1, #CS_K_PARTS
    bl _pm_cl_jog
    cbz x0, Lgho_fin
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #4
    b.ne Lgho_fin
    ldp x22, x23, [x0, #OFF_JVAL_ARR_ITEMS]
    mov x24, #0
Lgho_ploop:
    cmp x24, x23
    b.hs Lgho_fin
    ldr x25, [x22, x24, lsl #3]
    cbz x25, Lgho_pnext
    strb wzr, [sp, #0]
    mov x0, x25
    mov w1, #CS_K_THOUGHT
    mov x2, sp
    bl _pm_cl_jgb
    cbz w0, Lgho_txt
    ldrb w9, [sp, #0]
    cbnz w9, Lgho_fc
Lgho_txt:
    mov x0, x25
    mov w1, #CS_K_TEXT
    add x2, sp, #16
    bl _pm_cl_jgs
    cbz w0, Lgho_fc
    mov x0, x19
    ldp x1, x2, [sp, #16]
    bl _pm_cl_emit_text
Lgho_fc:
    mov x0, x25
    mov w1, #CS_K_FCALL
    bl _pm_cl_jog
    cbz x0, Lgho_pnext
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lgho_pnext
    mov x26, x0
    ldr w27, [x19, #OFF_CS_TCCNT]
    mov x0, x26
    mov w1, #CS_K_NAME
    add x2, sp, #16
    bl _pm_cl_jgs
    cbnz w0, Lgho_fc_hasn
    mov w0, #CS_EMPTY
    bl _pm_cl_str
    stp x0, xzr, [sp, #16]
Lgho_fc_hasn:
    mov x0, x26
    mov w1, #CS_K_ID
    add x2, sp, #32
    bl _pm_cl_jgs
    cbz w0, Lgho_fc_genid
    ldp x1, x2, [sp, #32]
    cbz x2, Lgho_fc_genid
    mov x0, x19
    bl _pm_cl_slot_find_id
    cbz x0, Lgho_fc_slot
Lgho_fc_genid:
    adrp x9, Lg_tc_seq@PAGE
    add x9, x9, Lg_tc_seq@PAGEOFF
    mov w10, #1
    ldaddal w10, w10, [x9]
    add w28, w10, #1
    bl _pm_now_ms
    str x0, [sp, #208]
    ldp x10, x11, [sp, #16]
    cmp x11, #32
    mov x12, #32
    csel x11, x11, x12, ls
    str x11, [sp, #216]
    add x0, sp, #128
    mov x1, x10
    mov x2, x11
    bl _memcpy
    ldr x11, [sp, #216]
    add x0, sp, #128
    strb wzr, [x0, x11]
    ldr x9, [sp, #208]
    stp x0, x9, [sp, #0]
    str x28, [sp, #16]
    mov w0, #CS_G_TCID_FMT
    bl _pm_cl_str
    mov x2, x0
    add x0, sp, #48
    mov x1, #80
    bl _snprintf
    add x0, sp, #48
    bl _strlen
    add x1, sp, #48
    stp x1, x0, [sp, #32]
    mov x0, x26
    mov w1, #CS_K_NAME
    add x2, sp, #16
    bl _pm_cl_jgs
    cbnz w0, Lgho_fc_slot
    mov w0, #CS_EMPTY
    bl _pm_cl_str
    stp x0, xzr, [sp, #16]
Lgho_fc_slot:
    mov x0, x19
    mov w1, w27
    bl _pm_cl_slot_get
    mov x28, x0
    cbz x28, Lgho_done
    add x0, x28, #OFF_CTC_ID
    ldp x1, x2, [sp, #32]
    bl _pm_buf_append
    add x0, x28, #OFF_CTC_NAME
    ldp x1, x2, [sp, #16]
    bl _pm_buf_append
    mov x0, x25
    mov w1, #CS_K_TSIG
    add x2, sp, #192
    bl _pm_cl_jgs
    cbz w0, Lgho_fc_args
    ldp x0, x1, [sp, #32]
    ldp x2, x3, [sp, #192]
    bl l_g_tsig_put
Lgho_fc_args:
    mov x0, x26
    mov w1, #CS_K_ARGS
    bl _pm_cl_jog
    cbz x0, Lgho_pnext
    add x1, x28, #OFF_CTC_ARGS
    bl _pm_json_stringify
Lgho_pnext:
    add x24, x24, #1
    b Lgho_ploop
Lgho_fin:
    mov x0, x21
    mov w1, #CS_K_FINRSN
    add x2, sp, #16
    bl _pm_cl_jgs
    cbz w0, Lgho_usg
    mov w9, #1
    str w9, [x19, #OFF_CS_GOTFIN]
    ldp x22, x23, [sp, #16]
    mov x0, x22
    mov x1, x23
    mov w2, #CS_G_STOP_STOP
    bl _pm_cl_streq
    cbz w0, Lgho_fin_max
    str wzr, [x19, #OFF_CS_STOP]
    b Lgho_usg
Lgho_fin_max:
    mov x0, x22
    mov x1, x23
    mov w2, #CS_G_STOP_MAX
    bl _pm_cl_streq
    cbz w0, Lgho_fin_err
    mov w9, #2
    str w9, [x19, #OFF_CS_STOP]
    b Lgho_usg
Lgho_fin_err:
    mov w9, #3
    str w9, [x19, #OFF_CS_STOP]
    mov w9, #1
    str w9, [x19, #OFF_CS_HASERR]
    add x0, x19, #OFF_CS_ERR
    bl _pm_buf_clear
    add x0, x19, #OFF_CS_ERR
    mov w1, #CS_G_ERR_STOP
    bl _pm_cl_bcs
    add x0, x19, #OFF_CS_ERR
    mov x1, x22
    mov x2, x23
    bl _pm_buf_append
Lgho_usg:
    mov x0, x20
    mov w1, #CS_K_USGMETA
    bl _pm_cl_jog
    cbz x0, Lgho_done
    mov x21, x0
    mov x22, #0
    mov x23, #0
    mov x24, #0
    mov x25, #0
    mov x26, #0
    mov x0, x21
    mov w1, #CS_K_PTOKS
    mov x2, sp
    bl _pm_cl_jgn
    cbz w0, Lgho_u1
    ldr d0, [sp]
    fcvtzu x22, d0
Lgho_u1:
    mov x0, x21
    mov w1, #CS_K_CTOKS
    mov x2, sp
    bl _pm_cl_jgn
    cbz w0, Lgho_u2
    ldr d0, [sp]
    fcvtzu x23, d0
Lgho_u2:
    mov x0, x21
    mov w1, #CS_K_TTOKS
    mov x2, sp
    bl _pm_cl_jgn
    cbz w0, Lgho_u3
    ldr d0, [sp]
    fcvtzu x24, d0
Lgho_u3:
    mov x0, x21
    mov w1, #CS_K_CACHED
    mov x2, sp
    bl _pm_cl_jgn
    cbz w0, Lgho_u4
    ldr d0, [sp]
    fcvtzu x25, d0
Lgho_u4:
    mov x0, x21
    mov w1, #CS_K_TOTTOKS
    mov x2, sp
    bl _pm_cl_jgn
    cbz w0, Lgho_u5
    ldr d0, [sp]
    fcvtzu x26, d0
Lgho_u5:
    cmp x22, x25
    sub x9, x22, x25
    csel x9, x9, xzr, hs
    add x10, x23, x24
    str x9, [x19, #(OFF_CS_USAGE + OFF_USG_IN)]
    str x10, [x19, #(OFF_CS_USAGE + OFF_USG_OUT)]
    str x25, [x19, #(OFF_CS_USAGE + OFF_USG_CR)]
    str xzr, [x19, #(OFF_CS_USAGE + OFF_USG_CW)]
    cbnz x26, Lgho_utot
    add x26, x9, x10
    add x26, x26, x25
Lgho_utot:
    str x26, [x19, #(OFF_CS_USAGE + OFF_USG_TOT)]
Lgho_done:
    b _pm_ep_28

.p2align 2
l_g_handle_val:
    cbz x1, Lghv_ret
    mov x9, x30
    bl _pm_pro_24m
    ldr w9, [x20, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lghv_arr
    mov x0, x19
    mov x1, x20
    bl l_g_handle_obj
    b _pm_ep_24
Lghv_arr:
    cmp w9, #4
    b.ne Lghv_end
    ldp x21, x22, [x20, #OFF_JVAL_ARR_ITEMS]
    mov x23, #0
Lghv_al:
    cmp x23, x22
    b.hs Lghv_end
    mov x0, x19
    ldr x1, [x21, x23, lsl #3]
    bl l_g_handle_obj
    add x23, x23, #1
    b Lghv_al
Lghv_end:
    b _pm_ep_24
Lghv_ret:
    ret

.p2align 2
l_g_handle_sse:
    mov x9, x30
    bl _pm_pro_22m
    ldp x21, x22, [x20, #OFF_SSEV_DATA]
    cbz x21, Lghs_d
    cbz x22, Lghs_d
    ldr w9, [x19, #OFF_CS_EVCNT]
    add w9, w9, #1
    str w9, [x19, #OFF_CS_EVCNT]
    mov x0, x21
    mov x1, x22
    mov w2, #CS_DONE
    bl _pm_cl_streq
    cbnz w0, Lghs_d
    mov x0, x19
    mov x1, x21
    mov x2, x22
    bl _pm_cl_parse_json
    cbnz x0, Lghs_ok
    mov w9, #1
    str w9, [x19, #OFF_CS_HASERR]
    add x0, x19, #OFF_CS_ERR
    bl _pm_buf_clear
    add x0, x19, #OFF_CS_ERR
    mov w1, #CS_ERR_BADJSON
    bl _pm_cl_bcs
    b Lghs_d
Lghs_ok:
    mov x1, x0
    mov x0, x19
    bl l_g_handle_val
Lghs_d:
    b _pm_ep_22

.p2align 2
l_g_on_bytes:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #1536
    ldr x9, [x21, #OFF_CS_SIG]
    cbz x9, Lgob_noab
    ldarb w10, [x9]
    cbnz w10, Lgob_ab
Lgob_noab:
    cbz x20, Lgob_ok
    ldr x9, [x21, #(OFF_CS_RAW + OFF_BUF_LEN)]
    movz x10, #0x40, lsl #16
    cmp x9, x10
    b.hs Lgob_sse
    add x0, x21, #OFF_CS_RAW
    mov x1, x19
    mov x2, x20
    bl _pm_buf_append
Lgob_sse:
    mov x22, #0
Lgob_slice:
    cmp x22, x20
    b.hs Lgob_ok
    sub x23, x20, x22
    cmp x23, #256
    mov x9, #256
    csel x23, x23, x9, ls
    add x0, x21, #OFF_CS_SSE
    add x1, x19, x22
    mov x2, x23
    mov x3, sp
    mov x4, #64
    bl _pm_sse_push
    mov x24, x0
    mov x25, #0
Lgob_ev:
    cmp x25, x24
    b.hs Lgob_next
    add x9, x25, x25, lsl #1
    add x26, sp, x9, lsl #3
    mov x0, x21
    mov x1, x26
    bl l_g_handle_sse
    mov x0, x26
    bl _pm_sse_event_free
    add x25, x25, #1
    b Lgob_ev
Lgob_next:
    add x22, x22, x23
    b Lgob_slice
Lgob_ab:
    mov w0, #1
    b _pm_ep_26
Lgob_ok:
    mov w0, #0
    b _pm_ep_26

.p2align 2
l_raw_collect_cb:
    mov x9, x30
    bl _pm_pro_22m
    cbz x20, Lrcc_ok
    ldr x9, [x21, #OFF_BUF_LEN]
    movz x10, #0x4, lsl #16
    cmp x9, x10
    b.hs Lrcc_ok
    mov x0, x21
    mov x1, x19
    mov x2, x20
    bl _pm_buf_append
Lrcc_ok:
    mov w0, #0
    b _pm_ep_22

.p2align 2
l_g_token_uri_allowed:
    mov x9, x30
    bl _pm_pro_24m
    cbz x19, Lgtua_no
    mov w0, #CS_V_HTTPS
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    mov x2, #8
    bl _strncmp
    cbz w0, Lgtua_yes
    cbz x20, Lgtua_no
    mov w0, #CS_V_HTTP_LB
    bl _pm_cl_str
    mov x1, x0
    mov x0, x20
    mov x2, #17
    bl _strncmp
    cbnz w0, Lgtua_no
    mov w0, #CS_V_HTTP_LB
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    mov x2, #17
    bl _strncmp
    cbnz w0, Lgtua_no
    add x9, x19, #17
    mov x10, #0
Lgtua_dig:
    ldrb w11, [x9, x10]
    cmp w11, #0x30
    b.lo Lgtua_dend
    cmp w11, #0x39
    b.hi Lgtua_dend
    add x10, x10, #1
    cmp x10, #6
    b.hs Lgtua_no
    b Lgtua_dig
Lgtua_dend:
    cbz x10, Lgtua_no
    cbz w11, Lgtua_yes
    cmp w11, #0x2f
    b.ne Lgtua_no
Lgtua_yes:
    mov w0, #1
    b _pm_ep_24
Lgtua_no:
    mov w0, #0
    b _pm_ep_24

.p2align 2
l_g_vertex_adc_token:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #896
    str x4, [sp, #0]
    str x5, [sp, #8]
    str x6, [sp, #16]
    str x7, [sp, #24]
    strb wzr, [x20]
    strb wzr, [x22]
    mov w0, #CS_V_PROV
    bl _pm_cl_str
    mov x24, x0
    mov w0, #CS_V_ENV_CREDS
    bl _pm_cl_str
    mov x1, x0
    mov x0, x24
    add x2, sp, #320
    mov x3, #512
    bl _pm_cl_get_env_checked
    cmp w0, #0
    b.gt Lvat_open
    b.eq Lvat_home
    mov w9, #CS_ERR_VAL_LONG
    mov w10, #CS_ERR_CRLF
    cmp w0, #-2
    csel w0, w10, w9, eq
    b Lvat_set_err
Lvat_home:
    mov w0, #CS_HOME
    bl _pm_cl_str
    bl _getenv
    cbz x0, Lvat_noadc
    mov x25, x0
    bl _strlen
    cmp x0, #440
    b.hs Lvat_vlong
    add x0, sp, #320
    mov x1, x25
    mov x2, #440
    bl _strncpy
    add x9, sp, #320
    strb wzr, [x9, #440]
    mov w0, #CS_V_ADC_REL
    bl _pm_cl_str
    mov x1, x0
    add x0, sp, #320
    mov x2, #70
    bl _strncat
Lvat_open:
    add x0, sp, #320
    mov w1, #SYS_O_RDONLY
    bl _open
    tbnz w0, #31, Lvat_noadc
    mov w24, w0
    mov x0, #1
    mov x1, #65536
    bl _calloc
    mov x25, x0
    cbz x25, Lvat_cls_noadc
    mov w0, w24
    mov x1, x25
    mov x2, #65535
    bl _read
    mov x26, x0
    mov w0, w24
    bl _close
    cmp x26, #2
    b.lt Lvat_fbuf_noadc
    add x0, sp, #32
    movz x1, #0x4, lsl #16
    bl _pm_arena_init
    add x0, sp, #32
    mov x1, x25
    mov x2, x26
    mov x3, #0
    bl _pm_json_parse
    mov x27, x0
    cbz x27, Lvat_fa_noadc
    mov x0, x27
    mov w1, #CS_V_K_TYPE
    add x2, sp, #64
    bl _pm_cl_jgs
    cbz w0, Lvat_fa_noadc
    ldp x0, x1, [sp, #64]
    mov w2, #CS_V_V_SVCACCT
    bl _pm_cl_streq
    cbnz w0, Lvat_sa_err
    ldp x0, x1, [sp, #64]
    mov w2, #CS_V_V_AUTHUSER
    bl _pm_cl_streq
    cbz w0, Lvat_fa_noadc
    mov x0, x27
    mov w1, #CS_V_K_QPROJ
    add x2, sp, #64
    bl _pm_cl_jgs
    cbz w0, Lvat_noqp
    ldp x1, x2, [sp, #64]
    ldr x9, [sp, #0]
    cmp x2, x9
    b.hs Lvat_qp_long
    mov x0, x22
    bl _memcpy
    ldr x2, [sp, #72]
    strb wzr, [x22, x2]
    mov x0, x22
    bl _pm_cl_has_crlf
    cbnz w0, Lvat_qp_crlf
Lvat_noqp:
    mov x0, x27
    mov w1, #CS_V_K_CID
    add x2, sp, #64
    bl _pm_cl_jgs
    cbz w0, Lvat_fa_noadc
    mov x0, x27
    mov w1, #CS_V_K_CSEC
    add x2, sp, #80
    bl _pm_cl_jgs
    cbz w0, Lvat_fa_noadc
    mov x0, x27
    mov w1, #CS_V_K_REF
    add x2, sp, #96
    bl _pm_cl_jgs
    cbz w0, Lvat_fa_noadc
    add x0, sp, #112
    mov x1, #256
    bl _pm_buf_init
    mov x0, x27
    mov w1, #CS_V_K_TURI
    add x2, sp, #136
    bl _pm_cl_jgs
    cbz w0, Lvat_defuri
    ldp x1, x2, [sp, #136]
    cbz x2, Lvat_defuri
    add x0, sp, #112
    bl _pm_buf_append
    ldr x0, [sp, #(112 + OFF_BUF_DATA)]
    ldr x1, [sp, #24]
    bl l_g_token_uri_allowed
    cbnz w0, Lvat_mkform
    add x0, sp, #112
    bl _pm_buf_free
    mov w28, #CS_V_ERR_HTTPS
    b Lvat_fa_custom
Lvat_defuri:
    add x0, sp, #112
    mov w1, #CS_V_TOK_URL
    bl _pm_cl_bcs
Lvat_mkform:
    add x0, sp, #160
    mov x1, #512
    bl _pm_buf_init
    add x0, sp, #160
    mov w1, #CS_V_FORM_0
    bl _pm_cl_bcs
    add x0, sp, #160
    ldp x1, x2, [sp, #64]
    bl _pm_cl_urlencode
    add x0, sp, #160
    mov w1, #CS_V_FORM_1
    bl _pm_cl_bcs
    add x0, sp, #160
    ldp x1, x2, [sp, #80]
    bl _pm_cl_urlencode
    add x0, sp, #160
    mov w1, #CS_V_FORM_2
    bl _pm_cl_bcs
    add x0, sp, #160
    ldp x1, x2, [sp, #96]
    bl _pm_cl_urlencode
    add x0, sp, #32
    bl _pm_arena_destroy
    mov x0, x25
    mov x1, #65536
    bl _pm_zero
    mov x0, x25
    bl _free
    mov x25, #0
    add x0, sp, #184
    mov x1, #512
    bl _pm_buf_init
    mov w0, #CS_HDR_FORM
    bl _pm_cl_str
    str x0, [sp, #208]
    str xzr, [sp, #216]
    str xzr, [sp, #224]
    strb wzr, [sp, #240]
    ldr x0, [sp, #(112 + OFF_BUF_DATA)]
    add x1, sp, #208
    ldp x2, x3, [sp, #160]
    mov x4, x19
    adrp x5, l_raw_collect_cb@PAGE
    add x5, x5, l_raw_collect_cb@PAGEOFF
    add x6, sp, #184
    add x7, sp, #224
    sub sp, sp, #16
    add x9, sp, #(16 + 240)
    mov x10, #80
    stp x9, x10, [sp, #0]
    bl _pm_http_stream
    add sp, sp, #16
    mov w26, w0
    ldp x0, x1, [sp, #160]
    cbz x0, Lvat_ffr
    bl _pm_zero
Lvat_ffr:
    add x0, sp, #160
    bl _pm_buf_free
    add x0, sp, #112
    bl _pm_buf_free
    cbnz w26, Lvat_tok_fail
    ldr x9, [sp, #224]
    cmp x9, #200
    b.lt Lvat_tok_fail
    cmp x9, #300
    b.ge Lvat_tok_fail
    add x0, sp, #32
    movz x1, #0x4, lsl #16
    bl _pm_arena_init
    add x0, sp, #32
    ldp x1, x2, [sp, #184]
    mov x3, #0
    bl _pm_json_parse
    mov x27, x0
    cbz x27, Lvat_tok_fa_fail
    mov x0, x27
    mov w1, #CS_V_K_ATOK
    add x2, sp, #64
    bl _pm_cl_jgs
    cbz w0, Lvat_tok_fa_fail
    ldp x28, x24, [sp, #64]
    cbz x24, Lvat_tok_fa_fail
    cmp x24, x21
    b.hs Lvat_tok_long
    mov x0, x20
    mov x1, x28
    mov x2, x24
    bl _memcpy
    strb wzr, [x20, x24]
    mov x0, x20
    bl _pm_cl_has_crlf
    cbnz w0, Lvat_tok_crlf
    add x0, sp, #32
    bl _pm_arena_destroy
    ldp x0, x1, [sp, #184]
    cbz x0, Lvat_ok_fr
    bl _pm_zero
Lvat_ok_fr:
    add x0, sp, #184
    bl _pm_buf_free
    mov w0, #0
    b _pm_ep_28
Lvat_tok_crlf:
    strb wzr, [x20]
    mov w28, #CS_ERR_CRLF
    b Lvat_tok_fa_err
Lvat_tok_long:
    mov w28, #CS_V_ERR_TLONG
    b Lvat_tok_fa_err
Lvat_tok_fa_fail:
    mov w28, #CS_V_ERR_TOK
Lvat_tok_fa_err:
    add x0, sp, #32
    bl _pm_arena_destroy
    b Lvat_tok_err2
Lvat_tok_fail:
    mov w28, #CS_V_ERR_TOK
Lvat_tok_err2:
    ldp x0, x1, [sp, #184]
    cbz x0, Lvat_te_fr
    bl _pm_zero
Lvat_te_fr:
    add x0, sp, #184
    bl _pm_buf_free
    mov w0, w28
    b Lvat_set_err
Lvat_qp_long:
    mov w28, #CS_ERR_VAL_LONG
    b Lvat_fa_custom
Lvat_qp_crlf:
    strb wzr, [x22]
    mov w28, #CS_ERR_CRLF
    b Lvat_fa_custom
Lvat_sa_err:
    mov w28, #CS_V_ERR_SA
Lvat_fa_custom:
    add x0, sp, #32
    bl _pm_arena_destroy
    mov x0, x25
    mov x1, #65536
    bl _pm_zero
    mov x0, x25
    bl _free
    mov w0, w28
    b Lvat_set_err
Lvat_fa_noadc:
    add x0, sp, #32
    bl _pm_arena_destroy
Lvat_fbuf_noadc:
    mov x0, x25
    mov x1, #65536
    bl _pm_zero
    mov x0, x25
    bl _free
    b Lvat_noadc
Lvat_cls_noadc:
    mov w0, w24
    bl _close
Lvat_noadc:
    mov w0, #CS_V_ERR_ADC
    b Lvat_set_err
Lvat_vlong:
    mov w0, #CS_ERR_VAL_LONG
Lvat_set_err:
    bl _pm_cl_str
    mov x1, x0
    ldr x0, [sp, #8]
    ldr x2, [sp, #16]
    sub x2, x2, #1
    bl _strncpy
    ldr x9, [sp, #8]
    ldr x10, [sp, #16]
    sub x10, x10, #1
    strb wzr, [x9, x10]
    mov w0, #1
    b _pm_ep_28

.globl _pm_google_stream
.p2align 2
_pm_google_stream:
    mov x9, x30
    bl _pm_pro_28
    sub sp, sp, #1280
    mov x19, x8
    mov x20, x0
    mov x21, x1
    mov x22, x2
    mov x23, x5
    stp x3, x4, [sp, #0]
    bl _pm_cl_ensure
    cbz x22, Lgs_noab0
    ldarb w9, [x22]
    cbz w9, Lgs_noab0
    mov x8, x19
    mov w0, #CS_EMPTY
    bl _pm_cl_str
    mov w1, #4
    bl _pm_msg_assistant
    b Lgs_exit
Lgs_noab0:
    mov w24, #5
    cbz x23, Lgs_model
    ldr w9, [x23, #OFF_PCFG_KIND]
    cmp w9, #6
    csel w24, w9, w24, eq
Lgs_model:
    mov x25, #0
    cbz x23, Lgs_mod_env
    ldr x25, [x23, #OFF_PCFG_MODEL]
    cbz x25, Lgs_mod_env
    ldrb w9, [x25]
    cbnz w9, Lgs_maxtok
Lgs_mod_env:
    mov w0, #CS_ENV_MOD
    bl _pm_cl_str
    bl _getenv
    mov x25, x0
    cbz x25, Lgs_mod_def
    ldrb w9, [x25]
    cbnz w9, Lgs_maxtok
Lgs_mod_def:
    mov w0, #CS_G_DEF_MOD
    bl _pm_cl_str
    mov x25, x0
Lgs_maxtok:
    mov w26, #4096
    cbz x23, Lgs_keyalloc
    ldr w9, [x23, #OFF_PCFG_MAXTOK]
    cbz w9, Lgs_keyalloc
    mov w26, w9
Lgs_keyalloc:
    mov x0, #1
    mov x1, #CL_KEY_CAP
    bl _calloc
    mov x27, x0
    cbz x27, Lgs_exit
    str xzr, [sp, #16]
    strb wzr, [sp, #800]
    add x0, sp, #32
    mov x1, #256
    bl _pm_buf_init
    cmp w24, #6
    b.eq Lgs_vertex_auth
    mov x0, x23
    mov w1, #CS_G_ENV_KEY
    mov x2, x27
    mov x3, #CL_KEY_CAP
    bl _pm_cl_resolve_key
    mov w28, w0
    cmp w28, #0
    b.ge Lgs_g_key_ok
    mov w0, #CS_V_ERR_TLONG
    mov w9, #CS_ERR_CRLF
    cmp w28, #-2
    csel w0, w9, w0, eq
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    bl _pm_cl_make_err
    b Lgs_clean_url
Lgs_g_key_ok:
    mov x9, #0
    cbz x23, Lgs_g_url_def
    ldr x9, [x23, #OFF_PCFG_URL]
    cbz x9, Lgs_g_url_def
    ldrb w10, [x9]
    cbnz w10, Lgs_g_url_set
Lgs_g_url_def:
    mov w0, #CS_G_DEF_URL
    bl _pm_cl_str
    mov x9, x0
Lgs_g_url_set:
    add x0, sp, #32
    mov x1, x9
    bl _pm_buf_append_cstr
    add x0, sp, #32
    bl _pm_cl_strip_slash
    mov w0, #CS_G_DEF_URL
    bl _pm_cl_str
    mov x1, x0
    ldr x0, [sp, #(32 + OFF_BUF_DATA)]
    bl _strcmp
    cbnz w0, Lgs_g_url_build
    cbnz w28, Lgs_g_url_build
    mov w0, #CS_G_ERR_KEY
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    bl _pm_cl_make_err
    b Lgs_clean_url
Lgs_g_url_build:
    mov w0, #CS_G_P_SC_CHK
    bl _pm_cl_str
    mov x1, x0
    ldr x0, [sp, #(32 + OFF_BUF_DATA)]
    bl _strstr
    cbnz x0, Lgs_g_hdr_mode
    mov w0, #CS_G_P_MODELS_PFX
    bl _pm_cl_str
    mov x1, x0
    mov x0, x25
    mov x2, #7
    bl _strncmp
    cbnz w0, Lgs_g_add_modseg
    add x0, sp, #32
    mov w1, #0x2f
    bl _pm_buf_append_char
    b Lgs_g_add_modname
Lgs_g_add_modseg:
    add x0, sp, #32
    mov w1, #CS_G_P_MODELS
    bl _pm_cl_bcs
Lgs_g_add_modname:
    add x0, sp, #32
    mov x1, x25
    bl _pm_buf_append_cstr
    add x0, sp, #32
    mov w1, #CS_G_P_STREAM
    bl _pm_cl_bcs
Lgs_g_hdr_mode:
    mov w9, #0
    str w9, [sp, #16]
    b Lgs_build_body
Lgs_vertex_auth:
    strb wzr, [sp, #928]
    strb wzr, [sp, #1056]
    mov w0, #CS_V_PROV
    bl _pm_cl_str
    mov x28, x0
    mov w0, #CS_V_ENV_PROJ
    bl _pm_cl_str
    mov x1, x0
    mov x0, x28
    add x2, sp, #928
    mov x3, #128
    bl _pm_cl_get_env_checked
    cmp w0, #0
    b.gt Lgs_v_gotproj
    b.lt Lgs_v_env_err
    mov w0, #CS_V_ENV_GPROJ
    bl _pm_cl_str
    mov x1, x0
    mov x0, x28
    add x2, sp, #928
    mov x3, #128
    bl _pm_cl_get_env_checked
    cmp w0, #0
    b.lt Lgs_v_env_err
Lgs_v_gotproj:
    mov w0, #CS_V_ENV_LOC
    bl _pm_cl_str
    mov x1, x0
    mov x0, x28
    add x2, sp, #1056
    mov x3, #128
    bl _pm_cl_get_env_checked
    cmp w0, #0
    b.lt Lgs_v_env_err
    ldrb w9, [sp, #1056]
    cbz w9, Lgs_v_key_step
    add x0, sp, #1056
    bl _pm_cl_is_valid_region
    cbnz w0, Lgs_v_key_step
    mov w0, #CS_ERR_BADLOC
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    bl _pm_cl_make_err
    b Lgs_clean_url
Lgs_v_env_err:
    mov w9, #CS_ERR_VAL_LONG
    mov w10, #CS_ERR_CRLF
    cmp w0, #-2
    csel w0, w10, w9, eq
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    bl _pm_cl_make_err
    b Lgs_clean_url
Lgs_v_key_step:
    mov x0, x23
    mov w1, #CS_V_ENV_KEY
    mov x2, x27
    mov x3, #CL_KEY_CAP
    bl _pm_cl_resolve_key
    cmp w0, #0
    b.gt Lgs_v_chk_ph
    b.lt Lgs_v_env_err
    mov w0, #CS_V_ENV_KEY
    bl _pm_cl_str
    mov x1, x0
    mov x0, x28
    mov x2, x27
    mov x3, #CL_KEY_CAP
    bl _pm_cl_get_env_checked
    cmp w0, #0
    b.lt Lgs_v_env_err
Lgs_v_chk_ph:
    mov x0, x27
    bl l_g_is_placeholder_key
    cbnz w0, Lgs_v_adc
    mov w9, #0
    str w9, [sp, #16]
    b Lgs_v_url
Lgs_v_adc:
    strb wzr, [x27]
    mov w9, #1
    str w9, [sp, #16]
    mov x7, #0
    cbz x23, Lgs_v_adc_call
    ldr x7, [x23, #OFF_PCFG_URL]
Lgs_v_adc_call:
    mov x0, x22
    mov x1, x27
    mov x2, #CL_KEY_CAP
    add x3, sp, #800
    mov x4, #128
    add x5, sp, #544
    mov x6, #256
    bl l_g_vertex_adc_token
    cbz w0, Lgs_v_url
    mov x0, x19
    add x1, sp, #544
    bl _pm_cl_make_err
    b Lgs_clean_url
Lgs_v_url:
    mov x28, #0
    cbz x23, Lgs_v_url_def
    ldr x9, [x23, #OFF_PCFG_URL]
    cbz x9, Lgs_v_url_def
    ldrb w10, [x9]
    cbz w10, Lgs_v_url_def
    mov x28, x9
    mov w0, #CS_V_LOC_TPL
    bl _pm_cl_str
    mov x1, x0
    mov x0, x28
    bl _strstr
    cbz x0, Lgs_v_url_cust
Lgs_v_url_def:
    ldrb w9, [sp, #928]
    cbz w9, Lgs_v_nopl
    ldrb w9, [sp, #1056]
    cbz w9, Lgs_v_nopl
    add x0, sp, #32
    mov w1, #CS_V_HTTPS
    bl _pm_cl_bcs
    mov w0, #CS_V_GLOBAL
    bl _pm_cl_str
    mov x1, x0
    add x0, sp, #1056
    bl _strcmp
    cbnz w0, Lgs_v_reg_host
    add x0, sp, #32
    mov w1, #CS_V_HOST_GLB
    bl _pm_cl_bcs
    b Lgs_v_pl_path
Lgs_v_reg_host:
    add x0, sp, #32
    add x1, sp, #1056
    bl _pm_buf_append_cstr
    add x0, sp, #32
    mov w1, #CS_V_HOST_SFX
    bl _pm_cl_bcs
Lgs_v_pl_path:
    add x0, sp, #32
    mov w1, #CS_V_P_V1
    bl _pm_cl_bcs
    add x0, sp, #32
    mov w1, #CS_V_P_PROJS
    bl _pm_cl_bcs
    add x0, sp, #928
    bl _strlen
    mov x2, x0
    add x0, sp, #32
    add x1, sp, #928
    bl _pm_cl_urlencode
    add x0, sp, #32
    mov w1, #CS_V_P_LOCS
    bl _pm_cl_bcs
    add x0, sp, #32
    add x1, sp, #1056
    bl _pm_buf_append_cstr
    add x0, sp, #32
    mov w1, #CS_V_P_PUBG
    bl _pm_cl_bcs
    add x0, sp, #32
    mov x1, x25
    bl _pm_buf_append_cstr
    add x0, sp, #32
    mov w1, #CS_G_P_STREAM
    bl _pm_cl_bcs
    b Lgs_build_body
Lgs_v_nopl:
    ldr w9, [sp, #16]
    cbnz w9, Lgs_v_err_pl
    add x0, sp, #32
    mov w1, #CS_V_HTTPS
    bl _pm_cl_bcs
    add x0, sp, #32
    mov w1, #CS_V_HOST_GLB
    bl _pm_cl_bcs
    add x0, sp, #32
    mov w1, #CS_V_P_V1
    bl _pm_cl_bcs
    add x0, sp, #32
    mov w1, #CS_V_P_PUBG
    bl _pm_cl_bcs
    add x0, sp, #32
    mov x1, x25
    bl _pm_buf_append_cstr
    add x0, sp, #32
    mov w1, #CS_G_P_STREAM
    bl _pm_cl_bcs
    b Lgs_build_body
Lgs_v_err_pl:
    mov w0, #CS_V_ERR_PL
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    bl _pm_cl_make_err
    b Lgs_clean_url
Lgs_v_url_cust:
    add x0, sp, #32
    mov x1, x28
    bl _pm_buf_append_cstr
    add x0, sp, #32
    bl _pm_cl_strip_slash
    mov w0, #CS_G_P_SC_CHK
    bl _pm_cl_str
    mov x1, x0
    ldr x0, [sp, #(32 + OFF_BUF_DATA)]
    bl _strstr
    cbnz x0, Lgs_build_body
    ldr x0, [sp, #(32 + OFF_BUF_DATA)]
    bl l_g_has_api_ver
    cbnz w0, Lgs_v_cust_pl
    add x0, sp, #32
    mov w1, #CS_V_P_V1
    bl _pm_cl_bcs
Lgs_v_cust_pl:
    ldrb w9, [sp, #928]
    cbz w9, Lgs_v_cust_pub
    ldrb w9, [sp, #1056]
    cbz w9, Lgs_v_cust_pub
    add x0, sp, #32
    mov w1, #CS_V_P_PROJS
    bl _pm_cl_bcs
    add x0, sp, #928
    bl _strlen
    mov x2, x0
    add x0, sp, #32
    add x1, sp, #928
    bl _pm_cl_urlencode
    add x0, sp, #32
    mov w1, #CS_V_P_LOCS
    bl _pm_cl_bcs
    add x0, sp, #32
    add x1, sp, #1056
    bl _pm_buf_append_cstr
Lgs_v_cust_pub:
    add x0, sp, #32
    mov w1, #CS_V_P_PUBG
    bl _pm_cl_bcs
    add x0, sp, #32
    mov x1, x25
    bl _pm_buf_append_cstr
    add x0, sp, #32
    mov w1, #CS_G_P_STREAM
    bl _pm_cl_bcs
Lgs_build_body:
    add x0, sp, #56
    mov x1, #1024
    bl _pm_buf_init
    add x0, sp, #56
    mov x1, x23
    mov x2, x20
    mov x3, x21
    mov x4, x25
    mov w5, w26
    bl l_g_build_body
    cbz w0, Lgs_do_http
    add x0, sp, #56
    bl _pm_buf_free
    mov w0, #CS_IMAGE_ERR
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    bl _pm_cl_make_err
    b Lgs_clean_url
Lgs_do_http:
    mov w0, w24
    mov x1, x22
    ldp x2, x3, [sp, #0]
    bl _pm_cl_state_new
    mov x28, x0
    add x0, sp, #80
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #104
    mov x1, #128
    bl _pm_buf_init
    mov w25, #0
    mov w0, #CS_HDR_CT
    bl _pm_cl_str
    add x9, sp, #128
    str x0, [x9, w25, uxtw #3]
    add w25, w25, #1
    ldrb w10, [x27]
    cbz w10, Lgs_hdr_qp
    ldr w10, [sp, #16]
    mov w1, #CS_HDR_AUTH
    mov w2, #CS_HDR_GKEY
    cmp w10, #0
    csel w1, w1, w2, ne
    add x0, sp, #80
    bl _pm_cl_bcs
    add x0, sp, #80
    mov x1, x27
    bl _pm_buf_append_cstr
    ldr x0, [sp, #(80 + OFF_BUF_DATA)]
    add x9, sp, #128
    str x0, [x9, w25, uxtw #3]
    add w25, w25, #1
Lgs_hdr_qp:
    ldrb w10, [sp, #800]
    cbz w10, Lgs_hdr_null
    add x0, sp, #104
    mov w1, #CS_HDR_GPROJ
    bl _pm_cl_bcs
    add x0, sp, #104
    add x1, sp, #800
    bl _pm_buf_append_cstr
    ldr x0, [sp, #(104 + OFF_BUF_DATA)]
    add x9, sp, #128
    str x0, [x9, w25, uxtw #3]
    add w25, w25, #1
Lgs_hdr_null:
    add x9, sp, #128
    str xzr, [x9, w25, uxtw #3]
    str xzr, [sp, #168]
    strb wzr, [sp, #544]
    ldr x0, [sp, #(32 + OFF_BUF_DATA)]
    add x1, sp, #128
    ldp x2, x3, [sp, #56]
    mov x4, x22
    adrp x5, l_g_on_bytes@PAGE
    add x5, x5, l_g_on_bytes@PAGEOFF
    mov x6, x28
    add x7, sp, #168
    sub sp, sp, #16
    add x9, sp, #(16 + 544)
    mov x10, #256
    stp x9, x10, [sp, #0]
    bl _pm_http_stream
    add sp, sp, #16
    mov w26, w0
    ldp x0, x1, [sp, #80]
    cbz x0, Lgs_hfr
    bl _pm_zero
Lgs_hfr:
    add x0, sp, #80
    bl _pm_buf_free
    add x0, sp, #104
    bl _pm_buf_free
    mov x0, x27
    mov x1, #CL_KEY_CAP
    bl _pm_zero
    add x0, x28, #OFF_CS_SSE
    add x1, sp, #176
    mov x2, #15
    bl _pm_sse_end
    mov x20, x0
    mov x21, #0
Lgs_endev:
    cmp x21, x20
    b.hs Lgs_non_sse
    add x9, x21, x21, lsl #1
    add x24, sp, #176
    add x24, x24, x9, lsl #3
    mov x0, x28
    mov x1, x24
    bl l_g_handle_sse
    mov x0, x24
    bl _pm_sse_event_free
    add x21, x21, #1
    b Lgs_endev
Lgs_non_sse:
    cbnz w26, Lgs_fin
    ldr x9, [sp, #168]
    cmp x9, #200
    b.lt Lgs_parse_err_raw
    cmp x9, #300
    b.ge Lgs_parse_err_raw
    ldr w9, [x28, #OFF_CS_HASERR]
    cbnz w9, Lgs_fin
    ldr w9, [x28, #OFF_CS_EVCNT]
    cbnz w9, Lgs_fin
Lgs_parse_err_raw:
    ldp x20, x21, [x28, #OFF_CS_RAW]
    cbz x20, Lgs_fin
    cbz x21, Lgs_fin
    mov x0, x28
    mov x1, x20
    mov x2, x21
    bl _pm_cl_parse_json
    cbz x0, Lgs_fin
    mov x1, x0
    mov x0, x28
    bl l_g_handle_val
Lgs_fin:
    mov x0, x19
    mov x1, x28
    mov w2, w26
    ldr x3, [sp, #168]
    add x4, sp, #544
    bl _pm_cl_finish
    mov x0, x28
    bl _pm_cl_state_free
    add x0, sp, #56
    bl _pm_buf_free
Lgs_clean_url:
    add x0, sp, #32
    bl _pm_buf_free
    mov x0, x27
    mov x1, #CL_KEY_CAP
    bl _pm_zero
    mov x0, x27
    bl _free
Lgs_exit:
    b _pm_ep_28

.zerofill __DATA,__bss,Lclouds_bss,PM_CLOUDS_BLOB_BSS_LEN,3
.zerofill __DATA,__bss,Lg_tc_seq,8,3
.zerofill __DATA,__bss,Lg_tsig_lock,8,3
.zerofill __DATA,__bss,Lg_tsig_idx,8,3
.zerofill __DATA,__bss,Lg_tsig_ring,1024,3

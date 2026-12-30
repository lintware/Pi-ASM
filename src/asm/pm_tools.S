.include "pm_asm_abi.inc"
.include "pm_tools_blob_z.inc"

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.p2align 2
l_tools_init:
    adrp x17, Ltools_bss@PAGE
    add x17, x17, Ltools_bss@PAGEOFF
    ldar x16, [x17]
    cmp x16, #2
    b.eq Lti_done
    mov x16, #PM_TOOLS_BLOB_RAW_LEN
    adrp x15, Lpm_tools_blob_z@PAGE
    add x15, x15, Lpm_tools_blob_z@PAGEOFF
    mov x14, #PM_TOOLS_BLOB_Z_LEN
    b _pm_zlib_unpack_once
Lti_done:
    ret

.p2align 2
l_ts_x0:
    adrp x17, Ltools_bss@PAGE
    add x17, x17, Ltools_bss@PAGEOFF
    add x0, x17, w0, uxtw
    ret

.p2align 2
l_ts_x1:
    adrp x17, Ltools_bss@PAGE
    add x17, x17, Ltools_bss@PAGEOFF
    add x1, x17, w1, uxtw
    ret

.p2align 2
l_ts_x2:
    adrp x17, Ltools_bss@PAGE
    add x17, x17, Ltools_bss@PAGEOFF
    add x2, x17, w2, uxtw
    ret

.p2align 2
l_str_or_ts:
    cbz x0, Lsot_ts
    ldrb w9, [x0]
    cbnz w9, Lsot_ret
Lsot_ts:
    mov w0, w1
    b l_ts_x0
Lsot_ret:
    ret

.p2align 2
l_ts_err:
    mov x8, x19
    adrp x17, Ltools_bss@PAGE
    add x17, x17, Ltools_bss@PAGEOFF
    add x0, x17, w0, uxtw
    b _pm_tool_result_err

.p2align 2
l_ts_bcs:
    adrp x17, Ltools_bss@PAGE
    add x17, x17, Ltools_bss@PAGEOFF
    add x1, x17, w1, uxtw
    b _pm_buf_append_cstr

.p2align 2
l_ts_jog:
    adrp x17, Ltools_bss@PAGE
    add x17, x17, Ltools_bss@PAGEOFF
    add x1, x17, w1, uxtw
    b _pm_json_obj_get

.p2align 2
l_ts_cmp:
    adrp x17, Ltools_bss@PAGE
    add x17, x17, Ltools_bss@PAGEOFF
    add x1, x17, w1, uxtw
    b _strcmp

.p2align 2
l_ts_snpr3:
    adrp x17, Ltools_bss@PAGE
    add x17, x17, Ltools_bss@PAGEOFF
    add x2, x17, w2, uxtw
    stp x29, x30, [sp, #-16]!
    mov x29, sp
    sub sp, sp, #32
    stp x3, x4, [sp, #0]
    str x5, [sp, #16]
    bl _snprintf
    mov sp, x29
    ldp x29, x30, [sp], #16
    ret

.p2align 2
l_join_opt_slash:
    mov w9, #TS_SLASH
    mov w10, #TS_EMPTY
    cmp w4, #0
    csel w4, w9, w10, ne
    adrp x17, Ltools_bss@PAGE
    add x17, x17, Ltools_bss@PAGEOFF
    add x4, x17, w4, uxtw
    mov w2, #TS_PCT_SSS
    b l_ts_snpr3

.p2align 2
l_tjgs:
    adrp x17, Ltools_bss@PAGE
    add x17, x17, Ltools_bss@PAGEOFF
    add x1, x17, w1, uxtw
    b _pm_json_get_str

.p2align 2
l_tjgn:
    adrp x17, Ltools_bss@PAGE
    add x17, x17, Ltools_bss@PAGEOFF
    add x1, x17, w1, uxtw
    b _pm_json_get_num

.p2align 2
l_tjgb:
    adrp x17, Ltools_bss@PAGE
    add x17, x17, Ltools_bss@PAGEOFF
    add x1, x17, w1, uxtw
    b _pm_json_get_bool

.p2align 2
l_tcstr_next:
    ldrb w9, [x0], #1
    cbnz w9, l_tcstr_next
    ret

.p2align 2
l_free_mask_zero:
    mov x9, x30
    bl _pm_pro_24
    mov x19, x0
    mov w20, w1
    mov x21, x2
    mov x22, #0
Lfmz_lp:
    cbz w20, Lfmz_z
    tbz w20, #0, Lfmz_nx
    ldr x0, [x19, x22, lsl #3]
    bl _free
Lfmz_nx:
    lsr w20, w20, #1
    add x22, x22, #1
    b Lfmz_lp
Lfmz_z:
    mov x0, x19
    mov x1, x21
    bl _pm_zero
    b _pm_ep_24

.p2align 2
l_chk_aborted:
    cbz x0, Lca_no
    ldarb w9, [x0]
    cbz w9, Lca_no
    mov x9, x30
    bl _pm_pro_20
    mov w0, #TS_OP_ABORTED
    bl l_ts_err
    mov w0, #1
    b _pm_ep_20
Lca_no:
    mov w0, #0
    ret

.p2align 2
l_ok_from_buf:
    mov x9, x30
    bl _pm_pro_20
    mov x20, x0
    mov x8, x19
    ldp x0, x1, [x20]
    bl _pm_tool_result_ok
    mov x0, x20
    bl _pm_buf_free
    b _pm_ep_20

.p2align 2
l_ok_fmt:
    mov x9, x30
    bl _pm_pro_20
    sub sp, sp, #512
    mov x4, x2
    mov x3, x1
    mov w2, w0
    mov x0, sp
    mov x1, #512
    bl l_ts_snpr3
    cmp w0, #0
    sxtw x1, w0
    csel x1, x1, xzr, gt
    mov x8, x19
    mov x0, sp
    bl _pm_tool_result_ok
    b _pm_ep_20

.p2align 2
l_is_dir_entry:
    ldrb w9, [x0, #OFF_DIRENT_TYPE]
    cmp w9, #SYS_DT_DIR
    b.eq Lide_yes
    cmp w9, #SYS_DT_REG
    b.eq Lide_no
    mov x9, x30
    bl _pm_pro_20
    sub sp, sp, #144
    mov x0, x1
    mov x1, sp
    cbnz w2, Lide_ls
    bl _stat
    b Lide_chk
Lide_ls:
    bl _lstat
Lide_chk:
    cbnz w0, Lide_neg
    ldrh w9, [sp, #OFF_STAT_MODE]
    and w9, w9, #SYS_S_IFMT
    cmp w9, #SYS_S_IFDIR
    cset w0, eq
    b Lide_ret
Lide_neg:
    mov w0, #-1
Lide_ret:
    b _pm_ep_20
Lide_yes:
    mov w0, #1
    ret
Lide_no:
    mov w0, #0
    ret

.p2align 2
l_buf_fmt:
    adrp x17, Ltools_bss@PAGE
    add x17, x17, Ltools_bss@PAGEOFF
    add x1, x17, w1, uxtw
    stp x29, x30, [sp, #-16]!
    mov x29, sp
    sub sp, sp, #48
    stp x2, x3, [sp, #0]
    stp x4, x5, [sp, #16]
    str x6, [sp, #32]
    bl _pm_buf_append_fmt
    mov sp, x29
    ldp x29, x30, [sp], #16
    ret

.p2align 2
l_buf_app_nl:
    mov x9, x30
    bl _pm_pro_20
    mov x19, x0
    bl _pm_buf_append
    mov x0, x19
    mov w1, #10
    bl _pm_buf_append_char
    b _pm_ep_20

.p2align 2
l_fcntl3:
    stp x29, x30, [sp, #-16]!
    mov x29, sp
    sub sp, sp, #16
    sxtw x2, w2
    str x2, [sp, #0]
    bl _fcntl
    mov sp, x29
    ldp x29, x30, [sp], #16
    ret

.p2align 2
l_errf2:
    mov x9, x30
    bl _pm_pro_20
    adrp x17, Ltools_bss@PAGE
    add x17, x17, Ltools_bss@PAGEOFF
    add x0, x17, w0, uxtw
    sub sp, sp, #544
    stp x1, x2, [sp, #0]
    mov x2, x0
    add x0, sp, #16
    mov x1, #512
    bl _snprintf
    mov x8, x19
    add x0, sp, #16
    bl _pm_tool_result_err
    b _pm_ep_20

.p2align 2
l_err_errno:
    mov x9, x30
    bl _pm_pro_22
    mov w20, w0
    mov x21, x1
    mov w22, w2
    cbnz w22, Lere_have
    bl ___error
    ldr w22, [x0]
Lere_have:
    mov w0, w22
    bl _strerror
    mov x2, x0
    mov x1, x21
    cbnz x21, Lere_go
    mov x1, x0
Lere_go:
    mov w0, w20
    bl l_errf2
    b _pm_ep_22

.p2align 2
l_fmtdup3:
    adrp x17, Ltools_bss@PAGE
    add x17, x17, Ltools_bss@PAGEOFF
    add x0, x17, w0, uxtw
    stp x29, x30, [sp, #-16]!
    mov x29, sp
    sub sp, sp, #352
    stp x1, x2, [sp, #0]
    str x3, [sp, #16]
    mov x2, x0
    add x0, sp, #32
    mov x1, #320
    bl _snprintf
    add x0, sp, #32
    bl _strdup
    mov sp, x29
    ldp x29, x30, [sp], #16
    ret

.p2align 2
l_set_eres_err:
    mov x9, x30
    bl _pm_pro_20
    bl l_fmtdup3
    str x0, [x19, #OFF_ERES_ERR]
    b _pm_ep_20

.globl _pm_trunc_free
.p2align 2
_pm_trunc_free:
    mov w1, #1
    mov x2, #SZ_PM_TRUNC
    b l_free_mask_zero

.globl _pm_format_size
.p2align 2
_pm_format_size:
    stp x29, x30, [sp, #-16]!
    mov x29, sp
    bl l_tools_init
    cmp x0, #1024
    b.hs Lfs_large
    mov x3, x0
    mov x0, x1
    mov x1, x2
    mov w2, #TS_PCT_ZUB
    b Lfs_call
Lfs_large:
    ucvtf d0, x0
    movz x9, #16, lsl #16
    cmp x0, x9
    mov w10, #1024
    movz w11, #16, lsl #16
    csel w10, w10, w11, lo
    mov w11, #TS_KB
    mov w12, #TS_MB
    csel w4, w11, w12, lo
    adrp x17, Ltools_bss@PAGE
    add x17, x17, Ltools_bss@PAGEOFF
    add x4, x17, w4, uxtw
    ucvtf d1, w10
    fdiv d0, d0, d1
    fmov x3, d0
    mov x0, x1
    mov x1, x2
    mov w2, #TS_PCT_1FS
Lfs_call:
    bl l_ts_snpr3
    ldp x29, x30, [sp], #16
    ret

.p2align 2
l_count_lines_in:
    cbz x1, Lcli_zero
    mov x9, x30
    bl _pm_pro_20
    mov x19, x0
    mov x20, x1
    mov w2, #10
    bl _pm_neon_count_byte
    sub x9, x20, #1
    ldrb w10, [x19, x9]
    cmp w10, #10
    cinc x0, x0, ne
    b _pm_ep_20
Lcli_zero:
    mov x0, #0
    ret

.p2align 2
l_split_lines:
    cbnz x1, Lsl_nonempty
    str xzr, [x2]
    mov x0, #0
    ret
Lsl_nonempty:
    mov x9, x30
    bl _pm_pro_26
    mov x19, x0
    mov x20, x1
    mov x21, x2
    mov w2, #10
    bl _pm_neon_count_byte
    add x0, x0, #1
    lsl x0, x0, #4
    bl _malloc
    mov x22, x0
    mov x23, #0
    mov x24, #0
Lsl_loop:
    cmp x24, x20
    b.hi Lsl_done
    add x0, x19, x24
    sub x1, x20, x24
    mov w2, #10
    bl _pm_neon_memchr
    mov x25, x0
    sub x9, x25, x19
    cmp x25, #0
    csel x26, x9, x20, ne
    add x9, x19, x24
    sub x10, x26, x24
    add x11, x22, x23, lsl #4
    stp x9, x10, [x11]
    add x23, x23, #1
    cbz x25, Lsl_done
    add x24, x26, #1
    cmp x24, x20
    b.ne Lsl_loop
Lsl_done:
    str x23, [x21]
    mov x0, x22
    b _pm_ep_26

.p2align 2
l_trunc_init:
    mov x9, x30
    bl _pm_pro_24
    bl l_tools_init
    mov x19, x8
    mov x20, x0
    cbnz x20, Lti_hp
    mov w0, #TS_EMPTY
    bl l_ts_x0
    mov x20, x0
Lti_hp:
    mov x21, x1
    mov x22, x2
    mov x23, x3
    mov x0, x19
    mov x1, #SZ_PM_TRUNC
    bl _pm_zero
    str x22, [x19, #OFF_TR_MAX_LINES]
    str x23, [x19, #OFF_TR_MAX_BYTES]
    str x21, [x19, #OFF_TR_TOT_BYTES]
    mov x0, x20
    mov x1, x21
    bl l_count_lines_in
    mov x24, x0
    str x24, [x19, #OFF_TR_TOT_LINES]
    cmp x24, x22
    b.hi Lti_need
    cmp x21, x23
    b.hi Lti_need
    mov x0, x20
    mov x1, x21
    bl _strndup
    str x0, [x19, #OFF_TR_CONTENT]
    str x21, [x19, #OFF_TR_LEN]
    str x21, [x19, #OFF_TR_OUT_BYTES]
    str x24, [x19, #OFF_TR_OUT_LINES]
    mov x0, #0
    b Lti_ret
Lti_need:
    mov x0, x20
Lti_ret:
    b _pm_ep_24

.globl _pm_truncate_head
.p2align 2
_pm_truncate_head:
    mov x9, x30
    bl _pm_pro_28
    mov x19, x8
    mov x21, x1
    mov x22, x2
    mov x23, x3
    bl l_trunc_init
    mov x20, x0
    cbz x20, Lth_ret
    mov x0, x20
    mov x1, x21
    mov w2, #10
    bl _pm_neon_memchr
    sub x9, x0, x20
    cmp x0, #0
    csel x9, x9, x21, ne
    cmp x9, x23
    b.ls Lth_scan_init
    mov w0, #TS_EMPTY
    bl l_ts_x0
    bl _strdup
    str x0, [x19, #OFF_TR_CONTENT]
    mov w9, #1
    strb w9, [x19, #OFF_TR_TRUNCATED]
    strb w9, [x19, #OFF_TR_FIRST_EXC]
    mov w9, #2
    str w9, [x19, #OFF_TR_BY]
    b Lth_ret
Lth_scan_init:
    mov x24, #0
    mov x25, #0
    mov x26, #0
    mov w27, #1
Lth_scan:
    cmp x24, x21
    b.hs Lth_scan_done
    cmp x26, x22
    b.hs Lth_scan_done
    add x0, x20, x24
    sub x1, x21, x24
    mov w2, #10
    bl _pm_neon_memchr
    sub x9, x0, x20
    cmp x0, #0
    csel x9, x9, x21, ne
    cmp x9, x23
    b.ls Lth_take
    mov w27, #2
    b Lth_scan_done
Lth_take:
    mov x25, x9
    add x26, x26, #1
    cbz x0, Lth_scan_done
    add x24, x9, #1
    b Lth_scan
Lth_scan_done:
    mov x0, x20
    mov x1, x25
    bl _strndup
    str x0, [x19, #OFF_TR_CONTENT]
    str x25, [x19, #OFF_TR_LEN]
    str x25, [x19, #OFF_TR_OUT_BYTES]
    mov w9, #1
    strb w9, [x19, #OFF_TR_TRUNCATED]
    str w27, [x19, #OFF_TR_BY]
    str x26, [x19, #OFF_TR_OUT_LINES]
Lth_ret:
    b _pm_ep_28

.globl _pm_truncate_tail
.p2align 2
_pm_truncate_tail:
    mov x9, x30
    bl _pm_pro_28
    mov x19, x8
    mov x21, x1
    mov x22, x2
    mov x23, x3
    bl l_trunc_init
    mov x20, x0
    cbz x20, Ltt_ret
    mov x9, x21
    mov x24, x21
    mov x25, #0
    mov w26, #1
    mov w27, #0
    cbz x9, Ltt_loop
    sub x10, x9, #1
    ldrb w11, [x20, x10]
    cmp w11, #10
    csel x9, x10, x9, eq
Ltt_loop:
    cmp x25, x22
    b.hs Ltt_done
    mov x10, x9
Ltt_find_ls:
    cbz x10, Ltt_got_ls
    sub x11, x10, #1
    ldrb w12, [x20, x11]
    cmp w12, #10
    b.eq Ltt_got_ls
    mov x10, x11
    b Ltt_find_ls
Ltt_got_ls:
    sub x11, x21, x10
    cmp x11, x23
    b.ls Ltt_accept
    mov w26, #2
    cbnz x25, Ltt_done
    cbz x23, Ltt_done
    cmp x21, x23
    sub x12, x21, x23
    csel x12, x12, xzr, hi
Ltt_utf8:
    cmp x12, x21
    b.hs Ltt_utf8_done
    ldrb w13, [x20, x12]
    and w13, w13, #0xC0
    cmp w13, #0x80
    b.ne Ltt_utf8_done
    add x12, x12, #1
    b Ltt_utf8
Ltt_utf8_done:
    mov x24, x12
    mov x25, #1
    mov w27, #1
    b Ltt_done
Ltt_accept:
    mov x24, x10
    add x25, x25, #1
    cbz x10, Ltt_done
    sub x9, x10, #1
    b Ltt_loop
Ltt_done:
    add x0, x20, x24
    sub x28, x21, x24
    mov x1, x28
    bl _strndup
    str x0, [x19, #OFF_TR_CONTENT]
    str x28, [x19, #OFF_TR_LEN]
    str x28, [x19, #OFF_TR_OUT_BYTES]
    mov w9, #1
    strb w9, [x19, #OFF_TR_TRUNCATED]
    str w26, [x19, #OFF_TR_BY]
    str x25, [x19, #OFF_TR_OUT_LINES]
    strb w27, [x19, #OFF_TR_PARTIAL]
Ltt_ret:
    b _pm_ep_28

.globl _pm_truncate_line
.p2align 2
_pm_truncate_line:
    cmp x1, x2
    b.hi Ltl_cut
    cbz x3, Ltl_fit_dup
    strb wzr, [x3]
Ltl_fit_dup:
    b _strndup
Ltl_cut:
    mov x9, x30
    bl _pm_pro_22
    bl l_tools_init
    sub sp, sp, #32
    mov x19, x0
    mov x20, x3
    mov x21, x2
Ltl_utf8:
    cbz x21, Ltl_utf8_done
    ldrb w9, [x19, x21]
    and w9, w9, #0xC0
    cmp w9, #0x80
    b.ne Ltl_utf8_done
    sub x21, x21, #1
    b Ltl_utf8
Ltl_utf8_done:
    mov x0, sp
    add x1, x21, #20
    bl _pm_buf_init
    mov x0, sp
    mov x1, x19
    mov x2, x21
    bl _pm_buf_append
    mov x0, sp
    mov w1, #TS_TRUNC_SFX
    bl l_ts_bcs
    cbz x20, Ltl_no_flag
    mov w9, #1
    strb w9, [x20]
Ltl_no_flag:
    ldr x0, [sp, #OFF_BUF_DATA]
    b _pm_ep_22

.globl _pm_tool_result_free
.p2align 2
_pm_tool_result_free:
    mov w1, #0x1d
    mov x2, #SZ_PM_TOOL_RES
    b l_free_mask_zero

.globl _pm_tool_result_ok
.p2align 2
_pm_tool_result_ok:
    mov x9, x30
    bl _pm_pro_22
    bl l_tools_init
    mov x19, x8
    mov x20, x0
    mov x21, x1
    mov x0, x19
    mov x1, #SZ_PM_TOOL_RES
    bl _pm_zero
    cbnz x20, Ltro_has_txt
    mov w0, #TS_EMPTY
    bl l_ts_x0
    mov x20, x0
Ltro_has_txt:
    mov x0, x20
    mov x1, x21
    bl _strndup
    str x0, [x19, #OFF_TRES_TEXT]
    str x21, [x19, #OFF_TRES_TEXT_LEN]
    b _pm_ep_22

.globl _pm_tool_result_err
.p2align 2
_pm_tool_result_err:
    mov x9, x30
    bl _pm_pro_20
    bl l_tools_init
    mov x19, x8
    mov x20, x0
    cbnz x20, Ltre_has_msg
    mov w0, #TS_TOOL_ERR
    bl l_ts_x0
    mov x20, x0
Ltre_has_msg:
    mov x0, x20
    bl _strlen
    mov x1, x0
    mov x0, x20
    mov x8, x19
    bl _pm_tool_result_ok
    mov w9, #1
    strb w9, [x19, #OFF_TRES_IS_ERR]
    b _pm_ep_20

.p2align 2
l_resolve_path:
    mov x9, x30
    bl _pm_pro_22
    mov x19, x2
    mov x20, x3
    mov x22, x1
    mov w1, #TS_DOT
    bl l_str_or_ts
    mov x21, x0
    cbz x22, Lrp_use_base
    ldrb w9, [x22]
    cbz w9, Lrp_use_base
    cmp w9, #46
    b.ne Lrp_chk_at
    ldrb w10, [x22, #1]
    cbz w10, Lrp_use_base
Lrp_chk_at:
    cmp w9, #64
    b.ne Lrp_chk_sl
    add x22, x22, #1
    ldrb w9, [x22]
Lrp_chk_sl:
    cmp w9, #47
    b.ne Lrp_chk_tilde
    mov w2, #TS_PCT_S
    mov x3, x22
    b Lrp_fmt
Lrp_chk_tilde:
    cmp w9, #126
    b.ne Lrp_join
    ldrb w10, [x22, #1]
    cbz w10, Lrp_home
    cmp w10, #47
    b.ne Lrp_join
Lrp_home:
    mov w0, #TS_HOME
    bl l_ts_x0
    bl _getenv
    cbz x0, Lrp_join
    mov x3, x0
    mov w2, #TS_PCT_SS
    add x4, x22, #1
    b Lrp_fmt
Lrp_join:
    mov w2, #TS_PCT_S_SL_S
    mov x3, x21
    mov x4, x22
    b Lrp_fmt
Lrp_use_base:
    mov w2, #TS_PCT_S
    mov x3, x21
Lrp_fmt:
    mov x0, x19
    mov x1, x20
    bl l_ts_snpr3
    b _pm_ep_22

.p2align 2
l_detect_image_mime:
    mov x9, x30
    bl _pm_pro_26
    mov x19, x0
    mov x20, x1
    adrp x9, Ltools_bss@PAGE
    add x9, x9, Ltools_bss@PAGEOFF
    add x21, x9, #TS_IMG_SIGS
    add x22, x9, #TS_IMG_MIMES
    add x23, x9, #TS_IMG_OFFS
    mov x24, #0
Ldim_loop:
    cmp x24, #6
    b.hs Ldim_none
    mov x0, x21
    bl _strlen
    mov x25, x0
    ldrb w26, [x23, x24]
    add x9, x26, x25
    cmp x20, x9
    b.lo Ldim_next
    add x0, x19, x26
    mov x1, x21
    mov x2, x25
    bl _memcmp
    cbnz w0, Ldim_next
    cmp x24, #4
    b.ne Ldim_hit
    mov x0, x19
    mov w1, #TS_RIFF
    bl l_ts_x1
    mov x2, #4
    bl _memcmp
    cbnz w0, Ldim_next
Ldim_hit:
    mov x0, x22
    b Ldim_ret
Ldim_next:
    add x21, x21, x25
    add x21, x21, #1
    mov x0, x22
    bl l_tcstr_next
    mov x22, x0
    add x24, x24, #1
    b Ldim_loop
Ldim_none:
    mov x0, #0
Ldim_ret:
    b _pm_ep_26

.p2align 2
l_read_whole_file:
    mov x9, x30
    bl _pm_pro_26
    sub sp, sp, #160
    mov x19, x1
    mov x20, x2
    mov x24, #0
    mov w22, #0
    mov w1, #SYS_O_RDONLY
    bl _open
    mov w21, w0
    tbnz w21, #31, Lrwf_errno
    mov w0, w21
    mov x1, sp
    bl _fstat
    cbnz w0, Lrwf_errno
    ldr x23, [sp, #OFF_STAT_SIZE]
    cmp x23, #0
    mov x9, #4096
    csel x23, x23, x9, gt
    add x0, x23, #1
    bl _malloc
    mov x24, x0
    cbz x24, Lrwf_oom
    mov x25, #0
Lrwf_loop:
    cmp x25, x23
    b.ne Lrwf_read
    lsl x23, x23, #1
    mov x0, x24
    add x1, x23, #1
    bl _realloc
    cbz x0, Lrwf_oom
    mov x24, x0
Lrwf_read:
    mov w0, w21
    add x1, x24, x25
    sub x2, x23, x25
    bl _read
    tbnz x0, #63, Lrwf_rerr
    cbz x0, Lrwf_eof
    add x25, x25, x0
    b Lrwf_loop
Lrwf_rerr:
    bl ___error
    ldr w22, [x0]
    cmp w22, #SYS_EINTR
    b.eq Lrwf_loop
    b Lrwf_fail
Lrwf_eof:
    mov w0, w21
    bl _close
    strb wzr, [x24, x25]
    str x25, [x19]
    cbz x20, Lrwf_ok
    str wzr, [x20]
Lrwf_ok:
    mov x0, x24
    b Lrwf_ret
Lrwf_oom:
    mov w22, #SYS_ENOMEM
    b Lrwf_fail
Lrwf_errno:
    bl ___error
    ldr w22, [x0]
Lrwf_fail:
    tbnz w21, #31, Lrwf_noclose
    mov w0, w21
    bl _close
Lrwf_noclose:
    mov x0, x24
    bl _free
    cbz x20, Lrwf_null
    str w22, [x20]
Lrwf_null:
    mov x0, #0
Lrwf_ret:
    b _pm_ep_26

.p2align 2
l_write_whole_file:
    mov x9, x30
    bl _pm_pro_24
    sub sp, sp, #16
    mov x19, x2
    mov x20, x3
    mov x21, x4
    mov x9, #0x1a4
    str x9, [sp, #0]
    bl _open
    mov w22, w0
    tbnz w22, #31, Lwwf_open_err
    mov w0, w22
    mov x1, x19
    mov x2, x20
    bl _pm_write_all
    mov w23, w0
    mov w0, w22
    bl _close
    cbz w23, Lwwf_ok
    cbz x21, Lwwf_ret_m1
    str w23, [x21]
    b Lwwf_ret_m1
Lwwf_open_err:
    cbz x21, Lwwf_ret_m1
    bl ___error
    ldr w9, [x0]
    str w9, [x21]
Lwwf_ret_m1:
    mov w0, #-1
    b Lwwf_ret
Lwwf_ok:
    mov w0, #0
Lwwf_ret:
    b _pm_ep_24

.p2align 2
l_find_nth_nl:
    mov x9, x30
    bl _pm_pro_26
    mov x19, x0
    mov x20, x1
    mov x21, x2
    mov x22, x3
    mov w23, w4
    mov x24, #0
Lfnn_loop:
    cmp x24, x22
    b.ge Lfnn_done
    cmp x21, x20
    b.hs Lfnn_done
    add x0, x19, x21
    sub x1, x20, x21
    mov w2, #10
    bl _pm_neon_memchr
    cbz x0, Lfnn_ret_len
    sub x21, x0, x19
    cbnz w23, Lfnn_inc
    add x9, x24, #1
    cmp x9, x22
    b.ge Lfnn_next
Lfnn_inc:
    add x21, x21, #1
Lfnn_next:
    add x24, x24, #1
    b Lfnn_loop
Lfnn_ret_len:
    mov x0, x20
    b Lfnn_ret
Lfnn_done:
    mov x0, x21
Lfnn_ret:
    b _pm_ep_26

.globl _pm_exec_read
.p2align 2
_pm_exec_read:
    mov x9, x30
    bl _pm_pro_28
    bl l_tools_init
    sub sp, sp, #800
    mov x19, x8
    mov x20, x1
    mov x21, x6
    mov x22, x0
    strb w4, [sp, #768]
    strb w5, [sp, #769]
    str x2, [sp, #776]
    str x3, [sp, #784]
    mov x0, x21
    bl l_chk_aborted
    cbnz w0, Ler_ret
    mov x0, x22
    mov x1, x20
    mov x2, sp
    mov x3, #512
    bl l_resolve_path
    str xzr, [sp, #704]
    str wzr, [sp, #712]
    mov x0, sp
    add x1, sp, #704
    add x2, sp, #712
    bl l_read_whole_file
    mov x22, x0
    cbnz x22, Ler_got_raw
    mov w0, #TS_ENOENT_OPEN
    mov x1, sp
    ldr w2, [sp, #712]
    bl l_err_errno
    b Ler_ret
Ler_got_raw:
    mov x0, x21
    bl l_chk_aborted
    cbz w0, Ler_not_ab1
    mov x0, x22
    bl _free
    b Ler_ret
Ler_not_ab1:
    ldr x23, [sp, #704]
    mov x0, x22
    mov x1, x23
    bl l_detect_image_mime
    cbz x0, Ler_text
    mov x24, x0
    mov x0, x22
    bl _free
    mov w0, #TS_READ_IMG
    mov x1, x20
    mov x2, x24
    bl l_ok_fmt
    mov w9, #1
    strb w9, [x19, #OFF_TRES_IS_IMG]
    add x0, x19, #OFF_TRES_IMG_MIME
    mov x1, x24
    mov x2, #31
    bl _strncpy
    b Ler_ret
Ler_text:
    mov x0, x22
    mov x1, x23
    mov w2, #10
    bl _pm_neon_count_byte
    add x26, x0, #1
    ldrb w9, [sp, #768]
    ldr x10, [sp, #776]
    mov x27, #0
    cbz w9, Ler_sl_ok
    cmp x10, #0
    b.le Ler_sl_ok
    sub x27, x10, #1
Ler_sl_ok:
    cmp x27, x26
    b.lo Ler_sl_in
    mov x0, x22
    bl _free
    mov w0, #TS_OFF_OOB
    ldr x1, [sp, #776]
    mov x2, x26
    bl l_errf2
    b Ler_ret
Ler_sl_in:
    mov x0, x22
    mov x1, x23
    mov x2, #0
    mov x3, x27
    mov w4, #1
    bl l_find_nth_nl
    mov x24, x0
    sub x28, x26, x27
    mov x25, x23
    ldrb w9, [sp, #769]
    cbz w9, Ler_no_lim
    ldr x10, [sp, #784]
    tbnz x10, #63, Ler_no_lim
    add x11, x27, x10
    cmp x11, x26
    b.hs Ler_no_lim
    mov x28, x10
    mov x0, x22
    mov x1, x23
    mov x2, x24
    mov x3, x10
    mov w4, #0
    bl l_find_nth_nl
    mov x25, x0
Ler_no_lim:
    add x20, x22, x24
    sub x21, x25, x24
    add x8, sp, #512
    mov x0, x20
    mov x1, x21
    mov x2, #PM_DEFAULT_MAX_LINES_V
    mov x3, #PM_DEFAULT_MAX_BYTES_V
    bl _pm_truncate_head
    str xzr, [sp, #760]
    ldrb w9, [sp, #(512 + OFF_TR_FIRST_EXC)]
    cbz w9, Ler_free_raw
    mov x0, x20
    mov x1, x21
    mov w2, #10
    bl _pm_neon_memchr
    sub x9, x0, x20
    cmp x0, #0
    csel x9, x9, x21, ne
    str x9, [sp, #760]
Ler_free_raw:
    mov x0, x22
    bl _free
    add x24, x27, #1
    add x0, sp, #592
    ldr x1, [sp, #(512 + OFF_TR_LEN)]
    add x1, x1, #128
    bl _pm_buf_init
    mov x0, #PM_DEFAULT_MAX_BYTES_V
    add x1, sp, #640
    mov x2, #24
    bl _pm_format_size
    ldrb w9, [sp, #(512 + OFF_TR_FIRST_EXC)]
    cbz w9, Ler_norm_out
    ldr x0, [sp, #760]
    add x1, sp, #616
    mov x2, #24
    bl _pm_format_size
    add x0, sp, #592
    mov w1, #TS_LINE_EXC
    mov x2, x24
    add x3, sp, #616
    add x4, sp, #640
    bl l_buf_fmt
    b Ler_make_res
Ler_norm_out:
    add x0, sp, #592
    ldr x1, [sp, #(512 + OFF_TR_CONTENT)]
    ldr x2, [sp, #(512 + OFF_TR_LEN)]
    bl _pm_buf_append
    ldrb w9, [sp, #(512 + OFF_TR_TRUNCATED)]
    cbz w9, Ler_chk_more
    ldr x9, [sp, #(512 + OFF_TR_OUT_LINES)]
    add x25, x24, x9
    sub x25, x25, #1
    strb wzr, [sp, #664]
    ldr w9, [sp, #(512 + OFF_TR_BY)]
    cmp w9, #1
    b.eq Ler_show_fmt
    add x0, sp, #664
    mov x1, #36
    mov w2, #TS_LIM_TAG
    add x3, sp, #640
    bl l_ts_snpr3
Ler_show_fmt:
    add x0, sp, #592
    mov w1, #TS_SHOWING
    mov x2, x24
    mov x3, x25
    mov x4, x26
    add x5, sp, #664
    add x6, x25, #1
    bl l_buf_fmt
    b Ler_make_res
Ler_chk_more:
    ldrb w9, [sp, #769]
    cbz w9, Ler_make_res
    add x9, x27, x28
    cmp x9, x26
    b.hs Ler_make_res
    add x3, x9, #1
    sub x2, x26, x9
    add x0, sp, #592
    mov w1, #TS_MORE_LINES
    bl l_buf_fmt
Ler_make_res:
    add x0, sp, #592
    bl l_ok_from_buf
    ldrb w9, [sp, #(512 + OFF_TR_TRUNCATED)]
    cbz w9, Ler_cleanup
    ldr w9, [sp, #(512 + OFF_TR_BY)]
    mov w1, #TS_LINES
    mov w10, #TS_BYTES
    cmp w9, #1
    csel w1, w1, w10, eq
    bl l_ts_x1
    mov w0, #TS_DETAILS_JSON
    mov x2, x26
    ldr x3, [sp, #(512 + OFF_TR_OUT_LINES)]
    bl l_fmtdup3
    str x0, [x19, #OFF_TRES_DETAILS]
Ler_cleanup:
    add x0, sp, #512
    bl _pm_trunc_free
Ler_ret:
    b _pm_ep_28

.p2align 2
l_mkdir_p:
    mov x9, x30
    bl _pm_pro_20
    mov x19, x0
    ldrb w9, [x19]
    cbz w9, Lmp_final
    add x20, x19, #1
Lmp_loop:
    ldrb w9, [x20]
    cbz w9, Lmp_final
    cmp w9, #47
    b.ne Lmp_next
    strb wzr, [x20]
    mov x0, x19
    mov w1, #0x1ed
    bl _mkdir
    cbz w0, Lmp_restore
    bl ___error
    ldr w9, [x0]
    cmp w9, #SYS_EEXIST
    b.eq Lmp_restore
    mov w9, #47
    strb w9, [x20]
    mov w0, #-1
    b Lmp_ret
Lmp_restore:
    mov w9, #47
    strb w9, [x20]
Lmp_next:
    add x20, x20, #1
    b Lmp_loop
Lmp_final:
    mov x0, x19
    mov w1, #0x1ed
    bl _mkdir
    cbz w0, Lmp_ok
    bl ___error
    ldr w9, [x0]
    cmp w9, #SYS_EEXIST
    cset w0, ne
    neg w0, w0
    b Lmp_ret
Lmp_ok:
    mov w0, #0
Lmp_ret:
    b _pm_ep_20

.globl _pm_exec_write
.p2align 2
_pm_exec_write:
    mov x9, x30
    bl _pm_pro_24
    bl l_tools_init
    sub sp, sp, #528
    mov x19, x8
    mov x20, x1
    mov x21, x2
    mov x22, x3
    mov x23, x0
    mov x0, x4
    bl l_chk_aborted
    cbnz w0, Lew_ret
    mov x0, x23
    mov x1, x20
    mov x2, sp
    mov x3, #512
    bl l_resolve_path
    mov x0, sp
    mov w1, #47
    bl _strrchr
    mov x23, x0
    cbz x23, Lew_write
    mov x9, sp
    cmp x23, x9
    b.ls Lew_write
    strb wzr, [x23]
    mov x0, sp
    bl l_mkdir_p
    cbz w0, Lew_mkdir_ok
    mov w0, #TS_MKDIR_ERR
    mov x1, sp
    mov w2, #0
    bl l_err_errno
    b Lew_ret
Lew_mkdir_ok:
    mov w9, #47
    strb w9, [x23]
Lew_write:
    str wzr, [sp, #512]
    mov x0, sp
    mov w1, #(SYS_O_WRONLY | SYS_O_CREAT | SYS_O_TRUNC)
    mov x2, x21
    mov x3, x22
    add x4, sp, #512
    bl l_write_whole_file
    cbz w0, Lew_ok
    mov w0, #TS_WRITE_ERR
    mov x1, sp
    ldr w2, [sp, #512]
    bl l_err_errno
    b Lew_ret
Lew_ok:
    mov w0, #TS_WROTE_OK
    mov x1, x20
    bl l_ok_fmt
Lew_ret:
    b _pm_ep_24

.p2align 2
l_normalize_to_lf:
    mov x9, x30
    bl _pm_pro_22
    mov x19, x0
    mov x20, x1
    mov x21, x2
    add x0, x20, #1
    bl _malloc
    mov x9, #0
    mov x10, #0
Lnlf_loop:
    cmp x9, x20
    b.hs Lnlf_done
    ldrb w11, [x19, x9]
    cmp w11, #13
    b.ne Lnlf_store
    add x12, x9, #1
    cmp x12, x20
    b.hs Lnlf_set_lf
    ldrb w13, [x19, x12]
    cmp w13, #10
    csel x9, x12, x9, eq
Lnlf_set_lf:
    mov w11, #10
Lnlf_store:
    strb w11, [x0, x10]
    add x10, x10, #1
    add x9, x9, #1
    b Lnlf_loop
Lnlf_done:
    strb wzr, [x0, x10]
    str x10, [x21]
    b _pm_ep_22

.p2align 2
l_norm_str_field:
    ldp x9, x10, [x0]
    mov x2, x1
    mov x1, x10
    mov x0, x9
    cbnz x0, Lnsf_go
    adrp x17, Ltools_bss@PAGE
    add x17, x17, Ltools_bss@PAGEOFF
    add x0, x17, #TS_EMPTY
Lnsf_go:
    b l_normalize_to_lf

.p2align 2
l_normalize_fuzzy:
    mov x9, x30
    bl _pm_pro_24
    sub sp, sp, #32
    mov x19, x0
    mov x20, x1
    mov x21, x2
    adrp x23, Ltools_bss@PAGE
    add x23, x23, Ltools_bss@PAGEOFF
    add x23, x23, #TS_FUZZY_TBL
    mov x0, sp
    add x1, x20, #16
    bl _pm_buf_init
    mov x22, #0
Lnf_loop:
    cmp x22, x20
    b.hi Lnf_done
    b.eq Lnf_eol
    ldrb w24, [x19, x22]
    cmp w24, #10
    b.ne Lnf_char
Lnf_eol:
    ldp x9, x10, [sp, #OFF_BUF_DATA]
Lnf_trim:
    cbz x10, Lnf_trim_done
    sub x11, x10, #1
    ldrb w12, [x9, x11]
    cmp w12, #32
    b.eq Lnf_trim_dec
    cmp w12, #9
    b.eq Lnf_trim_dec
    cmp w12, #13
    b.ne Lnf_trim_done
Lnf_trim_dec:
    mov x10, x11
    b Lnf_trim
Lnf_trim_done:
    str x10, [sp, #OFF_BUF_LEN]
    cmp x22, x20
    b.hs Lnf_next
    mov x0, sp
    mov w1, #10
    bl _pm_buf_append_char
    b Lnf_next
Lnf_char:
    cmp w24, #0xC2
    b.ne Lnf_chk_e3
    add x9, x22, #1
    cmp x9, x20
    b.hs Lnf_emit
    ldrb w10, [x19, x9]
    cmp w10, #0xA0
    b.ne Lnf_emit
    mov w24, #32
    mov x22, x9
    b Lnf_emit
Lnf_chk_e3:
    add x9, x22, #2
    cmp x9, x20
    b.hs Lnf_emit
    add x10, x22, #1
    ldrb w11, [x19, x10]
    ldrb w12, [x19, x9]
    mov x13, #0
Lnf_tbl_loop:
    cmp x13, #40
    b.hs Lnf_emit
    add x14, x23, x13
    ldrb w15, [x14, #0]
    cmp w24, w15
    b.ne Lnf_tbl_next
    ldrb w15, [x14, #1]
    cmp w11, w15
    b.ne Lnf_tbl_next
    ldrb w15, [x14, #2]
    cmp w12, w15
    b.lo Lnf_tbl_next
    ldrb w15, [x14, #3]
    cmp w12, w15
    b.hi Lnf_tbl_next
    ldrb w24, [x14, #4]
    mov x22, x9
    b Lnf_emit
Lnf_tbl_next:
    add x13, x13, #5
    b Lnf_tbl_loop
Lnf_emit:
    mov x0, sp
    mov w1, w24
    bl _pm_buf_append_char
Lnf_next:
    add x22, x22, #1
    b Lnf_loop
Lnf_done:
    ldp x0, x9, [sp, #OFF_BUF_DATA]
    strb wzr, [x0, x9]
    str x9, [x21]
    b _pm_ep_24

.p2align 2
l_cmp_matched_edit:
    ldr x2, [x0]
    ldr x3, [x1]
    cmp x2, x3
    cset w4, hi
    cset w5, lo
    sub w0, w4, w5
    ret

.p2align 2
l_emit_seg_lines:
    mov x9, x30
    bl _pm_pro_28
    mov x19, x0
    mov x20, x1
    uxtb w21, w2
    mov x22, x3
    mov x23, x4
    mov x24, x5
    mov x25, #0
    mov x26, #0
Lesl_loop:
    cmp x26, x24
    b.hs Lesl_done
    add x0, x23, x26
    sub x1, x24, x26
    mov w2, #10
    bl _pm_neon_memchr
    mov x27, x0
    sub x9, x27, x23
    cmp x27, #0
    csel x28, x9, x24, ne
    mov x0, x19
    mov w1, #TS_DIFF_LN
    mov x2, x21
    add x3, x22, x25
    bl l_buf_fmt
    mov x0, x19
    add x1, x23, x26
    sub x2, x28, x26
    bl l_buf_app_nl
    mov x0, x20
    mov w1, w21
    bl _pm_buf_append_char
    mov x0, x20
    add x1, x23, x26
    sub x2, x28, x26
    bl l_buf_app_nl
    add x25, x25, #1
    cbz x27, Lesl_done
    add x26, x28, #1
    cmp x26, x24
    b.ne Lesl_loop
Lesl_done:
    mov x0, x25
    b _pm_ep_28

.p2align 2
l_gen_edit_diff_patch:
    mov x9, x30
    bl _pm_pro_28
    sub sp, sp, #144
    mov x22, x0
    mov x19, x1
    mov x20, x2
    mov x21, x3
    str x4, [sp, #96]
    stp x5, x6, [sp, #72]
    str x7, [sp, #88]
    mov x0, sp
    mov x1, #512
    bl _pm_buf_init
    add x0, sp, #24
    mov x1, #512
    bl _pm_buf_init
    add x0, sp, #24
    mov w1, #TS_PATCH_HDR
    mov x2, x22
    mov x3, x22
    bl l_buf_fmt
    stp xzr, xzr, [sp, #104]
    mov x22, #0
Lgedp_loop:
    ldr x9, [sp, #96]
    cmp x22, x9
    b.hs Lgedp_done
    add x23, x21, x22, lsl #6
    ldp x24, x25, [x23]
    mov x26, x24
    add x27, x24, x25
Lgedp_ls:
    cbz x26, Lgedp_le
    sub x9, x26, #1
    ldrb w10, [x19, x9]
    cmp w10, #10
    b.eq Lgedp_le
    mov x26, x9
    b Lgedp_ls
Lgedp_le:
    cmp x27, x20
    b.hs Lgedp_got_bounds
    ldrb w10, [x19, x27]
    cmp w10, #10
    b.eq Lgedp_got_bounds
    add x27, x27, #1
    b Lgedp_le
Lgedp_got_bounds:
    mov x0, x19
    mov x1, x26
    mov w2, #10
    bl _pm_neon_count_byte
    add x9, x0, #1
    ldr x10, [sp, #104]
    add x11, x9, x10
    stp x9, x11, [sp, #120]
    ldr w12, [sp, #112]
    cbnz w12, Lgedp_has_fl
    str w11, [sp, #112]
Lgedp_has_fl:
    add x0, sp, #48
    sub x1, x27, x26
    ldr x9, [x23, #24]
    add x1, x1, x9
    add x1, x1, #16
    bl _pm_buf_init
    add x0, sp, #48
    add x1, x19, x26
    sub x2, x24, x26
    bl _pm_buf_append
    add x0, sp, #48
    ldr x1, [x23, #40]
    ldr x2, [x23, #24]
    bl _pm_buf_append
    add x0, sp, #48
    add x9, x24, x25
    add x1, x19, x9
    sub x2, x27, x9
    bl _pm_buf_append
    add x0, x19, x26
    sub x1, x27, x26
    bl l_count_lines_in
    str x0, [sp, #136]
    ldp x0, x1, [sp, #(48 + OFF_BUF_DATA)]
    bl l_count_lines_in
    mov x28, x0
    cbz x22, Lgedp_no_gap
    mov x0, sp
    mov w1, #TS_DIFF_GAP
    bl l_ts_bcs
Lgedp_no_gap:
    add x0, sp, #24
    mov w1, #TS_HUNK_HDR
    ldr x2, [sp, #120]
    ldr x3, [sp, #136]
    ldr x4, [sp, #128]
    mov x5, x28
    bl l_buf_fmt
    mov x0, sp
    add x1, sp, #24
    mov w2, #45
    ldr x3, [sp, #120]
    add x4, x19, x26
    sub x5, x27, x26
    bl l_emit_seg_lines
    mov x0, sp
    add x1, sp, #24
    mov w2, #43
    ldr x3, [sp, #128]
    ldp x4, x5, [sp, #(48 + OFF_BUF_DATA)]
    bl l_emit_seg_lines
    ldr x9, [sp, #104]
    ldr x10, [sp, #136]
    sub x11, x28, x10
    add x9, x9, x11
    str x9, [sp, #104]
    add x0, sp, #48
    bl _pm_buf_free
    add x22, x22, #1
    b Lgedp_loop
Lgedp_done:
    ldp x9, x10, [sp, #OFF_BUF_DATA]
    cbz x10, Lgedp_store
    sub x11, x10, #1
    ldrb w12, [x9, x11]
    cmp w12, #10
    b.ne Lgedp_store
    strb wzr, [x9, x11]
Lgedp_store:
    ldp x10, x11, [sp, #72]
    str x9, [x10]
    ldr x9, [sp, #(24 + OFF_BUF_DATA)]
    str x9, [x11]
    ldr w9, [sp, #112]
    ldr x10, [sp, #88]
    str w9, [x10]
    b _pm_ep_28

.globl _pm_edit_apply_result_free
.p2align 2
_pm_edit_apply_result_free:
    mov w1, #0x2d
    mov x2, #SZ_PM_EDIT_RES
    b l_free_mask_zero

.globl _pm_apply_edits_text
.p2align 2
_pm_apply_edits_text:
    mov x9, x30
    bl _pm_pro_28
    bl l_tools_init
    sub sp, sp, #144
    mov x19, x8
    mov x21, x0
    mov x22, x1
    mov x26, x2
    mov x25, x3
    mov x27, x4
    mov x0, x19
    mov x1, #SZ_PM_EDIT_RES
    bl _pm_zero
    cbnz x25, Laet_nonempty
    mov w0, #TS_EDITS_EMPTY
    bl l_set_eres_err
    b Laet_ret
Laet_nonempty:
    mov w9, #0
    cmp x22, #3
    b.lo Laet_bom_set
    ldrh w10, [x21]
    ldrb w11, [x21, #2]
    orr w10, w10, w11, lsl #16
    movz w11, #0xBBEF
    movk w11, #0x00BF, lsl #16
    cmp w10, w11
    cset w9, eq
Laet_bom_set:
    strb w9, [sp, #112]
    cbz w9, Laet_body_ok
    add x21, x21, #3
    sub x22, x22, #3
Laet_body_ok:
    mov x0, x21
    mov x1, x22
    mov w2, #TS_CRLF
    bl l_ts_x2
    mov x3, #2
    bl _pm_neon_find_substr
    cmp x0, #0
    cset w9, ge
    strb w9, [sp, #113]
    str xzr, [sp, #48]
    mov x0, x21
    mov x1, x22
    add x2, sp, #48
    bl l_normalize_to_lf
    mov x28, x0
    str x28, [sp, #96]
    mov x0, x25
    mov x1, #64
    bl _calloc
    mov x20, x0
    str xzr, [sp, #104]
    strb wzr, [sp, #114]
    mov x23, #0
Laet_prep:
    cmp x23, x25
    b.hs Laet_prep_done
    add x24, x20, x23, lsl #6
    add x0, x26, x23, lsl #5
    add x1, x24, #16
    bl l_norm_str_field
    str x0, [x24, #32]
    add x0, x26, x23, lsl #5
    add x0, x0, #OFF_EOP_NEW
    add x1, x24, #24
    bl l_norm_str_field
    str x0, [x24, #40]
    ldr x3, [x24, #16]
    cbnz x3, Laet_chk_exact
    mov w0, #TS_OLDTEXT_EMPTY
    mov x1, x27
    bl l_set_eres_err
    b Laet_cleanup
Laet_chk_exact:
    mov x0, x28
    ldr x1, [sp, #48]
    ldr x2, [x24, #32]
    bl _pm_neon_find_substr
    tbz x0, #63, Laet_prep_next
    mov w9, #1
    strb w9, [sp, #114]
Laet_prep_next:
    add x23, x23, #1
    b Laet_prep
Laet_prep_done:
    mov x21, x28
    ldr x22, [sp, #48]
    str x22, [sp, #56]
    ldrb w9, [sp, #114]
    cbz w9, Laet_match_init
    mov x0, x28
    mov x1, x22
    add x2, sp, #56
    bl l_normalize_fuzzy
    str x0, [sp, #104]
    mov x21, x0
    ldr x22, [sp, #56]
Laet_match_init:
    mov x23, #0
Laet_match:
    cmp x23, x25
    b.hs Laet_match_done
    add x24, x20, x23, lsl #6
    ldr x9, [x24, #16]
    str x9, [sp, #64]
    mov x26, #0
    ldr x28, [x24, #32]
    ldrb w10, [sp, #114]
    cbz w10, Laet_find_first
    mov x0, x28
    mov x1, x9
    add x2, sp, #64
    bl l_normalize_fuzzy
    mov x26, x0
    mov x28, x0
Laet_find_first:
    mov x0, x21
    mov x1, x22
    mov x2, x28
    ldr x3, [sp, #64]
    bl _pm_neon_find_substr
    tbz x0, #63, Laet_found_one
    mov x0, x26
    bl _free
    mov w0, #TS_NOT_FOUND_EDIT
    mov x1, x23
    mov x2, x27
    bl l_set_eres_err
    b Laet_cleanup
Laet_found_one:
    str x0, [sp, #128]
    mov x9, #1
    str x9, [sp, #120]
    ldr x3, [sp, #64]
    cbz x3, Laet_occ_done
    add x9, x0, x3
    str x9, [sp, #72]
Laet_occ_loop:
    ldr x9, [sp, #72]
    ldr x3, [sp, #64]
    add x10, x9, x3
    cmp x10, x22
    b.hi Laet_occ_done
    add x0, x21, x9
    sub x1, x22, x9
    mov x2, x28
    bl _pm_neon_find_substr
    tbnz x0, #63, Laet_occ_done
    ldr x9, [sp, #72]
    ldr x3, [sp, #64]
    add x9, x9, x0
    add x9, x9, x3
    str x9, [sp, #72]
    ldr x10, [sp, #120]
    add x10, x10, #1
    str x10, [sp, #120]
    b Laet_occ_loop
Laet_occ_done:
    mov x0, x26
    bl _free
    ldr x1, [sp, #120]
    cmp x1, #1
    b.ls Laet_save_match
    mov w0, #TS_FOUND_OCC
    mov x2, x27
    bl l_set_eres_err
    b Laet_cleanup
Laet_save_match:
    ldr x9, [sp, #128]
    ldr x10, [sp, #64]
    stp x9, x10, [x24]
    add x23, x23, #1
    b Laet_match
Laet_match_done:
    mov x0, x20
    mov x1, x25
    mov x2, #64
    adrp x3, l_cmp_matched_edit@PAGE
    add x3, x3, l_cmp_matched_edit@PAGEOFF
    bl _qsort
    mov x23, #1
Laet_ov_loop:
    cmp x23, x25
    b.hs Laet_build_out
    sub x9, x23, #1
    add x10, x20, x9, lsl #6
    ldp x11, x12, [x10]
    add x11, x11, x12
    ldr x14, [x10, #64]
    cmp x11, x14
    b.ls Laet_ov_next
    mov w0, #TS_EDITS_OVERLAP
    mov x1, x27
    bl l_set_eres_err
    b Laet_cleanup
Laet_ov_next:
    add x23, x23, #1
    b Laet_ov_loop
Laet_build_out:
    mov x0, sp
    add x1, x22, #256
    bl _pm_buf_init
    mov x23, #0
    mov x24, #0
Laet_apply_loop:
    cmp x23, x25
    b.hs Laet_apply_tail
    add x26, x20, x23, lsl #6
    ldr x10, [x26, #0]
    mov x0, sp
    add x1, x21, x24
    sub x2, x10, x24
    bl _pm_buf_append
    mov x0, sp
    ldr x1, [x26, #40]
    ldr x2, [x26, #24]
    bl _pm_buf_append
    ldp x10, x11, [x26]
    add x24, x10, x11
    add x23, x23, #1
    b Laet_apply_loop
Laet_apply_tail:
    mov x0, sp
    add x1, x21, x24
    sub x2, x22, x24
    bl _pm_buf_append
    ldp x0, x9, [sp, #OFF_BUF_DATA]
    cmp x9, x22
    b.ne Laet_changed
    mov x1, x21
    mov x2, x22
    bl _pm_neon_memeq
    cbz w0, Laet_changed
    mov w0, #TS_NO_CHANGES
    mov x1, x27
    bl l_set_eres_err
    mov x0, sp
    bl _pm_buf_free
    b Laet_cleanup
Laet_changed:
    mov x0, x27
    mov x1, x21
    mov x2, x22
    mov x3, x20
    mov x4, x25
    add x5, x19, #OFF_ERES_DIFF
    add x6, x19, #OFF_ERES_PATCH
    add x7, x19, #OFF_ERES_FIRST
    bl l_gen_edit_diff_patch
    ldrb w9, [sp, #112]
    ldrb w10, [sp, #113]
    orr w11, w9, w10
    cbnz w11, Laet_reencode
    ldp x0, x1, [sp, #OFF_BUF_DATA]
    stp x0, x1, [x19, #OFF_ERES_CONTENT]
    b Laet_cleanup
Laet_reencode:
    add x0, sp, #24
    ldr x1, [sp, #OFF_BUF_LEN]
    add x1, x1, #64
    bl _pm_buf_init
    ldrb w9, [sp, #112]
    cbz w9, Laet_re_loop_init
    add x0, sp, #24
    mov w1, #TS_UTF8_BOM
    bl l_ts_x1
    mov x2, #3
    bl _pm_buf_append
Laet_re_loop_init:
    ldp x26, x28, [sp, #OFF_BUF_DATA]
    ldrb w27, [sp, #113]
    mov x23, #0
Laet_re_loop:
    cmp x23, x28
    b.hs Laet_re_done
    ldrb w24, [x26, x23]
    cbz w27, Laet_re_emit
    cmp w24, #10
    b.ne Laet_re_emit
    add x0, sp, #24
    mov w1, #13
    bl _pm_buf_append_char
Laet_re_emit:
    add x0, sp, #24
    mov w1, w24
    bl _pm_buf_append_char
    add x23, x23, #1
    b Laet_re_loop
Laet_re_done:
    ldp x0, x1, [sp, #(24 + OFF_BUF_DATA)]
    stp x0, x1, [x19, #OFF_ERES_CONTENT]
    mov x0, sp
    bl _pm_buf_free
Laet_cleanup:
    mov x23, #0
Laet_free_m:
    cmp x23, x25
    b.hs Laet_free_rest
    add x24, x20, x23, lsl #6
    ldr x0, [x24, #32]
    bl _free
    ldr x0, [x24, #40]
    bl _free
    add x23, x23, #1
    b Laet_free_m
Laet_free_rest:
    mov x0, x20
    bl _free
    ldr x0, [sp, #104]
    bl _free
    ldr x0, [sp, #96]
    bl _free
Laet_ret:
    b _pm_ep_28

.p2align 2
l_edit_err_code:
    mov x9, x30
    bl _pm_pro_20
    mov x20, x0
    cmp w1, #SYS_ENOENT
    b.ne Leec_chk_acc
    mov w2, #TS_ENOENT
    b Leec_ts
Leec_chk_acc:
    cmp w1, #SYS_EACCES
    b.ne Leec_strerr
    mov w2, #TS_EACCES
Leec_ts:
    bl l_ts_x2
    b Leec_emit
Leec_strerr:
    mov w0, w1
    bl _strerror
    mov x2, x0
Leec_emit:
    mov w0, #TS_COULD_NOT_EDIT
    mov x1, x20
    bl l_errf2
    b _pm_ep_20

.globl _pm_exec_edit
.p2align 2
_pm_exec_edit:
    mov x9, x30
    bl _pm_pro_26
    bl l_tools_init
    sub sp, sp, #576
    mov x19, x8
    mov x20, x1
    mov x21, x2
    mov x22, x3
    mov x23, x4
    mov x24, x0
    mov x0, x23
    bl l_chk_aborted
    cbnz w0, Lee_ret
    cbnz x22, Lee_has_edits
    mov w0, #TS_EDITS_EMPTY
    bl l_ts_err
    b Lee_ret
Lee_has_edits:
    mov x0, x24
    mov x1, x20
    mov x2, sp
    mov x3, #512
    bl l_resolve_path
    mov x0, sp
    mov w1, #(SYS_R_OK | SYS_W_OK)
    bl _access
    cbz w0, Lee_read
    bl ___error
    ldr w1, [x0]
    mov x0, x20
    bl l_edit_err_code
    b Lee_ret
Lee_read:
    str xzr, [sp, #560]
    str wzr, [sp, #568]
    mov x0, sp
    add x1, sp, #560
    add x2, sp, #568
    bl l_read_whole_file
    mov x24, x0
    cbnz x24, Lee_apply
    mov x0, x20
    ldr w1, [sp, #568]
    bl l_edit_err_code
    b Lee_ret
Lee_apply:
    add x8, sp, #512
    mov x0, x24
    ldr x1, [sp, #560]
    mov x2, x21
    mov x3, x22
    mov x4, x20
    bl _pm_apply_edits_text
    mov x0, x24
    bl _free
    ldr x0, [sp, #(512 + OFF_ERES_ERR)]
    cbnz x0, Lee_ap_err
    mov x0, x23
    bl l_chk_aborted
    cbnz w0, Lee_ap_free
    mov x0, sp
    mov w1, #(SYS_O_WRONLY | SYS_O_TRUNC)
    ldr x2, [sp, #(512 + OFF_ERES_CONTENT)]
    ldr x3, [sp, #(512 + OFF_ERES_LEN)]
    add x4, sp, #568
    bl l_write_whole_file
    cbz w0, Lee_ok
    mov x0, x20
    ldr w1, [sp, #568]
    bl l_edit_err_code
    b Lee_ap_free
Lee_ap_err:
    mov x8, x19
    bl _pm_tool_result_err
Lee_ap_free:
    add x0, sp, #512
    bl _pm_edit_apply_result_free
    b Lee_ret
Lee_ok:
    mov w0, #TS_EDIT_OK
    mov x1, x22
    mov x2, x20
    bl l_ok_fmt
    ldr x9, [sp, #(512 + OFF_ERES_DIFF)]
    str x9, [x19, #OFF_TRES_DIFF]
    ldr x9, [sp, #(512 + OFF_ERES_PATCH)]
    str x9, [x19, #OFF_TRES_PATCH]
    ldr w9, [sp, #(512 + OFF_ERES_FIRST)]
    str w9, [x19, #OFF_TRES_FIRST_LINE]
    str xzr, [sp, #(512 + OFF_ERES_DIFF)]
    str xzr, [sp, #(512 + OFF_ERES_PATCH)]
    b Lee_ap_free
Lee_ret:
    b _pm_ep_26

.p2align 2
l_finalize_truncated_list:
    mov x9, x30
    bl _pm_pro_26
    sub sp, sp, #144
    mov x20, x0
    mov w21, w1
    mov x22, x2
    mov x23, x3
    mov w24, w4
    mov x8, sp
    ldp x0, x1, [x20, #OFF_BUF_DATA]
    mov x2, #-1
    mov x3, #PM_DEFAULT_MAX_BYTES_V
    bl _pm_truncate_head
    mov x0, x20
    bl _pm_buf_free
    add x0, sp, #80
    ldr x1, [sp, #OFF_TR_LEN]
    add x1, x1, #160
    bl _pm_buf_init
    add x0, sp, #80
    ldp x1, x2, [sp, #OFF_TR_CONTENT]
    bl _pm_buf_append
    ldrb w9, [sp, #OFF_TR_TRUNCATED]
    orr w10, w21, w9
    orr w10, w10, w24
    cbz w10, Lftl_done
    add x0, sp, #80
    mov w1, #TS_NL_NL_LB
    bl l_ts_bcs
    mov w25, #0
    cbz w21, Lftl_chk_tr
    add x0, sp, #80
    mov w1, #TS_LIM_REACHED
    mov x2, x22
    mov x3, x23
    bl l_buf_fmt
    mov w25, #1
Lftl_chk_tr:
    ldrb w9, [sp, #OFF_TR_TRUNCATED]
    cbz w9, Lftl_chk_lt
    mov x0, #PM_DEFAULT_MAX_BYTES_V
    add x1, sp, #104
    mov x2, #24
    bl _pm_format_size
    mov w2, #TS_DOT_SP
    mov w9, #TS_EMPTY
    cmp w25, #0
    csel w2, w2, w9, ne
    bl l_ts_x2
    add x0, sp, #80
    mov w1, #TS_SZ_LIM
    add x3, sp, #104
    bl l_buf_fmt
    mov w25, #1
Lftl_chk_lt:
    cbz w24, Lftl_close
    mov w2, #TS_DOT_SP
    mov w9, #TS_EMPTY
    cmp w25, #0
    csel w2, w2, w9, ne
    bl l_ts_x2
    add x0, sp, #80
    mov w1, #TS_SOME_TRUNC
    mov x3, #PM_GREP_MAX_LINE_CHARS_V
    bl l_buf_fmt
Lftl_close:
    add x0, sp, #80
    mov w1, #93
    bl _pm_buf_append_char
Lftl_done:
    mov x0, sp
    bl _pm_trunc_free
    add x0, sp, #80
    bl l_ok_from_buf
    b _pm_ep_26

.p2align 2
l_prep_path_stat:
    mov x9, x30
    bl _pm_pro_24
    bl l_tools_init
    mov x20, x3
    mov x21, x4
    mov x22, x0
    mov x23, x1
    mov x0, x2
    bl l_chk_aborted
    cbz w0, Lpps_okab
    mov w0, #0
    b Lpps_ret
Lpps_okab:
    mov x0, x23
    mov w1, #TS_DOT
    bl l_str_or_ts
    mov x1, x0
    mov x0, x22
    mov x2, x20
    mov x3, #512
    bl l_resolve_path
    mov x0, x20
    mov x1, x21
    bl _stat
    cbz w0, Lpps_ok
    mov w0, #TS_PATH_NOT_FOUND
    mov x1, x20
    bl l_errf2
    mov w0, #0
    b Lpps_ret
Lpps_ok:
    mov w0, #1
Lpps_ret:
    b _pm_ep_24

.p2align 2
l_cmp_str_ci:
    mov x9, x30
    bl _pm_pro_20
    ldr x19, [x0]
    ldr x20, [x1]
    mov x0, x19
    mov x1, x20
    bl _strcasecmp
    cbnz w0, Lcsci_ret
    mov x0, x19
    mov x1, x20
    bl _strcmp
Lcsci_ret:
    b _pm_ep_20

.globl _pm_exec_ls
.p2align 2
_pm_exec_ls:
    mov x9, x30
    bl _pm_pro_28
    sub sp, sp, #1456
    mov x19, x8
    mov x21, x2
    mov x2, x3
    mov x3, sp
    add x4, sp, #1280
    bl l_prep_path_stat
    cbz w0, Lls_ret
    ldrh w9, [sp, #(1280 + OFF_STAT_MODE)]
    and w9, w9, #SYS_S_IFMT
    cmp w9, #SYS_S_IFDIR
    b.eq Lls_open
    mov w0, #TS_NOT_A_DIR
    mov x1, sp
    bl l_errf2
    b Lls_ret
Lls_open:
    mov x0, sp
    bl _opendir
    mov x20, x0
    cbnz x20, Lls_got_dir
    mov w0, #TS_CANT_READ_DIR
    mov x1, #0
    mov w2, #0
    bl l_err_errno
    b Lls_ret
Lls_got_dir:
    cbnz x21, Lls_eff_ok
    mov x21, #PM_LS_DEFAULT_LIMIT_V
Lls_eff_ok:
    mov x22, #64
    mov x23, #0
    lsl x0, x22, #3
    bl _malloc
    mov x24, x0
Lls_rd_loop:
    mov x0, x20
    bl _readdir
    mov x25, x0
    cbz x25, Lls_rd_done
    add x26, x25, #OFF_DIRENT_NAME
    ldrb w9, [x26]
    cmp w9, #46
    b.ne Lls_keep
    ldrb w10, [x26, #1]
    cbz w10, Lls_rd_loop
    cmp w10, #46
    b.ne Lls_keep
    ldrb w11, [x26, #2]
    cbz w11, Lls_rd_loop
Lls_keep:
    cmp x23, x22
    b.ne Lls_grow_ok
    lsl x22, x22, #1
    mov x0, x24
    lsl x1, x22, #3
    bl _realloc
    mov x24, x0
Lls_grow_ok:
    add x0, sp, #512
    mov x1, #768
    mov w2, #TS_PCT_S_SL_S
    mov x3, sp
    mov x4, x26
    bl l_ts_snpr3
    mov x0, x25
    add x1, sp, #512
    mov w2, #0
    bl l_is_dir_entry
    mov w2, #TS_SLASH
    mov w9, #TS_EMPTY
    cmp w0, #1
    csel w2, w2, w9, eq
    bl l_ts_x2
    mov w0, #TS_PCT_SS
    mov x1, x26
    bl l_fmtdup3
    str x0, [x24, x23, lsl #3]
    add x23, x23, #1
    b Lls_rd_loop
Lls_rd_done:
    mov x0, x20
    bl _closedir
    mov x0, x24
    mov x1, x23
    mov x2, #8
    adrp x3, l_cmp_str_ci@PAGE
    add x3, x3, l_cmp_str_ci@PAGEOFF
    bl _qsort
    add x0, sp, #1424
    mov x1, #1024
    bl _pm_buf_init
    mov x25, #0
Lls_emit:
    cmp x25, x23
    b.hs Lls_emit_done
    ldr x26, [x24, x25, lsl #3]
    cmp x25, x21
    b.hs Lls_free_nm
    cbz x25, Lls_no_nl
    add x0, sp, #1424
    mov w1, #10
    bl _pm_buf_append_char
Lls_no_nl:
    add x0, sp, #1424
    mov x1, x26
    bl _pm_buf_append_cstr
Lls_free_nm:
    mov x0, x26
    bl _free
    add x25, x25, #1
    b Lls_emit
Lls_emit_done:
    mov x0, x24
    bl _free
    cbnz x23, Lls_fin
    add x0, sp, #1424
    bl _pm_buf_free
    mov x8, x19
    mov w0, #TS_EMPTY_DIR
    bl l_ts_x0
    mov x1, #17
    bl _pm_tool_result_ok
    b Lls_ret
Lls_fin:
    add x0, sp, #1424
    cmp x23, x21
    cset w1, hi
    mov x2, x21
    adrp x3, Ltools_bss@PAGE
    add x3, x3, Ltools_bss@PAGEOFF
    add x3, x3, #TS_ENTRIES
    mov w4, #0
    bl l_finalize_truncated_list
Lls_ret:
    b _pm_ep_28

.p2align 2
l_glob_match:
    mov x9, x30
    bl _pm_pro_26
    sub sp, sp, #768
    mov x19, x0
    mov x20, x1
    mov w21, w2
    mov w22, #SYS_FNM_CASEFOLD
    cmp w21, #0
    csel w22, w22, wzr, ne
    ldrb w9, [x19, #0]
    cmp w9, #42
    b.ne Lgm_chk_mid
    ldrb w9, [x19, #1]
    cmp w9, #42
    b.ne Lgm_chk_mid
    ldrb w9, [x19, #2]
    cmp w9, #47
    b.ne Lgm_chk_mid
    mov x23, x20
Lgm_lead_loop:
    cbz x23, Lgm_ret0
    add x0, x19, #3
    mov x1, x23
    mov w2, w21
    bl l_glob_match
    cbnz w0, Lgm_ret1
    mov x0, x23
    mov w1, #47
    bl _strchr
    cbz x0, Lgm_ret0
    add x23, x0, #1
    b Lgm_lead_loop
Lgm_chk_mid:
    mov x0, x19
    mov w1, #TS_MID_GLOB
    bl l_ts_x1
    bl _strstr
    mov x23, x0
    cbz x23, Lgm_fnm
    sub x24, x23, x19
    cmp x24, #256
    b.hs Lgm_fnm
    mov x0, sp
    mov x1, x19
    mov x2, x24
    bl _memcpy
    strb wzr, [sp, x24]
    mov x0, x20
    mov w1, #47
    bl _strchr
    mov x25, x0
Lgm_mid_loop:
    cbz x25, Lgm_fnm
    sub x26, x25, x20
    cmp x26, #512
    b.hs Lgm_mid_next
    add x0, sp, #256
    mov x1, x20
    mov x2, x26
    bl _memcpy
    add x9, sp, #256
    strb wzr, [x9, x26]
    mov x0, sp
    add x1, sp, #256
    mov w2, w22
    bl _fnmatch
    cbnz w0, Lgm_mid_next
    add x0, x23, #1
    add x1, x25, #1
    mov w2, w21
    bl l_glob_match
    cbnz w0, Lgm_ret1
Lgm_mid_next:
    add x0, x25, #1
    mov w1, #47
    bl _strchr
    mov x25, x0
    b Lgm_mid_loop
Lgm_fnm:
    mov x0, x19
    mov x1, x20
    mov w2, w22
    bl _fnmatch
    cmp w0, #0
    cset w0, eq
    b Lgm_ret
Lgm_ret1:
    mov w0, #1
    b Lgm_ret
Lgm_ret0:
    mov w0, #0
Lgm_ret:
    b _pm_ep_26

.p2align 2
l_walk_tree:
    cbz x2, Lwt_chk_stop0
    ldarb w9, [x2]
    cbnz w9, Lwt_early
Lwt_chk_stop0:
    ldrb w9, [x3]
    cbz w9, Lwt_enter
Lwt_early:
    ret
Lwt_enter:
    mov x9, x30
    bl _pm_pro_28
    sub sp, sp, #1424
    mov x19, x0
    mov x20, x1
    mov x21, x2
    mov x22, x3
    mov x23, x4
    mov x24, x5
    mov x0, sp
    mov x1, #768
    mov x3, x19
    ldrb w4, [x20]
    mov x5, x20
    bl l_join_opt_slash
    mov x0, sp
    bl _opendir
    mov x25, x0
    cbz x25, Lwt_ret
Lwt_loop:
    mov x0, x25
    bl _readdir
    mov x26, x0
    cbz x26, Lwt_close
    cbz x21, Lwt_chk_stop1
    ldarb w9, [x21]
    cbnz w9, Lwt_close
Lwt_chk_stop1:
    ldrb w9, [x22]
    cbnz w9, Lwt_close
    add x27, x26, #OFF_DIRENT_NAME
    mov x0, x27
    mov w1, #TS_DOT
    bl l_ts_cmp
    cbz w0, Lwt_loop
    mov x0, x27
    mov w1, #TS_DOTDOT
    bl l_ts_cmp
    cbz w0, Lwt_loop
    mov x0, x27
    mov w1, #TS_DOTGIT
    bl l_ts_cmp
    cbz w0, Lwt_loop
    mov x0, x27
    mov w1, #TS_NODE_MODS
    bl l_ts_cmp
    cbz w0, Lwt_loop
    add x0, sp, #768
    mov x1, #512
    mov x3, x20
    ldrb w4, [x20]
    mov x5, x27
    bl l_join_opt_slash
    mov x0, sp
    mov x1, #768
    mov w2, #TS_PCT_S_SL_S
    mov x3, x19
    add x4, sp, #768
    bl l_ts_snpr3
    mov x0, x26
    mov x1, sp
    mov w2, #1
    bl l_is_dir_entry
    tbnz w0, #31, Lwt_loop
    mov w28, w0
    mov x0, sp
    add x1, sp, #768
    mov x2, x27
    mov w3, w28
    mov x4, x24
    blr x23
    cbz w28, Lwt_loop
    mov x0, x19
    add x1, sp, #768
    mov x2, x21
    mov x3, x22
    mov x4, x23
    mov x5, x24
    bl l_walk_tree
    b Lwt_loop
Lwt_close:
    mov x0, x25
    bl _closedir
Lwt_ret:
    b _pm_ep_28

.p2align 2
l_on_find_entry:
    mov x9, x30
    bl _pm_pro_22
    mov x19, x1
    mov w20, w3
    mov x21, x4
    ldrb w9, [x21, #8]
    cmp w9, #0
    csel x1, x19, x2, ne
    ldr x0, [x21, #0]
    ldrb w2, [x21, #9]
    bl l_glob_match
    cbz w0, Lofe_ret
    ldr x9, [x21, #24]
    ldr x10, [x21, #16]
    cmp x9, x10
    b.lo Lofe_add
    mov w11, #1
    strb w11, [x21, #10]
    b Lofe_ret
Lofe_add:
    add x11, x9, #1
    str x11, [x21, #24]
    cbz x9, Lofe_app
    add x0, x21, #32
    mov w1, #10
    bl _pm_buf_append_char
Lofe_app:
    add x0, x21, #32
    mov x1, x19
    bl _pm_buf_append_cstr
    cbz w20, Lofe_ret
    add x0, x21, #32
    mov w1, #47
    bl _pm_buf_append_char
Lofe_ret:
    b _pm_ep_22

.globl _pm_exec_find
.p2align 2
_pm_exec_find:
    mov x9, x30
    bl _pm_pro_24
    sub sp, sp, #720
    mov x19, x8
    mov x20, x1
    mov x21, x3
    mov x22, x4
    mov x1, x2
    mov x2, x22
    mov x3, sp
    add x4, sp, #512
    bl l_prep_path_stat
    cbz w0, Lef_ret
    cbnz x20, Lef_strip
    mov w0, #TS_STAR
    bl l_ts_x0
    mov x20, x0
Lef_strip:
    ldrb w9, [x20, #0]
    cmp w9, #46
    b.ne Lef_chk_case
    ldrb w9, [x20, #1]
    cmp w9, #47
    b.ne Lef_chk_case
    add x20, x20, #2
    b Lef_strip
Lef_chk_case:
    mov w23, #1
    mov x9, x20
Lef_case_loop:
    ldrb w10, [x9], #1
    cbz w10, Lef_ctx_init
    sub w11, w10, #65
    cmp w11, #25
    b.hi Lef_case_loop
    mov w23, #0
Lef_ctx_init:
    add x0, sp, #656
    mov x1, #56
    bl _pm_zero
    str x20, [sp, #656]
    mov x0, x20
    mov w1, #47
    bl _strchr
    cmp x0, #0
    cset w9, ne
    strb w9, [sp, #664]
    strb w23, [sp, #665]
    cbnz x21, Lef_lim_ok
    mov x21, #PM_FIND_DEFAULT_LIMIT_V
Lef_lim_ok:
    str x21, [sp, #672]
    add x0, sp, #688
    mov x1, #2048
    bl _pm_buf_init
    mov x0, sp
    mov w1, #TS_EMPTY
    bl l_ts_x1
    mov x2, x22
    add x3, sp, #666
    adrp x4, l_on_find_entry@PAGE
    add x4, x4, l_on_find_entry@PAGEOFF
    add x5, sp, #656
    bl l_walk_tree
    mov x0, x22
    bl l_chk_aborted
    cbz w0, Lef_not_ab
    add x0, sp, #688
    bl _pm_buf_free
    b Lef_ret
Lef_not_ab:
    ldr x9, [sp, #680]
    cbnz x9, Lef_fin
    add x0, sp, #688
    bl _pm_buf_free
    mov x8, x19
    mov w0, #TS_NO_FILES
    bl l_ts_x0
    mov x1, #31
    bl _pm_tool_result_ok
    b Lef_ret
Lef_fin:
    add x0, sp, #688
    ldrb w1, [sp, #666]
    ldr x2, [sp, #672]
    adrp x3, Ltools_bss@PAGE
    add x3, x3, Ltools_bss@PAGEOFF
    add x3, x3, #TS_RESULTS
    mov w4, #0
    bl l_finalize_truncated_list
Lef_ret:
    b _pm_ep_24

.p2align 2
l_line_matches_grep:
    mov x9, x30
    bl _pm_pro_24
    mov x19, x0
    mov x20, x1
    mov x21, x2
    ldrb w9, [x19, #49]
    cbz w9, Llmg_slow
    ldrb w10, [x19, #48]
    cbnz w10, Llmg_slow
    mov x0, x20
    mov x1, x21
    ldr x2, [x19, #0]
    ldr x3, [x19, #16]
    bl _pm_neon_find_substr
    cmp x0, #0
    cset w0, ge
    b Llmg_ret
Llmg_slow:
    add x0, x21, #1
    bl _malloc
    mov x22, x0
    ldrb w9, [x19, #49]
    cbz w9, Llmg_regex
    mov x0, x22
    mov x1, x20
    mov x2, x21
    bl _pm_neon_to_lower
    mov x0, x22
    mov x1, x21
    ldr x2, [x19, #88]
    ldr x3, [x19, #16]
    bl _pm_neon_find_substr
    cmp x0, #0
    cset w23, ge
    b Llmg_free
Llmg_regex:
    mov x0, x22
    mov x1, x20
    mov x2, x21
    bl _memcpy
    strb wzr, [x22, x21]
    add x0, x19, #56
    mov x1, x22
    mov x2, #0
    mov x3, #0
    mov w4, #0
    bl _regexec
    cmp w0, #0
    cset w23, eq
Llmg_free:
    mov x0, x22
    bl _free
    mov w0, w23
Llmg_ret:
    b _pm_ep_24

.p2align 2
l_grep_file:
    mov x9, x30
    bl _pm_pro_28
    sub sp, sp, #64
    mov x19, x0
    mov x20, x2
    ldr x9, [x19, #120]
    cbz x9, Lgf_chk_lh
    ldarb w10, [x9]
    cbnz w10, Lgf_ret
Lgf_chk_lh:
    ldrb w9, [x19, #51]
    cbnz w9, Lgf_ret
    str xzr, [sp, #0]
    mov x0, x1
    mov x1, sp
    mov x2, #0
    bl l_read_whole_file
    mov x21, x0
    cbz x21, Lgf_ret
    ldr x22, [sp, #0]
    cbz x22, Lgf_free_data
    mov x1, #4096
    cmp x22, x1
    csel x1, x22, x1, lo
    mov x0, x21
    mov w2, #0
    bl _pm_neon_memchr
    cbnz x0, Lgf_free_data
    ldrb w9, [x19, #49]
    cbz w9, Lgf_split
    ldrb w9, [x19, #48]
    cbnz w9, Lgf_split
    ldrb w9, [x19, #53]
    cbz w9, Lgf_neon_pre
    movz x9, #0x40, lsl #16
    cmp x22, x9
    b.lo Lgf_neon_pre
    bl _pm_metal_is_available
    cbz w0, Lgf_neon_pre
    str xzr, [sp, #24]
    mov x0, x21
    mov x1, x22
    ldr x2, [x19, #0]
    ldr x3, [x19, #16]
    mov w4, #0
    add x5, sp, #16
    mov x6, #1
    add x7, sp, #24
    bl _pm_metal_grep_scan
    cbnz w0, Lgf_split
    ldr x9, [sp, #24]
    cbz x9, Lgf_free_data
    b Lgf_split
Lgf_neon_pre:
    mov x0, x21
    mov x1, x22
    ldr x2, [x19, #0]
    ldr x3, [x19, #16]
    bl _pm_neon_find_substr
    tbnz x0, #63, Lgf_free_data
Lgf_split:
    str xzr, [sp, #8]
    mov x0, x21
    mov x1, x22
    add x2, sp, #8
    bl l_split_lines
    mov x23, x0
    ldr x24, [sp, #8]
    mov x0, x24
    mov x1, #1
    bl _calloc
    mov x25, x0
    mov x26, #0
Lgf_scan_loop:
    cmp x26, x24
    b.hs Lgf_emit_init
    add x9, x23, x26, lsl #4
    ldp x1, x2, [x9]
    cbz x2, Lgf_scan_call
    sub x10, x2, #1
    ldrb w11, [x1, x10]
    cmp w11, #13
    csel x2, x10, x2, eq
Lgf_scan_call:
    mov x0, x19
    bl l_line_matches_grep
    cbz w0, Lgf_scan_next
    mov w9, #1
    strb w9, [x25, x26]
Lgf_scan_next:
    add x26, x26, #1
    b Lgf_scan_loop
Lgf_emit_init:
    mov x26, #0
Lgf_emit_outer:
    cmp x26, x24
    b.hs Lgf_free_all
    ldrb w9, [x25, x26]
    tbz w9, #0, Lgf_emit_onext
    ldr x9, [x19, #40]
    ldr x10, [x19, #32]
    cmp x9, x10
    b.lo Lgf_count_hit
    mov w11, #1
    strb w11, [x19, #51]
    b Lgf_free_all
Lgf_count_hit:
    add x9, x9, #1
    str x9, [x19, #40]
    ldr x9, [x19, #24]
    cmp x26, x9
    sub x10, x26, x9
    csel x10, x10, xzr, hi
    add x11, x26, x9
    sub x12, x24, #1
    cmp x11, x24
    csel x11, x11, x12, lo
    stp x11, x10, [sp, #32]
Lgf_ctx_loop:
    ldp x11, x10, [sp, #32]
    cmp x10, x11
    b.hi Lgf_emit_onext
    ldrb w9, [x25, x10]
    tbnz w9, #1, Lgf_ctx_next
    orr w12, w9, #2
    strb w12, [x25, x10]
    mov w28, #58
    mov w12, #45
    tst w9, #1
    csel w28, w28, w12, ne
    add x9, x23, x10, lsl #4
    ldp x13, x14, [x9]
    cbz x14, Lgf_ll_ok
    sub x15, x14, #1
    ldrb w16, [x13, x15]
    cmp w16, #13
    csel x14, x15, x14, eq
Lgf_ll_ok:
    stp x13, x14, [sp, #48]
    ldr x9, [x19, #(96 + OFF_BUF_LEN)]
    mov w2, #TS_NL
    mov w12, #TS_EMPTY
    cmp x9, #0
    csel w2, w2, w12, ne
    bl l_ts_x2
    add x0, x19, #96
    mov w1, #TS_GREP_PFX
    mov x3, x20
    uxtb w4, w28
    add x5, x10, #1
    uxtb w6, w28
    bl l_buf_fmt
    ldp x0, x1, [sp, #48]
    cmp x1, #PM_GREP_MAX_LINE_CHARS_V
    b.hi Lgf_trunc_line
    mov x2, x1
    mov x1, x0
    add x0, x19, #96
    bl _pm_buf_append
    b Lgf_ctx_next
Lgf_trunc_line:
    mov x2, #PM_GREP_MAX_LINE_CHARS_V
    add x3, x19, #52
    bl _pm_truncate_line
    mov x27, x0
    add x0, x19, #96
    mov x1, x27
    bl _pm_buf_append_cstr
    mov x0, x27
    bl _free
Lgf_ctx_next:
    ldr x10, [sp, #40]
    add x10, x10, #1
    str x10, [sp, #40]
    b Lgf_ctx_loop
Lgf_emit_onext:
    add x26, x26, #1
    b Lgf_emit_outer
Lgf_free_all:
    mov x0, x25
    bl _free
    mov x0, x23
    bl _free
Lgf_free_data:
    mov x0, x21
    bl _free
Lgf_ret:
    b _pm_ep_28

.p2align 2
l_on_grep_entry:
    cbnz w3, Loge_early
    mov x9, x30
    bl _pm_pro_24
    mov x19, x0
    mov x20, x1
    mov x21, x2
    mov x22, x4
    ldr x23, [x22, #8]
    cbz x23, Loge_run
    ldrb w9, [x23]
    cbz w9, Loge_run
    mov x0, x23
    mov w1, #47
    bl _strchr
    cmp x0, #0
    csel x1, x20, x21, ne
    mov x0, x23
    mov w2, #0
    bl l_glob_match
    cbz w0, Loge_done
Loge_run:
    mov x0, x22
    mov x1, x19
    mov x2, x20
    bl l_grep_file
Loge_done:
    b _pm_ep_24
Loge_early:
    ret

.globl _pm_exec_grep
.p2align 2
_pm_exec_grep:
    mov x9, x30
    bl _pm_pro_28
    sub sp, sp, #784
    mov x19, x8
    mov x20, x1
    mov x21, x3
    uxtb w22, w4
    uxtb w23, w5
    mov x24, x6
    mov x25, x7
    ldrb w26, [x29, #16]
    ldr x27, [x29, #24]
    mov x1, x2
    mov x2, x27
    mov x3, sp
    add x4, sp, #512
    bl l_prep_path_stat
    cbz w0, Leg_ret
    add x28, sp, #656
    mov x0, x28
    mov x1, #128
    bl _pm_zero
    cbnz x20, Leg_pat_ok
    mov w0, #TS_EMPTY
    bl l_ts_x0
    mov x20, x0
Leg_pat_ok:
    str x20, [x28, #0]
    mov x0, x20
    bl _strlen
    str x0, [x28, #16]
    str x21, [x28, #8]
    strb w22, [x28, #48]
    mov x0, x20
    mov w1, #TS_REGEX_META
    bl l_ts_x1
    bl _strpbrk
    cmp w23, #0
    cset w10, ne
    cmp x0, #0
    cset w11, eq
    orr w10, w10, w11
    strb w10, [x28, #49]
    str x24, [x28, #24]
    cbnz x25, Leg_lim_ok
    mov x25, #PM_GREP_DEFAULT_LIMIT_V
Leg_lim_ok:
    str x25, [x28, #32]
    strb w26, [x28, #53]
    str x27, [x28, #120]
    add x0, x28, #96
    mov x1, #4096
    bl _pm_buf_init
    ldrb w9, [x28, #49]
    cbz w9, Leg_comp_re
    cbz w22, Leg_run
    ldr x21, [x28, #16]
    add x0, x21, #1
    bl _malloc
    str x0, [x28, #88]
    mov x1, x20
    mov x2, x21
    bl _pm_neon_to_lower
    ldr x0, [x28, #88]
    strb wzr, [x0, x21]
    b Leg_run
Leg_comp_re:
    mov w2, #(SYS_REG_EXTENDED | SYS_REG_NOSUB)
    cbz w22, Leg_do_re
    orr w2, w2, #SYS_REG_ICASE
Leg_do_re:
    add x0, x28, #56
    mov x1, x20
    bl _regcomp
    cbz w0, Leg_re_ok
    add x0, x28, #96
    bl _pm_buf_free
    mov w0, #TS_INV_REGEX
    bl l_ts_err
    b Leg_ret
Leg_re_ok:
    mov w9, #1
    strb w9, [x28, #50]
Leg_run:
    ldrh w9, [sp, #(512 + OFF_STAT_MODE)]
    and w9, w9, #SYS_S_IFMT
    cmp w9, #SYS_S_IFDIR
    b.ne Leg_single
    mov x0, sp
    mov w1, #TS_EMPTY
    bl l_ts_x1
    mov x2, x27
    add x3, x28, #51
    adrp x4, l_on_grep_entry@PAGE
    add x4, x4, l_on_grep_entry@PAGEOFF
    mov x5, x28
    bl l_walk_tree
    b Leg_after_run
Leg_single:
    mov x0, sp
    mov w1, #47
    bl _strrchr
    add x2, x0, #1
    mov x9, sp
    cmp x0, #0
    csel x2, x2, x9, ne
    mov x0, x28
    mov x1, sp
    bl l_grep_file
Leg_after_run:
    ldrb w9, [x28, #50]
    cbz w9, Leg_free_pl
    add x0, x28, #56
    bl _regfree
Leg_free_pl:
    ldr x0, [x28, #88]
    bl _free
    mov x0, x27
    bl l_chk_aborted
    cbz w0, Leg_not_ab
    add x0, x28, #96
    bl _pm_buf_free
    b Leg_ret
Leg_not_ab:
    ldr x9, [x28, #40]
    cbnz x9, Leg_fin
    add x0, x28, #96
    bl _pm_buf_free
    mov x8, x19
    mov w0, #TS_NO_MATCHES
    bl l_ts_x0
    mov x1, #16
    bl _pm_tool_result_ok
    b Leg_ret
Leg_fin:
    add x0, x28, #96
    ldrb w1, [x28, #51]
    ldr x2, [x28, #32]
    adrp x3, Ltools_bss@PAGE
    add x3, x3, Ltools_bss@PAGEOFF
    add x3, x3, #TS_MATCHES
    ldrb w4, [x28, #52]
    bl l_finalize_truncated_list
Leg_ret:
    b _pm_ep_28

.globl _pm_exec_bash
.p2align 2
_pm_exec_bash:
    mov x9, x30
    bl _pm_pro_28
    bl l_tools_init
    sub sp, sp, #2432
    mov x19, x8
    mov x21, x1
    mov x22, x2
    mov x23, x3
    fmov x26, d0
    cbz x23, Leb_not_ab0
    ldarb w9, [x23]
    cbz w9, Leb_not_ab0
    mov w0, #TS_CMD_ABORTED
    bl l_ts_err
    b Leb_ret
Leb_not_ab0:
    mov w1, #TS_DOT
    bl l_str_or_ts
    mov x20, x0
    add x1, sp, #2048
    bl _stat
    cbnz w0, Leb_bad_cwd
    ldrh w9, [sp, #(2048 + OFF_STAT_MODE)]
    and w9, w9, #SYS_S_IFMT
    cmp w9, #SYS_S_IFDIR
    b.eq Leb_chk_shell
Leb_bad_cwd:
    mov w0, #TS_BAD_CWD
    mov x1, x20
    bl l_errf2
    b Leb_ret
Leb_chk_shell:
    mov x0, #0
    cbz x22, Leb_def_shell
    ldr x0, [x22, #OFF_BOPTS_SHELL]
Leb_def_shell:
    mov w1, #TS_BIN_BASH
    bl l_str_or_ts
    mov x24, x0
    mov w1, #SYS_X_OK
    bl _access
    cbz w0, Leb_prep_cmd
    mov w0, #TS_NO_SHELL
    mov x1, x24
    bl l_errf2
    b Leb_ret
Leb_prep_cmd:
    mov x25, x21
    str xzr, [sp, #2272]
    str xzr, [sp, #2280]
    str xzr, [sp, #2288]
    cbz x22, Leb_pipe
    ldr x9, [x22, #OFF_BOPTS_PREFIX]
    cbz x9, Leb_pipe
    ldrb w10, [x9]
    cbz w10, Leb_pipe
    add x0, sp, #2272
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #2272
    ldr x1, [x22, #OFF_BOPTS_PREFIX]
    bl _pm_buf_append_cstr
    add x0, sp, #2272
    mov w1, #10
    bl _pm_buf_append_char
    add x0, sp, #2272
    mov x1, x21
    bl _pm_buf_append_cstr
    ldr x25, [sp, #(2272 + OFF_BUF_DATA)]
Leb_pipe:
    add x0, sp, #2392
    bl _pipe
    cbz w0, Leb_spawn
    add x0, sp, #2272
    bl _pm_buf_free
Leb_exec_fail:
    mov w0, #TS_EXEC_FAIL
    bl l_ts_err
    b Leb_ret
Leb_spawn:
    ldr w0, [sp, #2392]
    mov w1, #SYS_F_SETFD
    mov w2, #SYS_FD_CLOEXEC
    bl l_fcntl3
    ldr w0, [sp, #2396]
    mov w1, #SYS_F_SETFD
    mov w2, #SYS_FD_CLOEXEC
    bl l_fcntl3
    add x0, sp, #2376
    bl _posix_spawn_file_actions_init
    add x0, sp, #2376
    mov x1, x20
    bl _posix_spawn_file_actions_addchdir_np
    add x0, sp, #2376
    mov w1, #0
    mov w2, #TS_DEV_NULL
    bl l_ts_x2
    mov w3, #SYS_O_RDONLY
    mov w4, #0
    bl _posix_spawn_file_actions_addopen
    add x0, sp, #2376
    ldr w1, [sp, #2396]
    mov w2, #1
    bl _posix_spawn_file_actions_adddup2
    add x0, sp, #2376
    ldr w1, [sp, #2396]
    mov w2, #2
    bl _posix_spawn_file_actions_adddup2
    add x0, sp, #2384
    bl _posix_spawnattr_init
    add x0, sp, #2384
    mov w1, #SYS_POSIX_SPAWN_SETPGROUP
    bl _posix_spawnattr_setflags
    mov w0, #TS_DASH_C
    bl l_ts_x0
    str x24, [sp, #2344]
    str x0, [sp, #2352]
    str x25, [sp, #2360]
    str xzr, [sp, #2368]
    str wzr, [sp, #2408]
    adrp x5, _environ@GOTPAGE
    ldr x5, [x5, _environ@GOTPAGEOFF]
    ldr x5, [x5]
    add x0, sp, #2408
    mov x1, x24
    add x2, sp, #2376
    add x3, sp, #2384
    add x4, sp, #2344
    bl _posix_spawn
    mov w28, w0
    add x0, sp, #2376
    bl _posix_spawn_file_actions_destroy
    add x0, sp, #2384
    bl _posix_spawnattr_destroy
    ldr w0, [sp, #2396]
    bl _close
    add x0, sp, #2272
    bl _pm_buf_free
    cbz w28, Leb_spawn_ok
    ldr w0, [sp, #2392]
    bl _close
    b Leb_exec_fail
Leb_spawn_ok:
    ldr w27, [sp, #2392]
    mov w0, w27
    mov w1, #SYS_F_SETFL
    mov w2, #SYS_O_NONBLOCK
    bl l_fcntl3
    add x0, sp, #2296
    mov x1, #4096
    bl _pm_buf_init
    bl _pm_cntvct
    mov x25, x0
    strh wzr, [sp, #2416]
Leb_poll_loop:
    cbz x23, Leb_chk_to
    ldarb w9, [x23]
    cbz w9, Leb_chk_to
    mov w9, #1
    strb w9, [sp, #2417]
    b Leb_poll_done
Leb_chk_to:
    fmov d0, x26
    fcmp d0, #0.0
    b.le Leb_do_poll
    bl _pm_cntvct
    sub x0, x0, x25
    bl _pm_ticks_to_ms
    mov w9, #1000
    ucvtf d1, w9
    fdiv d0, d0, d1
    fmov d1, x26
    fcmp d0, d1
    b.lt Leb_do_poll
    mov w9, #1
    strb w9, [sp, #2416]
    b Leb_poll_done
Leb_do_poll:
    str w27, [sp, #2400]
    mov w9, #(SYS_POLLIN | SYS_POLLHUP)
    strh w9, [sp, #2404]
    strh wzr, [sp, #2406]
    add x0, sp, #2400
    mov w1, #1
    mov w2, #20
    bl _poll
    cmp w0, #0
    b.le Leb_poll_loop
    mov w0, w27
    mov x1, sp
    mov x2, #2048
    bl _read
    cmp x0, #0
    b.le Leb_read_le0
    mov x2, x0
    add x0, sp, #2296
    mov x1, sp
    bl _pm_buf_append
    b Leb_poll_loop
Leb_read_le0:
    cbz x0, Leb_poll_done
    bl ___error
    ldr w9, [x0]
    cmp w9, #SYS_EAGAIN
    b.eq Leb_poll_loop
    cmp w9, #SYS_EINTR
    b.eq Leb_poll_loop
Leb_poll_done:
    ldrh w9, [sp, #2416]
    cbz w9, Leb_wait
    ldr w24, [sp, #2408]
    neg w0, w24
    mov w1, #SYS_SIGTERM
    bl _kill
    mov x0, #0
    mov w1, #0
    mov w2, #20
    bl _poll
    neg w0, w24
    mov w1, #SYS_SIGKILL
    bl _kill
Leb_wait:
    mov w0, w27
    bl _close
    str wzr, [sp, #2412]
    ldr w0, [sp, #2408]
    add x1, sp, #2412
    mov w2, #0
    bl _waitpid
    ldr w9, [sp, #2412]
    and w10, w9, #0x7f
    cbnz w10, Leb_chk_sig
    ubfx w27, w9, #8, #8
    b Leb_trunc
Leb_chk_sig:
    cmp w10, #0x7f
    add w11, w10, #128
    csel w27, wzr, w11, eq
Leb_trunc:
    add x8, sp, #2192
    ldr x0, [sp, #(2296 + OFF_BUF_DATA)]
    ldr x1, [sp, #(2296 + OFF_BUF_LEN)]
    mov x2, #PM_DEFAULT_MAX_LINES_V
    mov x3, #PM_DEFAULT_MAX_BYTES_V
    bl _pm_truncate_tail
    add x0, sp, #2296
    bl _pm_buf_free
    add x0, sp, #2320
    ldr x1, [sp, #(2192 + OFF_TR_LEN)]
    add x1, x1, #96
    bl _pm_buf_init
    ldrh w9, [sp, #2416]
    orr w28, w9, w27
    ldr x2, [sp, #(2192 + OFF_TR_LEN)]
    cbz x2, Leb_empty_out
    add x0, sp, #2320
    ldr x1, [sp, #(2192 + OFF_TR_CONTENT)]
    bl _pm_buf_append
    b Leb_free_tr
Leb_empty_out:
    cbnz w28, Leb_free_tr
    add x0, sp, #2320
    mov w1, #TS_NO_OUTPUT
    bl l_ts_bcs
Leb_free_tr:
    add x0, sp, #2192
    bl _pm_trunc_free
    ldrb w9, [sp, #2416]
    cbz w9, Leb_chk_ab_msg
    add x0, sp, #2320
    mov w1, #TS_CMD_TIMEOUT
    mov x2, x26
    bl l_buf_fmt
    b Leb_finish
Leb_chk_ab_msg:
    ldrb w9, [sp, #2417]
    cbz w9, Leb_chk_code_msg
    add x0, sp, #2320
    mov w1, #TS_CMD_AB_NL
    bl l_ts_bcs
    b Leb_finish
Leb_chk_code_msg:
    cbz w27, Leb_finish
    add x0, sp, #2320
    mov w1, #TS_CMD_EXIT
    sxtw x2, w27
    bl l_buf_fmt
Leb_finish:
    cbz w28, Leb_res_ok
    mov x8, x19
    ldr x0, [sp, #(2320 + OFF_BUF_DATA)]
    bl _pm_tool_result_err
    add x0, sp, #2320
    bl _pm_buf_free
    b Leb_ret
Leb_res_ok:
    add x0, sp, #2320
    bl l_ok_from_buf
Leb_ret:
    b _pm_ep_28

.p2align 2
l_jstr_p:
    mov x9, x30
    bl _pm_pro_24
    sub sp, sp, #16
    mov x0, x20
    adrp x17, Ltools_bss@PAGE
    add x17, x17, Ltools_bss@PAGEOFF
    add x1, x17, w1, uxtw
    add x9, x17, w2, uxtw
    cmp w2, #0
    csel x21, x9, xzr, ne
    mov x22, x3
    stp xzr, xzr, [sp]
    mov x2, sp
    bl _pm_json_get_str
    cbz w0, Ljp_def
    ldp x1, x9, [sp]
    mov x10, #511
    cmp x9, x10
    csel x23, x9, x10, lo
    mov x0, x22
    mov x2, x23
    bl _memcpy
    strb wzr, [x22, x23]
    mov w0, #1
    b Ljp_ret
Ljp_def:
    cbz x21, Ljp_false
    mov x0, x22
    mov x1, #512
    mov w2, #TS_PCT_S
    mov x3, x21
    bl l_ts_snpr3
    mov w0, #1
    b Ljp_ret
Ljp_false:
    mov w0, #0
Ljp_ret:
    b _pm_ep_24

.p2align 2
l_get_jlim:
    stp x29, x30, [sp, #-32]!
    mov x29, sp
    ucvtf d0, x1
    str d0, [sp, #16]
    mov w1, #TS_LIMIT
    add x2, sp, #16
    bl l_tjgn
    ldr d0, [sp, #16]
    fcmp d0, #0.0
    b.le Lgj_one
    fcvtzu x0, d0
    b Lgj_ret
Lgj_one:
    mov x0, #1
Lgj_ret:
    ldp x29, x30, [sp], #32
    ret

.p2align 2
l_tool_read_exec:
    mov x9, x30
    bl _pm_pro_24
    sub sp, sp, #528
    mov x19, x8
    mov x20, x1
    mov x21, x2
    mov x22, x3
    mov w1, #TS_PATH
    mov w2, #0
    mov x3, sp
    bl l_jstr_p
    cbnz w0, Ltre_has_p
    mov w0, #TS_MISSING_PATH
    bl l_ts_err
    b Ltre_ret
Ltre_has_p:
    str xzr, [sp, #512]
    str xzr, [sp, #520]
    mov x0, x20
    mov w1, #TS_OFFSET
    add x2, sp, #512
    bl l_tjgn
    mov w23, w0
    mov x0, x20
    mov w1, #TS_LIMIT
    add x2, sp, #520
    bl l_tjgn
    mov w5, w0
    ldr d0, [sp, #512]
    ldr d1, [sp, #520]
    fcvtzs x2, d0
    fcvtzs x3, d1
    mov x8, x19
    mov x0, x21
    mov x1, sp
    mov w4, w23
    mov x6, x22
    bl _pm_exec_read
Ltre_ret:
    b _pm_ep_24

.p2align 2
l_tool_write_exec:
    mov x9, x30
    bl _pm_pro_22
    sub sp, sp, #528
    mov x19, x8
    mov x20, x1
    mov x21, x2
    mov x22, x3
    str xzr, [sp, #512]
    str xzr, [sp, #520]
    mov w1, #TS_PATH
    mov w2, #0
    mov x3, sp
    bl l_jstr_p
    cbz w0, Ltwe_miss
    mov x0, x20
    mov w1, #TS_CONTENT
    add x2, sp, #512
    bl l_tjgs
    cbnz w0, Ltwe_run
Ltwe_miss:
    mov w0, #TS_MISSING_PARAM
    bl l_ts_err
    b Ltwe_ret
Ltwe_run:
    mov x8, x19
    mov x0, x21
    mov x1, sp
    ldr x2, [sp, #512]
    ldr x3, [sp, #520]
    mov x4, x22
    bl _pm_exec_write
Ltwe_ret:
    b _pm_ep_22

.p2align 2
l_tool_edit_prepare_args:
    mov x9, x30
    bl _pm_pro_28
    mov x19, x0
    mov x20, x1
    mov x0, x20
    mov w1, #TS_OLDTEXT
    bl l_ts_jog
    mov x21, x0
    mov x0, x20
    mov w1, #TS_NEWTEXT
    bl l_ts_jog
    mov x22, x0
    cbz x21, Ltepa_orig
    cbz x22, Ltepa_orig
    ldr w9, [x21, #OFF_JVAL_TYPE]
    ldr w10, [x22, #OFF_JVAL_TYPE]
    cmp w9, #3
    ccmp w10, #3, #0, eq
    b.ne Ltepa_orig
    mov x0, x20
    mov w1, #TS_EDITS
    bl l_ts_jog
    mov x23, x0
    mov x24, #0
    cbz x23, Ltepa_alloc
    ldr w9, [x23, #OFF_JVAL_TYPE]
    cmp w9, #4
    b.ne Ltepa_alloc
    ldr x24, [x23, #OFF_JVAL_ARR_COUNT]
Ltepa_alloc:
    add x25, x24, #1
    lsl x1, x25, #3
    add x28, x1, #192
    mov x0, x19
    mov x1, x28
    mov x2, #8
    bl _pm_arena_alloc
    mov x26, x0
    mov x1, x28
    bl _pm_zero
    mov x0, x20
    mov w1, #TS_PATH
    bl l_ts_jog
    mov x27, x0
    add x19, x26, #96
    add x28, x26, #192
    adrp x9, Ltools_bss@PAGE
    add x9, x9, Ltools_bss@PAGEOFF
    add x10, x9, #TS_OLDTEXT
    mov x11, #7
    stp x10, x11, [x19, #0]
    str x21, [x19, #16]
    add x10, x9, #TS_NEWTEXT
    stp x10, x11, [x19, #24]
    str x22, [x19, #40]
    mov w12, #5
    str w12, [x26, #OFF_JVAL_TYPE]
    str x19, [x26, #OFF_JVAL_OBJ_ENTRIES]
    mov x13, #2
    stp x13, x13, [x26, #OFF_JVAL_OBJ_COUNT]
    cbz x24, Ltepa_si
    mov x0, x28
    ldr x1, [x23, #OFF_JVAL_ARR_ITEMS]
    lsl x2, x24, #3
    bl _memcpy
Ltepa_si:
    str x26, [x28, x24, lsl #3]
    add x14, x26, #32
    mov w15, #4
    str w15, [x14, #OFF_JVAL_TYPE]
    str x28, [x14, #OFF_JVAL_ARR_ITEMS]
    stp x25, x25, [x14, #OFF_JVAL_ARR_COUNT]
    adrp x9, Ltools_bss@PAGE
    add x9, x9, Ltools_bss@PAGEOFF
    add x10, x9, #TS_EDITS
    mov x11, #5
    stp x10, x11, [x19, #48]
    str x14, [x19, #64]
    mov x24, #1
    cbz x27, Ltepa_fin
    add x10, x9, #TS_PATH
    mov x11, #4
    stp x10, x11, [x19, #72]
    str x27, [x19, #88]
    mov x24, #2
Ltepa_fin:
    add x0, x26, #64
    mov w12, #5
    str w12, [x0, #OFF_JVAL_TYPE]
    add x10, x19, #48
    str x10, [x0, #OFF_JVAL_OBJ_ENTRIES]
    stp x24, x24, [x0, #OFF_JVAL_OBJ_COUNT]
    b Ltepa_ret
Ltepa_orig:
    mov x0, x20
Ltepa_ret:
    b _pm_ep_28

.p2align 2
l_tool_edit_exec:
    mov x9, x30
    bl _pm_pro_28
    sub sp, sp, #512
    mov x19, x8
    mov x20, x1
    mov x21, x2
    mov x22, x3
    mov x0, x20
    mov w1, #TS_EDITS
    bl l_ts_jog
    mov x23, x0
    mov w1, #TS_PATH
    mov w2, #0
    mov x3, sp
    bl l_jstr_p
    cbz w0, Ltee_inv
    cbz x23, Ltee_inv
    ldr w9, [x23, #OFF_JVAL_TYPE]
    cmp w9, #4
    b.ne Ltee_inv
    ldr x24, [x23, #OFF_JVAL_ARR_COUNT]
    cbnz x24, Ltee_alloc
Ltee_inv:
    mov w0, #TS_INV_EDIT
    bl l_ts_err
    b Ltee_ret
Ltee_alloc:
    mov x0, x24
    mov x1, #SZ_PM_EDIT_OP
    bl _calloc
    mov x25, x0
    mov x26, #0
Ltee_loop:
    cmp x26, x24
    b.hs Ltee_exec
    ldr x9, [x23, #OFF_JVAL_ARR_ITEMS]
    ldr x27, [x9, x26, lsl #3]
    add x28, x25, x26, lsl #5
    mov x0, x27
    mov w1, #TS_OLDTEXT
    add x2, x28, #OFF_EOP_OLD
    bl l_tjgs
    cbz w0, Ltee_bad_item
    mov x0, x27
    mov w1, #TS_NEWTEXT
    add x2, x28, #OFF_EOP_NEW
    bl l_tjgs
    cbnz w0, Ltee_next
Ltee_bad_item:
    mov x0, x25
    bl _free
    mov w0, #TS_EDIT_MISS_TXT
    bl l_ts_err
    b Ltee_ret
Ltee_next:
    add x26, x26, #1
    b Ltee_loop
Ltee_exec:
    mov x8, x19
    mov x0, x21
    mov x1, sp
    mov x2, x25
    mov x3, x24
    mov x4, x22
    bl _pm_exec_edit
    mov x0, x25
    bl _free
Ltee_ret:
    b _pm_ep_28

.p2align 2
l_tool_ls_exec:
    mov x9, x30
    bl _pm_pro_22
    sub sp, sp, #512
    mov x19, x8
    mov x20, x1
    mov x21, x2
    mov x22, x3
    mov w1, #TS_PATH
    mov w2, #TS_DOT
    mov x3, sp
    bl l_jstr_p
    mov x0, x20
    mov x1, #PM_LS_DEFAULT_LIMIT_V
    bl l_get_jlim
    mov x2, x0
    mov x8, x19
    mov x0, x21
    mov x1, sp
    mov x3, x22
    bl _pm_exec_ls
    b _pm_ep_22

.p2align 2
l_tool_find_exec:
    mov x9, x30
    bl _pm_pro_22
    sub sp, sp, #1024
    mov x19, x8
    mov x20, x1
    mov x21, x2
    mov x22, x3
    mov w1, #TS_PATTERN
    mov w2, #0
    mov x3, sp
    bl l_jstr_p
    cbnz w0, Ltfe_has_pat
    mov w0, #TS_MISSING_PAT
    bl l_ts_err
    b Ltfe_ret
Ltfe_has_pat:
    mov w1, #TS_PATH
    mov w2, #TS_DOT
    add x3, sp, #512
    bl l_jstr_p
    mov x0, x20
    mov x1, #PM_FIND_DEFAULT_LIMIT_V
    bl l_get_jlim
    mov x3, x0
    mov x8, x19
    mov x0, x21
    mov x1, sp
    add x2, sp, #512
    mov x4, x22
    bl _pm_exec_find
Ltfe_ret:
    b _pm_ep_22

.p2align 2
l_tool_grep_exec:
    mov x9, x30
    bl _pm_pro_24
    sub sp, sp, #1568
    mov x19, x8
    mov x20, x1
    mov x21, x2
    mov x22, x3
    mov w1, #TS_PATTERN
    mov w2, #0
    add x3, sp, #16
    bl l_jstr_p
    cbnz w0, Ltge_has_pat
    mov w0, #TS_MISSING_PAT
    bl l_ts_err
    b Ltge_ret
Ltge_has_pat:
    mov w1, #TS_PATH
    mov w2, #TS_DOT
    add x3, sp, #528
    bl l_jstr_p
    mov w1, #TS_GLOB
    mov w2, #0
    add x3, sp, #1040
    bl l_jstr_p
    mov w23, w0
    str xzr, [sp, #1552]
    strh wzr, [sp, #1560]
    mov x0, x20
    mov w1, #TS_IGNORECASE
    add x2, sp, #1560
    bl l_tjgb
    mov x0, x20
    mov w1, #TS_LITERAL
    add x2, sp, #1561
    bl l_tjgb
    mov x0, x20
    mov w1, #TS_CONTEXT
    add x2, sp, #1552
    bl l_tjgn
    mov x0, x20
    mov x1, #PM_GREP_DEFAULT_LIMIT_V
    bl l_get_jlim
    mov x7, x0
    ldr d0, [sp, #1552]
    fcmp d0, #0.0
    fcvtzu x6, d0
    csel x6, x6, xzr, gt
    mov x9, #1
    stp x9, x22, [sp, #0]
    mov x8, x19
    mov x0, x21
    add x1, sp, #16
    add x2, sp, #528
    add x3, sp, #1040
    cmp w23, #0
    csel x3, x3, xzr, ne
    ldrb w4, [sp, #1560]
    ldrb w5, [sp, #1561]
    bl _pm_exec_grep
Ltge_ret:
    b _pm_ep_24

.p2align 2
l_tool_bash_exec:
    mov x9, x30
    bl _pm_pro_24
    sub sp, sp, #32
    mov x19, x8
    mov x20, x1
    mov x21, x2
    mov x22, x3
    mov x23, x6
    stp xzr, xzr, [sp, #0]
    str xzr, [sp, #16]
    mov x0, x20
    mov w1, #TS_COMMAND
    mov x2, sp
    bl l_tjgs
    cbnz w0, Ltbe_has_cmd
    mov w0, #TS_MISSING_CMD
    bl l_ts_err
    b Ltbe_ret
Ltbe_has_cmd:
    ldp x0, x1, [sp, #0]
    bl _strndup
    mov x24, x0
    mov x0, x20
    mov w1, #TS_TIMEOUT
    add x2, sp, #16
    bl l_tjgn
    ldr d0, [sp, #16]
    mov x8, x19
    mov x0, x21
    mov x1, x24
    mov x2, x23
    mov x3, x22
    bl _pm_exec_bash
    mov x0, x24
    bl _free
Ltbe_ret:
    b _pm_ep_24

.globl _pm_tool_registry_init
.p2align 2
_pm_tool_registry_init:
    mov x9, x30
    bl _pm_pro_20
    mov x19, x0
    mov x1, #SZ_PM_TOOL_REG
    bl _pm_zero
    mov x0, #128
    mov x1, #SZ_PM_TOOL_SLOT
    bl _calloc
    str x0, [x19, #OFF_TTBL_SLOTS]
    mov x9, #127
    str x9, [x19, #OFF_TTBL_MASK]
    b _pm_ep_20

.globl _pm_tool_registry_destroy
.p2align 2
_pm_tool_registry_destroy:
    mov w1, #1
    mov x2, #SZ_PM_TOOL_REG
    b l_free_mask_zero

.globl _pm_tool_registry_add
.p2align 2
_pm_tool_registry_add:
    mov x9, x30
    bl _pm_pro_26
    mov x19, x0
    mov x20, x1
    ldr x21, [x19, #OFF_TREG_COUNT]
    cmp x21, #PM_MAX_TOOLS_V
    b.lo Ltra_space
    mov w0, #-1
    b Ltra_ret
Ltra_space:
    add x9, x21, #1
    str x9, [x19, #OFF_TREG_COUNT]
    add x0, x19, #OFF_TREG_TOOLS
    add x0, x0, x21, lsl #7
    mov x1, x20
    mov x2, #SZ_PM_TOOL_DEF
    bl _memcpy
    ldr x22, [x20, #OFF_TDEF_NAME]
    mov x0, x22
    bl _strlen
    mov x23, x0
    mov x0, x22
    mov x1, x23
    bl _pm_fnv1a64
    cmp x0, #0
    csinc x24, x0, xzr, ne
    ldr x25, [x19, #OFF_TTBL_SLOTS]
    ldr x26, [x19, #OFF_TTBL_MASK]
    and x9, x24, x26
Ltra_probe:
    add x10, x25, x9, lsl #5
    ldr x11, [x10, #OFF_TSLOT_HASH]
    cbz x11, Ltra_fill
    add x9, x9, #1
    and x9, x9, x26
    b Ltra_probe
Ltra_fill:
    stp x24, x22, [x10, #OFF_TSLOT_HASH]
    str w23, [x10, #OFF_TSLOT_LEN]
    str w21, [x10, #OFF_TSLOT_IDX]
    mov x11, #0
    cmp x23, #8
    b.hi Ltra_inline_done
    mov x12, #0
Ltra_pack:
    cmp x12, x23
    b.hs Ltra_inline_done
    ldrb w13, [x22, x12]
    lsl x14, x12, #3
    lsl x13, x13, x14
    orr x11, x11, x13
    add x12, x12, #1
    b Ltra_pack
Ltra_inline_done:
    str x11, [x10, #OFF_TSLOT_INLINE]
    ldr x9, [x19, #OFF_TTBL_COUNT]
    add x9, x9, #1
    str x9, [x19, #OFF_TTBL_COUNT]
    mov w0, w21
Ltra_ret:
    b _pm_ep_26

.globl _pm_tool_registry_find
.p2align 2
_pm_tool_registry_find:
    mov x9, x30
    bl _pm_pro_22
    mov x19, x0
    mov x20, x1
    mov x21, x2
    mov x0, x20
    mov x1, x21
    bl _pm_fnv1a64
    mov x1, x0
    mov x0, x19
    mov x2, x20
    mov w3, w21
    bl _pm_tool_dispatch_asm
    tbnz w0, #31, Ltrf_null
    uxtw x9, w0
    ldr x10, [x19, #OFF_TREG_COUNT]
    cmp x9, x10
    b.hs Ltrf_null
    add x0, x19, #OFF_TREG_TOOLS
    add x0, x0, x9, lsl #7
    b Ltrf_ret
Ltrf_null:
    mov x0, #0
Ltrf_ret:
    b _pm_ep_22

.globl _pm_register_builtin_tools
.p2align 2
_pm_register_builtin_tools:
    mov x9, x30
    bl _pm_pro_24
    bl l_tools_init
    sub sp, sp, #192
    mov x19, x0
    adrp x9, l_tool_read_exec@PAGE
    add x9, x9, l_tool_read_exec@PAGEOFF
    adrp x10, l_tool_write_exec@PAGE
    add x10, x10, l_tool_write_exec@PAGEOFF
    stp x9, x10, [sp, #128]
    adrp x9, l_tool_edit_exec@PAGE
    add x9, x9, l_tool_edit_exec@PAGEOFF
    adrp x10, l_tool_ls_exec@PAGE
    add x10, x10, l_tool_ls_exec@PAGEOFF
    stp x9, x10, [sp, #144]
    adrp x9, l_tool_find_exec@PAGE
    add x9, x9, l_tool_find_exec@PAGEOFF
    adrp x10, l_tool_grep_exec@PAGE
    add x10, x10, l_tool_grep_exec@PAGEOFF
    stp x9, x10, [sp, #160]
    adrp x9, l_tool_bash_exec@PAGE
    add x9, x9, l_tool_bash_exec@PAGEOFF
    adrp x10, _pm_exec_subagent_tool@GOTPAGE
    ldr x10, [x10, _pm_exec_subagent_tool@GOTPAGEOFF]
    stp x9, x10, [sp, #176]
    adrp x9, Ltools_bss@PAGE
    add x9, x9, Ltools_bss@PAGEOFF
    add x20, x9, #TS_BUILTIN_SPECS
    add x21, x9, #TS_BUILTIN_MODES
    mov x22, #0
Lrbt_loop:
    cmp x22, #8
    b.hs Lrbt_ret
    mov x0, sp
    mov x1, #SZ_PM_TOOL_DEF
    bl _pm_zero
    stp x20, x20, [sp, #OFF_TDEF_NAME]
    str x20, [sp, #OFF_TDEF_DESC]
    mov x0, x20
    bl l_tcstr_next
    mov x20, x0
    mov x23, #0
Lrbt_req:
    cmp x23, #2
    b.hs Lrbt_req_done
    ldrb w9, [x20]
    cbz w9, Lrbt_req_adv
    ldr x10, [sp, #OFF_TDEF_REQ_CNT]
    add x11, sp, #OFF_TDEF_REQ
    str x20, [x11, x10, lsl #3]
    add x10, x10, #1
    str x10, [sp, #OFF_TDEF_REQ_CNT]
Lrbt_req_adv:
    mov x0, x20
    bl l_tcstr_next
    mov x20, x0
    add x23, x23, #1
    b Lrbt_req
Lrbt_req_done:
    ldrb w9, [x21, x22]
    str w9, [sp, #OFF_TDEF_MODE]
    cmp x22, #2
    b.ne Lrbt_no_prep
    adrp x9, l_tool_edit_prepare_args@PAGE
    add x9, x9, l_tool_edit_prepare_args@PAGEOFF
    str x9, [sp, #OFF_TDEF_PREP]
Lrbt_no_prep:
    add x10, sp, #128
    ldr x9, [x10, x22, lsl #3]
    str x9, [sp, #OFF_TDEF_EXEC]
    mov x0, x19
    mov x1, sp
    bl _pm_tool_registry_add
    add x22, x22, #1
    b Lrbt_loop
Lrbt_ret:
    b _pm_ep_24

.zerofill __DATA,__bss,Ltools_bss,PM_TOOLS_BLOB_RAW_LEN+8,3

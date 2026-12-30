.include "pm_asm_abi.inc"
.include "pm_common_defs.inc"
.include "pm_common_blob_z.inc"

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.globl _pm_str_ensure
.p2align 2
_pm_str_ensure:
    adrp x17, Lpm_common_bss@PAGE
    add x17, x17, Lpm_common_bss@PAGEOFF
    ldar x16, [x17]
    cmp x16, #2
    b.eq Lse_done
    mov x16, #PM_COMMON_BLOB_RAW_LEN
    adrp x15, Lpm_common_blob_z@PAGE
    add x15, x15, Lpm_common_blob_z@PAGEOFF
    mov x14, #PM_COMMON_BLOB_Z_LEN
    b _pm_zlib_unpack_once
Lse_done:
    ret

.globl _pm_str_base
.p2align 2
_pm_str_base:
    adrp x0, Lpm_common_bss@PAGE
    add x0, x0, Lpm_common_bss@PAGEOFF
    ret

.globl _pm_sp
.p2align 2
_pm_sp:
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x0, x9, w0, uxtw
    ret

.globl _pm_sp1
.p2align 2
_pm_sp1:
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x1, x9, w1, uxtw
    ret

.globl _pm_senv
.p2align 2
_pm_senv:
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x0, x9, w0, uxtw
    b _getenv

.globl _pm_scmp
.p2align 2
_pm_scmp:
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _strcmp

.globl _pm_sstrstr
.p2align 2
_pm_sstrstr:
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _strstr

.globl _pm_bcs
.p2align 2
_pm_bcs:
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_buf_append_cstr

.globl _pm_bcs_cstr
.p2align 2
_pm_bcs_cstr:
    mov x9, x30
    bl _pm_pro_22m
    bl _pm_bcs
    mov x0, x19
    mov x1, x21
    bl _pm_buf_append_cstr
    b _pm_ep_22

.globl _pm_bcs19
.p2align 2
_pm_bcs19:
    mov x0, x19
    b _pm_bcs

.globl _pm_bch19
.p2align 2
_pm_bch19:
    mov x0, x19
    b _pm_buf_append_char

.globl _pm_bkv19
.p2align 2
_pm_bkv19:
    mov x0, x19
    b _pm_bkv

.globl _pm_bkvn19
.p2align 2
_pm_bkvn19:
    mov x0, x19
    b _pm_bkvn

.globl _pm_comma19
.p2align 2
_pm_comma19:
    mov x0, x19
    b _pm_comma

.globl _pm_jemit19
.p2align 2
_pm_jemit19:
    mov x0, x19
    b _pm_jemit

.globl _pm_bkvn19_c
.p2align 2
_pm_bkvn19_c:
    mov x9, x30
    bl _pm_pro_20
    bl _pm_bkvn19
Lpb19_cb:
    mov w1, #0x7d
    bl _pm_bch19
    b _pm_ep_20

.globl _pm_bkv19_c
.p2align 2
_pm_bkv19_c:
    mov x9, x30
    bl _pm_pro_20
    bl _pm_bkv19
    b Lpb19_cb

.globl _pm_jog
.p2align 2
_pm_jog:
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_json_obj_get

.globl _pm_jgs
.p2align 2
_pm_jgs:
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_json_get_str

.globl _pm_jgn
.p2align 2
_pm_jgn:
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_json_get_num

.globl _pm_jgb
.p2align 2
_pm_jgb:
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_json_get_bool

.globl _pm_snpr_id
.p2align 2
_pm_snpr_id:
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x2, x9, w2, uxtw
    b _snprintf

.globl _pm_buf_fmt_id
.p2align 2
_pm_buf_fmt_id:
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_buf_append_fmt

.globl _pm_dprintf_id
.p2align 2
_pm_dprintf_id:
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _dprintf

.globl _pm_cstr_next
.p2align 2
_pm_cstr_next:
    ldrb w9, [x0], #1
    cbnz w9, _pm_cstr_next
    ret

.globl _pm_str_eq_c
.p2align 2
_pm_str_eq_c:
    mov x3, #0
Lpsec_l:
    ldrb w4, [x2, x3]
    cbz w4, Lpsec_e
    cmp x3, x1
    b.hs Lpsec_n
    ldrb w5, [x0, x3]
    cmp w4, w5
    b.ne Lpsec_n
    add x3, x3, #1
    b Lpsec_l
Lpsec_e:
    cmp x3, x1
    cset w0, eq
    ret
Lpsec_n:
    mov w0, #0
    ret

.globl _pm_seq
.p2align 2
_pm_seq:
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x2, x9, w2, uxtw
    b _pm_str_eq_c

.globl _pm_ends_with
.p2align 2
_pm_ends_with:
    mov x9, x2
Lpew_sl:
    ldrb w11, [x9], #1
    cbnz w11, Lpew_sl
    sub x9, x9, x2
    sub x9, x9, #1
    cmp x1, x9
    b.lo Lpew_no
    sub x11, x1, x9
    add x0, x0, x11
    mov x1, x9
    b _pm_str_eq_c
Lpew_no:
    mov w0, #0
    ret

.globl _pm_sends
.p2align 2
_pm_sends:
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x2, x9, w2, uxtw
    b _pm_ends_with

.globl _pm_starts_with
.p2align 2
_pm_starts_with:
    mov x9, #0
Lpsw_l:
    ldrb w10, [x1, x9]
    cbz w10, Lpsw_yes
    ldrb w11, [x0, x9]
    cmp w10, w11
    b.ne Lpsw_no
    add x9, x9, #1
    b Lpsw_l
Lpsw_yes:
    mov w0, #1
    ret
Lpsw_no:
    mov w0, #0
    ret

.globl _pm_sstarts
.p2align 2
_pm_sstarts:
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_starts_with

.globl _pm_has_crlf
.p2align 2
_pm_has_crlf:
    cbz x0, Lphc_no
Lphc_l:
    ldrb w9, [x0], #1
    cbz w9, Lphc_no
    cmp w9, #0x0d
    ccmp w9, #0x0a, #4, ne
    b.ne Lphc_l
    mov w0, #1
    ret
Lphc_no:
    mov w0, #0
    ret

.globl _pm_is_alnum
.p2align 2
_pm_is_alnum:
    sub w9, w0, #0x61
    cmp w9, #26
    b.lo Lpia_yes
    sub w9, w0, #0x41
    cmp w9, #26
    b.lo Lpia_yes
    sub w9, w0, #0x30
    cmp w9, #10
    cset w0, lo
    ret
Lpia_yes:
    mov w0, #1
    ret

.globl _pm_b64_val
.p2align 2
_pm_b64_val:
    sub w9, w0, #0x41
    cmp w9, #26
    b.hs Lpb64_lo
    mov w0, w9
    ret
Lpb64_lo:
    sub w9, w0, #0x61
    cmp w9, #26
    b.hs Lpb64_dig
    add w0, w9, #26
    ret
Lpb64_dig:
    sub w9, w0, #0x30
    cmp w9, #10
    b.hs Lpb64_sym
    add w0, w9, #52
    ret
Lpb64_sym:
    cmp w0, #0x2b
    b.eq Lpb64_62
    cmp w0, #0x2d
    b.eq Lpb64_62
    cmp w0, #0x2f
    b.eq Lpb64_63
    cmp w0, #0x5f
    b.eq Lpb64_63
    cmp w0, #0x3d
    mov w9, #-2
    mov w10, #-1
    csel w0, w9, w10, eq
    ret
Lpb64_62:
    mov w0, #62
    ret
Lpb64_63:
    mov w0, #63
    ret

.globl _pm_str_table_match
.p2align 2
_pm_str_table_match:
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x2, x9, w2, uxtw
    mov w9, #0
Lpstm_next:
    ldrb w10, [x2]
    cbz w10, Lpstm_no
    mov x11, #0
Lpstm_cmp:
    ldrb w12, [x2, x11]
    cmp x11, x1
    b.eq Lpstm_end
    ldrb w13, [x0, x11]
    cbz w13, Lpstm_end
    cmp w12, w13
    b.ne Lpstm_sk
    add x11, x11, #1
    b Lpstm_cmp
Lpstm_end:
    cbnz w12, Lpstm_sk
    cmp x11, x1
    b.eq Lpstm_hit
    ldrb w13, [x0, x11]
    cbz w13, Lpstm_hit
Lpstm_sk:
    ldrb w10, [x2], #1
    cbnz w10, Lpstm_sk
    add w9, w9, #1
    b Lpstm_next
Lpstm_no:
    mov w9, #-1
Lpstm_hit:
    mov w0, w9
    ret

.globl _pm_cstr_table_match
.p2align 2
_pm_cstr_table_match:
    mov w2, w1
    mov x1, #-1
    b _pm_str_table_match

.globl _pm_cstr_pfx_match
.p2align 2
_pm_cstr_pfx_match:
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x2, x9, w1, uxtw
    mov w9, #0
Lpcpm_next:
    ldrb w10, [x2]
    cbz w10, Lpcpm_no
    mov x11, #0
Lpcpm_cmp:
    ldrb w12, [x2, x11]
    cbz w12, Lpcpm_hit
    ldrb w13, [x0, x11]
    cmp w12, w13
    b.ne Lpcpm_sk
    add x11, x11, #1
    b Lpcpm_cmp
Lpcpm_sk:
    ldrb w10, [x2], #1
    cbnz w10, Lpcpm_sk
    add w9, w9, #1
    b Lpcpm_next
Lpcpm_no:
    mov w0, #-1
    ret
Lpcpm_hit:
    add x1, x0, x11
    mov w0, w9
    ret

.globl _pm_buf_jstr_cstr
.p2align 2
_pm_buf_jstr_cstr:
    cbnz x1, Lpbjc_l0
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x1, x9, #CS_EMPTY
Lpbjc_l0:
    mov x2, x1
Lpbjc_l1:
    ldrb w9, [x2], #1
    cbnz w9, Lpbjc_l1
    sub x2, x2, x1
    sub x2, x2, #1
    b _pm_buf_append_json_str

.globl _pm_bkv
.p2align 2
_pm_bkv:
    mov x9, x30
    bl _pm_pro_22m
    bl _pm_bcs
    mov x0, x19
    mov x1, x21
    bl _pm_buf_jstr_cstr
    b _pm_ep_22

.globl _pm_buf_jstrn
.p2align 2
_pm_buf_jstrn:
    cbnz x1, Lpbjn_go
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x1, x9, #CS_EMPTY
    mov x2, #0
Lpbjn_go:
    b _pm_buf_append_json_str

.globl _pm_bkvn
.p2align 2
_pm_bkvn:
    mov x9, x30
    bl _pm_pro_22m
    bl _pm_bcs
    mov x0, x19
    mov x1, x21
    mov x2, x22
    bl _pm_buf_jstrn
    b _pm_ep_22

.globl _pm_buf_set
.p2align 2
_pm_buf_set:
    mov x9, x30
    bl _pm_pro_22m
    bl _pm_buf_clear
    mov x0, x19
    mov x1, x20
    mov x2, x21
    bl _pm_buf_append
    b _pm_ep_22

.globl _pm_buf_init_n
.p2align 2
_pm_buf_init_n:
    mov x9, x30
    bl _pm_pro_22m
Lpbin_l:
    cbz w20, Lpbin_d
    mov x0, x19
    mov x1, x21
    bl _pm_buf_init
    add x19, x19, #SZ_PM_BUF
    sub w20, w20, #1
    b Lpbin_l
Lpbin_d:
    b _pm_ep_22

.globl _pm_buf_free_n
.p2align 2
_pm_buf_free_n:
    mov x9, x30
    bl _pm_pro_20m
Lpbfn_l:
    cbz w20, Lpbfn_d
    mov x0, x19
    bl _pm_buf_free
    add x19, x19, #SZ_PM_BUF
    sub w20, w20, #1
    b Lpbfn_l
Lpbfn_d:
    b _pm_ep_20

.globl _pm_buf_strip_char
.p2align 2
_pm_buf_strip_char:
    ldp x10, x9, [x0, #OFF_BUF_DATA]
    cbz x9, Lpbsc_d
    sub x11, x9, #1
    ldrb w12, [x10, x11]
    cmp w12, w1
    b.ne Lpbsc_d
    strb wzr, [x10, x11]
    str x11, [x0, #OFF_BUF_LEN]
    b _pm_buf_strip_char
Lpbsc_d:
    ret

.globl _pm_comma
.p2align 2
_pm_comma:
    ldr x9, [x1]
    mov x10, #1
    str x10, [x1]
    cbz x9, Lpcom_r
    mov w1, #0x2c
    b _pm_buf_append_char
Lpcom_r:
    ret

.globl _pm_strcpy_n
.p2align 2
_pm_strcpy_n:
    mov x9, #0
Lpscn_l:
    cmp x9, x2
    b.hs Lpscn_z
    ldrb w10, [x1, x9]
    strb w10, [x0, x9]
    cbz w10, Lpscn_r
    add x9, x9, #1
    b Lpscn_l
Lpscn_z:
    strb wzr, [x0, x9]
Lpscn_r:
    ret

.globl _pm_zero_free
.p2align 2
_pm_zero_free:
    cbz x0, Lpzf_r
    mov x9, x30
    bl _pm_pro_20m
    bl _pm_zero
    mov x0, x19
    bl _free
    b _pm_ep_20
Lpzf_r:
    ret

.globl _pm_jgs_to_buf
.p2align 2
_pm_jgs_to_buf:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #16
    mov x2, sp
    bl _pm_jgs
    cbz w0, Lpjtb_no
    ldp x1, x2, [sp]
    tbz w22, #0, Lpjtb_go
    cbz x2, Lpjtb_no
Lpjtb_go:
    mov x0, x21
    tbz w22, #1, Lpjtb_app
    bl _pm_buf_set
    b Lpjtb_yes
Lpjtb_app:
    bl _pm_buf_append
Lpjtb_yes:
    b _pm_ep_22_1
Lpjtb_no:
    b _pm_ep_22_0

.globl _pm_jgn_i64
.p2align 2
_pm_jgn_i64:
    mov x9, x30
    bl _pm_pro_20
    sub sp, sp, #16
    mov x2, sp
    bl _pm_jgn
    cbz w0, Lpjni_z
    ldr d0, [sp]
    fcvtzs x0, d0
    b _pm_ep_20
Lpjni_z:
    b _pm_ep_20_0

.globl _pm_jgn_u64_tbl
.p2align 2
_pm_jgn_u64_tbl:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #16
    mov w0, w20
    bl _pm_sp
    mov x20, x0
Lpjut_l:
    ldrb w9, [x20]
    cbz w9, Lpjut_d
    mov x0, x19
    mov x1, x20
    mov x2, sp
    bl _pm_json_get_num
    mov x9, #0
    cbz w0, Lpjut_st
    ldr d0, [sp]
    fcvtzu x9, d0
Lpjut_st:
    str x9, [x21], #8
    mov x0, x20
    bl _pm_cstr_next
    mov x20, x0
    b Lpjut_l
Lpjut_d:
    b _pm_ep_22

.globl _pm_find_last_role
.p2align 2
_pm_find_last_role:
    mov x9, x1
Lpflr_l:
    cbz x9, Lpflr_no
    sub x9, x9, #1
    mov x10, #SZ_PM_MSG
    madd x11, x9, x10, x0
    ldr w12, [x11, #OFF_MSG_ROLE]
    cmp w12, w2
    b.ne Lpflr_l
    mov x0, x9
    ret
Lpflr_no:
    mov x0, #-1
    ret

.globl _pm_jemit
.p2align 2
_pm_jemit:
    mov x9, x30
    bl _pm_pro_22m
    mov w0, w20
    bl _pm_sp
    mov x20, x0
Lpje_l:
    ldrb w22, [x20], #1
    cbz w22, Lpje_d
    mov x0, x19
    cmp w22, #1
    b.ne Lpje_not1
    ldrh w1, [x20], #2
    bl _pm_bcs
    b Lpje_l
Lpje_not1:
    ldrb w10, [x20], #1
    cmp w22, #2
    b.ne Lpje_slot
    mov w1, w10
    bl _pm_buf_append_char
    b Lpje_l
Lpje_slot:
    add x11, x21, x10, lsl #3
    ldr x1, [x11]
    cmp w22, #3
    b.ne Lpje_c4
    bl _pm_buf_jstr_cstr
    b Lpje_l
Lpje_c4:
    cmp w22, #4
    b.ne Lpje_c5
    ldr x2, [x11, #8]
    bl _pm_buf_jstrn
    b Lpje_l
Lpje_c5:
    cmp w22, #5
    b.ne Lpje_c6
    bl _pm_buf_append_u64
    b Lpje_l
Lpje_c6:
    cmp w22, #6
    b.ne Lpje_c7
    ldr x2, [x11, #8]
    bl _pm_buf_append
    b Lpje_l
Lpje_c7:
    cmp w22, #7
    b.ne Lpje_c8
    bl _pm_buf_append_cstr
    b Lpje_l
Lpje_c8:
    cmp w22, #8
    b.ne Lpje_c9
    bl _pm_bcs
    b Lpje_l
Lpje_c9:
    bl _pm_sp1
    mov x0, x19
    bl _pm_buf_jstr_cstr
    b Lpje_l
Lpje_d:
    b _pm_ep_22

.globl _pm_buf_strip_slash
.p2align 2
_pm_buf_strip_slash:
    mov w1, #0x2f
    b _pm_buf_strip_char

.globl _pm_buf_zero_free
.p2align 2
_pm_buf_zero_free:
    mov x9, x30
    bl _pm_pro_20m
    ldp x0, x1, [x19]
    cbz x0, Lpbzf_f
    bl _pm_zero
Lpbzf_f:
    mov x0, x19
    bl _pm_buf_free
    b _pm_ep_20

.globl _pm_load_image_b64
.p2align 2
_pm_load_image_b64:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #160
    mov x24, #0
    mov x0, x19
    mov w1, #0x104
    bl _open
    tbnz w0, #31, Lplib_fail
    mov w22, w0
    mov x1, sp
    bl _fstat
    cbnz w0, Lplib_close
    ldrh w9, [sp, #OFF_STAT_MODE]
    and w9, w9, #0xf000
    cmp w9, #8, lsl #12
    b.ne Lplib_close
    ldr x23, [sp, #OFF_STAT_SIZE]
    cmp x23, #8
    b.lo Lplib_close
    mov x9, #0x300000
    cmp x23, x9
    b.hi Lplib_close
    add x0, x23, x23, lsl #1
    add x0, x0, #16
    bl _malloc
    mov x24, x0
    cbz x24, Lplib_close
    mov w0, w22
    mov x1, x24
    add x2, x23, #1
    bl _read
    cmp x0, x23
    b.ne Lplib_close
    mov w0, w22
    bl _close
    ldr x9, [x24]
    mov x10, #0x5089
    movk x10, #0x474e, lsl #16
    movk x10, #0x0a0d, lsl #32
    movk x10, #0x0a1a, lsl #48
    mov w25, #0
    cmp x9, x10
    b.eq Lplib_valid
    and w9, w9, #0xffffff
    mov w10, #0xd8ff
    movk w10, #0xff, lsl #16
    cmp w9, w10
    b.ne Lplib_free
    mov w25, #1
Lplib_valid:
    str w25, [x21]
    mov w0, #RS_BASE64
    bl _pm_sp
    mov x9, x24
    add x10, x24, x23
    str wzr, [x10]
    add x1, x10, #4
    mov x11, x1
Lplib_enc:
    ldr w12, [x9], #3
    rev w12, w12
    mov w14, #26
Lplib_4c:
    lsr w13, w12, w14
    and w13, w13, #63
    ldrb w13, [x0, x13]
    strb w13, [x11], #1
    subs w14, w14, #6
    cmp w14, #8
    b.ge Lplib_4c
    cmp x9, x10
    b.lo Lplib_enc
    b.eq Lplib_app
    mov w12, #61
    strb w12, [x11, #-1]
    sub x9, x9, #1
    cmp x9, x10
    b.eq Lplib_app
    strb w12, [x11, #-2]
Lplib_app:
    sub x2, x11, x1
    mov x0, x20
    bl _pm_buf_append
    mov x0, x24
    bl _free
    b _pm_ep_28_0
Lplib_close:
    mov w0, w22
    bl _close
Lplib_free:
    mov x0, x24
    bl _free
Lplib_fail:
    b _pm_ep_28_1

.globl _pm_emit_tool_schema
.p2align 2
_pm_emit_tool_schema:
    mov x9, x30
    bl _pm_pro_26m
    mov w1, #RS_SC_HEAD
    bl _pm_bcs19
    cbz x20, Lpets_close
    ldr x25, [x20, #OFF_TDEF_NAME]
    cbz x25, Lpets_close
    mov w0, #RS_SCHEMA_TBL
    bl _pm_sp
    mov x21, x0
Lpets_find:
    ldrb w9, [x21]
    cbz w9, Lpets_custom
    mov x0, x25
    mov x1, x21
    bl _strcmp
    mov w22, w0
    mov x0, x21
    bl _pm_cstr_next
    mov x21, x0
    cbz w22, Lpets_props
Lpets_skip:
    ldrb w9, [x21]
    cbz w9, Lpets_skip1
    mov x0, x21
    bl _pm_cstr_next
    mov x21, x0
    b Lpets_skip
Lpets_skip1:
    add x21, x21, #1
    b Lpets_find
Lpets_props:
    mov x22, x21
    mov w23, #0
Lpets_ploop:
    ldrb w24, [x21]
    cbz w24, Lpets_pend
    cbz w23, Lpets_p0
    mov w1, #0x2c
    bl _pm_bch19
Lpets_p0:
    mov w23, #1
    mov x25, x21
    mov w26, #RS_TY_STR
    mov w0, #RS_RTY_TBL
    bl _pm_sp
    mov x9, x0
    mov x10, #0
Lpets_tchk:
    ldrb w11, [x9, x10]
    cmp w24, w11
    b.eq Lpets_thit
    add x10, x10, #1
    cmp x10, #4
    b.lo Lpets_tchk
    b Lpets_p_emit
Lpets_thit:
    add x25, x21, #1
    add x9, x9, #4
    ldrh w26, [x9, x10, lsl #1]
Lpets_p_emit:
    mov x0, x19
    mov x1, x25
    bl _pm_buf_jstr_cstr
    mov w1, w26
    bl _pm_bcs19
    mov x0, x21
    bl _pm_cstr_next
    mov x21, x0
    b Lpets_ploop
Lpets_pend:
    mov w1, #0x7d
    bl _pm_bch19
    mov x21, x22
    mov w23, #0
Lpets_rloop:
    ldrb w24, [x21]
    cbz w24, Lpets_rend
    cmp w24, #0x2a
    b.ne Lpets_rnext
    mov w1, #RS_SC_REQ
    mov w2, #RS_COMMA
    cmp w23, #0
    csel w1, w1, w2, eq
    mov w23, #1
    add x2, x21, #1
    bl _pm_bkv19
Lpets_rnext:
    mov x0, x21
    bl _pm_cstr_next
    mov x21, x0
    b Lpets_rloop
Lpets_rend:
    cbz w23, Lpets_fin
    mov w1, #0x5d
    bl _pm_bch19
    b Lpets_fin
Lpets_custom:
    ldr x22, [x20, #OFF_TDEF_REQ_CNT]
    cbz x22, Lpets_close
    cmp x22, #8
    mov x9, #8
    csel x22, x22, x9, ls
    mov w24, #0
Lpets_cpass:
    mov x23, #0
Lpets_cloop:
    cmp x23, x22
    b.hs Lpets_cend
    cbz x23, Lpets_c0
    mov w1, #0x2c
    bl _pm_bch19
Lpets_c0:
    add x9, x20, #OFF_TDEF_REQ
    ldr x1, [x9, x23, lsl #3]
    mov x0, x19
    bl _pm_buf_jstr_cstr
    cbnz w24, Lpets_cnx
    mov w1, #RS_TY_STR
    bl _pm_bcs19
Lpets_cnx:
    add x23, x23, #1
    b Lpets_cloop
Lpets_cend:
    cbnz w24, Lpets_crend
    mov w1, #0x7d
    bl _pm_bch19
    mov w1, #RS_SC_REQ
    bl _pm_bcs19
    mov w24, #1
    b Lpets_cpass
Lpets_crend:
    mov w1, #0x5d
    bl _pm_bch19
    b Lpets_fin
Lpets_close:
    mov w1, #0x7d
    bl _pm_bch19
Lpets_fin:
    mov w1, #0x7d
    bl _pm_bch19
    b _pm_ep_26

.globl _pm_emit_tools_json
.p2align 2
_pm_emit_tools_json:
    cbz x1, Lpetj_ret
    ldr x1, [x1, #OFF_PCFG_TOOLS]
    cbz x1, Lpetj_ret
    mov w9, #OFF_TREG_COUNT
    ldr x9, [x1, x9]
    cbz x9, Lpetj_ret
    mov x9, x30
    bl _pm_pro_26m
    mov w0, w21
    bl _pm_sp
    mov x21, x0
    mov w9, #OFF_TREG_COUNT
    ldr x22, [x20, x9]
    ldrh w1, [x21, #0]
    bl _pm_bcs19
    mov x23, #0
Lpetj_l:
    cmp x23, x22
    b.hs Lpetj_end
    cbz x23, Lpetj_nc
    mov w1, #0x2c
    bl _pm_bch19
Lpetj_nc:
    add x24, x20, #OFF_TREG_TOOLS
    add x24, x24, x23, lsl #7
    ldrh w1, [x21, #2]
    ldr x2, [x24, #OFF_TDEF_NAME]
    bl _pm_bkv19
    ldr x2, [x24, #OFF_TDEF_DESC]
    ldr x3, [x24, #OFF_TDEF_NAME]
    cmp x2, #0
    csel x2, x2, x3, ne
    ldrh w1, [x21, #4]
    bl _pm_bkv19
    ldrh w1, [x21, #6]
    bl _pm_bcs19
    mov x0, x19
    mov x1, x24
    bl _pm_emit_tool_schema
    ldrh w1, [x21, #8]
    bl _pm_bcs19
    add x23, x23, #1
    b Lpetj_l
Lpetj_end:
    ldrh w1, [x21, #10]
    bl _pm_bcs19
    b _pm_ep_26
Lpetj_ret:
    ret

.globl _pm_collect_sys
.p2align 2
_pm_collect_sys:
    mov x9, x30
    bl _pm_pro_28m
    cbz x20, Lpcs_msgs
    ldr x24, [x20, #OFF_PCFG_SYS]
    cbz x24, Lpcs_msgs
    ldrb w9, [x24]
    cbz w9, Lpcs_msgs
    mov x0, x19
    mov x1, x24
    bl _pm_buf_append_cstr
Lpcs_msgs:
    mov x24, #0
Lpcs_loop:
    cmp x24, x22
    b.hs Lpcs_done
    mov x9, #SZ_PM_MSG
    madd x25, x24, x9, x21
    ldr w10, [x25, #OFF_MSG_ROLE]
    cbnz w10, Lpcs_nx
    ldp x26, x27, [x25, #OFF_MSG_TEXT]
    cbz x26, Lpcs_nx
    cbz x27, Lpcs_nx
    ldr x12, [x19, #OFF_BUF_LEN]
    cbz x12, Lpcs_app
    cmp x12, x27
    b.ne Lpcs_nl
    ldr x0, [x19, #OFF_BUF_DATA]
    mov x1, x26
    mov x2, x27
    bl _memcmp
    cbz w0, Lpcs_nx
Lpcs_nl:
    mov x0, x19
    mov w1, #RS_NL2
    bl _pm_bcs
Lpcs_app:
    mov x0, x19
    mov x1, x26
    mov x2, x27
    bl _pm_buf_append
Lpcs_nx:
    add x24, x24, #1
    b Lpcs_loop
Lpcs_done:
    b _pm_ep_28

.globl _pm_append_raw_json
.p2align 2
_pm_append_raw_json:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #48
    cbz x20, Lparj_empty
    cbz x21, Lparj_empty
    lsl x22, x21, #3
    add x22, x22, #4096
    movz x9, #0x100, lsl #16
    cmp x22, x9
    csel x22, x9, x22, hi
    mov x0, sp
    mov x1, x22
    mov x2, x20
    mov x3, x21
    bl _pm_parse_json_obj
    cbz x0, Lparj_dest_empty
    mov x1, x19
    bl _pm_json_stringify
    mov x0, sp
    bl _pm_arena_destroy
    b _pm_ep_24
Lparj_dest_empty:
    mov x0, sp
    bl _pm_arena_destroy
Lparj_empty:
    mov x0, x19
    mov w1, #RS_EOBJ
    bl _pm_bcs
    b _pm_ep_24

.globl _pm_parse_json_obj
.p2align 2
_pm_parse_json_obj:
    mov x9, x30
    bl _pm_pro_22m
    stp xzr, xzr, [x19, #0]
    stp xzr, xzr, [x19, #16]
    cbnz x20, Lppjo_init
    lsl x20, x22, #4
    movz x9, #1, lsl #16
    add x20, x20, x9
Lppjo_init:
    mov x0, x19
    mov x1, x20
    bl _pm_arena_init
    cbnz w0, Lppjo_null
    mov x0, x19
    mov x1, x21
    mov x2, x22
    mov x3, #0
    bl _pm_json_parse
    cbz x0, Lppjo_null
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lppjo_null
    b _pm_ep_22
Lppjo_null:
    b _pm_ep_22_0

.globl _pm_hex_encode
.p2align 2
_pm_hex_encode:
    mov x9, x30
    bl _pm_pro_22m
    mov w0, #OS_HEX_LO
    bl _pm_sp
    mov x9, x0
    mov x10, #0
    mov x11, #0
Lphe_l:
    cmp x10, x20
    b.hs Lphe_done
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
    b Lphe_l
Lphe_done:
    strb wzr, [x21, x11]
    mov x0, x11
    b _pm_ep_22

.globl _pm_extract_chatgpt_acct
.p2align 2
_pm_extract_chatgpt_acct:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #64
    cbz x19, Lpeca_fail0
    cbz x21, Lpeca_fail0
    cbz x22, Lpeca_fail0
    strb wzr, [x21]
    mov x23, #0
Lpeca_d1:
    cmp x23, x20
    b.hs Lpeca_fail0
    ldrb w9, [x19, x23]
    cmp w9, #0x2e
    b.eq Lpeca_f1
    add x23, x23, #1
    b Lpeca_d1
Lpeca_f1:
    cbz x23, Lpeca_fail0
    add x24, x23, #1
    mov x25, x24
Lpeca_d2:
    cmp x25, x20
    b.hs Lpeca_fail0
    ldrb w9, [x19, x25]
    cmp w9, #0x2e
    b.eq Lpeca_f2
    add x25, x25, #1
    b Lpeca_d2
Lpeca_f2:
    sub x23, x25, x24
    cbz x23, Lpeca_fail0
    movz x10, #1, lsl #16
    cmp x23, x10
    b.hi Lpeca_fail0
    add x9, x25, #1
    cmp x9, x20
    b.hs Lpeca_fail0
Lpeca_d3:
    cmp x9, x20
    b.hs Lpeca_dec
    ldrb w10, [x19, x9]
    cmp w10, #0x2e
    b.eq Lpeca_fail0
    add x9, x9, #1
    b Lpeca_d3
Lpeca_dec:
    add x24, x19, x24
    add x0, x23, #16
    bl _malloc
    mov x25, x0
    cbz x25, Lpeca_fail0
    mov x26, #0
    mov x27, #0
    mov w28, #0
    mov w19, #0
Lpeca_b64:
    cmp x26, x23
    b.hs Lpeca_b64_end
    ldrb w0, [x24, x26]
    bl _pm_b64_val
    cmp w0, #-2
    b.eq Lpeca_b64_end
    tbnz w0, #31, Lpeca_free_dec
    lsl w28, w28, #6
    orr w28, w28, w0
    add w19, w19, #6
    cmp w19, #8
    b.lt Lpeca_b64_nx
    sub w19, w19, #8
    lsr w9, w28, w19
    strb w9, [x25, x27]
    add x27, x27, #1
Lpeca_b64_nx:
    add x26, x26, #1
    b Lpeca_b64
Lpeca_b64_end:
    strb wzr, [x25, x27]
    cbz x27, Lpeca_free_dec
    add x0, sp, #16
    mov x1, #0
    mov x2, x25
    mov x3, x27
    bl _pm_parse_json_obj
    cbz x0, Lpeca_free_ar
    mov w1, #RS_JWT_CLAIM
    bl _pm_jog
    cbz x0, Lpeca_free_ar
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lpeca_free_ar
    mov w1, #RS_JWT_ACCT
    mov x2, sp
    bl _pm_jgs
    cbz w0, Lpeca_free_ar
    ldp x26, x28, [sp]
    cbz x26, Lpeca_free_ar
    cbz x28, Lpeca_free_ar
    cmp x28, x22
    b.hs Lpeca_free_ar
    mov x9, #0
Lpeca_vchk:
    cmp x9, x28
    b.hs Lpeca_vok
    ldrb w10, [x26, x9]
    sub w10, w10, #0x20
    cmp w10, #0x5f
    b.hs Lpeca_free_ar
    add x9, x9, #1
    b Lpeca_vchk
Lpeca_vok:
    mov x0, x21
    mov x1, x26
    mov x2, x28
    bl _memcpy
    strb wzr, [x21, x28]
    mov x23, x28
    b Lpeca_cl_ar
Lpeca_free_ar:
    mov x23, #0
Lpeca_cl_ar:
    add x0, sp, #16
    bl _pm_arena_zero_destroy
    b Lpeca_cl_dec
Lpeca_free_dec:
    mov x23, #0
Lpeca_cl_dec:
    mov x0, x25
    mov x1, x27
    bl _pm_zero_free
    mov x0, x23
    b _pm_ep_28
Lpeca_fail0:
    b _pm_ep_28_0

.globl _pm_scpy
.p2align 2
_pm_scpy:
    cbz x2, Lpscp_done
    cbnz x1, Lpscp_go
    strb wzr, [x0]
    ret
Lpscp_go:
    sub x2, x2, #1
    mov x3, #0
Lpscp_l:
    cmp x3, x2
    b.hs Lpscp_t
    ldrb w4, [x1, x3]
    cbz w4, Lpscp_t
    strb w4, [x0, x3]
    add x3, x3, #1
    b Lpscp_l
Lpscp_t:
    strb wzr, [x0, x3]
Lpscp_done:
    ret

.globl _pm_scpy_n
.p2align 2
_pm_scpy_n:
    cbz x3, Lpscpn_done
    cbnz x1, Lpscpn_go
    strb wzr, [x0]
    ret
Lpscpn_go:
    sub x3, x3, #1
    cmp x2, x3
    csel x2, x3, x2, hi
    mov x4, #0
Lpscpn_l:
    cmp x4, x2
    b.hs Lpscpn_t
    ldrb w5, [x1, x4]
    strb w5, [x0, x4]
    add x4, x4, #1
    b Lpscpn_l
Lpscpn_t:
    strb wzr, [x0, x4]
Lpscpn_done:
    ret

.globl _pm_scpy_id
.p2align 2
_pm_scpy_id:
    mov x10, x30
    bl _pm_sp1
    mov x30, x10
    b _pm_scpy

.globl _pm_scasecmp
.p2align 2
_pm_scasecmp:
    mov x10, x30
    bl _pm_sp1
    mov x30, x10
    b _strcasecmp

.globl _pm_buf_zero_free_n
.p2align 2
_pm_buf_zero_free_n:
    mov x9, x30
    bl _pm_pro_20m
Lpbzfn_l:
    cbz w20, Lpbzfn_d
    mov x0, x19
    bl _pm_buf_zero_free
    add x19, x19, #24
    sub w20, w20, #1
    b Lpbzfn_l
Lpbzfn_d:
    b _pm_ep_20

.globl _pm_arena_zero_destroy
.p2align 2
_pm_arena_zero_destroy:
    mov x9, x30
    bl _pm_pro_20m
    ldr x0, [x19, #OFF_ARENA_BASE]
    ldr x1, [x19, #OFF_ARENA_CAP]
    cbz x0, Lpazd_d
    cbz x1, Lpazd_d
    bl _pm_zero
Lpazd_d:
    mov x0, x19
    bl _pm_arena_destroy
    b _pm_ep_20

.zerofill __DATA,__bss,Lpm_common_bss,PM_COMMON_BSS_LEN,3

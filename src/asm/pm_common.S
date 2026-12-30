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

.globl _pm_bcs
.p2align 2
_pm_bcs:
    adrp x9, Lpm_common_bss@PAGE
    add x9, x9, Lpm_common_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_buf_append_cstr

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
    b.eq Lphc_yes
    cmp w9, #0x0a
    b.ne Lphc_l
Lphc_yes:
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
    mov w0, #1
    b _pm_ep_22
Lpjtb_no:
    mov w0, #0
    b _pm_ep_22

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
    mov x0, #0
    b _pm_ep_20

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
    mov w0, w1
    bl _pm_sp
    mov x1, x0
    mov x0, x19
    bl _pm_buf_jstr_cstr
    b Lpje_l
Lpje_d:
    b _pm_ep_22

.zerofill __DATA,__bss,Lpm_common_bss,PM_COMMON_BSS_LEN,3

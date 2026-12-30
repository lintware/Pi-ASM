.include "pm_asm_abi.inc"
.include "pm_prov_blob_z.inc"

.equ OFF_CF_INIT, 0
.equ OFF_CF_SETOPT, 8
.equ OFF_CF_SLIST_APP, 16
.equ OFF_CF_PERFORM, 24
.equ OFF_CF_GETINFO, 32
.equ OFF_CF_SLIST_FREE, 40
.equ OFF_CF_CLEANUP, 48
.equ OFF_CF_STATE, 56

.section __TEXT,__const
.p2align 2
Lcurl_opts:
    .word PM_CURLOPT_URL
    .word PM_CURLOPT_HTTPHEADER
    .word PM_CURLOPT_POST
    .word PM_CURLOPT_POSTFIELDS
    .word PM_CURLOPT_POSTFIELDSIZE
    .word PM_CURLOPT_WRITEFUNCTION
    .word PM_CURLOPT_WRITEDATA
    .word PM_CURLOPT_NOPROGRESS
    .word PM_CURLOPT_XFERINFOFUNCTION
    .word PM_CURLOPT_XFERINFODATA
    .word PM_CURLOPT_CONNECTTIMEOUT
    .word PM_CURLOPT_TIMEOUT
    .word PM_CURLOPT_NOSIGNAL
Lty_ch:
    .byte 0x2a, 0x23, 0x3f, 0x5b
.p2align 1
Lty_offs:
    .hword PS_TY_STR, PS_TY_INT, PS_TY_BOOL, PS_TY_ARR

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.p2align 2
l_pstr_ensure:
    adrp x17, Lprov_bss@PAGE
    add x17, x17, Lprov_bss@PAGEOFF
    ldar x16, [x17]
    cmp x16, #2
    b.eq Lpe_done
    mov x16, #PM_PROV_BLOB_RAW_LEN
    adrp x15, Lpm_prov_blob_z@PAGE
    add x15, x15, Lpm_prov_blob_z@PAGEOFF
    mov x14, #PM_PROV_BLOB_Z_LEN
    b _pm_zlib_unpack_once
Lpe_done:
    ret

.p2align 2
l_sp:
    adrp x9, Lprov_bss@PAGE
    add x9, x9, Lprov_bss@PAGEOFF
    add x0, x9, w0, uxtw
    ret

.p2align 2
l_bcs:
    adrp x9, Lprov_bss@PAGE
    add x9, x9, Lprov_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_buf_append_cstr

.p2align 2
l_bcs19:
    mov x0, x19
    b l_bcs

.p2align 2
l_bch19:
    mov x0, x19
    b _pm_buf_append_char

.p2align 2
l_bkv:
    adrp x9, Lprov_bss@PAGE
    add x9, x9, Lprov_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b l_buf_cat_jstr

.p2align 2
l_bkv19:
    mov x0, x19
    b l_bkv

.p2align 2
l_bkvn:
    adrp x9, Lprov_bss@PAGE
    add x9, x9, Lprov_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b l_buf_cat_jstrn

.p2align 2
l_bkvn19:
    mov x0, x19
    b l_bkvn

.p2align 2
l_comma19:
    mov x0, x19
    b l_comma_sep

.p2align 2
l_jog:
    adrp x9, Lprov_bss@PAGE
    add x9, x9, Lprov_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_json_obj_get

.p2align 2
l_jgs:
    adrp x9, Lprov_bss@PAGE
    add x9, x9, Lprov_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_json_get_str

.p2align 2
l_jga:
    adrp x9, Lprov_bss@PAGE
    add x9, x9, Lprov_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b l_jget_append

.p2align 2
l_seq:
    adrp x9, Lprov_bss@PAGE
    add x9, x9, Lprov_bss@PAGEOFF
    add x2, x9, w2, uxtw
    b l_str_eq_c

.p2align 2
l_cstr_next:
    ldrb w9, [x0], #1
    cbnz w9, l_cstr_next
    ret

.p2align 2
l_str_eq_c:
    mov x3, #0
Lsec_l:
    ldrb w4, [x2, x3]
    cbz w4, Lsec_e
    cmp x3, x1
    b.hs Lsec_n
    ldrb w5, [x0, x3]
    cmp w4, w5
    b.ne Lsec_n
    add x3, x3, #1
    b Lsec_l
Lsec_e:
    cmp x3, x1
    cset w0, eq
    ret
Lsec_n:
    mov w0, #0
    ret

.p2align 2
l_ends_with:
    mov x9, x2
Lew_sl:
    ldrb w11, [x9], #1
    cbnz w11, Lew_sl
    sub x9, x9, x2
    sub x9, x9, #1
    cmp x1, x9
    b.lo Lew_no
    sub x11, x1, x9
    add x0, x0, x11
    mov x1, x9
    b l_str_eq_c
Lew_no:
    mov w0, #0
    ret

.p2align 2
l_buf_opt_jstr:
    cbnz x1, Lboj_go
    adrp x1, Lprov_bss@PAGE
    add x1, x1, Lprov_bss@PAGEOFF
    add x1, x1, #PS_EMPTY
    mov x2, #0
Lboj_go:
    b _pm_buf_append_json_str

.p2align 2
l_buf_jstr_cstr:
    cbnz x1, Lbjc_l0
    adrp x1, Lprov_bss@PAGE
    add x1, x1, Lprov_bss@PAGEOFF
    add x1, x1, #PS_EMPTY
Lbjc_l0:
    mov x2, x1
Lbjc_l1:
    ldrb w9, [x2], #1
    cbnz w9, Lbjc_l1
    sub x2, x2, x1
    sub x2, x2, #1
    b _pm_buf_append_json_str

.p2align 2
l_buf_cat_jstr:
    mov x9, x30
    bl _pm_pro_22m
    bl _pm_buf_append_cstr
    mov x0, x19
    mov x1, x21
    bl l_buf_jstr_cstr
    b _pm_ep_22

.p2align 2
l_buf_cat_jstrn:
    mov x9, x30
    bl _pm_pro_22m
    bl _pm_buf_append_cstr
    mov x0, x19
    mov x1, x21
    mov x2, x22
    bl l_buf_opt_jstr
    b _pm_ep_22

.p2align 2
l_comma_sep:
    ldr x9, [x1]
    mov x10, #1
    str x10, [x1]
    cbz x9, Lcs_ret
    mov w1, #0x2c
    b _pm_buf_append_char
Lcs_ret:
    ret

.p2align 2
l_emit_role_txt:
    mov x9, x30
    bl _pm_pro_22m
    bl l_comma_sep
    mov w1, w21
    ldp x2, x3, [x22, #OFF_MSG_TEXT]
    bl l_bkvn19
    mov w1, #0x7d
    bl l_bch19
    b _pm_ep_22

.p2align 2
l_jget_append:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #16
    mov x2, sp
    bl _pm_json_get_str
    cbz w0, Lja_ret
    mov x0, x21
    ldp x1, x2, [sp]
    bl _pm_buf_append
Lja_ret:
    b _pm_ep_22

.p2align 2
l_pick_cfg:
    mov x9, x30
    bl _pm_pro_22m
    cbz x19, Lpc_env
    ldr x9, [x19, x20]
    cbz x9, Lpc_env
    ldrb w10, [x9]
    cbz w10, Lpc_env
    mov x0, x9
    b Lpc_ret
Lpc_env:
    cbz w21, Lpc_def
    mov w0, w21
    bl l_sp
    bl _getenv
    cbz x0, Lpc_def
    ldrb w10, [x0]
    cbnz w10, Lpc_ret
Lpc_def:
    mov w0, w22
    bl l_sp
Lpc_ret:
    b _pm_ep_22

.p2align 2
l_curl_load:
    mov x9, x30
    bl _pm_pro_24
    adrp x19, Lcurl_fns@PAGE
    add x19, x19, Lcurl_fns@PAGEOFF
    add x20, x19, #OFF_CF_STATE
Lcl_spin:
    ldar x0, [x20]
    cmp x0, #2
    b.eq Lcl_ok
    cmp x0, #3
    b.eq Lcl_fail
    cbnz x0, Lcl_wait
    mov x1, #1
    casal x0, x1, [x20]
    cbnz x0, Lcl_spin
    mov w0, #PS_LIBCURL
    bl l_sp
    mov w1, #SYS_RTLD_LAZY
    bl _dlopen
    cbz x0, Lcl_mark_fail
    mov x21, x0
    mov w0, #PS_CURL_SYMS
    bl l_sp
    mov x22, x0
    mov x23, #0
Lcl_dlsym:
    mov x0, x21
    mov x1, x22
    bl _dlsym
    cbz x0, Lcl_mark_fail
    str x0, [x19, x23, lsl #3]
    mov x0, x22
    bl l_cstr_next
    mov x22, x0
    add x23, x23, #1
    cmp x23, #7
    b.lo Lcl_dlsym
    mov x1, #2
    stlr x1, [x20]
Lcl_ok:
    mov w0, #1
    b Lcl_ret
Lcl_wait:
    bl _sched_yield
    b Lcl_spin
Lcl_mark_fail:
    mov x1, #3
    stlr x1, [x20]
Lcl_fail:
    mov w0, #0
Lcl_ret:
    b _pm_ep_24

.p2align 2
l_curl_vcall:
    stp x29, x30, [sp, #-16]!
    mov x9, x0
    mov x0, x1
    mov w1, w2
    sub sp, sp, #16
    str x3, [sp]
    blr x9
    add sp, sp, #16
    ldp x29, x30, [sp], #16
    ret

.globl _pm_prov_emit_tool_schema
.p2align 2
_pm_prov_emit_tool_schema:
l_emit_tool_schema:
    mov x9, x30
    bl _pm_pro_26m
    mov w1, #PS_SC_HEAD
    bl l_bcs19
    cbz x20, Lets_close
    mov w0, #PS_SCHEMA_TBL
    bl l_sp
    mov x21, x0
Lets_find:
    ldrb w9, [x21]
    cbz w9, Lets_close
    mov x0, x20
    mov x1, x21
    bl _strcmp
    mov w22, w0
    mov x0, x21
    bl l_cstr_next
    mov x21, x0
    cbz w22, Lets_props
Lets_skip:
    ldrb w9, [x21]
    cbz w9, Lets_skip1
    mov x0, x21
    bl l_cstr_next
    mov x21, x0
    b Lets_skip
Lets_skip1:
    add x21, x21, #1
    b Lets_find
Lets_props:
    mov x22, x21
    mov w23, #0
Lets_ploop:
    ldrb w24, [x21]
    cbz w24, Lets_pend
    cbz w23, Lets_p0
    mov w1, #0x2c
    bl l_bch19
Lets_p0:
    mov w23, #1
    mov x25, x21
    mov w26, #PS_TY_STR
    adrp x9, Lty_ch@PAGE
    add x9, x9, Lty_ch@PAGEOFF
    mov x10, #0
Lets_tchk:
    ldrb w11, [x9, x10]
    cmp w24, w11
    b.eq Lets_thit
    add x10, x10, #1
    cmp x10, #4
    b.lo Lets_tchk
    b Lets_p_emit
Lets_thit:
    add x25, x21, #1
    adrp x9, Lty_offs@PAGE
    add x9, x9, Lty_offs@PAGEOFF
    ldrh w26, [x9, x10, lsl #1]
Lets_p_emit:
    mov x0, x19
    mov x1, x25
    bl l_buf_jstr_cstr
    mov w1, w26
    bl l_bcs19
    mov x0, x21
    bl l_cstr_next
    mov x21, x0
    b Lets_ploop
Lets_pend:
    mov w1, #0x7d
    bl l_bch19
    mov x21, x22
    mov w23, #0
Lets_rloop:
    ldrb w24, [x21]
    cbz w24, Lets_rend
    cmp w24, #0x2a
    b.ne Lets_rnext
    mov w1, #PS_SC_REQ
    mov w2, #PS_COMMA
    cmp w23, #0
    csel w1, w1, w2, eq
    mov w23, #1
    add x2, x21, #1
    bl l_bkv19
Lets_rnext:
    mov x0, x21
    bl l_cstr_next
    mov x21, x0
    b Lets_rloop
Lets_rend:
    cbz w23, Lets_fin
    mov w1, #0x5d
    bl l_bch19
    b Lets_fin
Lets_close:
    mov w1, #0x7d
    bl l_bch19
Lets_fin:
    mov w1, #0x7d
    bl l_bch19
    b _pm_ep_26

.globl _pm_prov_ensure_slot
.p2align 2
_pm_prov_ensure_slot:
l_prov_ensure_slot:
    mov x9, x30
    bl _pm_pro_20m
    cmp w20, #PROV_MAX_TCS
    b.lo Lpes_ok
    mov w20, #(PROV_MAX_TCS - 1)
Lpes_ok:
    mov w9, w20
    add x10, x9, x9, lsl #2
    add x11, x19, #OFF_PS_SLOTS
    add x11, x11, x10, lsl #4
    ldr x12, [x11, #OFF_PTC_ACT]
    mov w13, w20
    mov x20, x11
    cbnz x12, Lpes_done
    mov x12, #1
    str x12, [x20, #OFF_PTC_ACT]
    add w12, w13, #1
    ldr w13, [x19, #OFF_PS_TCCNT]
    cmp w12, w13
    csel w13, w12, w13, hi
    str w13, [x19, #OFF_PS_TCCNT]
    add x0, x20, #OFF_PTC_ID
    mov x1, #64
    bl _pm_buf_init
    add x0, x20, #OFF_PTC_NAME
    mov x1, #64
    bl _pm_buf_init
    add x0, x20, #OFF_PTC_ARGS
    mov x1, #128
    bl _pm_buf_init
Lpes_done:
    mov x0, x20
    b _pm_ep_20

.p2align 2
l_prov_tu_id_name:
    mov x9, x30
    bl _pm_pro_22m
    mov x0, x19
    mov w1, w21
    bl l_prov_ensure_slot
    mov x22, x0
    mov x0, x20
    mov w1, #PS_ID
    add x2, x22, #OFF_PTC_ID
    bl l_jga
    mov x0, x20
    mov w1, #PS_NAME
    add x2, x22, #OFF_PTC_NAME
    bl l_jga
    mov x0, x22
    b _pm_ep_22

.globl _pm_prov_emit_text
.p2align 2
_pm_prov_emit_text:
l_prov_emit_text:
    cbz x1, Lpet_ret
    cbz x2, Lpet_ret
    mov x9, x30
    bl _pm_pro_22m
    add x0, x19, #OFF_PS_TEXT
    bl _pm_buf_append
    ldr x9, [x19, #OFF_PS_ONDELTA]
    cbz x9, Lpet_done
    mov x0, x20
    mov x1, x21
    ldr x2, [x19, #OFF_PS_DCTX]
    blr x9
Lpet_done:
    b _pm_ep_22
Lpet_ret:
    ret

.globl _pm_prov_set_err_obj
.p2align 2
_pm_prov_set_err_obj:
l_prov_set_err_obj:
    cbz x1, Lpse_no
    ldr w9, [x1, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lpse_no
    mov x9, x30
    bl _pm_pro_20m
    sub sp, sp, #16
    mov w9, #1
    str w9, [x19, #OFF_PS_HASERR]
    mov x0, x20
    mov w1, #PS_MESSAGE
    mov x2, sp
    bl l_jgs
    cbz w0, Lpse_yes
    add x0, x19, #OFF_PS_ERR
    bl _pm_buf_clear
    add x0, x19, #OFF_PS_ERR
    ldp x1, x2, [sp]
    bl _pm_buf_append
Lpse_yes:
    mov w0, #1
    b _pm_ep_20
Lpse_no:
    mov w0, #0
    ret

.p2align 2
l_prov_parse_stop_key:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #16
    mov x0, x20
    mov w1, w21
    mov x2, sp
    bl l_jgs
    cbz w0, Lpsk_ret
    ldp x20, x21, [sp]
    mov w0, #PS_STOP_TBL
    bl l_sp
    mov x22, x0
    mov w23, #0
Lpsk_loop:
    ldrb w10, [x22]
    cbz w10, Lpsk_ret
    mov x0, x20
    mov x1, x21
    mov x2, x22
    bl l_str_eq_c
    cbnz w0, Lpsk_hit
    mov x0, x22
    bl l_cstr_next
    mov x22, x0
    add w23, w23, #1
    b Lpsk_loop
Lpsk_hit:
    mov w0, #PS_STOP_VALS
    bl l_sp
    ldrb w11, [x0, w23, uxtw]
    str w11, [x19, #OFF_PS_STOP]
Lpsk_ret:
    b _pm_ep_24

.p2align 2
l_prov_parse_usage_key:
    cbz x1, Lpuk_ret0
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #16
    mov x0, x20
    mov w1, #PS_USAGE
    bl l_jog
    mov x20, x0
    cbz x20, Lpuk_done
    mov w0, #PS_USAGE_KEYS
    bl l_sp
    mov x21, x0
    mov w0, #PS_USAGE_OFFS
    bl l_sp
    mov x22, x0
    mov x23, #0
Lpuk_loop:
    ldrb w9, [x21]
    cbz w9, Lpuk_done
    mov x0, x20
    mov x1, x21
    mov x2, sp
    bl _pm_json_get_num
    cbz w0, Lpuk_next
    ldr d0, [sp]
    fcvtzu x9, d0
    ldrb w10, [x22, x23]
    add x11, x19, #OFF_PS_USAGE
    str x9, [x11, x10]
Lpuk_next:
    mov x0, x21
    bl l_cstr_next
    mov x21, x0
    add x23, x23, #1
    b Lpuk_loop
Lpuk_done:
    b _pm_ep_24
Lpuk_ret0:
    ret

.p2align 2
l_prov_parse_oai:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #32
    mov x0, x20
    mov w1, #PS_CHOICES
    bl l_jog
    cbz x0, Lpo_usg
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #4
    b.ne Lpo_usg
    ldp x11, x10, [x0, #OFF_JVAL_ARR_ITEMS]
    cbz x10, Lpo_usg
    ldr x22, [x11]
    cbz x22, Lpo_usg
    mov w1, #PS_DELTA
    mov w2, #PS_MESSAGE
    cmp w21, #0
    csel w1, w1, w2, ne
    mov x0, x22
    bl l_jog
    mov x23, x0
    cbz x23, Lpo_fin
    mov w1, #PS_CONTENT
    mov x2, sp
    bl l_jgs
    cbz w0, Lpo_tcs
    mov x0, x19
    ldp x1, x2, [sp]
    bl l_prov_emit_text
Lpo_tcs:
    mov x0, x23
    mov w1, #PS_TCALLS
    bl l_jog
    cbz x0, Lpo_fin
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #4
    b.ne Lpo_fin
    ldp x24, x25, [x0, #OFF_JVAL_ARR_ITEMS]
    mov x26, #0
Lpo_tcloop:
    cmp x26, x25
    b.hs Lpo_fin
    ldr x27, [x24, x26, lsl #3]
    cbz x27, Lpo_tcnext
    cbz w21, Lpo_tc_nsse
    mov w0, #PS_INDEX
    bl l_sp
    mov x1, x0
    mov x0, x27
    add x2, sp, #16
    bl _pm_json_get_num
    mov w1, #0
    cbz w0, Lpo_tcslot
    ldr d0, [sp, #16]
    fcvtzu x1, d0
    b Lpo_tcslot
Lpo_tc_nsse:
    ldr w1, [x19, #OFF_PS_TCCNT]
    cmp w1, #PROV_MAX_TCS
    b.hs Lpo_fin
Lpo_tcslot:
    mov x0, x19
    bl l_prov_ensure_slot
    mov x28, x0
    mov x0, x27
    mov w1, #PS_ID
    add x2, x28, #OFF_PTC_ID
    bl l_jga
    mov x0, x27
    mov w1, #PS_FUNCTION
    bl l_jog
    mov x27, x0
    cbz x27, Lpo_tcnext
    mov w1, #PS_NAME
    add x2, x28, #OFF_PTC_NAME
    bl l_jga
    mov x0, x27
    mov w1, #PS_ARGS
    add x2, x28, #OFF_PTC_ARGS
    bl l_jga
Lpo_tcnext:
    add x26, x26, #1
    b Lpo_tcloop
Lpo_fin:
    mov x0, x19
    mov x1, x22
    mov w2, #PS_FIN_RSN
    bl l_prov_parse_stop_key
Lpo_usg:
    mov x0, x19
    mov x1, x20
    bl l_prov_parse_usage_key
    b _pm_ep_28

.p2align 2
l_prov_handle_sse:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #16
    ldp x21, x22, [x20, #OFF_SSEV_DATA]
    cbz x21, Lhs_done
    cbz x22, Lhs_done
    ldr w9, [x19, #OFF_PS_SSECNT]
    add w9, w9, #1
    str w9, [x19, #OFF_PS_SSECNT]
    mov x0, x21
    mov x1, x22
    mov w2, #PS_DONE
    bl l_seq
    cbnz w0, Lhs_done
    add x0, x19, #OFF_PS_ARENA
    bl _pm_arena_reset
    add x0, x19, #OFF_PS_ARENA
    mov x1, x21
    mov x2, x22
    mov x3, #0
    bl _pm_json_parse
    cbz x0, Lhs_done
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lhs_done
    mov x23, x0
    ldr w9, [x19, #OFF_PS_KIND]
    cmp w9, #3
    b.lo Lhs_std_k
    mov x0, x19
    mov x1, x23
    mov x2, x20
    bl _pm_proto_handle_sse
    b Lhs_done
Lhs_std_k:
    cmp w9, #1
    b.ne Lhs_oai
    mov w1, #PS_TYPE
    mov x2, sp
    bl l_jgs
    cbnz w0, Lhs_a_evok
    ldr x24, [x20, #OFF_SSEV_EVENT]
    cbz x24, Lhs_done
    mov x0, x24
    bl _strlen
    mov x25, x0
    b Lhs_a_disp
Lhs_a_evok:
    ldp x24, x25, [sp]
Lhs_a_disp:
    mov x0, x24
    mov x1, x25
    mov w2, #PS_MSG_START
    bl l_seq
    cbz w0, Lhs_a_cbs
    mov x0, x23
    mov w1, #PS_MESSAGE
    bl l_jog
    mov x1, x0
    mov x0, x19
    bl l_prov_parse_usage_key
    b Lhs_done
Lhs_a_cbs:
    mov x0, x24
    mov x1, x25
    mov w2, #PS_CB_START
    bl l_seq
    cbz w0, Lhs_a_cbd
    mov x0, x23
    mov w1, #PS_CBLOCK
    bl l_jog
    mov x26, x0
    cbz x26, Lhs_a_cbs_notu
    mov w1, #PS_TYPE
    mov x2, sp
    bl l_jgs
    cbz w0, Lhs_a_cbs_notu
    ldp x0, x1, [sp]
    mov w2, #PS_TOOL_USE
    bl l_seq
    cbz w0, Lhs_a_cbs_notu
    ldr w27, [x19, #OFF_PS_TCCNT]
    cmp w27, #PROV_MAX_TCS
    b.hs Lhs_a_cbs_notu
    str w27, [x19, #OFF_PS_ACTTC]
    mov x0, x19
    mov x1, x26
    mov w2, w27
    bl l_prov_tu_id_name
    b Lhs_done
Lhs_a_cbs_notu:
    mov w9, #-1
    str w9, [x19, #OFF_PS_ACTTC]
    b Lhs_done
Lhs_a_cbd:
    mov x0, x24
    mov x1, x25
    mov w2, #PS_CB_DELTA
    bl l_seq
    cbz w0, Lhs_a_cbstop
    mov x0, x23
    mov w1, #PS_DELTA
    bl l_jog
    mov x26, x0
    cbz x26, Lhs_done
    mov w1, #PS_TYPE
    mov x2, sp
    bl l_jgs
    cbz w0, Lhs_done
    ldp x27, x28, [sp]
    mov x0, x27
    mov x1, x28
    mov w2, #PS_TXT_DELTA
    bl l_seq
    cbz w0, Lhs_a_cbd_json
    mov x0, x26
    mov w1, #PS_TEXT
    mov x2, sp
    bl l_jgs
    cbz w0, Lhs_done
    mov x0, x19
    ldp x1, x2, [sp]
    bl l_prov_emit_text
    b Lhs_done
Lhs_a_cbd_json:
    mov x0, x27
    mov x1, x28
    mov w2, #PS_INJ_DELTA
    bl l_seq
    cbz w0, Lhs_done
    ldr w9, [x19, #OFF_PS_ACTTC]
    cmp w9, #PROV_MAX_TCS
    b.hs Lhs_done
    add x10, x9, x9, lsl #2
    add x2, x19, #OFF_PS_SLOTS
    add x2, x2, x10, lsl #4
    add x2, x2, #OFF_PTC_ARGS
    mov x0, x26
    mov w1, #PS_PART_JSON
    bl l_jga
    b Lhs_done
Lhs_a_cbstop:
    mov x0, x24
    mov x1, x25
    mov w2, #PS_CB_STOP
    bl l_seq
    cbz w0, Lhs_a_md
    mov w9, #-1
    str w9, [x19, #OFF_PS_ACTTC]
    b Lhs_done
Lhs_a_md:
    mov x0, x24
    mov x1, x25
    mov w2, #PS_MSG_DELTA
    bl l_seq
    cbz w0, Lhs_a_err
    mov x0, x23
    mov w1, #PS_DELTA
    bl l_jog
    cbz x0, Lhs_a_md_usg
    mov x1, x0
    mov x0, x19
    mov w2, #PS_STOP_RSN
    bl l_prov_parse_stop_key
Lhs_a_md_usg:
    mov x0, x19
    mov x1, x23
    bl l_prov_parse_usage_key
    b Lhs_done
Lhs_a_err:
    mov x0, x24
    mov x1, x25
    mov w2, #PS_ERROR
    bl l_seq
    cbz w0, Lhs_done
    mov w9, #1
    str w9, [x19, #OFF_PS_HASERR]
    mov x0, x23
    mov w1, #PS_ERROR
    bl l_jog
    mov x1, x0
    mov x0, x19
    bl l_prov_set_err_obj
    b Lhs_done
Lhs_oai:
    mov x0, x23
    mov w1, #PS_ERROR
    bl l_jog
    mov x1, x0
    mov x0, x19
    bl l_prov_set_err_obj
    mov x0, x19
    mov x1, x23
    mov w2, #1
    bl l_prov_parse_oai
Lhs_done:
    b _pm_ep_28

.p2align 2
l_prov_parse_non_sse:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #16
    ldp x20, x21, [x19, #OFF_PS_RAW]
    cbz x20, Lpns_done
    cbz x21, Lpns_done
    add x0, x19, #OFF_PS_ARENA
    bl _pm_arena_reset
    add x0, x19, #OFF_PS_ARENA
    mov x1, x20
    mov x2, x21
    mov x3, #0
    bl _pm_json_parse
    cbz x0, Lpns_done
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lpns_done
    mov x22, x0
    mov w1, #PS_ERROR
    bl l_jog
    mov x1, x0
    mov x0, x19
    bl l_prov_set_err_obj
    cbnz w0, Lpns_done
    ldr w9, [x19, #OFF_PS_KIND]
    cmp w9, #1
    b.eq Lpns_anth
    mov x0, x19
    mov x1, x22
    mov w2, #0
    bl l_prov_parse_oai
    b Lpns_done
Lpns_anth:
    mov x0, x22
    mov w1, #PS_CONTENT
    bl l_jog
    cbz x0, Lpns_a_sr
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #4
    b.ne Lpns_a_sr
    ldp x23, x24, [x0, #OFF_JVAL_ARR_ITEMS]
    mov x25, #0
Lpns_a_loop:
    cmp x25, x24
    b.hs Lpns_a_sr
    ldr x26, [x23, x25, lsl #3]
    cbz x26, Lpns_a_next
    mov x0, x26
    mov w1, #PS_TYPE
    mov x2, sp
    bl l_jgs
    cbz w0, Lpns_a_next
    ldp x27, x28, [sp]
    mov x0, x27
    mov x1, x28
    mov w2, #PS_TEXT
    bl l_seq
    cbz w0, Lpns_a_tu
    mov x0, x26
    mov w1, #PS_TEXT
    mov x2, sp
    bl l_jgs
    cbz w0, Lpns_a_next
    mov x0, x19
    ldp x1, x2, [sp]
    bl l_prov_emit_text
    b Lpns_a_next
Lpns_a_tu:
    mov x0, x27
    mov x1, x28
    mov w2, #PS_TOOL_USE
    bl l_seq
    cbz w0, Lpns_a_next
    ldr w2, [x19, #OFF_PS_TCCNT]
    cmp w2, #PROV_MAX_TCS
    b.hs Lpns_a_next
    mov x0, x19
    mov x1, x26
    bl l_prov_tu_id_name
    mov x27, x0
    mov x0, x26
    mov w1, #PS_INPUT
    bl l_jog
    cbz x0, Lpns_a_next
    add x1, x27, #OFF_PTC_ARGS
    bl _pm_json_stringify
Lpns_a_next:
    add x25, x25, #1
    b Lpns_a_loop
Lpns_a_sr:
    mov x0, x19
    mov x1, x22
    mov w2, #PS_STOP_RSN
    bl l_prov_parse_stop_key
    mov x0, x19
    mov x1, x22
    bl l_prov_parse_usage_key
Lpns_done:
    b _pm_ep_28

.p2align 2
l_curl_prog_cb:
    cbz x0, Lcp_ok
    ldr x1, [x0, #OFF_PS_SIG]
    cbz x1, Lcp_ok
    ldarb w0, [x1]
    cmp w0, #0
    cset w0, ne
    ret
Lcp_ok:
    mov w0, #0
    ret

.p2align 2
l_curl_write_cb:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #1536
    mul x20, x20, x21
    mov x21, x22
    ldr x9, [x21, #OFF_PS_SIG]
    cbz x9, Lcw_noab
    ldarb w10, [x9]
    cbnz w10, Lcw_abort
Lcw_noab:
    cbz x20, Lcw_ret
    ldr x9, [x21, #(OFF_PS_RAW + OFF_BUF_LEN)]
    movz x10, #0x40, lsl #16
    cmp x9, x10
    b.hs Lcw_sse
    add x0, x21, #OFF_PS_RAW
    mov x1, x19
    mov x2, x20
    bl _pm_buf_append
Lcw_sse:
    ldr w9, [x21, #OFF_PS_KIND]
    cmp w9, #8
    b.ne Lcw_sse_go
    mov x0, x21
    mov x1, x19
    mov x2, x20
    bl _pm_proto_feed_bedrock
    b Lcw_ret
Lcw_sse_go:
    mov x22, #0
Lcw_slice:
    cmp x22, x20
    b.hs Lcw_ret
    sub x23, x20, x22
    cmp x23, #256
    mov x9, #256
    csel x23, x23, x9, ls
    add x0, x21, #OFF_PS_SSE
    add x1, x19, x22
    mov x2, x23
    mov x3, sp
    mov x4, #64
    bl _pm_sse_push
    mov x24, x0
    mov x25, #0
Lcw_evloop:
    cmp x25, x24
    b.hs Lcw_next
    add x9, x25, x25, lsl #1
    add x26, sp, x9, lsl #3
    mov x0, x21
    mov x1, x26
    bl l_prov_handle_sse
    mov x0, x26
    bl _pm_sse_event_free
    add x25, x25, #1
    b Lcw_evloop
Lcw_next:
    add x22, x22, x23
    b Lcw_slice
Lcw_abort:
    mov x0, #0
    b Lcw_out
Lcw_ret:
    mov x0, x20
Lcw_out:
    b _pm_ep_26

.p2align 2
l_prov_append_tools:
    mov x9, x30
    bl _pm_pro_24m
    cbz x21, Lpat_done
    mov w9, #OFF_TREG_COUNT
    ldr x22, [x21, x9]
    cbz x22, Lpat_done
    mov w1, #PS_J_TOOLS
    bl l_bcs19
    mov x23, #0
Lpat_loop:
    cmp x23, x22
    b.hs Lpat_end
    cbz x23, Lpat_noc
    mov w1, #0x2c
    bl l_bch19
Lpat_noc:
    add x24, x21, #OFF_TREG_TOOLS
    add x24, x24, x23, lsl #7
    mov w1, #PS_J_AN_T0
    mov w2, #PS_J_OA_T0
    cmp w20, #1
    csel w1, w1, w2, eq
    ldr x2, [x24, #OFF_TDEF_NAME]
    bl l_bkv19
    ldr x2, [x24, #OFF_TDEF_DESC]
    ldr x3, [x24, #OFF_TDEF_NAME]
    cmp x2, #0
    csel x2, x2, x3, ne
    mov w1, #PS_J_DESC
    bl l_bkv19
    mov w1, #PS_J_INSCH
    mov w2, #PS_J_PARAMS
    cmp w20, #1
    csel w1, w1, w2, eq
    bl l_bcs19
    mov x0, x19
    ldr x1, [x24, #OFF_TDEF_NAME]
    bl l_emit_tool_schema
    mov w1, #PS_J_CC
    mov w2, #(PS_J_CC + 1)
    cmp w20, #1
    csel w1, w2, w1, eq
    bl l_bcs19
    add x23, x23, #1
    b Lpat_loop
Lpat_end:
    mov w1, #0x5d
    bl l_bch19
Lpat_done:
    b _pm_ep_24

.globl _pm_prov_append_raw_json
.p2align 2
_pm_prov_append_raw_json:
l_prov_append_raw_json_obj:
    cbz x1, Lparj_empty
    cbz x2, Lparj_empty
    mov x9, #0
Lparj_ws:
    cmp x9, x2
    b.hs Lparj_empty
    ldrb w10, [x1, x9]
    cmp w10, #0x20
    b.eq Lparj_wsi
    cmp w10, #0x09
    b.eq Lparj_wsi
    cmp w10, #0x0a
    b.eq Lparj_wsi
    cmp w10, #0x0d
    b.ne Lparj_chk
Lparj_wsi:
    add x9, x9, #1
    b Lparj_ws
Lparj_chk:
    cmp w10, #0x7b
    b.eq Lparj_ok
    cmp w10, #0x5b
    b.ne Lparj_empty
Lparj_ok:
    b _pm_buf_append
Lparj_empty:
    mov w1, #PS_EOBJ
    b l_bcs

.p2align 2
.equ IMAGE_MAX, 0x300000
.equ IMAGE_OPEN_FLAGS, 0x104
l_emit_image:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #160
    mov x24, #0
    mov x0, x22
    mov w1, #IMAGE_OPEN_FLAGS
    bl _open
    tbnz w0, #31, Limg_fail
    mov w22, w0
    mov x1, sp
    bl _fstat
    cbnz w0, Limg_close
    ldrh w9, [sp, #OFF_STAT_MODE]
    and w9, w9, #0xf000
    cmp w9, #8, lsl #12
    b.ne Limg_close
    ldr x23, [sp, #OFF_STAT_SIZE]
    cmp x23, #8
    b.lo Limg_close
    cmp x23, #IMAGE_MAX
    b.hi Limg_close
    add x0, x23, x23, lsl #1
    add x0, x0, #8
    bl _malloc
    mov x24, x0
    cbz x0, Limg_close
    mov w0, w22
    mov x1, x24
    add x2, x23, #1
    bl _read
    cmp x0, x23
    b.ne Limg_close
    mov w0, w22
    bl _close
    ldr x9, [x24]
    mov x10, #0x5089
    movk x10, #0x474e, lsl #16
    movk x10, #0x0a0d, lsl #32
    movk x10, #0x0a1a, lsl #48
    mov w25, #PS_PNG
    cmp x9, x10
    b.eq Limg_valid
    and w9, w9, #0xffffff
    mov w10, #0xd8ff
    movk w10, #0xff, lsl #16
    cmp w9, w10
    b.ne Limg_free
    mov w25, #PS_JPEG
Limg_valid:
    mov w1, #PS_J_R_UARR
    bl l_bcs19
    mov w1, #PS_J_BLK_TXT
    ldp x2, x3, [x21, #OFF_MSG_TEXT]
    bl l_bkvn19
    mov w1, #PS_IMAGE_A
    mov w9, #PS_IMAGE_O
    cmp w20, #1
    csel w1, w1, w9, eq
    bl l_bcs19
    mov w1, w25
    bl l_bcs19
    mov w1, #PS_IMAGE_DATA
    mov w9, #PS_IMAGE_URI
    cmp w20, #1
    csel w1, w1, w9, eq
    bl l_bcs19
    mov w0, #PS_BASE64
    bl l_sp
    mov x9, x24
    add x10, x24, x23
    str wzr, [x10]
    add x1, x10, #4
    mov x11, x1
Limg_encode:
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
    b.lo Limg_encode
    b.eq Limg_append
    mov w12, #61
    strb w12, [x11, #-1]
    sub x9, x9, #1
    cmp x9, x10
    b.eq Limg_append
    strb w12, [x11, #-2]
Limg_append:
    sub x2, x11, x1
    mov x0, x19
    bl _pm_buf_append
    mov w1, #PS_IMAGE_END
    bl l_bcs19
    mov x0, x24
    bl _free
    mov w0, #0
    b _pm_ep_28
Limg_close:
    mov w0, w22
    bl _close
Limg_free:
    mov x0, x24
    bl _free
Limg_fail:
    mov w0, #1
    b _pm_ep_28

.p2align 2
l_prov_build_body:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #64
    mov x23, x4
    mov x24, x5
    mov w25, w6
    mov w1, #PS_J_MODEL
    mov x2, x24
    bl l_bkv19
    mov w1, #PS_J_MAXTOK
    bl l_bcs19
    mov x0, x19
    mov w1, w25
    bl _pm_buf_append_u64
    mov w1, #PS_J_STREAM
    bl l_bcs19
    mov x24, #0
    mov w0, #PS_IMAGE_ENV
    bl l_sp
    bl _getenv
    cbz x0, Lpbb_ready
    ldrb w9, [x0]
    cbz w9, Lpbb_ready
    str x0, [sp, #56]
    mov x9, x23
    mov x10, #SZ_PM_MSG
Lpbb_latest:
    cbz x9, Lpbb_ready
    sub x9, x9, #1
    madd x11, x9, x10, x22
    ldr w12, [x11, #OFF_MSG_ROLE]
    cmp w12, #1
    b.ne Lpbb_latest
    mov x24, x11
Lpbb_ready:
    cmp w20, #1
    b.ne Lpbb_oai_hdr
    mov x0, sp
    mov x1, #128
    bl _pm_buf_init
    cbz x21, Lpbb_asys_loop0
    ldr x26, [x21, #OFF_PCFG_SYS]
    cbz x26, Lpbb_asys_loop0
    ldrb w9, [x26]
    cbz w9, Lpbb_asys_loop0
    mov x0, sp
    mov x1, x26
    bl _pm_buf_append_cstr
Lpbb_asys_loop0:
    mov x26, #0
Lpbb_asys_loop:
    cmp x26, x23
    b.hs Lpbb_asys_emit
    mov x9, #SZ_PM_MSG
    madd x27, x26, x9, x22
    ldr w10, [x27, #OFF_MSG_ROLE]
    cbnz w10, Lpbb_asys_next
    ldp x28, x11, [x27, #OFF_MSG_TEXT]
    cbz x28, Lpbb_asys_next
    cbz x11, Lpbb_asys_next
    ldr x12, [sp, #OFF_BUF_LEN]
    cbz x12, Lpbb_asys_app
    cmp x12, x11
    b.ne Lpbb_asys_nl
    ldr x0, [sp, #OFF_BUF_DATA]
    mov x1, x28
    mov x2, x11
    bl _memcmp
    cbz w0, Lpbb_asys_next
Lpbb_asys_nl:
    mov x0, sp
    mov w1, #PS_NL2
    bl l_bcs
Lpbb_asys_app:
    mov x0, sp
    ldp x1, x2, [x27, #OFF_MSG_TEXT]
    bl _pm_buf_append
Lpbb_asys_next:
    add x26, x26, #1
    b Lpbb_asys_loop
Lpbb_asys_emit:
    ldp x2, x3, [sp]
    cbz x3, Lpbb_asys_free
    mov w1, #PS_J_SYSTEM
    bl l_bkvn19
Lpbb_asys_free:
    mov x0, sp
    bl _pm_buf_free
    mov x2, #0
    cbz x21, Lpbb_atools
    ldr x2, [x21, #OFF_PCFG_TOOLS]
Lpbb_atools:
    mov x0, x19
    mov w1, #1
    bl l_prov_append_tools
    mov w1, #PS_J_MSGS
    bl l_bcs19
    mov x26, #0
    str xzr, [sp, #32]
Lpbb_a_mloop:
    cmp x26, x23
    b.hs Lpbb_end
    mov x9, #SZ_PM_MSG
    madd x27, x26, x9, x22
    ldr w10, [x27, #OFF_MSG_ROLE]
    cmp w10, #1
    b.eq Lpbb_a_user
    cmp w10, #2
    b.eq Lpbb_a_asst
    cmp w10, #3
    b.eq Lpbb_a_tr
    add x26, x26, #1
    b Lpbb_a_mloop
Lpbb_a_user:
    cmp x27, x24
    b.eq Lpbb_image
    mov x0, x19
    add x1, sp, #32
    mov w2, #PS_J_R_USER
    mov x3, x27
    bl l_emit_role_txt
    add x26, x26, #1
    b Lpbb_a_mloop
Lpbb_a_asst:
    ldr x28, [x27, #OFF_MSG_TC_CNT]
    cbnz x28, Lpbb_a_atc
    mov x0, x19
    add x1, sp, #32
    mov w2, #PS_J_R_ASST
    mov x3, x27
    bl l_emit_role_txt
    add x26, x26, #1
    b Lpbb_a_mloop
Lpbb_a_atc:
    add x1, sp, #32
    bl l_comma19
    mov w1, #PS_J_R_AARR
    bl l_bcs19
    str xzr, [sp, #40]
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    cbz x2, Lpbb_a_tcl0
    cbz x3, Lpbb_a_tcl0
    mov x0, x19
    add x1, sp, #40
    mov w2, #PS_J_BLK_TXT
    mov x3, x27
    bl l_emit_role_txt
Lpbb_a_tcl0:
    mov x25, #0
Lpbb_a_tcl:
    cmp x25, x28
    b.hs Lpbb_a_atce
    add x1, sp, #40
    bl l_comma19
    ldr x10, [x27, #OFF_MSG_TCS]
    add x10, x10, x25, lsl #5
    str x10, [sp, #48]
    mov w1, #PS_J_BLK_TU
    ldr x2, [x10, #OFF_TC_ID]
    bl l_bkv19
    ldr x10, [sp, #48]
    mov w1, #PS_J_K_NAME
    ldr x2, [x10, #OFF_TC_NAME]
    bl l_bkv19
    mov w1, #PS_J_K_INPUT
    bl l_bcs19
    ldr x10, [sp, #48]
    mov x0, x19
    ldp x1, x2, [x10, #OFF_TC_ARGS]
    bl l_prov_append_raw_json_obj
    mov w1, #0x7d
    bl l_bch19
    add x25, x25, #1
    b Lpbb_a_tcl
Lpbb_a_atce:
    mov w1, #PS_J_ARR_END
    bl l_bcs19
    add x26, x26, #1
    b Lpbb_a_mloop
Lpbb_a_tr:
    add x1, sp, #32
    bl l_comma19
    mov w1, #PS_J_R_UARR
    bl l_bcs19
    str xzr, [sp, #40]
Lpbb_a_trl:
    cmp x26, x23
    b.hs Lpbb_a_tre
    mov x9, #SZ_PM_MSG
    madd x27, x26, x9, x22
    ldr w10, [x27, #OFF_MSG_ROLE]
    cmp w10, #3
    b.ne Lpbb_a_tre
    add x1, sp, #40
    bl l_comma19
    mov w1, #PS_J_BLK_TR
    ldr x2, [x27, #OFF_MSG_TCID]
    bl l_bkv19
    mov w1, #PS_J_K_CONT
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl l_bkvn19
    mov w1, #PS_J_K_ISERR
    bl l_bcs19
    ldrb w9, [x27, #OFF_MSG_IS_ERR]
    mov w1, #PS_TRUE
    mov w2, #PS_FALSE
    cmp w9, #0
    csel w1, w1, w2, ne
    bl l_bcs19
    mov w1, #0x7d
    bl l_bch19
    add x26, x26, #1
    b Lpbb_a_trl
Lpbb_a_tre:
    mov w1, #PS_J_ARR_END
    bl l_bcs19
    b Lpbb_a_mloop
Lpbb_oai_hdr:
    mov x2, #0
    cbz x21, Lpbb_otools
    ldr x2, [x21, #OFF_PCFG_TOOLS]
Lpbb_otools:
    mov x0, x19
    mov w1, #2
    bl l_prov_append_tools
    mov w1, #PS_J_MSGS
    bl l_bcs19
    mov x26, #0
    mov x25, #0
Lpbb_o_chk:
    cmp x26, x23
    b.hs Lpbb_o_sysemit
    mov x9, #SZ_PM_MSG
    madd x27, x26, x9, x22
    ldr w10, [x27, #OFF_MSG_ROLE]
    cbnz w10, Lpbb_o_chkn
    ldr x11, [x27, #OFF_MSG_TEXT_LEN]
    cbz x11, Lpbb_o_chkn
    mov x25, #1
    b Lpbb_o_sysemit
Lpbb_o_chkn:
    add x26, x26, #1
    b Lpbb_o_chk
Lpbb_o_sysemit:
    str xzr, [sp, #32]
    cbnz x25, Lpbb_o_ml0
    cbz x21, Lpbb_o_ml0
    ldr x28, [x21, #OFF_PCFG_SYS]
    cbz x28, Lpbb_o_ml0
    ldrb w9, [x28]
    cbz w9, Lpbb_o_ml0
    mov w1, #PS_J_R_SYS
    mov x2, x28
    bl l_bkv19
    mov w1, #0x7d
    bl l_bch19
    mov x9, #1
    str x9, [sp, #32]
Lpbb_o_ml0:
    mov x26, #0
Lpbb_o_mloop:
    cmp x26, x23
    b.hs Lpbb_end
    mov x9, #SZ_PM_MSG
    madd x27, x26, x9, x22
    ldr w10, [x27, #OFF_MSG_ROLE]
    cbz w10, Lpbb_o_sys
    cmp w10, #1
    b.eq Lpbb_o_user
    cmp w10, #2
    b.eq Lpbb_o_asst
    cmp w10, #3
    b.eq Lpbb_o_tool
    b Lpbb_o_mnext
Lpbb_o_sys:
    ldr x11, [x27, #OFF_MSG_TEXT_LEN]
    cbz x11, Lpbb_o_mnext
    mov w2, #PS_J_R_SYS
    b Lpbb_o_rtxt
Lpbb_o_user:
    cmp x27, x24
    b.eq Lpbb_image
    mov w2, #PS_J_R_USER
Lpbb_o_rtxt:
    mov x0, x19
    add x1, sp, #32
    mov x3, x27
    bl l_emit_role_txt
    b Lpbb_o_mnext
Lpbb_o_asst:
    add x1, sp, #32
    bl l_comma19
    mov w1, #PS_J_R_ASST
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl l_bkvn19
    ldr x28, [x27, #OFF_MSG_TC_CNT]
    cbz x28, Lpbb_o_aend
    mov w1, #PS_J_K_TCS
    bl l_bcs19
    mov x25, #0
Lpbb_o_tcl:
    cmp x25, x28
    b.hs Lpbb_o_tce
    cbz x25, Lpbb_o_tc0
    mov w1, #0x2c
    bl l_bch19
Lpbb_o_tc0:
    ldr x10, [x27, #OFF_MSG_TCS]
    add x10, x10, x25, lsl #5
    str x10, [sp, #48]
    mov w1, #PS_J_OA_TC0
    ldr x2, [x10, #OFF_TC_ID]
    bl l_bkv19
    ldr x10, [sp, #48]
    mov w1, #PS_J_OA_TCFN
    ldr x2, [x10, #OFF_TC_NAME]
    bl l_bkv19
    ldr x10, [sp, #48]
    ldp x2, x3, [x10, #OFF_TC_ARGS]
    cbz x2, Lpbb_o_argdef
    cbnz x3, Lpbb_o_argok
Lpbb_o_argdef:
    mov w0, #PS_EOBJ
    bl l_sp
    mov x2, x0
    mov x3, #2
Lpbb_o_argok:
    mov w1, #PS_J_OA_TCARG
    bl l_bkvn19
    mov w1, #PS_J_CC
    bl l_bcs19
    add x25, x25, #1
    b Lpbb_o_tcl
Lpbb_o_tce:
    mov w1, #0x5d
    bl l_bch19
Lpbb_o_aend:
    mov w1, #0x7d
    bl l_bch19
    b Lpbb_o_mnext
Lpbb_o_tool:
    add x1, sp, #32
    bl l_comma19
    mov w1, #PS_J_R_TOOL
    ldr x2, [x27, #OFF_MSG_TCID]
    bl l_bkv19
    mov w1, #PS_J_K_CONT
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl l_bkvn19
    b Lpbb_o_aend
Lpbb_o_mnext:
    add x26, x26, #1
    b Lpbb_o_mloop
Lpbb_image:
    add x1, sp, #32
    bl l_comma19
    mov x0, x19
    mov w1, w20
    mov x2, x27
    ldr x3, [sp, #56]
    bl l_emit_image
    cbnz w0, Lpbb_return
    cmp w20, #1
    b.ne Lpbb_o_mnext
    add x26, x26, #1
    b Lpbb_a_mloop
Lpbb_end:
    mov w1, #PS_J_ARR_END
    bl l_bcs19
    mov w0, #0
Lpbb_return:
    b _pm_ep_28

.p2align 2
l_prov_state_destroy:
    cbz x0, Lpsd_ret
    mov x9, x30
    bl _pm_pro_22m
    mov x20, #0
Lpsd_sloop:
    cmp x20, #PROV_MAX_TCS
    b.hs Lpsd_bufs
    add x9, x20, x20, lsl #2
    add x21, x19, #OFF_PS_SLOTS
    add x21, x21, x9, lsl #4
    ldr x10, [x21, #OFF_PTC_ACT]
    cbz x10, Lpsd_snext
    add x0, x21, #OFF_PTC_ID
    bl _pm_buf_free
    add x0, x21, #OFF_PTC_NAME
    bl _pm_buf_free
    add x0, x21, #OFF_PTC_ARGS
    bl _pm_buf_free
Lpsd_snext:
    add x20, x20, #1
    b Lpsd_sloop
Lpsd_bufs:
    add x0, x19, #OFF_PS_SSE
    bl _pm_sse_free
    add x0, x19, #OFF_PS_ARENA
    bl _pm_arena_destroy
    add x0, x19, #OFF_PS_TEXT
    bl _pm_buf_free
    add x0, x19, #OFF_PS_RAW
    bl _pm_buf_free
    add x0, x19, #OFF_PS_ERR
    bl _pm_buf_free
    mov x0, x19
    bl _free
    b _pm_ep_22
Lpsd_ret:
    ret

.p2align 2
l_prov_make_err:
    mov x9, x30
    bl _pm_pro_20m
    mov x8, x19
    mov w0, #PS_EMPTY
    bl l_sp
    mov w1, #3
    bl _pm_msg_assistant
    mov x0, x20
    bl _strdup
    str x0, [x19, #OFF_MSG_ERRMSG]
    b _pm_ep_20

.p2align 2
l_is_opencode_req:
    mov x9, x30
    bl _pm_pro_20m
    cbz x19, Lior_prov
    mov w0, #PS_OC_HOST
    bl l_sp
    mov x1, x0
    mov x0, x19
    bl _strstr
    cbnz x0, Lior_yes
Lior_prov:
    cbz x20, Lior_no
    ldr x19, [x20, #OFF_PCFG_PNAME]
    cbz x19, Lior_no
    mov w0, #PS_OC_HOST
    bl l_sp
    mov x1, x0
    mov x0, x19
    mov x2, #8
    bl _strncmp
    cbz w0, Lior_yes
Lior_no:
    mov w0, #0
    b _pm_ep_20
Lior_yes:
    mov w0, #1
    b _pm_ep_20

.p2align 2
l_oc_session_hdr:
    adrp x17, Lprov_oc_sid@PAGE
    add x17, x17, Lprov_oc_sid@PAGEOFF
    ldar x16, [x17]
    cmp x16, #2
    b.ne Losh_init
    add x0, x17, #8
    ret
Losh_init:
    mov x9, x30
    bl _pm_pro_22
    sub sp, sp, #32
    adrp x19, Lprov_oc_sid@PAGE
    add x19, x19, Lprov_oc_sid@PAGEOFF
Losh_spin:
    ldar x0, [x19]
    cmp x0, #2
    b.eq Losh_done
    cbnz x0, Losh_wait
    mov x1, #1
    casal x0, x1, [x19]
    cbnz x0, Losh_spin
    bl _pm_now_ms
    mov x20, x0
    bl _arc4random
    mov w21, w0
    bl _arc4random
    mov w22, w0
    stp x20, x21, [sp, #0]
    str x22, [sp, #16]
    mov w0, #PS_HDR_OCSID
    bl l_sp
    mov x2, x0
    add x0, x19, #8
    mov x1, #64
    bl _snprintf
    mov x1, #2
    stlr x1, [x19]
    b Losh_done
Losh_wait:
    bl _sched_yield
    b Losh_spin
Losh_done:
    add x0, x19, #8
    b _pm_ep_22

.p2align 2
l_prov_err_ps:
    mov x9, x30
    bl _pm_pro_20
    bl l_sp
    mov x1, x0
    mov x0, x19
    bl l_prov_make_err
    b _pm_ep_20

.globl _pm_provider_detect
.p2align 2
_pm_provider_detect:
    mov x9, x30
    bl _pm_pro_20m
    bl l_pstr_ensure
    cbz x19, Lpd_env
    ldr w0, [x19, #OFF_PCFG_KIND]
    cbnz w0, Lpd_ret
    ldr x20, [x19, #OFF_PCFG_URL]
    cbz x20, Lpd_model
    ldrb w9, [x20]
    cbz w9, Lpd_model
    mov w0, #PS_ANTH
    bl l_sp
    mov x1, x0
    mov x0, x20
    bl _strstr
    cmp x0, #0
    mov w1, #1
    mov w2, #2
    csel w0, w1, w2, ne
    b Lpd_ret
Lpd_model:
    ldr x20, [x19, #OFF_PCFG_MODEL]
    cbz x20, Lpd_env
    ldrb w9, [x20]
    cbz w9, Lpd_env
    mov w0, #PS_CLAUDE
    bl l_sp
    mov x1, x0
    mov x0, x20
    mov x2, #6
    bl _strncmp
    cmp w0, #0
    mov w1, #1
    mov w2, #2
    csel w0, w1, w2, eq
    b Lpd_ret
Lpd_env:
    mov w0, #PS_ENV_AURL
    bl l_sp
    mov x19, x0
    mov w20, #0
Lpd_eloop:
    ldrb w9, [x19]
    cbz w9, Lpd_anth
    mov x0, x19
    bl _getenv
    cbz x0, Lpd_enext
    ldrb w9, [x0]
    cbz w9, Lpd_enext
    and w0, w20, #1
    add w0, w0, #1
    b Lpd_ret
Lpd_enext:
    mov x0, x19
    bl l_cstr_next
    mov x19, x0
    add w20, w20, #1
    b Lpd_eloop
Lpd_anth:
    mov w0, #1
Lpd_ret:
    b _pm_ep_20

.p2align 2
l_http_write_cb:
    mov x9, x30
    bl _pm_pro_20m
    mul x20, x20, x2
    mov x0, x3
    mov x1, x19
    mov x2, x20
    bl _pm_buf_append
    mov x0, x20
    b _pm_ep_20

.globl _pm_prov_http_post
.p2align 2
_pm_prov_http_post:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #64
    mov x23, x4
    mov x24, x5
    bl l_pstr_ensure
    bl l_curl_load
    cbz w0, Lphp_m1
    adrp x25, Lcurl_fns@PAGE
    add x25, x25, Lcurl_fns@PAGEOFF
    ldr x9, [x25, #OFF_CF_INIT]
    blr x9
    mov x26, x0
    cbz x26, Lphp_m1
    mov x27, #0
    mov w28, #0
Lphp_hl:
    cmp w28, w21
    b.hs Lphp_opts
    ldr x1, [x20, w28, uxtw #3]
    cbz x1, Lphp_hnx
    mov x0, x27
    ldr x9, [x25, #OFF_CF_SLIST_APP]
    blr x9
    mov x27, x0
Lphp_hnx:
    add w28, w28, #1
    b Lphp_hl
Lphp_opts:
    ldr x28, [x25, #OFF_CF_SETOPT]
    mov x0, x28
    mov x1, x26
    mov w2, #PM_CURLOPT_URL
    mov x3, x19
    bl l_curl_vcall
    cbz x27, Lphp_nb
    mov x0, x28
    mov x1, x26
    mov w2, #PM_CURLOPT_HTTPHEADER
    mov x3, x27
    bl l_curl_vcall
Lphp_nb:
    cbz x22, Lphp_wr
    mov x0, x28
    mov x1, x26
    mov w2, #PM_CURLOPT_POST
    mov x3, #1
    bl l_curl_vcall
    mov x0, x28
    mov x1, x26
    mov w2, #PM_CURLOPT_POSTFIELDS
    mov x3, x22
    bl l_curl_vcall
    mov x0, x28
    mov x1, x26
    mov w2, #PM_CURLOPT_POSTFIELDSIZE
    mov x3, x23
    bl l_curl_vcall
Lphp_wr:
    mov x0, x28
    mov x1, x26
    mov w2, #PM_CURLOPT_WRITEFUNCTION
    adrp x3, l_http_write_cb@PAGE
    add x3, x3, l_http_write_cb@PAGEOFF
    bl l_curl_vcall
    mov x0, x28
    mov x1, x26
    mov w2, #PM_CURLOPT_WRITEDATA
    mov x3, x24
    bl l_curl_vcall
    mov x0, x28
    mov x1, x26
    mov w2, #PM_CURLOPT_CONNECTTIMEOUT
    mov x3, #15
    bl l_curl_vcall
    mov x0, x28
    mov x1, x26
    mov w2, #PM_CURLOPT_TIMEOUT
    mov x3, #20
    bl l_curl_vcall
    mov x0, x28
    mov x1, x26
    mov w2, #PM_CURLOPT_NOSIGNAL
    mov x3, #1
    bl l_curl_vcall
    mov x0, x26
    ldr x9, [x25, #OFF_CF_PERFORM]
    blr x9
    mov w28, w0
    str xzr, [sp, #0]
    ldr x0, [x25, #OFF_CF_GETINFO]
    mov x1, x26
    movz w2, #0x0002
    movk w2, #0x0020, lsl #16
    add x3, sp, #0
    bl l_curl_vcall
    mov x0, x26
    ldr x9, [x25, #OFF_CF_CLEANUP]
    blr x9
    cbz x27, Lphp_rc
    mov x0, x27
    ldr x9, [x25, #OFF_CF_SLIST_FREE]
    blr x9
Lphp_rc:
    cbnz w28, Lphp_m1
    ldr x0, [sp, #0]
    b _pm_ep_28
Lphp_m1:
    mov w0, #-1
    b _pm_ep_28

.p2align 2
l_url_enc_append:
    mov x9, x30
    bl _pm_pro_22m
    mov x21, x20
Luea_l:
    ldrb w22, [x21], #1
    cbz w22, Luea_d
    cmp w22, #0x3a
    b.eq Luea_pct
    cmp w22, #0x2f
    b.eq Luea_pct
    cmp w22, #0x20
    b.eq Luea_pct
    mov x0, x19
    mov w1, w22
    bl _pm_buf_append_char
    b Luea_l
Luea_pct:
    mov x0, x19
    mov w1, #0x25
    bl _pm_buf_append_char
    adrp x9, Luea_hex@PAGE
    add x9, x9, Luea_hex@PAGEOFF
    lsr w10, w22, #4
    ldrb w1, [x9, w10, uxtw]
    mov x0, x19
    bl _pm_buf_append_char
    adrp x9, Luea_hex@PAGE
    add x9, x9, Luea_hex@PAGEOFF
    and w10, w22, #15
    ldrb w1, [x9, w10, uxtw]
    mov x0, x19
    bl _pm_buf_append_char
    b Luea_l
Luea_d:
    b _pm_ep_22

.p2align 2
l_az_map_model:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #272
    mov w0, #PS_ENV_AZMAP
    bl l_sp
    mov x1, x0
    adrp x0, Lcs_az_p@PAGE
    add x0, x0, Lcs_az_p@PAGEOFF
    add x2, sp, #0
    mov w3, #256
    bl _pm_auth_get_env
    cbz w0, Lamm_orig
    mov x22, sp
    mov x0, x19
    bl _strlen
    mov x23, x0
Lamm_l:
    ldrb w9, [x22]
    cbz w9, Lamm_orig
    mov x24, x22
Lamm_c:
    ldrb w9, [x24]
    cbz w9, Lamm_e
    cmp w9, #0x2c
    b.eq Lamm_e
    add x24, x24, #1
    b Lamm_c
Lamm_e:
    mov x25, x22
Lamm_eq:
    cmp x25, x24
    b.hs Lamm_nx
    ldrb w9, [x25]
    cmp w9, #0x3d
    b.eq Lamm_chk
    add x25, x25, #1
    b Lamm_eq
Lamm_chk:
    sub x9, x25, x22
    cmp x9, x23
    b.ne Lamm_nx
    mov x0, x22
    mov x1, x19
    mov x2, x23
    bl _memcmp
    cbnz w0, Lamm_nx
    add x25, x25, #1
    sub x9, x24, x25
    cbz x9, Lamm_orig
    sub x10, x21, #1
    cmp x9, x10
    csel x9, x10, x9, hi
    mov x0, x20
    mov x1, x25
    mov x2, x9
    bl _memcpy
    strb wzr, [x20, x9]
    mov x0, x20
    b _pm_ep_26
Lamm_nx:
    ldrb w9, [x24]
    cbz w9, Lamm_orig
    add x22, x24, #1
    b Lamm_l
Lamm_orig:
    mov x0, x19
    b _pm_ep_26

.p2align 2
l_extract_host_uri:
    mov x9, x30
    bl _pm_pro_24m
    mov x23, x19
    mov x0, x23
    adrp x1, Lcs_scheme@PAGE
    add x1, x1, Lcs_scheme@PAGEOFF
    bl _strstr
    cbz x0, Lehu_h
    add x23, x0, #3
Lehu_h:
    mov x0, x23
    mov w1, #0x2f
    bl _strchr
    cbz x0, Lehu_nouri
    sub x24, x0, x23
    cmp x24, #127
    mov x9, #127
    csel x24, x9, x24, hi
    mov x0, x20
    mov x1, x23
    mov x2, x24
    bl _memcpy
    strb wzr, [x20, x24]
    add x1, x23, x24
    mov x0, x21
    mov w2, #255
    bl _strncpy
    strb wzr, [x21, #255]
    b _pm_ep_24
Lehu_nouri:
    mov x0, x20
    mov x1, x23
    mov w2, #127
    bl _strncpy
    strb wzr, [x20, #127]
    mov w9, #0x2f
    strh w9, [x21]
    b _pm_ep_24

.p2align 2
l_hs_write_cb:
    mov x9, x30
    bl _pm_pro_22m
    mul x20, x20, x21
    ldr x0, [x22, #0]
    cbz x0, Lhsw_call
    ldarb w0, [x0]
    cbnz w0, Lhsw_0
Lhsw_call:
    ldr x9, [x22, #8]
    cbz x9, Lhsw_ok
    mov x0, x19
    mov x1, x20
    ldr x2, [x22, #16]
    blr x9
    cbnz w0, Lhsw_0
Lhsw_ok:
    mov x0, x20
    b _pm_ep_22
Lhsw_0:
    mov x0, #0
    b _pm_ep_22

.p2align 2
l_hs_prog_cb:
    ldr x0, [x0, #0]
    cbz x0, Lhsp_0
    ldarb w0, [x0]
    cmp w0, #0
    cset w0, ne
    ret
Lhsp_0:
    mov w0, #0
    ret

.globl _pm_http_stream
.p2align 2
_pm_http_stream:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #48
    stp x4, x5, [sp, #0]
    str x6, [sp, #16]
    mov x23, x7
    ldp x24, x25, [x29, #16]
    cbz x23, Lhs_no_st0
    str xzr, [x23]
Lhs_no_st0:
    cbz x24, Lhs_no_er0
    cbz x25, Lhs_no_er0
    strb wzr, [x24]
Lhs_no_er0:
    cbz x19, Lhs_m1
    bl l_pstr_ensure
    bl l_curl_load
    cbnz w0, Lhs_init
    mov w0, #PS_ERR_CURL
    b Lhs_err_ps
Lhs_init:
    adrp x26, Lcurl_fns@PAGE
    add x26, x26, Lcurl_fns@PAGEOFF
    ldr x9, [x26, #OFF_CF_INIT]
    blr x9
    mov x27, x0
    cbnz x27, Lhs_hdrs
    mov w0, #PS_ERR_CINIT
    b Lhs_err_ps
Lhs_hdrs:
    mov x28, #0
    cbz x20, Lhs_opts
Lhs_hl:
    ldr x1, [x20], #8
    cbz x1, Lhs_opts
    mov x0, x28
    ldr x9, [x26, #OFF_CF_SLIST_APP]
    blr x9
    mov x28, x0
    b Lhs_hl
Lhs_opts:
    str x28, [sp, #32]
    ldr x28, [x26, #OFF_CF_SETOPT]
    mov x0, x28
    mov x1, x27
    mov w2, #PM_CURLOPT_URL
    mov x3, x19
    bl l_curl_vcall
    mov w0, #PS_UA
    bl l_sp
    mov x3, x0
    mov x0, x28
    mov x1, x27
    mov w2, #PM_CURLOPT_USERAGENT
    bl l_curl_vcall
    mov x0, x28
    mov x1, x27
    mov w2, #PM_CURLOPT_FOLLOWLOCATION
    mov x3, #0
    bl l_curl_vcall
    mov x0, x28
    mov x1, x27
    mov w2, #PM_CURLOPT_SSL_VERIFYPEER
    mov x3, #1
    bl l_curl_vcall
    mov x0, x28
    mov x1, x27
    mov w2, #PM_CURLOPT_SSL_VERIFYHOST
    mov x3, #2
    bl l_curl_vcall
    ldr x3, [sp, #32]
    cbz x3, Lhs_body
    mov x0, x28
    mov x1, x27
    mov w2, #PM_CURLOPT_HTTPHEADER
    bl l_curl_vcall
Lhs_body:
    cbz x21, Lhs_cbs
    mov x0, x28
    mov x1, x27
    mov w2, #PM_CURLOPT_POST
    mov x3, #1
    bl l_curl_vcall
    mov x0, x28
    mov x1, x27
    mov w2, #PM_CURLOPT_POSTFIELDS
    mov x3, x21
    bl l_curl_vcall
    mov x0, x28
    mov x1, x27
    mov w2, #PM_CURLOPT_POSTFIELDSIZE
    mov x3, x22
    bl l_curl_vcall
Lhs_cbs:
    mov x0, x28
    mov x1, x27
    mov w2, #PM_CURLOPT_WRITEFUNCTION
    adrp x3, l_hs_write_cb@PAGE
    add x3, x3, l_hs_write_cb@PAGEOFF
    bl l_curl_vcall
    mov x0, x28
    mov x1, x27
    mov w2, #PM_CURLOPT_WRITEDATA
    add x3, sp, #0
    bl l_curl_vcall
    mov x0, x28
    mov x1, x27
    mov w2, #PM_CURLOPT_NOPROGRESS
    mov x3, #0
    bl l_curl_vcall
    mov x0, x28
    mov x1, x27
    mov w2, #PM_CURLOPT_XFERINFOFUNCTION
    adrp x3, l_hs_prog_cb@PAGE
    add x3, x3, l_hs_prog_cb@PAGEOFF
    bl l_curl_vcall
    mov x0, x28
    mov x1, x27
    mov w2, #PM_CURLOPT_XFERINFODATA
    add x3, sp, #0
    bl l_curl_vcall
    mov x0, x28
    mov x1, x27
    mov w2, #PM_CURLOPT_CONNECTTIMEOUT
    mov x3, #15
    bl l_curl_vcall
    mov x0, x28
    mov x1, x27
    mov w2, #PM_CURLOPT_TIMEOUT
    mov x3, #300
    bl l_curl_vcall
    mov x0, x28
    mov x1, x27
    mov w2, #PM_CURLOPT_NOSIGNAL
    mov x3, #1
    bl l_curl_vcall
    mov x0, x27
    ldr x9, [x26, #OFF_CF_PERFORM]
    blr x9
    mov w28, w0
    str xzr, [sp, #24]
    ldr x0, [x26, #OFF_CF_GETINFO]
    mov x1, x27
    movz w2, #0x0002
    movk w2, #0x0020, lsl #16
    add x3, sp, #24
    bl l_curl_vcall
    cbz x23, Lhs_cln
    ldr x9, [sp, #24]
    str x9, [x23]
Lhs_cln:
    mov x0, x27
    ldr x9, [x26, #OFF_CF_CLEANUP]
    blr x9
    ldr x0, [sp, #32]
    cbz x0, Lhs_chkrc
    ldr x9, [x26, #OFF_CF_SLIST_FREE]
    blr x9
Lhs_chkrc:
    cbz w28, Lhs_ret
    cbz x24, Lhs_ret
    cbz x25, Lhs_ret
    mov w0, #PS_CURL_ERR_FMT
    bl l_sp
    mov x2, x0
    sub sp, sp, #16
    str x28, [sp, #0]
    mov x0, x24
    mov x1, x25
    bl _snprintf
    add sp, sp, #16
Lhs_ret:
    mov w0, w28
    b _pm_ep_28
Lhs_err_ps:
    cbz x24, Lhs_m1
    cbz x25, Lhs_m1
    bl l_sp
    mov x1, x0
    mov x0, x24
    sub x2, x25, #1
    bl _strncpy
    sub x9, x25, #1
    strb wzr, [x24, x9]
Lhs_m1:
    mov w0, #-1
    b _pm_ep_28

.globl _pm_provider_stream
.p2align 2
_pm_provider_stream:
    mov x9, x30
    bl _pm_pro_28
    sub sp, sp, #2432
    mov x19, x8
    mov x20, x0
    mov x21, x1
    mov x22, x2
    mov x23, x5
    stp x3, x4, [sp, #0]
    str wzr, [sp, #128]
    str wzr, [sp, #132]
    str xzr, [sp, #152]
    bl l_pstr_ensure
    cbz x22, Lpst_noab0
    ldarb w9, [x22]
    cbz w9, Lpst_noab0
    mov x8, x19
    mov w0, #PS_EMPTY
    bl l_sp
    mov w1, #4
    bl _pm_msg_assistant
    b Lpst_exit
Lpst_noab0:
    mov x0, x23
    bl _pm_provider_detect
    mov w24, w0
    cmp w24, #3
    ccmp w24, #4, #4, ne
    b.eq Lpst_disp_resp
    cmp w24, #9
    b.eq Lpst_disp_pim
    b Lpst_after_disp
Lpst_disp_resp:
    mov x8, x19
    mov x0, x20
    mov x1, x21
    mov x2, x22
    ldp x3, x4, [sp, #0]
    mov x5, x23
    bl _pm_responses_stream
    b Lpst_exit
Lpst_disp_pim:
    mov x8, x19
    mov x0, x20
    mov x1, x21
    mov x2, x22
    ldp x3, x4, [sp, #0]
    mov x5, x23
    bl _pm_pi_messages_stream
    b Lpst_exit
Lpst_after_disp:
    mov w2, #PS_ENV_MOD
    mov w3, #PS_DEF_AMOD
    mov w9, #PS_DEF_OMOD
    cmp w24, #1
    csel w3, w3, w9, eq
    mov x0, x23
    mov x1, #OFF_PCFG_MODEL
    bl l_pick_cfg
    mov x26, x0
    cmp w24, #4
    b.ne Lpst_mod_ok
    mov x0, x26
    add x1, sp, #832
    mov w2, #128
    bl l_az_map_model
    mov x26, x0
Lpst_mod_ok:
    str x26, [sp, #136]
    mov x0, #1
    mov w1, #PM_AUTH_KEY_MAX_V
    bl _calloc
    str x0, [sp, #152]
    mov x25, #0
    cbz x23, Lpst_key_std
    ldr x1, [sp, #152]
    cbz x1, Lpst_key_empty
    mov x0, x23
    mov w2, #PM_AUTH_KEY_MAX_V
    bl _pm_catalog_resolve_key
    cmp w0, #0
    b.lt Lpst_key_ovf
    cbz w0, Lpst_key_fb
    ldr x25, [sp, #152]
    b Lpst_key_done
Lpst_key_ovf:
    mov w0, #PS_ERR_KEYLEN
    bl l_prov_err_ps
    b Lpst_exit
Lpst_key_fb:
    ldr x9, [x23, #OFF_PCFG_KEYENV]
    cbnz x9, Lpst_key_empty
    ldr x9, [x23, #OFF_PCFG_PNAME]
    cbnz x9, Lpst_key_empty
    ldrb w9, [x23, #OFF_PCFG_ASRC]
    cbnz w9, Lpst_key_empty
Lpst_key_std:
    cmp w24, #3
    b.hs Lpst_key_empty
    mov w3, #PS_ENV_AKEY
    mov w9, #PS_ENV_OKEY
    cmp w24, #1
    csel w3, w3, w9, eq
    mov x0, x23
    mov x1, #OFF_PCFG_KEYENV
    mov w2, #0
    bl l_pick_cfg
    bl _getenv
    mov x25, x0
    cbz x25, Lpst_key_empty
    ldrb w9, [x25]
    cbnz w9, Lpst_key_done
Lpst_key_empty:
    mov x25, #0
Lpst_key_done:
    str x25, [sp, #144]
    add x0, sp, #32
    mov x1, #128
    bl _pm_buf_init
    cmp w24, #4
    b.eq Lpst_url_az
    cmp w24, #5
    b.eq Lpst_url_goog
    cmp w24, #6
    b.eq Lpst_url_vx
    cmp w24, #8
    b.eq Lpst_url_br
    cmp w24, #9
    b.eq Lpst_url_pm
    mov w2, #PS_ENV_AURL
    mov w9, #PS_ENV_OURL
    mov w3, #PS_DEF_AURL
    mov w10, #PS_DEF_OURL
    cmp w24, #1
    csel w2, w2, w9, eq
    csel w3, w3, w10, eq
    mov x0, x23
    mov x1, #OFF_PCFG_URL
    bl l_pick_cfg
    mov x25, x0
    add x0, sp, #32
    mov x1, x25
    bl _pm_buf_append_cstr
Lpst_strip:
    ldp x10, x9, [sp, #32]
    cbz x9, Lpst_isdef
    sub x11, x9, #1
    ldrb w12, [x10, x11]
    cmp w12, #0x2f
    b.ne Lpst_isdef
    strb wzr, [x10, x11]
    str x11, [sp, #(32 + OFF_BUF_LEN)]
    b Lpst_strip
Lpst_isdef:
    mov w0, #PS_DEF_AURL
    mov w9, #PS_DEF_OURL
    cmp w24, #1
    csel w0, w0, w9, eq
    bl l_sp
    mov x1, x0
    ldr x0, [sp, #(32 + OFF_BUF_DATA)]
    bl _strcmp
    cmp w0, #0
    cset w26, eq
    cmp w24, #3
    b.eq Lpst_path_resp
    mov w27, #PS_P_V1MSG
    mov w9, #PS_P_V1CHAT
    cmp w24, #1
    csel w27, w27, w9, eq
    b Lpst_path_chk
Lpst_path_resp:
    mov w27, #PS_P_V1RESP
Lpst_path_chk:
    add w28, w27, #3
    mov w0, w28
    bl l_sp
    mov x2, x0
    ldp x0, x1, [sp, #32]
    bl l_ends_with
    cbnz w0, Lpst_url_done
    ldp x0, x1, [sp, #32]
    mov w9, #0
    cmp x1, #3
    b.lo Lpst_chk_compat
    sub x10, x1, #3
    ldrb w11, [x0, x10]
    cmp w11, #0x2f
    b.ne Lpst_chk_compat
    add x10, x10, #1
    ldrb w11, [x0, x10]
    cmp w11, #0x76
    b.ne Lpst_chk_compat
    add x10, x10, #1
    ldrb w11, [x0, x10]
    sub w11, w11, #0x30
    cmp w11, #10
    cset w9, lo
    cbnz w9, Lpst_addp
Lpst_chk_compat:
    mov w0, #PS_P_COMPAT
    mov w10, #PS_P_OPENAI
    cmp w24, #3
    csel w0, w10, w0, eq
    bl l_sp
    mov x2, x0
    ldp x0, x1, [sp, #32]
    bl l_ends_with
    mov w9, w0
Lpst_addp:
    cmp w9, #0
    csel w1, w28, w27, ne
    add x0, sp, #32
    bl l_bcs
    b Lpst_url_done
Lpst_url_az:
    mov w26, #0
    cbz x23, Lpst_az_env
    ldr x9, [x23, #OFF_PCFG_URL]
    cbz x9, Lpst_az_env
    ldrb w10, [x9]
    cbz w10, Lpst_az_env
    mov x0, x9
    mov w1, #0x7b
    bl _strchr
    cbnz x0, Lpst_az_env
    add x0, sp, #32
    ldr x1, [x23, #OFF_PCFG_URL]
    bl _pm_buf_append_cstr
    b Lpst_az_norm
Lpst_az_env:
    mov w0, #PS_ENV_AZURL
    bl l_sp
    mov x1, x0
    adrp x0, Lcs_az_p@PAGE
    add x0, x0, Lcs_az_p@PAGEOFF
    add x2, sp, #960
    mov w3, #256
    bl _pm_auth_get_env
    cbz w0, Lpst_az_res
    add x0, sp, #32
    add x1, sp, #960
    bl _pm_buf_append_cstr
    b Lpst_az_norm
Lpst_az_res:
    mov w0, #PS_ENV_AZRES
    bl l_sp
    mov x1, x0
    adrp x0, Lcs_az_p@PAGE
    add x0, x0, Lcs_az_p@PAGEOFF
    add x2, sp, #960
    mov w3, #128
    bl _pm_auth_get_env
    cbz w0, Lpst_az_err
    mov w0, #PS_AZ_FMT
    bl l_sp
    mov x2, x0
    add x9, sp, #960
    sub sp, sp, #16
    str x9, [sp, #0]
    add x0, sp, #(1104 + 16)
    mov w1, #256
    bl _snprintf
    add sp, sp, #16
    add x0, sp, #32
    add x1, sp, #1104
    bl _pm_buf_append_cstr
    b Lpst_az_norm
Lpst_az_err:
    add x0, sp, #32
    bl _pm_buf_free
    mov w0, #PS_ERR_AZ
    bl l_prov_err_ps
    b Lpst_exit
Lpst_az_norm:
    ldp x10, x9, [sp, #32]
    cbz x9, Lpst_az_p
    sub x11, x9, #1
    ldrb w12, [x10, x11]
    cmp w12, #0x2f
    b.ne Lpst_az_p
    strb wzr, [x10, x11]
    str x11, [sp, #(32 + OFF_BUF_LEN)]
    b Lpst_az_norm
Lpst_az_p:
    mov w0, #(PS_P_V1RESP + 3)
    bl l_sp
    mov x2, x0
    ldp x0, x1, [sp, #32]
    bl l_ends_with
    cbnz w0, Lpst_az_ver
    add x0, sp, #32
    mov w1, #(PS_P_V1RESP + 3)
    bl l_bcs
Lpst_az_ver:
    mov w0, #PS_ENV_AZVER
    bl l_sp
    mov x1, x0
    adrp x0, Lcs_az_p@PAGE
    add x0, x0, Lcs_az_p@PAGEOFF
    add x2, sp, #960
    mov w3, #64
    bl _pm_auth_get_env
    cbz w0, Lpst_url_done
    add x0, sp, #960
    adrp x1, Lcs_v1@PAGE
    add x1, x1, Lcs_v1@PAGEOFF
    bl _strcmp
    cbz w0, Lpst_url_done
    add x0, sp, #32
    mov w1, #PS_AZ_VERQ
    bl l_bcs
    add x0, sp, #32
    add x1, sp, #960
    bl _pm_buf_append_cstr
    b Lpst_url_done
Lpst_url_goog:
    mov w26, #0
    cbz x23, Lpst_g_def
    ldr x9, [x23, #OFF_PCFG_URL]
    cbz x9, Lpst_g_def
    ldrb w10, [x9]
    cbnz w10, Lpst_g_app
Lpst_g_def:
    adrp x9, Lcs_goog_def@PAGE
    add x9, x9, Lcs_goog_def@PAGEOFF
Lpst_g_app:
    add x0, sp, #32
    mov x1, x9
    bl _pm_buf_append_cstr
Lpst_g_tr:
    ldp x10, x9, [sp, #32]
    cbz x9, Lpst_g_path
    sub x11, x9, #1
    ldrb w12, [x10, x11]
    cmp w12, #0x2f
    b.ne Lpst_g_path
    strb wzr, [x10, x11]
    str x11, [sp, #(32 + OFF_BUF_LEN)]
    b Lpst_g_tr
Lpst_g_path:
    add x0, sp, #32
    mov w1, #PS_P_GMOD
    bl l_bcs
    add x0, sp, #32
    ldr x1, [sp, #136]
    bl _pm_buf_append_cstr
    add x0, sp, #32
    mov w1, #PS_P_GSSE
    bl l_bcs
    b Lpst_url_done
Lpst_url_vx:
    mov w26, #0
    ldr x25, [sp, #144]
    cbz x25, Lpst_vx_adc
    cbz x23, Lpst_vx_akdef
    ldr x9, [x23, #OFF_PCFG_URL]
    cbz x9, Lpst_vx_akdef
    ldrb w10, [x9]
    cbz w10, Lpst_vx_akdef
    mov x0, x9
    mov w1, #0x7b
    bl _strchr
    cbnz x0, Lpst_vx_akdef
    add x0, sp, #32
    ldr x1, [x23, #OFF_PCFG_URL]
    bl _pm_buf_append_cstr
    b Lpst_g_tr
Lpst_vx_akdef:
    add x0, sp, #32
    mov w1, #PS_VX_APIK
    bl l_bcs
    add x0, sp, #32
    ldr x1, [sp, #136]
    bl _pm_buf_append_cstr
    add x0, sp, #32
    mov w1, #PS_P_GSSE
    bl l_bcs
    b Lpst_url_done
Lpst_vx_adc:
    mov w0, #PS_ENV_VPROJ
    bl l_sp
    mov x1, x0
    adrp x0, Lcs_vx_p@PAGE
    add x0, x0, Lcs_vx_p@PAGEOFF
    add x2, sp, #960
    mov w3, #128
    bl _pm_auth_get_env
    cbnz w0, Lpst_vx_loc
    mov w0, #PS_ENV_VPROJ2
    bl l_sp
    mov x1, x0
    adrp x0, Lcs_vx_p@PAGE
    add x0, x0, Lcs_vx_p@PAGEOFF
    add x2, sp, #960
    mov w3, #128
    bl _pm_auth_get_env
    cbz w0, Lpst_vx_err
Lpst_vx_loc:
    mov w0, #PS_ENV_VLOC
    bl l_sp
    mov x1, x0
    adrp x0, Lcs_vx_p@PAGE
    add x0, x0, Lcs_vx_p@PAGEOFF
    add x2, sp, #1088
    mov w3, #64
    bl _pm_auth_get_env
    cbz w0, Lpst_vx_err
    ldr x0, [sp, #152]
    cbz x0, Lpst_vx_err
    mov w1, #PM_AUTH_KEY_MAX_V
    bl _pm_vertex_adc_token
    cbz w0, Lpst_vx_err
    ldr x9, [sp, #152]
    str x9, [sp, #144]
    mov w9, #1
    str w9, [sp, #132]
    cbz x23, Lpst_vx_adcurl
    ldr x9, [x23, #OFF_PCFG_URL]
    cbz x9, Lpst_vx_adcurl
    ldrb w10, [x9]
    cbz w10, Lpst_vx_adcurl
    mov x0, x9
    mov w1, #0x7b
    bl _strchr
    cbnz x0, Lpst_vx_adcurl
    add x0, sp, #32
    ldr x1, [x23, #OFF_PCFG_URL]
    bl _pm_buf_append_cstr
    b Lpst_vx_adcp
Lpst_vx_adcurl:
    mov w0, #PS_VX_ADC
    bl l_sp
    mov x2, x0
    add x9, sp, #1088
    sub sp, sp, #16
    str x9, [sp, #0]
    add x0, sp, #(1168 + 16)
    mov w1, #192
    bl _snprintf
    add sp, sp, #16
    add x0, sp, #32
    add x1, sp, #1168
    bl _pm_buf_append_cstr
Lpst_vx_adcp:
    ldp x10, x9, [sp, #32]
    cbz x9, Lpst_vx_adcp2
    sub x11, x9, #1
    ldrb w12, [x10, x11]
    cmp w12, #0x2f
    b.ne Lpst_vx_adcp2
    strb wzr, [x10, x11]
    str x11, [sp, #(32 + OFF_BUF_LEN)]
    b Lpst_vx_adcp
Lpst_vx_adcp2:
    mov w0, #PS_VX_PATH
    bl l_sp
    mov x2, x0
    add x9, sp, #960
    add x10, sp, #1088
    sub sp, sp, #16
    stp x9, x10, [sp, #0]
    add x0, sp, #(1168 + 16)
    mov w1, #256
    bl _snprintf
    add sp, sp, #16
    add x0, sp, #32
    add x1, sp, #1168
    bl _pm_buf_append_cstr
    add x0, sp, #32
    ldr x1, [sp, #136]
    bl _pm_buf_append_cstr
    add x0, sp, #32
    mov w1, #PS_P_GSSE
    bl l_bcs
    b Lpst_url_done
Lpst_vx_err:
    add x0, sp, #32
    bl _pm_buf_free
    mov w0, #PS_ERR_VX
    bl l_prov_err_ps
    b Lpst_exit
Lpst_url_br:
    mov w26, #0
    ldr x25, [sp, #144]
    cbnz x25, Lpst_br_url
    add x0, sp, #960
    add x1, sp, #1216
    add x2, sp, #1472
    add x3, sp, #1728
    bl _pm_aws_resolve_creds
    cbz w0, Lpst_br_err
    mov w9, #1
    str w9, [sp, #128]
Lpst_br_url:
    cbz x23, Lpst_br_defu
    ldr x9, [x23, #OFF_PCFG_URL]
    cbz x9, Lpst_br_defu
    ldrb w10, [x9]
    cbz w10, Lpst_br_defu
    add x0, sp, #32
    mov x1, x9
    bl _pm_buf_append_cstr
    b Lpst_br_tr
Lpst_br_defu:
    ldrb w9, [sp, #1728]
    adrp x10, Lcs_br_us1@PAGE
    add x10, x10, Lcs_br_us1@PAGEOFF
    add x11, sp, #1728
    cmp w9, #0
    csel x10, x11, x10, ne
    mov w0, #PS_BR_FMT
    bl l_sp
    mov x2, x0
    sub sp, sp, #16
    str x10, [sp, #0]
    add x0, sp, #(1808 + 16)
    mov w1, #192
    bl _snprintf
    add sp, sp, #16
    add x0, sp, #32
    add x1, sp, #1808
    bl _pm_buf_append_cstr
Lpst_br_tr:
    ldp x10, x9, [sp, #32]
    cbz x9, Lpst_br_path
    sub x11, x9, #1
    ldrb w12, [x10, x11]
    cmp w12, #0x2f
    b.ne Lpst_br_path
    strb wzr, [x10, x11]
    str x11, [sp, #(32 + OFF_BUF_LEN)]
    b Lpst_br_tr
Lpst_br_path:
    add x0, sp, #32
    mov w1, #PS_P_BMOD
    bl l_bcs
    add x0, sp, #32
    ldr x1, [sp, #136]
    bl l_url_enc_append
    add x0, sp, #32
    mov w1, #PS_P_BCON
    bl l_bcs
    b Lpst_url_done
Lpst_br_err:
    add x0, sp, #32
    bl _pm_buf_free
    mov w0, #PS_ERR_BR
    bl l_prov_err_ps
    b Lpst_exit
Lpst_url_pm:
    mov w26, #0
    cbz x23, Lpst_pm_def
    ldr x9, [x23, #OFF_PCFG_URL]
    cbz x9, Lpst_pm_def
    ldrb w10, [x9]
    cbnz w10, Lpst_pm_app
Lpst_pm_def:
    adrp x9, Lcs_rad_def@PAGE
    add x9, x9, Lcs_rad_def@PAGEOFF
Lpst_pm_app:
    add x0, sp, #32
    mov x1, x9
    bl _pm_buf_append_cstr
Lpst_pm_tr:
    ldp x10, x9, [sp, #32]
    cbz x9, Lpst_pm_p
    sub x11, x9, #1
    ldrb w12, [x10, x11]
    cmp w12, #0x2f
    b.ne Lpst_pm_p
    strb wzr, [x10, x11]
    str x11, [sp, #(32 + OFF_BUF_LEN)]
    b Lpst_pm_tr
Lpst_pm_p:
    mov w0, #PS_P_MSGS
    bl l_sp
    mov x2, x0
    ldp x0, x1, [sp, #32]
    bl l_ends_with
    cbnz w0, Lpst_url_done
    add x0, sp, #32
    mov w1, #PS_P_MSGS
    bl l_bcs
Lpst_url_done:
    ldr x25, [sp, #144]
    cbnz x25, Lpst_model
    ldr w9, [sp, #128]
    cbnz w9, Lpst_model
    cbz w26, Lpst_model
    add x0, sp, #32
    bl _pm_buf_free
    mov w0, #PS_ERR_AKEY
    mov w9, #PS_ERR_OKEY
    cmp w24, #1
    csel w0, w0, w9, eq
    bl l_prov_err_ps
    b Lpst_exit
Lpst_model:
    ldr x26, [sp, #136]
    mov w27, #4096
    cbz x23, Lpst_load
    ldr w9, [x23, #OFF_PCFG_MAXTOK]
    cbz w9, Lpst_load
    mov w27, w9
Lpst_load:
    bl l_curl_load
    cbnz w0, Lpst_build
    add x0, sp, #32
    bl _pm_buf_free
    mov w0, #PS_ERR_CURL
    bl l_prov_err_ps
    b Lpst_exit
Lpst_build:
    add x0, sp, #56
    mov x1, #1024
    bl _pm_buf_init
    add x0, sp, #56
    mov w1, w24
    mov x2, x23
    mov x3, x20
    mov x4, x21
    mov x5, x26
    mov w6, w27
    cmp w24, #3
    b.hs Lpst_build_proto
    bl l_prov_build_body
    cbz w0, Lpst_mk_state
    add x0, sp, #56
    bl _pm_buf_free
    add x0, sp, #32
    bl _pm_buf_free
    mov w0, #PS_IMAGE_ERR
    bl l_prov_err_ps
    b Lpst_exit
Lpst_build_proto:
    bl _pm_proto_build_body
Lpst_mk_state:
    mov x0, #1
    mov x1, #SZ_PROV_STATE
    bl _calloc
    mov x28, x0
    str w24, [x28, #OFF_PS_KIND]
    str x22, [x28, #OFF_PS_SIG]
    ldp x9, x10, [sp, #0]
    stp x9, x10, [x28, #OFF_PS_ONDELTA]
    mov w9, #-1
    str w9, [x28, #OFF_PS_ACTTC]
    add x0, x28, #OFF_PS_SSE
    bl _pm_sse_init
    add x0, x28, #OFF_PS_ARENA
    movz x1, #0x4, lsl #16
    bl _pm_arena_init
    add x0, x28, #OFF_PS_TEXT
    mov x1, #512
    bl _pm_buf_init
    add x0, x28, #OFF_PS_RAW
    mov x1, #1024
    bl _pm_buf_init
    add x0, x28, #OFF_PS_ERR
    mov x1, #128
    bl _pm_buf_init
    adrp x20, Lcurl_fns@PAGE
    add x20, x20, Lcurl_fns@PAGEOFF
    ldr x9, [x20, #OFF_CF_INIT]
    blr x9
    mov x21, x0
    cbnz x21, Lpst_hdrs
    mov w0, #PS_ERR_CINIT
    bl l_prov_err_ps
    b Lpst_clean
Lpst_hdrs:
    mov w0, #PS_HDR_CT
    bl l_sp
    mov x1, x0
    mov x0, #0
    ldr x9, [x20, #OFF_CF_SLIST_APP]
    blr x9
    mov x26, x0
    cmp w24, #1
    b.ne Lpst_hdr_oc
    mov w0, #PS_HDR_AVER
    bl l_sp
    mov x1, x0
    mov x0, x26
    ldr x9, [x20, #OFF_CF_SLIST_APP]
    blr x9
    mov x26, x0
Lpst_hdr_oc:
    ldr x0, [sp, #(32 + OFF_BUF_DATA)]
    mov x1, x23
    bl l_is_opencode_req
    cbz w0, Lpst_hdr_sv4
    bl l_oc_session_hdr
    mov x1, x0
    mov x0, x26
    ldr x9, [x20, #OFF_CF_SLIST_APP]
    blr x9
    mov x26, x0
Lpst_hdr_sv4:
    ldr w9, [sp, #128]
    cbz w9, Lpst_hdr_key
    ldr x0, [sp, #(32 + OFF_BUF_DATA)]
    add x1, sp, #1808
    add x2, sp, #1936
    bl l_extract_host_uri
    add x27, sp, #2208
    mov w0, #PS_POST
    bl l_sp
    str x0, [x27, #OFF_SV4_METHOD]
    add x9, sp, #1808
    str x9, [x27, #OFF_SV4_HOST]
    add x9, sp, #1936
    str x9, [x27, #OFF_SV4_URI]
    ldp x9, x10, [sp, #(56 + OFF_BUF_DATA)]
    stp x9, x10, [x27, #OFF_SV4_BODY]
    add x9, sp, #1728
    str x9, [x27, #OFF_SV4_REGION]
    mov w0, #PS_BEDROCK
    bl l_sp
    str x0, [x27, #OFF_SV4_SERVICE]
    add x9, sp, #960
    add x10, sp, #1216
    stp x9, x10, [x27, #OFF_SV4_AKEY]
    add x9, sp, #1472
    str x9, [x27, #OFF_SV4_STOK]
    str xzr, [x27, #OFF_SV4_DATE]
    mov x0, #1
    mov w1, #SZ_PM_SV4O
    bl _calloc
    mov x27, x0
    cbz x27, Lpst_sv4_z
    add x0, sp, #2208
    mov x1, x27
    bl _pm_aws_sigv4_sign
    add x0, sp, #80
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #80
    mov w1, #PS_HDR_AMZD
    bl l_bcs
    add x0, sp, #80
    add x1, x27, #OFF_SV4O_DATE
    bl _pm_buf_append_cstr
    mov x0, x26
    ldr x1, [sp, #(80 + OFF_BUF_DATA)]
    ldr x9, [x20, #OFF_CF_SLIST_APP]
    blr x9
    mov x26, x0
    add x0, sp, #80
    bl _pm_buf_clear
    add x0, sp, #80
    mov w1, #PS_HDR_AMZS
    bl l_bcs
    add x0, sp, #80
    add x1, x27, #OFF_SV4O_SHA
    bl _pm_buf_append_cstr
    mov x0, x26
    ldr x1, [sp, #(80 + OFF_BUF_DATA)]
    ldr x9, [x20, #OFF_CF_SLIST_APP]
    blr x9
    mov x26, x0
    ldrb w9, [sp, #1472]
    cbz w9, Lpst_sv4_auth
    add x0, sp, #80
    bl _pm_buf_clear
    add x0, sp, #80
    mov w1, #PS_HDR_AMZT
    bl l_bcs
    add x0, sp, #80
    add x1, sp, #1472
    bl _pm_buf_append_cstr
    mov x0, x26
    ldr x1, [sp, #(80 + OFF_BUF_DATA)]
    ldr x9, [x20, #OFF_CF_SLIST_APP]
    blr x9
    mov x26, x0
Lpst_sv4_auth:
    mov x0, x26
    add x1, x27, #OFF_SV4O_AUTH
    ldr x9, [x20, #OFF_CF_SLIST_APP]
    blr x9
    mov x26, x0
    ldp x0, x1, [sp, #80]
    cbz x0, Lpst_sv4_bf
    bl _pm_zero
Lpst_sv4_bf:
    add x0, sp, #80
    bl _pm_buf_free
    mov x0, x27
    mov w1, #SZ_PM_SV4O
    bl _pm_zero
    mov x0, x27
    bl _free
Lpst_sv4_z:
    add x0, sp, #960
    mov w1, #768
    bl _pm_zero
    b Lpst_opts
Lpst_hdr_key:
    cbz x25, Lpst_opts
    add x0, sp, #80
    mov x1, #128
    bl _pm_buf_init
    mov w1, #PS_HDR_AUTH
    cmp w24, #1
    b.ne Lpst_hk_az
    mov w1, #PS_HDR_AKEY
    b Lpst_hk_fl
Lpst_hk_az:
    cmp w24, #4
    b.ne Lpst_hk_gg
    mov w1, #PS_HDR_AZKEY
    b Lpst_hk_fl
Lpst_hk_gg:
    cmp w24, #5
    b.eq Lpst_hk_gg1
    cmp w24, #6
    b.ne Lpst_hk_fl
    ldr w9, [sp, #132]
    cbnz w9, Lpst_hk_fl
Lpst_hk_gg1:
    mov w1, #PS_HDR_GOOG
Lpst_hk_fl:
    cbz x23, Lpst_hdr_ksel
    ldrb w9, [x23, #OFF_PCFG_AFLAGS]
    tst w9, #PM_AFLAG_CF_AIG_V
    b.eq Lpst_hdr_kbr
    mov w1, #PS_HDR_CFAIG
    b Lpst_hdr_ksel
Lpst_hdr_kbr:
    tst w9, #PM_AFLAG_BEARER_V
    b.eq Lpst_hdr_ksel
    mov w1, #PS_HDR_AUTH
Lpst_hdr_ksel:
    add x0, sp, #80
    bl l_bcs
    add x0, sp, #80
    mov x1, x25
    bl _pm_buf_append_cstr
    mov x0, x26
    ldr x1, [sp, #(80 + OFF_BUF_DATA)]
    ldr x9, [x20, #OFF_CF_SLIST_APP]
    blr x9
    mov x26, x0
    ldp x0, x1, [sp, #80]
    cbz x0, Lpst_hk_fr
    bl _pm_zero
Lpst_hk_fr:
    add x0, sp, #80
    bl _pm_buf_free
Lpst_opts:
    sub sp, sp, #112
    ldr x9, [sp, #(112 + 32 + OFF_BUF_DATA)]
    stp x9, x26, [sp, #0]
    mov x9, #1
    ldr x10, [sp, #(112 + 56 + OFF_BUF_DATA)]
    stp x9, x10, [sp, #16]
    ldr x9, [sp, #(112 + 56 + OFF_BUF_LEN)]
    adrp x10, l_curl_write_cb@PAGE
    add x10, x10, l_curl_write_cb@PAGEOFF
    stp x9, x10, [sp, #32]
    stp x28, xzr, [sp, #48]
    adrp x9, l_curl_prog_cb@PAGE
    add x9, x9, l_curl_prog_cb@PAGEOFF
    stp x9, x28, [sp, #64]
    mov x9, #30
    mov x10, #300
    stp x9, x10, [sp, #80]
    mov x9, #1
    str x9, [sp, #96]
    ldr x25, [x20, #OFF_CF_SETOPT]
    adrp x24, Lcurl_opts@PAGE
    add x24, x24, Lcurl_opts@PAGEOFF
    mov x27, #0
Lpst_opt_loop:
    cmp x27, #13
    b.hs Lpst_opt_done
    ldr w2, [x24, x27, lsl #2]
    ldr x3, [sp, x27, lsl #3]
    mov x0, x25
    mov x1, x21
    bl l_curl_vcall
    add x27, x27, #1
    b Lpst_opt_loop
Lpst_opt_done:
    add sp, sp, #112
    mov x0, x21
    ldr x9, [x20, #OFF_CF_PERFORM]
    blr x9
    mov w27, w0
    str xzr, [sp, #16]
    ldr x0, [x20, #OFF_CF_GETINFO]
    mov x1, x21
    movz w2, #0x0002
    movk w2, #0x0020, lsl #16
    add x3, sp, #16
    bl l_curl_vcall
    mov x0, x21
    ldr x9, [x20, #OFF_CF_CLEANUP]
    blr x9
    mov x0, x26
    ldr x9, [x20, #OFF_CF_SLIST_FREE]
    blr x9
    cmp w24, #8
    b.eq Lpst_chk_ab
    add x0, x28, #OFF_PS_SSE
    add x1, sp, #160
    mov x2, #16
    bl _pm_sse_end
    mov x20, x0
    mov x21, #0
Lpst_endev:
    cmp x21, x20
    b.hs Lpst_chk_ab
    add x9, x21, x21, lsl #1
    add x26, sp, #160
    add x26, x26, x9, lsl #3
    mov x0, x28
    mov x1, x26
    bl l_prov_handle_sse
    mov x0, x26
    bl _pm_sse_event_free
    add x21, x21, #1
    b Lpst_endev
Lpst_chk_ab:
    cbz x22, Lpst_chk_err
    ldarb w9, [x22]
    cbz w9, Lpst_chk_err
    mov x8, x19
    mov w0, #PS_EMPTY
    bl l_sp
    mov w1, #4
    bl _pm_msg_assistant
    b Lpst_clean
Lpst_chk_err:
    ldr x25, [sp, #16]
    cbnz w27, Lpst_do_err
    cmp x25, #400
    b.ge Lpst_do_err
    ldr w9, [x28, #OFF_PS_HASERR]
    cbnz w9, Lpst_do_err
    ldr w9, [x28, #OFF_PS_SSECNT]
    cbnz w9, Lpst_fin
    mov x0, x28
    bl l_prov_parse_non_sse
    ldr w9, [x28, #OFF_PS_HASERR]
    cbz w9, Lpst_fin
Lpst_do_err:
    add x0, sp, #80
    mov x1, #256
    bl _pm_buf_init
    cmp x25, #400
    b.lt Lpst_err_curl_rc
    add x0, sp, #80
    mov w1, #PS_HTTP
    bl l_bcs
    add x0, sp, #80
    mov x1, x25
    bl _pm_buf_append_u64
    b Lpst_err_col
Lpst_err_curl_rc:
    cbz w27, Lpst_err_body
    add x0, sp, #80
    mov w1, #PS_CURL_ERR
    bl l_bcs
    add x0, sp, #80
    mov w1, w27
    bl _pm_buf_append_u64
    ldr x9, [x28, #(OFF_PS_RAW + OFF_BUF_LEN)]
    cbz x9, Lpst_err_emit
Lpst_err_col:
    add x0, sp, #80
    mov w1, #PS_COLSP
    bl l_bcs
Lpst_err_body:
    ldp x1, x2, [x28, #OFF_PS_ERR]
    cbnz x2, Lpst_err_app
    ldp x1, x2, [x28, #OFF_PS_RAW]
    cbz x2, Lpst_err_emit
    cmp x2, #240
    mov x9, #240
    csel x2, x2, x9, ls
Lpst_err_app:
    add x0, sp, #80
    bl _pm_buf_append
Lpst_err_emit:
    mov x0, x19
    ldr x1, [sp, #(80 + OFF_BUF_DATA)]
    bl l_prov_make_err
    add x0, sp, #80
    bl _pm_buf_free
    b Lpst_clean
Lpst_fin:
    ldr w21, [x28, #OFF_PS_TCCNT]
    mov w0, #PS_EMPTY
    bl l_sp
    mov x22, x0
    mov w0, #PS_EOBJ
    bl l_sp
    mov x23, x0
    mov x8, x19
    ldr x0, [x28, #(OFF_PS_TEXT + OFF_BUF_DATA)]
    cmp x0, #0
    csel x0, x0, x22, ne
    ldr w1, [x28, #OFF_PS_STOP]
    cbz w21, Lpst_mk3
    cbnz w1, Lpst_mk3
    mov w1, #1
Lpst_mk3:
    bl _pm_msg_assistant
    mov x20, #0
Lpst_add_tc:
    cmp x20, #PROV_MAX_TCS
    b.hs Lpst_usage
    add x9, x20, x20, lsl #2
    add x21, x28, #OFF_PS_SLOTS
    add x21, x21, x9, lsl #4
    ldr x10, [x21, #OFF_PTC_ACT]
    cbz x10, Lpst_add_next
    ldp x1, x9, [x21, #OFF_PTC_ID]
    cmp x9, #0
    csel x1, x1, x22, ne
    ldp x2, x9, [x21, #OFF_PTC_NAME]
    cmp x9, #0
    csel x2, x2, x22, ne
    ldp x3, x9, [x21, #OFF_PTC_ARGS]
    cmp x9, #0
    csel x3, x3, x23, ne
    mov x0, x19
    bl _pm_msg_add_tool_call
Lpst_add_next:
    add x20, x20, #1
    b Lpst_add_tc
Lpst_usage:
    ldp x9, x10, [x28, #(OFF_PS_USAGE + OFF_USG_IN)]
    ldp x11, x12, [x28, #(OFF_PS_USAGE + OFF_USG_CR)]
    ldr x13, [x28, #(OFF_PS_USAGE + OFF_USG_TOT)]
    cbnz x13, Lpst_usg_st
    add x13, x9, x10
    add x13, x13, x11
    add x13, x13, x12
Lpst_usg_st:
    stp x9, x10, [x19, #(OFF_MSG_USAGE + OFF_USG_IN)]
    stp x11, x12, [x19, #(OFF_MSG_USAGE + OFF_USG_CR)]
    str x13, [x19, #(OFF_MSG_USAGE + OFF_USG_TOT)]
Lpst_clean:
    add x0, sp, #56
    bl _pm_buf_free
    add x0, sp, #32
    bl _pm_buf_free
    mov x0, x28
    bl l_prov_state_destroy
Lpst_exit:
    ldr x0, [sp, #152]
    cbz x0, Lpst_exit_ret
    mov w1, #PM_AUTH_KEY_MAX_V
    bl _pm_zero
    ldr x0, [sp, #152]
    bl _free
Lpst_exit_ret:
    b _pm_ep_28

.section __TEXT,__const
Luea_hex:
    .asciz "0123456789ABCDEF"
Lcs_az_p:
    .asciz "azure"
Lcs_vx_p:
    .asciz "google-vertex"
Lcs_v1:
    .asciz "v1"
Lcs_goog_def:
    .asciz "https://generativelanguage.googleapis.com/v1beta"
Lcs_br_us1:
    .asciz "us-east-1"
Lcs_rad_def:
    .asciz "https://radius.pi.dev/v1"
Lcs_scheme:
    .asciz "://"

.zerofill __DATA,__bss,Lcurl_fns,64,3
.zerofill __DATA,__bss,Lprov_bss,PM_PROV_BLOB_BSS_LEN,3
.zerofill __DATA,__bss,Lprov_oc_sid,72,3

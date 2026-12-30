.include "pm_asm_abi.inc"
.include "pm_common_defs.inc"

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
Lhs_const_opts:
    .word PM_CURLOPT_FOLLOWLOCATION, 0
    .word PM_CURLOPT_SSL_VERIFYPEER, 1
    .word PM_CURLOPT_SSL_VERIFYHOST, 2
    .word PM_CURLOPT_NOPROGRESS, 0
    .word PM_CURLOPT_CONNECTTIMEOUT, 15
    .word PM_CURLOPT_LOW_SPEED_LIMIT, 1
    .word PM_CURLOPT_LOW_SPEED_TIME, 120
    .word PM_CURLOPT_NOSIGNAL, 1

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.p2align 2
l_jga:
    mov w3, #0
    b _pm_jgs_to_buf

.p2align 2
l_emit_role_txt:
    mov x9, x30
    bl _pm_pro_22m
    bl _pm_comma
    mov w1, w21
    ldp x2, x3, [x22, #OFF_MSG_TEXT]
    bl _pm_bkvn19_c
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
    bl _pm_sp
    mov w1, #SYS_RTLD_LAZY
    bl _dlopen
    cbz x0, Lcl_mark_fail
    mov x21, x0
    mov w0, #PS_CURL_SYMS
    bl _pm_sp
    mov x22, x0
    mov x23, #0
Lcl_dlsym:
    mov x0, x21
    mov x1, x22
    bl _dlsym
    cbz x0, Lcl_mark_fail
    str x0, [x19, x23, lsl #3]
    mov x0, x22
    bl _pm_cstr_next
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

.p2align 2
l_setopt:
    mov x3, x1
    mov w2, w0
    mov x0, x28
    mov x1, x27
    b l_curl_vcall

.p2align 2
l_prov_tu_id_name:
    mov x9, x30
    bl _pm_pro_22m
    mov x0, x19
    mov w1, w21
    bl _pm_cl_slot_get
    mov x22, x0
    cbz x22, Lptuin_ret
    mov x0, x20
    mov w1, #PS_ID
    add x2, x22, #OFF_CTC_ID
    bl l_jga
    mov x0, x20
    mov w1, #PS_NAME
    add x2, x22, #OFF_CTC_NAME
    bl l_jga
Lptuin_ret:
    mov x0, x22
    b _pm_ep_22

.p2align 2
l_prov_parse_stop_key:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #16
    mov x0, x20
    mov w1, w21
    mov x2, sp
    bl _pm_jgs
    cbz w0, Lpsk_ret
    ldp x0, x1, [sp]
    mov w2, #PS_STOP_TBL
    bl _pm_str_table_match
    tbnz w0, #31, Lpsk_ret
    mov w22, w0
    mov w0, #PS_STOP_VALS
    bl _pm_sp
    ldrb w11, [x0, w22, uxtw]
    str w11, [x19, #OFF_CS_STOP]
Lpsk_ret:
    b _pm_ep_22

.p2align 2
l_prov_parse_usage_key:
    cbz x1, Lpuk_ret0
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #16
    mov x0, x20
    mov w1, #PS_USAGE
    bl _pm_jog
    mov x20, x0
    cbz x20, Lpuk_done
    mov w0, #PS_USAGE_KEYS
    bl _pm_sp
    mov x21, x0
    mov w0, #PS_USAGE_OFFS
    bl _pm_sp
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
    add x11, x19, #OFF_CS_USAGE
    str x9, [x11, x10]
Lpuk_next:
    mov x0, x21
    bl _pm_cstr_next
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
    bl _pm_jog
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
    bl _pm_jog
    mov x23, x0
    cbz x23, Lpo_fin
    mov w1, #PS_CONTENT
    mov x2, sp
    bl _pm_jgs
    cbz w0, Lpo_tcs
    mov x0, x19
    ldp x1, x2, [sp]
    bl _pm_cl_emit_text
Lpo_tcs:
    mov x0, x23
    mov w1, #PS_TCALLS
    bl _pm_jog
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
    mov x0, x27
    mov w1, #PS_INDEX
    add x2, sp, #16
    bl _pm_jgn
    mov w1, #0
    cbz w0, Lpo_tcslot
    ldr d0, [sp, #16]
    fcvtzu x1, d0
    b Lpo_tcslot
Lpo_tc_nsse:
    ldr w1, [x19, #OFF_CS_TCCNT]
Lpo_tcslot:
    mov x0, x19
    bl _pm_cl_slot_get
    mov x28, x0
    cbz x28, Lpo_fin
    mov x0, x27
    mov w1, #PS_ID
    add x2, x28, #OFF_CTC_ID
    bl l_jga
    mov x0, x27
    mov w1, #PS_FUNCTION
    bl _pm_jog
    mov x27, x0
    cbz x27, Lpo_tcnext
    mov w1, #PS_NAME
    add x2, x28, #OFF_CTC_NAME
    bl l_jga
    mov x0, x27
    mov w1, #PS_ARGS
    add x2, x28, #OFF_CTC_ARGS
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
    ldr w9, [x19, #OFF_CS_EVCNT]
    add w9, w9, #1
    str w9, [x19, #OFF_CS_EVCNT]
    mov x0, x21
    mov x1, x22
    mov w2, #PS_DONE
    bl _pm_seq
    cbnz w0, Lhs_done
    mov x0, x19
    mov x1, x21
    mov x2, x22
    bl _pm_cl_parse_json
    cbz x0, Lhs_done
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lhs_done
    mov x23, x0
    ldr w9, [x19, #OFF_CS_KIND]
    cmp w9, #1
    b.ne Lhs_oai
    mov w1, #PS_TYPE
    mov x2, sp
    bl _pm_jgs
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
    mov w2, #PS_ANTH_EV_TBL
    bl _pm_str_table_match
    cbz w0, Lhs_a_ms
    cmp w0, #1
    b.eq Lhs_a_cbs
    cmp w0, #2
    b.eq Lhs_a_cbd
    cmp w0, #3
    b.eq Lhs_a_cbstop
    cmp w0, #4
    b.eq Lhs_a_md
    cmp w0, #5
    b.eq Lhs_a_err
    b Lhs_done
Lhs_a_ms:
    mov x0, x23
    mov w1, #PS_MESSAGE
    bl _pm_jog
    mov x1, x0
    mov x0, x19
    bl l_prov_parse_usage_key
    b Lhs_done
Lhs_a_cbs:
    mov x0, x23
    mov w1, #PS_CBLOCK
    bl _pm_jog
    mov x26, x0
    cbz x26, Lhs_a_cbstop
    mov w1, #PS_TYPE
    mov x2, sp
    bl _pm_jgs
    cbz w0, Lhs_a_cbstop
    ldp x0, x1, [sp]
    mov w2, #PS_TOOL_USE
    bl _pm_seq
    cbz w0, Lhs_a_cbstop
    ldr w27, [x19, #OFF_CS_TCCNT]
    str w27, [x19, #OFF_CS_GOTFIN]
    mov x0, x19
    mov x1, x26
    mov w2, w27
    bl l_prov_tu_id_name
    b Lhs_done
Lhs_a_cbd:
    mov x0, x23
    mov w1, #PS_DELTA
    bl _pm_jog
    mov x26, x0
    cbz x26, Lhs_done
    mov w1, #PS_TYPE
    mov x2, sp
    bl _pm_jgs
    cbz w0, Lhs_done
    ldp x27, x28, [sp]
    mov x0, x27
    mov x1, x28
    mov w2, #PS_TXT_DELTA
    bl _pm_seq
    cbz w0, Lhs_a_cbd_json
    mov x0, x26
    mov w1, #PS_TEXT
    mov x2, sp
    bl _pm_jgs
    cbz w0, Lhs_done
    mov x0, x19
    ldp x1, x2, [sp]
    bl _pm_cl_emit_text
    b Lhs_done
Lhs_a_cbd_json:
    mov x0, x27
    mov x1, x28
    mov w2, #PS_INJ_DELTA
    bl _pm_seq
    cbz w0, Lhs_done
    ldr w1, [x19, #OFF_CS_GOTFIN]
    tbnz w1, #31, Lhs_done
    mov x0, x19
    bl _pm_cl_slot_get
    cbz x0, Lhs_done
    add x2, x0, #OFF_CTC_ARGS
    mov x0, x26
    mov w1, #PS_PART_JSON
    bl l_jga
    b Lhs_done
Lhs_a_cbstop:
    mov w9, #-1
    str w9, [x19, #OFF_CS_GOTFIN]
    b Lhs_done
Lhs_a_md:
    mov x0, x23
    mov w1, #PS_DELTA
    bl _pm_jog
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
    mov w9, #1
    str w9, [x19, #OFF_CS_HASERR]
    mov x0, x23
    mov w1, #PS_ERROR
    bl _pm_jog
    mov x1, x0
    mov x0, x19
    bl _pm_cl_set_err_obj
    b Lhs_done
Lhs_oai:
    mov x0, x23
    mov w1, #PS_ERROR
    bl _pm_jog
    mov x1, x0
    mov x0, x19
    bl _pm_cl_set_err_obj
    mov x0, x19
    mov x1, x23
    mov w2, #1
    bl l_prov_parse_oai
Lhs_done:
    b _pm_ep_28

.p2align 2
l_prov_on_bytes:
    adrp x3, l_prov_handle_sse@PAGE
    add x3, x3, l_prov_handle_sse@PAGEOFF
    b _pm_cl_sse_on_bytes

.p2align 2
l_prov_parse_non_sse:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #16
    ldp x1, x2, [x19, #OFF_CS_RAW]
    mov x0, x19
    bl _pm_cl_parse_json
    cbz x0, Lpns_done
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lpns_done
    mov x22, x0
    mov w1, #PS_ERROR
    bl _pm_jog
    mov x1, x0
    mov x0, x19
    bl _pm_cl_set_err_obj
    cbnz w0, Lpns_done
    ldr w9, [x19, #OFF_CS_KIND]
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
    bl _pm_jog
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
    bl _pm_jgs
    cbz w0, Lpns_a_next
    ldp x27, x28, [sp]
    mov x0, x27
    mov x1, x28
    mov w2, #PS_TEXT
    bl _pm_seq
    cbz w0, Lpns_a_tu
    mov x0, x26
    mov w1, #PS_TEXT
    mov x2, sp
    bl _pm_jgs
    cbz w0, Lpns_a_next
    mov x0, x19
    ldp x1, x2, [sp]
    bl _pm_cl_emit_text
    b Lpns_a_next
Lpns_a_tu:
    mov x0, x27
    mov x1, x28
    mov w2, #PS_TOOL_USE
    bl _pm_seq
    cbz w0, Lpns_a_next
    ldr w2, [x19, #OFF_CS_TCCNT]
    mov x0, x19
    mov x1, x26
    bl l_prov_tu_id_name
    mov x27, x0
    cbz x27, Lpns_a_next
    mov x0, x26
    mov w1, #PS_INPUT
    bl _pm_jog
    cbz x0, Lpns_a_next
    add x1, x27, #OFF_CTC_ARGS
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
l_anth_norm_id:
    mov x9, x30
    bl _pm_pro_24m
    cbz x19, Lani_def
    ldrb w9, [x19]
    cbz w9, Lani_def
    mov x0, x19
    bl _strlen
    mov x21, x0
    mov x22, #47
    cmp x21, #64
    csel x22, x21, x22, ls
    mov x23, #0
Lani_loop:
    cmp x23, x22
    b.hs Lani_after
    ldrb w24, [x19, x23]
    cmp w24, #0x2d
    b.eq Lani_ok
    cmp w24, #0x5f
    b.eq Lani_ok
    mov w0, w24
    bl _pm_is_alnum
    cbnz w0, Lani_ok
    mov w24, #0x5f
Lani_ok:
    strb w24, [x20, x23]
    add x23, x23, #1
    b Lani_loop
Lani_after:
    cmp x21, #64
    b.hi Lani_hash
    strb wzr, [x20, x22]
    mov x0, x20
    b _pm_ep_24
Lani_hash:
    mov w10, #0x5f
    strb w10, [x20, #47]
    mov x0, x19
    mov x1, x21
    bl _pm_fnv1a64
    mov x21, x0
    mov w0, #CS_HEX_UP
    bl _pm_sp
    mov x11, x0
    mov x9, #0
Lani_hex:
    cmp x9, #16
    b.hs Lani_hdone
    lsr x10, x21, #60
    ldrb w12, [x11, x10]
    add x13, x9, #48
    strb w12, [x20, x13]
    lsl x21, x21, #4
    add x9, x9, #1
    b Lani_hex
Lani_hdone:
    strb wzr, [x20, #64]
    mov x0, x20
    b _pm_ep_24
Lani_def:
    movz x9, #0x6f74
    movk x9, #0x6c6f, lsl #16
    movk x9, #0x5f75, lsl #32
    movk x9, #0x0030, lsl #48
    str x9, [x20]
    mov x0, x20
    b _pm_ep_24

.p2align 2
l_prov_build_body:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #144
    mov x23, x4
    mov x24, x5
    mov w25, w6
    stp x24, x25, [sp, #0]
    mov w1, #PS_SCR_HDR
    mov x2, sp
    bl _pm_jemit19
    mov x0, x22
    mov x1, x23
    add x2, sp, #48
    bl _pm_cl_find_img_user
    str x0, [sp, #56]
    ldr x24, [sp, #48]
    cmp w20, #1
    b.ne Lpbb_oai_hdr
    mov x0, sp
    mov x1, #128
    bl _pm_buf_init
    mov x0, sp
    mov x1, x21
    mov x2, x22
    mov x3, x23
    bl _pm_collect_sys
    ldp x2, x3, [sp]
    cbz x3, Lpbb_asys_free
    mov w1, #PS_J_SYSTEM
    bl _pm_bkvn19
Lpbb_asys_free:
    mov x0, sp
    bl _pm_buf_free
    mov x0, x19
    mov x1, x21
    mov w2, #TOOL_FMT_ANTH
    bl _pm_emit_tools_json
    mov w1, #PS_J_MSGS
    bl _pm_bcs19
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
    bl _pm_comma19
    mov w1, #PS_J_R_AARR
    bl _pm_bcs19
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
    bl _pm_comma19
    ldr x10, [x27, #OFF_MSG_TCS]
    add x10, x10, x25, lsl #5
    str x10, [sp, #48]
    ldr x0, [x10, #OFF_TC_ID]
    add x1, sp, #64
    bl l_anth_norm_id
    mov w1, #PS_J_BLK_TU
    mov x2, x0
    bl _pm_bkv19
    ldr x10, [sp, #48]
    mov w1, #PS_J_K_NAME
    ldr x2, [x10, #OFF_TC_NAME]
    bl _pm_bkv19
    mov w1, #PS_J_K_INPUT
    bl _pm_bcs19
    ldr x10, [sp, #48]
    mov x0, x19
    ldp x1, x2, [x10, #OFF_TC_ARGS]
    bl _pm_append_raw_json
    mov w1, #0x7d
    bl _pm_bch19
    add x25, x25, #1
    b Lpbb_a_tcl
Lpbb_a_atce:
    mov w1, #PS_J_ARR_END
    bl _pm_bcs19
    add x26, x26, #1
    b Lpbb_a_mloop
Lpbb_a_tr:
    add x1, sp, #32
    bl _pm_comma19
    mov w1, #PS_J_R_UARR
    bl _pm_bcs19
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
    bl _pm_comma19
    ldr x0, [x27, #OFF_MSG_TCID]
    add x1, sp, #64
    bl l_anth_norm_id
    mov w1, #PS_J_BLK_TR
    mov x2, x0
    bl _pm_bkv19
    mov w1, #PS_J_K_CONT
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl _pm_bkvn19
    mov w1, #PS_J_K_ISERR
    bl _pm_bcs19
    ldrb w9, [x27, #OFF_MSG_IS_ERR]
    mov w1, #PS_TRUE
    mov w2, #PS_FALSE
    cmp w9, #0
    csel w1, w1, w2, ne
    bl _pm_bcs19
    mov w1, #0x7d
    bl _pm_bch19
    add x26, x26, #1
    b Lpbb_a_trl
Lpbb_a_tre:
    mov w1, #PS_J_ARR_END
    bl _pm_bcs19
    b Lpbb_a_mloop
Lpbb_oai_hdr:
    mov x0, x19
    mov x1, x21
    mov w2, #TOOL_FMT_OAI_CHAT
    bl _pm_emit_tools_json
    mov w1, #PS_J_MSGS
    bl _pm_bcs19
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
    bl _pm_bkv19_c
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
    bl _pm_comma19
    mov w1, #PS_J_R_ASST
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl _pm_bkvn19
    ldr x28, [x27, #OFF_MSG_TC_CNT]
    cbz x28, Lpbb_o_aend
    mov w1, #PS_J_K_TCS
    bl _pm_bcs19
    mov x25, #0
Lpbb_o_tcl:
    cmp x25, x28
    b.hs Lpbb_o_tce
    cbz x25, Lpbb_o_tc0
    mov w1, #0x2c
    bl _pm_bch19
Lpbb_o_tc0:
    ldr x10, [x27, #OFF_MSG_TCS]
    add x10, x10, x25, lsl #5
    str x10, [sp, #48]
    mov w1, #PS_J_OA_TC0
    ldr x2, [x10, #OFF_TC_ID]
    bl _pm_bkv19
    ldr x10, [sp, #48]
    mov w1, #PS_J_OA_TCFN
    ldr x2, [x10, #OFF_TC_NAME]
    bl _pm_bkv19
    ldr x10, [sp, #48]
    ldp x2, x3, [x10, #OFF_TC_ARGS]
    cbz x2, Lpbb_o_argdef
    cbnz x3, Lpbb_o_argok
Lpbb_o_argdef:
    mov w0, #PS_EOBJ
    bl _pm_sp
    mov x2, x0
    mov x3, #2
Lpbb_o_argok:
    mov w1, #PS_J_OA_TCARG
    bl _pm_bkvn19
    mov w1, #PS_J_CC
    bl _pm_bcs19
    add x25, x25, #1
    b Lpbb_o_tcl
Lpbb_o_tce:
    mov w1, #0x5d
    bl _pm_bch19
Lpbb_o_aend:
    mov w1, #0x7d
    bl _pm_bch19
    b Lpbb_o_mnext
Lpbb_o_tool:
    add x1, sp, #32
    bl _pm_comma19
    mov w1, #PS_J_R_TOOL
    ldr x2, [x27, #OFF_MSG_TCID]
    bl _pm_bkv19
    mov w1, #PS_J_K_CONT
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl _pm_bkvn19
    b Lpbb_o_aend
Lpbb_o_mnext:
    add x26, x26, #1
    b Lpbb_o_mloop
Lpbb_image:
    add x1, sp, #32
    bl _pm_comma19
    mov w1, #PS_J_R_UARR
    bl _pm_bcs19
    mov w1, #PS_J_BLK_TXT
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl _pm_bkvn19
    mov x0, x19
    ldr x1, [sp, #56]
    mov w2, #PS_SCR_IMG_A
    mov w9, #PS_SCR_IMG_O
    cmp w20, #1
    csel w2, w2, w9, eq
    bl _pm_cl_emit_img
    cbnz w0, Lpbb_return
    cmp w20, #1
    b.ne Lpbb_o_mnext
    add x26, x26, #1
    b Lpbb_a_mloop
Lpbb_end:
    mov w1, #PS_J_ARR_END
    bl _pm_bcs19
    mov w0, #0
Lpbb_return:
    b _pm_ep_28

.p2align 2
l_is_opencode_req:
    mov x9, x30
    bl _pm_pro_20m
    cbz x19, Lior_prov
    mov x0, x19
    mov w1, #PS_OC_HOST
    bl _pm_sstrstr
    cbnz x0, Lior_yes
Lior_prov:
    cbz x20, Lior_no
    ldr x19, [x20, #OFF_PCFG_PNAME]
    cbz x19, Lior_no
    mov w0, #PS_OC_HOST
    bl _pm_sp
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
    add x0, x19, #8
    mov x1, #64
    mov w2, #PS_HDR_OCSID
    bl _pm_snpr_id
    mov x1, #2
    stlr x1, [x19]
    b Losh_done
Losh_wait:
    bl _sched_yield
    b Losh_spin
Losh_done:
    add x0, x19, #8
    b _pm_ep_22

.globl _pm_provider_detect
.p2align 2
_pm_provider_detect:
    mov x9, x30
    bl _pm_pro_20m
    bl _pm_str_ensure
    cbz x19, Lpd_env
    ldr w0, [x19, #OFF_PCFG_KIND]
    cbnz w0, Lpd_ret
    ldr x20, [x19, #OFF_PCFG_URL]
    cbz x20, Lpd_model
    ldrb w9, [x20]
    cbz w9, Lpd_model
    mov x0, x20
    mov w1, #PS_ANTH
    bl _pm_sstrstr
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
    bl _pm_sp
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
    mov w0, #PS_ENV_LIST
    bl _pm_sp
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
    bl _pm_cstr_next
    mov x19, x0
    add w20, w20, #1
    b Lpd_eloop
Lpd_anth:
    mov w0, #1
Lpd_ret:
    b _pm_ep_20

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
    bl _pm_str_ensure
    mov x0, x19
    bl _pm_has_crlf
    cbz w0, Lhs_cload
    mov w0, #PS_ERR_HDR_CRLF
    b Lhs_err_ps
Lhs_cload:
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
    ldr x0, [x20], #8
    cbz x0, Lhs_opts
    str x0, [sp, #24]
    bl _pm_has_crlf
    cbz w0, Lhs_hadd
    mov x0, x27
    ldr x9, [x26, #OFF_CF_CLEANUP]
    blr x9
    cbz x28, Lhs_hcrlf_err
    mov x0, x28
    ldr x9, [x26, #OFF_CF_SLIST_FREE]
    blr x9
Lhs_hcrlf_err:
    mov w0, #PS_ERR_HDR_CRLF
    b Lhs_err_ps
Lhs_hadd:
    mov x0, x28
    ldr x1, [sp, #24]
    ldr x9, [x26, #OFF_CF_SLIST_APP]
    blr x9
    mov x28, x0
    b Lhs_hl
Lhs_opts:
    str x28, [sp, #32]
    ldr x28, [x26, #OFF_CF_SETOPT]
    mov w0, #PM_CURLOPT_URL
    mov x1, x19
    bl l_setopt
    mov w0, #PS_UA
    bl _pm_sp
    mov x1, x0
    mov w0, #PM_CURLOPT_USERAGENT
    bl l_setopt
    adrp x19, Lhs_const_opts@PAGE
    add x19, x19, Lhs_const_opts@PAGEOFF
    mov w20, #8
Lhs_co_l:
    ldp w0, w1, [x19], #8
    bl l_setopt
    subs w20, w20, #1
    b.ne Lhs_co_l
    ldr x1, [sp, #32]
    cbz x1, Lhs_body
    mov w0, #PM_CURLOPT_HTTPHEADER
    bl l_setopt
Lhs_body:
    cbz x21, Lhs_cbs
    mov w0, #PM_CURLOPT_POST
    mov x1, #1
    bl l_setopt
    mov w0, #PM_CURLOPT_POSTFIELDS
    mov x1, x21
    bl l_setopt
    mov w0, #PM_CURLOPT_POSTFIELDSIZE
    mov x1, x22
    bl l_setopt
Lhs_cbs:
    mov w0, #PM_CURLOPT_WRITEFUNCTION
    adrp x1, l_hs_write_cb@PAGE
    add x1, x1, l_hs_write_cb@PAGEOFF
    bl l_setopt
    mov w0, #PM_CURLOPT_WRITEDATA
    mov x1, sp
    bl l_setopt
    mov w0, #PM_CURLOPT_XFERINFOFUNCTION
    adrp x1, l_hs_prog_cb@PAGE
    add x1, x1, l_hs_prog_cb@PAGEOFF
    bl l_setopt
    mov w0, #PM_CURLOPT_XFERINFODATA
    mov x1, sp
    bl l_setopt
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
    sub sp, sp, #16
    str x28, [sp, #0]
    mov x0, x24
    mov x1, x25
    mov w2, #PS_CURL_ERR_FMT
    bl _pm_snpr_id
    add sp, sp, #16
Lhs_ret:
    mov w0, w28
    b _pm_ep_28
Lhs_err_ps:
    cbz x24, Lhs_m1
    cbz x25, Lhs_m1
    bl _pm_sp
    mov x1, x0
    mov x0, x24
    sub x2, x25, #1
    bl _pm_strcpy_n
Lhs_m1:
    mov w0, #-1
    b _pm_ep_28

.globl _pm_provider_stream
.p2align 2
_pm_provider_stream:
    mov x9, x30
    bl _pm_pro_28
    sub sp, sp, #432
    mov x19, x8
    mov x20, x0
    mov x21, x1
    mov x22, x2
    mov x23, x5
    stp x3, x4, [sp, #0]
    str xzr, [sp, #152]
    bl _pm_str_ensure
    mov x0, x19
    mov x1, x22
    bl _pm_cl_abort_if
    cbnz w0, Lpst_exit
    mov x0, x23
    bl _pm_provider_detect
    mov w24, w0
    cmp w24, #3
    b.lo Lpst_after_disp
    mov x8, x19
    mov x0, x20
    mov x1, x21
    mov x2, x22
    ldp x3, x4, [sp, #0]
    mov x5, x23
    cmp w24, #5
    b.lo Lpst_d_resp
    cmp w24, #7
    b.lo Lpst_d_goog
    b.eq Lpst_d_mis
    cmp w24, #8
    b.eq Lpst_d_bed
    bl _pm_pi_messages_stream
    b Lpst_exit
Lpst_d_resp:
    bl _pm_responses_stream
    b Lpst_exit
Lpst_d_goog:
    bl _pm_google_stream
    b Lpst_exit
Lpst_d_mis:
    bl _pm_mistral_stream
    b Lpst_exit
Lpst_d_bed:
    bl _pm_bedrock_stream
    b Lpst_exit
Lpst_after_disp:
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
    mov x3, x22
    bl _pm_catalog_resolve_key_sig
    cmp w0, #0
    b.lt Lpst_key_ovf
    cbz w0, Lpst_key_fb
    ldr x25, [sp, #152]
    b Lpst_key_done
Lpst_key_ovf:
    mov x0, x19
    mov w1, #PS_ERR_KEYLEN
    bl _pm_cl_make_err_id
    b Lpst_exit
Lpst_key_fb:
    ldr x9, [x23, #OFF_PCFG_KEYENV]
    cbnz x9, Lpst_key_empty
    ldr x9, [x23, #OFF_PCFG_PNAME]
    cbnz x9, Lpst_key_empty
    ldrb w9, [x23, #OFF_PCFG_ASRC]
    cbnz w9, Lpst_key_empty
Lpst_key_std:
    mov w0, #PS_ENV_AKEY
    mov w9, #PS_ENV_OKEY
    cmp w24, #1
    csel w0, w0, w9, eq
    bl _pm_senv
    mov x25, x0
    cbz x25, Lpst_key_empty
    ldrb w9, [x25]
    cbz w9, Lpst_key_empty
    mov x0, x25
    bl _strlen
    cmp x0, #PM_AUTH_KEY_MAX_V
    b.hs Lpst_key_ovf
    b Lpst_key_done
Lpst_key_empty:
    mov x25, #0
Lpst_key_done:
    str x25, [sp, #24]
    add x0, sp, #32
    mov w1, #2
    mov x2, #128
    bl _pm_buf_init_n
    mov w2, #PS_ENV_AURL
    mov w9, #PS_ENV_OURL
    mov w3, #PS_DEF_AURL
    mov w10, #PS_DEF_OURL
    cmp w24, #1
    csel w2, w2, w9, eq
    csel w3, w3, w10, eq
    add x0, sp, #32
    mov x1, x23
    bl _pm_cl_url_base
    ldr x0, [sp, #(32 + OFF_BUF_DATA)]
    mov w1, #PS_DEF_AURL
    mov w9, #PS_DEF_OURL
    cmp w24, #1
    csel w1, w1, w9, eq
    bl _pm_scmp
    cmp w0, #0
    cset w26, eq
    mov w27, #PS_P_V1MSG
    mov w9, #PS_P_V1CHAT
    cmp w24, #1
    csel w27, w27, w9, eq
    add w28, w27, #3
    ldp x0, x1, [sp, #32]
    mov w2, w28
    bl _pm_sends
    cbnz w0, Lpst_url_done
    ldp x0, x1, [sp, #32]
    mov w9, #0
    cmp x1, #3
    b.lo Lpst_chk_compat
    add x10, x0, x1
    ldrb w11, [x10, #-3]
    cmp w11, #0x2f
    b.ne Lpst_chk_compat
    ldrb w11, [x10, #-2]
    cmp w11, #0x76
    b.ne Lpst_chk_compat
    ldrb w11, [x10, #-1]
    sub w11, w11, #0x30
    cmp w11, #10
    cset w9, lo
    cbnz w9, Lpst_addp
Lpst_chk_compat:
    ldp x0, x1, [sp, #32]
    mov w2, #PS_P_COMPAT
    bl _pm_sends
    mov w9, w0
Lpst_addp:
    cmp w9, #0
    csel w1, w28, w27, ne
    add x0, sp, #32
    bl _pm_bcs
Lpst_url_done:
    mov x28, #0
    cbnz x25, Lpst_model
    cbz w26, Lpst_model
    mov w1, #PS_ERR_AKEY
    mov w9, #PS_ERR_OKEY
    cmp w24, #1
    csel w1, w1, w9, eq
    mov x0, x19
    bl _pm_cl_make_err_id
    b Lpst_clean
Lpst_model:
    mov w1, #PS_DEF_AMOD
    mov w9, #PS_DEF_OMOD
    cmp w24, #1
    csel w1, w1, w9, eq
    mov x0, x23
    bl _pm_cl_resolve_model
    mov x26, x0
    mov w27, w1
    add x0, sp, #56
    mov w1, w24
    mov x2, x23
    mov x3, x20
    mov x4, x21
    mov x5, x26
    mov w6, w27
    bl l_prov_build_body
    cbz w0, Lpst_mk_state
    mov x0, x19
    mov w1, #PS_IMAGE_ERR
    bl _pm_cl_make_err_id
    b Lpst_clean
Lpst_mk_state:
    mov w0, w24
    mov x1, x22
    ldp x2, x3, [sp, #0]
    bl _pm_cl_state_new
    mov x28, x0
    cbz x28, Lpst_clean
    mov w9, #-1
    str w9, [x28, #OFF_CS_GOTFIN]
    add x26, sp, #112
    mov w0, #PS_HDR_CT
    bl _pm_sp
    str x0, [x26], #8
    cmp w24, #1
    b.ne Lpst_hdr_oc
    mov w0, #PS_HDR_AVER
    bl _pm_sp
    str x0, [x26], #8
Lpst_hdr_oc:
    ldr x0, [sp, #(32 + OFF_BUF_DATA)]
    mov x1, x23
    bl l_is_opencode_req
    cbz w0, Lpst_hdr_key
    bl l_oc_session_hdr
    str x0, [x26], #8
Lpst_hdr_key:
    stp xzr, xzr, [sp, #80]
    str xzr, [sp, #96]
    ldr x25, [sp, #24]
    cbz x25, Lpst_hdr_end
    add x0, sp, #80
    mov x1, #128
    bl _pm_buf_init
    mov w1, #PS_HDR_AKEY
    mov w9, #PS_HDR_AUTH
    cmp w24, #1
    csel w1, w1, w9, eq
    cbz x23, Lpst_hdr_kadd
    ldrb w9, [x23, #OFF_PCFG_AFLAGS]
    tst w9, #PM_AFLAG_CF_AIG_V
    b.eq Lpst_hdr_kbr
    mov w1, #PS_HDR_CFAIG
    b Lpst_hdr_kadd
Lpst_hdr_kbr:
    tst w9, #PM_AFLAG_BEARER_V
    b.eq Lpst_hdr_kadd
    mov w1, #PS_HDR_AUTH
Lpst_hdr_kadd:
    add x0, sp, #80
    mov x2, x25
    mov x3, x26
    bl _pm_cl_hdr_kv
    mov x26, x0
Lpst_hdr_end:
    str xzr, [x26]
    ldr x0, [sp, #(32 + OFF_BUF_DATA)]
    add x1, sp, #112
    add x2, sp, #56
    mov x3, x22
    adrp x4, l_prov_on_bytes@PAGE
    add x4, x4, l_prov_on_bytes@PAGEOFF
    mov x5, x28
    add x6, sp, #16
    add x7, sp, #160
    bl _pm_cl_http_post
    mov w27, w0
    add x0, sp, #80
    bl _pm_buf_zero_free
    mov x0, x28
    adrp x1, l_prov_handle_sse@PAGE
    add x1, x1, l_prov_handle_sse@PAGEOFF
    bl _pm_cl_sse_end
    mov x0, x19
    mov x1, x22
    bl _pm_cl_abort_if
    cbnz w0, Lpst_clean
    ldr x25, [sp, #16]
    cbnz w27, Lpst_do_err
    cmp x25, #400
    b.ge Lpst_do_err
    ldr w9, [x28, #OFF_CS_HASERR]
    cbnz w9, Lpst_do_err
    ldr w9, [x28, #OFF_CS_EVCNT]
    cbnz w9, Lpst_fin
    mov x0, x28
    bl l_prov_parse_non_sse
    ldr w9, [x28, #OFF_CS_HASERR]
    cbz w9, Lpst_fin
Lpst_do_err:
    add x0, sp, #80
    mov x1, #256
    bl _pm_buf_init
    cmp x25, #400
    b.lt Lpst_err_curl_rc
    str x25, [sp, #104]
    add x0, sp, #80
    mov w1, #RS_SCR_HTTP_ERR
    add x2, sp, #104
    bl _pm_jemit
    b Lpst_err_body
Lpst_err_curl_rc:
    cbz w27, Lpst_err_body
    add x0, sp, #80
    add x1, sp, #160
    bl _pm_buf_append_cstr
    ldr x9, [x28, #(OFF_CS_ERR + OFF_BUF_LEN)]
    ldr x10, [x28, #(OFF_CS_RAW + OFF_BUF_LEN)]
    orr x9, x9, x10
    cbz x9, Lpst_err_emit
    add x0, sp, #80
    mov w1, #PS_COLSP
    bl _pm_bcs
Lpst_err_body:
    ldp x1, x2, [x28, #OFF_CS_ERR]
    cbnz x2, Lpst_err_app
    ldp x1, x2, [x28, #OFF_CS_RAW]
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
    bl _pm_cl_make_err
    add x0, sp, #80
    bl _pm_buf_free
    b Lpst_clean
Lpst_fin:
    mov x0, x19
    mov x1, x28
    mov w2, #0
    bl _pm_cl_build_msg
Lpst_clean:
    add x0, sp, #32
    mov w1, #2
    bl _pm_buf_free_n
    mov x0, x28
    bl _pm_cl_state_free
Lpst_exit:
    ldr x0, [sp, #152]
    mov w1, #PM_AUTH_KEY_MAX_V
    bl _pm_zero_free
    b _pm_ep_28

.zerofill __DATA,__bss,Lcurl_fns,64,3
.zerofill __DATA,__bss,Lprov_oc_sid,72,3

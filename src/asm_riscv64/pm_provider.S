.include "pm_asm_abi_linux_riscv64.inc"
.include "pm_common_defs.inc"

.equ OFF_CF_INIT, 0
.equ OFF_CF_SETOPT, 8
.equ OFF_CF_SLIST_APP, 16
.equ OFF_CF_PERFORM, 24
.equ OFF_CF_GETINFO, 32
.equ OFF_CF_SLIST_FREE, 40
.equ OFF_CF_CLEANUP, 48
.equ OFF_CF_STATE, 56

.section .rodata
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

Lcurl_so_list:
    .asciz "libcurl.so.4"
    .asciz "libcurl-gnutls.so.4"
    .asciz "libcurl.so"
    .byte 0

Lerr_curl_so:
    .asciz "Failed to load libcurl.so.4"

.text

.p2align 2
l_jga:
    li a3, 0
    tail pm_jgs_to_buf

.p2align 2
l_emit_role_txt:
    mv t0, ra
    call pm_pro_22m
    call pm_comma
    mv a1, s3
    ld a2, OFF_MSG_TEXT(s4)
    ld a3, OFF_MSG_TEXT_LEN(s4)
    call pm_bkvn19_c
    tail pm_ep_22

.p2align 2
l_curl_load:
    mv t0, ra
    call pm_pro_24
    lla s1, Lcurl_fns
    addi s2, s1, OFF_CF_STATE
Lcl_spin:
    lr.d.aq t0, (s2)
    li t1, 2
    beq t0, t1, Lcl_ok
    li t1, 3
    beq t0, t1, Lcl_fail
    bnez t0, Lcl_wait
    li t1, 1
    sc.d.rl t2, t1, (s2)
    bnez t2, Lcl_spin
    lla s4, Lcurl_so_list
Lcl_try_so:
    lbu t0, 0(s4)
    beqz t0, Lcl_mark_fail
    mv a0, s4
    li a1, SYS_RTLD_LAZY
    call dlopen
    bnez a0, Lcl_dlopen_ok
    mv a0, s4
    call pm_cstr_next
    mv s4, a0
    j Lcl_try_so
Lcl_dlopen_ok:
    mv s3, a0
    li a0, PS_CURL_SYMS
    call pm_sp
    mv s4, a0
    li s5, 0
Lcl_dlsym:
    mv a0, s3
    mv a1, s4
    call dlsym
    beqz a0, Lcl_mark_fail
    slli t0, s5, 3
    add t0, s1, t0
    sd a0, 0(t0)
    mv a0, s4
    call pm_cstr_next
    mv s4, a0
    addi s5, s5, 1
    li t0, 7
    bltu s5, t0, Lcl_dlsym
    li t0, 2
    fence rw, w
    sd t0, 0(s2)
Lcl_ok:
    li a0, 1
    j Lcl_ret
Lcl_wait:
    call sched_yield
    j Lcl_spin
Lcl_mark_fail:
    li t0, 3
    fence rw, w
    sd t0, 0(s2)
Lcl_fail:
    li a0, 0
Lcl_ret:
    tail pm_ep_24

.p2align 2
l_curl_vcall:
    mv t0, a0
    mv a0, a1
    sext.w a1, a2
    mv a2, a3
    jr t0

.p2align 2
l_setopt:
    mv a2, a1
    sext.w a1, a0
    mv a0, s9
    jr s10

.p2align 2
l_prov_tu_id_name:
    mv t0, ra
    call pm_pro_22m
    mv a0, s1
    mv a1, s3
    call pm_cl_slot_get
    mv s4, a0
    beqz s4, Lptuin_ret
    mv a0, s2
    li a1, PS_ID
    addi a2, s4, OFF_CTC_ID
    call l_jga
    mv a0, s2
    li a1, PS_NAME
    addi a2, s4, OFF_CTC_NAME
    call l_jga
Lptuin_ret:
    mv a0, s4
    tail pm_ep_22

.p2align 2
l_prov_parse_stop_key:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -16
    mv a0, s2
    mv a1, s3
    mv a2, sp
    call pm_jgs
    beqz a0, Lpsk_ret
    ld a0, 0(sp)
    ld a1, 8(sp)
    li a2, PS_STOP_TBL
    call pm_str_table_match
    bltz a0, Lpsk_ret
    mv s4, a0
    li a0, PS_STOP_VALS
    call pm_sp
    add t0, a0, s4
    lbu t0, 0(t0)
    sw t0, OFF_CS_STOP(s1)
Lpsk_ret:
    tail pm_ep_22

.p2align 2
l_prov_parse_usage_key:
    beqz a1, Lpuk_ret0
    mv t0, ra
    call pm_pro_24m
    addi sp, sp, -16
    mv a0, s2
    li a1, PS_USAGE
    call pm_jog
    mv s2, a0
    beqz s2, Lpuk_done
    li a0, PS_USAGE_KEYS
    call pm_sp
    mv s3, a0
    li a0, PS_USAGE_OFFS
    call pm_sp
    mv s4, a0
    li s5, 0
Lpuk_loop:
    lbu t0, 0(s3)
    beqz t0, Lpuk_done
    mv a0, s2
    mv a1, s3
    mv a2, sp
    call pm_json_get_num
    beqz a0, Lpuk_next
    fld fa0, 0(sp)
    fcvt.lu.d t0, fa0, rtz
    add t1, s4, s5
    lbu t1, 0(t1)
    addi t2, s1, OFF_CS_USAGE
    add t2, t2, t1
    sd t0, 0(t2)
Lpuk_next:
    mv a0, s3
    call pm_cstr_next
    mv s3, a0
    addi s5, s5, 1
    j Lpuk_loop
Lpuk_done:
    tail pm_ep_24
Lpuk_ret0:
    ret

.p2align 2
l_prov_parse_oai:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -32
    mv a0, s2
    li a1, PS_CHOICES
    call pm_jog
    beqz a0, Lpo_usg
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 4
    bne t0, t1, Lpo_usg
    ld t1, OFF_JVAL_ARR_ITEMS(a0)
    ld t0, OFF_JVAL_ARR_COUNT(a0)
    beqz t0, Lpo_usg
    ld s4, 0(t1)
    beqz s4, Lpo_usg
    li a1, PS_DELTA
    bnez s3, Lpo_key_ok
    li a1, PS_MESSAGE
Lpo_key_ok:
    mv a0, s4
    call pm_jog
    mv s5, a0
    beqz s5, Lpo_fin
    li a1, PS_CONTENT
    mv a2, sp
    call pm_jgs
    beqz a0, Lpo_tcs
    mv a0, s1
    ld a1, 0(sp)
    ld a2, 8(sp)
    call pm_cl_emit_text
Lpo_tcs:
    mv a0, s5
    li a1, PS_TCALLS
    call pm_jog
    beqz a0, Lpo_fin
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 4
    bne t0, t1, Lpo_fin
    ld s6, OFF_JVAL_ARR_ITEMS(a0)
    ld s7, OFF_JVAL_ARR_COUNT(a0)
    li s8, 0
Lpo_tcloop:
    bgeu s8, s7, Lpo_fin
    slli t0, s8, 3
    add t0, s6, t0
    ld s9, 0(t0)
    beqz s9, Lpo_tcnext
    beqz s3, Lpo_tc_nsse
    mv a0, s9
    li a1, PS_INDEX
    addi a2, sp, 16
    call pm_jgn
    li a1, 0
    beqz a0, Lpo_tcslot
    fld fa0, 16(sp)
    fcvt.lu.d a1, fa0, rtz
    j Lpo_tcslot
Lpo_tc_nsse:
    lwu a1, OFF_CS_TCCNT(s1)
Lpo_tcslot:
    mv a0, s1
    call pm_cl_slot_get
    mv s10, a0
    beqz s10, Lpo_fin
    mv a0, s9
    li a1, PS_ID
    addi a2, s10, OFF_CTC_ID
    call l_jga
    mv a0, s9
    li a1, PS_FUNCTION
    call pm_jog
    mv s9, a0
    beqz s9, Lpo_tcnext
    li a1, PS_NAME
    addi a2, s10, OFF_CTC_NAME
    call l_jga
    mv a0, s9
    li a1, PS_ARGS
    addi a2, s10, OFF_CTC_ARGS
    call l_jga
Lpo_tcnext:
    addi s8, s8, 1
    j Lpo_tcloop
Lpo_fin:
    mv a0, s1
    mv a1, s4
    li a2, PS_FIN_RSN
    call l_prov_parse_stop_key
Lpo_usg:
    mv a0, s1
    mv a1, s2
    call l_prov_parse_usage_key
    tail pm_ep_28

.p2align 2
l_prov_handle_sse:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -16
    ld s3, OFF_SSEV_DATA(s2)
    ld s4, OFF_SSEV_LEN(s2)
    beqz s3, Lhs_done
    beqz s4, Lhs_done
    lwu t0, OFF_CS_EVCNT(s1)
    addi t0, t0, 1
    sw t0, OFF_CS_EVCNT(s1)
    mv a0, s3
    mv a1, s4
    li a2, PS_DONE
    call pm_seq
    bnez a0, Lhs_done
    mv a0, s1
    mv a1, s3
    mv a2, s4
    call pm_cl_parse_json
    beqz a0, Lhs_done
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 5
    bne t0, t1, Lhs_done
    mv s5, a0
    lw t0, OFF_CS_KIND(s1)
    li t1, 1
    bne t0, t1, Lhs_oai
    li a1, PS_TYPE
    mv a2, sp
    call pm_jgs
    bnez a0, Lhs_a_evok
    ld s6, OFF_SSEV_EVENT(s2)
    beqz s6, Lhs_done
    mv a0, s6
    call strlen
    mv s7, a0
    j Lhs_a_disp
Lhs_a_evok:
    ld s6, 0(sp)
    ld s7, 8(sp)
Lhs_a_disp:
    mv a0, s6
    mv a1, s7
    li a2, PS_ANTH_EV_TBL
    call pm_str_table_match
    beqz a0, Lhs_a_ms
    li t0, 1
    beq a0, t0, Lhs_a_cbs
    li t0, 2
    beq a0, t0, Lhs_a_cbd
    li t0, 3
    beq a0, t0, Lhs_a_cbstop
    li t0, 4
    beq a0, t0, Lhs_a_md
    li t0, 5
    beq a0, t0, Lhs_a_err
    j Lhs_done
Lhs_a_ms:
    mv a0, s5
    li a1, PS_MESSAGE
    call pm_jog
    mv a1, a0
    mv a0, s1
    call l_prov_parse_usage_key
    j Lhs_done
Lhs_a_cbs:
    mv a0, s5
    li a1, PS_CBLOCK
    call pm_jog
    mv s8, a0
    beqz s8, Lhs_a_cbstop
    li a1, PS_TYPE
    mv a2, sp
    call pm_jgs
    beqz a0, Lhs_a_cbstop
    ld a0, 0(sp)
    ld a1, 8(sp)
    li a2, PS_TOOL_USE
    call pm_seq
    beqz a0, Lhs_a_cbstop
    lwu s9, OFF_CS_TCCNT(s1)
    sw s9, OFF_CS_GOTFIN(s1)
    mv a0, s1
    mv a1, s8
    mv a2, s9
    call l_prov_tu_id_name
    j Lhs_done
Lhs_a_cbd:
    mv a0, s5
    li a1, PS_DELTA
    call pm_jog
    mv s8, a0
    beqz s8, Lhs_done
    li a1, PS_TYPE
    mv a2, sp
    call pm_jgs
    beqz a0, Lhs_done
    ld s9, 0(sp)
    ld s10, 8(sp)
    mv a0, s9
    mv a1, s10
    li a2, PS_TXT_DELTA
    call pm_seq
    beqz a0, Lhs_a_cbd_json
    mv a0, s8
    li a1, PS_TEXT
    mv a2, sp
    call pm_jgs
    beqz a0, Lhs_done
    mv a0, s1
    ld a1, 0(sp)
    ld a2, 8(sp)
    call pm_cl_emit_text
    j Lhs_done
Lhs_a_cbd_json:
    mv a0, s9
    mv a1, s10
    li a2, PS_INJ_DELTA
    call pm_seq
    beqz a0, Lhs_done
    lw a1, OFF_CS_GOTFIN(s1)
    bltz a1, Lhs_done
    mv a0, s1
    call pm_cl_slot_get
    beqz a0, Lhs_done
    addi a2, a0, OFF_CTC_ARGS
    mv a0, s8
    li a1, PS_PART_JSON
    call l_jga
    j Lhs_done
Lhs_a_cbstop:
    li t0, -1
    sw t0, OFF_CS_GOTFIN(s1)
    j Lhs_done
Lhs_a_md:
    mv a0, s5
    li a1, PS_DELTA
    call pm_jog
    beqz a0, Lhs_a_md_usg
    mv a1, a0
    mv a0, s1
    li a2, PS_STOP_RSN
    call l_prov_parse_stop_key
Lhs_a_md_usg:
    mv a0, s1
    mv a1, s5
    call l_prov_parse_usage_key
    j Lhs_done
Lhs_a_err:
    li t0, 1
    sw t0, OFF_CS_HASERR(s1)
    mv a0, s5
    li a1, PS_ERROR
    call pm_jog
    mv a1, a0
    mv a0, s1
    call pm_cl_set_err_obj
    j Lhs_done
Lhs_oai:
    mv a0, s5
    li a1, PS_ERROR
    call pm_jog
    mv a1, a0
    mv a0, s1
    call pm_cl_set_err_obj
    mv a0, s1
    mv a1, s5
    li a2, 1
    call l_prov_parse_oai
Lhs_done:
    tail pm_ep_28

.p2align 2
l_prov_on_bytes:
    lla a3, l_prov_handle_sse
    tail pm_cl_sse_on_bytes

.p2align 2
l_prov_parse_non_sse:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -16
    ld a1, (OFF_CS_RAW + OFF_BUF_DATA)(s1)
    ld a2, (OFF_CS_RAW + OFF_BUF_LEN)(s1)
    mv a0, s1
    call pm_cl_parse_json
    beqz a0, Lpns_done
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 5
    bne t0, t1, Lpns_done
    mv s4, a0
    li a1, PS_ERROR
    call pm_jog
    mv a1, a0
    mv a0, s1
    call pm_cl_set_err_obj
    bnez a0, Lpns_done
    lw t0, OFF_CS_KIND(s1)
    li t1, 1
    beq t0, t1, Lpns_anth
    mv a0, s1
    mv a1, s4
    li a2, 0
    call l_prov_parse_oai
    j Lpns_done
Lpns_anth:
    mv a0, s4
    li a1, PS_CONTENT
    call pm_jog
    beqz a0, Lpns_a_sr
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 4
    bne t0, t1, Lpns_a_sr
    ld s5, OFF_JVAL_ARR_ITEMS(a0)
    ld s6, OFF_JVAL_ARR_COUNT(a0)
    li s7, 0
Lpns_a_loop:
    bgeu s7, s6, Lpns_a_sr
    slli t0, s7, 3
    add t0, s5, t0
    ld s8, 0(t0)
    beqz s8, Lpns_a_next
    mv a0, s8
    li a1, PS_TYPE
    mv a2, sp
    call pm_jgs
    beqz a0, Lpns_a_next
    ld s9, 0(sp)
    ld s10, 8(sp)
    mv a0, s9
    mv a1, s10
    li a2, PS_TEXT
    call pm_seq
    beqz a0, Lpns_a_tu
    mv a0, s8
    li a1, PS_TEXT
    mv a2, sp
    call pm_jgs
    beqz a0, Lpns_a_next
    mv a0, s1
    ld a1, 0(sp)
    ld a2, 8(sp)
    call pm_cl_emit_text
    j Lpns_a_next
Lpns_a_tu:
    mv a0, s9
    mv a1, s10
    li a2, PS_TOOL_USE
    call pm_seq
    beqz a0, Lpns_a_next
    lwu a2, OFF_CS_TCCNT(s1)
    mv a0, s1
    mv a1, s8
    call l_prov_tu_id_name
    mv s9, a0
    beqz s9, Lpns_a_next
    mv a0, s8
    li a1, PS_INPUT
    call pm_jog
    beqz a0, Lpns_a_next
    addi a1, s9, OFF_CTC_ARGS
    call pm_json_stringify
Lpns_a_next:
    addi s7, s7, 1
    j Lpns_a_loop
Lpns_a_sr:
    mv a0, s1
    mv a1, s4
    li a2, PS_STOP_RSN
    call l_prov_parse_stop_key
    mv a0, s1
    mv a1, s4
    call l_prov_parse_usage_key
Lpns_done:
    tail pm_ep_28

.p2align 2
l_anth_norm_id:
    mv t0, ra
    call pm_pro_24m
    beqz s1, Lani_def
    lbu t0, 0(s1)
    beqz t0, Lani_def
    mv a0, s1
    call strlen
    mv s3, a0
    li t0, 64
    mv s4, s3
    bleu s3, t0, Lani_lim_ok
    li s4, 47
Lani_lim_ok:
    li s5, 0
Lani_loop:
    bgeu s5, s4, Lani_after
    add t0, s1, s5
    lbu s6, 0(t0)
    li t1, 0x2d
    beq s6, t1, Lani_ok
    li t1, 0x5f
    beq s6, t1, Lani_ok
    mv a0, s6
    call pm_is_alnum
    bnez a0, Lani_ok
    li s6, 0x5f
Lani_ok:
    add t0, s2, s5
    sb s6, 0(t0)
    addi s5, s5, 1
    j Lani_loop
Lani_after:
    li t0, 64
    bltu t0, s3, Lani_hash
    add t0, s2, s4
    sb zero, 0(t0)
    mv a0, s2
    tail pm_ep_24
Lani_hash:
    li t0, 0x5f
    sb t0, 47(s2)
    mv a0, s1
    mv a1, s3
    call pm_fnv1a64
    mv s3, a0
    li a0, CS_HEX_UP
    call pm_sp
    mv t1, a0
    li t0, 0
Lani_hex:
    li t2, 16
    bgeu t0, t2, Lani_hdone
    srli t3, s3, 60
    add t3, t1, t3
    lbu t3, 0(t3)
    addi t4, t0, 48
    add t4, s2, t4
    sb t3, 0(t4)
    slli s3, s3, 4
    addi t0, t0, 1
    j Lani_hex
Lani_hdone:
    sb zero, 64(s2)
    mv a0, s2
    tail pm_ep_24
Lani_def:
    li t0, 0x00305f756c6f6f74
    sd t0, 0(s2)
    mv a0, s2
    tail pm_ep_24

.p2align 2
l_prov_build_body:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -144
    mv s5, a4
    mv s6, a5
    slli s7, a6, 32
    srli s7, s7, 32
    sd s6, 0(sp)
    sd s7, 8(sp)
    li a1, PS_SCR_HDR
    mv a2, sp
    call pm_jemit19
    mv a0, s4
    mv a1, s5
    addi a2, sp, 48
    call pm_cl_find_img_user
    sd a0, 56(sp)
    ld s6, 48(sp)
    li t0, 1
    bne s2, t0, Lpbb_oai_hdr
    mv a0, sp
    li a1, 128
    call pm_buf_init
    mv a0, sp
    mv a1, s3
    mv a2, s4
    mv a3, s5
    call pm_collect_sys
    ld a2, 0(sp)
    ld a3, 8(sp)
    beqz a3, Lpbb_asys_free
    li a1, PS_J_SYSTEM
    call pm_bkvn19
Lpbb_asys_free:
    mv a0, sp
    call pm_buf_free
    mv a0, s1
    mv a1, s3
    li a2, TOOL_FMT_ANTH
    call pm_emit_tools_json
    li a1, PS_J_MSGS
    call pm_bcs19
    li s8, 0
    sd zero, 32(sp)
Lpbb_a_mloop:
    bgeu s8, s5, Lpbb_end
    li t0, SZ_PM_MSG
    mul t0, s8, t0
    add s9, s4, t0
    lw t1, OFF_MSG_ROLE(s9)
    li t0, 1
    beq t1, t0, Lpbb_a_user
    li t0, 2
    beq t1, t0, Lpbb_a_asst
    li t0, 3
    beq t1, t0, Lpbb_a_tr
    addi s8, s8, 1
    j Lpbb_a_mloop
Lpbb_a_user:
    beq s9, s6, Lpbb_image
    mv a0, s1
    addi a1, sp, 32
    li a2, PS_J_R_USER
    mv a3, s9
    call l_emit_role_txt
    addi s8, s8, 1
    j Lpbb_a_mloop
Lpbb_a_asst:
    ld s10, OFF_MSG_TC_CNT(s9)
    bnez s10, Lpbb_a_atc
    mv a0, s1
    addi a1, sp, 32
    li a2, PS_J_R_ASST
    mv a3, s9
    call l_emit_role_txt
    addi s8, s8, 1
    j Lpbb_a_mloop
Lpbb_a_atc:
    addi a1, sp, 32
    call pm_comma19
    li a1, PS_J_R_AARR
    call pm_bcs19
    sd zero, 40(sp)
    ld a2, OFF_MSG_TEXT(s9)
    ld a3, OFF_MSG_TEXT_LEN(s9)
    beqz a2, Lpbb_a_tcl0
    beqz a3, Lpbb_a_tcl0
    mv a0, s1
    addi a1, sp, 40
    li a2, PS_J_BLK_TXT
    mv a3, s9
    call l_emit_role_txt
Lpbb_a_tcl0:
    li s7, 0
Lpbb_a_tcl:
    bgeu s7, s10, Lpbb_a_atce
    addi a1, sp, 40
    call pm_comma19
    ld t0, OFF_MSG_TCS(s9)
    slli t1, s7, 5
    add t0, t0, t1
    sd t0, 48(sp)
    ld a0, OFF_TC_ID(t0)
    addi a1, sp, 64
    call l_anth_norm_id
    li a1, PS_J_BLK_TU
    mv a2, a0
    call pm_bkv19
    ld t0, 48(sp)
    li a1, PS_J_K_NAME
    ld a2, OFF_TC_NAME(t0)
    call pm_bkv19
    li a1, PS_J_K_INPUT
    call pm_bcs19
    ld t0, 48(sp)
    mv a0, s1
    ld a1, OFF_TC_ARGS(t0)
    ld a2, OFF_TC_ARGS_LEN(t0)
    call pm_append_raw_json
    li a1, 0x7d
    call pm_bch19
    addi s7, s7, 1
    j Lpbb_a_tcl
Lpbb_a_atce:
    li a1, PS_J_ARR_END
    call pm_bcs19
    addi s8, s8, 1
    j Lpbb_a_mloop
Lpbb_a_tr:
    addi a1, sp, 32
    call pm_comma19
    li a1, PS_J_R_UARR
    call pm_bcs19
    sd zero, 40(sp)
Lpbb_a_trl:
    bgeu s8, s5, Lpbb_a_tre
    li t0, SZ_PM_MSG
    mul t0, s8, t0
    add s9, s4, t0
    lw t1, OFF_MSG_ROLE(s9)
    li t0, 3
    bne t1, t0, Lpbb_a_tre
    addi a1, sp, 40
    call pm_comma19
    ld a0, OFF_MSG_TCID(s9)
    addi a1, sp, 64
    call l_anth_norm_id
    li a1, PS_J_BLK_TR
    mv a2, a0
    call pm_bkv19
    li a1, PS_J_K_CONT
    ld a2, OFF_MSG_TEXT(s9)
    ld a3, OFF_MSG_TEXT_LEN(s9)
    call pm_bkvn19
    li a1, PS_J_K_ISERR
    call pm_bcs19
    lbu t0, OFF_MSG_IS_ERR(s9)
    li a1, PS_TRUE
    bnez t0, Lpbb_a_tr_eb
    li a1, PS_FALSE
Lpbb_a_tr_eb:
    call pm_bcs19
    li a1, 0x7d
    call pm_bch19
    addi s8, s8, 1
    j Lpbb_a_trl
Lpbb_a_tre:
    li a1, PS_J_ARR_END
    call pm_bcs19
    j Lpbb_a_mloop
Lpbb_oai_hdr:
    mv a0, s1
    mv a1, s3
    li a2, TOOL_FMT_OAI_CHAT
    call pm_emit_tools_json
    li a1, PS_J_MSGS
    call pm_bcs19
    li s8, 0
    li s7, 0
Lpbb_o_chk:
    bgeu s8, s5, Lpbb_o_sysemit
    li t0, SZ_PM_MSG
    mul t0, s8, t0
    add s9, s4, t0
    lw t1, OFF_MSG_ROLE(s9)
    bnez t1, Lpbb_o_chkn
    ld t2, OFF_MSG_TEXT_LEN(s9)
    beqz t2, Lpbb_o_chkn
    li s7, 1
    j Lpbb_o_sysemit
Lpbb_o_chkn:
    addi s8, s8, 1
    j Lpbb_o_chk
Lpbb_o_sysemit:
    sd zero, 32(sp)
    bnez s7, Lpbb_o_ml0
    beqz s3, Lpbb_o_ml0
    ld s10, OFF_PCFG_SYS(s3)
    beqz s10, Lpbb_o_ml0
    lbu t0, 0(s10)
    beqz t0, Lpbb_o_ml0
    li a1, PS_J_R_SYS
    mv a2, s10
    call pm_bkv19_c
    li t0, 1
    sd t0, 32(sp)
Lpbb_o_ml0:
    li s8, 0
Lpbb_o_mloop:
    bgeu s8, s5, Lpbb_end
    li t0, SZ_PM_MSG
    mul t0, s8, t0
    add s9, s4, t0
    lw t1, OFF_MSG_ROLE(s9)
    beqz t1, Lpbb_o_sys
    li t0, 1
    beq t1, t0, Lpbb_o_user
    li t0, 2
    beq t1, t0, Lpbb_o_asst
    li t0, 3
    beq t1, t0, Lpbb_o_tool
    j Lpbb_o_mnext
Lpbb_o_sys:
    ld t2, OFF_MSG_TEXT_LEN(s9)
    beqz t2, Lpbb_o_mnext
    li a2, PS_J_R_SYS
    j Lpbb_o_rtxt
Lpbb_o_user:
    beq s9, s6, Lpbb_image
    li a2, PS_J_R_USER
Lpbb_o_rtxt:
    mv a0, s1
    addi a1, sp, 32
    mv a3, s9
    call l_emit_role_txt
    j Lpbb_o_mnext
Lpbb_o_asst:
    addi a1, sp, 32
    call pm_comma19
    li a1, PS_J_R_ASST
    ld a2, OFF_MSG_TEXT(s9)
    ld a3, OFF_MSG_TEXT_LEN(s9)
    call pm_bkvn19
    ld s10, OFF_MSG_TC_CNT(s9)
    beqz s10, Lpbb_o_aend
    li a1, PS_J_K_TCS
    call pm_bcs19
    li s7, 0
Lpbb_o_tcl:
    bgeu s7, s10, Lpbb_o_tce
    beqz s7, Lpbb_o_tc0
    li a1, 0x2c
    call pm_bch19
Lpbb_o_tc0:
    ld t0, OFF_MSG_TCS(s9)
    slli t1, s7, 5
    add t0, t0, t1
    sd t0, 48(sp)
    li a1, PS_J_OA_TC0
    ld a2, OFF_TC_ID(t0)
    call pm_bkv19
    ld t0, 48(sp)
    li a1, PS_J_OA_TCFN
    ld a2, OFF_TC_NAME(t0)
    call pm_bkv19
    ld t0, 48(sp)
    ld a2, OFF_TC_ARGS(t0)
    ld a3, OFF_TC_ARGS_LEN(t0)
    beqz a2, Lpbb_o_argdef
    bnez a3, Lpbb_o_argok
Lpbb_o_argdef:
    li a0, PS_EOBJ
    call pm_sp
    mv a2, a0
    li a3, 2
Lpbb_o_argok:
    li a1, PS_J_OA_TCARG
    call pm_bkvn19
    li a1, PS_J_CC
    call pm_bcs19
    addi s7, s7, 1
    j Lpbb_o_tcl
Lpbb_o_tce:
    li a1, 0x5d
    call pm_bch19
Lpbb_o_aend:
    li a1, 0x7d
    call pm_bch19
    j Lpbb_o_mnext
Lpbb_o_tool:
    addi a1, sp, 32
    call pm_comma19
    li a1, PS_J_R_TOOL
    ld a2, OFF_MSG_TCID(s9)
    call pm_bkv19
    li a1, PS_J_K_CONT
    ld a2, OFF_MSG_TEXT(s9)
    ld a3, OFF_MSG_TEXT_LEN(s9)
    call pm_bkvn19
    j Lpbb_o_aend
Lpbb_o_mnext:
    addi s8, s8, 1
    j Lpbb_o_mloop
Lpbb_image:
    addi a1, sp, 32
    call pm_comma19
    li a1, PS_J_R_UARR
    call pm_bcs19
    li a1, PS_J_BLK_TXT
    ld a2, OFF_MSG_TEXT(s9)
    ld a3, OFF_MSG_TEXT_LEN(s9)
    call pm_bkvn19
    mv a0, s1
    ld a1, 56(sp)
    li a2, PS_SCR_IMG_A
    li t0, 1
    beq s2, t0, Lpbb_img_go
    li a2, PS_SCR_IMG_O
Lpbb_img_go:
    call pm_cl_emit_img
    bnez a0, Lpbb_return
    li t0, 1
    bne s2, t0, Lpbb_o_mnext
    addi s8, s8, 1
    j Lpbb_a_mloop
Lpbb_end:
    li a1, PS_J_ARR_END
    call pm_bcs19
    li a0, 0
Lpbb_return:
    tail pm_ep_28

.p2align 2
l_is_opencode_req:
    mv t0, ra
    call pm_pro_20m
    beqz s1, Lior_prov
    mv a0, s1
    li a1, PS_OC_HOST
    call pm_sstrstr
    bnez a0, Lior_yes
Lior_prov:
    beqz s2, Lior_no
    ld s1, OFF_PCFG_PNAME(s2)
    beqz s1, Lior_no
    li a0, PS_OC_HOST
    call pm_sp
    mv a1, a0
    mv a0, s1
    li a2, 8
    call strncmp
    beqz a0, Lior_yes
Lior_no:
    tail pm_ep_20_0
Lior_yes:
    tail pm_ep_20_1

.p2align 2
l_oc_session_hdr:
    lla t0, Lprov_oc_sid
    ld t1, 0(t0)
    fence r, rw
    li t2, 2
    bne t1, t2, Losh_init
    addi a0, t0, 8
    ret
Losh_init:
    mv t0, ra
    call pm_pro_22
    lla s1, Lprov_oc_sid
Losh_spin:
    lr.d.aq t0, (s1)
    li t1, 2
    beq t0, t1, Losh_done
    bnez t0, Losh_wait
    li t1, 1
    sc.d.rl t2, t1, (s1)
    bnez t2, Losh_spin
    call pm_now_ms
    mv s2, a0
    call arc4random
    slli s3, a0, 32
    srli s3, s3, 32
    call arc4random
    slli s4, a0, 32
    srli s4, s4, 32
    addi a0, s1, 8
    li a1, 64
    li a2, PS_HDR_OCSID
    mv a3, s2
    mv a4, s3
    mv a5, s4
    call pm_snpr_id
    li t0, 2
    fence rw, w
    sd t0, 0(s1)
    j Losh_done
Losh_wait:
    call sched_yield
    j Losh_spin
Losh_done:
    addi a0, s1, 8
    tail pm_ep_22

.globl pm_provider_detect
.p2align 2
pm_provider_detect:
    mv t0, ra
    call pm_pro_20m
    call pm_str_ensure
    beqz s1, Lpd_env
    lw a0, OFF_PCFG_KIND(s1)
    bnez a0, Lpd_ret
    ld s2, OFF_PCFG_URL(s1)
    beqz s2, Lpd_model
    lbu t0, 0(s2)
    beqz t0, Lpd_model
    mv a0, s2
    li a1, PS_ANTH
    call pm_sstrstr
    bnez a0, Lpd_anth
    li a0, 2
    j Lpd_ret
Lpd_model:
    ld s2, OFF_PCFG_MODEL(s1)
    beqz s2, Lpd_env
    lbu t0, 0(s2)
    beqz t0, Lpd_env
    li a0, PS_CLAUDE
    call pm_sp
    mv a1, a0
    mv a0, s2
    li a2, 6
    call strncmp
    beqz a0, Lpd_anth
    li a0, 2
    j Lpd_ret
Lpd_env:
    li a0, PS_ENV_LIST
    call pm_sp
    mv s1, a0
    li s2, 0
Lpd_eloop:
    lbu t0, 0(s1)
    beqz t0, Lpd_anth
    mv a0, s1
    call getenv
    beqz a0, Lpd_enext
    lbu t0, 0(a0)
    beqz t0, Lpd_enext
    andi a0, s2, 1
    addi a0, a0, 1
    j Lpd_ret
Lpd_enext:
    mv a0, s1
    call pm_cstr_next
    mv s1, a0
    addi s2, s2, 1
    j Lpd_eloop
Lpd_anth:
    li a0, 1
Lpd_ret:
    tail pm_ep_20

.p2align 2
l_hs_write_cb:
    mv t0, ra
    call pm_pro_22m
    mul s2, s2, s3
    ld t0, 0(s4)
    beqz t0, Lhsw_call
    lbu t0, 0(t0)
    fence r, rw
    bnez t0, Lhsw_0
Lhsw_call:
    ld t0, 8(s4)
    beqz t0, Lhsw_ok
    mv a0, s1
    mv a1, s2
    ld a2, 16(s4)
    jalr ra, t0, 0
    bnez a0, Lhsw_0
Lhsw_ok:
    mv a0, s2
    tail pm_ep_22
Lhsw_0:
    tail pm_ep_22_0

.p2align 2
l_hs_prog_cb:
    ld t0, 0(a0)
    beqz t0, Lhsp_0
    lbu a0, 0(t0)
    fence r, rw
    snez a0, a0
    ret
Lhsp_0:
    li a0, 0
    ret

.globl pm_http_stream
.p2align 2
pm_http_stream:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -48
    sd a4, 0(sp)
    sd a5, 8(sp)
    sd a6, 16(sp)
    mv s5, a7
    ld s6, 16(s0)
    ld s7, 24(s0)
    beqz s5, Lhs_no_st0
    sd zero, 0(s5)
Lhs_no_st0:
    beqz s6, Lhs_no_er0
    beqz s7, Lhs_no_er0
    sb zero, 0(s6)
Lhs_no_er0:
    beqz s1, Lhs_m1
    call pm_str_ensure
    mv a0, s1
    call pm_has_crlf
    beqz a0, Lhs_cload
    li a0, PS_ERR_HDR_CRLF
    j Lhs_err_ps
Lhs_cload:
    call l_curl_load
    bnez a0, Lhs_init
    lla a0, Lerr_curl_so
    j Lhs_err_cstr
Lhs_init:
    lla s8, Lcurl_fns
    ld t0, OFF_CF_INIT(s8)
    jalr ra, t0, 0
    mv s9, a0
    bnez s9, Lhs_hdrs
    li a0, PS_ERR_CINIT
    j Lhs_err_ps
Lhs_hdrs:
    li s10, 0
    beqz s2, Lhs_opts
Lhs_hl:
    ld a0, 0(s2)
    addi s2, s2, 8
    beqz a0, Lhs_opts
    sd a0, 24(sp)
    call pm_has_crlf
    beqz a0, Lhs_hadd
    mv a0, s9
    ld t0, OFF_CF_CLEANUP(s8)
    jalr ra, t0, 0
    beqz s10, Lhs_hcrlf_err
    mv a0, s10
    ld t0, OFF_CF_SLIST_FREE(s8)
    jalr ra, t0, 0
Lhs_hcrlf_err:
    li a0, PS_ERR_HDR_CRLF
    j Lhs_err_ps
Lhs_hadd:
    mv a0, s10
    ld a1, 24(sp)
    ld t0, OFF_CF_SLIST_APP(s8)
    jalr ra, t0, 0
    mv s10, a0
    j Lhs_hl
Lhs_opts:
    sd s10, 32(sp)
    ld s10, OFF_CF_SETOPT(s8)
    li a0, PM_CURLOPT_URL
    mv a1, s1
    call l_setopt
    li a0, PS_UA
    call pm_sp
    mv a1, a0
    li a0, PM_CURLOPT_USERAGENT
    call l_setopt
    lla s1, Lhs_const_opts
    li s2, 8
Lhs_co_l:
    lw a0, 0(s1)
    lw a1, 4(s1)
    addi s1, s1, 8
    call l_setopt
    addi s2, s2, -1
    bnez s2, Lhs_co_l
    ld a1, 32(sp)
    beqz a1, Lhs_body
    li a0, PM_CURLOPT_HTTPHEADER
    call l_setopt
Lhs_body:
    beqz s3, Lhs_cbs
    li a0, PM_CURLOPT_POST
    li a1, 1
    call l_setopt
    li a0, PM_CURLOPT_POSTFIELDS
    mv a1, s3
    call l_setopt
    li a0, PM_CURLOPT_POSTFIELDSIZE
    mv a1, s4
    call l_setopt
Lhs_cbs:
    li a0, PM_CURLOPT_WRITEFUNCTION
    lla a1, l_hs_write_cb
    call l_setopt
    li a0, PM_CURLOPT_WRITEDATA
    mv a1, sp
    call l_setopt
    li a0, PM_CURLOPT_XFERINFOFUNCTION
    lla a1, l_hs_prog_cb
    call l_setopt
    li a0, PM_CURLOPT_XFERINFODATA
    mv a1, sp
    call l_setopt
    mv a0, s9
    ld t0, OFF_CF_PERFORM(s8)
    jalr ra, t0, 0
    sext.w s10, a0
    sd zero, 24(sp)
    ld a0, OFF_CF_GETINFO(s8)
    mv a1, s9
    li a2, PM_CURLINFO_RESPONSE_CODE
    addi a3, sp, 24
    call l_curl_vcall
    beqz s5, Lhs_cln
    ld t0, 24(sp)
    sd t0, 0(s5)
Lhs_cln:
    mv a0, s9
    ld t0, OFF_CF_CLEANUP(s8)
    jalr ra, t0, 0
    ld a0, 32(sp)
    beqz a0, Lhs_chkrc
    ld t0, OFF_CF_SLIST_FREE(s8)
    jalr ra, t0, 0
Lhs_chkrc:
    beqz s10, Lhs_ret
    beqz s6, Lhs_ret
    beqz s7, Lhs_ret
    mv a0, s6
    mv a1, s7
    li a2, PS_CURL_ERR_FMT
    mv a3, s10
    call pm_snpr_id
Lhs_ret:
    mv a0, s10
    tail pm_ep_28
Lhs_err_ps:
    beqz s6, Lhs_m1
    beqz s7, Lhs_m1
    call pm_sp
Lhs_err_cstr:
    beqz s6, Lhs_m1
    beqz s7, Lhs_m1
    mv a1, a0
    mv a0, s6
    addi a2, s7, -1
    call pm_strcpy_n
Lhs_m1:
    tail pm_ep_28_m1

.globl pm_provider_stream
.p2align 2
pm_provider_stream:
    mv t0, ra
    call pm_pro_28
    addi sp, sp, -432
    mv s1, a0
    mv s2, a1
    mv s3, a2
    mv s4, a3
    mv s5, a6
    sd a4, 0(sp)
    sd a5, 8(sp)
    sd zero, 152(sp)
    call pm_str_ensure
    mv a0, s1
    mv a1, s4
    call pm_cl_abort_if
    bnez a0, Lpst_exit
    mv a0, s5
    call pm_provider_detect
    slli s6, a0, 32
    srli s6, s6, 32
    li t0, 3
    bltu s6, t0, Lpst_after_disp
    mv a0, s1
    mv a1, s2
    mv a2, s3
    mv a3, s4
    ld a4, 0(sp)
    ld a5, 8(sp)
    mv a6, s5
    li t0, 5
    bltu s6, t0, Lpst_d_resp
    li t0, 7
    bltu s6, t0, Lpst_d_goog
    beq s6, t0, Lpst_d_mis
    li t0, 8
    beq s6, t0, Lpst_d_bed
    call pm_pi_messages_stream
    j Lpst_exit
Lpst_d_resp:
    call pm_responses_stream
    j Lpst_exit
Lpst_d_goog:
    call pm_google_stream
    j Lpst_exit
Lpst_d_mis:
    call pm_mistral_stream
    j Lpst_exit
Lpst_d_bed:
    call pm_bedrock_stream
    j Lpst_exit
Lpst_after_disp:
    li a0, 1
    li a1, PM_AUTH_KEY_MAX_V
    call calloc
    sd a0, 152(sp)
    li s7, 0
    beqz s5, Lpst_key_std
    ld a1, 152(sp)
    beqz a1, Lpst_key_empty
    mv a0, s5
    li a2, PM_AUTH_KEY_MAX_V
    mv a3, s4
    call pm_catalog_resolve_key_sig
    sext.w a0, a0
    bltz a0, Lpst_key_ovf
    beqz a0, Lpst_key_fb
    ld s7, 152(sp)
    j Lpst_key_done
Lpst_key_ovf:
    mv a0, s1
    li a1, PS_ERR_KEYLEN
    call pm_cl_make_err_id
    j Lpst_exit
Lpst_key_fb:
    ld t0, OFF_PCFG_KEYENV(s5)
    bnez t0, Lpst_key_empty
    ld t0, OFF_PCFG_PNAME(s5)
    bnez t0, Lpst_key_empty
    lbu t0, OFF_PCFG_ASRC(s5)
    bnez t0, Lpst_key_empty
Lpst_key_std:
    li a0, PS_ENV_AKEY
    li t0, 1
    beq s6, t0, Lpst_ks_go
    li a0, PS_ENV_OKEY
Lpst_ks_go:
    call pm_senv
    mv s7, a0
    beqz s7, Lpst_key_empty
    lbu t0, 0(s7)
    beqz t0, Lpst_key_empty
    mv a0, s7
    call strlen
    li t0, PM_AUTH_KEY_MAX_V
    bgeu a0, t0, Lpst_key_ovf
    j Lpst_key_done
Lpst_key_empty:
    li s7, 0
Lpst_key_done:
    sd s7, 24(sp)
    addi a0, sp, 32
    li a1, 2
    li a2, 128
    call pm_buf_init_n
    li a2, PS_ENV_AURL
    li a3, PS_DEF_AURL
    li t0, 1
    beq s6, t0, Lpst_ub_go
    li a2, PS_ENV_OURL
    li a3, PS_DEF_OURL
Lpst_ub_go:
    addi a0, sp, 32
    mv a1, s5
    call pm_cl_url_base
    ld a0, (32 + OFF_BUF_DATA)(sp)
    li a1, PS_DEF_AURL
    li t0, 1
    beq s6, t0, Lpst_uc_go
    li a1, PS_DEF_OURL
Lpst_uc_go:
    call pm_scmp
    seqz s8, a0
    li s9, PS_P_V1MSG
    li t0, 1
    beq s6, t0, Lpst_up_ok
    li s9, PS_P_V1CHAT
Lpst_up_ok:
    addi s10, s9, 3
    ld a0, 32(sp)
    ld a1, 40(sp)
    mv a2, s10
    call pm_sends
    bnez a0, Lpst_url_done
    ld a0, 32(sp)
    ld a1, 40(sp)
    li t0, 0
    li t1, 3
    bltu a1, t1, Lpst_chk_compat
    add t2, a0, a1
    lbu t3, -3(t2)
    li t4, 0x2f
    bne t3, t4, Lpst_chk_compat
    lbu t3, -2(t2)
    li t4, 0x76
    bne t3, t4, Lpst_chk_compat
    lbu t3, -1(t2)
    addi t3, t3, -0x30
    li t4, 10
    sltu t0, t3, t4
    bnez t0, Lpst_addp
Lpst_chk_compat:
    ld a0, 32(sp)
    ld a1, 40(sp)
    li a2, PS_P_COMPAT
    call pm_sends
    mv t0, a0
Lpst_addp:
    mv a1, s10
    bnez t0, Lpst_addp_go
    mv a1, s9
Lpst_addp_go:
    addi a0, sp, 32
    call pm_bcs
Lpst_url_done:
    li s10, 0
    bnez s7, Lpst_model
    beqz s8, Lpst_model
    li a1, PS_ERR_AKEY
    li t0, 1
    beq s6, t0, Lpst_ek_go
    li a1, PS_ERR_OKEY
Lpst_ek_go:
    mv a0, s1
    call pm_cl_make_err_id
    j Lpst_clean
Lpst_model:
    li a1, PS_DEF_AMOD
    li t0, 1
    beq s6, t0, Lpst_rm_go
    li a1, PS_DEF_OMOD
Lpst_rm_go:
    mv a0, s5
    call pm_cl_resolve_model
    mv s8, a0
    mv s9, a1
    addi a0, sp, 56
    mv a1, s6
    mv a2, s5
    mv a3, s2
    mv a4, s3
    mv a5, s8
    mv a6, s9
    call l_prov_build_body
    beqz a0, Lpst_mk_state
    mv a0, s1
    li a1, PS_IMAGE_ERR
    call pm_cl_make_err_id
    j Lpst_clean
Lpst_mk_state:
    mv a0, s6
    mv a1, s4
    ld a2, 0(sp)
    ld a3, 8(sp)
    call pm_cl_state_new
    mv s10, a0
    beqz s10, Lpst_clean
    li t0, -1
    sw t0, OFF_CS_GOTFIN(s10)
    addi s8, sp, 112
    li a0, PS_HDR_CT
    call pm_sp
    sd a0, 0(s8)
    addi s8, s8, 8
    li t0, 1
    bne s6, t0, Lpst_hdr_oc
    li a0, PS_HDR_AVER
    call pm_sp
    sd a0, 0(s8)
    addi s8, s8, 8
Lpst_hdr_oc:
    ld a0, (32 + OFF_BUF_DATA)(sp)
    mv a1, s5
    call l_is_opencode_req
    beqz a0, Lpst_hdr_key
    call l_oc_session_hdr
    sd a0, 0(s8)
    addi s8, s8, 8
Lpst_hdr_key:
    sd zero, 80(sp)
    sd zero, 88(sp)
    sd zero, 96(sp)
    ld s7, 24(sp)
    beqz s7, Lpst_hdr_end
    addi a0, sp, 80
    li a1, 128
    call pm_buf_init
    li a1, PS_HDR_AKEY
    li t0, 1
    beq s6, t0, Lpst_hk_chk
    li a1, PS_HDR_AUTH
Lpst_hk_chk:
    beqz s5, Lpst_hdr_kadd
    lbu t0, OFF_PCFG_AFLAGS(s5)
    andi t1, t0, PM_AFLAG_CF_AIG_V
    beqz t1, Lpst_hdr_kbr
    li a1, PS_HDR_CFAIG
    j Lpst_hdr_kadd
Lpst_hdr_kbr:
    andi t1, t0, PM_AFLAG_BEARER_V
    beqz t1, Lpst_hdr_kadd
    li a1, PS_HDR_AUTH
Lpst_hdr_kadd:
    addi a0, sp, 80
    mv a2, s7
    mv a3, s8
    call pm_cl_hdr_kv
    mv s8, a0
Lpst_hdr_end:
    sd zero, 0(s8)
    ld a0, (32 + OFF_BUF_DATA)(sp)
    addi a1, sp, 112
    addi a2, sp, 56
    mv a3, s4
    lla a4, l_prov_on_bytes
    mv a5, s10
    addi a6, sp, 16
    addi a7, sp, 160
    call pm_cl_http_post
    sext.w s9, a0
    addi a0, sp, 80
    call pm_buf_zero_free
    mv a0, s10
    lla a1, l_prov_handle_sse
    call pm_cl_sse_end
    mv a0, s1
    mv a1, s4
    call pm_cl_abort_if
    bnez a0, Lpst_clean
    ld s7, 16(sp)
    bnez s9, Lpst_do_err
    li t0, 400
    bge s7, t0, Lpst_do_err
    lw t0, OFF_CS_HASERR(s10)
    bnez t0, Lpst_do_err
    lwu t0, OFF_CS_EVCNT(s10)
    bnez t0, Lpst_fin
    mv a0, s10
    call l_prov_parse_non_sse
    lw t0, OFF_CS_HASERR(s10)
    beqz t0, Lpst_fin
Lpst_do_err:
    addi a0, sp, 80
    li a1, 256
    call pm_buf_init
    li t0, 400
    blt s7, t0, Lpst_err_curl_rc
    sd s7, 104(sp)
    addi a0, sp, 80
    li a1, RS_SCR_HTTP_ERR
    addi a2, sp, 104
    call pm_jemit
    j Lpst_err_body
Lpst_err_curl_rc:
    beqz s9, Lpst_err_body
    addi a0, sp, 80
    addi a1, sp, 160
    call pm_buf_append_cstr
    ld t0, (OFF_CS_ERR + OFF_BUF_LEN)(s10)
    ld t1, (OFF_CS_RAW + OFF_BUF_LEN)(s10)
    or t0, t0, t1
    beqz t0, Lpst_err_emit
    addi a0, sp, 80
    li a1, PS_COLSP
    call pm_bcs
Lpst_err_body:
    ld a1, (OFF_CS_ERR + OFF_BUF_DATA)(s10)
    ld a2, (OFF_CS_ERR + OFF_BUF_LEN)(s10)
    bnez a2, Lpst_err_app
    ld a1, (OFF_CS_RAW + OFF_BUF_DATA)(s10)
    ld a2, (OFF_CS_RAW + OFF_BUF_LEN)(s10)
    beqz a2, Lpst_err_emit
    li t0, 240
    bleu a2, t0, Lpst_err_app
    mv a2, t0
Lpst_err_app:
    addi a0, sp, 80
    call pm_buf_append
Lpst_err_emit:
    mv a0, s1
    ld a1, (80 + OFF_BUF_DATA)(sp)
    call pm_cl_make_err
    addi a0, sp, 80
    call pm_buf_free
    j Lpst_clean
Lpst_fin:
    mv a0, s1
    mv a1, s10
    li a2, 0
    call pm_cl_build_msg
Lpst_clean:
    addi a0, sp, 32
    li a1, 2
    call pm_buf_free_n
    mv a0, s10
    call pm_cl_state_free
Lpst_exit:
    ld a0, 152(sp)
    li a1, PM_AUTH_KEY_MAX_V
    call pm_zero_free
    mv a0, s1
    tail pm_ep_28

.bss
.p2align 3
Lcurl_fns:
    .zero 64
Lprov_oc_sid:
    .zero 72

.section .note.GNU-stack,"",@progbits

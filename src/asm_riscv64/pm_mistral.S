.include "pm_asm_abi_linux_riscv64.inc"
.include "pm_common_defs.inc"

.equ M_KEY_CAP, 8192

.text

.p2align 2
l_m_norm_id:
    mv t0, ra
    call pm_pro_24m
    addi sp, sp, -32
    beqz s1, Lmn_hash_def
    lbu t0, 0(s1)
    beqz t0, Lmn_hash_def
    li s3, 0
    li s4, 0
Lmn_scan:
    add t0, s1, s3
    lbu s5, 0(t0)
    beqz s5, Lmn_scan_done
    mv a0, s5
    call pm_is_alnum
    beqz a0, Lmn_scan_next
    li t0, 10
    bgeu s4, t0, Lmn_scan_inc
    add t0, sp, s4
    sb s5, 0(t0)
Lmn_scan_inc:
    addi s4, s4, 1
Lmn_scan_next:
    addi s3, s3, 1
    j Lmn_scan
Lmn_scan_done:
    li t0, 9
    bne s4, t0, Lmn_hash
    mv a0, s2
    mv a1, sp
    li a2, 9
    call memcpy
    sb zero, 9(s2)
    tail pm_ep_24
Lmn_hash_def:
    li a0, CS_ALNUM36
    call pm_sp
    mv s1, a0
    li s3, 1
Lmn_hash:
    mv a0, s1
    mv a1, s3
    call pm_fnv1a64
    mv s4, a0
    li a0, CS_ALNUM36
    call pm_sp
    mv s5, a0
    li s3, 0
    li t1, 36
    li t6, 9
Lmn_b36:
    divu t2, s4, t1
    remu t3, s4, t1
    add t4, s5, t3
    lbu t4, 0(t4)
    add t5, s2, s3
    sb t4, 0(t5)
    mv s4, t2
    addi s3, s3, 1
    bltu s3, t6, Lmn_b36
    sb zero, 9(s2)
    tail pm_ep_24

.p2align 2
l_m_build_body:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -144
    slli t0, a5, 32
    srli t0, t0, 32
    sd a4, 104(sp)
    sd t0, 112(sp)
    li a1, CS_SCR_M_HDR
    addi a2, sp, 104
    call pm_jemit19
    mv a0, s1
    mv a1, s2
    li a2, TOOL_FMT_MISTRAL
    call pm_emit_tools_json
    mv a0, s3
    mv a1, s4
    addi a2, sp, 64
    call pm_cl_find_img_user
    sd a0, 72(sp)
    li a1, CS_M_J_MSGS
    call pm_bcs19
    sd zero, 32(sp)
    li s7, 0
    li s8, 0
Lmbb_schk:
    bgeu s7, s4, Lmbb_semit
    li t0, SZ_PM_MSG
    mul t0, s7, t0
    add s9, s3, t0
    lw t1, OFF_MSG_ROLE(s9)
    bnez t1, Lmbb_schkn
    ld t2, OFF_MSG_TEXT_LEN(s9)
    beqz t2, Lmbb_schkn
    li s8, 1
    j Lmbb_semit
Lmbb_schkn:
    addi s7, s7, 1
    j Lmbb_schk
Lmbb_semit:
    bnez s8, Lmbb_ml0
    beqz s2, Lmbb_ml0
    ld s9, OFF_PCFG_SYS(s2)
    beqz s9, Lmbb_ml0
    lbu t0, 0(s9)
    beqz t0, Lmbb_ml0
    addi a1, sp, 32
    call pm_comma19
    li a1, CS_M_J_RSYS
    mv a2, s9
    call pm_bkv19_c
Lmbb_ml0:
    li s7, 0
Lmbb_mloop:
    bgeu s7, s4, Lmbb_end
    li t0, SZ_PM_MSG
    mul t0, s7, t0
    add s8, s3, t0
    lw t1, OFF_MSG_ROLE(s8)
    beqz t1, Lmbb_sys
    li t2, 1
    beq t1, t2, Lmbb_user
    li t2, 2
    beq t1, t2, Lmbb_asst
    li t2, 3
    beq t1, t2, Lmbb_tool
    j Lmbb_mnext
Lmbb_sys:
    ld t2, OFF_MSG_TEXT_LEN(s8)
    beqz t2, Lmbb_mnext
    addi a1, sp, 32
    call pm_comma19
    li a1, CS_M_J_RSYS
    ld a2, OFF_MSG_TEXT(s8)
    ld a3, OFF_MSG_TEXT_LEN(s8)
    call pm_bkvn19_c
    j Lmbb_mnext
Lmbb_user:
    addi a1, sp, 32
    call pm_comma19
    ld t0, 64(sp)
    beq s8, t0, Lmbb_u_img
    li a1, CS_M_J_RUSER
    ld a2, OFF_MSG_TEXT(s8)
    ld a3, OFF_MSG_TEXT_LEN(s8)
    call pm_bkvn19_c
    j Lmbb_mnext
Lmbb_u_img:
    li a1, CS_M_J_RUARR
    ld a2, OFF_MSG_TEXT(s8)
    ld a3, OFF_MSG_TEXT_LEN(s8)
    call pm_bkvn19
    mv a0, s1
    ld a1, 72(sp)
    li a2, CS_SCR_M_UIMG
    call pm_cl_emit_img
    beqz a0, Lmbb_mnext
    tail pm_ep_28
Lmbb_asst:
    ld s9, OFF_MSG_TC_CNT(s8)
    ld t1, OFF_MSG_TEXT_LEN(s8)
    bnez s9, Lmbb_a_go
    beqz t1, Lmbb_mnext
Lmbb_a_go:
    addi a1, sp, 32
    call pm_comma19
    li a1, CS_M_J_RASST
    call pm_bcs19
    ld a2, OFF_MSG_TEXT(s8)
    ld a3, OFF_MSG_TEXT_LEN(s8)
    beqz a2, Lmbb_a_tcs
    beqz a3, Lmbb_a_tcs
    li a1, CS_M_J_ACONT
    call pm_bkvn19
    li a1, CS_M_J_ACEND
    call pm_bcs19
Lmbb_a_tcs:
    beqz s9, Lmbb_a_end
    li a1, CS_M_J_ATCS
    call pm_bcs19
    li s10, 0
Lmbb_a_tcl:
    bgeu s10, s9, Lmbb_a_tce
    beqz s10, Lmbb_a_tc0
    li a1, 0x2c
    call pm_bch19
Lmbb_a_tc0:
    ld t0, OFF_MSG_TCS(s8)
    slli t1, s10, 5
    add t0, t0, t1
    sd t0, 48(sp)
    ld a0, OFF_TC_ID(t0)
    addi a1, sp, 88
    call l_m_norm_id
    mv a0, sp
    li a1, 128
    call pm_buf_init
    ld t0, 48(sp)
    mv a0, sp
    ld a1, OFF_TC_ARGS(t0)
    ld a2, OFF_TC_ARGS_LEN(t0)
    call pm_append_raw_json
    addi t0, sp, 88
    ld t1, 48(sp)
    ld t1, OFF_TC_NAME(t1)
    sd t0, 104(sp)
    sd t1, 112(sp)
    ld t0, OFF_BUF_DATA(sp)
    ld t1, OFF_BUF_LEN(sp)
    sd t0, 120(sp)
    sd t1, 128(sp)
    li a1, CS_SCR_M_TC
    addi a2, sp, 104
    call pm_jemit19
    mv a0, sp
    call pm_buf_free
    addi s10, s10, 1
    j Lmbb_a_tcl
Lmbb_a_tce:
    li a1, 0x5d
    call pm_bch19
Lmbb_a_end:
    li a1, 0x7d
    call pm_bch19
    j Lmbb_mnext
Lmbb_tool:
    addi a1, sp, 32
    call pm_comma19
    ld a0, OFF_MSG_TCID(s8)
    addi a1, sp, 88
    call l_m_norm_id
    li a1, CS_M_J_RTOOL
    addi a2, sp, 88
    call pm_bkv19
    ld a2, OFF_MSG_TNAME(s8)
    beqz a2, Lmbb_t_noname
    lbu t0, 0(a2)
    beqz t0, Lmbb_t_noname
    li a1, CS_M_J_TNAME
    call pm_bkv19
Lmbb_t_noname:
    mv a0, sp
    li a1, 128
    call pm_buf_init
    lbu t0, OFF_MSG_IS_ERR(s8)
    beqz t0, Lmbb_t_noepfx
    mv a0, sp
    li a1, CS_M_ERR_PFX
    call pm_bcs
Lmbb_t_noepfx:
    ld a1, OFF_MSG_TEXT(s8)
    ld a2, OFF_MSG_TEXT_LEN(s8)
    beqz a1, Lmbb_t_empty
    beqz a2, Lmbb_t_empty
    mv a0, sp
    call pm_buf_append
    j Lmbb_t_emit
Lmbb_t_empty:
    mv a0, sp
    li a1, CS_M_NO_OUT
    call pm_bcs
Lmbb_t_emit:
    li a1, CS_M_J_TCONT
    ld a2, OFF_BUF_DATA(sp)
    ld a3, OFF_BUF_LEN(sp)
    call pm_bkvn19
    mv a0, sp
    call pm_buf_free
    li a1, CS_M_J_TEND
    call pm_bcs19
Lmbb_mnext:
    addi s7, s7, 1
    j Lmbb_mloop
Lmbb_end:
    li a1, CS_G_J_ARR_END
    call pm_bcs19
    tail pm_ep_28_0

.p2align 2
l_m_parse_chunk:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -128
    call pm_cl_check_err_fields
    bnez a0, Lmpc_done
    mv a0, s2
    li a1, CS_K_USAGE
    call pm_jog
    beqz a0, Lmpc_choices
    mv s4, a0
    li a1, CS_M_USG_KEYS
    mv a2, sp
    call pm_jgn_u64_tbl
    ld s5, 0(sp)
    ld s6, 8(sp)
    ld s7, 16(sp)
    li s8, 0
    mv a0, s4
    li a1, CS_K_PTD1
    call pm_jog
    bnez a0, Lmpc_u_ptd
    mv a0, s4
    li a1, CS_K_PTD2
    call pm_jog
    beqz a0, Lmpc_u_nc
Lmpc_u_ptd:
    li a1, CS_K_CACHED_T
    mv a2, sp
    call pm_jgn
    bnez a0, Lmpc_u_cset
Lmpc_u_nc:
    mv a0, s4
    li a1, CS_K_NCACHED_T
    mv a2, sp
    call pm_jgn
    beqz a0, Lmpc_u_store
Lmpc_u_cset:
    fld fa0, 0(sp)
    fcvt.lu.d s8, fa0, rtz
Lmpc_u_store:
    bleu s8, s5, Lmpc_u_cok
    mv s8, s5
Lmpc_u_cok:
    sub t0, s5, s8
    addi t1, s1, OFF_CS_USAGE
    sd t0, OFF_USG_IN(t1)
    sd s6, OFF_USG_OUT(t1)
    sd s8, OFF_USG_CR(t1)
    sd zero, OFF_USG_CW(t1)
    bnez s7, Lmpc_utot
    add s7, t0, s6
    add s7, s7, s8
Lmpc_utot:
    sd s7, OFF_USG_TOT(t1)
Lmpc_choices:
    mv a0, s2
    li a1, CS_K_CHOICES
    call pm_jog
    beqz a0, Lmpc_done
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 4
    bne t0, t1, Lmpc_done
    ld t0, OFF_JVAL_ARR_ITEMS(a0)
    ld t1, OFF_JVAL_ARR_COUNT(a0)
    beqz t1, Lmpc_done
    ld s4, 0(t0)
    beqz s4, Lmpc_done
    mv a0, s4
    li a1, CS_K_FIN_RSN
    addi a2, sp, 16
    call pm_jgs
    beqz a0, Lmpc_delta
    li t0, 1
    sw t0, OFF_CS_GOTFIN(s1)
    ld s5, 16(sp)
    ld s6, 24(sp)
    mv a0, s5
    mv a1, s6
    li a2, CS_M_STOP_TBL
    call pm_str_table_match
    bltz a0, Lmpc_fin_oth
    li t0, 4
    beq a0, t0, Lmpc_fin_srv
    li t0, 2
    bltu a0, t0, Lmpc_fin_st
    mv a0, t0
Lmpc_fin_st:
    sw a0, OFF_CS_STOP(s1)
    j Lmpc_delta
Lmpc_fin_srv:
    li t0, 3
    sw t0, OFF_CS_STOP(s1)
    mv a0, s1
    li a1, CS_M_ERR_SRV
    call pm_cl_set_err_id
    j Lmpc_delta
Lmpc_fin_oth:
    li t0, 3
    sw t0, OFF_CS_STOP(s1)
    mv a0, s1
    li a1, CS_G_ERR_STOP
    call pm_cl_set_err_id
    addi a0, s1, OFF_CS_ERR
    mv a1, s5
    mv a2, s6
    call pm_buf_append
Lmpc_delta:
    li a1, CS_K_DELTA
    bnez s3, Lmpc_delta_g
    li a1, CS_K_MESSAGE
Lmpc_delta_g:
    mv a0, s4
    call pm_jog
    mv s5, a0
    beqz s5, Lmpc_done
    mv a0, s5
    li a1, CS_K_CONTENT
    call pm_jog
    beqz a0, Lmpc_tcs
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 3
    bne t0, t1, Lmpc_carr
    ld a1, OFF_JVAL_STR(a0)
    ld a2, (OFF_JVAL_STR + 8)(a0)
    beqz a2, Lmpc_tcs
    mv a0, s1
    call pm_cl_emit_text
    j Lmpc_tcs
Lmpc_carr:
    li t1, 4
    bne t0, t1, Lmpc_tcs
    ld s6, OFF_JVAL_ARR_ITEMS(a0)
    ld s7, OFF_JVAL_ARR_COUNT(a0)
    li s8, 0
Lmpc_cloop:
    bgeu s8, s7, Lmpc_tcs
    slli t0, s8, 3
    add t0, s6, t0
    ld s9, 0(t0)
    beqz s9, Lmpc_cnext
    lw t0, OFF_JVAL_TYPE(s9)
    li t1, 3
    bne t0, t1, Lmpc_cobj
    ld a1, OFF_JVAL_STR(s9)
    ld a2, (OFF_JVAL_STR + 8)(s9)
    beqz a2, Lmpc_cnext
    mv a0, s1
    call pm_cl_emit_text
    j Lmpc_cnext
Lmpc_cobj:
    li t1, 5
    bne t0, t1, Lmpc_cnext
    mv a0, s9
    li a1, CS_V_K_TYPE
    addi a2, sp, 16
    call pm_jgs
    beqz a0, Lmpc_cnext
    ld a0, 16(sp)
    ld a1, 24(sp)
    li a2, CS_K_TEXT
    call pm_seq
    beqz a0, Lmpc_cnext
    mv a0, s9
    li a1, CS_K_TEXT
    addi a2, sp, 16
    call pm_jgs
    beqz a0, Lmpc_cnext
    mv a0, s1
    ld a1, 16(sp)
    ld a2, 24(sp)
    call pm_cl_emit_text
Lmpc_cnext:
    addi s8, s8, 1
    j Lmpc_cloop
Lmpc_tcs:
    mv a0, s5
    li a1, CS_K_TCALLS
    call pm_jog
    beqz a0, Lmpc_done
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 4
    bne t0, t1, Lmpc_done
    ld s6, OFF_JVAL_ARR_ITEMS(a0)
    ld s7, OFF_JVAL_ARR_COUNT(a0)
    li s8, 0
Lmpc_tcloop:
    bgeu s8, s7, Lmpc_done
    slli t0, s8, 3
    add t0, s6, t0
    ld s9, 0(t0)
    beqz s9, Lmpc_tcnext
    sw zero, 40(sp)
    sd zero, 16(sp)
    sd zero, 24(sp)
    mv a0, s9
    li a1, CS_K_ID
    addi a2, sp, 16
    call pm_jgs
    beqz a0, Lmpc_tc_idx
    ld a0, 16(sp)
    ld a1, 24(sp)
    beqz a1, Lmpc_tc_idx
    li a2, CS_M_NULL
    call pm_seq
    bnez a0, Lmpc_tc_idx
    li t0, 1
    sw t0, 40(sp)
Lmpc_tc_idx:
    beqz s3, Lmpc_tc_noidx
    mv a0, s9
    li a1, CS_K_INDEX
    mv a2, sp
    call pm_jgn
    beqz a0, Lmpc_tc_noidx
    fld fa0, 0(sp)
    fcvt.l.d t0, fa0, rtz
    sd t0, 32(sp)
    mv a0, s1
    mv a1, t0
    call pm_cl_slot_find_bidx
    mv s10, a0
    bnez s10, Lmpc_tc_have
    j Lmpc_tc_alloc
Lmpc_tc_noidx:
    lw t0, 40(sp)
    beqz t0, Lmpc_tc_new
    mv a0, s1
    ld a1, 16(sp)
    ld a2, 24(sp)
    call pm_cl_slot_find_id
    mv s10, a0
    bnez s10, Lmpc_tc_have
Lmpc_tc_new:
    lwu t0, OFF_CS_TCCNT(s1)
    sd t0, 32(sp)
Lmpc_tc_alloc:
    lwu a1, OFF_CS_TCCNT(s1)
    mv a0, s1
    call pm_cl_slot_get
    mv s10, a0
    beqz s10, Lmpc_done
    ld t0, 32(sp)
    sd t0, OFF_CTC_BIDX(s10)
Lmpc_tc_have:
    ld t0, (OFF_CTC_ID + OFF_BUF_LEN)(s10)
    bnez t0, Lmpc_tc_fn2
    lw t0, 40(sp)
    beqz t0, Lmpc_tc_genid
    addi a0, s10, OFF_CTC_ID
    ld a1, 16(sp)
    ld a2, 24(sp)
    call pm_buf_append
    j Lmpc_tc_fn2
Lmpc_tc_genid:
    addi a0, sp, 48
    li a1, 32
    li a2, CS_M_TC_SEED
    ld a3, 32(sp)
    call pm_snpr_id
    addi a0, sp, 48
    addi a1, sp, 80
    call l_m_norm_id
    addi a0, s10, OFF_CTC_ID
    addi a1, sp, 80
    li a2, 9
    call pm_buf_append
Lmpc_tc_fn2:
    mv a0, s9
    li a1, CS_K_FUNC
    call pm_jog
    mv s9, a0
    beqz s9, Lmpc_tcnext
    mv a0, s9
    li a1, CS_K_NAME
    addi a2, sp, 16
    call pm_jgs
    beqz a0, Lmpc_tc_arg
    ld t0, (OFF_CTC_NAME + OFF_BUF_LEN)(s10)
    bnez t0, Lmpc_tc_arg
    addi a0, s10, OFF_CTC_NAME
    ld a1, 16(sp)
    ld a2, 24(sp)
    call pm_buf_append
Lmpc_tc_arg:
    mv a0, s9
    li a1, CS_K_ARGUMENTS
    call pm_jog
    beqz a0, Lmpc_tcnext
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 3
    bne t0, t1, Lmpc_tc_argobj
    ld a1, OFF_JVAL_STR(a0)
    ld a2, (OFF_JVAL_STR + 8)(a0)
    addi a0, s10, OFF_CTC_ARGS
    call pm_buf_append
    j Lmpc_tcnext
Lmpc_tc_argobj:
    addi a1, s10, OFF_CTC_ARGS
    call pm_json_stringify
Lmpc_tcnext:
    addi s8, s8, 1
    j Lmpc_tcloop
Lmpc_done:
    tail pm_ep_28

.p2align 2
l_m_parse_raw_chunk:
    li a2, 0
    j l_m_parse_chunk

.p2align 2
l_m_parse_sse_chunk:
    li a2, 1
    j l_m_parse_chunk

.p2align 2
l_m_handle_sse:
    lla a2, l_m_parse_sse_chunk
    tail pm_cl_handle_sse_json

.p2align 2
l_m_on_bytes:
    lla a3, l_m_handle_sse
    tail pm_cl_sse_on_bytes

.globl pm_mistral_stream
.p2align 2
pm_mistral_stream:
    mv t0, ra
    call pm_pro_28s
    addi sp, sp, -832
    sd s5, 0(sp)
    sd a5, 8(sp)
    mv s5, a6
    call pm_str_ensure
    mv a0, s1
    mv a1, s4
    call pm_cl_abort_if
    bnez a0, Lms_exit
Lms_noab0:
    mv a0, s5
    li a1, CS_M_DEF_MOD
    call pm_cl_resolve_model
    mv s7, a0
    mv s8, a1
    li a0, 1
    li a1, M_KEY_CAP
    call calloc
    mv s9, a0
    beqz s9, Lms_exit
    addi a0, sp, 32
    li a1, 256
    call pm_buf_init
    mv a0, s5
    li a1, CS_M_ENV_KEY
    mv a2, s9
    li a3, M_KEY_CAP
    call pm_cl_resolve_key
    sext.w s10, a0
    bgez s10, Lms_key_ok
    mv a0, s10
    call pm_cl_err_cfg_id
    mv a1, a0
    j Lms_err_id
Lms_key_ok:
    addi a0, sp, 32
    mv a1, s5
    li a2, 0
    li a3, CS_M_DEF_URL
    call pm_cl_url_base
    ld a0, (32 + OFF_BUF_DATA)(sp)
    li a1, CS_M_DEF_URL
    call pm_scmp
    bnez a0, Lms_url_path
    bnez s10, Lms_url_path
    li a1, CS_M_ERR_KEY
    j Lms_err_id
Lms_url_path:
    ld a0, 32(sp)
    ld a1, 40(sp)
    li a2, CS_M_P_CHAT
    call pm_sends
    bnez a0, Lms_build
    ld a0, 32(sp)
    ld a1, 40(sp)
    li a2, CS_V_P_V1
    call pm_sends
    li a1, CS_M_P_CHAT
    bnez a0, Lms_url_app
    li a1, CS_M_P_V1CHAT
Lms_url_app:
    addi a0, sp, 32
    call pm_bcs
Lms_build:
    addi a0, sp, 56
    li a1, 1024
    call pm_buf_init
    addi a0, sp, 56
    mv a1, s5
    mv a2, s2
    mv a3, s3
    mv a4, s7
    mv a5, s8
    call l_m_build_body
    beqz a0, Lms_do_http
    addi a0, sp, 56
    call pm_buf_free
    li a1, CS_IMAGE_ERR
Lms_err_id:
    mv a0, s1
    call pm_cl_make_err_id
    j Lms_clean_url
Lms_do_http:
    li a0, 7
    mv a1, s4
    ld a2, 0(sp)
    ld a3, 8(sp)
    call pm_cl_state_new
    mv s10, a0
    addi a0, sp, 80
    li a1, 128
    call pm_buf_init
    addi s7, sp, 128
    li a0, CS_HDR_CT
    call pm_sp
    sd a0, 0(s7)
    addi s7, s7, 8
    li a0, CS_HDR_ACCEPT_SSE
    call pm_sp
    sd a0, 0(s7)
    addi s7, s7, 8
    lbu t0, 0(s9)
    beqz t0, Lms_hdr_null
    addi a0, sp, 80
    li a1, CS_HDR_AUTH
    mv a2, s9
    mv a3, s7
    call pm_cl_hdr_kv
    mv s7, a0
Lms_hdr_null:
    sd zero, 0(s7)
    ld a0, (32 + OFF_BUF_DATA)(sp)
    addi a1, sp, 128
    addi a2, sp, 56
    mv a3, s4
    lla a4, l_m_on_bytes
    mv a5, s10
    addi a6, sp, 168
    addi a7, sp, 544
    call pm_cl_http_post
    sext.w s8, a0
    addi a0, sp, 80
    call pm_buf_zero_free
    mv a0, s9
    li a1, M_KEY_CAP
    call pm_zero
    mv a0, s10
    lla a1, l_m_handle_sse
    call pm_cl_sse_end
    mv a0, s10
    mv a1, s8
    ld a2, 168(sp)
    lla a3, l_m_parse_raw_chunk
    li a4, 1
    call pm_cl_parse_raw_if
Lms_fin:
    mv a0, s1
    mv a1, s10
    mv a2, s8
    ld a3, 168(sp)
    addi a4, sp, 544
    call pm_cl_finish
    mv a0, s10
    call pm_cl_state_free
    addi a0, sp, 56
    call pm_buf_free
Lms_clean_url:
    addi a0, sp, 32
    call pm_buf_free
    mv a0, s9
    li a1, M_KEY_CAP
    call pm_zero_free
Lms_exit:
    tail pm_ep_28

.section .note.GNU-stack,"",@progbits

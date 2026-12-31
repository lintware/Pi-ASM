.include "pm_asm_abi_linux_riscv64.inc"
.include "pm_common_defs.inc"

.equ RESP_KEY_CAP, 16384
.equ RESP_IMAGE_MAX, 0x300000
.equ RESP_IMAGE_OPEN_FLAGS, (SYS_O_RDONLY | SYS_O_NONBLOCK | SYS_O_NOFOLLOW)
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
.equ OFF_RS_SSE, 48
.equ OFF_RS_ARENA, 128
.equ OFF_RS_TEXT, 160
.equ OFF_RS_RAW, 184
.equ OFF_RS_ERR, 208
.equ OFF_RS_USAGE, 232
.equ OFF_RS_SLOTS, 272
.equ OFF_RS_TCCAP, 280
.equ OFF_RS_SAW_TDELTA, 284
.equ SZ_RESP_STATE, 288

.text

.p2align 2
l_rsplit_pipe:
    beqz a0, Lrsp_empty
    mv t0, a0
Lrsp_l:
    lbu t1, 0(t0)
    beqz t1, Lrsp_none
    li t2, 0x7c
    beq t1, t2, Lrsp_hit
    addi t0, t0, 1
    j Lrsp_l
Lrsp_hit:
    sub t1, t0, a0
    sd a0, 0(a1)
    sd t1, 8(a1)
    addi t0, t0, 1
    mv t3, t0
Lrsp_l2:
    lbu t1, 0(t3)
    beqz t1, Lrsp_end2
    addi t3, t3, 1
    j Lrsp_l2
Lrsp_end2:
    sub t1, t3, t0
    sd t0, 0(a2)
    sd t1, 8(a2)
    ret
Lrsp_none:
    sub t1, t0, a0
    sd a0, 0(a1)
    sd t1, 8(a1)
    sd zero, 0(a2)
    sd zero, 8(a2)
    ret
Lrsp_empty:
    sd zero, 0(a1)
    sd zero, 8(a1)
    sd zero, 0(a2)
    sd zero, 8(a2)
    ret

.p2align 2
l_looks_like_jwt:
    beqz a0, Lljwt_no
    li t0, 0
    li t1, 0
Lljwt_l:
    lbu t2, 0(a0)
    addi a0, a0, 1
    beqz t2, Lljwt_end
    li t3, 0x2e
    bne t2, t3, Lljwt_ch
    beqz t1, Lljwt_no
    addi t0, t0, 1
    li t1, 0
    j Lljwt_l
Lljwt_ch:
    addi t1, t1, 1
    j Lljwt_l
Lljwt_end:
    li t3, 2
    bne t0, t3, Lljwt_no
    snez a0, t1
    ret
Lljwt_no:
    li a0, 0
    ret

.p2align 2
l_valid_az_res:
    beqz a0, Lvar_no
    lbu t0, 0(a0)
    beqz t0, Lvar_no
    li t1, 0x2d
    beq t0, t1, Lvar_no
    mv t0, ra
    call pm_pro_20
    mv s1, a0
    li s2, 0
Lvar_l:
    lbu a0, 0(s1)
    addi s1, s1, 1
    beqz a0, Lvar_end
    mv s2, a0
    li t0, 0x2d
    beq a0, t0, Lvar_l
    call pm_is_alnum
    bnez a0, Lvar_l
    tail pm_ep_20_0
Lvar_end:
    li t0, 0x2d
    sub a0, s2, t0
    snez a0, a0
    tail pm_ep_20
Lvar_no:
    li a0, 0
    ret

.p2align 2
l_normalize_id:
    mv t0, ra
    call pm_pro_24m
    li s5, 0
    beqz s1, Lnid_def
    beqz s2, Lnid_def
    addi t0, s4, -1
    li t1, 64
    bltu t0, t1, Lnid_c1
    mv t0, t1
Lnid_c1:
    bltu s2, t0, Lnid_l
    mv s2, t0
Lnid_l:
    bgeu s5, s2, Lnid_trim
    add t0, s1, s5
    lbu s6, 0(t0)
    li t1, 0x5f
    beq s6, t1, Lnid_keep
    li t1, 0x2d
    beq s6, t1, Lnid_keep
    mv a0, s6
    call pm_is_alnum
    bnez a0, Lnid_keep
    li s6, 0x5f
Lnid_keep:
    add t0, s3, s5
    sb s6, 0(t0)
    addi s5, s5, 1
    j Lnid_l
Lnid_trim:
    beqz s5, Lnid_def
    addi t0, s5, -1
    add t1, s3, t0
    lbu t1, 0(t1)
    li t2, 0x5f
    bne t1, t2, Lnid_ok
    mv s5, t0
    j Lnid_trim
Lnid_def:
    li a1, RS_CALL_DEF
    call pm_sp1
    mv a0, s3
    li a2, 4
    call memcpy
    li s5, 4
Lnid_ok:
    add t0, s3, s5
    sb zero, 0(t0)
    mv a0, s5
    tail pm_ep_24

.p2align 2
l_rs_parse_json:
    mv t0, ra
    call pm_pro_26m
    beqz s2, Lrpj_null
    beqz s3, Lrpj_null
    slli s4, s3, 3
    li t0, 0x10000
    add s4, s4, t0
    li t0, 0x40000
    bgeu s4, t0, Lrpj_minok
    mv s4, t0
Lrpj_minok:
    li s5, 0x1000000
    bleu s4, s5, Lrpj_maxok
    mv s4, s5
Lrpj_maxok:
    ld s6, (OFF_RS_ARENA + OFF_ARENA_CAP)(s1)
    bgeu s6, s4, Lrpj_try
Lrpj_reinit:
    addi a0, s1, OFF_RS_ARENA
    call pm_arena_destroy
    addi a0, s1, OFF_RS_ARENA
    mv a1, s4
    call pm_arena_init
    bnez a0, Lrpj_null
Lrpj_try:
    addi a0, s1, OFF_RS_ARENA
    call pm_arena_reset
    addi a0, s1, OFF_RS_ARENA
    mv a1, s2
    mv a2, s3
    li a3, 0
    call pm_json_parse
    beqz a0, Lrpj_grow
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 5
    beq t0, t1, Lrpj_ret
    li a0, 0
    j Lrpj_ret
Lrpj_grow:
    ld s6, (OFF_RS_ARENA + OFF_ARENA_CAP)(s1)
    ld s7, (OFF_RS_ARENA + OFF_ARENA_OFFSET)(s1)
    bgeu s6, s5, Lrpj_null
    add t0, s7, s3
    li t1, 8192
    add t0, t0, t1
    bltu t0, s6, Lrpj_null
    slli s4, s6, 2
    bleu s4, s5, Lrpj_reinit
    mv s4, s5
    j Lrpj_reinit
Lrpj_null:
    li a0, 0
Lrpj_ret:
    tail pm_ep_26

.p2align 2
l_rs_ensure_slot:
    mv t0, ra
    call pm_pro_20m
    call pm_cl_slot_find_bidx
    bnez a0, Lres_ret
    mv a0, s1
    lwu a1, OFF_RS_TCCNT(s1)
    call pm_cl_slot_get
    beqz a0, Lres_ret
    sd s2, OFF_RTC_OUTIDX(a0)
Lres_ret:
    tail pm_ep_20

.p2align 2
l_rs_emit_text:
    beqz a1, Lret_r0
    beqz a2, Lret_r0
    li t0, 1
    sw t0, OFF_RS_SAW_TDELTA(a0)
    tail pm_cl_emit_text
Lret_r0:
    ret

.p2align 2
l_rs_set_err_str:
    beqz a1, Lrse_r0
    beqz a2, Lrse_r0
    li t0, 1
    sw t0, OFF_RS_HASERR(a0)
    addi a0, a0, OFF_RS_ERR
    tail pm_buf_set
Lrse_r0:
    ret

.p2align 2
l_rs_jgs_err:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -16
    mv a0, s2
    mv a1, s3
    mv a2, sp
    call pm_jgs
    beqz a0, Lrje_ret
    mv a0, s1
    ld a1, 0(sp)
    ld a2, 8(sp)
    call l_rs_set_err_str
    li a0, 1
Lrje_ret:
    tail pm_ep_22

.p2align 2
l_rs_err_seq:
    mv t0, ra
    call pm_pro_22m
    li a0, RS_ERR_KEYS
    call pm_sp
    mv s4, a0
Lresq_l:
    andi t0, s3, 15
    srliw s3, s3, 4
    mv a0, s1
    mv a1, s2
    slli t0, t0, 1
    add t0, s4, t0
    lhu a2, 0(t0)
    beqz a2, Lresq_obj
    call l_rs_jgs_err
    j Lresq_c
Lresq_obj:
    call l_rs_try_err_obj
Lresq_c:
    bnez a0, Lresq_r
    bnez s3, Lresq_l
Lresq_r:
    tail pm_ep_22

.p2align 2
l_rs_extract_err_obj:
    beqz a1, Lreeo_no
    lw t0, OFF_JVAL_TYPE(a1)
    li t1, 5
    bne t0, t1, Lreeo_str
    mv t0, ra
    call pm_pro_20m
    li t0, 1
    sw t0, OFF_RS_HASERR(s1)
    li a2, 0x53
    call l_rs_err_seq
    tail pm_ep_20_1
Lreeo_str:
    li t1, 3
    bne t0, t1, Lreeo_no
    mv t0, ra
    call pm_pro_20m
    ld a1, (OFF_JVAL_STR + OFF_STR_PTR)(s2)
    ld a2, (OFF_JVAL_STR + OFF_STR_LEN)(s2)
    call l_rs_set_err_str
    tail pm_ep_20_1
Lreeo_no:
    li a0, 0
    ret

.p2align 2
l_rs_try_err_obj:
    mv t0, ra
    call pm_pro_20m
    mv a0, s2
    li a1, RS_K_ERROR
    call pm_jog
    mv a1, a0
    mv a0, s1
    call l_rs_extract_err_obj
    tail pm_ep_20

.p2align 2
l_rs_fill_fc_slot:
    mv t0, ra
    call pm_pro_24m
    mv a1, s3
    call l_rs_ensure_slot
    mv s5, a0
    beqz s5, Lrffs_ret
    mv a0, s2
    li a1, RS_K_CALL_ID
    addi a2, s5, OFF_RTC_ID
    li a3, 3
    call pm_jgs_to_buf
    bnez a0, Lrffs_name
    mv a0, s2
    li a1, RS_K_ID
    addi a2, s5, OFF_RTC_ID
    li a3, 2
    call pm_jgs_to_buf
Lrffs_name:
    mv a0, s2
    li a1, RS_K_NAME
    addi a2, s5, OFF_RTC_NAME
    li a3, 3
    call pm_jgs_to_buf
    mv a0, s2
    li a1, RS_K_ARGS
    addi a2, s5, OFF_RTC_ARGS
    li a3, 3
    call pm_jgs_to_buf
    beqz s4, Lrffs_ret
    li t0, 1
    sw t0, OFF_RTC_DONE(s5)
Lrffs_ret:
    mv a0, s5
    tail pm_ep_24

.p2align 2
l_rs_parse_resp_usage:
    beqz a1, Lrpru_r0
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -48
    mv a0, s2
    li a1, RS_K_USAGE
    call pm_jog
    mv s2, a0
    beqz s2, Lrpru_done
    li a1, RS_RESP_USG_KEYS
    mv a2, sp
    call pm_jgn_u64_tbl
    sd zero, 24(sp)
    sd zero, 32(sp)
    mv a0, s2
    li a1, RS_K_IN_DET
    call pm_jog
    beqz a0, Lrpru_store
    li a1, RS_RESP_DET_KEYS
    addi a2, sp, 24
    call pm_jgn_u64_tbl
Lrpru_store:
    ld t0, 0(sp)
    ld t1, 8(sp)
    ld t2, 16(sp)
    ld t3, 24(sp)
    ld t4, 32(sp)
    add t5, t3, t4
    bltu t5, t0, Lrpru_sub
    li t0, 0
    j Lrpru_st
Lrpru_sub:
    sub t0, t0, t5
Lrpru_st:
    addi t6, s1, OFF_RS_USAGE
    sd t0, OFF_USG_IN(t6)
    sd t1, OFF_USG_OUT(t6)
    sd t3, OFF_USG_CR(t6)
    sd t4, OFF_USG_CW(t6)
    sd t2, OFF_USG_TOT(t6)
Lrpru_done:
    tail pm_ep_22
Lrpru_r0:
    ret

.p2align 2
l_rs_finalize_resp_obj:
    beqz a1, Lrfro_r0
    mv t0, ra
    call pm_pro_24m
    addi sp, sp, -16
    li t0, 1
    sw t0, OFF_RS_SAW_TERM(s1)
    call l_rs_parse_resp_usage
    mv a0, s2
    li a1, RS_K_STATUS
    mv a2, sp
    call pm_jgs
    beqz a0, Lrfro_done
    ld a0, 0(sp)
    ld a1, 8(sp)
    li a2, RS_STATUS_TBL
    call pm_str_table_match
    beqz a0, Lrfro_stop0
    li t0, 1
    beq a0, t0, Lrfro_incomp
    li t0, 2
    blt a0, t0, Lrfro_done
    li t0, 3
    sw t0, OFF_RS_STOP(s1)
    mv a0, s1
    mv a1, s2
    call l_rs_try_err_obj
    bnez a0, Lrfro_done
    mv a0, s1
    li a1, RS_ERR_FAIL
    call pm_cl_set_err_id
    j Lrfro_done
Lrfro_incomp:
    mv a0, s2
    li a1, RS_K_INCOMP_D
    call pm_jog
    beqz a0, Lrfro_inc_err0
    li a1, RS_K_REASON
    mv a2, sp
    call pm_jgs
    beqz a0, Lrfro_inc_err0
    ld s3, 0(sp)
    ld s4, 8(sp)
    mv a0, s3
    mv a1, s4
    li a2, RS_ST_MAX_OUT
    call pm_seq
    beqz a0, Lrfro_inc_err_r
    li t0, 2
    sw t0, OFF_RS_STOP(s1)
    j Lrfro_done
Lrfro_inc_err_r:
    li t0, 3
    sw t0, OFF_RS_STOP(s1)
    mv a0, s1
    li a1, RS_ERR_INCOMP_P
    call pm_cl_set_err_id
    addi a0, s1, OFF_RS_ERR
    mv a1, s3
    mv a2, s4
    call pm_buf_append
    j Lrfro_done
Lrfro_inc_err0:
    li t0, 3
    sw t0, OFF_RS_STOP(s1)
    mv a0, s1
    li a1, RS_ERR_INCOMP
    call pm_cl_set_err_id
    j Lrfro_done
Lrfro_stop0:
    sw zero, OFF_RS_STOP(s1)
Lrfro_done:
    tail pm_ep_24
Lrfro_r0:
    ret

.p2align 2
l_rs_emit_msg_content:
    beqz a1, Lremc_r0
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -16
    mv a0, s2
    li a1, RS_K_CONTENT
    call pm_jog
    beqz a0, Lremc_done
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 4
    bne t0, t1, Lremc_done
    ld s3, OFF_JVAL_ARR_ITEMS(a0)
    ld s4, OFF_JVAL_ARR_COUNT(a0)
    li s5, 0
Lremc_loop:
    bgeu s5, s4, Lremc_done
    slli t0, s5, 3
    add t0, s3, t0
    ld s6, 0(t0)
    beqz s6, Lremc_nx
    mv a0, s6
    li a1, RS_K_TYPE
    mv a2, sp
    call pm_jgs
    beqz a0, Lremc_nx
    ld s7, 0(sp)
    ld s8, 8(sp)
    mv a0, s7
    mv a1, s8
    li a2, RS_T_OUT_TXT
    call pm_seq
    li a1, RS_K_TEXT
    bnez a0, Lremc_get
    mv a0, s7
    mv a1, s8
    li a2, RS_K_REFUSAL
    call pm_seq
    beqz a0, Lremc_nx
    li a1, RS_K_REFUSAL
Lremc_get:
    mv a0, s6
    mv a2, sp
    call pm_jgs
    beqz a0, Lremc_nx
    mv a0, s1
    ld a1, 0(sp)
    ld a2, 8(sp)
    call l_rs_emit_text
Lremc_nx:
    addi s5, s5, 1
    j Lremc_loop
Lremc_done:
    tail pm_ep_26
Lremc_r0:
    ret

.p2align 2
l_rs_slot_by_key:
    mv t0, ra
    call pm_pro_20m
    mv a0, s2
    mv a1, a2
    call pm_jgn_i64
    mv a1, a0
    mv a0, s1
    call l_rs_ensure_slot
    tail pm_ep_20

.p2align 2
l_handle_resp_sse:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -16
    mv a0, s3
    mv a1, s4
    li a2, RS_RESP_EV_TBL
    call pm_str_table_match
    bltz a0, Lhrs_done
    mv s5, a0
    li t0, 2
    bgeu s5, t0, Lhrs_c2
    mv a0, s2
    li a1, RS_K_DELTA
    mv a2, sp
    call pm_jgs
    beqz a0, Lhrs_done
    mv a0, s1
    ld a1, 0(sp)
    ld a2, 8(sp)
    call l_rs_emit_text
    j Lhrs_done
Lhrs_c2:
    li t0, 4
    bgeu s5, t0, Lhrs_c4
    mv a0, s1
    mv a1, s2
    li a2, RS_K_OUTIDX
    call l_rs_slot_by_key
    beqz a0, Lhrs_done
    addi a2, a0, OFF_RTC_ARGS
    li a1, RS_K_DELTA
    li a3, 0
    li t0, 3
    bne s5, t0, Lhrs_fc_go
    li a1, RS_K_ARGS
    li a3, 3
Lhrs_fc_go:
    mv a0, s2
    call pm_jgs_to_buf
    j Lhrs_done
Lhrs_c4:
    li t0, 6
    bgeu s5, t0, Lhrs_c6
    mv a0, s2
    li a1, RS_K_ITEM
    call pm_jog
    mv s6, a0
    beqz s6, Lhrs_done
    li a1, RS_K_TYPE
    mv a2, sp
    call pm_jgs
    beqz a0, Lhrs_done
    ld s7, 0(sp)
    ld s8, 8(sp)
    mv a0, s7
    mv a1, s8
    li a2, RS_T_FC
    call pm_seq
    beqz a0, Lhrs_id_msg
    mv a0, s2
    li a1, RS_K_OUTIDX
    call pm_jgn_i64
    mv a2, a0
    mv a0, s1
    mv a1, s6
    addi a3, s5, -4
    call l_rs_fill_fc_slot
    j Lhrs_done
Lhrs_id_msg:
    li t0, 5
    bne s5, t0, Lhrs_done
    mv a0, s7
    mv a1, s8
    li a2, RS_T_MSG
    call pm_seq
    beqz a0, Lhrs_done
    lw t0, OFF_RS_SAW_TDELTA(s1)
    bnez t0, Lhrs_done
    mv a0, s1
    mv a1, s6
    call l_rs_emit_msg_content
    j Lhrs_done
Lhrs_c6:
    li t0, 9
    bgeu s5, t0, Lhrs_c9
    mv a0, s2
    li a1, RS_K_RESP
    call pm_jog
    mv a1, a0
    mv a0, s1
    call l_rs_finalize_resp_obj
    j Lhrs_done
Lhrs_c9:
    li t0, 1
    sw t0, OFF_RS_HASERR(s1)
    li t1, 10
    beq s5, t1, Lhrs_err
    sw t0, OFF_RS_SAW_TERM(s1)
    mv a0, s2
    li a1, RS_K_RESP
    call pm_jog
    beqz a0, Lhrs_f_def
    mv a1, a0
    mv a0, s1
    call l_rs_try_err_obj
    bnez a0, Lhrs_done
Lhrs_f_def:
    mv a0, s1
    li a1, RS_ERR_FAIL
    call pm_cl_set_err_id
    j Lhrs_done
Lhrs_err:
    mv a0, s1
    mv a1, s2
    li a2, 0x523
    call l_rs_err_seq
Lhrs_done:
    tail pm_ep_26

.p2align 2
l_rs_parse_pm_usage:
    beqz a1, Lrppu_r0
    mv t0, ra
    call pm_pro_20m
    mv a0, s2
    li a1, RS_K_USAGE
    call pm_jog
    beqz a0, Lrppu_done
    li a1, RS_PM_USG_KEYS
    addi a2, s1, OFF_RS_USAGE
    call pm_jgn_u64_tbl
Lrppu_done:
    tail pm_ep_20
Lrppu_r0:
    ret

.p2align 2
l_handle_pm_sse:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -16
    mv a0, s3
    mv a1, s4
    li a2, RS_PM_EV_TBL
    call pm_str_table_match
    bltz a0, Lhps_done
    mv s5, a0
    li t0, 2
    bgeu s5, t0, Lhps_c2
    beqz s5, Lhps_td
    lw t0, OFF_RS_SAW_TDELTA(s1)
    bnez t0, Lhps_done
Lhps_td:
    li a1, RS_K_DELTA
    beqz s5, Lhps_td_go
    li a1, RS_K_CONTENT
Lhps_td_go:
    mv a0, s2
    mv a2, sp
    call pm_jgs
    beqz a0, Lhps_done
    mv a0, s1
    ld a1, 0(sp)
    ld a2, 8(sp)
    call l_rs_emit_text
    j Lhps_done
Lhps_c2:
    li t0, 5
    bgeu s5, t0, Lhps_c5
    mv a0, s1
    mv a1, s2
    li a2, RS_PM_K_CIDX
    call l_rs_slot_by_key
    mv s6, a0
    beqz s6, Lhps_done
    li t0, 3
    beq s5, t0, Lhps_tcd
    bltu t0, s5, Lhps_tce
    mv a0, s2
    li a1, RS_K_ID
    addi a2, s6, OFF_RTC_ID
    li a3, 2
    call pm_jgs_to_buf
    mv a0, s2
    li a1, RS_PM_K_TNAME
    addi a2, s6, OFF_RTC_NAME
    li a3, 2
    call pm_jgs_to_buf
    addi a0, s6, OFF_RTC_ARGS
    call pm_buf_clear
    j Lhps_done
Lhps_tcd:
    mv a0, s2
    li a1, RS_K_DELTA
    addi a2, s6, OFF_RTC_ARGS
    li a3, 0
    call pm_jgs_to_buf
    j Lhps_done
Lhps_tce:
    li t0, 1
    sw t0, OFF_RTC_DONE(s6)
    mv a0, s2
    li a1, RS_PM_K_TCALL
    call pm_jog
    mv s7, a0
    beqz s7, Lhps_done
    li a1, RS_K_ID
    addi a2, s6, OFF_RTC_ID
    li a3, 3
    call pm_jgs_to_buf
    mv a0, s7
    li a1, RS_K_NAME
    addi a2, s6, OFF_RTC_NAME
    li a3, 3
    call pm_jgs_to_buf
    mv a0, s7
    li a1, RS_K_ARGS
    call pm_jog
    beqz a0, Lhps_done
    mv s8, a0
    addi a0, s6, OFF_RTC_ARGS
    call pm_buf_clear
    mv a0, s8
    addi a1, s6, OFF_RTC_ARGS
    call pm_json_stringify
    j Lhps_done
Lhps_c5:
    li t0, 1
    sw t0, OFF_RS_SAW_TERM(s1)
    mv a0, s1
    mv a1, s2
    call l_rs_parse_pm_usage
    li t0, 6
    beq s5, t0, Lhps_err
    mv a0, s2
    li a1, RS_K_REASON
    mv a2, sp
    call pm_jgs
    beqz a0, Lhps_done
    ld a0, 0(sp)
    ld a1, 8(sp)
    li a2, RS_PM_REASON_TBL
    call pm_str_table_match
    li t0, 0
    bltz a0, Lhps_st_stop
    addi t0, a0, 1
Lhps_st_stop:
    sw t0, OFF_RS_STOP(s1)
    j Lhps_done
Lhps_err:
    li t0, 1
    sw t0, OFF_RS_HASERR(s1)
    mv a0, s1
    mv a1, s2
    li a2, 0x321
    call l_rs_err_seq
    bnez a0, Lhps_done
    mv a0, s1
    li a1, RS_ERR_FAIL
    call pm_cl_set_err_id
Lhps_done:
    tail pm_ep_26

.p2align 2
l_resp_handle_sse:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -16
    ld s3, OFF_SSEV_DATA(s2)
    ld s4, OFF_SSEV_LEN(s2)
    beqz s3, Lrhs_done
    beqz s4, Lrhs_done
    lwu t0, OFF_RS_SSECNT(s1)
    addi t0, t0, 1
    sw t0, OFF_RS_SSECNT(s1)
    mv a0, s3
    mv a1, s4
    li a2, RS_DONE
    call pm_seq
    bnez a0, Lrhs_done
    mv a0, s1
    mv a1, s3
    mv a2, s4
    call l_rs_parse_json
    beqz a0, Lrhs_bad
    mv s5, a0
    li a1, RS_K_TYPE
    mv a2, sp
    call pm_jgs
    bnez a0, Lrhs_ev_ok
    ld s6, OFF_SSEV_EVENT(s2)
    beqz s6, Lrhs_done
    mv a0, s6
    call strlen
    mv s7, a0
    j Lrhs_disp
Lrhs_ev_ok:
    ld s6, 0(sp)
    ld s7, 8(sp)
Lrhs_disp:
    mv a0, s1
    mv a1, s5
    mv a2, s6
    mv a3, s7
    lw t0, OFF_RS_MODE(s1)
    li t1, RESP_MODE_RADIUS
    beq t0, t1, Lrhs_disp_pm
    call l_handle_resp_sse
    j Lrhs_done
Lrhs_disp_pm:
    call l_handle_pm_sse
    j Lrhs_done
Lrhs_bad:
    mv a0, s1
    li a1, RS_ERR_BAD_JSON
    call pm_cl_set_err_id
Lrhs_done:
    tail pm_ep_26

.p2align 2
l_resp_parse_non_sse:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -16
    ld a1, (OFF_RS_RAW + OFF_BUF_DATA)(s1)
    ld a2, (OFF_RS_RAW + OFF_BUF_LEN)(s1)
    call l_rs_parse_json
    beqz a0, Lrpns_done
    mv s4, a0
    mv a0, s1
    mv a1, s4
    li a2, 0x42
    call l_rs_err_seq
    bnez a0, Lrpns_done
    lw t0, OFF_RS_MODE(s1)
    li t1, RESP_MODE_RADIUS
    beq t0, t1, Lrpns_done
    mv a0, s4
    li a1, RS_K_OUTPUT
    call pm_jog
    beqz a0, Lrpns_chk_st
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 4
    bne t0, t1, Lrpns_chk_st
    ld s5, OFF_JVAL_ARR_ITEMS(a0)
    ld s6, OFF_JVAL_ARR_COUNT(a0)
    li s7, 0
Lrpns_loop:
    bgeu s7, s6, Lrpns_fin
    slli t0, s7, 3
    add t0, s5, t0
    ld s8, 0(t0)
    beqz s8, Lrpns_nx
    mv a0, s8
    li a1, RS_K_TYPE
    mv a2, sp
    call pm_jgs
    beqz a0, Lrpns_nx
    ld s2, 0(sp)
    ld s3, 8(sp)
    mv a0, s2
    mv a1, s3
    li a2, RS_T_MSG
    call pm_seq
    beqz a0, Lrpns_fc
    mv a0, s1
    mv a1, s8
    call l_rs_emit_msg_content
    j Lrpns_nx
Lrpns_fc:
    mv a0, s2
    mv a1, s3
    li a2, RS_T_FC
    call pm_seq
    beqz a0, Lrpns_nx
    mv a0, s1
    mv a1, s8
    mv a2, s7
    li a3, 1
    call l_rs_fill_fc_slot
Lrpns_nx:
    addi s7, s7, 1
    j Lrpns_loop
Lrpns_chk_st:
    mv a0, s4
    li a1, RS_K_STATUS
    mv a2, sp
    call pm_jgs
    beqz a0, Lrpns_done
Lrpns_fin:
    mv a0, s1
    mv a1, s4
    call l_rs_finalize_resp_obj
Lrpns_done:
    tail pm_ep_26

.p2align 2
l_resp_parse_http_err:
    mv t0, ra
    call pm_pro_22m
    ld t0, (OFF_RS_ERR + OFF_BUF_LEN)(s1)
    bnez t0, Lrphe_done
    ld a1, (OFF_RS_RAW + OFF_BUF_DATA)(s1)
    ld a2, (OFF_RS_RAW + OFF_BUF_LEN)(s1)
    call l_rs_parse_json
    beqz a0, Lrphe_done
    mv a1, a0
    mv a0, s1
    li a2, 0x432
    call l_rs_err_seq
Lrphe_done:
    tail pm_ep_22

.p2align 2
l_resp_on_bytes:
    lla a3, l_resp_handle_sse
    tail pm_cl_sse_on_bytes

.p2align 2
l_rappend_valid_args_str:
    mv t0, ra
    call pm_pro_24m
    addi sp, sp, -32
    mv a0, sp
    li a1, 128
    call pm_buf_init
    mv a0, sp
    mv a1, s2
    mv a2, s3
    call pm_append_raw_json
    mv a0, s1
    ld a1, 0(sp)
    ld a2, 8(sp)
    call pm_buf_append_json_str
    mv a0, sp
    call pm_buf_free
    tail pm_ep_24

.p2align 2
l_norm_pipe_id:
    mv t0, ra
    call pm_pro_20m
    addi sp, sp, -32
    mv a1, sp
    addi a2, sp, 16
    call l_rsplit_pipe
    ld a0, 0(sp)
    ld a1, 8(sp)
    mv a2, s2
    li a3, 80
    call l_normalize_id
    tail pm_ep_20

.p2align 2
l_build_resp_body:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -240
    sd a4, 0(sp)
    sd a5, 8(sp)
    sw a6, 16(sp)
    sw a7, 20(sp)
    ld t0, 16(s0)
    sd t0, 24(sp)
    lw t0, 24(s0)
    sw t0, 32(sp)
    li a1, RS_J_MODEL
    ld a2, 8(sp)
    call pm_bkv19
    li a1, RS_J_STORE_F
    call pm_bcs19
    li t0, RESP_MODE_CODEX
    bne s2, t0, Lbrb_maxtok
    addi a0, sp, 48
    li a1, 128
    call pm_buf_init
    ld a3, 0(sp)
    li t0, 1
    bleu a3, t0, Lbrb_csys_cnt
    mv a3, t0
Lbrb_csys_cnt:
    addi a0, sp, 48
    mv a1, s3
    mv a2, s4
    call pm_collect_sys
    ld a2, 48(sp)
    ld a3, 56(sp)
    bnez a3, Lbrb_csys_out
    li a0, RS_DEF_SYS
    call pm_sp
    mv s6, a0
    call strlen
    mv a2, s6
    mv a3, a0
Lbrb_csys_out:
    li a1, RS_J_INSTR
    call pm_bkvn19
    addi a0, sp, 48
    call pm_buf_free
    li a1, RS_J_CODEX_EXT
    call pm_bcs19
    j Lbrb_tools
Lbrb_maxtok:
    lw t0, 20(sp)
    bnez t0, Lbrb_tools
    lwu s6, 16(sp)
    beqz s6, Lbrb_tools
    li t0, 16
    bgeu s6, t0, Lbrb_mt_ok
    mv s6, t0
Lbrb_mt_ok:
    li a1, RS_J_MAXOUT
    call pm_bcs19
    mv a0, s1
    mv a1, s6
    call pm_buf_append_u64
Lbrb_tools:
    mv a0, s1
    mv a1, s3
    li a2, TOOL_FMT_CODEX
    li t0, RESP_MODE_CODEX
    beq s2, t0, Lbrb_tools_go
    li a2, TOOL_FMT_OAI
Lbrb_tools_go:
    call pm_emit_tools_json
    li a1, RS_J_INPUT
    call pm_bcs19
    ld s5, 0(sp)
    li s6, -1
    ld t0, 24(sp)
    beqz t0, Lbrb_sys_in
    mv a0, s4
    mv a1, s5
    li a2, 1
    call pm_find_last_role
    mv s6, a0
Lbrb_sys_in:
    sd s6, 40(sp)
    sd zero, 72(sp)
    li t0, RESP_MODE_CODEX
    beq s2, t0, Lbrb_mloop0
    beqz s5, Lbrb_cfg_sys
    lw t0, OFF_MSG_ROLE(s4)
    bnez t0, Lbrb_cfg_sys
    ld t0, OFF_MSG_TEXT_LEN(s4)
    bnez t0, Lbrb_mloop0
Lbrb_cfg_sys:
    beqz s3, Lbrb_mloop0
    ld s8, OFF_PCFG_SYS(s3)
    beqz s8, Lbrb_mloop0
    lbu t0, 0(s8)
    beqz t0, Lbrb_mloop0
    addi a1, sp, 72
    call pm_comma19
    li a1, RS_J_RSYS
    mv a2, s8
    call pm_bkv19_c
Lbrb_mloop0:
    li s7, 0
Lbrb_mloop:
    bgeu s7, s5, Lbrb_end
    li t0, SZ_PM_MSG
    mul t0, s7, t0
    add s8, s4, t0
    lw t1, OFF_MSG_ROLE(s8)
    beqz t1, Lbrb_m_sys
    li t0, 1
    beq t1, t0, Lbrb_m_user
    li t0, 2
    beq t1, t0, Lbrb_m_asst
    li t0, 3
    beq t1, t0, Lbrb_m_tr
    j Lbrb_mnext
Lbrb_m_sys:
    li t0, RESP_MODE_CODEX
    bne s2, t0, Lbrb_m_sys_go
    beqz s7, Lbrb_mnext
Lbrb_m_sys_go:
    ld t0, OFF_MSG_TEXT_LEN(s8)
    beqz t0, Lbrb_mnext
    addi a1, sp, 72
    call pm_comma19
    li a1, RS_J_RSYS
    ld a2, OFF_MSG_TEXT(s8)
    ld a3, OFF_MSG_TEXT_LEN(s8)
    call pm_bkvn19_c
    j Lbrb_mnext
Lbrb_m_user:
    addi a1, sp, 72
    call pm_comma19
    li a1, RS_J_RUSER0
    ld a2, OFF_MSG_TEXT(s8)
    ld a3, OFF_MSG_TEXT_LEN(s8)
    call pm_bkvn19
    ld t0, 40(sp)
    bne s7, t0, Lbrb_m_user_noimg
    ld s9, 24(sp)
    beqz s9, Lbrb_m_user_noimg
    lw t0, 32(sp)
    li t1, RS_JPEG
    bnez t0, Lbrb_u_mime
    li t1, RS_PNG
Lbrb_u_mime:
    sd t1, 80(sp)
    ld t0, OFF_BUF_DATA(s9)
    ld t1, OFF_BUF_LEN(s9)
    sd t0, 88(sp)
    sd t1, 96(sp)
    li a1, RS_SCR_RUSER_IMG
    addi a2, sp, 80
    call pm_jemit19
    j Lbrb_mnext
Lbrb_m_user_noimg:
    li a1, RS_J_RUSER_END
    call pm_bcs19
    j Lbrb_mnext
Lbrb_m_asst:
    ld a2, OFF_MSG_TEXT(s8)
    ld a3, OFF_MSG_TEXT_LEN(s8)
    beqz a2, Lbrb_m_atc
    beqz a3, Lbrb_m_atc
    addi a1, sp, 72
    call pm_comma19
    li a1, RS_SCR_RASST
    addi a2, s8, OFF_MSG_TEXT
    call pm_jemit19
Lbrb_m_atc:
    ld s9, OFF_MSG_TC_CNT(s8)
    beqz s9, Lbrb_mnext
    li s10, 0
Lbrb_tcl:
    bgeu s10, s9, Lbrb_mnext
    addi a1, sp, 72
    call pm_comma19
    ld t0, OFF_MSG_TCS(s8)
    slli t1, s10, 5
    add t0, t0, t1
    sd t0, 128(sp)
    ld a0, OFF_TC_ID(t0)
    addi a1, sp, 144
    call l_norm_pipe_id
    addi t0, sp, 144
    sd t0, 80(sp)
    sd a0, 88(sp)
    ld t0, 128(sp)
    ld t1, OFF_TC_NAME(t0)
    sd t1, 96(sp)
    li a1, RS_SCR_RFC
    addi a2, sp, 80
    call pm_jemit19
    ld t0, 128(sp)
    mv a0, s1
    ld a1, OFF_TC_ARGS(t0)
    ld a2, OFF_TC_ARGS_LEN(t0)
    call l_rappend_valid_args_str
    li a1, 0x7d
    call pm_bch19
    addi s10, s10, 1
    j Lbrb_tcl
Lbrb_m_tr:
    addi a1, sp, 72
    call pm_comma19
    ld a0, OFF_MSG_TCID(s8)
    addi a1, sp, 144
    call l_norm_pipe_id
    addi t0, sp, 144
    sd t0, 80(sp)
    sd a0, 88(sp)
    ld a2, OFF_MSG_TEXT(s8)
    ld a3, OFF_MSG_TEXT_LEN(s8)
    beqz a2, Lbrb_tr_def
    bnez a3, Lbrb_tr_ok
Lbrb_tr_def:
    li a0, RS_NO_TOUT
    call pm_sp
    mv s9, a0
    call strlen
    mv a2, s9
    mv a3, a0
Lbrb_tr_ok:
    sd a2, 96(sp)
    sd a3, 104(sp)
    li a1, RS_SCR_RFCOUT
    addi a2, sp, 80
    call pm_jemit19
Lbrb_mnext:
    addi s7, s7, 1
    j Lbrb_mloop
Lbrb_end:
    li a1, RS_J_ARR_END
    call pm_bcs19
    tail pm_ep_28

.p2align 2
l_build_pm_body:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -160
    sd a4, 0(sp)
    sd a5, 8(sp)
    sw a6, 16(sp)
    ld t0, 16(s0)
    sd t0, 24(sp)
    lw t0, 24(s0)
    sw t0, 32(sp)
    li a1, RS_J_MODEL
    ld a2, 8(sp)
    call pm_bkv19
    li a1, RS_PM_J_CTX0
    call pm_bcs19
    sd zero, 48(sp)
    addi a0, sp, 64
    li a1, 128
    call pm_buf_init
    ld s5, 0(sp)
    addi a0, sp, 64
    mv a1, s3
    mv a2, s4
    mv a3, s5
    call pm_collect_sys
    li s6, 0
    beqz s3, Lbpm_sys_has
    ld s6, OFF_PCFG_TOOLS(s3)
Lbpm_sys_has:
    li s7, 0
    beqz s6, Lbpm_sys_emit_chk
    li t0, OFF_TREG_COUNT
    add t0, s6, t0
    ld s7, 0(t0)
Lbpm_sys_emit_chk:
    ld t0, (64 + OFF_BUF_LEN)(sp)
    or t1, t0, s7
    beqz t1, Lbpm_sys_free
    addi a1, sp, 48
    call pm_comma19
    li a1, RS_PM_J_SYS0
    ld a2, 64(sp)
    ld a3, 72(sp)
    call pm_bkvn19
    beqz s7, Lbpm_sys_ts
    mv a0, s1
    mv a1, s3
    li a2, TOOL_FMT_RADIUS
    call pm_emit_tools_json
Lbpm_sys_ts:
    li a1, RS_PM_J_TS
    call pm_bcs19
    li a1, 0x30
    call pm_bch19
    li a1, 0x7d
    call pm_bch19
Lbpm_sys_free:
    addi a0, sp, 64
    call pm_buf_free
    li s6, -1
    ld t0, 24(sp)
    beqz t0, Lbpm_lu_done
    mv a0, s4
    mv a1, s5
    li a2, 1
    call pm_find_last_role
    mv s6, a0
Lbpm_lu_done:
    sd s6, 40(sp)
    li s7, 0
Lbpm_mloop:
    bgeu s7, s5, Lbpm_end
    li t0, SZ_PM_MSG
    mul t0, s7, t0
    add s8, s4, t0
    lw t1, OFF_MSG_ROLE(s8)
    li t0, 1
    beq t1, t0, Lbpm_m_user
    li t0, 2
    beq t1, t0, Lbpm_m_asst
    li t0, 3
    beq t1, t0, Lbpm_m_tr
    j Lbpm_mnext
Lbpm_m_user:
    addi a1, sp, 48
    call pm_comma19
    ld t0, 40(sp)
    bne s7, t0, Lbpm_u_plain
    ld s9, 24(sp)
    beqz s9, Lbpm_u_plain
    ld t0, OFF_MSG_TEXT(s8)
    ld t1, OFF_MSG_TEXT_LEN(s8)
    sd t0, 96(sp)
    sd t1, 104(sp)
    ld t0, OFF_BUF_DATA(s9)
    ld t1, OFF_BUF_LEN(s9)
    sd t0, 112(sp)
    sd t1, 120(sp)
    lw t0, 32(sp)
    li t1, RS_JPEG
    bnez t0, Lbpm_u_mime
    li t1, RS_PNG
Lbpm_u_mime:
    sd t1, 128(sp)
    li a1, RS_SCR_PM_USRI
    addi a2, sp, 96
    call pm_jemit19
    j Lbpm_u_ts
Lbpm_u_plain:
    li a1, RS_PM_J_USR0
    ld a2, OFF_MSG_TEXT(s8)
    ld a3, OFF_MSG_TEXT_LEN(s8)
    call pm_bkvn19
Lbpm_u_ts:
    li a1, RS_PM_J_TS
    call pm_bcs19
    mv a0, s1
    ld a1, OFF_MSG_TS(s8)
    call pm_buf_append_u64
    li a1, 0x7d
    call pm_bch19
    j Lbpm_mnext
Lbpm_m_asst:
    addi a1, sp, 48
    call pm_comma19
    li a1, RS_PM_J_AST0
    call pm_bcs19
    sd zero, 56(sp)
    ld a2, OFF_MSG_TEXT(s8)
    ld a3, OFF_MSG_TEXT_LEN(s8)
    beqz a2, Lbpm_a_tcs
    beqz a3, Lbpm_a_tcs
    addi a1, sp, 56
    call pm_comma19
    li a1, RS_PM_J_BTXT
    ld a2, OFF_MSG_TEXT(s8)
    ld a3, OFF_MSG_TEXT_LEN(s8)
    call pm_bkvn19_c
Lbpm_a_tcs:
    ld s9, OFF_MSG_TC_CNT(s8)
    li s10, 0
Lbpm_a_tcl:
    bgeu s10, s9, Lbpm_a_tail
    addi a1, sp, 56
    call pm_comma19
    ld t0, OFF_MSG_TCS(s8)
    slli t1, s10, 5
    add t0, t0, t1
    sd t0, 144(sp)
    li a1, RS_SCR_PM_BTC
    mv a2, t0
    call pm_jemit19
    ld t0, 144(sp)
    mv a0, s1
    ld a1, OFF_TC_ARGS(t0)
    ld a2, OFF_TC_ARGS_LEN(t0)
    call pm_append_raw_json
    li a1, 0x7d
    call pm_bch19
    addi s10, s10, 1
    j Lbpm_a_tcl
Lbpm_a_tail:
    li s10, 0
    beqz s3, Lbpm_a_pdef
    ld s10, OFF_PCFG_PNAME(s3)
    beqz s10, Lbpm_a_pdef
    lbu t0, 0(s10)
    bnez t0, Lbpm_a_pok
Lbpm_a_pdef:
    li a0, RS_RAD_PROV
    call pm_sp
    mv s10, a0
Lbpm_a_pok:
    ld t0, 8(sp)
    sd s10, 96(sp)
    sd t0, 104(sp)
    li t1, RS_PM_R_TU
    bnez s9, Lbpm_a_rsn
    li t1, RS_PM_R_STOP
Lbpm_a_rsn:
    sd t1, 112(sp)
    li a1, RS_SCR_PM_ATAIL
    addi a2, sp, 96
    call pm_jemit19
    j Lbpm_u_ts
Lbpm_m_tr:
    addi a1, sp, 48
    call pm_comma19
    ld t0, OFF_MSG_TCID(s8)
    ld t1, OFF_MSG_TNAME(s8)
    sd t0, 96(sp)
    sd t1, 104(sp)
    ld t0, OFF_MSG_TEXT(s8)
    ld t1, OFF_MSG_TEXT_LEN(s8)
    sd t0, 112(sp)
    sd t1, 120(sp)
    lbu t0, OFF_MSG_IS_ERR(s8)
    li t1, RS_TRUE
    bnez t0, Lbpm_tr_eb
    li t1, RS_FALSE
Lbpm_tr_eb:
    sd t1, 128(sp)
    li a1, RS_SCR_PM_TR
    addi a2, sp, 96
    call pm_jemit19
    j Lbpm_u_ts
Lbpm_mnext:
    addi s7, s7, 1
    j Lbpm_mloop
Lbpm_end:
    lwu t0, 16(sp)
    sd t0, 96(sp)
    li a1, RS_SCR_PM_END
    addi a2, sp, 96
    call pm_jemit19
    tail pm_ep_28

.p2align 2
l_is_codex_req:
    beqz a0, Licr_no
    mv t0, ra
    call pm_pro_20m
    ld s2, OFF_PCFG_PNAME(s1)
    beqz s2, Licr_url
    mv a0, s2
    li a1, RS_CODEX_PROV
    call pm_scmp
    beqz a0, Licr_yes
Licr_url:
    ld s2, OFF_PCFG_URL(s1)
    beqz s2, Licr_no2
    mv a0, s2
    li a1, RS_CODEX_HOST
    call pm_sstrstr
    bnez a0, Licr_yes
    mv a0, s2
    call strlen
    mv s1, a0
    mv a0, s2
    mv a1, s1
    li a2, RS_CODEX_SFX_FULL
    call pm_sends
    bnez a0, Licr_yes
    mv a0, s2
    mv a1, s1
    li a2, RS_CODEX_SFX_PART
    call pm_sends
    bnez a0, Licr_yes
Licr_no2:
    tail pm_ep_20_0
Licr_yes:
    tail pm_ep_20_1
Licr_no:
    li a0, 0
    ret

.p2align 2
l_resolve_codex_url:
    mv t0, ra
    call pm_pro_22m
    li a2, 0
    li a3, RS_CODEX_DEF_URL
    call pm_cl_url_base
    ld a0, OFF_BUF_DATA(s1)
    ld a1, OFF_BUF_LEN(s1)
    li a2, RS_CODEX_SFX_FULL
    call pm_sends
    bnez a0, Lrcu_done
    ld a0, OFF_BUF_DATA(s1)
    ld a1, OFF_BUF_LEN(s1)
    li a2, RS_CODEX_SFX_PART
    call pm_sends
    li a1, RS_P_RESP
    bnez a0, Lrcu_app
    li a1, RS_CODEX_SFX_FULL
Lrcu_app:
    call pm_bcs19
Lrcu_done:
    tail pm_ep_22

.p2align 2
l_resolve_simple_url:
    mv t0, ra
    call pm_pro_26m
    mv s6, a4
    mv s7, a5
    mv s8, a6
    mv a0, s1
    mv a1, s2
    mv a2, s4
    mv a3, s6
    call pm_cl_url_base
    ld a0, OFF_BUF_DATA(s1)
    mv a1, s7
    call pm_sstarts
    sw a0, 0(s3)
    ld a0, OFF_BUF_DATA(s1)
    ld a1, OFF_BUF_LEN(s1)
    mv a2, s8
    call pm_sends
    bnez a0, Lrsu_done
    mv a1, s8
    call pm_bcs19
Lrsu_done:
    tail pm_ep_26

.p2align 2
l_az_prov_id:
    beqz a0, Lazp_def
    ld t0, OFF_PCFG_PNAME(a0)
    beqz t0, Lazp_def
    lbu t1, 0(t0)
    beqz t1, Lazp_def
    mv a0, t0
    ret
Lazp_def:
    li a0, RS_AZ_PROV
    tail pm_sp

.p2align 2
l_is_az_host:
    mv t0, ra
    call pm_pro_22m
    li a0, RS_AZ_HOSTS_TBL
    call pm_sp
    mv s3, a0
Liah_l:
    lbu t0, 0(s3)
    beqz t0, Liah_no
    mv a0, s1
    mv a1, s2
    mv a2, s3
    call pm_ends_with
    bnez a0, Liah_ret
    mv a0, s3
    call pm_cstr_next
    mv s3, a0
    j Liah_l
Liah_no:
    li a0, 0
Liah_ret:
    tail pm_ep_22

.p2align 2
l_az_get_env:
    mv t1, ra
    call pm_sp1
    mv ra, t1
    tail pm_auth_get_env

.p2align 2
l_resolve_azure_url:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -48
    li a0, RESP_AZ_URL_CAP
    call malloc
    mv s10, a0
    beqz s10, Lrau_miss
    mv a0, s2
    call l_az_prov_id
    mv s3, a0
    mv a0, s3
    li a1, RS_AZ_ENV_URL
    mv a2, s10
    li a3, RESP_AZ_URL_CAP
    call l_az_get_env
    beqz a0, Lrau_res
    li t0, (RESP_AZ_URL_CAP - 1)
    bgeu a0, t0, Lrau_long
    mv a0, s1
    mv a1, s10
    call pm_buf_append_cstr
    j Lrau_chk_tmpl
Lrau_res:
    mv a0, s3
    li a1, RS_AZ_ENV_RES
    mv a2, s10
    li a3, RESP_AZ_URL_CAP
    call l_az_get_env
    beqz a0, Lrau_cfg
    li t0, (RESP_AZ_URL_CAP - 1)
    bgeu a0, t0, Lrau_long
    mv a0, s10
    call l_valid_az_res
    beqz a0, Lrau_badres
    mv a0, s1
    li a1, RS_AZ_HTTPS
    mv a2, s10
    call pm_bcs_cstr
    li a1, RS_AZ_DOMAIN
    call pm_bcs19
    j Lrau_chk_tmpl
Lrau_cfg:
    beqz s2, Lrau_miss
    ld s4, OFF_PCFG_URL(s2)
    beqz s4, Lrau_miss
    lbu t0, 0(s4)
    beqz t0, Lrau_miss
    mv a0, s1
    mv a1, s4
    call pm_buf_append_cstr
Lrau_chk_tmpl:
    ld a0, OFF_BUF_DATA(s1)
    li a1, 0x7b
    call strchr
    bnez a0, Lrau_miss
    mv a0, s1
    call pm_buf_strip_slash
    ld s4, OFF_BUF_DATA(s1)
    ld s5, OFF_BUF_LEN(s1)
    mv a0, s4
    li a1, RS_SCHEME
    call pm_sstrstr
    beqz a0, Lrau_resp
    sub s6, a0, s4
    addi s6, s6, 3
    mv s7, s6
Lrau_hend:
    bgeu s7, s5, Lrau_hchk
    add t0, s4, s7
    lbu t1, 0(t0)
    li t2, 0x2f
    beq t1, t2, Lrau_hchk
    li t2, 0x3f
    beq t1, t2, Lrau_hchk
    li t2, 0x3a
    beq t1, t2, Lrau_hchk
    addi s7, s7, 1
    j Lrau_hend
Lrau_hchk:
    add a0, s4, s6
    sub a1, s7, s6
    call l_is_az_host
    beqz a0, Lrau_resp
    mv s8, s7
Lrau_pstart:
    bgeu s8, s5, Lrau_pend
    add t0, s4, s8
    lbu t1, 0(t0)
    li t2, 0x2f
    beq t1, t2, Lrau_pend
    li t2, 0x3f
    beq t1, t2, Lrau_pend
    addi s8, s8, 1
    j Lrau_pstart
Lrau_pend:
    mv s9, s8
Lrau_pq:
    bgeu s9, s5, Lrau_ptrim
    add t0, s4, s9
    lbu t1, 0(t0)
    li t2, 0x3f
    beq t1, t2, Lrau_ptrim
    addi s9, s9, 1
    j Lrau_pq
Lrau_ptrim:
    bleu s9, s8, Lrau_pmatch
    addi t0, s9, -1
    add t1, s4, t0
    lbu t1, 0(t1)
    li t2, 0x2f
    bne t1, t2, Lrau_pmatch
    mv s9, t0
    j Lrau_ptrim
Lrau_pmatch:
    sub s7, s9, s8
    beqz s7, Lrau_rewrite
    add a0, s4, s8
    mv a1, s7
    li a2, RS_AZ_OPENAI_P
    call pm_seq
    bnez a0, Lrau_rewrite
    add a0, s4, s8
    mv a1, s7
    li a2, RS_AZ_OAI_V1R
    call pm_seq
    beqz a0, Lrau_resp
Lrau_rewrite:
    sd s8, OFF_BUF_LEN(s1)
    add t0, s4, s8
    sb zero, 0(t0)
    li a1, RS_AZ_OAI_V1
    call pm_bcs19
Lrau_resp:
    mv a0, s1
    call pm_buf_strip_slash
    ld a0, OFF_BUF_DATA(s1)
    li a1, 0x3f
    call strchr
    mv s4, a0
    bnez s4, Lrau_resp_q
    ld a0, OFF_BUF_DATA(s1)
    ld a1, OFF_BUF_LEN(s1)
    li a2, RS_P_RESP
    call pm_sends
    bnez a0, Lrau_ver
    li a1, RS_P_RESP
    call pm_bcs19
    j Lrau_ver
Lrau_resp_q:
    ld s5, OFF_BUF_DATA(s1)
    sub s6, s4, s5
    mv a0, s5
    mv a1, s6
    li a2, RS_P_RESP
    call pm_sends
    bnez a0, Lrau_ver
    mv a0, sp
    li a1, 64
    call pm_buf_init
    mv a0, sp
    mv a1, s4
    call pm_buf_append_cstr
    sd s6, OFF_BUF_LEN(s1)
    add t0, s5, s6
    sb zero, 0(t0)
    mv a0, s1
    call pm_buf_strip_slash
    li a1, RS_P_RESP
    call pm_bcs19
    mv a0, s1
    ld a1, 0(sp)
    ld a2, 8(sp)
    call pm_buf_append
    mv a0, sp
    call pm_buf_free
Lrau_ver:
    ld a0, OFF_BUF_DATA(s1)
    li a1, RS_AZ_APIVER_Q
    call pm_sstrstr
    bnez a0, Lrau_ok
    mv a0, s3
    li a1, RS_AZ_ENV_VER
    mv a2, s10
    li a3, RESP_AZ_URL_CAP
    call l_az_get_env
    bnez a0, Lrau_vhave
    li a0, RS_V1
    call pm_sp
    mv s4, a0
    j Lrau_vapp
Lrau_vhave:
    li t0, (RESP_AZ_URL_CAP - 1)
    bgeu a0, t0, Lrau_long
    mv s4, s10
Lrau_vapp:
    ld a0, OFF_BUF_DATA(s1)
    li a1, 0x3f
    call strchr
    li a1, RS_AZ_A_VER
    bnez a0, Lrau_vapp_go
    li a1, RS_AZ_Q_VER
Lrau_vapp_go:
    mv a0, s1
    mv a2, s4
    call pm_bcs_cstr
Lrau_ok:
    li s4, 0
    j Lrau_ret
Lrau_badres:
    li s4, 2
    j Lrau_ret
Lrau_long:
    li s4, 3
    j Lrau_ret
Lrau_miss:
    li s4, 1
Lrau_ret:
    mv a0, s10
    call free
    mv a0, s4
    tail pm_ep_28

.p2align 2
l_trim_ws_right:
    bleu a1, a0, Ltwr_d
    addi t0, a1, -1
    lbu t1, 0(t0)
    li t2, 0x20
    beq t1, t2, Ltwr_step
    li t2, 0x09
    bne t1, t2, Ltwr_d
Ltwr_step:
    mv a1, t0
    j l_trim_ws_right
Ltwr_d:
    mv a0, a1
    ret

.p2align 2
l_resolve_azure_deploy:
    mv t0, ra
    call pm_pro_28m
    li a0, RESP_AZ_MAP_CAP
    call malloc
    mv s8, a0
    beqz s8, Lrad_def_nf
    mv a0, s2
    call l_az_prov_id
    li a1, RS_AZ_ENV_MAP
    mv a2, s8
    li a3, RESP_AZ_MAP_CAP
    call l_az_get_env
    beqz a0, Lrad_def
    li t0, (RESP_AZ_MAP_CAP - 1)
    bgeu a0, t0, Lrad_err
    mv s5, s8
Lrad_loop:
    lbu t0, 0(s5)
    beqz t0, Lrad_def
    li t1, 0x20
    beq t0, t1, Lrad_sk
    li t1, 0x09
    beq t0, t1, Lrad_sk
    li t1, 0x2c
    bne t0, t1, Lrad_ent
Lrad_sk:
    addi s5, s5, 1
    j Lrad_loop
Lrad_ent:
    mv s6, s5
    li s7, 0
Lrad_scan:
    lbu t0, 0(s6)
    beqz t0, Lrad_eend
    li t1, 0x2c
    beq t0, t1, Lrad_eend
    li t1, 0x3d
    bne t0, t1, Lrad_snx
    bnez s7, Lrad_snx
    mv s7, s6
Lrad_snx:
    addi s6, s6, 1
    j Lrad_scan
Lrad_eend:
    beqz s7, Lrad_nxent
    mv a0, s5
    mv a1, s7
    call l_trim_ws_right
    bleu a0, s5, Lrad_nxent
    sub a1, a0, s5
    mv a0, s5
    mv a2, s1
    call pm_str_eq_c
    beqz a0, Lrad_nxent
    addi s9, s7, 1
Lrad_vl:
    bgeu s9, s6, Lrad_nxent
    lbu t0, 0(s9)
    li t1, 0x20
    beq t0, t1, Lrad_vl_inc
    li t1, 0x09
    bne t0, t1, Lrad_vr0
Lrad_vl_inc:
    addi s9, s9, 1
    j Lrad_vl
Lrad_vr0:
    mv a0, s9
    mv a1, s6
    call l_trim_ws_right
    bleu a0, s9, Lrad_nxent
    sub s7, a0, s9
    bgeu s7, s4, Lrad_err
    mv a0, s3
    mv a1, s9
    mv a2, s7
    call memcpy
    add t0, s3, s7
    sb zero, 0(t0)
    mv s1, s3
    j Lrad_def
Lrad_nxent:
    lbu t0, 0(s6)
    beqz t0, Lrad_def
    addi s5, s6, 1
    j Lrad_loop
Lrad_err:
    li s1, 0
Lrad_def:
    mv a0, s8
    call free
Lrad_def_nf:
    mv a0, s1
    tail pm_ep_28

.p2align 2
l_resolve_key_large:
    mv t0, ra
    call pm_pro_26m
    mv s8, a4
    sb zero, 0(s2)
    beqz s1, Lrkl_def_env
    ld s6, OFF_PCFG_KEYENV(s1)
    beqz s6, Lrkl_cat
    lbu t0, 0(s6)
    beqz t0, Lrkl_cat
    mv a0, s6
    call getenv
    beqz a0, Lrkl_cat
    call strlen
    bgeu a0, s3, Lrkl_toolong
Lrkl_cat:
    mv a0, s1
    mv a1, s2
    mv a2, s3
    mv a3, s8
    call pm_catalog_resolve_key_sig
    sext.w a0, a0
    bltz a0, Lrkl_toolong
    beqz a0, Lrkl_fb
    addi t0, s3, -1
    bgeu a0, t0, Lrkl_toolong
    tail pm_ep_26_1
Lrkl_fb:
    ld t0, OFF_PCFG_KEYENV(s1)
    beqz t0, Lrkl_def_env
    lbu t1, 0(t0)
    bnez t1, Lrkl_env_direct
Lrkl_def_env:
    li t1, RESP_MODE_CODEX
    beq s4, t1, Lrkl_none
    li t1, RESP_MODE_AZURE
    beq s4, t1, Lrkl_def_az
    li t1, RESP_MODE_RADIUS
    beq s4, t1, Lrkl_def_rad
    beqz s1, Lrkl_def_oai
    ld a0, OFF_PCFG_PNAME(s1)
    beqz a0, Lrkl_def_oai
    lbu t1, 0(a0)
    beqz t1, Lrkl_def_oai
    li a1, RS_OAI_PROV
    call pm_scmp
    bnez a0, Lrkl_none
Lrkl_def_oai:
    li a0, RS_OAI_ENV_KEY
    j Lrkl_def_sp
Lrkl_def_az:
    li a0, RS_AZ_ENV_KEY
    j Lrkl_def_sp
Lrkl_def_rad:
    li a0, RS_RAD_ENV_KEY
Lrkl_def_sp:
    call pm_sp
    mv t0, a0
Lrkl_env_direct:
    mv a0, t0
    call getenv
    beqz a0, Lrkl_none
    mv s7, a0
    lbu t0, 0(s7)
    beqz t0, Lrkl_none
    call strlen
    bgeu a0, s3, Lrkl_toolong
    addi a2, a0, 1
    mv a0, s2
    mv a1, s7
    call memcpy
    tail pm_ep_26_1
Lrkl_none:
    tail pm_ep_26_0
Lrkl_toolong:
    tail pm_ep_26_m1

.p2align 2
l_run_responses:
    mv t0, ra
    call pm_pro_28
    addi sp, sp, -1024
    mv s1, a0
    sd a1, 0(sp)
    sd a2, 8(sp)
    sd a3, 16(sp)
    sd a4, 24(sp)
    sd a5, 32(sp)
    sd a6, 40(sp)
    mv s4, a3
    mv s5, a6
    sext.w s6, a7
    call pm_str_ensure
    bltz s6, Lrr_detect
    j Lrr_init
Lrr_detect:
    mv a0, s5
    call l_is_codex_req
    li s6, RESP_MODE_CODEX
    bnez a0, Lrr_init
    li s6, RESP_MODE_OAI
    beqz s5, Lrr_init
    lw t0, OFF_PCFG_KIND(s5)
    li t1, PM_PROV_AZURE_RESPONSES_V
    bne t0, t1, Lrr_init
    li s6, RESP_MODE_AZURE
Lrr_init:
    sd zero, 56(sp)
    sd zero, 64(sp)
    sd zero, 72(sp)
    sd zero, 80(sp)
    addi a0, sp, 96
    li a1, 5
    li a2, 128
    call pm_buf_init_n
    mv a0, s1
    mv a1, s4
    call pm_cl_abort_if
    bnez a0, Lrr_cleanup
Lrr_noab0:
    li a0, RS_IMAGE_ENV
    call pm_senv
    beqz a0, Lrr_url
    lbu t0, 0(a0)
    beqz t0, Lrr_url
    addi a1, sp, 192
    addi a2, sp, 84
    call pm_load_image_b64
    beqz a0, Lrr_img_ok
    li a1, RS_ERR_IMAGE
    j Lrr_err_id
Lrr_img_ok:
    addi t0, sp, 192
    sd t0, 64(sp)
Lrr_url:
    li t0, RESP_MODE_CODEX
    bne s6, t0, Lrr_url_az
    addi a0, sp, 96
    mv a1, s5
    call l_resolve_codex_url
    li t0, 1
    sw t0, 80(sp)
    j Lrr_key
Lrr_url_az:
    li t0, RESP_MODE_AZURE
    bne s6, t0, Lrr_url_simp
    addi a0, sp, 96
    mv a1, s5
    call l_resolve_azure_url
    beqz a0, Lrr_url_az_ok
    li a1, RS_ERR_AZ_URL
    li t0, 2
    bne a0, t0, Lrr_az_e3
    li a1, RS_ERR_AZ_RES
Lrr_az_e3:
    li t0, 3
    bne a0, t0, Lrr_err_id
    li a1, RS_ERR_VAL_LONG
    j Lrr_err_id
Lrr_url_az_ok:
    li t0, 1
    sw t0, 80(sp)
    j Lrr_key
Lrr_url_simp:
    addi a0, sp, 96
    mv a1, s5
    addi a2, sp, 80
    li t0, RESP_MODE_RADIUS
    beq s6, t0, Lrr_url_rad
    li a3, RS_OAI_ENV_URL
    li a4, RS_OAI_DEF_URL
    li a5, RS_OAI_HOST
    li a6, RS_P_RESP
    j Lrr_url_sgo
Lrr_url_rad:
    li a3, 0
    li a4, RS_RAD_DEF_URL
    li a5, RS_RAD_DEF_URL
    li a6, RS_P_MSGS
Lrr_url_sgo:
    call l_resolve_simple_url
Lrr_key:
    li a0, RESP_KEY_CAP
    call malloc
    mv s7, a0
    sd s7, 56(sp)
    beqz s7, Lrr_key_err
    mv a0, s5
    mv a1, s7
    li a2, RESP_KEY_CAP
    mv a3, s6
    mv a4, s4
    call l_resolve_key_large
    sext.w a0, a0
    bltz a0, Lrr_key_long
    bnez a0, Lrr_have_key
    li s7, 0
    lw t0, 80(sp)
    beqz t0, Lrr_model
Lrr_key_err:
    li a1, RS_ERR_KEY
    j Lrr_err_id
Lrr_key_long:
    li a1, RS_ERR_KEY_LONG
    j Lrr_err_id
Lrr_have_key:
    mv a0, s7
    call pm_has_crlf
    beqz a0, Lrr_key_ctl_ok
    li a1, RS_ERR_KEY_CTRL
    j Lrr_err_id
Lrr_key_ctl_ok:
    li t0, RESP_MODE_CODEX
    bne s6, t0, Lrr_model
    mv a0, s7
    call strlen
    mv a1, a0
    mv a0, s7
    addi a2, sp, 384
    li a3, 128
    call pm_extract_chatgpt_acct
    bnez a0, Lrr_model
    li a1, RS_ERR_ACCT
    j Lrr_err_id
Lrr_model:
    li a0, RS_MOD_DEFS
    call pm_sp
    slli t0, s6, 1
    add t0, a0, t0
    lhu a1, 0(t0)
    mv a0, s5
    call pm_cl_resolve_model
    mv s8, a0
    mv s9, a1
    li t0, RESP_MODE_AZURE
    bne s6, t0, Lrr_cgpt_chk
    mv a0, s8
    mv a1, s5
    addi a2, sp, 384
    li a3, 128
    call l_resolve_azure_deploy
    bnez a0, Lrr_az_dep_ok
    li a1, RS_ERR_VAL_LONG
    j Lrr_err_id
Lrr_az_dep_ok:
    mv s8, a0
Lrr_cgpt_chk:
    li s10, 0
    li t0, RESP_MODE_OAI
    bne s6, t0, Lrr_build
    beqz s7, Lrr_build
    beqz s5, Lrr_build
    ld a0, OFF_PCFG_PNAME(s5)
    beqz a0, Lrr_build
    li a1, RS_OAI_PROV
    call pm_scmp
    bnez a0, Lrr_build
    mv a0, s7
    li a1, RS_SK_PFX
    call pm_sstarts
    bnez a0, Lrr_build
    lw t0, 80(sp)
    bnez t0, Lrr_is_cgpt
    mv a0, s7
    call l_looks_like_jwt
    beqz a0, Lrr_build
Lrr_is_cgpt:
    li s10, 1
Lrr_build:
    addi sp, sp, -16
    ld t0, (16 + 64)(sp)
    lwu t1, (16 + 84)(sp)
    sd t0, 0(sp)
    sd t1, 8(sp)
    addi a0, sp, (16 + 120)
    mv a1, s6
    mv a2, s5
    ld a3, (16 + 0)(sp)
    ld a4, (16 + 8)(sp)
    mv a5, s8
    mv a6, s9
    mv a7, s10
    li t0, RESP_MODE_RADIUS
    beq s6, t0, Lrr_build_pm
    call l_build_resp_body
    j Lrr_build_done
Lrr_build_pm:
    call l_build_pm_body
Lrr_build_done:
    addi sp, sp, 16
    mv a0, s6
    mv a1, s4
    ld a2, 24(sp)
    ld a3, 32(sp)
    call pm_cl_state_new
    mv s10, a0
    sd s10, 72(sp)
    addi s8, sp, 256
    li a0, RS_HDR_CT
    call pm_sp
    sd a0, 0(s8)
    addi s8, s8, 8
    li a0, RS_HDR_ACCEPT
    call pm_sp
    sd a0, 0(s8)
    addi s8, s8, 8
    li t0, RESP_MODE_CODEX
    bne s6, t0, Lrr_hdr_auth
    li a0, RS_HDR_OAI_BETA
    call pm_sp
    sd a0, 0(s8)
    addi s8, s8, 8
    li a0, RS_HDR_ORIG
    call pm_sp
    sd a0, 0(s8)
    addi s8, s8, 8
    addi a0, sp, 168
    li a1, RS_HDR_CGPT_ACCT
    addi a2, sp, 384
    mv a3, s8
    call pm_cl_hdr_kv
    mv s8, a0
Lrr_hdr_auth:
    beqz s7, Lrr_hdr_end
    li a1, RS_HDR_AUTH
    li t0, RESP_MODE_AZURE
    bne s6, t0, Lrr_hdr_cf
    li a1, RS_HDR_AZKEY
    j Lrr_hdr_auth_set
Lrr_hdr_cf:
    beqz s5, Lrr_hdr_auth_set
    lbu t0, OFF_PCFG_AFLAGS(s5)
    andi t0, t0, PM_AFLAG_CF_AIG_V
    beqz t0, Lrr_hdr_auth_set
    li a1, RS_HDR_CFAIG
Lrr_hdr_auth_set:
    addi a0, sp, 144
    mv a2, s7
    mv a3, s8
    call pm_cl_hdr_kv
    mv s8, a0
Lrr_hdr_end:
    sd zero, 0(s8)
    ld a0, (96 + OFF_BUF_DATA)(sp)
    addi a1, sp, 256
    addi a2, sp, 120
    mv a3, s4
    lla a4, l_resp_on_bytes
    mv a5, s10
    addi a6, sp, 240
    addi a7, sp, 512
    call pm_cl_http_post
    sext.w s9, a0
    ld a0, 144(sp)
    ld a1, 152(sp)
    beqz a0, Lrr_z_acct
    call pm_zero
Lrr_z_acct:
    addi a0, sp, 384
    li a1, 128
    call pm_zero
    mv a0, s10
    lla a1, l_resp_handle_sse
    call pm_cl_sse_end
    mv a0, s1
    mv a1, s4
    call pm_cl_abort_if
    bnez a0, Lrr_cleanup
    j Lrr_chk_err
Lrr_err_id:
    mv a0, s1
    call pm_cl_make_err_id
    j Lrr_cleanup
Lrr_chk_err:
    ld s7, 240(sp)
    beqz s7, Lrr_chk_rc
    addi t0, s7, -200
    li t1, 100
    bltu t0, t1, Lrr_chk_rc
    mv a0, s10
    call l_resp_parse_http_err
    j Lrr_do_err
Lrr_chk_rc:
    bnez s9, Lrr_do_err
    beqz s7, Lrr_do_err
    lw t0, OFF_RS_HASERR(s10)
    bnez t0, Lrr_do_err
    lwu t0, OFF_RS_SSECNT(s10)
    bnez t0, Lrr_chk_term
    mv a0, s10
    call l_resp_parse_non_sse
    lw t0, OFF_RS_HASERR(s10)
    bnez t0, Lrr_do_err
Lrr_chk_term:
    lw t0, OFF_RS_SAW_TERM(s10)
    bnez t0, Lrr_chk_tcs
    mv a0, s10
    li a1, RS_ERR_NOTERM
    call pm_cl_set_err_id
    j Lrr_do_err
Lrr_chk_tcs:
    lwu s2, OFF_RS_TCCNT(s10)
    beqz s2, Lrr_fin
    lw t0, OFF_RS_STOP(s10)
    li t1, 2
    beq t0, t1, Lrr_fin
    ld s4, OFF_RS_SLOTS(s10)
    beqz s4, Lrr_fin
    li s3, 0
Lrr_tc_vloop:
    bgeu s3, s2, Lrr_fin
    li t0, SZ_RTC
    mul t1, s3, t0
    add t1, s4, t1
    lw t2, OFF_RTC_ACT(t1)
    beqz t2, Lrr_tc_vnx
    lw t2, OFF_RTC_DONE(t1)
    bnez t2, Lrr_tc_vnx
    mv a0, s10
    li a1, RS_ERR_UNFIN_TC
    call pm_cl_set_err_id
    j Lrr_do_err
Lrr_tc_vnx:
    addi s3, s3, 1
    j Lrr_tc_vloop
Lrr_do_err:
    mv a0, s1
    mv a1, s10
    mv a2, s9
    mv a3, s7
    addi a4, sp, 512
    call pm_cl_emit_http_err
    j Lrr_cleanup
Lrr_fin:
    mv a0, s1
    mv a1, s10
    li a2, 1
    call pm_cl_build_msg
Lrr_cleanup:
    ld a0, 56(sp)
    li a1, RESP_KEY_CAP
    call pm_zero_free
    ld a0, 72(sp)
    call pm_cl_state_free
    ld a0, 144(sp)
    ld a1, 152(sp)
    beqz a0, Lrr_cl_b1
    call pm_zero
Lrr_cl_b1:
    addi a0, sp, 96
    li a1, 5
    call pm_buf_free_n
    mv a0, s1
    tail pm_ep_28

.globl pm_responses_stream
.p2align 2
pm_responses_stream:
    li a7, -1
    j l_run_responses

.globl pm_pi_messages_stream
.p2align 2
pm_pi_messages_stream:
    li a7, RESP_MODE_RADIUS
    j l_run_responses

.section .note.GNU-stack,"",@progbits

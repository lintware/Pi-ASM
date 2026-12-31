.include "pm_asm_abi_linux_riscv64.inc"
.include "pm_common_defs.inc"

.equ B_KEY_CAP, 8192

.text

.p2align 2
l_b_hex32:
    mv a2, a1
    li a1, 32
    tail pm_hex_encode

.p2align 2
l_b_sha256_hex:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -48
    mv a0, s1
    mv a1, s2
    mv a2, sp
    call pm_sha256
    mv a0, sp
    mv a1, s3
    call l_b_hex32
    tail pm_ep_22

.p2align 2
l_b_hmac:
    tail pm_hmac_sha256

.p2align 2
l_b_hmac32:
    mv a4, a3
    mv a3, a2
    mv a2, a1
    li a1, 32
    tail pm_hmac_sha256

.p2align 2
l_b_is_blank:
    beqz a0, Lbib_yes
    beqz a1, Lbib_yes
    li t0, 0
Lbib_l:
    bgeu t0, a1, Lbib_yes
    add t1, a0, t0
    lbu t1, 0(t1)
    li t2, 0x20
    beq t1, t2, Lbib_nx
    addi t2, t1, -0x09
    li t3, 5
    bgeu t2, t3, Lbib_no
Lbib_nx:
    addi t0, t0, 1
    j Lbib_l
Lbib_yes:
    li a0, 1
    ret
Lbib_no:
    li a0, 0
    ret

.p2align 2
l_b_trim_ws:
Lbt_l:
    bgeu a0, a1, Lbt_r
    lbu t0, 0(a0)
    li t1, 0x20
    beq t0, t1, Lbt_li
    li t1, 0x09
    bne t0, t1, Lbt_r
Lbt_li:
    addi a0, a0, 1
    j Lbt_l
Lbt_r:
    bleu a1, a0, Lbt_d
    addi t1, a1, -1
    lbu t0, 0(t1)
    li t2, 0x20
    beq t0, t2, Lbt_rd
    li t2, 0x09
    beq t0, t2, Lbt_rd
    li t2, 0x0d
    bne t0, t2, Lbt_d
Lbt_rd:
    mv a1, t1
    j Lbt_r
Lbt_d:
    ret

.p2align 2
l_b_read_ini:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -48
    sd a4, 0(sp)
    sb zero, 0(s4)
    mv a0, s1
    addi a1, sp, 32
    li a2, 0
    li a3, 65535
    call pm_auth_read_file_raw
    mv s6, a0
    beqz s6, Lbri_fail
    ld s7, 32(sp)
    li t0, 1
    blt s7, t0, Lbri_free0
    mv s8, s6
    add s9, s6, s7
    li s10, 0
Lbri_line:
    bgeu s8, s9, Lbri_free0
    mv t0, s8
Lbri_eol:
    bgeu t0, s9, Lbri_have_eol
    lbu t1, 0(t0)
    li t2, 0x0a
    beq t1, t2, Lbri_have_eol
    addi t0, t0, 1
    j Lbri_eol
Lbri_have_eol:
    sd t0, 8(sp)
    mv a0, s8
    mv a1, t0
    call l_b_trim_ws
    bgeu a0, a1, Lbri_nextline
    mv t1, a0
    mv t2, a1
    lbu t3, 0(t1)
    li t4, 0x23
    beq t3, t4, Lbri_nextline
    li t4, 0x3b
    beq t3, t4, Lbri_nextline
    li t4, 0x5b
    bne t3, t4, Lbri_kv
    addi t4, t2, -1
    lbu t3, 0(t4)
    li t5, 0x5d
    bne t3, t5, Lbri_nextline
    addi a0, t1, 1
    mv a1, t4
    call l_b_trim_ws
    sub a1, a1, a0
    mv a2, s2
    call pm_str_eq_c
    sext.w s10, a0
    j Lbri_nextline
Lbri_kv:
    beqz s10, Lbri_nextline
    mv t4, t1
Lbri_eq:
    bgeu t4, t2, Lbri_nextline
    lbu t3, 0(t4)
    li t5, 0x3d
    beq t3, t5, Lbri_eqf
    addi t4, t4, 1
    j Lbri_eq
Lbri_eqf:
    sd t4, 16(sp)
    sd t2, 24(sp)
    mv a0, t1
    mv a1, t4
    call l_b_trim_ws
    sub a1, a1, a0
    mv a2, s3
    call pm_str_eq_c
    beqz a0, Lbri_nextline
    ld a0, 16(sp)
    ld a1, 24(sp)
    addi a0, a0, 1
    call l_b_trim_ws
    sub a2, a1, a0
    ld t0, 0(sp)
    bgeu a2, t0, Lbri_vlong
    sd a2, 16(sp)
    mv a1, a0
    mv a0, s4
    call memcpy
    ld a2, 16(sp)
    add t0, s4, a2
    sb zero, 0(t0)
    mv a0, s4
    call pm_has_crlf
    li s7, 1
    beqz a0, Lbri_ret_zf
    sb zero, 0(s4)
    li s7, -2
    j Lbri_ret_zf
Lbri_vlong:
    li s7, -1
    j Lbri_ret_zf
Lbri_nextline:
    ld t0, 8(sp)
    addi s8, t0, 1
    j Lbri_line
Lbri_free0:
    li s7, 0
Lbri_ret_zf:
    mv a0, s6
    ld a1, 32(sp)
    call pm_zero_free
    sext.w a0, s7
    tail pm_ep_28
Lbri_fail:
    tail pm_ep_28_0

.p2align 2
l_b_read_ini_id:
    mv t0, ra
    call pm_pro_24m
    mv s5, a4
    mv a0, s3
    call pm_sp
    mv a2, a0
    mv a0, s1
    mv a1, s2
    mv a3, s4
    mv a4, s5
    call l_b_read_ini
    tail pm_ep_24

.p2align 2
l_b_aws_path:
    mv t0, ra
    call pm_pro_24m
    mv a0, s1
    call pm_senv
    beqz a0, Lbap_home
    lbu t0, 0(a0)
    beqz t0, Lbap_home
    mv s5, a0
    call strlen
    bgeu a0, s4, Lbap_long
    mv a1, s5
    addi a2, a0, 1
    mv a0, s3
    call memcpy
    tail pm_ep_24_1
Lbap_home:
    li a0, CS_HOME
    call pm_senv
    beqz a0, Lbap_0
    mv s5, a0
    call strlen
    addi t0, s4, -32
    bgeu a0, t0, Lbap_long
    mv a0, s3
    mv a1, s5
    addi a2, s4, -32
    call pm_strcpy_n
    mv a1, s2
    call pm_sp1
    mv a0, s3
    li a2, 30
    call strncat
    tail pm_ep_24_1
Lbap_long:
    tail pm_ep_24_m1
Lbap_0:
    tail pm_ep_24_0

.p2align 2
l_b_extract_arn_region:
    mv t0, ra
    call pm_pro_22m
    sb zero, 0(s2)
    beqz s1, Lbar_0
    li a1, CS_B_ARN_PFX
    call pm_sstarts
    beqz a0, Lbar_0
    mv a0, s1
    li a1, CS_B_BEDROCK_SEG
    call pm_sstrstr
    beqz a0, Lbar_0
    addi t0, a0, 9
    li t1, 0
Lbar_l:
    li t2, 120
    bgeu t1, t2, Lbar_0
    add t2, t0, t1
    lbu t2, 0(t2)
    beqz t2, Lbar_0
    li t3, 0x3a
    beq t2, t3, Lbar_hit
    add t3, s2, t1
    sb t2, 0(t3)
    addi t1, t1, 1
    j Lbar_l
Lbar_hit:
    beqz t1, Lbar_0
    add t3, s2, t1
    sb zero, 0(t3)
    tail pm_ep_22_1
Lbar_0:
    sb zero, 0(s2)
    tail pm_ep_22_0

.globl pm_bedrock_parse_std_host
.p2align 2
pm_bedrock_parse_std_host:
l_b_parse_std_host:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -272
    sb zero, 0(s2)
    beqz s1, Lbpsh_0
    mv a0, s1
    li a1, RS_SCHEME
    call pm_sstrstr
    beqz a0, Lbpsh_0
    addi t0, a0, 3
    mv t1, t0
Lbpsh_he:
    lbu t2, 0(t1)
    beqz t2, Lbpsh_hcopy
    li t3, 0x2f
    beq t2, t3, Lbpsh_hcopy
    li t3, 0x3a
    beq t2, t3, Lbpsh_hcopy
    li t3, 0x3f
    beq t2, t3, Lbpsh_hcopy
    addi t1, t1, 1
    j Lbpsh_he
Lbpsh_hcopy:
    sub s3, t1, t0
    beqz s3, Lbpsh_0
    li t2, 255
    bgeu s3, t2, Lbpsh_0
    mv a0, sp
    mv a1, t0
    mv a2, s3
    call pm_neon_to_lower
    add t0, sp, s3
    sb zero, 0(t0)
    mv a0, sp
    li a1, CS_B_HOST_FIPS
    call pm_sstarts
    li s4, 21
    bnez a0, Lbpsh_sfx
    mv a0, sp
    li a1, CS_B_HOST_CHK
    call pm_sstarts
    beqz a0, Lbpsh_0
    li s4, 16
Lbpsh_sfx:
    mv a0, sp
    mv a1, s3
    li a2, CS_B_HOST_CN
    call pm_sends
    li s5, 17
    bnez a0, Lbpsh_mid
    mv a0, sp
    mv a1, s3
    li a2, CS_B_HOST_SFX
    call pm_sends
    beqz a0, Lbpsh_0
    li s5, 14
Lbpsh_mid:
    add t0, s4, s5
    bleu s3, t0, Lbpsh_0
    sub s6, s3, t0
    li t1, 120
    bgeu s6, t1, Lbpsh_0
    mv a0, s2
    add a1, sp, s4
    mv a2, s6
    call memcpy
    add t0, s2, s6
    sb zero, 0(t0)
    mv a0, s2
    call pm_cl_is_valid_region
    beqz a0, Lbpsh_0
    tail pm_ep_26_1
Lbpsh_0:
    sb zero, 0(s2)
    tail pm_ep_26_0

.p2align 2
l_b_txt_or_empty:
    mv t0, ra
    call pm_pro_20m
    ld a0, OFF_MSG_TEXT(s1)
    ld a1, (OFF_MSG_TEXT + 8)(s1)
    call l_b_is_blank
    beqz a0, Lbte_ok
    li a0, CS_B_EMPTY_TXT
    call pm_sp
    mv a2, a0
    li a3, 7
    tail pm_ep_20
Lbte_ok:
    ld a2, OFF_MSG_TEXT(s1)
    ld a3, (OFF_MSG_TEXT + 8)(s1)
    tail pm_ep_20

.p2align 2
l_b_build_body:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -176
    slli s5, a4, 32
    srli s5, s5, 32
    li a1, 0x7b
    call pm_bch19
    mv a0, sp
    li a1, 128
    call pm_buf_init
    mv a0, sp
    mv a1, s2
    mv a2, s3
    mv a3, s4
    call pm_collect_sys
    ld a0, 0(sp)
    ld a1, 8(sp)
    call l_b_is_blank
    bnez a0, Lbbb_sys_fr
    li a1, CS_B_J_SYS0
    ld a2, 0(sp)
    ld a3, 8(sp)
    call pm_bkvn19
    li a1, CS_B_J_SYS1
    call pm_bcs19
Lbbb_sys_fr:
    mv a0, sp
    call pm_buf_free
    mv a0, s3
    mv a1, s4
    addi a2, sp, 64
    call pm_cl_find_img_user
    sd a0, 72(sp)
    li a1, CS_B_J_MSGS0
    call pm_bcs19
    sd zero, 32(sp)
    li s6, 0
Lbbb_mloop:
    bgeu s6, s4, Lbbb_mend
    li t0, SZ_PM_MSG
    mul t0, s6, t0
    add s7, s3, t0
    lw t1, OFF_MSG_ROLE(s7)
    li t2, 1
    beq t1, t2, Lbbb_user
    li t2, 2
    beq t1, t2, Lbbb_asst
    li t2, 3
    beq t1, t2, Lbbb_tr
    addi s6, s6, 1
    j Lbbb_mloop
Lbbb_user:
    addi a1, sp, 32
    call pm_comma19
    li a1, CS_B_J_U0
    call pm_bcs19
    mv a0, s7
    call l_b_txt_or_empty
    li a1, CS_B_J_TXT
    call pm_bkvn19_c
    ld t0, 64(sp)
    bne s7, t0, Lbbb_u_close
    mv a0, s1
    ld a1, 72(sp)
    li a2, CS_SCR_B_IMG
    call pm_cl_emit_img
    sext.w a0, a0
    beqz a0, Lbbb_u_close
    tail pm_ep_28
Lbbb_u_close:
    li a1, CS_G_J_ARR_END
    call pm_bcs19
    addi s6, s6, 1
    j Lbbb_mloop
Lbbb_asst:
    ld s8, OFF_MSG_TC_CNT(s7)
    ld a0, OFF_MSG_TEXT(s7)
    ld a1, (OFF_MSG_TEXT + 8)(s7)
    call l_b_is_blank
    sext.w s10, a0
    bnez s8, Lbbb_a_go
    bnez s10, Lbbb_a_skip
Lbbb_a_go:
    addi a1, sp, 32
    call pm_comma19
    li a1, CS_B_J_A0
    call pm_bcs19
    sd zero, 40(sp)
    bnez s10, Lbbb_a_tcs
    addi a1, sp, 40
    call pm_comma19
    li a1, CS_B_J_TXT
    ld a2, OFF_MSG_TEXT(s7)
    ld a3, (OFF_MSG_TEXT + 8)(s7)
    call pm_bkvn19_c
Lbbb_a_tcs:
    li s9, 0
Lbbb_a_tcl:
    bgeu s9, s8, Lbbb_a_end
    addi a1, sp, 40
    call pm_comma19
    ld t0, OFF_MSG_TCS(s7)
    slli t1, s9, 5
    add t0, t0, t1
    sd t0, 48(sp)
    ld a0, OFF_TC_ID(t0)
    addi a1, sp, 96
    call pm_cl_san_tcid
    addi t0, sp, 96
    ld t1, 48(sp)
    ld t1, OFF_TC_NAME(t1)
    sd t0, 80(sp)
    sd t1, 88(sp)
    li a1, CS_SCR_B_TU
    addi a2, sp, 80
    call pm_jemit19
    ld t0, 48(sp)
    mv a0, s1
    ld a1, OFF_TC_ARGS(t0)
    ld a2, (OFF_TC_ARGS + 8)(t0)
    call pm_append_raw_json
    li a1, CS_G_J_CC
    call pm_bcs19
    addi s9, s9, 1
    j Lbbb_a_tcl
Lbbb_a_end:
    li a1, CS_G_J_ARR_END
    call pm_bcs19
Lbbb_a_skip:
    addi s6, s6, 1
    j Lbbb_mloop
Lbbb_tr:
    addi a1, sp, 32
    call pm_comma19
    li a1, CS_B_J_U0
    call pm_bcs19
    sd zero, 40(sp)
Lbbb_trl:
    bgeu s6, s4, Lbbb_tre
    li t0, SZ_PM_MSG
    mul t0, s6, t0
    add s7, s3, t0
    lw t1, OFF_MSG_ROLE(s7)
    li t2, 3
    bne t1, t2, Lbbb_tre
    addi a1, sp, 40
    call pm_comma19
    ld a0, OFF_MSG_TCID(s7)
    addi a1, sp, 96
    call pm_cl_san_tcid
    li a1, CS_B_J_TR0
    addi a2, sp, 96
    call pm_bkv19
    mv a0, s7
    call l_b_txt_or_empty
    li a1, CS_B_J_TR_C
    call pm_bkvn19
    lbu t0, OFF_MSG_IS_ERR(s7)
    li a1, CS_B_J_TR_OK
    beqz t0, Lbbb_tr_st
    li a1, CS_B_J_TR_ER
Lbbb_tr_st:
    call pm_bcs19
    addi s6, s6, 1
    j Lbbb_trl
Lbbb_tre:
    li a1, CS_G_J_ARR_END
    call pm_bcs19
    j Lbbb_mloop
Lbbb_mend:
    li a1, 0x5d
    call pm_bch19
    li a1, CS_B_J_INF
    call pm_bcs19
    mv a0, s1
    mv a1, s5
    call pm_buf_append_u64
    li a1, 0x7d
    call pm_bch19
    mv a0, s1
    mv a1, s2
    li a2, TOOL_FMT_BEDROCK
    call pm_emit_tools_json
    li a1, 0x7d
    call pm_bch19
    tail pm_ep_28_0

.p2align 2
l_b_handle_event:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -64
    ld a0, 0(s2)
    ld a1, 8(s2)
    li a2, CS_B_V_EXCEP
    call pm_seq
    bnez a0, Lbhe_is_err
    ld a0, 0(s2)
    ld a1, 8(s2)
    li a2, CS_B_V_ERROR
    call pm_seq
    beqz a0, Lbhe_ev_parse
Lbhe_is_err:
    li t0, 1
    sw t0, OFF_CS_HASERR(s1)
    addi a0, s1, OFF_CS_ERR
    call pm_buf_clear
    ld s6, 32(s2)
    ld s7, 40(s2)
    bnez s7, Lbhe_err_pfx
    ld s6, 48(s2)
    ld s7, 56(s2)
Lbhe_err_pfx:
    beqz s7, Lbhe_err_body
    addi a0, s1, OFF_CS_ERR
    mv a1, s6
    mv a2, s7
    call pm_buf_append
Lbhe_err_body:
    sd zero, 0(sp)
    sd zero, 8(sp)
    beqz s4, Lbhe_err_hdr_msg
    mv a0, s1
    mv a1, s3
    mv a2, s4
    call pm_cl_parse_json
    beqz a0, Lbhe_err_hdr_msg
    mv s8, a0
    lw t0, OFF_JVAL_TYPE(s8)
    li t1, 5
    bne t0, t1, Lbhe_err_hdr_msg
    mv a0, s8
    li a1, CS_K_MESSAGE
    mv a2, sp
    call pm_jgs
    bnez a0, Lbhe_err_app_msg
    mv a0, s8
    li a1, CS_B_K_MSG_CAP
    mv a2, sp
    call pm_jgs
    bnez a0, Lbhe_err_app_msg
Lbhe_err_hdr_msg:
    ld t0, 64(s2)
    ld t1, 72(s2)
    sd t0, 0(sp)
    sd t1, 8(sp)
Lbhe_err_app_msg:
    ld s8, 0(sp)
    ld s9, 8(sp)
    beqz s9, Lbhe_err_fb
    ld t0, (OFF_CS_ERR + OFF_BUF_LEN)(s1)
    beqz t0, Lbhe_err_nocol
    addi a0, s1, OFF_CS_ERR
    li a1, CS_COLSP
    call pm_bcs
Lbhe_err_nocol:
    addi a0, s1, OFF_CS_ERR
    mv a1, s8
    mv a2, s9
    call pm_buf_append
    j Lbhe_done
Lbhe_err_fb:
    ld t0, (OFF_CS_ERR + OFF_BUF_LEN)(s1)
    bnez t0, Lbhe_done
    addi a0, s1, OFF_CS_ERR
    li a1, CS_B_V_ERROR
    call pm_bcs
    j Lbhe_done
Lbhe_ev_parse:
    beqz s4, Lbhe_done
    mv a0, s1
    mv a1, s3
    mv a2, s4
    call pm_cl_parse_json
    mv s5, a0
    bnez s5, Lbhe_ev_obj
    mv a0, s1
    li a1, CS_ERR_BADJSON
    call pm_cl_set_err_id
    j Lbhe_done
Lbhe_ev_obj:
    lw t0, OFF_JVAL_TYPE(s5)
    li t1, 5
    bne t0, t1, Lbhe_done
    ld a0, 16(s2)
    ld a1, 24(s2)
    li a2, CS_B_EV_TBL
    call pm_str_table_match
    sext.w a0, a0
    beqz a0, Lbhe_cbs
    li t0, 1
    beq a0, t0, Lbhe_cbd
    li t0, 2
    beq a0, t0, Lbhe_mstop
    li t0, 3
    beq a0, t0, Lbhe_meta
    j Lbhe_done
Lbhe_cbs:
    mv a0, s5
    li a1, CS_B_K_START
    call pm_jog
    beqz a0, Lbhe_done
    li a1, CS_B_K_TUSE
    call pm_jog
    mv s6, a0
    beqz s6, Lbhe_done
    lwu a1, OFF_CS_TCCNT(s1)
    mv a0, s1
    call pm_cl_slot_get
    mv s8, a0
    beqz s8, Lbhe_done
    mv a0, s5
    li a1, CS_B_K_CBIDX
    call pm_jgn_i64
    sd a0, OFF_CTC_BIDX(s8)
    mv a0, s6
    li a1, CS_B_K_TUID
    addi a2, s8, OFF_CTC_ID
    li a3, 0
    call pm_jgs_to_buf
    mv a0, s6
    li a1, CS_K_NAME
    addi a2, s8, OFF_CTC_NAME
    li a3, 0
    call pm_jgs_to_buf
    j Lbhe_done
Lbhe_cbd:
    mv a0, s5
    li a1, CS_K_DELTA
    call pm_jog
    mv s6, a0
    beqz s6, Lbhe_done
    mv a0, s6
    li a1, CS_K_TEXT
    addi a2, sp, 32
    call pm_jgs
    beqz a0, Lbhe_cbd_tu
    mv a0, s1
    ld a1, 32(sp)
    ld a2, 40(sp)
    call pm_cl_emit_text
    j Lbhe_done
Lbhe_cbd_tu:
    mv a0, s6
    li a1, CS_B_K_TUSE
    call pm_jog
    mv s7, a0
    beqz s7, Lbhe_done
    mv a0, s5
    li a1, CS_B_K_CBIDX
    call pm_jgn_i64
    mv a1, a0
    mv a0, s1
    call pm_cl_slot_find_bidx
    beqz a0, Lbhe_done
    addi a2, a0, OFF_CTC_ARGS
    mv a0, s7
    li a1, CS_B_K_INPUT
    li a3, 0
    call pm_jgs_to_buf
    j Lbhe_done
Lbhe_mstop:
    mv a0, s5
    li a1, CS_B_K_SRSN
    addi a2, sp, 32
    call pm_jgs
    beqz a0, Lbhe_done
    li t0, 1
    sw t0, OFF_CS_GOTFIN(s1)
    ld s6, 32(sp)
    ld s7, 40(sp)
    mv a0, s6
    mv a1, s7
    li a2, CS_B_SR_TBL
    call pm_str_table_match
    sext.w a0, a0
    bltz a0, Lbhe_sr_err
    li t0, 0
    li t1, 2
    bltu a0, t1, Lbhe_sr_st
    li t0, 1
    beq a0, t1, Lbhe_sr_st
    li t0, 2
Lbhe_sr_st:
    sw t0, OFF_CS_STOP(s1)
    j Lbhe_done
Lbhe_sr_err:
    li t0, 3
    sw t0, OFF_CS_STOP(s1)
    mv a0, s1
    li a1, CS_G_ERR_STOP
    call pm_cl_set_err_id
    addi a0, s1, OFF_CS_ERR
    mv a1, s6
    mv a2, s7
    call pm_buf_append
    j Lbhe_done
Lbhe_meta:
    mv a0, s5
    li a1, CS_K_USAGE
    call pm_jog
    beqz a0, Lbhe_done
    li a1, CS_B_USG_KEYS
    addi a2, s1, OFF_CS_USAGE
    call pm_jgn_u64_tbl
Lbhe_done:
    tail pm_ep_28

.p2align 2
l_b_on_bytes:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -112
    ld t0, OFF_CS_SIG(s3)
    beqz t0, Lbob_noab
    lbu t1, 0(t0)
    fence r, rw
    bnez t1, Lbob_ab
Lbob_noab:
    beqz s2, Lbob_ok
    ld t0, (OFF_CS_RAW + OFF_BUF_LEN)(s3)
    li t1, 0x400000
    bgeu t0, t1, Lbob_app_p
    addi a0, s3, OFF_CS_RAW
    mv a1, s1
    mv a2, s2
    call pm_buf_append
Lbob_app_p:
    addi a0, s3, OFF_CS_SSE
    mv a1, s1
    mv a2, s2
    call pm_buf_append
Lbob_frame_loop:
    ld s4, OFF_CS_SSE(s3)
    ld s5, (OFF_CS_SSE + 8)(s3)
    li t0, 12
    bltu s5, t0, Lbob_ok
    lbu t0, 0(s4)
    lbu t1, 1(s4)
    lbu t2, 2(s4)
    lbu t3, 3(s4)
    slli t0, t0, 24
    slli t1, t1, 16
    slli t2, t2, 8
    or s6, t0, t1
    or s6, s6, t2
    or s6, s6, t3
    lbu t0, 4(s4)
    lbu t1, 5(s4)
    lbu t2, 6(s4)
    lbu t3, 7(s4)
    slli t0, t0, 24
    slli t1, t1, 16
    slli t2, t2, 8
    or s7, t0, t1
    or s7, s7, t2
    or s7, s7, t3
    lbu t0, 8(s4)
    lbu t1, 9(s4)
    lbu t2, 10(s4)
    lbu t3, 11(s4)
    slli t0, t0, 24
    slli t1, t1, 16
    slli t2, t2, 8
    or s8, t0, t1
    or s8, s8, t2
    or s8, s8, t3
    li t0, 16
    bltu s6, t0, Lbob_bad_pre
    li t0, 0x1000000
    bltu t0, s6, Lbob_bad_pre
    addi t0, s6, -16
    bltu t0, s7, Lbob_bad_pre
    li a0, 0
    mv a1, s4
    li a2, 8
    call crc32
    slli a0, a0, 32
    srli a0, a0, 32
    bne a0, s8, Lbob_bad_pre
    bltu s5, s6, Lbob_ok
    addi s9, s6, -4
    add t4, s4, s9
    lbu t0, 0(t4)
    lbu t1, 1(t4)
    lbu t2, 2(t4)
    lbu t3, 3(t4)
    slli t0, t0, 24
    slli t1, t1, 16
    slli t2, t2, 8
    or s10, t0, t1
    or s10, s10, t2
    or s10, s10, t3
    li a0, 0
    mv a1, s4
    mv a2, s9
    call crc32
    slli a0, a0, 32
    srli a0, a0, 32
    bne a0, s10, Lbob_crc_err
    mv a0, sp
    li a1, 80
    call pm_zero
    li a0, CS_B_HTYPE_LEN
    call pm_sp
    mv s8, a0
    addi s9, s4, 12
    add s10, s9, s7
Lbob_hdrs:
    bgeu s9, s10, Lbob_hdrs_done
    lbu t0, 0(s9)
    addi s9, s9, 1
    add t1, s9, t0
    bgeu t1, s10, Lbob_crc_err
    mv t2, s9
    mv t3, t0
    mv s9, t1
    lbu t4, 0(s9)
    addi s9, s9, 1
    li t5, 10
    bgeu t4, t5, Lbob_crc_err
    add t5, s8, t4
    lbu t5, 0(t5)
    li t6, 254
    bgeu t5, t6, Lbob_ht_len
    add s9, s9, t5
    bltu s10, s9, Lbob_crc_err
    j Lbob_hdrs
Lbob_ht_len:
    addi t1, s9, 2
    bltu s10, t1, Lbob_crc_err
    lbu t6, 0(s9)
    lbu t1, 1(s9)
    slli t6, t6, 8
    or t6, t6, t1
    addi s9, s9, 2
    mv t1, s9
    add s9, s9, t6
    bltu s10, s9, Lbob_crc_err
    li t4, 254
    bne t5, t4, Lbob_hdrs
    sd t1, 80(sp)
    sd t6, 88(sp)
    mv a0, t2
    mv a1, t3
    li a2, CS_B_HDR_TBL
    call pm_str_table_match
    sext.w a0, a0
    bltz a0, Lbob_hdrs
    ld t1, 80(sp)
    ld t6, 88(sp)
    slli t0, a0, 4
    add t0, sp, t0
    sd t1, 0(t0)
    sd t6, 8(t0)
    j Lbob_hdrs
Lbob_hdrs_done:
    lw t0, OFF_CS_EVCNT(s3)
    addiw t0, t0, 1
    sw t0, OFF_CS_EVCNT(s3)
    addi a2, s4, 12
    add a2, a2, s7
    addi a3, s6, -16
    sub a3, a3, s7
    mv a0, s3
    mv a1, sp
    call l_b_handle_event
    ld s4, OFF_CS_SSE(s3)
    ld s5, (OFF_CS_SSE + 8)(s3)
    sub s5, s5, s6
    beqz s5, Lbob_zlen
    mv a0, s4
    add a1, s4, s6
    mv a2, s5
    call memmove
Lbob_zlen:
    sd s5, (OFF_CS_SSE + OFF_BUF_LEN)(s3)
    ld t0, OFF_CS_SIG(s3)
    beqz t0, Lbob_frame_loop
    lbu t1, 0(t0)
    fence r, rw
    beqz t1, Lbob_frame_loop
    j Lbob_ab
Lbob_bad_pre:
    lw t0, OFF_CS_EVCNT(s3)
    bnez t0, Lbob_crc_err
    lbu t1, 0(s4)
    li t2, 0x7b
    beq t1, t2, Lbob_ok
Lbob_crc_err:
    mv a0, s3
    li a1, CS_B_ERR_CRC
    call pm_cl_set_err_id
Lbob_ab:
    tail pm_ep_28_1
Lbob_ok:
    tail pm_ep_28_0

.p2align 2
l_b_load_creds:
    mv t0, ra
    call pm_pro_26m
    mv a0, s4
    call pm_sp
    mv s5, a0
    li s6, 0
Lblc_l:
    slli t0, s6, 1
    add t0, s5, t0
    lhu s7, 0(t0)
    li t0, 2
    beq s6, t0, Lblc_st
    addi t0, s1, 1024
    slli t1, s6, 9
    add t0, t0, t1
    li t1, 512
    j Lblc_go
Lblc_st:
    ld t0, 288(s1)
    li t1, B_KEY_CAP
Lblc_go:
    mv a0, s2
    bnez s3, Lblc_ini
    mv a1, s7
    mv a2, t0
    mv a3, t1
    call pm_cl_get_env_id
    j Lblc_chk
Lblc_ini:
    mv a1, s3
    mv a2, s7
    mv a3, t0
    mv a4, t1
    call l_b_read_ini_id
Lblc_chk:
    sext.w a0, a0
    bltz a0, Lblc_ret
    bnez a0, Lblc_nx
    li t0, 2
    bltu s6, t0, Lblc_ret
Lblc_nx:
    addi s6, s6, 1
    li t0, 3
    bltu s6, t0, Lblc_l
    li a0, 1
Lblc_ret:
    tail pm_ep_26

.p2align 2
l_b_sign_sigv4:
    mv t0, ra
    call pm_pro_28
    addi sp, sp, -688
    sd a0, 0(sp)
    sd a1, 8(sp)
    sd a2, 16(sp)
    sd a3, 24(sp)
    sd a4, 32(sp)
    sd a5, 40(sp)
    sd a6, 48(sp)
    sd a7, 56(sp)
    ld t0, 16(s0)
    ld t1, 24(s0)
    sd t0, 64(sp)
    sd t1, 72(sp)
    ld t0, 32(s0)
    ld t1, 40(s0)
    sd t0, 80(sp)
    sd t1, 88(sp)
    li a0, 0
    call time
    sd a0, 96(sp)
    addi a0, sp, 96
    addi a1, sp, 104
    call gmtime_r
    lw a3, 124(sp)
    addiw a3, a3, 1900
    lw a4, 120(sp)
    addiw a4, a4, 1
    lw a5, 116(sp)
    lw a6, 112(sp)
    lw a7, 108(sp)
    lw t0, 104(sp)
    addi sp, sp, -16
    sd t0, 0(sp)
    addi a0, sp, 184
    li a1, 24
    li a2, CS_B_AMZDATE_FMT
    call pm_snpr_id
    addi sp, sp, 16
    addi a0, sp, 192
    addi a1, sp, 168
    li a2, 8
    call memcpy
    sb zero, (192 + 8)(sp)
    ld a0, 16(sp)
    ld a1, 24(sp)
    addi a2, sp, 208
    call l_b_sha256_hex
    addi a0, sp, 280
    li a1, 512
    call pm_buf_init
    addi s5, sp, 608
    ld t0, 8(sp)
    ld t1, 0(sp)
    sd t0, 0(s5)
    sd t1, 8(s5)
    addi t0, sp, 208
    addi t1, sp, 168
    sd t0, 16(s5)
    sd t1, 24(s5)
    addi a0, sp, 280
    li a1, CS_SCR_B_CREQ0
    mv a2, s5
    call pm_jemit
    ld s1, 56(sp)
    li s2, 0
    beqz s1, Lbsig_notok1
    lbu t0, 0(s1)
    beqz t0, Lbsig_notok1
    li s2, 1
    addi a0, sp, 280
    li a1, CS_B_SIG_H3
    mv a2, s1
    call pm_bcs_cstr
Lbsig_notok1:
    li s3, CS_B_SIG_SH
    beqz s2, Lbsig_shok
    li s3, CS_B_SIG_SH_TOK
Lbsig_shok:
    addi t0, sp, 208
    sd s3, 0(s5)
    sd t0, 8(s5)
    addi a0, sp, 280
    li a1, CS_SCR_B_CREQ1
    mv a2, s5
    call pm_jemit
    ld a0, 280(sp)
    ld a1, 288(sp)
    addi a2, sp, 304
    call l_b_sha256_hex
    addi a0, sp, 280
    call pm_buf_zero_free
    addi a0, sp, 280
    li a1, 256
    call pm_buf_init
    addi t0, sp, 192
    ld t1, 32(sp)
    sd t0, 0(s5)
    sd t1, 8(s5)
    addi a0, sp, 280
    li a1, CS_SCR_B_SCOPE
    mv a2, s5
    call pm_jemit
    addi a0, sp, 376
    li a1, 2
    li a2, 256
    call pm_buf_init_n
    addi t0, sp, 168
    sd t0, 0(s5)
    ld t0, 280(sp)
    ld t1, 288(sp)
    sd t0, 8(s5)
    sd t1, 16(s5)
    addi t0, sp, 304
    sd t0, 24(s5)
    addi a0, sp, 376
    li a1, CS_SCR_B_STS
    mv a2, s5
    call pm_jemit
    addi a0, sp, 400
    li a1, CS_B_SIG_AWS4
    ld a2, 48(sp)
    call pm_bcs_cstr
    ld a0, 400(sp)
    ld a1, 408(sp)
    addi a2, sp, 192
    li a3, 8
    addi a4, sp, 432
    call l_b_hmac
    addi a0, sp, 400
    call pm_buf_zero_free
    ld s4, 32(sp)
    mv a0, s4
    call strlen
    mv a2, a0
    addi a0, sp, 432
    mv a1, s4
    addi a3, sp, 464
    call l_b_hmac32
    li a1, CS_B_SIG_SVC
    call pm_sp1
    addi a0, sp, 464
    li a2, 7
    addi a3, sp, 432
    call l_b_hmac32
    li a1, CS_B_SIG_REQ
    call pm_sp1
    addi a0, sp, 432
    li a2, 12
    addi a3, sp, 464
    call l_b_hmac32
    addi a0, sp, 464
    ld a1, 376(sp)
    ld a2, 384(sp)
    addi a3, sp, 496
    call l_b_hmac32
    addi a0, sp, 432
    li a1, 64
    call pm_zero
    addi a0, sp, 376
    call pm_buf_free
    addi a0, sp, 496
    addi a1, sp, 528
    call l_b_hex32
    ld a0, 64(sp)
    li a1, CS_B_HDR_DATE
    addi a2, sp, 168
    call pm_bcs_cstr
    ld a0, 72(sp)
    li a1, CS_B_HDR_SHA
    addi a2, sp, 208
    call pm_bcs_cstr
    beqz s2, Lbsig_auth
    ld a0, 80(sp)
    li a1, CS_B_HDR_TOK
    mv a2, s1
    call pm_bcs_cstr
Lbsig_auth:
    ld t0, 40(sp)
    sd t0, 0(s5)
    ld t0, 280(sp)
    ld t1, 288(sp)
    sd t0, 8(s5)
    sd t1, 16(s5)
    addi t1, sp, 528
    sd s3, 24(s5)
    sd t1, 32(s5)
    ld a0, 88(sp)
    li a1, CS_SCR_B_AUTH
    mv a2, s5
    call pm_jemit
    addi a0, sp, 280
    call pm_buf_free
    tail pm_ep_28

.globl pm_bedrock_stream
.p2align 2
pm_bedrock_stream:
    mv t0, ra
    call pm_pro_28s
    li t0, -2432
    add sp, sp, t0
    sd s5, 0(sp)
    sd a5, 8(sp)
    mv s5, a6
    call pm_str_ensure
    mv a0, s1
    mv a1, s4
    call pm_cl_abort_if
    bnez a0, Lbs_exit
Lbs_noab0:
    mv a0, s5
    li a1, CS_B_DEF_MOD
    call pm_cl_resolve_model
    mv s6, a0
    mv s7, a1
    li a0, 1
    li a1, B_KEY_CAP
    call calloc
    mv s8, a0
    beqz s8, Lbs_exit
    li a0, 1
    li a1, B_KEY_CAP
    call calloc
    sd a0, 288(sp)
    beqz a0, Lbs_clean_key
    sb zero, 512(sp)
    sb zero, 640(sp)
    sb zero, 768(sp)
    sb zero, 1024(sp)
    sb zero, 1536(sp)
    sd zero, 16(sp)
    sw zero, 296(sp)
    li a0, CS_B_PROV
    call pm_sp
    mv s9, a0
    li a1, CS_B_ENV_PROF
    addi a2, sp, 768
    li a3, 256
    call pm_cl_get_env_id
    sext.w a0, a0
    bltz a0, Lbs_cfg_err
    li t0, 0
    beqz s5, Lbs_chk_std_url
    ld t0, OFF_PCFG_URL(s5)
Lbs_chk_std_url:
    mv a0, t0
    addi a1, sp, 640
    call l_b_parse_std_host
    sw a0, 296(sp)
    mv a0, s6
    addi a1, sp, 512
    call l_b_extract_arn_region
    bnez a0, Lbs_reg_exp
    mv a0, s9
    li a1, CS_B_ENV_REG
    addi a2, sp, 512
    li a3, 128
    call pm_cl_get_env_id
    sext.w a0, a0
    bgtz a0, Lbs_reg_exp
    bltz a0, Lbs_cfg_err
    mv a0, s9
    li a1, CS_B_ENV_DREG
    addi a2, sp, 512
    li a3, 128
    call pm_cl_get_env_id
    sext.w a0, a0
    bgtz a0, Lbs_reg_exp
    bltz a0, Lbs_cfg_err
    li a0, CS_B_ENV_CFGFILE
    li a1, CS_B_AWS_CFG
    li t0, 2048
    add a2, sp, t0
    li a3, 384
    call l_b_aws_path
    sext.w a0, a0
    bltz a0, Lbs_cfg_err
    beqz a0, Lbs_reg_url
    lbu t0, 768(sp)
    beqz t0, Lbs_cfg_defp
    addi a0, sp, 768
    li a1, CS_B_DEF_PROF
    call pm_scmp
    sext.w a0, a0
    beqz a0, Lbs_cfg_defp
    addi a0, sp, 32
    li a1, 96
    call pm_buf_init
    addi a0, sp, 32
    li a1, CS_B_PROF_PFX
    addi a2, sp, 768
    call pm_bcs_cstr
    li t0, 2048
    add a0, sp, t0
    ld a1, (32 + OFF_BUF_DATA)(sp)
    li a2, CS_B_INI_REG
    addi a3, sp, 512
    li a4, 128
    call l_b_read_ini_id
    sext.w s10, a0
    addi a0, sp, 32
    call pm_buf_free
    bgtz s10, Lbs_reg_exp
    bltz s10, Lbs_cfg_err_s10
    j Lbs_reg_url
Lbs_cfg_defp:
    li a1, CS_B_DEF_PROF
    call pm_sp1
    li t0, 2048
    add a0, sp, t0
    li a2, CS_B_INI_REG
    addi a3, sp, 512
    li a4, 128
    call l_b_read_ini_id
    sext.w a0, a0
    bgtz a0, Lbs_reg_exp
    bltz a0, Lbs_cfg_err
Lbs_reg_url:
    lbu t0, 640(sp)
    beqz t0, Lbs_reg_def
    addi a1, sp, 640
    j Lbs_reg_cpy
Lbs_reg_def:
    li a1, CS_B_DEF_REG
    call pm_sp1
Lbs_reg_cpy:
    addi a0, sp, 512
    li a2, 127
    call pm_strcpy_n
    j Lbs_reg_done
Lbs_reg_exp:
    li t0, 1
    sw t0, 20(sp)
Lbs_reg_done:
    addi a0, sp, 512
    call pm_cl_is_valid_region
    bnez a0, Lbs_reg_ok
    li a1, CS_ERR_BADREG
    j Lbs_err_id
Lbs_cfg_err_s10:
    mv a0, s10
Lbs_cfg_err:
    call pm_cl_err_cfg_id
    mv a1, a0
Lbs_err_id:
    mv a0, s1
    call pm_cl_make_err_id
    j Lbs_clean_key
Lbs_reg_ok:
    li a1, CS_B_ENV_SKIP
    call pm_sp1
    mv a0, s9
    li t0, 2048
    add a2, sp, t0
    li a3, 16
    call pm_auth_get_env
    sext.w a0, a0
    beqz a0, Lbs_chk_bearer
    li t0, 2048
    add t0, sp, t0
    lbu t1, 0(t0)
    li t2, 0x31
    bne t1, t2, Lbs_chk_bearer
    li t0, 3
    sw t0, 16(sp)
    j Lbs_build_url
Lbs_chk_bearer:
    mv a0, s5
    li a1, CS_B_ENV_BEARER
    mv a2, s8
    li a3, B_KEY_CAP
    call pm_cl_resolve_key
    sext.w a0, a0
    bgtz a0, Lbs_use_bearer
    bltz a0, Lbs_cfg_err
    mv a0, s9
    li a1, CS_B_ENV_BEARER
    mv a2, s8
    li a3, B_KEY_CAP
    call pm_cl_get_env_id
    sext.w a0, a0
    bltz a0, Lbs_cfg_err
    beqz a0, Lbs_chk_sigv4
Lbs_use_bearer:
    li t0, 1
    sw t0, 16(sp)
    j Lbs_build_url
Lbs_chk_sigv4:
    lbu t0, 768(sp)
    bnez t0, Lbs_try_prof
    mv a0, sp
    mv a1, s9
    li a2, 0
    li a3, CS_B_SIGV4_ENV
    call l_b_load_creds
    sext.w a0, a0
    bltz a0, Lbs_cfg_err
    beqz a0, Lbs_try_prof
    li t0, 2
    sw t0, 16(sp)
    j Lbs_build_url
Lbs_try_prof:
    li a0, CS_B_ENV_CFILE
    li a1, CS_B_AWS_CREDS
    li t0, 2048
    add a2, sp, t0
    li a3, 384
    call l_b_aws_path
    sext.w a0, a0
    bltz a0, Lbs_cfg_err
    beqz a0, Lbs_no_creds
    lbu t0, 768(sp)
    bnez t0, Lbs_prof_hasname
    li a1, CS_B_DEF_PROF
    call pm_sp1
    addi a0, sp, 768
    li a2, 255
    call pm_strcpy_n
Lbs_prof_hasname:
    mv a0, sp
    li t0, 2048
    add a1, sp, t0
    addi a2, sp, 768
    li a3, CS_B_SIGV4_INI
    call l_b_load_creds
    sext.w a0, a0
    bltz a0, Lbs_cfg_err
    beqz a0, Lbs_no_creds
    li t0, 2
    sw t0, 16(sp)
    j Lbs_build_url
Lbs_no_creds:
    li a1, CS_B_ERR_CREDS
    j Lbs_err_id
Lbs_build_url:
    addi a0, sp, 32
    li a1, 4
    li a2, 256
    call pm_buf_init_n
    li s9, 0
    beqz s5, Lbs_url_def
    ld t0, OFF_PCFG_URL(s5)
    beqz t0, Lbs_url_def
    lbu t1, 0(t0)
    beqz t1, Lbs_url_def
    mv s9, t0
    lw t0, 296(sp)
    beqz t0, Lbs_url_use_cust
    lw t0, 20(sp)
    beqz t0, Lbs_url_use_cust
    addi a0, sp, 640
    addi a1, sp, 512
    call strcmp
    sext.w a0, a0
    beqz a0, Lbs_url_use_cust
Lbs_url_def:
    addi a0, sp, 32
    li a1, CS_B_HOST_PFX
    addi a2, sp, 512
    call pm_bcs_cstr
    addi a0, sp, 32
    li a1, CS_B_HOST_SFX
    call pm_bcs
    j Lbs_url_parse_host
Lbs_url_use_cust:
    addi a0, sp, 32
    mv a1, s9
    call pm_buf_append_cstr
    addi a0, sp, 32
    call pm_buf_strip_slash
Lbs_url_parse_host:
    ld a0, (32 + OFF_BUF_DATA)(sp)
    li a1, RS_SCHEME
    call pm_sstrstr
    ld t0, (32 + OFF_BUF_DATA)(sp)
    beqz a0, Lbs_host_s
    addi t0, a0, 3
Lbs_host_s:
    mv t1, t0
Lbs_host_e:
    lbu t2, 0(t1)
    beqz t2, Lbs_host_copy
    li t3, 0x2f
    beq t2, t3, Lbs_host_copy
    addi t1, t1, 1
    j Lbs_host_e
Lbs_host_copy:
    sd t1, 24(sp)
    addi a0, sp, 80
    mv a1, t0
    sub a2, t1, t0
    call pm_buf_append
    ld a0, 80(sp)
    ld a2, 88(sp)
    mv a1, a0
    call pm_neon_to_lower
    ld t1, 24(sp)
    lbu t2, 0(t1)
    beqz t2, Lbs_enc_mod
    addi a0, sp, 104
    mv a1, t1
    call pm_buf_append_cstr
Lbs_enc_mod:
    addi a0, sp, 32
    li a1, CS_B_P_MODEL
    call pm_bcs
    addi a0, sp, 104
    li a1, CS_B_P_MODEL
    call pm_bcs
    addi a0, sp, 128
    li a1, 128
    call pm_buf_init
    mv a0, s6
    call strlen
    mv a2, a0
    addi a0, sp, 128
    mv a1, s6
    call pm_cl_urlencode
    addi a0, sp, 32
    ld a1, 128(sp)
    ld a2, 136(sp)
    call pm_buf_append
    addi a0, sp, 104
    ld a1, 128(sp)
    ld a2, 136(sp)
    call pm_cl_urlencode
    addi a0, sp, 128
    call pm_buf_free
    addi a0, sp, 32
    li a1, CS_B_P_CSTREAM
    call pm_bcs
    addi a0, sp, 104
    li a1, CS_B_P_CSTREAM
    call pm_bcs
    addi a0, sp, 56
    mv a1, s5
    mv a2, s2
    mv a3, s3
    mv a4, s7
    call l_b_build_body
    sext.w a0, a0
    beqz a0, Lbs_hdrs_init
    mv a0, s1
    li a1, CS_IMAGE_ERR
    call pm_cl_make_err_id
    j Lbs_clean_bufs
Lbs_hdrs_init:
    li a0, 8
    mv a1, s4
    ld a2, 0(sp)
    ld a3, 8(sp)
    call pm_cl_state_new
    mv s10, a0
    addi a0, sp, 128
    li a1, 4
    li a2, 128
    call pm_buf_init_n
    addi s6, sp, 224
    li a0, CS_HDR_CT
    call pm_sp
    sd a0, 0(s6)
    addi s6, s6, 8
    lw t0, 16(sp)
    li t1, 1
    bne t0, t1, Lbs_chk_sig_hdr
    addi a0, sp, 200
    li a1, CS_HDR_AUTH
    mv a2, s8
    mv a3, s6
    call pm_cl_hdr_kv
    mv s6, a0
    j Lbs_hdr_done
Lbs_chk_sig_hdr:
    li t1, 2
    bne t0, t1, Lbs_hdr_done
    ld a0, (80 + OFF_BUF_DATA)(sp)
    ld a1, (104 + OFF_BUF_DATA)(sp)
    ld a2, 56(sp)
    ld a3, 64(sp)
    addi a4, sp, 512
    addi a5, sp, 1024
    addi a6, sp, 1536
    ld a7, 288(sp)
    addi sp, sp, -32
    addi t0, sp, (32 + 128)
    addi t1, sp, (32 + 152)
    sd t0, 0(sp)
    sd t1, 8(sp)
    addi t0, sp, (32 + 176)
    addi t1, sp, (32 + 200)
    sd t0, 16(sp)
    sd t1, 24(sp)
    call l_b_sign_sigv4
    addi sp, sp, 32
    ld a0, (128 + OFF_BUF_DATA)(sp)
    sd a0, 0(s6)
    addi s6, s6, 8
    ld a0, (152 + OFF_BUF_DATA)(sp)
    sd a0, 0(s6)
    addi s6, s6, 8
    ld t0, (176 + OFF_BUF_LEN)(sp)
    beqz t0, Lbs_sig_add_auth
    ld a0, (176 + OFF_BUF_DATA)(sp)
    sd a0, 0(s6)
    addi s6, s6, 8
Lbs_sig_add_auth:
    ld a0, (200 + OFF_BUF_DATA)(sp)
    sd a0, 0(s6)
    addi s6, s6, 8
Lbs_hdr_done:
    sd zero, 0(s6)
    ld a0, (32 + OFF_BUF_DATA)(sp)
    addi a1, sp, 224
    addi a2, sp, 56
    mv a3, s4
    lla a4, l_b_on_bytes
    mv a5, s10
    addi a6, sp, 272
    li t0, 2048
    add a7, sp, t0
    call pm_cl_http_post
    sext.w s7, a0
    addi a0, sp, 200
    call pm_buf_zero_free
    addi a0, sp, 176
    call pm_buf_zero_free
    addi a0, sp, 128
    li a1, 2
    call pm_buf_free_n
    addi a0, sp, 1536
    li a1, 512
    call pm_zero
    mv a0, s8
    li a1, B_KEY_CAP
    call pm_zero
    ld a2, 272(sp)
    addi t0, a2, -200
    li t1, 100
    bltu t0, t1, Lbs_chk_trunc
    mv a0, s10
    li a1, 0
    la a3, pm_cl_set_err_obj
    li a4, 0
    call pm_cl_parse_raw_if
    j Lbs_fin
Lbs_chk_trunc:
    bnez s7, Lbs_fin
    lw t0, OFF_CS_HASERR(s10)
    bnez t0, Lbs_fin
    ld t0, (OFF_CS_SSE + OFF_BUF_LEN)(s10)
    beqz t0, Lbs_fin
    mv a0, s10
    li a1, CS_B_ERR_TRUNC
    call pm_cl_set_err_id
Lbs_fin:
    mv a0, s1
    mv a1, s10
    mv a2, s7
    ld a3, 272(sp)
    li t0, 2048
    add a4, sp, t0
    call pm_cl_finish
    mv a0, s10
    call pm_cl_state_free
Lbs_clean_bufs:
    addi a0, sp, 32
    li a1, 4
    call pm_buf_free_n
Lbs_clean_key:
    ld a0, 288(sp)
    li a1, B_KEY_CAP
    call pm_zero_free
    addi a0, sp, 1536
    li a1, 512
    call pm_zero
    mv a0, s8
    li a1, B_KEY_CAP
    call pm_zero_free
Lbs_exit:
    tail pm_ep_28

.section .note.GNU-stack,"",@progbits

.include "pm_asm_abi_linux_riscv64.inc"
.include "pm_common_defs.inc"

.text

.p2align 2
l_buf_s:
    mv t0, ra
    call pm_pro_22m
    call pm_bcs
    mv a0, s1
    tail pm_ep_22

.p2align 2
l_jget:
    mv a0, s3
    tail pm_jog

.p2align 2
l_cpy39:
    beqz a1, Lc39_r
    sb zero, 39(a0)
    li a2, 39
    tail strncpy
Lc39_r:
    ret

.p2align 2
l_gen_id:
    mv t0, ra
    call pm_pro_22m
    call pm_now_ms
    srli a3, a0, 16
    li t2, 0xffff
    and a4, a0, t2
    lla t0, l_g_id_seq
    li t1, 1
    amoadd.d.aqrl a5, t1, (t0)
    addi a5, a5, 1
    mv a0, s1
    li a1, 40
    li a2, SS_FMT_UUID
    call pm_snpr_id
    tail pm_ep_22

.p2align 2
l_iso_now:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -64
    call pm_now_ms
    li t0, 1000
    divu a0, a0, t0
    sd a0, 0(sp)
    mv a0, sp
    addi a1, sp, 8
    call gmtime_r
    mv s2, a0
    li a0, SS_FMT_ISO
    call pm_sp
    mv a2, a0
    mv a3, s2
    mv a0, s1
    li a1, 32
    call strftime
    tail pm_ep_22

.p2align 2
l_session_new_entry:
    mv t0, ra
    call pm_pro_22m
    ld a0, OFF_SESS_ENTRIES(s1)
    ld s3, OFF_SESS_CNT(s1)
    ld t0, OFF_SESS_CAP(s1)
    bne s3, t0, Lsne_h
    li s4, 16
    beqz t0, Lsne_g
    mv s4, t0
Lsne_g:
    slli s4, s4, 1
    li t1, SZ_PM_SESS_ENTRY
    mul a1, s4, t1
    call realloc
    beqz a0, Lsne_r
    sd a0, OFF_SESS_ENTRIES(s1)
    sd s4, OFF_SESS_CAP(s1)
Lsne_h:
    addi t0, s3, 1
    sd t0, OFF_SESS_CNT(s1)
    li t1, SZ_PM_SESS_ENTRY
    mul t1, s3, t1
    add s3, a0, t1
    mv a0, s3
    li a1, SZ_PM_SESS_ENTRY
    call pm_zero
    slli t0, s2, 32
    beqz t0, Lsne_r
    call l_gen_id
    addi a0, s3, OFF_SE_PID
    addi a1, s1, OFF_SESS_LEAF
    call l_cpy39
    mv a1, s2
    call pm_sp1
    addi a0, s3, OFF_SE_TYPE
    call strcpy
    addi a0, s3, OFF_SE_TS
    call l_iso_now
    addi a0, s1, OFF_SESS_LEAF
    mv a1, s3
    call l_cpy39
    mv a0, s3
Lsne_r:
    tail pm_ep_22

.p2align 2
l_kv_raw:
    li a3, -3
    j l_kv_str

.p2align 2
l_kv_cstr:
    li a3, -1
    j l_kv_str

.p2align 2
l_kv_str:
    mv t0, ra
    call pm_pro_22m
    ld t0, OFF_BUF_DATA(s1)
    ld t1, OFF_BUF_LEN(s1)
    addi t1, t1, -1
    add t0, t0, t1
    lbu t0, 0(t0)
    li a1, SS_CMQ
    li t2, 0x7b
    bne t0, t2, Lk_cmq
    addi a1, a1, 1
Lk_cmq:
    mv a0, s1
    call l_buf_s
    mv a1, s2
    call l_buf_s
    li a1, SS_QC
    call l_buf_s
    mv a1, s3
    li t0, -2
    beq s4, t0, Lk_u64
    li t0, -3
    beq s4, t0, Lk_raw
    bnez s3, Lk_sv
    li s4, 0
Lk_sv:
    bgez s4, Lk_js
    mv a0, s3
    call strlen
    mv s4, a0
    mv a0, s1
    mv a1, s3
Lk_js:
    mv a2, s4
    call pm_buf_append_json_str
    j Lk_r
Lk_u64:
    call pm_buf_append_u64
    j Lk_r
Lk_raw:
    call l_buf_s
Lk_r:
    mv a0, s1
    tail pm_ep_22

.p2align 2
l_session_finish_json:
    mv t0, ra
    call pm_pro_22m
    mv a1, s3
    call l_buf_s
    lw a0, OFF_SESS_FD(s2)
    bltz a0, Lsfj_f
    ld a1, OFF_BUF_DATA(s1)
    ld a2, OFF_BUF_LEN(s1)
    call pm_write_all
Lsfj_f:
    mv a0, s1
    call pm_buf_free
    tail pm_ep_22

.p2align 2
l_persist_ret:
    lbu t0, OFF_SESS_PERSIST(s1)
    bnez t0, Lpr_go
    mv a0, s2
    tail pm_ep_22
Lpr_go:
    addi sp, sp, -32
    mv a0, sp
    li a1, 384
    call pm_buf_init
    mv a0, sp
    li a1, SS_OB
    call l_buf_s
    li a1, RS_K_TYPE
    addi a2, s2, OFF_SE_TYPE
    call l_kv_cstr
    li a1, RS_K_ID
    mv a2, s2
    call l_kv_cstr
    li a1, SS_PID
    lbu t0, OFF_SE_PID(s2)
    beqz t0, Lpr_pn
    addi a2, s2, OFF_SE_PID
    call l_kv_cstr
    j Lpr_ts
Lpr_pn:
    li a2, SS_NULL
    call l_kv_raw
Lpr_ts:
    li a1, SS_TS
    addi a2, s2, OFF_SE_TS
    call l_kv_cstr
    bnez s3, Lpr_c
    addi s4, s2, OFF_SE_MSG
    li a1, SS_MESSAGE
    li a2, SS_OB
    call l_kv_raw
    li a0, SS_ROFFS
    call pm_sp
    lwu a2, OFF_MSG_ROLE(s4)
    li t0, 4
    bltu a2, t0, Lpr_rok
    mv a2, t0
Lpr_rok:
    add t0, a0, a2
    lbu a2, 0(t0)
    add a2, a0, a2
    mv a0, sp
    li a1, SS_ROLE
    call l_kv_cstr
    li a1, RS_K_CONTENT
    ld a2, OFF_MSG_TEXT(s4)
    ld a3, OFF_MSG_TEXT_LEN(s4)
    call l_kv_str
    ld a2, OFF_MSG_TCID(s4)
    beqz a2, Lpr_tn
    li a1, SS_TCID
    call l_kv_cstr
Lpr_tn:
    ld a2, OFF_MSG_TNAME(s4)
    beqz a2, Lpr_ie
    li a1, RS_PM_K_TNAME
    call l_kv_cstr
Lpr_ie:
    lbu t0, OFF_MSG_IS_ERR(s4)
    beqz t0, Lpr_mt
    li a1, SS_ISERR
    li a2, RS_TRUE
    call l_kv_raw
Lpr_mt:
    li a1, SS_TS
    ld a2, OFF_MSG_TS(s4)
    li a3, -2
    call l_kv_str
    j Lpr_f2
Lpr_c:
    li t0, 1
    bne s3, t0, Lpr_e
    li a1, SS_SUM
    ld a2, OFF_SE_SUMMARY(s2)
    call l_kv_cstr
    li a1, SS_FKEPT
    addi a2, s2, OFF_SE_FKEPT
    call l_kv_cstr
    li a1, SS_TOKB
    ld a2, OFF_SE_TOK_BEF(s2)
    li a3, -2
    call l_kv_str
    j Lpr_f1
Lpr_e:
    li a1, SS_TID
    addi a2, s2, OFF_SE_TARGET
    call l_kv_cstr
    li a1, SS_REP
    lbu t0, OFF_SE_OMIT(s2)
    beqz t0, Lpr_er
    li a2, SS_NULL
    call l_kv_raw
Lpr_f1:
    li a2, (SS_END2 + 1)
    j Lpr_fn
Lpr_er:
    li a2, SS_OB
    call l_kv_raw
    li a1, RS_K_CONTENT
    ld a2, OFF_SE_REPL(s2)
    call l_kv_cstr
Lpr_f2:
    li a2, SS_END2
Lpr_fn:
    mv a1, s1
    call l_session_finish_json
    mv a0, s2
    tail pm_ep_22

.globl pm_session_init
.p2align 2
pm_session_init:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -80
    call pm_str_ensure
    andi s4, s4, 1
    mv a0, s1
    li a1, SZ_PM_SESSION
    call pm_zero
    li t0, -1
    sw t0, OFF_SESS_FD(a0)
    call l_gen_id
    beqz s2, Lsi_np
    addi a0, s1, OFF_SESS_CWD
    mv a1, s2
    li a2, 511
    call strncpy
Lsi_np:
    sb s4, OFF_SESS_PERSIST(s1)
    beqz s3, Lsi_d
    addi a0, s1, OFF_SESS_PATH
    mv a1, s3
    li a2, 511
    call strncpy
    beqz s4, Lsi_d
    lbu t0, 0(a0)
    beqz t0, Lsi_d
    li a1, (SYS_O_WRONLY | SYS_O_CREAT | SYS_O_TRUNC | SYS_O_APPEND)
    li a2, 0x1a4
    call open
    sw a0, OFF_SESS_FD(s1)
    bltz a0, Lsi_d
    addi a0, sp, 16
    call l_iso_now
    addi a0, sp, 48
    li a1, 256
    call pm_buf_init
    addi a0, sp, 48
    li a1, SS_SESS_HDR
    call l_buf_s
    li a1, RS_K_ID
    mv a2, s1
    call l_kv_cstr
    li a1, SS_TS
    addi a2, sp, 16
    call l_kv_cstr
    li a1, SS_CWD
    addi a2, s1, OFF_SESS_CWD
    call l_kv_cstr
    mv a1, s1
    li a2, (SS_END2 + 1)
    call l_session_finish_json
Lsi_d:
    tail pm_ep_22

.globl pm_session_destroy
.p2align 2
pm_session_destroy:
    mv t0, ra
    call pm_pro_22m
    lw a0, OFF_SESS_FD(s1)
    bltz a0, Lsd_nf
    call close
Lsd_nf:
    ld s2, OFF_SESS_CNT(s1)
    ld s3, OFF_SESS_ENTRIES(s1)
Lsd_l:
    beqz s2, Lsd_d
    ld a0, OFF_SE_PAYLOAD(s3)
    call free
    lbu t0, OFF_SE_HAS_MSG(s3)
    beqz t0, Lsd_nm
    addi a0, s3, OFF_SE_MSG
    call pm_msg_free
Lsd_nm:
    ld a0, OFF_SE_LABEL(s3)
    call free
    ld a0, OFF_SE_SUMMARY(s3)
    call free
    ld a0, OFF_SE_REPL(s3)
    call free
    addi s3, s3, SZ_PM_SESS_ENTRY
    addi s2, s2, -1
    j Lsd_l
Lsd_d:
    ld a0, OFF_SESS_ENTRIES(s1)
    call free
    mv a0, s1
    li a1, SZ_PM_SESSION
    call pm_zero
    li t0, -1
    sw t0, OFF_SESS_FD(a0)
    tail pm_ep_22

.globl pm_session_append_message
.p2align 2
pm_session_append_message:
    mv t0, ra
    call pm_pro_22m
    li a1, SS_MESSAGE
    call l_session_new_entry
    beqz a0, Lsam_r
    mv s3, a0
    addi a0, s3, OFF_SE_MSG
    mv a1, s2
    call pm_msg_clone
    li t0, 1
    sb t0, OFF_SE_HAS_MSG(s3)
    mv s2, s3
    li s3, 0
    j l_persist_ret
Lsam_r:
    tail pm_ep_22

.globl pm_session_append_compaction
.p2align 2
pm_session_append_compaction:
    mv t0, ra
    call pm_pro_22m
    li a1, SS_COMP
    call l_session_new_entry
    beqz a0, Lsac_r
    sd s4, OFF_SE_TOK_BEF(a0)
    mv s4, a0
    mv a0, s2
    bnez a0, Lsac_d
    li a0, CS_EMPTY
    call pm_sp
Lsac_d:
    call strdup
    sd a0, OFF_SE_SUMMARY(s4)
    addi a0, s4, OFF_SE_FKEPT
    mv a1, s3
    call l_cpy39
    mv s2, s4
    li s3, 1
    j l_persist_ret
Lsac_r:
    tail pm_ep_22

.globl pm_session_append_context_edit
.p2align 2
pm_session_append_context_edit:
    li a3, SS_CEDIT
    j l_append_tgt

.globl pm_session_append_label
.p2align 2
pm_session_append_label:
    li a3, SS_LABEL
    j l_append_tgt

.p2align 2
l_append_tgt:
    mv t0, ra
    call pm_pro_22m
    mv a1, s4
    call l_session_new_entry
    beqz a0, Lat_r
    mv a1, s2
    mv s2, a0
    addi a0, s2, OFF_SE_TARGET
    call l_cpy39
    li a0, 0
    beqz s3, Lat_ns
    mv a0, s3
    call strdup
Lat_ns:
    li t0, SS_LABEL
    bne s4, t0, Lat_ce
    sd a0, OFF_SE_LABEL(s2)
    mv a0, s2
Lat_r:
    tail pm_ep_22
Lat_ce:
    sd a0, OFF_SE_REPL(s2)
    seqz t0, s3
    sb t0, OFF_SE_OMIT(s2)
    li s3, 2
    j l_persist_ret

.globl pm_session_branch_to
.p2align 2
pm_session_branch_to:
    beqz a1, Lsbt_c
    lbu t0, 0(a1)
    bnez t0, Lsbt_s
Lsbt_c:
    sb zero, OFF_SESS_LEAF(a0)
    li a0, 0
    ret
Lsbt_s:
    mv t0, ra
    call pm_pro_22m
    ld s3, OFF_SESS_CNT(s1)
    ld s4, OFF_SESS_ENTRIES(s1)
Lsbt_l:
    beqz s3, Lsbt_m
    mv a0, s4
    mv a1, s2
    call strcmp
    beqz a0, Lsbt_h
    addi s4, s4, SZ_PM_SESS_ENTRY
    addi s3, s3, -1
    j Lsbt_l
Lsbt_h:
    addi a0, s1, OFF_SESS_LEAF
    mv a1, s2
    call l_cpy39
    tail pm_ep_22_0
Lsbt_m:
    tail pm_ep_22_m1

.p2align 2
l_jf40:
    li a3, 40
    j l_jf

.p2align 2
l_jfd:
    li a3, 0
    j l_jf

.p2align 2
l_jf:
    mv t0, ra
    call pm_pro_20
    mv s1, a2
    mv s2, a3
    call l_jget
    beqz a0, Ljf_r
    lwu t0, OFF_JVAL_TYPE(a0)
    li t1, 3
    bne t0, t1, Ljf_z
    ld a1, (OFF_JVAL_STR + 8)(a0)
    ld a0, OFF_JVAL_STR(a0)
    bnez s2, Ljf_cp
    bnez a0, Ljf_dn
    li a0, CS_EMPTY
    call pm_sp
    li a1, 0
Ljf_dn:
    mv s2, a1
    call strndup
    sd a0, 0(s1)
    mv a1, s2
    j Ljf_r
Ljf_cp:
    addi t0, s2, -1
    bltu a1, t0, Ljf_cp1
    mv s2, t0
    j Ljf_cp2
Ljf_cp1:
    mv s2, a1
Ljf_cp2:
    mv a1, a0
    mv a0, s1
    mv a2, s2
    call memcpy
    add t0, a0, s2
    sb zero, 0(t0)
    li a0, 1
    j Ljf_r
Ljf_z:
    li a0, 0
Ljf_r:
    tail pm_ep_20

.p2align 2
l_on_session_line:
    beqz a1, Losl_e
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -64
    ld a0, 8(s3)
    call pm_arena_reset
    sd zero, 0(sp)
    ld a0, 8(s3)
    mv a1, s1
    mv a2, s2
    mv a3, sp
    call pm_json_parse
    mv s1, s3
    mv s3, a0
    beqz s3, Losl_d
    lwu t0, OFF_JVAL_TYPE(s3)
    li t1, 5
    bne t0, t1, Losl_d
    li a1, RS_K_TYPE
    addi a2, sp, 8
    li a3, 32
    call l_jf
    beqz a0, Losl_d
    addi a0, sp, 8
    li a1, SS_TYPES
    call pm_cstr_table_match
    mv s2, a0
    ld a0, 0(s1)
    beqz s2, Losl_se
    li a1, 0
    call l_session_new_entry
    beqz a0, Losl_d
Losl_se:
    mv s4, a0
    li a1, RS_K_ID
    mv a2, s4
    call l_jf40
    bnez s2, Losl_en
    li a1, SS_CWD
    addi a2, s4, OFF_SESS_CWD
    li a3, 512
    call l_jf
    j Losl_d
Losl_en:
    beqz a0, Losl_pid
    ld a0, 0(s1)
    addi a0, a0, OFF_SESS_LEAF
    mv a1, s4
    call l_cpy39
Losl_pid:
    addi a0, s4, OFF_SE_TYPE
    addi a1, sp, 8
    call strcpy
    li a1, SS_PID
    addi a2, s4, OFF_SE_PID
    call l_jf40
    li a1, SS_TS
    addi a2, s4, OFF_SE_TS
    li a3, 32
    call l_jf
    li t0, 1
    bne s2, t0, Losl_co
    li a1, SS_MESSAGE
    call l_jget
    mv s3, a0
    beqz s3, Losl_d
    lwu t0, OFF_JVAL_TYPE(s3)
    li t1, 5
    bne t0, t1, Losl_d
    sb zero, 40(sp)
    li a1, SS_ROLE
    addi a2, sp, 40
    li a3, 16
    call l_jf
    addi a0, sp, 40
    li a1, (SS_ROFFS + 5)
    call pm_cstr_table_match
    bgez a0, Losl_rok
    li a0, 4
Losl_rok:
    sw a0, (OFF_SE_MSG + OFF_MSG_ROLE)(s4)
    li a1, RS_K_CONTENT
    addi a2, s4, (OFF_SE_MSG + OFF_MSG_TEXT)
    call l_jfd
    bnez a0, Losl_mc
    li a0, CS_EMPTY
    call pm_sp
    call strdup
    li a1, 0
Losl_mc:
    sd a0, (OFF_SE_MSG + OFF_MSG_TEXT)(s4)
    sd a1, (OFF_SE_MSG + OFF_MSG_TEXT_LEN)(s4)
    li a1, SS_TCID
    addi a2, s4, (OFF_SE_MSG + OFF_MSG_TCID)
    call l_jfd
    li a1, RS_PM_K_TNAME
    addi a2, s4, (OFF_SE_MSG + OFF_MSG_TNAME)
    call l_jfd
    mv a0, s3
    li a1, SS_ISERR
    addi a2, s4, (OFF_SE_MSG + OFF_MSG_IS_ERR)
    call pm_jgb
    li t0, 1
    sb t0, OFF_SE_HAS_MSG(s4)
    j Losl_d
Losl_co:
    li t0, 2
    bne s2, t0, Losl_ce
    li a1, SS_SUM
    addi a2, s4, OFF_SE_SUMMARY
    call l_jfd
    li a1, SS_FKEPT
    addi a2, s4, OFF_SE_FKEPT
    call l_jf40
    li a1, SS_TOKB
    call l_jget
    beqz a0, Losl_d
    lwu t0, OFF_JVAL_TYPE(a0)
    li t1, 2
    bne t0, t1, Losl_d
    fld fa0, OFF_JVAL_NUM(a0)
    fcvt.lu.d a0, fa0, rtz
    sd a0, OFF_SE_TOK_BEF(s4)
    j Losl_d
Losl_ce:
    li t0, 3
    bne s2, t0, Losl_d
    li a1, SS_TID
    addi a2, s4, OFF_SE_TARGET
    call l_jf40
    li a1, SS_REP
    call l_jget
    mv s3, a0
    beqz s3, Losl_om
    lwu t0, OFF_JVAL_TYPE(s3)
    bnez t0, Losl_rp
Losl_om:
    li t0, 1
    sb t0, OFF_SE_OMIT(s4)
    j Losl_d
Losl_rp:
    li a1, RS_K_CONTENT
    addi a2, s4, OFF_SE_REPL
    call l_jfd
Losl_d:
    tail pm_ep_22
Losl_e:
    ret

.globl pm_session_load
.p2align 2
pm_session_load:
    mv t0, ra
    call pm_pro_22m
    li t0, -2144
    add sp, sp, t0
    mv a0, s2
    li a1, SYS_O_RDONLY
    li a2, 0
    call open
    mv s3, a0
    bltz a0, Lsl_d
    mv a0, s1
    li a1, 0
    mv a2, s2
    li a3, 0
    call pm_session_init
    addi a0, sp, 16
    li a1, 0x200000
    call pm_arena_init
    addi a0, sp, 48
    call pm_jsonl_init
    addi t0, sp, 16
    sd s1, 80(sp)
    sd t0, 88(sp)
    lla s4, l_on_session_line
Lsl_r:
    mv a0, s3
    addi a1, sp, 96
    li a2, 2048
    call read
    blez a0, Lsl_e
    mv a2, a0
    addi a0, sp, 48
    addi a1, sp, 96
    mv a3, s4
    addi a4, sp, 80
    call pm_jsonl_push
    j Lsl_r
Lsl_e:
    addi a0, sp, 48
    mv a1, s4
    addi a2, sp, 80
    call pm_jsonl_end
    mv a0, s3
    call close
    addi a0, sp, 48
    call pm_jsonl_free
    addi a0, sp, 16
    call pm_arena_destroy
    li t0, 1
    sb t0, OFF_SESS_PERSIST(s1)
    mv a0, s2
    li a1, (SYS_O_WRONLY | SYS_O_APPEND)
    li a2, 0x1a4
    call open
    sw a0, OFF_SESS_FD(s1)
    li a0, 0
Lsl_d:
    tail pm_ep_22

.globl pm_session_project
.p2align 2
pm_session_project:
    mv t0, ra
    call pm_pro_28m
    ld s7, OFF_SESS_CNT(s1)
    addi a0, s7, 4
    li a1, SZ_PM_MSG
    call calloc
    mv s3, a0
    mv s4, a0
    addi a0, s7, 1
    slli a0, a0, 3
    call malloc
    mv s5, a0
    slli t0, s7, 3
    add s6, a0, t0
    addi s10, s1, OFF_SESS_LEAF
    ld s1, OFF_SESS_ENTRIES(s1)
    li t0, SZ_PM_SESS_ENTRY
    mul t0, s7, t0
    add s8, s1, t0
    mv s7, s6
Lsp_w:
    lbu t0, 0(s10)
    beqz t0, Lsp_lc_i
    bleu s7, s5, Lsp_lc_i
    mv s9, s8
Lsp_f:
    bleu s9, s1, Lsp_lc_i
    addi s9, s9, -SZ_PM_SESS_ENTRY
    mv a0, s9
    mv a1, s10
    call strcmp
    bnez a0, Lsp_f
    addi s7, s7, -8
    sd s9, 0(s7)
    addi s10, s9, OFF_SE_PID
    j Lsp_w
Lsp_lc_i:
    li s8, 0
    mv s9, s7
Lsp_lc:
    bgeu s9, s6, Lsp_lc_d
    ld a0, 0(s9)
    addi s9, s9, 8
    addi a0, a0, OFF_SE_TYPE
    li a1, SS_COMP
    call pm_scmp
    bnez a0, Lsp_lc
    mv s8, s9
    j Lsp_lc
Lsp_lc_d:
    beqz s8, Lsp_em
    ld s9, -8(s8)
    mv a0, s4
    ld a1, OFF_SE_SUMMARY(s9)
    call pm_msg_user
    addi s4, s4, SZ_PM_MSG
    lbu t0, OFF_SE_FKEPT(s9)
    beqz t0, Lsp_lc_e
Lsp_fk:
    bgeu s7, s6, Lsp_lc_e
    ld a0, 0(s7)
    addi s7, s7, 8
    addi a1, s9, OFF_SE_FKEPT
    call strcmp
    bnez a0, Lsp_fk
    addi s8, s7, -8
Lsp_lc_e:
    mv s7, s8
Lsp_em:
    bgeu s7, s6, Lsp_d
    ld s1, 0(s7)
    addi s7, s7, 8
    lbu t0, OFF_SE_HAS_MSG(s1)
    beqz t0, Lsp_em
    li s10, 0
    mv s8, s7
Lsp_ed:
    bgeu s8, s6, Lsp_ed_d
    ld s9, 0(s8)
    addi s8, s8, 8
    addi a0, s9, OFF_SE_TYPE
    li a1, SS_CEDIT
    call pm_scmp
    bnez a0, Lsp_ed
    addi a0, s9, OFF_SE_TARGET
    mv a1, s1
    call strcmp
    bnez a0, Lsp_ed
    lbu t0, OFF_SE_OMIT(s9)
    ld s10, OFF_SE_REPL(s9)
    beqz t0, Lsp_ed
    li s10, 1
    j Lsp_ed
Lsp_ed_d:
    li t0, 1
    beq s10, t0, Lsp_em
    mv a0, s4
    addi a1, s1, OFF_SE_MSG
    call pm_msg_clone
    beqz s10, Lsp_inc
    ld a0, OFF_MSG_TEXT(s4)
    call free
    mv a0, s10
    call strdup
    mv s1, a0
    mv a0, s10
    call strlen
    sd s1, OFF_MSG_TEXT(s4)
    sd a0, OFF_MSG_TEXT_LEN(s4)
Lsp_inc:
    addi s4, s4, SZ_PM_MSG
    j Lsp_em
Lsp_d:
    mv a0, s5
    call free
    sd s3, 0(s2)
    sub a0, s4, s3
    li t0, SZ_PM_MSG
    divu a0, a0, t0
    tail pm_ep_28

.globl pm_estimate_tokens_msg
.p2align 2
pm_estimate_tokens_msg:
    bnez a0, Letm_g
    ret
Letm_g:
    mv t0, ra
    call pm_pro_22m
    ld s2, OFF_MSG_TEXT_LEN(s1)
    ld s3, OFF_MSG_TC_CNT(s1)
    ld s4, OFF_MSG_TCS(s1)
Letm_l:
    beqz s3, Letm_d
    ld t0, OFF_TC_ARGS_LEN(s4)
    add s2, s2, t0
    ld a0, OFF_TC_NAME(s4)
    beqz a0, Letm_n
    call strlen
    add s2, s2, a0
Letm_n:
    addi s4, s4, SZ_PM_TOOL_CALL
    addi s3, s3, -1
    j Letm_l
Letm_d:
    addi a0, s2, 3
    srli a0, a0, 2
    tail pm_ep_22

.globl pm_estimate_context_tokens
.p2align 2
pm_estimate_context_tokens:
    mv t0, ra
    call pm_pro_22m
    mv s3, s2
    li s4, 0
Lect_b:
    beqz s3, Lect_s
    addi s3, s3, -1
    li t0, SZ_PM_MSG
    mul t0, s3, t0
    add t0, s1, t0
    lwu t1, OFF_MSG_ROLE(t0)
    li t2, 2
    bne t1, t2, Lect_b
    lwu t1, OFF_MSG_STOP(t0)
    addi t1, t1, -3
    li t2, 2
    bltu t1, t2, Lect_b
    ld s4, (OFF_MSG_USAGE + OFF_USG_TOT)(t0)
    bnez s4, Lect_t
    ld t1, (OFF_MSG_USAGE + OFF_USG_IN)(t0)
    ld t2, (OFF_MSG_USAGE + OFF_USG_OUT)(t0)
    ld t3, (OFF_MSG_USAGE + OFF_USG_CR)(t0)
    ld t4, (OFF_MSG_USAGE + OFF_USG_CW)(t0)
    add t1, t1, t2
    add t3, t3, t4
    add s4, t1, t3
    beqz s4, Lect_b
Lect_t:
    addi s3, s3, 1
Lect_s:
    bgeu s3, s2, Lect_d
    li t0, SZ_PM_MSG
    mul t0, s3, t0
    add a0, s1, t0
    call pm_estimate_tokens_msg
    add s4, s4, a0
    addi s3, s3, 1
    j Lect_s
Lect_d:
    mv a0, s4
    tail pm_ep_22

.bss
.p2align 3
l_g_id_seq:
    .zero 8

.section .note.GNU-stack,"",@progbits

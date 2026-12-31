.include "pm_asm_abi_linux_riscv64.inc"
.include "pm_common_defs.inc"

.equ OFF_GCTX_PAT, 0
.equ OFF_GCTX_GLOB, 8
.equ OFF_GCTX_PAT_LEN, 16
.equ OFF_GCTX_CONTEXT, 24
.equ OFF_GCTX_LIMIT, 32
.equ OFF_GCTX_MATCHES, 40
.equ OFF_GCTX_ICASE, 48
.equ OFF_GCTX_LITERAL, 49
.equ OFF_GCTX_HAS_RE, 50
.equ OFF_GCTX_LIM_HIT, 51
.equ OFF_GCTX_LTRUNC, 52
.equ OFF_GCTX_METAL, 53
.equ OFF_GCTX_RE, 56
.equ OFF_GCTX_PAT_LO, 120
.equ OFF_GCTX_OUT, 128
.equ OFF_GCTX_SIG, 152
.equ SZ_GCTX, 160

.text

.p2align 2
l_str_or_ts:
    beqz a0, Lsot_ts
    lbu t0, 0(a0)
    bnez t0, Lsot_ret
Lsot_ts:
    mv a0, a1
    tail pm_sp
Lsot_ret:
    ret

.p2align 2
l_ts_err:
    addi sp, sp, -16
    sd ra, 8(sp)
    call pm_sp
    mv a1, a0
    mv a0, s1
    ld ra, 8(sp)
    addi sp, sp, 16
    tail pm_tool_result_err

.p2align 2
l_join_opt_slash:
    addi sp, sp, -16
    sd ra, 8(sp)
    sd a0, 0(sp)
    li a0, TS_EMPTY
    beqz a4, Ljos_sp
    li a0, TS_SLASH
Ljos_sp:
    call pm_sp
    mv a4, a0
    ld a0, 0(sp)
    ld ra, 8(sp)
    addi sp, sp, 16
    li a2, TS_PCT_SSS
    tail pm_snpr_id

.p2align 2
l_free_mask_zero:
    mv t0, ra
    call pm_pro_22m
    li s4, 0
    slli s2, s2, 32
    srli s2, s2, 32
Lfmz_lp:
    beqz s2, Lfmz_z
    andi t0, s2, 1
    beqz t0, Lfmz_nx
    slli t0, s4, 3
    add t0, s1, t0
    ld a0, 0(t0)
    call free
Lfmz_nx:
    srli s2, s2, 1
    addi s4, s4, 1
    j Lfmz_lp
Lfmz_z:
    mv a0, s1
    mv a1, s3
    call pm_zero
    tail pm_ep_22

.p2align 2
l_chk_aborted:
    beqz a0, Lca_no
    lbu t0, 0(a0)
    fence r, rw
    beqz t0, Lca_no
    mv t0, ra
    call pm_pro_20
    li a0, TS_OP_ABORTED
    call l_ts_err
    tail pm_ep_20_1
Lca_no:
    li a0, 0
    ret

.p2align 2
l_ok_from_buf:
    mv t0, ra
    call pm_pro_20
    mv s2, a0
    mv a0, s1
    ld a1, OFF_BUF_DATA(s2)
    ld a2, OFF_BUF_LEN(s2)
    call pm_tool_result_ok
    mv a0, s2
    call pm_buf_free
    tail pm_ep_20

.p2align 2
l_errf2:
    li a5, 1
    j l_res_fmt

.p2align 2
l_ok_fmt:
    li a5, 0
l_res_fmt:
    mv t0, ra
    call pm_pro_20
    addi sp, sp, -512
    mv s2, a5
    mv a4, a2
    mv a3, a1
    mv a2, a0
    mv a0, sp
    li a1, 512
    call pm_snpr_id
    sext.w a2, a0
    bgtz a2, Lrf_lenok
    li a2, 0
Lrf_lenok:
    mv a0, s1
    mv a1, sp
    bnez s2, Lrf_err
    call pm_tool_result_ok
    tail pm_ep_20
Lrf_err:
    call pm_tool_result_err
    tail pm_ep_20

.p2align 2
l_is_dir_entry:
    lbu t0, OFF_DIRENT_TYPE(a0)
    li t1, SYS_DT_DIR
    beq t0, t1, Lide_yes
    li t1, SYS_DT_REG
    beq t0, t1, Lide_no
    mv t0, ra
    call pm_pro_20
    addi sp, sp, -128
    mv a0, a1
    mv a1, sp
    bnez a2, Lide_ls
    call stat
    j Lide_chk
Lide_ls:
    call lstat
Lide_chk:
    bnez a0, Lide_neg
    lwu t0, OFF_STAT_MODE(sp)
    li t1, SYS_S_IFMT
    and t0, t0, t1
    li t1, SYS_S_IFDIR
    xor t0, t0, t1
    seqz a0, t0
    tail pm_ep_20
Lide_neg:
    tail pm_ep_20_m1
Lide_yes:
    li a0, 1
    ret
Lide_no:
    li a0, 0
    ret

.p2align 2
l_buf_app_nl:
    mv t0, ra
    call pm_pro_20
    mv s1, a0
    call pm_buf_append
    mv a0, s1
    li a1, 10
    call pm_buf_append_char
    tail pm_ep_20

.p2align 2
l_sep_dot:
    beqz a1, Lsd_r
    li a1, TS_DOT_SP
    tail pm_bcs
Lsd_r:
    ret

.p2align 2
l_err_errno:
    mv t0, ra
    call pm_pro_22
    mv s2, a0
    mv s3, a1
    sext.w s4, a2
    bnez s4, Lere_have
    call __errno_location
    lw s4, 0(a0)
Lere_have:
    mv a0, s4
    call strerror
    mv a2, a0
    mv a1, s3
    bnez s3, Lere_emit
    mv a1, a0
Lere_emit:
    mv a0, s2
    call l_errf2
    tail pm_ep_22

.p2align 2
l_fmtdup3:
    mv t0, ra
    call pm_pro_20
    addi sp, sp, -320
    mv a5, a3
    mv a4, a2
    mv a3, a1
    mv a2, a0
    mv a0, sp
    li a1, 320
    call pm_snpr_id
    mv a0, sp
    call strdup
    tail pm_ep_20

.p2align 2
l_set_eres_err:
    mv t0, ra
    call pm_pro_20
    call l_fmtdup3
    sd a0, OFF_ERES_ERR(s1)
    tail pm_ep_20

.globl pm_trunc_free
.p2align 2
pm_trunc_free:
    li a1, 1
    li a2, SZ_PM_TRUNC
    j l_free_mask_zero

.globl pm_format_size
.p2align 2
pm_format_size:
    addi sp, sp, -16
    sd ra, 8(sp)
    call pm_str_ensure
    li t0, 1024
    bgeu a0, t0, Lfs_large
    mv a3, a0
    mv a0, a1
    mv a1, a2
    li a2, TS_PCT_ZUB
    j Lfs_call
Lfs_large:
    fcvt.d.lu fa0, a0
    li t1, 0x100000
    bltu a0, t1, Lfs_kb
    fcvt.d.wu fa1, t1
    li a0, TS_MB
    j Lfs_div
Lfs_kb:
    fcvt.d.wu fa1, t0
    li a0, TS_KB
Lfs_div:
    fdiv.d fa0, fa0, fa1
    fmv.x.d a3, fa0
    call pm_sp
    mv a4, a0
    mv a0, a1
    mv a1, a2
    li a2, TS_PCT_1FS
Lfs_call:
    call pm_snpr_id
    ld ra, 8(sp)
    addi sp, sp, 16
    ret

.p2align 2
l_count_lines_in:
    beqz a1, Lcli_zero
    mv t0, ra
    call pm_pro_20m
    li a2, 10
    call pm_neon_count_byte
    addi t0, s2, -1
    add t0, s1, t0
    lbu t1, 0(t0)
    li t2, 10
    beq t1, t2, Lcli_ret
    addi a0, a0, 1
Lcli_ret:
    tail pm_ep_20
Lcli_zero:
    li a0, 0
    ret

.p2align 2
l_split_lines:
    bnez a1, Lsl_nonempty
    sd zero, 0(a2)
    li a0, 0
    ret
Lsl_nonempty:
    mv t0, ra
    call pm_pro_26m
    li a2, 10
    call pm_neon_count_byte
    addi a0, a0, 1
    slli a0, a0, 4
    call malloc
    mv s4, a0
    li s5, 0
    li s6, 0
Lsl_loop:
    bgtu s6, s2, Lsl_done
    add a0, s1, s6
    sub a1, s2, s6
    li a2, 10
    call pm_neon_memchr
    mv s7, a0
    mv s8, s2
    beqz s7, Lsl_endok
    sub s8, s7, s1
Lsl_endok:
    add t0, s1, s6
    sub t1, s8, s6
    slli t2, s5, 4
    add t2, s4, t2
    sd t0, 0(t2)
    sd t1, 8(t2)
    addi s5, s5, 1
    beqz s7, Lsl_done
    addi s6, s8, 1
    bne s6, s2, Lsl_loop
Lsl_done:
    sd s5, 0(s3)
    mv a0, s4
    tail pm_ep_26

.p2align 2
l_trunc_init:
    mv t0, ra
    call pm_pro_24s
    call pm_str_ensure
    bnez s2, Lti_hp
    li a0, TS_EMPTY
    call pm_sp
    mv s2, a0
Lti_hp:
    mv a0, s1
    li a1, SZ_PM_TRUNC
    call pm_zero
    sd s4, OFF_TR_MAX_LINES(s1)
    sd s5, OFF_TR_MAX_BYTES(s1)
    sd s3, OFF_TR_TOT_BYTES(s1)
    mv a0, s2
    mv a1, s3
    call l_count_lines_in
    mv s6, a0
    sd s6, OFF_TR_TOT_LINES(s1)
    bgtu s6, s4, Lti_need
    bgtu s3, s5, Lti_need
    mv a0, s2
    mv a1, s3
    call strndup
    sd a0, OFF_TR_CONTENT(s1)
    sd s3, OFF_TR_LEN(s1)
    sd s3, OFF_TR_OUT_BYTES(s1)
    sd s6, OFF_TR_OUT_LINES(s1)
    tail pm_ep_24_0
Lti_need:
    mv a0, s2
    tail pm_ep_24

.p2align 2
l_trunc_finish:
    mv t0, ra
    call pm_pro_24
    mv s2, a1
    sext.w s3, a2
    mv s4, a3
    andi s5, a4, 0xff
    call strndup
    sd a0, OFF_TR_CONTENT(s1)
    sd s2, OFF_TR_LEN(s1)
    sd s2, OFF_TR_OUT_BYTES(s1)
    li t0, 1
    sb t0, OFF_TR_TRUNCATED(s1)
    sw s3, OFF_TR_BY(s1)
    sd s4, OFF_TR_OUT_LINES(s1)
    sb s5, OFF_TR_PARTIAL(s1)
    tail pm_ep_24

.globl pm_truncate_head
.p2align 2
pm_truncate_head:
    mv t0, ra
    call pm_pro_28s
    call l_trunc_init
    mv s2, a0
    beqz s2, Lth_ret
    mv a0, s2
    mv a1, s3
    li a2, 10
    call pm_neon_memchr
    mv t0, s3
    beqz a0, Lth_fl_ok
    sub t0, a0, s2
Lth_fl_ok:
    bleu t0, s5, Lth_scan_init
    li a0, TS_EMPTY
    call pm_sp
    li a1, 0
    li a2, 2
    li a3, 0
    li a4, 0
    call l_trunc_finish
    li t0, 1
    sb t0, OFF_TR_FIRST_EXC(s1)
    j Lth_ret
Lth_scan_init:
    li s6, 0
    li s7, 0
    li s8, 0
    li s9, 1
Lth_scan:
    bgeu s6, s3, Lth_scan_done
    bgeu s8, s4, Lth_scan_done
    add a0, s2, s6
    sub a1, s3, s6
    li a2, 10
    call pm_neon_memchr
    mv t0, s3
    beqz a0, Lth_end_ok
    sub t0, a0, s2
Lth_end_ok:
    bleu t0, s5, Lth_take
    li s9, 2
    j Lth_scan_done
Lth_take:
    mv s7, t0
    addi s8, s8, 1
    beqz a0, Lth_scan_done
    addi s6, t0, 1
    j Lth_scan
Lth_scan_done:
    mv a0, s2
    mv a1, s7
    mv a2, s9
    mv a3, s8
    li a4, 0
    call l_trunc_finish
Lth_ret:
    tail pm_ep_28

.globl pm_truncate_tail
.p2align 2
pm_truncate_tail:
    mv t0, ra
    call pm_pro_28s
    call l_trunc_init
    mv s2, a0
    beqz s2, Ltt_ret
    mv t0, s3
    mv s6, s3
    li s7, 0
    li s8, 1
    li s9, 0
    beqz t0, Ltt_loop
    addi t1, t0, -1
    add t2, s2, t1
    lbu t3, 0(t2)
    li t4, 10
    bne t3, t4, Ltt_loop
    mv t0, t1
Ltt_loop:
    bgeu s7, s4, Ltt_done
    mv t1, t0
Ltt_find_ls:
    beqz t1, Ltt_got_ls
    addi t2, t1, -1
    add t3, s2, t2
    lbu t3, 0(t3)
    li t4, 10
    beq t3, t4, Ltt_got_ls
    mv t1, t2
    j Ltt_find_ls
Ltt_got_ls:
    sub t2, s3, t1
    bleu t2, s5, Ltt_accept
    li s8, 2
    bnez s7, Ltt_done
    beqz s5, Ltt_done
    li t3, 0
    bleu s3, s5, Ltt_utf8
    sub t3, s3, s5
Ltt_utf8:
    bgeu t3, s3, Ltt_utf8_done
    add t4, s2, t3
    lbu t4, 0(t4)
    andi t4, t4, 0xC0
    li t5, 0x80
    bne t4, t5, Ltt_utf8_done
    addi t3, t3, 1
    j Ltt_utf8
Ltt_utf8_done:
    mv s6, t3
    li s7, 1
    li s9, 1
    j Ltt_done
Ltt_accept:
    mv s6, t1
    addi s7, s7, 1
    beqz t1, Ltt_done
    addi t0, t1, -1
    j Ltt_loop
Ltt_done:
    add a0, s2, s6
    sub a1, s3, s6
    mv a2, s8
    mv a3, s7
    mv a4, s9
    call l_trunc_finish
Ltt_ret:
    tail pm_ep_28

.globl pm_truncate_line
.p2align 2
pm_truncate_line:
    bgtu a1, a2, Ltl_cut
    beqz a3, Ltl_fit_dup
    sb zero, 0(a3)
Ltl_fit_dup:
    tail strndup
Ltl_cut:
    mv t0, ra
    call pm_pro_22m
    call pm_str_ensure
    addi sp, sp, -32
Ltl_utf8:
    beqz s3, Ltl_utf8_done
    add t0, s1, s3
    lbu t0, 0(t0)
    andi t0, t0, 0xC0
    li t1, 0x80
    bne t0, t1, Ltl_utf8_done
    addi s3, s3, -1
    j Ltl_utf8
Ltl_utf8_done:
    mv a0, sp
    addi a1, s3, 20
    call pm_buf_init
    mv a0, sp
    mv a1, s1
    mv a2, s3
    call pm_buf_append
    mv a0, sp
    li a1, TS_TRUNC_SFX
    call pm_bcs
    beqz s4, Ltl_no_flag
    li t0, 1
    sb t0, 0(s4)
Ltl_no_flag:
    ld a0, OFF_BUF_DATA(sp)
    tail pm_ep_22

.globl pm_tool_result_free
.p2align 2
pm_tool_result_free:
    li a1, 0x1d
    li a2, SZ_PM_TOOL_RES
    j l_free_mask_zero

.globl pm_tool_result_ok
.p2align 2
pm_tool_result_ok:
    mv t0, ra
    call pm_pro_24s
    call pm_str_ensure
    mv a0, s1
    li a1, SZ_PM_TOOL_RES
    call pm_zero
    bnez s2, Ltro_has_txt
    li a0, TS_EMPTY
    call pm_sp
    mv s2, a0
Ltro_has_txt:
    mv a0, s2
    mv a1, s3
    call strndup
    sd a0, OFF_TRES_TEXT(s1)
    sd s3, OFF_TRES_TEXT_LEN(s1)
    tail pm_ep_24

.globl pm_tool_result_err
.p2align 2
pm_tool_result_err:
    mv t0, ra
    call pm_pro_24s
    call pm_str_ensure
    bnez s2, Ltre_has_msg
    li a0, TS_TOOL_ERR
    call pm_sp
    mv s2, a0
Ltre_has_msg:
    mv a0, s2
    call strlen
    mv a2, a0
    mv a0, s1
    mv a1, s2
    call pm_tool_result_ok
    li t0, 1
    sb t0, OFF_TRES_IS_ERR(s1)
    tail pm_ep_24

.p2align 2
l_resolve_path:
    mv t0, ra
    call pm_pro_22m
    li a1, TS_DOT
    call l_str_or_ts
    mv s1, a0
    beqz s2, Lrp_use_base
    lbu t0, 0(s2)
    beqz t0, Lrp_use_base
    li t1, 46
    bne t0, t1, Lrp_chk_at
    lbu t1, 1(s2)
    beqz t1, Lrp_use_base
Lrp_chk_at:
    li t1, 64
    bne t0, t1, Lrp_chk_sl
    addi s2, s2, 1
    lbu t0, 0(s2)
Lrp_chk_sl:
    li t1, 47
    bne t0, t1, Lrp_chk_tilde
    li a2, TS_PCT_S
    mv a3, s2
    j Lrp_fmt
Lrp_chk_tilde:
    li t1, 126
    bne t0, t1, Lrp_join
    lbu t1, 1(s2)
    beqz t1, Lrp_home
    li t2, 47
    bne t1, t2, Lrp_join
Lrp_home:
    li a0, TS_HOME
    call pm_senv
    beqz a0, Lrp_join
    mv a3, a0
    li a2, TS_PCT_SS
    addi a4, s2, 1
    j Lrp_fmt
Lrp_join:
    li a2, TS_PCT_S_SL_S
    mv a3, s1
    mv a4, s2
    j Lrp_fmt
Lrp_use_base:
    li a2, TS_PCT_S
    mv a3, s1
Lrp_fmt:
    mv a0, s3
    mv a1, s4
    call pm_snpr_id
    tail pm_ep_22

.p2align 2
l_detect_image_mime:
    mv t0, ra
    call pm_pro_26m
    call pm_str_base
    li t0, TS_IMG_SIGS
    add s3, a0, t0
    li t0, TS_IMG_MIMES
    add s4, a0, t0
    li t0, TS_IMG_OFFS
    add s5, a0, t0
    li s6, 0
Ldim_loop:
    li t0, 6
    bgeu s6, t0, Ldim_none
    mv a0, s3
    call strlen
    mv s7, a0
    add t0, s5, s6
    lbu s8, 0(t0)
    add t0, s8, s7
    bltu s2, t0, Ldim_next
    add a0, s1, s8
    mv a1, s3
    mv a2, s7
    call memcmp
    bnez a0, Ldim_next
    li t0, 4
    bne s6, t0, Ldim_hit
    li a1, TS_RIFF
    call pm_sp1
    mv a0, s1
    li a2, 4
    call memcmp
    bnez a0, Ldim_next
Ldim_hit:
    mv a0, s4
    tail pm_ep_26
Ldim_next:
    add s3, s3, s7
    addi s3, s3, 1
    mv a0, s4
    call pm_cstr_next
    mv s4, a0
    addi s6, s6, 1
    j Ldim_loop
Ldim_none:
    tail pm_ep_26_0

.p2align 2
l_read_whole_file:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -144
    mv s8, s3
    li s6, 0
    li s4, 0
    mv a0, s1
    li a1, SYS_O_RDONLY
    call open
    sext.w s3, a0
    bltz s3, Lrwf_errno
    mv a0, s3
    mv a1, sp
    call fstat
    bnez a0, Lrwf_errno
    ld s5, OFF_STAT_SIZE(sp)
    bgtz s5, Lrwf_szok
    li s5, 4096
Lrwf_szok:
    addi a0, s5, 1
    call malloc
    mv s6, a0
    beqz s6, Lrwf_oom
    li s7, 0
Lrwf_loop:
    bne s7, s5, Lrwf_read
    slli s5, s5, 1
    mv a0, s6
    addi a1, s5, 1
    call realloc
    beqz a0, Lrwf_oom
    mv s6, a0
Lrwf_read:
    mv a0, s3
    add a1, s6, s7
    sub a2, s5, s7
    call read
    bltz a0, Lrwf_rerr
    beqz a0, Lrwf_eof
    add s7, s7, a0
    j Lrwf_loop
Lrwf_rerr:
    call __errno_location
    lw s4, 0(a0)
    li t0, SYS_EINTR
    beq s4, t0, Lrwf_loop
    j Lrwf_fail
Lrwf_eof:
    mv a0, s3
    call close
    add t0, s6, s7
    sb zero, 0(t0)
    sd s7, 0(s2)
    beqz s8, Lrwf_ret_ok
    sw zero, 0(s8)
Lrwf_ret_ok:
    mv a0, s6
    tail pm_ep_26
Lrwf_oom:
    li s4, SYS_ENOMEM
    j Lrwf_fail
Lrwf_errno:
    call __errno_location
    lw s4, 0(a0)
Lrwf_fail:
    bltz s3, Lrwf_noclose
    mv a0, s3
    call close
Lrwf_noclose:
    mv a0, s6
    call free
    beqz s8, Lrwf_null
    sw s4, 0(s8)
Lrwf_null:
    tail pm_ep_26_0

.p2align 2
l_write_whole_file:
    mv t0, ra
    call pm_pro_24m
    mv s5, a4
    mv a0, s1
    mv a1, s2
    li a2, 0x1a4
    call open
    sext.w s6, a0
    bltz s6, Lwwf_open_err
    mv a0, s6
    mv a1, s3
    mv a2, s4
    call pm_write_all
    sext.w s3, a0
    mv a0, s6
    call close
    beqz s3, Lwwf_ok
    beqz s5, Lwwf_ret_m1
    sw s3, 0(s5)
    j Lwwf_ret_m1
Lwwf_open_err:
    beqz s5, Lwwf_ret_m1
    call __errno_location
    lw t0, 0(a0)
    sw t0, 0(s5)
Lwwf_ret_m1:
    tail pm_ep_24_m1
Lwwf_ok:
    tail pm_ep_24_0

.p2align 2
l_find_nth_nl:
    mv t0, ra
    call pm_pro_26m
    sext.w s5, a4
    li s6, 0
Lfnn_loop:
    bge s6, s4, Lfnn_done
    bgeu s3, s2, Lfnn_done
    add a0, s1, s3
    sub a1, s2, s3
    li a2, 10
    call pm_neon_memchr
    beqz a0, Lfnn_ret_len
    sub s3, a0, s1
    bnez s5, Lfnn_inc
    addi t0, s6, 1
    bge t0, s4, Lfnn_next
Lfnn_inc:
    addi s3, s3, 1
Lfnn_next:
    addi s6, s6, 1
    j Lfnn_loop
Lfnn_ret_len:
    mv a0, s2
    tail pm_ep_26
Lfnn_done:
    mv a0, s3
    tail pm_ep_26

.globl pm_exec_read
.p2align 2
pm_exec_read:
    mv t0, ra
    call pm_pro_28s
    call pm_str_ensure
    addi sp, sp, -800
    sb a5, 768(sp)
    sb a6, 769(sp)
    sd s4, 776(sp)
    sd s5, 784(sp)
    mv s4, s2
    mv s2, s3
    mv s3, a7
    mv a0, s3
    call l_chk_aborted
    bnez a0, Ler_ret
    mv a0, s4
    mv a1, s2
    mv a2, sp
    li a3, 512
    call l_resolve_path
    sd zero, 704(sp)
    sw zero, 712(sp)
    mv a0, sp
    addi a1, sp, 704
    addi a2, sp, 712
    call l_read_whole_file
    mv s4, a0
    bnez s4, Ler_got_raw
    li a0, TS_ENOENT_OPEN
    mv a1, sp
    lw a2, 712(sp)
    call l_err_errno
    j Ler_ret
Ler_got_raw:
    mv a0, s3
    call l_chk_aborted
    beqz a0, Ler_not_ab1
    mv a0, s4
    call free
    j Ler_ret
Ler_not_ab1:
    ld s5, 704(sp)
    mv a0, s4
    mv a1, s5
    call l_detect_image_mime
    beqz a0, Ler_text
    mv s6, a0
    mv a0, s4
    call free
    li a0, TS_READ_IMG
    mv a1, s2
    mv a2, s6
    call l_ok_fmt
    li t0, 1
    sb t0, OFF_TRES_IS_IMG(s1)
    addi a0, s1, OFF_TRES_IMG_MIME
    mv a1, s6
    li a2, 31
    call pm_strcpy_n
    j Ler_ret
Ler_text:
    mv a0, s4
    mv a1, s5
    li a2, 10
    call pm_neon_count_byte
    addi s8, a0, 1
    lbu t0, 768(sp)
    ld t1, 776(sp)
    li s9, 0
    beqz t0, Ler_sl_ok
    blez t1, Ler_sl_ok
    addi s9, t1, -1
Ler_sl_ok:
    bltu s9, s8, Ler_sl_in
    mv a0, s4
    call free
    li a0, TS_OFF_OOB
    ld a1, 776(sp)
    mv a2, s8
    call l_errf2
    j Ler_ret
Ler_sl_in:
    mv a0, s4
    mv a1, s5
    li a2, 0
    mv a3, s9
    li a4, 1
    call l_find_nth_nl
    mv s6, a0
    sub s10, s8, s9
    mv s7, s5
    lbu t0, 769(sp)
    beqz t0, Ler_no_lim
    ld t1, 784(sp)
    bltz t1, Ler_no_lim
    add t2, s9, t1
    bgeu t2, s8, Ler_no_lim
    mv s10, t1
    mv a0, s4
    mv a1, s5
    mv a2, s6
    mv a3, t1
    li a4, 0
    call l_find_nth_nl
    mv s7, a0
Ler_no_lim:
    add s2, s4, s6
    sub s3, s7, s6
    addi a0, sp, 512
    mv a1, s2
    mv a2, s3
    li a3, PM_DEFAULT_MAX_LINES_V
    li a4, PM_DEFAULT_MAX_BYTES_V
    call pm_truncate_head
    sd zero, 760(sp)
    lbu t0, (512 + OFF_TR_FIRST_EXC)(sp)
    beqz t0, Ler_free_raw
    mv a0, s2
    mv a1, s3
    li a2, 10
    call pm_neon_memchr
    mv t0, s3
    beqz a0, Ler_fl_st
    sub t0, a0, s2
Ler_fl_st:
    sd t0, 760(sp)
Ler_free_raw:
    mv a0, s4
    call free
    addi s6, s9, 1
    addi a0, sp, 592
    ld a1, (512 + OFF_TR_LEN)(sp)
    addi a1, a1, 128
    call pm_buf_init
    li a0, PM_DEFAULT_MAX_BYTES_V
    addi a1, sp, 640
    li a2, 24
    call pm_format_size
    lbu t0, (512 + OFF_TR_FIRST_EXC)(sp)
    beqz t0, Ler_norm_out
    ld a0, 760(sp)
    addi a1, sp, 616
    li a2, 24
    call pm_format_size
    addi a0, sp, 592
    li a1, TS_LINE_EXC
    mv a2, s6
    addi a3, sp, 616
    addi a4, sp, 640
    call pm_buf_fmt_id
    j Ler_make_res
Ler_norm_out:
    addi a0, sp, 592
    ld a1, (512 + OFF_TR_CONTENT)(sp)
    ld a2, (512 + OFF_TR_LEN)(sp)
    call pm_buf_append
    lbu t0, (512 + OFF_TR_TRUNCATED)(sp)
    beqz t0, Ler_chk_more
    ld t0, (512 + OFF_TR_OUT_LINES)(sp)
    add s7, s6, t0
    addi s7, s7, -1
    sb zero, 664(sp)
    lw t0, (512 + OFF_TR_BY)(sp)
    li t1, 1
    beq t0, t1, Ler_show_fmt
    addi a0, sp, 664
    li a1, 36
    li a2, TS_LIM_TAG
    addi a3, sp, 640
    call pm_snpr_id
Ler_show_fmt:
    addi a0, sp, 592
    li a1, TS_SHOWING
    mv a2, s6
    mv a3, s7
    mv a4, s8
    addi a5, sp, 664
    addi a6, s7, 1
    call pm_buf_fmt_id
    j Ler_make_res
Ler_chk_more:
    lbu t0, 769(sp)
    beqz t0, Ler_make_res
    add t0, s9, s10
    bgeu t0, s8, Ler_make_res
    addi a3, t0, 1
    sub a2, s8, t0
    addi a0, sp, 592
    li a1, TS_MORE_LINES
    call pm_buf_fmt_id
Ler_make_res:
    addi a0, sp, 592
    call l_ok_from_buf
    lbu t0, (512 + OFF_TR_TRUNCATED)(sp)
    beqz t0, Ler_cleanup
    lw t0, (512 + OFF_TR_BY)(sp)
    li t1, 1
    li a1, TS_LINES
    beq t0, t1, Ler_det_sp
    li a1, TS_BYTES
Ler_det_sp:
    call pm_sp1
    li a0, TS_DETAILS_JSON
    mv a2, s8
    ld a3, (512 + OFF_TR_OUT_LINES)(sp)
    call l_fmtdup3
    sd a0, OFF_TRES_DETAILS(s1)
Ler_cleanup:
    addi a0, sp, 512
    call pm_trunc_free
Ler_ret:
    tail pm_ep_28

.p2align 2
l_mkdir_p:
    mv t0, ra
    call pm_pro_20m
    lbu t0, 0(s1)
    beqz t0, Lmp_final
    addi s2, s1, 1
Lmp_loop:
    lbu t0, 0(s2)
    beqz t0, Lmp_final
    li t1, 47
    bne t0, t1, Lmp_next
    sb zero, 0(s2)
    mv a0, s1
    li a1, 0x1ed
    call mkdir
    beqz a0, Lmp_restore
    call __errno_location
    lw t0, 0(a0)
    li t1, SYS_EEXIST
    beq t0, t1, Lmp_restore
    li t0, 47
    sb t0, 0(s2)
    tail pm_ep_20_m1
Lmp_restore:
    li t0, 47
    sb t0, 0(s2)
Lmp_next:
    addi s2, s2, 1
    j Lmp_loop
Lmp_final:
    mv a0, s1
    li a1, 0x1ed
    call mkdir
    beqz a0, Lmp_ok
    call __errno_location
    lw t0, 0(a0)
    li t1, SYS_EEXIST
    beq t0, t1, Lmp_ok
    tail pm_ep_20_m1
Lmp_ok:
    tail pm_ep_20_0

.globl pm_exec_write
.p2align 2
pm_exec_write:
    mv t0, ra
    call pm_pro_24s
    call pm_str_ensure
    addi sp, sp, -528
    mv a0, a5
    call l_chk_aborted
    bnez a0, Lew_ret
    mv a0, s2
    mv a1, s3
    mv a2, sp
    li a3, 512
    call l_resolve_path
    mv a0, sp
    li a1, 47
    call strrchr
    mv s6, a0
    beqz s6, Lew_write
    bleu s6, sp, Lew_write
    sb zero, 0(s6)
    mv a0, sp
    call l_mkdir_p
    beqz a0, Lew_mkdir_ok
    li a0, TS_MKDIR_ERR
    mv a1, sp
    li a2, 0
    call l_err_errno
    j Lew_ret
Lew_mkdir_ok:
    li t0, 47
    sb t0, 0(s6)
Lew_write:
    sw zero, 512(sp)
    mv a0, sp
    li a1, (SYS_O_WRONLY | SYS_O_CREAT | SYS_O_TRUNC)
    mv a2, s4
    mv a3, s5
    addi a4, sp, 512
    call l_write_whole_file
    beqz a0, Lew_ok
    li a0, TS_WRITE_ERR
    mv a1, sp
    lw a2, 512(sp)
    call l_err_errno
    j Lew_ret
Lew_ok:
    li a0, TS_WROTE_OK
    mv a1, s3
    call l_ok_fmt
Lew_ret:
    tail pm_ep_24

.p2align 2
l_normalize_to_lf:
    mv t0, ra
    call pm_pro_22m
    addi a0, s2, 1
    call malloc
    li t0, 0
    li t1, 0
Lnlf_loop:
    bgeu t0, s2, Lnlf_done
    add t2, s1, t0
    lbu t2, 0(t2)
    li t3, 13
    bne t2, t3, Lnlf_store
    addi t4, t0, 1
    bgeu t4, s2, Lnlf_set_lf
    add t5, s1, t4
    lbu t5, 0(t5)
    li t6, 10
    bne t5, t6, Lnlf_set_lf
    mv t0, t4
Lnlf_set_lf:
    li t2, 10
Lnlf_store:
    add t3, a0, t1
    sb t2, 0(t3)
    addi t1, t1, 1
    addi t0, t0, 1
    j Lnlf_loop
Lnlf_done:
    add t3, a0, t1
    sb zero, 0(t3)
    sd t1, 0(s3)
    tail pm_ep_22

.p2align 2
l_norm_str_field:
    ld t0, 0(a0)
    ld t1, 8(a0)
    mv a2, a1
    mv a1, t1
    mv a0, t0
    bnez a0, Lnsf_go
    addi sp, sp, -16
    sd ra, 8(sp)
    li a0, TS_EMPTY
    call pm_sp
    ld ra, 8(sp)
    addi sp, sp, 16
Lnsf_go:
    tail l_normalize_to_lf

.p2align 2
l_normalize_fuzzy:
    mv t0, ra
    call pm_pro_24m
    addi sp, sp, -32
    li a0, TS_FUZZY_TBL
    call pm_sp
    mv s5, a0
    mv a0, sp
    addi a1, s2, 16
    call pm_buf_init
    li s4, 0
Lnf_loop:
    bgtu s4, s2, Lnf_done
    beq s4, s2, Lnf_eol
    add t0, s1, s4
    lbu s6, 0(t0)
    li t1, 10
    bne s6, t1, Lnf_char
Lnf_eol:
    ld t0, OFF_BUF_DATA(sp)
    ld t1, OFF_BUF_LEN(sp)
Lnf_trim:
    beqz t1, Lnf_trim_done
    addi t2, t1, -1
    add t3, t0, t2
    lbu t3, 0(t3)
    li t4, 32
    beq t3, t4, Lnf_trim_pop
    li t4, 9
    beq t3, t4, Lnf_trim_pop
    li t4, 13
    bne t3, t4, Lnf_trim_done
Lnf_trim_pop:
    mv t1, t2
    j Lnf_trim
Lnf_trim_done:
    sd t1, OFF_BUF_LEN(sp)
    bgeu s4, s2, Lnf_next
    mv a0, sp
    li a1, 10
    call pm_buf_append_char
    j Lnf_next
Lnf_char:
    li t0, 0xC2
    bne s6, t0, Lnf_chk_e3
    addi t0, s4, 1
    bgeu t0, s2, Lnf_emit
    add t1, s1, t0
    lbu t1, 0(t1)
    li t2, 0xA0
    bne t1, t2, Lnf_emit
    li s6, 32
    mv s4, t0
    j Lnf_emit
Lnf_chk_e3:
    addi t0, s4, 2
    bgeu t0, s2, Lnf_emit
    addi t1, s4, 1
    add t2, s1, t1
    lbu t2, 0(t2)
    add t3, s1, t0
    lbu t3, 0(t3)
    li t4, 0
    li a3, 40
Lnf_tbl_loop:
    bgeu t4, a3, Lnf_emit
    add t5, s5, t4
    lbu t6, 0(t5)
    bne s6, t6, Lnf_tbl_next
    lbu t6, 1(t5)
    bne t2, t6, Lnf_tbl_next
    lbu t6, 2(t5)
    bltu t3, t6, Lnf_tbl_next
    lbu t6, 3(t5)
    bgtu t3, t6, Lnf_tbl_next
    lbu s6, 4(t5)
    mv s4, t0
    j Lnf_emit
Lnf_tbl_next:
    addi t4, t4, 5
    j Lnf_tbl_loop
Lnf_emit:
    mv a0, sp
    mv a1, s6
    call pm_buf_append_char
Lnf_next:
    addi s4, s4, 1
    j Lnf_loop
Lnf_done:
    ld a0, OFF_BUF_DATA(sp)
    ld t0, OFF_BUF_LEN(sp)
    add t1, a0, t0
    sb zero, 0(t1)
    sd t0, 0(s3)
    tail pm_ep_24

.p2align 2
l_cmp_matched_edit:
    ld t0, 0(a0)
    ld t1, 0(a1)
    sltu t2, t1, t0
    sltu t3, t0, t1
    subw a0, t2, t3
    ret

.p2align 2
l_emit_seg_lines:
    mv t0, ra
    call pm_pro_28m
    andi s3, s3, 0xff
    mv s5, a4
    mv s6, a5
    li s7, 0
    li s8, 0
Lesl_loop:
    bgeu s8, s6, Lesl_done
    add a0, s5, s8
    sub a1, s6, s8
    li a2, 10
    call pm_neon_memchr
    mv s9, a0
    mv s10, s6
    beqz s9, Lesl_endok
    sub s10, s9, s5
Lesl_endok:
    mv a0, s1
    li a1, TS_DIFF_LN
    mv a2, s3
    add a3, s4, s7
    call pm_buf_fmt_id
    mv a0, s1
    add a1, s5, s8
    sub a2, s10, s8
    call l_buf_app_nl
    mv a0, s2
    mv a1, s3
    call pm_buf_append_char
    mv a0, s2
    add a1, s5, s8
    sub a2, s10, s8
    call l_buf_app_nl
    addi s7, s7, 1
    beqz s9, Lesl_done
    addi s8, s10, 1
    bne s8, s6, Lesl_loop
Lesl_done:
    mv a0, s7
    tail pm_ep_28

.p2align 2
l_gen_edit_diff_patch:
    mv t0, ra
    call pm_pro_28
    addi sp, sp, -144
    mv s4, a0
    mv s1, a1
    mv s2, a2
    mv s3, a3
    sd a4, 96(sp)
    sd a5, 72(sp)
    sd a6, 80(sp)
    sd a7, 88(sp)
    mv a0, sp
    li a1, 2
    li a2, 512
    call pm_buf_init_n
    addi a0, sp, 24
    li a1, TS_PATCH_HDR
    mv a2, s4
    mv a3, s4
    call pm_buf_fmt_id
    sd zero, 104(sp)
    sd zero, 112(sp)
    li s4, 0
Lgedp_loop:
    ld t0, 96(sp)
    bgeu s4, t0, Lgedp_done
    slli t0, s4, 6
    add s5, s3, t0
    ld s6, 0(s5)
    ld s7, 8(s5)
    mv s8, s6
    add s9, s6, s7
Lgedp_ls:
    beqz s8, Lgedp_le
    addi t0, s8, -1
    add t1, s1, t0
    lbu t1, 0(t1)
    li t2, 10
    beq t1, t2, Lgedp_le
    mv s8, t0
    j Lgedp_ls
Lgedp_le:
    bgeu s9, s2, Lgedp_got_bounds
    add t1, s1, s9
    lbu t1, 0(t1)
    li t2, 10
    beq t1, t2, Lgedp_got_bounds
    addi s9, s9, 1
    j Lgedp_le
Lgedp_got_bounds:
    mv a0, s1
    mv a1, s8
    li a2, 10
    call pm_neon_count_byte
    addi t0, a0, 1
    ld t1, 104(sp)
    add t2, t0, t1
    sd t0, 120(sp)
    sd t2, 128(sp)
    lw t3, 112(sp)
    bnez t3, Lgedp_has_fl
    sw t2, 112(sp)
Lgedp_has_fl:
    addi a0, sp, 48
    sub a1, s9, s8
    ld t0, 24(s5)
    add a1, a1, t0
    addi a1, a1, 16
    call pm_buf_init
    addi a0, sp, 48
    add a1, s1, s8
    sub a2, s6, s8
    call pm_buf_append
    addi a0, sp, 48
    ld a1, 40(s5)
    ld a2, 24(s5)
    call pm_buf_append
    addi a0, sp, 48
    add t0, s6, s7
    add a1, s1, t0
    sub a2, s9, t0
    call pm_buf_append
    add a0, s1, s8
    sub a1, s9, s8
    call l_count_lines_in
    sd a0, 136(sp)
    ld a0, (48 + OFF_BUF_DATA)(sp)
    ld a1, (48 + OFF_BUF_LEN)(sp)
    call l_count_lines_in
    mv s10, a0
    beqz s4, Lgedp_no_gap
    mv a0, sp
    li a1, TS_DIFF_GAP
    call pm_bcs
Lgedp_no_gap:
    addi a0, sp, 24
    li a1, TS_HUNK_HDR
    ld a2, 120(sp)
    ld a3, 136(sp)
    ld a4, 128(sp)
    mv a5, s10
    call pm_buf_fmt_id
    mv a0, sp
    addi a1, sp, 24
    li a2, 45
    ld a3, 120(sp)
    add a4, s1, s8
    sub a5, s9, s8
    call l_emit_seg_lines
    mv a0, sp
    addi a1, sp, 24
    li a2, 43
    ld a3, 128(sp)
    ld a4, (48 + OFF_BUF_DATA)(sp)
    ld a5, (48 + OFF_BUF_LEN)(sp)
    call l_emit_seg_lines
    ld t0, 104(sp)
    ld t1, 136(sp)
    sub t2, s10, t1
    add t0, t0, t2
    sd t0, 104(sp)
    addi a0, sp, 48
    call pm_buf_free
    addi s4, s4, 1
    j Lgedp_loop
Lgedp_done:
    ld t0, OFF_BUF_DATA(sp)
    ld t1, OFF_BUF_LEN(sp)
    beqz t1, Lgedp_store
    addi t2, t1, -1
    add t3, t0, t2
    lbu t4, 0(t3)
    li t5, 10
    bne t4, t5, Lgedp_store
    sb zero, 0(t3)
Lgedp_store:
    ld t1, 72(sp)
    sd t0, 0(t1)
    ld t0, (24 + OFF_BUF_DATA)(sp)
    ld t1, 80(sp)
    sd t0, 0(t1)
    lw t0, 112(sp)
    ld t1, 88(sp)
    sw t0, 0(t1)
    tail pm_ep_28

.globl pm_edit_apply_result_free
.p2align 2
pm_edit_apply_result_free:
    li a1, 0x2d
    li a2, SZ_PM_EDIT_RES
    j l_free_mask_zero

.globl pm_apply_edits_text
.p2align 2
pm_apply_edits_text:
    mv t0, ra
    call pm_pro_28
    call pm_str_ensure
    addi sp, sp, -144
    mv s1, a0
    mv s3, a1
    mv s4, a2
    mv s8, a3
    mv s7, a4
    mv s9, a5
    mv a0, s1
    li a1, SZ_PM_EDIT_RES
    call pm_zero
    bnez s7, Laet_nonempty
    li a0, TS_EDITS_EMPTY
    call l_set_eres_err
    j Laet_ret
Laet_nonempty:
    li t0, 0
    li t1, 3
    bltu s4, t1, Laet_bom_set
    lbu t1, 0(s3)
    li t2, 0xEF
    bne t1, t2, Laet_bom_set
    lbu t1, 1(s3)
    li t2, 0xBB
    bne t1, t2, Laet_bom_set
    lbu t1, 2(s3)
    li t2, 0xBF
    bne t1, t2, Laet_bom_set
    li t0, 1
Laet_bom_set:
    sb t0, 112(sp)
    beqz t0, Laet_body_ok
    addi s3, s3, 3
    addi s4, s4, -3
Laet_body_ok:
    li a0, TS_CRLF
    call pm_sp
    mv a2, a0
    mv a0, s3
    mv a1, s4
    li a3, 2
    call pm_neon_find_substr
    slti t0, a0, 0
    xori t0, t0, 1
    sb t0, 113(sp)
    sd zero, 48(sp)
    mv a0, s3
    mv a1, s4
    addi a2, sp, 48
    call l_normalize_to_lf
    mv s10, a0
    sd s10, 96(sp)
    mv a0, s7
    li a1, 64
    call calloc
    mv s2, a0
    sd zero, 104(sp)
    sb zero, 114(sp)
    li s5, 0
Laet_prep:
    bgeu s5, s7, Laet_prep_done
    slli t0, s5, 6
    add s6, s2, t0
    slli t1, s5, 5
    add a0, s8, t1
    addi a1, s6, 16
    call l_norm_str_field
    sd a0, 32(s6)
    slli t1, s5, 5
    add a0, s8, t1
    addi a0, a0, OFF_EOP_NEW
    addi a1, s6, 24
    call l_norm_str_field
    sd a0, 40(s6)
    ld a3, 16(s6)
    bnez a3, Laet_chk_exact
    li a0, TS_OLDTEXT_EMPTY
    mv a1, s9
    call l_set_eres_err
    j Laet_cleanup
Laet_chk_exact:
    mv a0, s10
    ld a1, 48(sp)
    ld a2, 32(s6)
    call pm_neon_find_substr
    bgez a0, Laet_prep_next
    li t0, 1
    sb t0, 114(sp)
Laet_prep_next:
    addi s5, s5, 1
    j Laet_prep
Laet_prep_done:
    mv s3, s10
    ld s4, 48(sp)
    sd s4, 56(sp)
    lbu t0, 114(sp)
    beqz t0, Laet_match_init
    mv a0, s10
    mv a1, s4
    addi a2, sp, 56
    call l_normalize_fuzzy
    sd a0, 104(sp)
    mv s3, a0
    ld s4, 56(sp)
Laet_match_init:
    li s5, 0
Laet_match:
    bgeu s5, s7, Laet_match_done
    slli t0, s5, 6
    add s6, s2, t0
    ld t0, 16(s6)
    sd t0, 64(sp)
    li s8, 0
    ld s10, 32(s6)
    lbu t1, 114(sp)
    beqz t1, Laet_find_first
    mv a0, s10
    mv a1, t0
    addi a2, sp, 64
    call l_normalize_fuzzy
    mv s8, a0
    mv s10, a0
Laet_find_first:
    mv a0, s3
    mv a1, s4
    mv a2, s10
    ld a3, 64(sp)
    call pm_neon_find_substr
    bgez a0, Laet_found_one
    mv a0, s8
    call free
    li a0, TS_NOT_FOUND_EDIT
    mv a1, s5
    mv a2, s9
    call l_set_eres_err
    j Laet_cleanup
Laet_found_one:
    sd a0, 128(sp)
    li t0, 1
    sd t0, 120(sp)
    ld a3, 64(sp)
    beqz a3, Laet_occ_done
    add t0, a0, a3
    sd t0, 72(sp)
Laet_occ_loop:
    ld t0, 72(sp)
    ld a3, 64(sp)
    add t1, t0, a3
    bgtu t1, s4, Laet_occ_done
    add a0, s3, t0
    sub a1, s4, t0
    mv a2, s10
    call pm_neon_find_substr
    bltz a0, Laet_occ_done
    ld t0, 72(sp)
    ld a3, 64(sp)
    add t0, t0, a0
    add t0, t0, a3
    sd t0, 72(sp)
    ld t1, 120(sp)
    addi t1, t1, 1
    sd t1, 120(sp)
    j Laet_occ_loop
Laet_occ_done:
    mv a0, s8
    call free
    ld a1, 120(sp)
    li t0, 1
    bleu a1, t0, Laet_save_match
    li a0, TS_FOUND_OCC
    mv a2, s9
    call l_set_eres_err
    j Laet_cleanup
Laet_save_match:
    ld t0, 128(sp)
    ld t1, 64(sp)
    sd t0, 0(s6)
    sd t1, 8(s6)
    addi s5, s5, 1
    j Laet_match
Laet_match_done:
    mv a0, s2
    mv a1, s7
    li a2, 64
    lla a3, l_cmp_matched_edit
    call qsort
    li s5, 1
Laet_ov_loop:
    bgeu s5, s7, Laet_build_out
    addi t0, s5, -1
    slli t0, t0, 6
    add t0, s2, t0
    ld t1, 0(t0)
    ld t2, 8(t0)
    add t1, t1, t2
    ld t3, 64(t0)
    bleu t1, t3, Laet_ov_next
    li a0, TS_EDITS_OVERLAP
    mv a1, s9
    call l_set_eres_err
    j Laet_cleanup
Laet_ov_next:
    addi s5, s5, 1
    j Laet_ov_loop
Laet_build_out:
    mv a0, sp
    addi a1, s4, 256
    call pm_buf_init
    li s5, 0
    li s6, 0
Laet_apply_loop:
    bgeu s5, s7, Laet_apply_tail
    slli t0, s5, 6
    add s8, s2, t0
    ld t0, 0(s8)
    mv a0, sp
    add a1, s3, s6
    sub a2, t0, s6
    call pm_buf_append
    mv a0, sp
    ld a1, 40(s8)
    ld a2, 24(s8)
    call pm_buf_append
    ld t0, 0(s8)
    ld t1, 8(s8)
    add s6, t0, t1
    addi s5, s5, 1
    j Laet_apply_loop
Laet_apply_tail:
    mv a0, sp
    add a1, s3, s6
    sub a2, s4, s6
    call pm_buf_append
    ld a0, OFF_BUF_DATA(sp)
    ld t0, OFF_BUF_LEN(sp)
    bne t0, s4, Laet_changed
    mv a1, s3
    mv a2, s4
    call pm_neon_memeq
    beqz a0, Laet_changed
    li a0, TS_NO_CHANGES
    mv a1, s9
    call l_set_eres_err
    mv a0, sp
    call pm_buf_free
    j Laet_cleanup
Laet_changed:
    mv a0, s9
    mv a1, s3
    mv a2, s4
    mv a3, s2
    mv a4, s7
    addi a5, s1, OFF_ERES_DIFF
    addi a6, s1, OFF_ERES_PATCH
    addi a7, s1, OFF_ERES_FIRST
    call l_gen_edit_diff_patch
    lbu t0, 112(sp)
    lbu t1, 113(sp)
    or t2, t0, t1
    bnez t2, Laet_reencode
    ld t0, OFF_BUF_DATA(sp)
    ld t1, OFF_BUF_LEN(sp)
    sd t0, OFF_ERES_CONTENT(s1)
    sd t1, OFF_ERES_LEN(s1)
    j Laet_cleanup
Laet_reencode:
    addi a0, sp, 24
    ld a1, OFF_BUF_LEN(sp)
    addi a1, a1, 64
    call pm_buf_init
    lbu t0, 112(sp)
    beqz t0, Laet_re_loop_init
    li a1, TS_UTF8_BOM
    call pm_sp1
    addi a0, sp, 24
    li a2, 3
    call pm_buf_append
Laet_re_loop_init:
    ld s8, OFF_BUF_DATA(sp)
    ld s10, OFF_BUF_LEN(sp)
    lbu s9, 113(sp)
    li s5, 0
Laet_re_loop:
    bgeu s5, s10, Laet_re_done
    add t0, s8, s5
    lbu s6, 0(t0)
    beqz s9, Laet_re_emit
    li t0, 10
    bne s6, t0, Laet_re_emit
    addi a0, sp, 24
    li a1, 13
    call pm_buf_append_char
Laet_re_emit:
    addi a0, sp, 24
    mv a1, s6
    call pm_buf_append_char
    addi s5, s5, 1
    j Laet_re_loop
Laet_re_done:
    ld t0, (24 + OFF_BUF_DATA)(sp)
    ld t1, (24 + OFF_BUF_LEN)(sp)
    sd t0, OFF_ERES_CONTENT(s1)
    sd t1, OFF_ERES_LEN(s1)
    mv a0, sp
    call pm_buf_free
Laet_cleanup:
    li s5, 0
Laet_free_m:
    bgeu s5, s7, Laet_free_rest
    slli t0, s5, 6
    add s6, s2, t0
    ld a0, 32(s6)
    call free
    ld a0, 40(s6)
    call free
    addi s5, s5, 1
    j Laet_free_m
Laet_free_rest:
    mv a0, s2
    call free
    ld a0, 104(sp)
    call free
    ld a0, 96(sp)
    call free
Laet_ret:
    tail pm_ep_28

.p2align 2
l_edit_err_code:
    mv t0, ra
    call pm_pro_20
    mv s2, a0
    sext.w a1, a1
    li t0, SYS_ENOENT
    bne a1, t0, Leec_chk_acc
    li a0, TS_ENOENT
    j Leec_ts
Leec_chk_acc:
    li t0, SYS_EACCES
    bne a1, t0, Leec_strerr
    li a0, TS_EACCES
Leec_ts:
    call pm_sp
    mv a2, a0
    j Leec_emit
Leec_strerr:
    mv a0, a1
    call strerror
    mv a2, a0
Leec_emit:
    li a0, TS_COULD_NOT_EDIT
    mv a1, s2
    call l_errf2
    tail pm_ep_20

.globl pm_exec_edit
.p2align 2
pm_exec_edit:
    mv t0, ra
    call pm_pro_26s
    call pm_str_ensure
    addi sp, sp, -576
    mv s6, a5
    mv a0, s6
    call l_chk_aborted
    bnez a0, Lee_ret
    bnez s5, Lee_has_edits
    li a0, TS_EDITS_EMPTY
    call l_ts_err
    j Lee_ret
Lee_has_edits:
    mv a0, s2
    mv a1, s3
    mv a2, sp
    li a3, 512
    call l_resolve_path
    mv a0, sp
    li a1, (SYS_R_OK | SYS_W_OK)
    call access
    beqz a0, Lee_read
    call __errno_location
    lw a1, 0(a0)
    mv a0, s3
    call l_edit_err_code
    j Lee_ret
Lee_read:
    sd zero, 560(sp)
    sw zero, 568(sp)
    mv a0, sp
    addi a1, sp, 560
    addi a2, sp, 568
    call l_read_whole_file
    mv s7, a0
    bnez s7, Lee_apply
    mv a0, s3
    lw a1, 568(sp)
    call l_edit_err_code
    j Lee_ret
Lee_apply:
    addi a0, sp, 512
    mv a1, s7
    ld a2, 560(sp)
    mv a3, s4
    mv a4, s5
    mv a5, s3
    call pm_apply_edits_text
    mv a0, s7
    call free
    ld a1, (512 + OFF_ERES_ERR)(sp)
    bnez a1, Lee_ap_err
    mv a0, s6
    call l_chk_aborted
    bnez a0, Lee_ap_free
    mv a0, sp
    li a1, (SYS_O_WRONLY | SYS_O_TRUNC)
    ld a2, (512 + OFF_ERES_CONTENT)(sp)
    ld a3, (512 + OFF_ERES_LEN)(sp)
    addi a4, sp, 568
    call l_write_whole_file
    beqz a0, Lee_ok
    mv a0, s3
    lw a1, 568(sp)
    call l_edit_err_code
    j Lee_ap_free
Lee_ap_err:
    mv a0, s1
    call pm_tool_result_err
Lee_ap_free:
    addi a0, sp, 512
    call pm_edit_apply_result_free
    j Lee_ret
Lee_ok:
    li a0, TS_EDIT_OK
    mv a1, s5
    mv a2, s3
    call l_ok_fmt
    ld t0, (512 + OFF_ERES_DIFF)(sp)
    sd t0, OFF_TRES_DIFF(s1)
    ld t0, (512 + OFF_ERES_PATCH)(sp)
    sd t0, OFF_TRES_PATCH(s1)
    lw t0, (512 + OFF_ERES_FIRST)(sp)
    sw t0, OFF_TRES_FIRST_LINE(s1)
    sd zero, (512 + OFF_ERES_DIFF)(sp)
    sd zero, (512 + OFF_ERES_PATCH)(sp)
    j Lee_ap_free
Lee_ret:
    tail pm_ep_26

.p2align 2
l_finalize_truncated_list:
    mv t0, ra
    call pm_pro_26
    addi sp, sp, -144
    mv s2, a0
    sext.w s3, a1
    mv s4, a2
    sext.w s5, a3
    sext.w s6, a4
    bnez a5, Lftl_nonempty
    mv s7, a6
    mv a0, s2
    call pm_buf_free
    mv a0, s7
    call pm_sp
    mv s2, a0
    call strlen
    mv a2, a0
    mv a0, s1
    mv a1, s2
    call pm_tool_result_ok
    tail pm_ep_26
Lftl_nonempty:
    mv a0, sp
    ld a1, OFF_BUF_DATA(s2)
    ld a2, OFF_BUF_LEN(s2)
    li a3, -1
    li a4, PM_DEFAULT_MAX_BYTES_V
    call pm_truncate_head
    mv a0, s2
    call pm_buf_free
    addi a0, sp, 80
    ld a1, OFF_TR_LEN(sp)
    addi a1, a1, 160
    call pm_buf_init
    addi a0, sp, 80
    ld a1, OFF_TR_CONTENT(sp)
    ld a2, OFF_TR_LEN(sp)
    call pm_buf_append
    lbu t0, OFF_TR_TRUNCATED(sp)
    or t1, s3, t0
    or t1, t1, s6
    beqz t1, Lftl_done
    addi a0, sp, 80
    li a1, TS_NL_NL_LB
    call pm_bcs
    li s7, 0
    beqz s3, Lftl_chk_tr
    mv a0, s5
    call pm_sp
    mv a3, a0
    addi a0, sp, 80
    li a1, TS_LIM_REACHED
    mv a2, s4
    call pm_buf_fmt_id
    li s7, 1
Lftl_chk_tr:
    lbu t0, OFF_TR_TRUNCATED(sp)
    beqz t0, Lftl_chk_lt
    li a0, PM_DEFAULT_MAX_BYTES_V
    addi a1, sp, 104
    li a2, 24
    call pm_format_size
    addi a0, sp, 80
    mv a1, s7
    call l_sep_dot
    addi a0, sp, 80
    li a1, TS_SZ_LIM
    addi a2, sp, 104
    call pm_buf_fmt_id
    li s7, 1
Lftl_chk_lt:
    beqz s6, Lftl_close
    addi a0, sp, 80
    mv a1, s7
    call l_sep_dot
    addi a0, sp, 80
    li a1, TS_SOME_TRUNC
    li a2, PM_GREP_MAX_LINE_CHARS_V
    call pm_buf_fmt_id
Lftl_close:
    addi a0, sp, 80
    li a1, 93
    call pm_buf_append_char
Lftl_done:
    mv a0, sp
    call pm_trunc_free
    addi a0, sp, 80
    call l_ok_from_buf
    tail pm_ep_26

.p2align 2
l_prep_path_stat:
    mv t0, ra
    call pm_pro_24
    call pm_str_ensure
    mv s2, a3
    mv s3, a4
    mv s4, a0
    mv s5, a1
    mv a0, a2
    call l_chk_aborted
    beqz a0, Lpps_okab
    tail pm_ep_24_0
Lpps_okab:
    mv a0, s5
    li a1, TS_DOT
    call l_str_or_ts
    mv a1, a0
    mv a0, s4
    mv a2, s2
    li a3, 512
    call l_resolve_path
    mv a0, s2
    mv a1, s3
    call stat
    beqz a0, Lpps_ok
    li a0, TS_PATH_NOT_FOUND
    mv a1, s2
    call l_errf2
    tail pm_ep_24_0
Lpps_ok:
    tail pm_ep_24_1

.p2align 2
l_cmp_str_ci:
    mv t0, ra
    call pm_pro_20
    ld s1, 0(a0)
    ld s2, 0(a1)
    mv a0, s1
    mv a1, s2
    call strcasecmp
    bnez a0, Lcsci_ret
    mv a0, s1
    mv a1, s2
    call strcmp
Lcsci_ret:
    tail pm_ep_20

.globl pm_exec_ls
.p2align 2
pm_exec_ls:
    mv t0, ra
    call pm_pro_28
    addi sp, sp, -1456
    mv s1, a0
    mv s3, a3
    mv a0, a1
    mv a1, a2
    mv a2, a4
    mv a3, sp
    addi a4, sp, 1280
    call l_prep_path_stat
    beqz a0, Lls_ret
    lwu t0, (1280 + OFF_STAT_MODE)(sp)
    li t1, SYS_S_IFMT
    and t0, t0, t1
    li t1, SYS_S_IFDIR
    beq t0, t1, Lls_open
    li a0, TS_NOT_A_DIR
    mv a1, sp
    call l_errf2
    j Lls_ret
Lls_open:
    mv a0, sp
    call opendir
    mv s2, a0
    bnez s2, Lls_got_dir
    li a0, TS_CANT_READ_DIR
    li a1, 0
    li a2, 0
    call l_err_errno
    j Lls_ret
Lls_got_dir:
    bnez s3, Lls_eff_ok
    li s3, PM_LS_DEFAULT_LIMIT_V
Lls_eff_ok:
    li s4, 64
    li s5, 0
    slli a0, s4, 3
    call malloc
    mv s6, a0
Lls_rd_loop:
    mv a0, s2
    call readdir
    mv s7, a0
    beqz s7, Lls_rd_done
    addi s8, s7, OFF_DIRENT_NAME
    lbu t0, 0(s8)
    li t1, 46
    bne t0, t1, Lls_keep
    lbu t0, 1(s8)
    beqz t0, Lls_rd_loop
    bne t0, t1, Lls_keep
    lbu t0, 2(s8)
    beqz t0, Lls_rd_loop
Lls_keep:
    bne s5, s4, Lls_grow_ok
    slli s4, s4, 1
    mv a0, s6
    slli a1, s4, 3
    call realloc
    mv s6, a0
Lls_grow_ok:
    addi a0, sp, 512
    li a1, 768
    li a2, TS_PCT_S_SL_S
    mv a3, sp
    mv a4, s8
    call pm_snpr_id
    mv a0, s7
    addi a1, sp, 512
    li a2, 0
    call l_is_dir_entry
    li t0, 1
    mv t1, a0
    li a0, TS_EMPTY
    bne t1, t0, Lls_sfx_sp
    li a0, TS_SLASH
Lls_sfx_sp:
    call pm_sp
    mv a2, a0
    li a0, TS_PCT_SS
    mv a1, s8
    call l_fmtdup3
    slli t0, s5, 3
    add t0, s6, t0
    sd a0, 0(t0)
    addi s5, s5, 1
    j Lls_rd_loop
Lls_rd_done:
    mv a0, s2
    call closedir
    mv a0, s6
    mv a1, s5
    li a2, 8
    lla a3, l_cmp_str_ci
    call qsort
    addi a0, sp, 1424
    li a1, 1024
    call pm_buf_init
    li s7, 0
Lls_emit:
    bgeu s7, s5, Lls_emit_done
    slli t0, s7, 3
    add t0, s6, t0
    ld s8, 0(t0)
    bgeu s7, s3, Lls_free_nm
    beqz s7, Lls_no_nl
    addi a0, sp, 1424
    li a1, 10
    call pm_buf_append_char
Lls_no_nl:
    addi a0, sp, 1424
    mv a1, s8
    call pm_buf_append_cstr
Lls_free_nm:
    mv a0, s8
    call free
    addi s7, s7, 1
    j Lls_emit
Lls_emit_done:
    mv a0, s6
    call free
    addi a0, sp, 1424
    sltu a1, s3, s5
    mv a2, s3
    li a3, TS_ENTRIES
    li a4, 0
    mv a5, s5
    li a6, TS_EMPTY_DIR
    call l_finalize_truncated_list
Lls_ret:
    tail pm_ep_28

.p2align 2
l_glob_match:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -768
    li s4, 0
    beqz s3, Lgm_fl_ok
    li s4, SYS_FNM_CASEFOLD
Lgm_fl_ok:
    lbu t0, 0(s1)
    li t1, 42
    bne t0, t1, Lgm_chk_mid
    lbu t0, 1(s1)
    bne t0, t1, Lgm_chk_mid
    lbu t0, 2(s1)
    li t1, 47
    bne t0, t1, Lgm_chk_mid
    mv s5, s2
Lgm_lead_loop:
    beqz s5, Lgm_ret0
    addi a0, s1, 3
    mv a1, s5
    mv a2, s3
    call l_glob_match
    bnez a0, Lgm_ret1
    mv a0, s5
    li a1, 47
    call strchr
    beqz a0, Lgm_ret0
    addi s5, a0, 1
    j Lgm_lead_loop
Lgm_chk_mid:
    mv a0, s1
    li a1, TS_MID_GLOB
    call pm_sstrstr
    mv s5, a0
    beqz s5, Lgm_fnm
    sub s6, s5, s1
    li t0, 256
    bgeu s6, t0, Lgm_fnm
    mv a0, sp
    mv a1, s1
    mv a2, s6
    call memcpy
    add t0, sp, s6
    sb zero, 0(t0)
    mv a0, s2
    li a1, 47
    call strchr
    mv s7, a0
Lgm_mid_loop:
    beqz s7, Lgm_fnm
    sub s8, s7, s2
    li t0, 512
    bgeu s8, t0, Lgm_mid_next
    addi a0, sp, 256
    mv a1, s2
    mv a2, s8
    call memcpy
    addi t0, sp, 256
    add t0, t0, s8
    sb zero, 0(t0)
    mv a0, sp
    addi a1, sp, 256
    mv a2, s4
    call fnmatch
    bnez a0, Lgm_mid_next
    addi a0, s5, 1
    addi a1, s7, 1
    mv a2, s3
    call l_glob_match
    bnez a0, Lgm_ret1
Lgm_mid_next:
    addi a0, s7, 1
    li a1, 47
    call strchr
    mv s7, a0
    j Lgm_mid_loop
Lgm_fnm:
    mv a0, s1
    mv a1, s2
    mv a2, s4
    call fnmatch
    seqz a0, a0
    tail pm_ep_26
Lgm_ret1:
    tail pm_ep_26_1
Lgm_ret0:
    tail pm_ep_26_0

.p2align 2
l_walk_tree:
    beqz a2, Lwt_chk_stop0
    lbu t0, 0(a2)
    fence r, rw
    bnez t0, Lwt_early
Lwt_chk_stop0:
    lbu t0, 0(a3)
    beqz t0, Lwt_enter
Lwt_early:
    ret
Lwt_enter:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -1424
    mv s5, a4
    mv s6, a5
    mv a0, sp
    li a1, 768
    mv a3, s1
    lbu a4, 0(s2)
    mv a5, s2
    call l_join_opt_slash
    mv a0, sp
    call opendir
    mv s7, a0
    beqz s7, Lwt_ret
Lwt_loop:
    mv a0, s7
    call readdir
    mv s8, a0
    beqz s8, Lwt_close
    beqz s3, Lwt_chk_stop1
    lbu t0, 0(s3)
    fence r, rw
    bnez t0, Lwt_close
Lwt_chk_stop1:
    lbu t0, 0(s4)
    bnez t0, Lwt_close
    addi s9, s8, OFF_DIRENT_NAME
    mv a0, s9
    li a1, TS_SKIP_DIRS
    call pm_cstr_table_match
    bgez a0, Lwt_loop
    addi a0, sp, 768
    li a1, 512
    mv a3, s2
    lbu a4, 0(s2)
    mv a5, s9
    call l_join_opt_slash
    mv a0, sp
    li a1, 768
    li a2, TS_PCT_S_SL_S
    mv a3, s1
    addi a4, sp, 768
    call pm_snpr_id
    mv a0, s8
    mv a1, sp
    li a2, 1
    call l_is_dir_entry
    bltz a0, Lwt_loop
    mv s10, a0
    mv a0, sp
    addi a1, sp, 768
    mv a2, s9
    mv a3, s10
    mv a4, s6
    jalr ra, s5, 0
    beqz s10, Lwt_loop
    mv a0, s1
    addi a1, sp, 768
    mv a2, s3
    mv a3, s4
    mv a4, s5
    mv a5, s6
    call l_walk_tree
    j Lwt_loop
Lwt_close:
    mv a0, s7
    call closedir
Lwt_ret:
    tail pm_ep_28

.p2align 2
l_on_find_entry:
    mv t0, ra
    call pm_pro_22
    mv s1, a1
    sext.w s2, a3
    mv s3, a4
    lbu t0, 8(s3)
    mv a1, a2
    beqz t0, Lofe_nm_ok
    mv a1, s1
Lofe_nm_ok:
    ld a0, 0(s3)
    lbu a2, 9(s3)
    call l_glob_match
    beqz a0, Lofe_ret
    ld t0, 24(s3)
    ld t1, 16(s3)
    bltu t0, t1, Lofe_add
    li t2, 1
    sb t2, 10(s3)
    j Lofe_ret
Lofe_add:
    addi t2, t0, 1
    sd t2, 24(s3)
    beqz t0, Lofe_app
    addi a0, s3, 32
    li a1, 10
    call pm_buf_append_char
Lofe_app:
    addi a0, s3, 32
    mv a1, s1
    call pm_buf_append_cstr
    beqz s2, Lofe_ret
    addi a0, s3, 32
    li a1, 47
    call pm_buf_append_char
Lofe_ret:
    tail pm_ep_22

.globl pm_exec_find
.p2align 2
pm_exec_find:
    mv t0, ra
    call pm_pro_24
    addi sp, sp, -720
    mv s1, a0
    mv s2, a2
    mv s3, a4
    mv s4, a5
    mv a0, a1
    mv a1, a3
    mv a2, s4
    mv a3, sp
    addi a4, sp, 512
    call l_prep_path_stat
    beqz a0, Lef_ret
    bnez s2, Lef_strip
    li a0, TS_STAR
    call pm_sp
    mv s2, a0
Lef_strip:
    lbu t0, 0(s2)
    li t1, 46
    bne t0, t1, Lef_chk_case
    lbu t0, 1(s2)
    li t1, 47
    bne t0, t1, Lef_chk_case
    addi s2, s2, 2
    j Lef_strip
Lef_chk_case:
    li s5, 1
    mv t0, s2
Lef_case_loop:
    lbu t1, 0(t0)
    addi t0, t0, 1
    beqz t1, Lef_ctx_init
    addi t2, t1, -65
    li t3, 25
    bgtu t2, t3, Lef_case_loop
    li s5, 0
Lef_ctx_init:
    addi a0, sp, 656
    li a1, 56
    call pm_zero
    sd s2, 656(sp)
    mv a0, s2
    li a1, 47
    call strchr
    snez t0, a0
    sb t0, 664(sp)
    sb s5, 665(sp)
    bnez s3, Lef_lim_ok
    li s3, PM_FIND_DEFAULT_LIMIT_V
Lef_lim_ok:
    sd s3, 672(sp)
    addi a0, sp, 688
    li a1, 2048
    call pm_buf_init
    li a1, TS_EMPTY
    call pm_sp1
    mv a0, sp
    mv a2, s4
    addi a3, sp, 666
    lla a4, l_on_find_entry
    addi a5, sp, 656
    call l_walk_tree
    mv a0, s4
    call l_chk_aborted
    beqz a0, Lef_fin
    addi a0, sp, 688
    call pm_buf_free
    j Lef_ret
Lef_fin:
    addi a0, sp, 688
    lbu a1, 666(sp)
    ld a2, 672(sp)
    li a3, TS_RESULTS
    li a4, 0
    ld a5, 680(sp)
    li a6, TS_NO_FILES
    call l_finalize_truncated_list
Lef_ret:
    tail pm_ep_24

.p2align 2
l_line_matches_grep:
    mv t0, ra
    call pm_pro_24m
    lbu t0, OFF_GCTX_LITERAL(s1)
    beqz t0, Llmg_slow
    lbu t0, OFF_GCTX_ICASE(s1)
    bnez t0, Llmg_slow
    mv a0, s2
    mv a1, s3
    ld a2, OFF_GCTX_PAT(s1)
    ld a3, OFF_GCTX_PAT_LEN(s1)
    call pm_neon_find_substr
    slti a0, a0, 0
    xori a0, a0, 1
    tail pm_ep_24
Llmg_slow:
    addi a0, s3, 1
    call malloc
    mv s4, a0
    lbu t0, OFF_GCTX_LITERAL(s1)
    beqz t0, Llmg_regex
    mv a0, s4
    mv a1, s2
    mv a2, s3
    call pm_neon_to_lower
    mv a0, s4
    mv a1, s3
    ld a2, OFF_GCTX_PAT_LO(s1)
    ld a3, OFF_GCTX_PAT_LEN(s1)
    call pm_neon_find_substr
    slti s5, a0, 0
    xori s5, s5, 1
    j Llmg_free
Llmg_regex:
    mv a0, s4
    mv a1, s2
    mv a2, s3
    call memcpy
    add t0, s4, s3
    sb zero, 0(t0)
    addi a0, s1, OFF_GCTX_RE
    mv a1, s4
    li a2, 0
    li a3, 0
    li a4, 0
    call regexec
    seqz s5, a0
Llmg_free:
    mv a0, s4
    call free
    mv a0, s5
    tail pm_ep_24

.p2align 2
l_grep_file:
    mv t0, ra
    call pm_pro_28
    addi sp, sp, -64
    mv s1, a0
    mv s2, a2
    ld t0, OFF_GCTX_SIG(s1)
    beqz t0, Lgf_chk_lh
    lbu t1, 0(t0)
    fence r, rw
    bnez t1, Lgf_ret
Lgf_chk_lh:
    lbu t0, OFF_GCTX_LIM_HIT(s1)
    bnez t0, Lgf_ret
    sd zero, 0(sp)
    mv a0, a1
    mv a1, sp
    li a2, 0
    call l_read_whole_file
    mv s3, a0
    beqz s3, Lgf_ret
    ld s4, 0(sp)
    beqz s4, Lgf_free_data
    li a1, 4096
    bgeu s4, a1, Lgf_nul_len
    mv a1, s4
Lgf_nul_len:
    mv a0, s3
    li a2, 0
    call pm_neon_memchr
    bnez a0, Lgf_free_data
    lbu t0, OFF_GCTX_LITERAL(s1)
    beqz t0, Lgf_split
    lbu t0, OFF_GCTX_ICASE(s1)
    bnez t0, Lgf_split
    lbu t0, OFF_GCTX_METAL(s1)
    beqz t0, Lgf_neon_pre
    li t0, 0x400000
    bltu s4, t0, Lgf_neon_pre
    call pm_metal_is_available
    beqz a0, Lgf_neon_pre
    sd zero, 24(sp)
    mv a0, s3
    mv a1, s4
    ld a2, OFF_GCTX_PAT(s1)
    ld a3, OFF_GCTX_PAT_LEN(s1)
    li a4, 0
    addi a5, sp, 16
    li a6, 1
    addi a7, sp, 24
    call pm_metal_grep_scan
    bnez a0, Lgf_split
    ld t0, 24(sp)
    beqz t0, Lgf_free_data
    j Lgf_split
Lgf_neon_pre:
    mv a0, s3
    mv a1, s4
    ld a2, OFF_GCTX_PAT(s1)
    ld a3, OFF_GCTX_PAT_LEN(s1)
    call pm_neon_find_substr
    bltz a0, Lgf_free_data
Lgf_split:
    sd zero, 8(sp)
    mv a0, s3
    mv a1, s4
    addi a2, sp, 8
    call l_split_lines
    mv s5, a0
    ld s6, 8(sp)
    mv a0, s6
    li a1, 1
    call calloc
    mv s7, a0
    li s8, 0
Lgf_scan_loop:
    bgeu s8, s6, Lgf_emit_init
    slli t0, s8, 4
    add t0, s5, t0
    ld a1, 0(t0)
    ld a2, 8(t0)
    beqz a2, Lgf_scan_call
    addi t1, a2, -1
    add t2, a1, t1
    lbu t2, 0(t2)
    li t3, 13
    bne t2, t3, Lgf_scan_call
    mv a2, t1
Lgf_scan_call:
    mv a0, s1
    call l_line_matches_grep
    beqz a0, Lgf_scan_next
    add t0, s7, s8
    li t1, 1
    sb t1, 0(t0)
Lgf_scan_next:
    addi s8, s8, 1
    j Lgf_scan_loop
Lgf_emit_init:
    li s8, 0
Lgf_emit_outer:
    bgeu s8, s6, Lgf_free_all
    add t0, s7, s8
    lbu t0, 0(t0)
    andi t0, t0, 1
    beqz t0, Lgf_emit_onext
    ld t0, OFF_GCTX_MATCHES(s1)
    ld t1, OFF_GCTX_LIMIT(s1)
    bltu t0, t1, Lgf_count_hit
    li t2, 1
    sb t2, OFF_GCTX_LIM_HIT(s1)
    j Lgf_free_all
Lgf_count_hit:
    addi t0, t0, 1
    sd t0, OFF_GCTX_MATCHES(s1)
    ld t0, OFF_GCTX_CONTEXT(s1)
    li t1, 0
    bleu s8, t0, Lgf_cs_ok
    sub t1, s8, t0
Lgf_cs_ok:
    add t2, s8, t0
    addi t3, s6, -1
    bltu t2, s6, Lgf_ce_ok
    mv t2, t3
Lgf_ce_ok:
    sd t2, 32(sp)
    sd t1, 40(sp)
Lgf_ctx_loop:
    ld t2, 32(sp)
    ld t1, 40(sp)
    bgtu t1, t2, Lgf_emit_onext
    add t3, s7, t1
    lbu t0, 0(t3)
    andi t4, t0, 2
    bnez t4, Lgf_ctx_next
    ori t4, t0, 2
    sb t4, 0(t3)
    andi t4, t0, 1
    li s10, 45
    beqz t4, Lgf_sep_ok
    li s10, 58
Lgf_sep_ok:
    slli t3, t1, 4
    add t3, s5, t3
    ld t4, 0(t3)
    ld t5, 8(t3)
    beqz t5, Lgf_ll_ok
    addi t6, t5, -1
    add t3, t4, t6
    lbu t3, 0(t3)
    li a3, 13
    bne t3, a3, Lgf_ll_ok
    mv t5, t6
Lgf_ll_ok:
    sd t4, 48(sp)
    sd t5, 56(sp)
    ld t0, (OFF_GCTX_OUT + OFF_BUF_LEN)(s1)
    li a0, TS_EMPTY
    beqz t0, Lgf_pfx_sp
    li a0, TS_NL
Lgf_pfx_sp:
    call pm_sp
    mv a2, a0
    addi a0, s1, OFF_GCTX_OUT
    li a1, TS_GREP_PFX
    mv a3, s2
    andi a4, s10, 0xff
    ld t0, 40(sp)
    addi a5, t0, 1
    andi a6, s10, 0xff
    call pm_buf_fmt_id
    ld a0, 48(sp)
    ld a1, 56(sp)
    li t0, PM_GREP_MAX_LINE_CHARS_V
    bgtu a1, t0, Lgf_trunc_line
    mv a2, a1
    mv a1, a0
    addi a0, s1, OFF_GCTX_OUT
    call pm_buf_append
    j Lgf_ctx_next
Lgf_trunc_line:
    li a2, PM_GREP_MAX_LINE_CHARS_V
    addi a3, s1, OFF_GCTX_LTRUNC
    call pm_truncate_line
    mv s9, a0
    addi a0, s1, OFF_GCTX_OUT
    mv a1, s9
    call pm_buf_append_cstr
    mv a0, s9
    call free
Lgf_ctx_next:
    ld t0, 40(sp)
    addi t0, t0, 1
    sd t0, 40(sp)
    j Lgf_ctx_loop
Lgf_emit_onext:
    addi s8, s8, 1
    j Lgf_emit_outer
Lgf_free_all:
    mv a0, s7
    call free
    mv a0, s5
    call free
Lgf_free_data:
    mv a0, s3
    call free
Lgf_ret:
    tail pm_ep_28

.p2align 2
l_on_grep_entry:
    bnez a3, Loge_early
    mv t0, ra
    call pm_pro_24m
    mv s4, a4
    ld s5, OFF_GCTX_GLOB(s4)
    beqz s5, Loge_run
    lbu t0, 0(s5)
    beqz t0, Loge_run
    mv a0, s5
    li a1, 47
    call strchr
    mv a1, s3
    beqz a0, Loge_gm
    mv a1, s2
Loge_gm:
    mv a0, s5
    li a2, 0
    call l_glob_match
    beqz a0, Loge_done
Loge_run:
    mv a0, s4
    mv a1, s1
    mv a2, s2
    call l_grep_file
Loge_done:
    tail pm_ep_24
Loge_early:
    ret

.globl pm_exec_grep
.p2align 2
pm_exec_grep:
    mv t0, ra
    call pm_pro_28
    addi sp, sp, -816
    mv s1, a0
    mv s2, a2
    mv s3, a4
    andi s4, a5, 0xff
    andi s5, a6, 0xff
    mv s6, a7
    ld s7, 16(s0)
    lbu s8, 24(s0)
    ld s9, 32(s0)
    mv a0, a1
    mv a1, a3
    mv a2, s9
    mv a3, sp
    addi a4, sp, 512
    call l_prep_path_stat
    beqz a0, Leg_ret
    addi s10, sp, 656
    mv a0, s10
    li a1, SZ_GCTX
    call pm_zero
    bnez s2, Leg_pat_ok
    li a0, TS_EMPTY
    call pm_sp
    mv s2, a0
Leg_pat_ok:
    sd s2, OFF_GCTX_PAT(s10)
    mv a0, s2
    call strlen
    sd a0, OFF_GCTX_PAT_LEN(s10)
    sd s3, OFF_GCTX_GLOB(s10)
    sb s4, OFF_GCTX_ICASE(s10)
    li a1, TS_REGEX_META
    call pm_sp1
    mv a0, s2
    call strpbrk
    snez t0, s5
    seqz t1, a0
    or t0, t0, t1
    sb t0, OFF_GCTX_LITERAL(s10)
    sd s6, OFF_GCTX_CONTEXT(s10)
    bnez s7, Leg_lim_ok
    li s7, PM_GREP_DEFAULT_LIMIT_V
Leg_lim_ok:
    sd s7, OFF_GCTX_LIMIT(s10)
    sb s8, OFF_GCTX_METAL(s10)
    sd s9, OFF_GCTX_SIG(s10)
    addi a0, s10, OFF_GCTX_OUT
    li a1, 4096
    call pm_buf_init
    lbu t0, OFF_GCTX_LITERAL(s10)
    beqz t0, Leg_comp_re
    beqz s4, Leg_run
    ld s3, OFF_GCTX_PAT_LEN(s10)
    addi a0, s3, 1
    call malloc
    sd a0, OFF_GCTX_PAT_LO(s10)
    mv a1, s2
    mv a2, s3
    call pm_neon_to_lower
    ld t0, OFF_GCTX_PAT_LO(s10)
    add t0, t0, s3
    sb zero, 0(t0)
    j Leg_run
Leg_comp_re:
    li a2, (SYS_REG_EXTENDED | SYS_REG_NOSUB)
    beqz s4, Leg_do_re
    ori a2, a2, SYS_REG_ICASE
Leg_do_re:
    addi a0, s10, OFF_GCTX_RE
    mv a1, s2
    call regcomp
    beqz a0, Leg_re_ok
    addi a0, s10, OFF_GCTX_OUT
    call pm_buf_free
    li a0, TS_INV_REGEX
    call l_ts_err
    j Leg_ret
Leg_re_ok:
    li t0, 1
    sb t0, OFF_GCTX_HAS_RE(s10)
Leg_run:
    lwu t0, (512 + OFF_STAT_MODE)(sp)
    li t1, SYS_S_IFMT
    and t0, t0, t1
    li t1, SYS_S_IFDIR
    bne t0, t1, Leg_single
    li a1, TS_EMPTY
    call pm_sp1
    mv a0, sp
    mv a2, s9
    addi a3, s10, OFF_GCTX_LIM_HIT
    lla a4, l_on_grep_entry
    mv a5, s10
    call l_walk_tree
    j Leg_after_run
Leg_single:
    mv a0, sp
    li a1, 47
    call strrchr
    mv a2, sp
    beqz a0, Leg_sg_go
    addi a2, a0, 1
Leg_sg_go:
    mv a0, s10
    mv a1, sp
    call l_grep_file
Leg_after_run:
    lbu t0, OFF_GCTX_HAS_RE(s10)
    beqz t0, Leg_free_pl
    addi a0, s10, OFF_GCTX_RE
    call regfree
Leg_free_pl:
    ld a0, OFF_GCTX_PAT_LO(s10)
    call free
    mv a0, s9
    call l_chk_aborted
    beqz a0, Leg_fin
    addi a0, s10, OFF_GCTX_OUT
    call pm_buf_free
    j Leg_ret
Leg_fin:
    addi a0, s10, OFF_GCTX_OUT
    lbu a1, OFF_GCTX_LIM_HIT(s10)
    ld a2, OFF_GCTX_LIMIT(s10)
    li a3, TS_MATCHES
    lbu a4, OFF_GCTX_LTRUNC(s10)
    ld a5, OFF_GCTX_MATCHES(s10)
    li a6, TS_NO_MATCHES
    call l_finalize_truncated_list
Leg_ret:
    tail pm_ep_28

.globl pm_exec_bash
.p2align 2
pm_exec_bash:
    mv t0, ra
    call pm_pro_28s
    call pm_str_ensure
    li t0, 2816
    sub sp, sp, t0
    fmv.x.d s8, fa0
    beqz s5, Leb_not_ab0
    lbu t0, 0(s5)
    fence r, rw
    beqz t0, Leb_not_ab0
    li a0, TS_CMD_ABORTED
    call l_ts_err
    j Leb_ret
Leb_not_ab0:
    mv a0, s2
    li a1, TS_DOT
    call l_str_or_ts
    mv s2, a0
    mv a1, sp
    call stat
    bnez a0, Leb_bad_cwd
    lwu t0, OFF_STAT_MODE(sp)
    li t1, SYS_S_IFMT
    and t0, t0, t1
    li t1, SYS_S_IFDIR
    beq t0, t1, Leb_chk_shell
Leb_bad_cwd:
    li a0, TS_BAD_CWD
    mv a1, s2
    call l_errf2
    j Leb_ret
Leb_chk_shell:
    li a0, 0
    beqz s4, Leb_def_shell
    ld a0, OFF_BOPTS_SHELL(s4)
Leb_def_shell:
    li a1, TS_BIN_BASH
    call l_str_or_ts
    mv s6, a0
    li a1, SYS_X_OK
    call access
    beqz a0, Leb_prep_cmd
    li a0, TS_NO_SHELL
    mv a1, s6
    call l_errf2
    j Leb_ret
Leb_prep_cmd:
    mv s7, s3
    addi s10, sp, 208
    sd zero, 0(s10)
    sd zero, 8(s10)
    sd zero, 16(s10)
    beqz s4, Leb_pipe
    ld t0, OFF_BOPTS_PREFIX(s4)
    beqz t0, Leb_pipe
    lbu t1, 0(t0)
    beqz t1, Leb_pipe
    mv a0, s10
    li a1, 256
    call pm_buf_init
    mv a0, s10
    ld a1, OFF_BOPTS_PREFIX(s4)
    call pm_buf_append_cstr
    mv a0, s10
    li a1, 10
    call pm_buf_append_char
    mv a0, s10
    mv a1, s3
    call pm_buf_append_cstr
    ld s7, OFF_BUF_DATA(s10)
Leb_pipe:
    addi a0, sp, 312
    call pipe
    beqz a0, Leb_spawn
    mv a0, s10
    call pm_buf_free
Leb_exec_fail:
    li a0, TS_EXEC_FAIL
    call l_ts_err
    j Leb_ret
Leb_spawn:
    lw a0, 312(sp)
    li a1, SYS_F_SETFD
    li a2, SYS_FD_CLOEXEC
    call fcntl
    lw a0, 316(sp)
    li a1, SYS_F_SETFD
    li a2, SYS_FD_CLOEXEC
    call fcntl
    addi s9, sp, 352
    mv a0, s9
    call posix_spawn_file_actions_init
    mv a0, s9
    mv a1, s2
    call posix_spawn_file_actions_addchdir_np
    li a0, TS_DEV_NULL
    call pm_sp
    mv a2, a0
    mv a0, s9
    li a1, 0
    li a3, SYS_O_RDONLY
    li a4, 0
    call posix_spawn_file_actions_addopen
    mv a0, s9
    lw a1, 316(sp)
    li a2, 1
    call posix_spawn_file_actions_adddup2
    mv a0, s9
    lw a1, 316(sp)
    li a2, 2
    call posix_spawn_file_actions_adddup2
    addi a0, sp, 432
    call posix_spawnattr_init
    addi a0, sp, 432
    li a1, SYS_POSIX_SPAWN_SETPGROUP
    call posix_spawnattr_setflags
    li a0, TS_DASH_C
    call pm_sp
    sd s6, 280(sp)
    sd a0, 288(sp)
    sd s7, 296(sp)
    sd zero, 304(sp)
    sw zero, 328(sp)
    la t0, environ
    ld a5, 0(t0)
    addi a0, sp, 328
    mv a1, s6
    mv a2, s9
    addi a3, sp, 432
    addi a4, sp, 280
    call posix_spawn
    sext.w s6, a0
    mv a0, s9
    call posix_spawn_file_actions_destroy
    addi a0, sp, 432
    call posix_spawnattr_destroy
    lw a0, 316(sp)
    call close
    mv a0, s10
    call pm_buf_free
    beqz s6, Leb_spawn_ok
    lw a0, 312(sp)
    call close
    j Leb_exec_fail
Leb_spawn_ok:
    lw s9, 312(sp)
    mv a0, s9
    li a1, SYS_F_SETFL
    li a2, SYS_O_NONBLOCK
    call fcntl
    addi a0, sp, 232
    li a1, 4096
    call pm_buf_init
    call pm_cntvct
    mv s7, a0
    sh zero, 336(sp)
Leb_poll_loop:
    beqz s5, Leb_chk_to
    lbu t0, 0(s5)
    fence r, rw
    beqz t0, Leb_chk_to
    li t0, 1
    sb t0, 337(sp)
    j Leb_poll_done
Leb_chk_to:
    fmv.d.x fa0, s8
    fcvt.d.w ft0, zero
    flt.d t0, ft0, fa0
    beqz t0, Leb_do_poll
    call pm_cntvct
    sub a0, a0, s7
    call pm_ticks_to_ms
    li t0, 1000
    fcvt.d.wu fa1, t0
    fdiv.d fa0, fa0, fa1
    fmv.d.x fa1, s8
    flt.d t0, fa0, fa1
    bnez t0, Leb_do_poll
    li t0, 1
    sb t0, 336(sp)
    j Leb_poll_done
Leb_do_poll:
    sw s9, 320(sp)
    li t0, (SYS_POLLIN | SYS_POLLHUP)
    sh t0, 324(sp)
    sh zero, 326(sp)
    addi a0, sp, 320
    li a1, 1
    li a2, 20
    call poll
    blez a0, Leb_poll_loop
    mv a0, s9
    addi a1, sp, 768
    li a2, 2048
    call read
    blez a0, Leb_read_le0
    mv a2, a0
    addi a0, sp, 232
    addi a1, sp, 768
    call pm_buf_append
    j Leb_poll_loop
Leb_read_le0:
    beqz a0, Leb_poll_done
    call __errno_location
    lw t0, 0(a0)
    li t1, SYS_EAGAIN
    beq t0, t1, Leb_poll_loop
    li t1, SYS_EINTR
    beq t0, t1, Leb_poll_loop
Leb_poll_done:
    lhu t0, 336(sp)
    beqz t0, Leb_wait
    lw s6, 328(sp)
    negw a0, s6
    li a1, SYS_SIGTERM
    call kill
    li a0, 0
    li a1, 0
    li a2, 20
    call poll
    negw a0, s6
    li a1, SYS_SIGKILL
    call kill
Leb_wait:
    mv a0, s9
    call close
    sw zero, 332(sp)
    lw a0, 328(sp)
    addi a1, sp, 332
    li a2, 0
    call waitpid
    lw t0, 332(sp)
    andi t1, t0, 0x7f
    bnez t1, Leb_chk_sig
    srliw s9, t0, 8
    andi s9, s9, 0xff
    j Leb_trunc
Leb_chk_sig:
    li t2, 0x7f
    li s9, 0
    beq t1, t2, Leb_trunc
    addiw s9, t1, 128
Leb_trunc:
    addi a0, sp, 128
    ld a1, (232 + OFF_BUF_DATA)(sp)
    ld a2, (232 + OFF_BUF_LEN)(sp)
    li a3, PM_DEFAULT_MAX_LINES_V
    li a4, PM_DEFAULT_MAX_BYTES_V
    call pm_truncate_tail
    addi a0, sp, 232
    call pm_buf_free
    addi s10, sp, 256
    mv a0, s10
    ld a1, (128 + OFF_TR_LEN)(sp)
    addi a1, a1, 96
    call pm_buf_init
    lhu t0, 336(sp)
    or s6, t0, s9
    ld a2, (128 + OFF_TR_LEN)(sp)
    beqz a2, Leb_empty_out
    mv a0, s10
    ld a1, (128 + OFF_TR_CONTENT)(sp)
    call pm_buf_append
    j Leb_free_tr
Leb_empty_out:
    bnez s6, Leb_free_tr
    mv a0, s10
    li a1, TS_NO_OUTPUT
    call pm_bcs
Leb_free_tr:
    addi a0, sp, 128
    call pm_trunc_free
    lbu t0, 336(sp)
    beqz t0, Leb_chk_ab_msg
    mv a0, s10
    li a1, TS_CMD_TIMEOUT
    mv a2, s8
    call pm_buf_fmt_id
    j Leb_finish
Leb_chk_ab_msg:
    lbu t0, 337(sp)
    beqz t0, Leb_chk_code_msg
    mv a0, s10
    li a1, TS_CMD_AB_NL
    call pm_bcs
    j Leb_finish
Leb_chk_code_msg:
    beqz s9, Leb_finish
    mv a0, s10
    li a1, TS_CMD_EXIT
    sext.w a2, s9
    call pm_buf_fmt_id
Leb_finish:
    beqz s6, Leb_res_ok
    mv a0, s1
    ld a1, OFF_BUF_DATA(s10)
    call pm_tool_result_err
    mv a0, s10
    call pm_buf_free
    j Leb_ret
Leb_res_ok:
    mv a0, s10
    call l_ok_from_buf
Leb_ret:
    tail pm_ep_28

.p2align 2
l_jstr_p:
    mv t0, ra
    call pm_pro_24m
    addi sp, sp, -16
    sd zero, 0(sp)
    sd zero, 8(sp)
    mv a2, sp
    call pm_jgs
    beqz a0, Ljp_def
    ld a1, 0(sp)
    ld t0, 8(sp)
    li t1, 511
    mv s5, t0
    bltu t0, t1, Ljp_lenok
    mv s5, t1
Ljp_lenok:
    mv a0, s4
    mv a2, s5
    call memcpy
    add t0, s4, s5
    sb zero, 0(t0)
    tail pm_ep_24_1
Ljp_def:
    sext.w s3, s3
    beqz s3, Ljp_false
    mv a1, s3
    call pm_sp1
    mv a0, s4
    li a2, 511
    call pm_strcpy_n
    tail pm_ep_24_1
Ljp_false:
    tail pm_ep_24_0

.p2align 2
l_get_jlim:
    addi sp, sp, -32
    sd ra, 24(sp)
    fcvt.d.lu fa0, a1
    fsd fa0, 16(sp)
    li a1, TS_LIMIT
    addi a2, sp, 16
    call pm_jgn
    fld fa0, 16(sp)
    fcvt.d.w ft0, zero
    flt.d t0, ft0, fa0
    beqz t0, Lgj_one
    fcvt.lu.d a0, fa0, rtz
    j Lgj_ret
Lgj_one:
    li a0, 1
Lgj_ret:
    ld ra, 24(sp)
    addi sp, sp, 32
    ret

.p2align 2
l_tool_read_exec:
    mv t0, ra
    call pm_pro_24s
    addi sp, sp, -528
    mv a0, s3
    li a1, TS_PATH
    li a2, 0
    mv a3, sp
    call l_jstr_p
    bnez a0, Ltre_has_p
    li a0, TS_MISSING_PATH
    call l_ts_err
    j Ltre_ret
Ltre_has_p:
    sd zero, 512(sp)
    sd zero, 520(sp)
    mv a0, s3
    li a1, TS_OFFSET
    addi a2, sp, 512
    call pm_jgn
    mv s6, a0
    mv a0, s3
    li a1, TS_LIMIT
    addi a2, sp, 520
    call pm_jgn
    mv a6, a0
    fld fa0, 512(sp)
    fld fa1, 520(sp)
    fcvt.l.d a3, fa0, rtz
    fcvt.l.d a4, fa1, rtz
    mv a0, s1
    mv a1, s4
    mv a2, sp
    mv a5, s6
    mv a7, s5
    call pm_exec_read
Ltre_ret:
    tail pm_ep_24

.p2align 2
l_tool_write_exec:
    mv t0, ra
    call pm_pro_24s
    addi sp, sp, -528
    sd zero, 512(sp)
    sd zero, 520(sp)
    mv a0, s3
    li a1, TS_PATH
    li a2, 0
    mv a3, sp
    call l_jstr_p
    beqz a0, Ltwe_miss
    mv a0, s3
    li a1, TS_CONTENT
    addi a2, sp, 512
    call pm_jgs
    bnez a0, Ltwe_run
Ltwe_miss:
    li a0, TS_MISSING_PARAM
    call l_ts_err
    j Ltwe_ret
Ltwe_run:
    mv a0, s1
    mv a1, s4
    mv a2, sp
    ld a3, 512(sp)
    ld a4, 520(sp)
    mv a5, s5
    call pm_exec_write
Ltwe_ret:
    tail pm_ep_24

.p2align 2
l_tool_edit_prepare_args:
    mv t0, ra
    call pm_pro_28m
    mv a0, s2
    li a1, TS_OLDTEXT
    call pm_jog
    mv s3, a0
    mv a0, s2
    li a1, TS_NEWTEXT
    call pm_jog
    mv s4, a0
    beqz s3, Ltepa_orig
    beqz s4, Ltepa_orig
    lw t0, OFF_JVAL_TYPE(s3)
    li t1, 3
    bne t0, t1, Ltepa_orig
    lw t0, OFF_JVAL_TYPE(s4)
    bne t0, t1, Ltepa_orig
    mv a0, s2
    li a1, TS_EDITS
    call pm_jog
    mv s5, a0
    li s6, 0
    beqz s5, Ltepa_alloc
    lw t0, OFF_JVAL_TYPE(s5)
    li t1, 4
    bne t0, t1, Ltepa_alloc
    ld s6, OFF_JVAL_ARR_COUNT(s5)
Ltepa_alloc:
    addi s7, s6, 1
    slli t0, s7, 3
    addi s10, t0, 192
    mv a0, s1
    mv a1, s10
    li a2, 8
    call pm_arena_alloc
    mv s8, a0
    mv a1, s10
    call pm_zero
    mv a0, s2
    li a1, TS_PATH
    call pm_jog
    mv s9, a0
    call pm_str_base
    mv s2, a0
    addi s1, s8, 96
    addi s10, s8, 192
    li t0, TS_OLDTEXT
    add t1, s2, t0
    li t2, 7
    sd t1, 0(s1)
    sd t2, 8(s1)
    sd s3, 16(s1)
    li t0, TS_NEWTEXT
    add t1, s2, t0
    sd t1, 24(s1)
    sd t2, 32(s1)
    sd s4, 40(s1)
    li t0, 5
    sw t0, OFF_JVAL_TYPE(s8)
    sd s1, OFF_JVAL_OBJ_ENTRIES(s8)
    li t0, 2
    sd t0, OFF_JVAL_OBJ_COUNT(s8)
    sd t0, OFF_JVAL_OBJ_CAP(s8)
    beqz s6, Ltepa_si
    mv a0, s10
    ld a1, OFF_JVAL_ARR_ITEMS(s5)
    slli a2, s6, 3
    call memcpy
Ltepa_si:
    slli t0, s6, 3
    add t0, s10, t0
    sd s8, 0(t0)
    addi t1, s8, 32
    li t0, 4
    sw t0, OFF_JVAL_TYPE(t1)
    sd s10, OFF_JVAL_ARR_ITEMS(t1)
    sd s7, OFF_JVAL_ARR_COUNT(t1)
    sd s7, OFF_JVAL_ARR_CAP(t1)
    li t0, TS_EDITS
    add t2, s2, t0
    li t3, 5
    sd t2, 48(s1)
    sd t3, 56(s1)
    sd t1, 64(s1)
    li s6, 1
    beqz s9, Ltepa_fin
    li t0, TS_PATH
    add t2, s2, t0
    li t3, 4
    sd t2, 72(s1)
    sd t3, 80(s1)
    sd s9, 88(s1)
    li s6, 2
Ltepa_fin:
    addi a0, s8, 64
    li t0, 5
    sw t0, OFF_JVAL_TYPE(a0)
    addi t1, s1, 48
    sd t1, OFF_JVAL_OBJ_ENTRIES(a0)
    sd s6, OFF_JVAL_OBJ_COUNT(a0)
    sd s6, OFF_JVAL_OBJ_CAP(a0)
    tail pm_ep_28
Ltepa_orig:
    mv a0, s2
    tail pm_ep_28

.p2align 2
l_tool_edit_exec:
    mv t0, ra
    call pm_pro_28s
    addi sp, sp, -512
    mv a0, s3
    li a1, TS_EDITS
    call pm_jog
    mv s6, a0
    mv a0, s3
    li a1, TS_PATH
    li a2, 0
    mv a3, sp
    call l_jstr_p
    beqz a0, Ltee_inv
    beqz s6, Ltee_inv
    lw t0, OFF_JVAL_TYPE(s6)
    li t1, 4
    bne t0, t1, Ltee_inv
    ld s7, OFF_JVAL_ARR_COUNT(s6)
    bnez s7, Ltee_alloc
Ltee_inv:
    li a0, TS_INV_EDIT
    call l_ts_err
    j Ltee_ret
Ltee_alloc:
    mv a0, s7
    li a1, SZ_PM_EDIT_OP
    call calloc
    mv s8, a0
    li s9, 0
Ltee_loop:
    bgeu s9, s7, Ltee_exec
    ld t0, OFF_JVAL_ARR_ITEMS(s6)
    slli t1, s9, 3
    add t0, t0, t1
    ld s10, 0(t0)
    slli t1, s9, 5
    add s2, s8, t1
    mv a0, s10
    li a1, TS_OLDTEXT
    addi a2, s2, OFF_EOP_OLD
    call pm_jgs
    beqz a0, Ltee_bad_item
    mv a0, s10
    li a1, TS_NEWTEXT
    addi a2, s2, OFF_EOP_NEW
    call pm_jgs
    bnez a0, Ltee_next
Ltee_bad_item:
    mv a0, s8
    call free
    li a0, TS_EDIT_MISS_TXT
    call l_ts_err
    j Ltee_ret
Ltee_next:
    addi s9, s9, 1
    j Ltee_loop
Ltee_exec:
    mv a0, s1
    mv a1, s4
    mv a2, sp
    mv a3, s8
    mv a4, s7
    mv a5, s5
    call pm_exec_edit
    mv a0, s8
    call free
Ltee_ret:
    tail pm_ep_28

.p2align 2
l_tool_ls_exec:
    mv t0, ra
    call pm_pro_24s
    addi sp, sp, -512
    mv a0, s3
    li a1, TS_PATH
    li a2, TS_DOT
    mv a3, sp
    call l_jstr_p
    mv a0, s3
    li a1, PM_LS_DEFAULT_LIMIT_V
    call l_get_jlim
    mv a3, a0
    mv a0, s1
    mv a1, s4
    mv a2, sp
    mv a4, s5
    call pm_exec_ls
    tail pm_ep_24

.p2align 2
l_tool_find_exec:
    mv t0, ra
    call pm_pro_24s
    addi sp, sp, -1024
    mv a0, s3
    li a1, TS_PATTERN
    li a2, 0
    mv a3, sp
    call l_jstr_p
    bnez a0, Ltfe_has_pat
    li a0, TS_MISSING_PAT
    call l_ts_err
    j Ltfe_ret
Ltfe_has_pat:
    mv a0, s3
    li a1, TS_PATH
    li a2, TS_DOT
    addi a3, sp, 512
    call l_jstr_p
    mv a0, s3
    li a1, PM_FIND_DEFAULT_LIMIT_V
    call l_get_jlim
    mv a4, a0
    mv a0, s1
    mv a1, s4
    mv a2, sp
    addi a3, sp, 512
    mv a5, s5
    call pm_exec_find
Ltfe_ret:
    tail pm_ep_24

.p2align 2
l_tool_grep_exec:
    mv t0, ra
    call pm_pro_24s
    addi sp, sp, -1584
    mv a0, s3
    li a1, TS_PATTERN
    li a2, 0
    addi a3, sp, 32
    call l_jstr_p
    bnez a0, Ltge_has_pat
    li a0, TS_MISSING_PAT
    call l_ts_err
    j Ltge_ret
Ltge_has_pat:
    mv a0, s3
    li a1, TS_PATH
    li a2, TS_DOT
    addi a3, sp, 544
    call l_jstr_p
    mv a0, s3
    li a1, TS_GLOB
    li a2, 0
    addi a3, sp, 1056
    call l_jstr_p
    mv s6, a0
    sd zero, 1568(sp)
    sh zero, 1576(sp)
    mv a0, s3
    li a1, TS_IGNORECASE
    addi a2, sp, 1576
    call pm_jgb
    mv a0, s3
    li a1, TS_LITERAL
    addi a2, sp, 1577
    call pm_jgb
    mv a0, s3
    li a1, TS_CONTEXT
    addi a2, sp, 1568
    call pm_jgn
    mv a0, s3
    li a1, PM_GREP_DEFAULT_LIMIT_V
    call l_get_jlim
    sd a0, 0(sp)
    li t0, 1
    sd t0, 8(sp)
    sd s5, 16(sp)
    fld fa0, 1568(sp)
    fcvt.d.w ft0, zero
    flt.d t0, ft0, fa0
    li a7, 0
    beqz t0, Ltge_ctx_ok
    fcvt.lu.d a7, fa0, rtz
Ltge_ctx_ok:
    mv a0, s1
    mv a1, s4
    addi a2, sp, 32
    addi a3, sp, 544
    addi a4, sp, 1056
    bnez s6, Ltge_glob_ok
    li a4, 0
Ltge_glob_ok:
    lbu a5, 1576(sp)
    lbu a6, 1577(sp)
    call pm_exec_grep
Ltge_ret:
    tail pm_ep_24

.p2align 2
l_tool_bash_exec:
    mv t0, ra
    call pm_pro_26s
    addi sp, sp, -32
    mv s6, a7
    sd zero, 0(sp)
    sd zero, 8(sp)
    sd zero, 16(sp)
    mv a0, s3
    li a1, TS_COMMAND
    mv a2, sp
    call pm_jgs
    bnez a0, Ltbe_has_cmd
    li a0, TS_MISSING_CMD
    call l_ts_err
    j Ltbe_ret
Ltbe_has_cmd:
    ld a0, 0(sp)
    ld a1, 8(sp)
    call strndup
    mv s7, a0
    mv a0, s3
    li a1, TS_TIMEOUT
    addi a2, sp, 16
    call pm_jgn
    fld fa0, 16(sp)
    mv a0, s1
    mv a1, s4
    mv a2, s7
    mv a3, s6
    mv a4, s5
    call pm_exec_bash
    mv a0, s7
    call free
Ltbe_ret:
    tail pm_ep_26

.globl pm_tool_registry_init
.p2align 2
pm_tool_registry_init:
    mv t0, ra
    call pm_pro_20m
    li a1, SZ_PM_TOOL_REG
    call pm_zero
    li a0, 128
    li a1, SZ_PM_TOOL_SLOT
    call calloc
    sd a0, OFF_TTBL_SLOTS(s1)
    li t0, 127
    sd t0, OFF_TTBL_MASK(s1)
    tail pm_ep_20

.globl pm_tool_registry_destroy
.p2align 2
pm_tool_registry_destroy:
    li a1, 1
    li a2, SZ_PM_TOOL_REG
    j l_free_mask_zero

.globl pm_tool_registry_add
.p2align 2
pm_tool_registry_add:
    mv t0, ra
    call pm_pro_26m
    li t0, OFF_TREG_COUNT
    add t0, s1, t0
    ld s3, 0(t0)
    li t1, PM_MAX_TOOLS_V
    bltu s3, t1, Ltra_space
    tail pm_ep_26_m1
Ltra_space:
    addi t1, s3, 1
    sd t1, 0(t0)
    addi a0, s1, OFF_TREG_TOOLS
    slli t0, s3, 7
    add a0, a0, t0
    mv a1, s2
    li a2, SZ_PM_TOOL_DEF
    call memcpy
    ld s4, OFF_TDEF_NAME(s2)
    mv a0, s4
    call strlen
    mv s5, a0
    mv a0, s4
    mv a1, s5
    call pm_fnv1a64
    mv s6, a0
    bnez s6, Ltra_h_ok
    li s6, 1
Ltra_h_ok:
    ld s7, OFF_TTBL_SLOTS(s1)
    ld s8, OFF_TTBL_MASK(s1)
    and t0, s6, s8
Ltra_probe:
    slli t1, t0, 5
    add t1, s7, t1
    ld t2, OFF_TSLOT_HASH(t1)
    beqz t2, Ltra_fill
    addi t0, t0, 1
    and t0, t0, s8
    j Ltra_probe
Ltra_fill:
    sd s6, OFF_TSLOT_HASH(t1)
    sd s4, OFF_TSLOT_NAME(t1)
    sw s5, OFF_TSLOT_LEN(t1)
    sw s3, OFF_TSLOT_IDX(t1)
    li t2, 0
    li t3, 8
    bgtu s5, t3, Ltra_inline_done
    li t3, 0
Ltra_pack:
    bgeu t3, s5, Ltra_inline_done
    add t4, s4, t3
    lbu t4, 0(t4)
    slli t5, t3, 3
    sll t4, t4, t5
    or t2, t2, t4
    addi t3, t3, 1
    j Ltra_pack
Ltra_inline_done:
    sd t2, OFF_TSLOT_INLINE(t1)
    ld t0, OFF_TTBL_COUNT(s1)
    addi t0, t0, 1
    sd t0, OFF_TTBL_COUNT(s1)
    sext.w a0, s3
    tail pm_ep_26

.globl pm_tool_registry_find
.p2align 2
pm_tool_registry_find:
    mv t0, ra
    call pm_pro_22m
    mv a0, s2
    mv a1, s3
    call pm_fnv1a64
    mv a1, a0
    mv a0, s1
    mv a2, s2
    mv a3, s3
    call pm_tool_dispatch_asm
    sext.w a0, a0
    bltz a0, Ltrf_null
    li t0, OFF_TREG_COUNT
    add t0, s1, t0
    ld t1, 0(t0)
    bgeu a0, t1, Ltrf_null
    addi t0, s1, OFF_TREG_TOOLS
    slli t1, a0, 7
    add a0, t0, t1
    tail pm_ep_22
Ltrf_null:
    tail pm_ep_22_0

.globl pm_register_builtin_tools
.p2align 2
pm_register_builtin_tools:
    mv t0, ra
    call pm_pro_24m
    call pm_str_ensure
    addi sp, sp, -128
    call pm_str_base
    li t0, TS_BUILTIN_SPECS
    add s2, a0, t0
    li t0, TS_BUILTIN_MODES
    add s3, a0, t0
    lla s6, Ltools_exec_tbl
    li s4, 0
Lrbt_loop:
    li t0, 8
    bgeu s4, t0, Lrbt_ret
    mv a0, sp
    li a1, SZ_PM_TOOL_DEF
    call pm_zero
    sd s2, OFF_TDEF_NAME(sp)
    sd s2, OFF_TDEF_LABEL(sp)
    sd s2, OFF_TDEF_DESC(sp)
    mv a0, s2
    call pm_cstr_next
    mv s2, a0
    li s5, 0
Lrbt_req:
    li t0, 2
    bgeu s5, t0, Lrbt_req_done
    lbu t0, 0(s2)
    beqz t0, Lrbt_req_adv
    ld t1, OFF_TDEF_REQ_CNT(sp)
    addi t2, sp, OFF_TDEF_REQ
    slli t3, t1, 3
    add t2, t2, t3
    sd s2, 0(t2)
    addi t1, t1, 1
    sd t1, OFF_TDEF_REQ_CNT(sp)
Lrbt_req_adv:
    mv a0, s2
    call pm_cstr_next
    mv s2, a0
    addi s5, s5, 1
    j Lrbt_req
Lrbt_req_done:
    add t0, s3, s4
    lbu t0, 0(t0)
    sw t0, OFF_TDEF_MODE(sp)
    li t0, 2
    bne s4, t0, Lrbt_no_prep
    lla t0, l_tool_edit_prepare_args
    sd t0, OFF_TDEF_PREP(sp)
Lrbt_no_prep:
    li t0, 7
    beq s4, t0, Lrbt_sub
    slli t1, s4, 3
    add t1, s6, t1
    ld t0, 0(t1)
    j Lrbt_setex
Lrbt_sub:
    la t0, pm_exec_subagent_tool
Lrbt_setex:
    sd t0, OFF_TDEF_EXEC(sp)
    mv a0, s1
    mv a1, sp
    call pm_tool_registry_add
    addi s4, s4, 1
    j Lrbt_loop
Lrbt_ret:
    tail pm_ep_24

.section .data.rel.ro
.p2align 3
Ltools_exec_tbl:
    .quad l_tool_read_exec
    .quad l_tool_write_exec
    .quad l_tool_edit_exec
    .quad l_tool_ls_exec
    .quad l_tool_find_exec
    .quad l_tool_grep_exec
    .quad l_tool_bash_exec

.section .note.GNU-stack,"",@progbits

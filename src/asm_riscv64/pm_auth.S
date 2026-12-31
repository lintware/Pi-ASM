.include "pm_asm_abi_linux_riscv64.inc"
.include "pm_common_defs.inc"

.equ CMD_CACHE_MAX, 4
.equ OFF_CC_USED, 0
.equ OFF_CC_OK, 4
.equ OFF_CC_CMD, 8
.equ OFF_CC_VAL, 264
.equ SZ_CC_SLOT, 8464

.equ LOCK_SLOT_MAX, 8
.equ OFF_LS_USED, 0
.equ OFF_LS_STOP, 4
.equ OFF_LS_DEV, 8
.equ OFF_LS_INO, 16
.equ OFF_LS_TH, 24
.equ OFF_LS_PATH, 32
.equ SZ_LOCK_SLOT, 1088

.section .rodata
.p2align 1
Ldec_prov_tbl:
    .hword OFF_PM_ID, 32
    .hword OFF_PM_NAME, 40
    .hword OFF_PM_MODEL, 64
    .hword OFF_PM_URL, 128
    .hword OFF_PM_ENVK, 40

.text

.p2align 2
l_lock_spin_acq:
    lla t0, Llock_tbl_spin
    li t1, 1
Llsa_try:
    amoswap.d.aq t2, t1, (t0)
    beqz t2, Llsa_ok
Llsa_spin:
    ld t2, 0(t0)
    bnez t2, Llsa_spin
    j Llsa_try
Llsa_ok:
    ret

.p2align 2
l_lock_spin_rel:
    lla t0, Llock_tbl_spin
    amoswap.d.rl zero, zero, (t0)
    ret

.p2align 2
l_lock_renew_fn:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -160
    call pm_now_ms
    mv s2, a0
Llr_loop:
    lw t0, OFF_LS_STOP(s1)
    fence r, rw
    bnez t0, Llr_done
    li a0, 2000
    call usleep
    lw t0, OFF_LS_STOP(s1)
    fence r, rw
    bnez t0, Llr_done
    call pm_now_ms
    sub t0, a0, s2
    li t1, 5000
    bltu t0, t1, Llr_loop
    mv s2, a0
    addi a0, s1, OFF_LS_PATH
    mv a1, sp
    call lstat
    bnez a0, Llr_done
    ld t0, OFF_STAT_DEV(sp)
    ld t1, OFF_LS_DEV(s1)
    bne t0, t1, Llr_done
    ld t0, OFF_STAT_INO(sp)
    ld t1, OFF_LS_INO(s1)
    bne t0, t1, Llr_done
    addi a0, s1, OFF_LS_PATH
    li a1, 0
    call utimes
    j Llr_loop
Llr_done:
    tail pm_ep_22_0

.p2align 2
l_decode_prov:
    mv t0, ra
    call pm_pro_24m
    mv a0, s2
    li a1, SZ_PM_PMETA
    call pm_zero
    lbu t0, 0(s1)
    sw t0, OFF_PM_KIND(s2)
    lbu t0, 1(s1)
    sw t0, OFF_PM_FLAGS(s2)
    lbu t0, 2(s1)
    lbu t1, 3(s1)
    slli t1, t1, 8
    or t0, t0, t1
    li t1, 1000
    mulw t0, t0, t1
    sw t0, OFF_PM_CTXW(s2)
    addi s1, s1, 4
    lla s3, Ldec_prov_tbl
    li s4, 5
Ldp_l:
    lhu t0, 0(s3)
    lhu a2, 2(s3)
    addi s3, s3, 4
    add a0, s2, t0
    mv a1, s1
    call pm_scpy
    mv a0, s1
    call pm_cstr_next
    mv s1, a0
    addiw s4, s4, -1
    bnez s4, Ldp_l
    tail pm_ep_24

.globl pm_auth_provider_count
.p2align 2
pm_auth_provider_count:
    li a0, PM_AUTH_PROV_COUNT
    ret

.globl pm_auth_provider_get
.p2align 2
pm_auth_provider_get:
    mv t0, ra
    call pm_pro_24m
    beqz s2, Lapg_no
    li t0, PM_AUTH_PROV_COUNT
    bgeu s1, t0, Lapg_no
    call pm_str_ensure
    li a0, AS_PROV_TBL
    call pm_sp
    mv s3, a0
    li s4, 0
Lapg_sk:
    bgeu s4, s1, Lapg_dec
    lbu t0, 0(s3)
    li t1, 0xff
    beq t0, t1, Lapg_no
    addi s3, s3, 4
    li s5, 5
Lapg_sks:
    mv a0, s3
    call pm_cstr_next
    mv s3, a0
    addiw s5, s5, -1
    bnez s5, Lapg_sks
    addi s4, s4, 1
    j Lapg_sk
Lapg_dec:
    lbu t0, 0(s3)
    li t1, 0xff
    beq t0, t1, Lapg_no
    mv a0, s3
    mv a1, s2
    call l_decode_prov
    tail pm_ep_24_1
Lapg_no:
    tail pm_ep_24_0

.globl pm_auth_provider_find
.p2align 2
pm_auth_provider_find:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -336
    beqz s1, Lapf_no
    lbu t0, 0(s1)
    beqz t0, Lapf_no
    li s3, 0
    li s4, -1
Lapf_l:
    li t0, PM_AUTH_PROV_COUNT
    bgeu s3, t0, Lapf_fb
    mv a0, s3
    mv a1, sp
    call pm_auth_provider_get
    beqz a0, Lapf_fb
    addi a0, sp, OFF_PM_ID
    mv a1, s1
    call strcasecmp
    beqz a0, Lapf_hit
    bgez s4, Lapf_nx
    addi a0, sp, OFF_PM_NAME
    mv a1, s1
    call strcasecmp
    bnez a0, Lapf_nx
    sext.w s4, s3
Lapf_nx:
    addi s3, s3, 1
    j Lapf_l
Lapf_hit:
    beqz s2, Lapf_hret
    mv a0, s2
    mv a1, sp
    li a2, SZ_PM_PMETA
    call memcpy
Lapf_hret:
    sext.w a0, s3
    tail pm_ep_26
Lapf_fb:
    bltz s4, Lapf_no
    beqz s2, Lapf_fret
    mv a0, s4
    mv a1, s2
    call pm_auth_provider_get
Lapf_fret:
    sext.w a0, s4
    tail pm_ep_26
Lapf_no:
    tail pm_ep_26_m1

.globl pm_auth_agent_dir
.p2align 2
pm_auth_agent_dir:
    mv t0, ra
    call pm_pro_26m
    beqz s1, Laad_0
    li t0, 4
    bltu s2, t0, Laad_0
    sb zero, 0(s1)
    call pm_str_ensure
    li a0, AS_AGENT_DIR_ENV
    call pm_senv
    mv s3, a0
    beqz s3, Laad_home
    lbu t0, 0(s3)
    beqz t0, Laad_home
    li t1, 0x7e
    bne t0, t1, Laad_cp_env
    lbu t2, 1(s3)
    beqz t2, Laad_tilde
    li t1, 0x2f
    bne t2, t1, Laad_cp_env
Laad_tilde:
    addi s5, s3, 1
    j Laad_join_home
Laad_cp_env:
    mv a0, s3
    call strlen
    mv s4, a0
    bgeu s4, s2, Laad_0
    mv a0, s1
    mv a1, s3
    addi a2, s4, 1
    call memcpy
    j Laad_trim
Laad_home:
    li a0, AS_PI_AGENT_REL
    call pm_sp
    mv s5, a0
Laad_join_home:
    li a0, AS_HOME
    call pm_senv
    beqz a0, Laad_0
    lbu t0, 0(a0)
    beqz t0, Laad_0
    mv s3, a0
    call strlen
    mv s4, a0
    mv a0, s5
    call strlen
    mv s6, a0
    add s7, s4, s6
    bgeu s7, s2, Laad_0
    mv a0, s1
    mv a1, s3
    mv a2, s4
    call memcpy
    add a0, s1, s4
    mv a1, s5
    addi a2, s6, 1
    call memcpy
Laad_trim:
    mv a0, s1
    call strlen
    mv s4, a0
Laad_tl:
    li t0, 1
    bleu s4, t0, Laad_ret
    addi t0, s4, -1
    add t1, s1, t0
    lbu t2, 0(t1)
    li t3, 0x2f
    bne t2, t3, Laad_ret
    sb zero, 0(t1)
    mv s4, t0
    j Laad_tl
Laad_ret:
    sext.w a0, s4
    tail pm_ep_26
Laad_0:
    beqz s1, Laad_0r
    beqz s2, Laad_0r
    sb zero, 0(s1)
Laad_0r:
    tail pm_ep_26_0

.globl pm_auth_path
.p2align 2
pm_auth_path:
    mv t0, ra
    call pm_pro_24m
    beqz s1, Lap_0
    li t0, 16
    bltu s2, t0, Lap_0
    mv a0, s1
    mv a1, s2
    call pm_auth_agent_dir
    beqz a0, Lap_0
    mv s3, a0
    li a0, AS_AUTH_FILE
    call pm_sp
    mv s4, a0
    call strlen
    mv s5, a0
    add t0, s3, s5
    bgeu t0, s2, Lap_0
    add a0, s1, s3
    mv a1, s4
    addi a2, s5, 1
    call memcpy
    add a0, s3, s5
    sext.w a0, a0
    tail pm_ep_24
Lap_0:
    beqz s1, Lap_0r
    beqz s2, Lap_0r
    sb zero, 0(s1)
Lap_0r:
    tail pm_ep_24_0

.p2align 2
l_mkdir_p_0700:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -1040
    beqz s1, Lmp_ret
    mv a0, s1
    call strlen
    li t0, 1024
    bgeu a0, t0, Lmp_ret
    mv a0, sp
    mv a1, s1
    li a2, 1024
    call pm_scpy
    li s2, 1
Lmp_l:
    add t0, sp, s2
    lbu t1, 0(t0)
    beqz t1, Lmp_fin
    li t2, 0x2f
    bne t1, t2, Lmp_nx
    sb zero, 0(t0)
    mv a0, sp
    li a1, 0x1c0
    call mkdir
    add t0, sp, s2
    li t2, 0x2f
    sb t2, 0(t0)
Lmp_nx:
    addi s2, s2, 1
    j Lmp_l
Lmp_fin:
    mv a0, sp
    li a1, 0x1c0
    call mkdir
    bnez a0, Lmp_ret
    mv a0, sp
    li a1, 0x1c0
    call chmod
Lmp_ret:
    tail pm_ep_22

.p2align 2
l_mkdir_parent_0700:
    mv t0, ra
    call pm_pro_20m
    addi sp, sp, -1040
    mv a0, sp
    mv a1, s1
    li a2, 1024
    call pm_scpy
    mv a0, sp
    li a1, 0x2f
    call strrchr
    beqz a0, Lmpp_ret
    sb zero, 0(a0)
    mv a0, sp
    call l_mkdir_p_0700
Lmpp_ret:
    tail pm_ep_20

.globl pm_auth_lock
.p2align 2
pm_auth_lock:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -176
    beqz s1, Lalk_fail
    beqz s2, Lalk_fail
    li t0, 16
    bltu s3, t0, Lalk_fail
    call pm_str_ensure
    mv a0, s1
    call strlen
    mv s5, a0
    addi t0, s5, 6
    bltu s3, t0, Lalk_fail
    li t1, 1056
    bltu t1, t0, Lalk_fail
    mv a0, s1
    call l_mkdir_parent_0700
    mv a0, s2
    mv a1, s1
    mv a2, s5
    call memcpy
    li a0, AS_LOCK_SFX
    call pm_sp
    mv a1, a0
    add a0, s2, s5
    li a2, 6
    call memcpy
    sext.w s4, s4
    bgtz s4, Lalk_tmo_ok
    li s4, 30000
Lalk_tmo_ok:
    call pm_now_ms
    add s6, a0, s4
Lalk_try:
    mv a0, s2
    li a1, 0x1c0
    call mkdir
    beqz a0, Lalk_got
    call __errno_location
    lw t0, 0(a0)
    li t1, SYS_EEXIST
    bne t0, t1, Lalk_fail
    mv a0, s2
    addi a1, sp, 16
    call lstat
    bnez a0, Lalk_wait
    ld s7, (16 + OFF_STAT_MTIME_SEC)(sp)
    li t0, 1000
    mul s7, s7, t0
    call pm_now_ms
    sub t0, a0, s7
    li t1, 30000
    ble t0, t1, Lalk_wait
    mv a0, s2
    call rmdir
    beqz a0, Lalk_try
Lalk_wait:
    call pm_now_ms
    bgeu a0, s6, Lalk_fail
    li a0, 20000
    call usleep
    j Lalk_try
Lalk_got:
    mv a0, s2
    addi a1, sp, 16
    call lstat
    bnez a0, Lalk_ok
    ld s7, (16 + OFF_STAT_DEV)(sp)
    ld s8, (16 + OFF_STAT_INO)(sp)
    call l_lock_spin_acq
    lla s9, Llock_slots
    li s10, 0
Lalk_sl:
    li t0, LOCK_SLOT_MAX
    bgeu s10, t0, Lalk_sl_none
    li t0, SZ_LOCK_SLOT
    mul t1, s10, t0
    add t1, s9, t1
    lw t2, OFF_LS_USED(t1)
    beqz t2, Lalk_sl_hit
    addi s10, s10, 1
    j Lalk_sl
Lalk_sl_hit:
    mv s9, t1
    li t0, 1
    sw t0, OFF_LS_USED(s9)
    fence rw, w
    sw zero, OFF_LS_STOP(s9)
    sd s7, OFF_LS_DEV(s9)
    sd s8, OFF_LS_INO(s9)
    sd zero, OFF_LS_TH(s9)
    addi a0, s9, OFF_LS_PATH
    mv a1, s2
    li a2, 1056
    call pm_scpy
    call l_lock_spin_rel
    addi a0, s9, OFF_LS_TH
    li a1, 0
    lla a2, l_lock_renew_fn
    mv a3, s9
    call pthread_create
    beqz a0, Lalk_ok
    sd zero, OFF_LS_TH(s9)
    j Lalk_ok
Lalk_sl_none:
    call l_lock_spin_rel
Lalk_ok:
    tail pm_ep_28_0
Lalk_fail:
    tail pm_ep_28_m1

.globl pm_auth_unlock
.p2align 2
pm_auth_unlock:
    beqz a0, Lau_ret0
    lbu t0, 0(a0)
    beqz t0, Lau_ret0
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -160
    call l_lock_spin_acq
    lla s2, Llock_slots
    li s3, 0
    li s4, 0
Lau_find:
    li t0, LOCK_SLOT_MAX
    bgeu s3, t0, Lau_f_done
    li t0, SZ_LOCK_SLOT
    mul t0, s3, t0
    add s5, s2, t0
    lw t0, OFF_LS_USED(s5)
    beqz t0, Lau_fnx
    addi a0, s5, OFF_LS_PATH
    mv a1, s1
    call strcmp
    bnez a0, Lau_fnx
    mv s4, s5
    li t0, 1
    fence rw, w
    sw t0, OFF_LS_STOP(s4)
    j Lau_f_done
Lau_fnx:
    addi s3, s3, 1
    j Lau_find
Lau_f_done:
    call l_lock_spin_rel
    beqz s4, Lau_end
    ld s5, OFF_LS_TH(s4)
    beqz s5, Lau_chk_ino
    mv a0, s5
    li a1, 0
    call pthread_join
Lau_chk_ino:
    ld s6, OFF_LS_DEV(s4)
    ld s7, OFF_LS_INO(s4)
    mv a0, s1
    mv a1, sp
    call lstat
    bnez a0, Lau_clr
    ld t0, OFF_STAT_DEV(sp)
    bne t0, s6, Lau_clr
    ld t0, OFF_STAT_INO(sp)
    bne t0, s7, Lau_clr
    mv a0, s1
    call rmdir
Lau_clr:
    call l_lock_spin_acq
    mv a0, s4
    li a1, SZ_LOCK_SLOT
    call pm_zero
    call l_lock_spin_rel
Lau_end:
    tail pm_ep_26
Lau_ret0:
    ret

.p2align 2
l_read_file_raw:
    li a3, 0
    j pm_auth_read_file_raw

.globl pm_auth_read_file_raw
.p2align 2
pm_auth_read_file_raw:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -176
    beqz s2, Lrfr_nol0
    sd zero, 0(s2)
Lrfr_nol0:
    li t0, -1
    beqz s3, Lrfr_noex
    sw t0, 0(s3)
Lrfr_noex:
    bnez s4, Lrfr_open
    li s4, 0x400000
Lrfr_open:
    mv a0, s1
    li a1, (SYS_O_RDONLY | SYS_O_CLOEXEC)
    li a2, 0
    call open
    bgez a0, Lrfr_open_ok
    call __errno_location
    lw t0, 0(a0)
    li t1, SYS_ENOENT
    bne t0, t1, Lrfr_miss
    beqz s3, Lrfr_miss
    li t0, 1
    sw t0, 0(s3)
    j Lrfr_miss
Lrfr_open_ok:
    mv s8, a0
    addi a1, sp, 16
    call fstat
    bnez a0, Lrfr_cl
    ld s5, (16 + OFF_STAT_SIZE)(sp)
    bnez s5, Lrfr_sz_nz
    beqz s3, Lrfr_cl
    li t0, 1
    sw t0, 0(s3)
    j Lrfr_cl
Lrfr_sz_nz:
    bltz s5, Lrfr_cl
    bltu s4, s5, Lrfr_cl
    addi a0, s5, 1
    call malloc
    beqz a0, Lrfr_cl
    mv s6, a0
    li s7, 0
Lrfr_rd:
    bgeu s7, s5, Lrfr_eof
    mv a0, s8
    add a1, s6, s7
    sub a2, s5, s7
    call read
    bgtz a0, Lrfr_rd_add
    beqz a0, Lrfr_eof
    call __errno_location
    lw t0, 0(a0)
    li t1, SYS_EINTR
    beq t0, t1, Lrfr_rd
    mv a0, s6
    mv a1, s5
    call pm_zero_free
    j Lrfr_cl
Lrfr_rd_add:
    add s7, s7, a0
    j Lrfr_rd
Lrfr_eof:
    add t0, s6, s7
    sb zero, 0(t0)
    mv a0, s8
    call close
    li t0, 3
    bltu s7, t0, Lrfr_nobom
    lbu t0, 0(s6)
    li t1, 0xef
    bne t0, t1, Lrfr_nobom
    lbu t0, 1(s6)
    li t1, 0xbb
    bne t0, t1, Lrfr_nobom
    lbu t0, 2(s6)
    li t1, 0xbf
    bne t0, t1, Lrfr_nobom
    addi s7, s7, -3
    mv a0, s6
    addi a1, s6, 3
    addi a2, s7, 1
    call memmove
Lrfr_nobom:
    beqz s2, Lrfr_nol1
    sd s7, 0(s2)
Lrfr_nol1:
    beqz s3, Lrfr_okret
    sw zero, 0(s3)
Lrfr_okret:
    mv a0, s6
    tail pm_ep_26
Lrfr_cl:
    mv a0, s8
    call close
Lrfr_miss:
    tail pm_ep_26_0

.p2align 2
l_is_all_ws:
    li t0, 0
Liaw_l:
    bgeu t0, a1, Liaw_yes
    add t1, a0, t0
    lbu t2, 0(t1)
    li t3, 0x20
    beq t2, t3, Liaw_nx
    li t3, 0x09
    beq t2, t3, Liaw_nx
    li t3, 0x0a
    beq t2, t3, Liaw_nx
    li t3, 0x0d
    bne t2, t3, Liaw_no
Liaw_nx:
    addi t0, t0, 1
    j Liaw_l
Liaw_yes:
    li a0, 1
    ret
Liaw_no:
    li a0, 0
    ret

.p2align 2
l_jgs_cp:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -16
    mv a0, s1
    mv a1, s2
    mv a2, sp
    call pm_jgs
    beqz a0, Ljgc_0
    ld a1, 0(sp)
    ld a2, 8(sp)
    bgeu a2, s4, Ljgc_ovf
    mv a0, s3
    mv a3, s4
    call pm_scpy_n
    tail pm_ep_22_1
Ljgc_0:
    tail pm_ep_22_0
Ljgc_ovf:
    tail pm_ep_22_m1

.p2align 2
l_parse_cred_obj:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -32
    mv a0, s2
    li a1, SZ_PM_AUTH_CRED
    call pm_zero
    mv a0, s1
    li a1, AS_K_TYPE
    mv a2, sp
    call pm_jgs
    beqz a0, Lpco_0
    ld a0, 0(sp)
    ld a1, 8(sp)
    li a2, AS_V_API_KEY
    call pm_seq
    beqz a0, Lpco_chk_oa
    li t0, 1
    sw t0, OFF_AC_TYPE(s2)
    mv a0, s1
    li a1, AS_K_KEY
    addi a2, s2, OFF_AC_KEY
    li a3, PM_AUTH_KEY_MAX_V
    call l_jgs_cp
    bltz a0, Lpco_ovf
    mv a0, s1
    li a1, AS_K_ENV
    call pm_jog
    beqz a0, Lpco_ok
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 5
    bne t0, t1, Lpco_ok
    ld s3, OFF_JVAL_OBJ_ENTRIES(a0)
    ld s4, OFF_JVAL_OBJ_COUNT(a0)
    li s5, 0
    li s6, 0
Lpco_el:
    bgeu s5, s4, Lpco_edone
    slli t0, s5, 1
    add t0, t0, s5
    slli t0, t0, 3
    add s7, s3, t0
    ld s8, OFF_JKV_VAL(s7)
    beqz s8, Lpco_enx
    lw t0, OFF_JVAL_TYPE(s8)
    li t1, 3
    bne t0, t1, Lpco_enx
    li t0, PM_AUTH_MAX_ENV_V
    bgeu s6, t0, Lpco_ovf
    ld t0, (OFF_JKV_KEY + 8)(s7)
    li t1, 48
    bgeu t0, t1, Lpco_ovf
    ld t0, (OFF_JVAL_STR + 8)(s8)
    li t1, PM_AUTH_ENV_VAL_MAX_V
    bgeu t0, t1, Lpco_ovf
    li t0, OFF_AC_ENV
    add s9, s2, t0
    li t0, SZ_PM_AUTH_ENV
    mul t0, s6, t0
    add s9, s9, t0
    addi a0, s9, OFF_AE_NAME
    ld a1, OFF_JKV_KEY(s7)
    ld a2, (OFF_JKV_KEY + 8)(s7)
    li a3, 48
    call pm_scpy_n
    addi a0, s9, OFF_AE_VAL
    ld a1, OFF_JVAL_STR(s8)
    ld a2, (OFF_JVAL_STR + 8)(s8)
    li a3, PM_AUTH_ENV_VAL_MAX_V
    call pm_scpy_n
    addi s6, s6, 1
Lpco_enx:
    addi s5, s5, 1
    j Lpco_el
Lpco_edone:
    sw s6, OFF_AC_ENV_CNT(s2)
    j Lpco_ok
Lpco_chk_oa:
    ld a0, 0(sp)
    ld a1, 8(sp)
    li a2, AS_V_OAUTH
    call pm_seq
    beqz a0, Lpco_0
    li t0, 2
    sw t0, OFF_AC_TYPE(s2)
    mv a0, s1
    li a1, AS_K_ACCESS
    addi a2, s2, OFF_AC_KEY
    li a3, PM_AUTH_KEY_MAX_V
    call l_jgs_cp
    bltz a0, Lpco_ovf
    mv a0, s1
    li a1, AS_K_REFRESH
    li t0, OFF_AC_REFRESH
    add a2, s2, t0
    li a3, PM_AUTH_REF_MAX_V
    call l_jgs_cp
    bltz a0, Lpco_ovf
    mv a0, s1
    li a1, AS_K_EXPIRES
    mv a2, sp
    call pm_jgn
    beqz a0, Lpco_oa_cid
    fld ft0, 0(sp)
    fcvt.l.d t0, ft0, rtz
    sd t0, OFF_AC_EXPIRES(s2)
Lpco_oa_cid:
    mv a0, s1
    li a1, AS_K_CLIENT_ID
    li t0, OFF_AC_EXTRA_ID
    add a2, s2, t0
    li a3, 128
    call l_jgs_cp
    bltz a0, Lpco_ovf
    bnez a0, Lpco_oa_sc
    mv a0, s1
    li a1, AS_K_ACCT_ID
    li t0, OFF_AC_EXTRA_ID
    add a2, s2, t0
    li a3, 128
    call l_jgs_cp
    bltz a0, Lpco_ovf
Lpco_oa_sc:
    mv a0, s1
    li a1, AS_K_SCOPE
    li t0, OFF_AC_EXTRA_SC
    add a2, s2, t0
    li a3, PM_AUTH_SCOPE_MAX_V
    call l_jgs_cp
    bltz a0, Lpco_ovf
    bnez a0, Lpco_ok
    mv a0, s1
    li a1, AS_K_SCOPES
    call pm_jog
    beqz a0, Lpco_ok
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 4
    bne t0, t1, Lpco_ok
    ld s3, OFF_JVAL_ARR_ITEMS(a0)
    ld s4, OFF_JVAL_ARR_COUNT(a0)
    li s5, 0
    li s6, 0
    li t0, OFF_AC_EXTRA_SC
    add s7, s2, t0
Lpco_scl:
    bgeu s5, s4, Lpco_sc_done
    slli t0, s5, 3
    add t0, s3, t0
    ld s8, 0(t0)
    beqz s8, Lpco_sc_nx
    lw t0, OFF_JVAL_TYPE(s8)
    li t1, 3
    bne t0, t1, Lpco_sc_nx
    ld s9, OFF_JVAL_STR(s8)
    ld s10, (OFF_JVAL_STR + 8)(s8)
    beqz s10, Lpco_sc_nx
    beqz s6, Lpco_sc_cp
    addi t0, s6, 1
    li t1, PM_AUTH_SCOPE_MAX_V
    bgeu t0, t1, Lpco_ovf
    add t1, s7, s6
    li t2, 0x20
    sb t2, 0(t1)
    mv s6, t0
Lpco_sc_cp:
    add t0, s6, s10
    li t1, PM_AUTH_SCOPE_MAX_V
    bgeu t0, t1, Lpco_ovf
    add a0, s7, s6
    mv a1, s9
    mv a2, s10
    call memcpy
    add s6, s6, s10
Lpco_sc_nx:
    addi s5, s5, 1
    j Lpco_scl
Lpco_sc_done:
    add t0, s7, s6
    sb zero, 0(t0)
Lpco_ok:
    tail pm_ep_28_1
Lpco_ovf:
    mv a0, s2
    call pm_auth_zero_cred
    tail pm_ep_28_m1
Lpco_0:
    tail pm_ep_28_0

.globl pm_auth_zero_cred
.p2align 2
pm_auth_zero_cred:
    beqz a0, Lazc_ret
    li a1, SZ_PM_AUTH_CRED
    tail pm_zero
Lazc_ret:
    ret

.globl pm_auth_read
.p2align 2
pm_auth_read:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -1088
    beqz s2, Lar_m1
    mv a0, s2
    call pm_auth_zero_cred
    beqz s1, Lar_0
    lbu t0, 0(s1)
    beqz t0, Lar_0
    call pm_str_ensure
    addi a0, sp, 48
    li a1, 1024
    call pm_auth_path
    beqz a0, Lar_m1
    addi a0, sp, 48
    mv a1, sp
    addi a2, sp, 8
    call l_read_file_raw
    mv s3, a0
    ld s4, 0(sp)
    bnez s3, Lar_got
    lw t0, 8(sp)
    li t1, 1
    beq t0, t1, Lar_0
    j Lar_m1
Lar_got:
    mv a0, s3
    mv a1, s4
    call l_is_all_ws
    bnez a0, Lar_free0
    addi a0, sp, 16
    li a1, 0
    mv a2, s3
    mv a3, s4
    call pm_parse_json_obj
    mv s5, a0
    li s6, -2
    beqz s5, Lar_clean
    li s6, 0
    mv a0, s5
    mv a1, s1
    call pm_json_obj_get
    beqz a0, Lar_clean
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 5
    bne t0, t1, Lar_clean
    mv a1, s2
    call l_parse_cred_obj
    mv s6, a0
Lar_clean:
    addi a0, sp, 16
    call pm_arena_zero_destroy
    mv a0, s3
    mv a1, s4
    call pm_zero_free
    sext.w a0, s6
    tail pm_ep_26
Lar_free0:
    mv a0, s3
    mv a1, s4
    call pm_zero_free
Lar_0:
    tail pm_ep_26_0
Lar_m1:
    tail pm_ep_26_m1

.p2align 2
l_emit_scopes_arr:
    mv t0, ra
    call pm_pro_26m
    li a1, AS_J_FSCOPES
    call pm_bcs19
    mv s3, s2
    li s4, 0
Lesa_skip:
    lbu t0, 0(s3)
    beqz t0, Lesa_end
    li t1, 0x20
    bltu t1, t0, Lesa_tok
    addi s3, s3, 1
    j Lesa_skip
Lesa_tok:
    mv s5, s3
Lesa_te:
    lbu t0, 0(s5)
    beqz t0, Lesa_emit
    li t1, 0x20
    bleu t0, t1, Lesa_emit
    addi s5, s5, 1
    j Lesa_te
Lesa_emit:
    beqz s4, Lesa_e0
    li a1, AS_J_ARR_SEP
    call pm_bcs19
Lesa_e0:
    li s4, 1
    mv a0, s1
    mv a1, s3
    sub a2, s5, s3
    call pm_buf_append_json_str
    mv s3, s5
    j Lesa_skip
Lesa_end:
    li a1, 0x5d
    call pm_bch19
    tail pm_ep_26

.p2align 2
l_emit_cred_json:
    mv t0, ra
    call pm_pro_24m
    mv s6, s3
    lw t0, OFF_AC_TYPE(s2)
    li t1, 2
    beq t0, t1, Lecj_oa
    li a1, AS_J_AK0
    call pm_bcs19
    lbu t0, OFF_AC_KEY(s2)
    beqz t0, Lecj_ak_env
    li a1, AS_J_FKEY
    addi a2, s2, OFF_AC_KEY
    call pm_bkv19
Lecj_ak_env:
    lwu s3, OFF_AC_ENV_CNT(s2)
    beqz s3, Lecj_end
    li a1, AS_J_FENV
    call pm_bcs19
    li s4, 0
Lecj_el:
    bgeu s4, s3, Lecj_eend
    beqz s4, Lecj_en0
    li a1, AS_J_SEP
    call pm_bcs19
Lecj_en0:
    li t0, OFF_AC_ENV
    add s5, s2, t0
    li t0, SZ_PM_AUTH_ENV
    mul t0, s4, t0
    add s5, s5, t0
    li a1, AS_J_IND6
    addi a2, s5, OFF_AE_NAME
    call pm_bkv19
    li a1, AS_J_COL
    addi a2, s5, OFF_AE_VAL
    call pm_bkv19
    addi s4, s4, 1
    j Lecj_el
Lecj_eend:
    li a1, AS_J_ENV_END
    call pm_bcs19
    j Lecj_end
Lecj_oa:
    li a1, AS_J_OA0
    call pm_bcs19
    li a1, AS_J_FACC
    addi a2, s2, OFF_AC_KEY
    call pm_bkv19
    li a1, AS_J_FREF
    li t0, OFF_AC_REFRESH
    add a2, s2, t0
    call pm_bkv19
    li a1, AS_J_FEXP
    call pm_bcs19
    mv a0, s1
    ld a1, OFF_AC_EXPIRES(s2)
    call pm_buf_append_i64
    li t0, OFF_AC_EXTRA_ID
    add t0, s2, t0
    lbu t0, 0(t0)
    beqz t0, Lecj_oa_sc
    li s4, AS_J_FCID
    beqz s6, Lecj_oa_cidk
    mv a0, s6
    li a1, AS_CODEX_ID
    call pm_scmp
    bnez a0, Lecj_oa_cidk
    li s4, AS_J_FAID
Lecj_oa_cidk:
    mv a1, s4
    li t0, OFF_AC_EXTRA_ID
    add a2, s2, t0
    call pm_bkv19
Lecj_oa_sc:
    li t0, OFF_AC_EXTRA_SC
    add t0, s2, t0
    lbu t0, 0(t0)
    beqz t0, Lecj_end
    beqz s6, Lecj_oa_sc_str
    mv a0, s6
    li a1, AS_OPENAI_ID
    call pm_scmp
    beqz a0, Lecj_oa_sc_arr
    mv a0, s6
    li a1, AS_CHATGPT_ID
    call pm_scmp
    bnez a0, Lecj_oa_sc_str
Lecj_oa_sc_arr:
    mv a0, s1
    li t0, OFF_AC_EXTRA_SC
    add a1, s2, t0
    call l_emit_scopes_arr
    j Lecj_end
Lecj_oa_sc_str:
    li a1, AS_J_FSCP
    li t0, OFF_AC_EXTRA_SC
    add a2, s2, t0
    call pm_bkv19
Lecj_end:
    li a1, AS_J_OBJ_END
    call pm_bcs19
    tail pm_ep_24

.p2align 2
l_resolve_write_target:
    mv t0, ra
    call pm_pro_24m
    addi sp, sp, -1216
    mv a0, s1
    li a1, 0
    call realpath
    beqz a0, Lrwt_no_rp
    mv s4, a0
    call strlen
    mv s5, a0
    bgeu s5, s3, Lrwt_rp_err
    mv a0, s2
    mv a1, s4
    addi a2, s5, 1
    call memcpy
    mv a0, s4
    call free
    j Lrwt_ok
Lrwt_rp_err:
    mv a0, s4
    call free
    j Lrwt_err
Lrwt_no_rp:
    mv a0, s1
    mv a1, sp
    call lstat
    bnez a0, Lrwt_orig
    lwu t0, OFF_STAT_MODE(sp)
    li t1, SYS_S_IFMT
    and t0, t0, t1
    li t1, SYS_S_IFLNK
    bne t0, t1, Lrwt_orig
    mv a0, s1
    addi a1, sp, 160
    li a2, 1023
    call readlink
    blez a0, Lrwt_orig
    addi t0, sp, 160
    add t1, t0, a0
    sb zero, 0(t1)
    mv s4, a0
    lbu t1, 0(t0)
    li t2, 0x2f
    bne t1, t2, Lrwt_rel
    bgeu s4, s3, Lrwt_err
    mv a0, s2
    addi a1, sp, 160
    addi a2, s4, 1
    call memcpy
    j Lrwt_mkp
Lrwt_rel:
    mv a0, s1
    li a1, 0x2f
    call strrchr
    beqz a0, Lrwt_orig
    sub s5, a0, s1
    addi s5, s5, 1
    add t0, s5, s4
    bgeu t0, s3, Lrwt_err
    mv a0, s2
    mv a1, s1
    mv a2, s5
    call memcpy
    add a0, s2, s5
    addi a1, sp, 160
    addi a2, s4, 1
    call memcpy
Lrwt_mkp:
    mv a0, s2
    call l_mkdir_parent_0700
    j Lrwt_ok
Lrwt_orig:
    mv a0, s1
    call strlen
    bgeu a0, s3, Lrwt_err
    mv a1, s1
    addi a2, a0, 1
    mv a0, s2
    call memcpy
Lrwt_ok:
    tail pm_ep_24_0
Lrwt_err:
    tail pm_ep_24_m1

.globl pm_auth_atomic_write
.p2align 2
pm_auth_atomic_write:
    mv t0, ra
    call pm_pro_24m
    addi sp, sp, -1088
    call pm_str_ensure
    call getpid
    mv s4, a0
    call arc4random
    mv s5, a0
    mv a0, sp
    li a1, 1088
    li a2, AS_TMP_FMT
    mv a3, s1
    mv a4, s4
    mv a5, s5
    call pm_snpr_id
    blez a0, Laaw_err
    li t0, 1088
    bge a0, t0, Laaw_err
    mv a0, sp
    li a1, (SYS_O_WRONLY | SYS_O_CREAT | SYS_O_EXCL | SYS_O_CLOEXEC)
    li a2, 0x180
    call open
    mv s4, a0
    bltz s4, Laaw_err
    mv a0, s4
    li a1, 0x180
    call fchmod
    mv a0, s4
    mv a1, s2
    mv a2, s3
    call pm_write_all
    mv s5, a0
    mv a0, s4
    call fsync
    mv a0, s4
    call close
    bnez s5, Laaw_unlk
    mv a0, sp
    mv a1, s1
    call rename
    beqz a0, Laaw_ok
Laaw_unlk:
    mv a0, sp
    call unlink
Laaw_err:
    tail pm_ep_24_m1
Laaw_ok:
    tail pm_ep_24_0

.p2align 2
l_auth_modify:
    mv t0, ra
    call pm_pro_28m
    li t0, -3328
    add sp, sp, t0
    sw s3, 120(sp)
    beqz s1, Lam_m1
    lbu t0, 0(s1)
    beqz t0, Lam_m1
    call pm_str_ensure
    addi a0, sp, 128
    li a1, 1024
    call pm_auth_path
    beqz a0, Lam_m1
    lw t0, 120(sp)
    beqz t0, Lam_nolock
    addi a0, sp, 128
    addi a1, sp, 1152
    li a2, 1056
    li a3, 30000
    call pm_auth_lock
    bnez a0, Lam_m1
    j Lam_read
Lam_nolock:
    addi a0, sp, 128
    call l_mkdir_parent_0700
Lam_read:
    addi a0, sp, 128
    mv a1, sp
    addi a2, sp, 8
    call l_read_file_raw
    mv s3, a0
    ld s4, 0(sp)
    bnez s3, Lam_have_f
    lw t0, 8(sp)
    li t1, 1
    beq t0, t1, Lam_have_f
    li s10, -1
    j Lam_unl
Lam_have_f:
    sd zero, 16(sp)
    sd zero, 24(sp)
    sd zero, 32(sp)
    sd zero, 40(sp)
    li s5, 0
    beqz s3, Lam_build
    mv a0, s3
    mv a1, s4
    call l_is_all_ws
    bnez a0, Lam_build
    addi a0, sp, 16
    li a1, 0
    mv a2, s3
    mv a3, s4
    call pm_parse_json_obj
    mv s5, a0
    beqz s5, Lam_broken
Lam_build:
    addi a0, sp, 48
    li a1, 512
    call pm_buf_init
    addi a0, sp, 48
    li a1, AS_J_OPEN
    call pm_bcs
    li s6, 0
    li s7, 0
    beqz s5, Lam_emit_new
    ld s8, OFF_JVAL_OBJ_ENTRIES(s5)
    ld s9, OFF_JVAL_OBJ_COUNT(s5)
    li s10, 0
Lam_el:
    bgeu s10, s9, Lam_emit_new
    slli t0, s10, 1
    add t0, t0, s10
    slli t0, t0, 3
    add t0, s8, t0
    sd t0, 80(sp)
    ld a0, OFF_JKV_KEY(t0)
    ld a1, (OFF_JKV_KEY + 8)(t0)
    mv a2, s1
    call pm_str_eq_c
    beqz a0, Lam_keep
    li s7, 1
    j Lam_enx
Lam_keep:
    beqz s6, Lam_kn0
    addi a0, sp, 48
    li a1, AS_J_SEP
    call pm_bcs
Lam_kn0:
    ld t0, 80(sp)
    addi a0, sp, 48
    li a1, AS_J_IND2
    ld a2, OFF_JKV_KEY(t0)
    ld a3, (OFF_JKV_KEY + 8)(t0)
    call pm_bkvn
    addi a0, sp, 48
    li a1, AS_J_COL
    call pm_bcs
    ld t0, 80(sp)
    ld a0, OFF_JKV_VAL(t0)
    addi a1, sp, 48
    call pm_json_stringify
    addi s6, s6, 1
Lam_enx:
    addi s10, s10, 1
    j Lam_el
Lam_emit_new:
    beqz s2, Lam_chk_del
    beqz s6, Lam_nn0
    addi a0, sp, 48
    li a1, AS_J_SEP
    call pm_bcs
Lam_nn0:
    addi a0, sp, 48
    li a1, AS_J_IND2
    mv a2, s1
    call pm_bkv
    addi a0, sp, 48
    li a1, AS_J_COL
    call pm_bcs
    addi a0, sp, 48
    mv a1, s2
    mv a2, s1
    call l_emit_cred_json
    addi s6, s6, 1
    j Lam_close_j
Lam_chk_del:
    bnez s7, Lam_close_j
    li s10, 0
    j Lam_clean_buf
Lam_close_j:
    bnez s6, Lam_cj_ne
    addi a0, sp, 48
    call pm_buf_clear
    addi a0, sp, 48
    li a1, AS_J_EMPTY
    call pm_bcs
    j Lam_write
Lam_cj_ne:
    addi a0, sp, 48
    li a1, AS_J_CLOSE
    call pm_bcs
Lam_write:
    addi a0, sp, 128
    li t0, 2208
    add a1, sp, t0
    li a2, 1024
    call l_resolve_write_target
    li s10, -1
    bnez a0, Lam_clean_buf
    li t0, 2208
    add a0, sp, t0
    ld a1, (48 + OFF_BUF_DATA)(sp)
    ld a2, (48 + OFF_BUF_LEN)(sp)
    call pm_auth_atomic_write
    bnez a0, Lam_clean_buf
    seqz s10, s2
Lam_clean_buf:
    addi a0, sp, 48
    call pm_buf_zero_free
    j Lam_clean
Lam_broken:
    li s10, -2
Lam_clean:
    addi a0, sp, 16
    call pm_arena_zero_destroy
    mv a0, s3
    mv a1, s4
    call pm_zero_free
Lam_unl:
    lw t0, 120(sp)
    beqz t0, Lam_ret
    addi a0, sp, 1152
    call pm_auth_unlock
Lam_ret:
    sext.w a0, s10
    tail pm_ep_28
Lam_m1:
    tail pm_ep_28_m1

.globl pm_auth_write
.p2align 2
pm_auth_write:
    beqz a1, Law_m1
    li a2, 1
    j l_auth_modify
Law_m1:
    li a0, -1
    ret

.globl pm_auth_write_unlocked
.p2align 2
pm_auth_write_unlocked:
.globl pm_auth_write_locked
pm_auth_write_locked:
    beqz a1, Law_m1
    li a2, 0
    j l_auth_modify

.globl pm_auth_delete
.p2align 2
pm_auth_delete:
    li a1, 0
    li a2, 1
    j l_auth_modify

.globl pm_auth_list
.p2align 2
pm_auth_list:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -1104
    beqz s3, Lal_0
    call pm_str_ensure
    addi a0, sp, 64
    li a1, 1024
    call pm_auth_path
    beqz a0, Lal_0
    addi a0, sp, 64
    mv a1, sp
    addi a2, sp, 8
    call l_read_file_raw
    mv s4, a0
    ld s5, 0(sp)
    beqz s4, Lal_0
    addi a0, sp, 16
    li a1, 0
    mv a2, s4
    mv a3, s5
    call pm_parse_json_obj
    li s6, 0
    beqz a0, Lal_clean
    ld s7, OFF_JVAL_OBJ_ENTRIES(a0)
    ld s8, OFF_JVAL_OBJ_COUNT(a0)
    li s9, 0
Lal_l:
    bgeu s9, s8, Lal_clean
    bgeu s6, s3, Lal_clean
    slli t0, s9, 1
    add t0, t0, s9
    slli t0, t0, 3
    add s10, s7, t0
    beqz s1, Lal_ty
    li t0, 48
    mul t0, s6, t0
    add a0, s1, t0
    ld a1, OFF_JKV_KEY(s10)
    ld a2, (OFF_JKV_KEY + 8)(s10)
    li a3, 48
    call pm_scpy_n
Lal_ty:
    beqz s2, Lal_inc
    add t0, s2, s6
    sb zero, 0(t0)
    ld a0, OFF_JKV_VAL(s10)
    beqz a0, Lal_inc
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 5
    bne t0, t1, Lal_inc
    li a1, AS_K_TYPE
    addi a2, sp, 48
    call pm_jgs
    beqz a0, Lal_inc
    ld t0, 48(sp)
    ld t1, 56(sp)
    li t2, 0
    li t3, 7
    bne t1, t3, Lal_to
    lbu t4, 0(t0)
    li t3, 0x61
    bne t4, t3, Lal_to
    li t2, 1
    j Lal_st
Lal_to:
    li t3, 5
    bne t1, t3, Lal_st
    lbu t4, 0(t0)
    li t3, 0x6f
    bne t4, t3, Lal_st
    li t2, 2
Lal_st:
    add t0, s2, s6
    sb t2, 0(t0)
Lal_inc:
    addi s6, s6, 1
    addi s9, s9, 1
    j Lal_l
Lal_clean:
    addi a0, sp, 16
    call pm_arena_zero_destroy
    mv a0, s4
    mv a1, s5
    call pm_zero_free
    mv a0, s6
    tail pm_ep_28
Lal_0:
    tail pm_ep_28_0

.globl pm_auth_reset_cmd_cache
.p2align 2
pm_auth_reset_cmd_cache:
    lla a0, Lcmd_cache
    li a1, (SZ_CC_SLOT * CMD_CACHE_MAX)
    tail pm_zero

.p2align 2
l_poll_in:
    mv t0, ra
    call pm_pro_20m
    addi sp, sp, -16
Lpi_l:
    call pm_now_ms
    sub t0, s2, a0
    blez t0, Lpi_to
    li t1, SYS_POLLIN
    sw s1, 0(sp)
    sw t1, 4(sp)
    mv a0, sp
    li a1, 1
    sext.w a2, t0
    call poll
    bgtz a0, Lpi_ok
    beqz a0, Lpi_to
    call __errno_location
    lw t0, 0(a0)
    li t1, SYS_EINTR
    beq t0, t1, Lpi_l
    tail pm_ep_20_m1
Lpi_to:
    tail pm_ep_20_0
Lpi_ok:
    tail pm_ep_20_1

.p2align 2
l_run_bang_cmd:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -160
    call pm_str_ensure
    lla s4, Lcmd_cache
    li s5, 0
Lrbc_cl:
    li t0, CMD_CACHE_MAX
    bgeu s5, t0, Lrbc_exec
    li t0, SZ_CC_SLOT
    mul t0, s5, t0
    add s6, s4, t0
    lw t0, OFF_CC_USED(s6)
    beqz t0, Lrbc_cnx
    addi a0, s6, OFF_CC_CMD
    mv a1, s1
    call strcmp
    bnez a0, Lrbc_cnx
    lw t0, OFF_CC_OK(s6)
    beqz t0, Lrbc_fail0
    addi a0, s6, OFF_CC_VAL
    call strlen
    bgeu a0, s3, Lrbc_ovf
    mv a0, s2
    addi a1, s6, OFF_CC_VAL
    mv a2, s3
    call pm_scpy
    mv a0, s2
    call strlen
    sext.w a0, a0
    tail pm_ep_28
Lrbc_cnx:
    addi s5, s5, 1
    j Lrbc_cl
Lrbc_exec:
    mv a0, sp
    call pipe
    bnez a0, Lrbc_fail0
    lw a0, 0(sp)
    li a1, SYS_F_SETFD
    li a2, SYS_FD_CLOEXEC
    call fcntl
    lw a0, 4(sp)
    li a1, SYS_F_SETFD
    li a2, SYS_FD_CLOEXEC
    call fcntl
    addi a0, sp, 64
    call posix_spawn_file_actions_init
    li a0, AS_DEVNULL
    call pm_sp
    mv s5, a0
    addi a0, sp, 64
    li a1, 0
    mv a2, s5
    li a3, SYS_O_RDONLY
    li a4, 0
    call posix_spawn_file_actions_addopen
    addi a0, sp, 64
    li a1, 2
    mv a2, s5
    li a3, SYS_O_WRONLY
    li a4, 0
    call posix_spawn_file_actions_addopen
    addi a0, sp, 64
    lw a1, 0(sp)
    call posix_spawn_file_actions_addclose
    addi a0, sp, 64
    lw a1, 4(sp)
    li a2, 1
    call posix_spawn_file_actions_adddup2
    addi a0, sp, 64
    lw a1, 4(sp)
    call posix_spawn_file_actions_addclose
    li a0, AS_SH_PATH
    call pm_sp
    mv s5, a0
    li a0, AS_SH_C
    call pm_sp
    sd s5, 32(sp)
    sd a0, 40(sp)
    sd s1, 48(sp)
    sd zero, 56(sp)
    la t0, environ
    ld a5, 0(t0)
    addi a0, sp, 8
    mv a1, s5
    addi a2, sp, 64
    li a3, 0
    addi a4, sp, 32
    call posix_spawn
    mv s6, a0
    addi a0, sp, 64
    call posix_spawn_file_actions_destroy
    lw a0, 4(sp)
    call close
    bnez s6, Lrbc_clpipe
    call pm_now_ms
    li t0, 10000
    add s7, a0, t0
    li s8, 0
    addi s9, s3, -1
    li s10, 0
Lrbc_rd:
    bgeu s8, s9, Lrbc_rd_ovfchk
    lw a0, 0(sp)
    mv a1, s7
    call l_poll_in
    beqz a0, Lrbc_to
    bltz a0, Lrbc_wait
    lw a0, 0(sp)
    add a1, s2, s8
    sub a2, s9, s8
    call read
    bgtz a0, Lrbc_rd_adv
    beqz a0, Lrbc_wait
    call __errno_location
    lw t0, 0(a0)
    li t1, SYS_EINTR
    beq t0, t1, Lrbc_rd
    j Lrbc_wait
Lrbc_rd_adv:
    add s8, s8, a0
    j Lrbc_rd
Lrbc_rd_ovfchk:
    lw a0, 0(sp)
    mv a1, s7
    call l_poll_in
    beqz a0, Lrbc_to
    bltz a0, Lrbc_wait
    lw a0, 0(sp)
    addi a1, sp, 16
    li a2, 1
    call read
    bgtz a0, Lrbc_ovf_ch
    beqz a0, Lrbc_wait
    call __errno_location
    lw t0, 0(a0)
    li t1, SYS_EINTR
    beq t0, t1, Lrbc_rd_ovfchk
    j Lrbc_wait
Lrbc_ovf_ch:
    lbu t0, 16(sp)
    li t1, 0x0a
    beq t0, t1, Lrbc_rd_ovfchk
    li t1, 0x0d
    beq t0, t1, Lrbc_rd_ovfchk
    li t1, 0x20
    beq t0, t1, Lrbc_rd_ovfchk
    li t1, 0x09
    beq t0, t1, Lrbc_rd_ovfchk
    li s10, 2
    j Lrbc_wait
Lrbc_to:
    li s10, 1
    lw a0, 8(sp)
    li a1, SYS_SIGKILL
    call kill
Lrbc_wait:
    lw a0, 0(sp)
    call close
    bnez s10, Lrbc_reap_blk
Lrbc_wloop:
    lw a0, 8(sp)
    addi a1, sp, 12
    li a2, SYS_WNOHANG
    call waitpid
    bgtz a0, Lrbc_reaped
    bltz a0, Lrbc_werr
    call pm_now_ms
    bgeu a0, s7, Lrbc_wkill
    li a0, 20000
    call usleep
    j Lrbc_wloop
Lrbc_werr:
    call __errno_location
    lw t0, 0(a0)
    li t1, SYS_EINTR
    beq t0, t1, Lrbc_wloop
    j Lrbc_reaped
Lrbc_wkill:
    li s10, 1
    lw a0, 8(sp)
    li a1, SYS_SIGKILL
    call kill
Lrbc_reap_blk:
    lw a0, 8(sp)
    addi a1, sp, 12
    li a2, 0
    call waitpid
    bgez a0, Lrbc_reaped
    call __errno_location
    lw t0, 0(a0)
    li t1, SYS_EINTR
    beq t0, t1, Lrbc_reap_blk
Lrbc_reaped:
    li t0, 2
    beq s10, t0, Lrbc_ovf
    bnez s10, Lrbc_st_fail
    lwu t0, 12(sp)
    andi t1, t0, 0x7f
    bnez t1, Lrbc_st_fail
    srliw t1, t0, 8
    andi t1, t1, 0xff
    bnez t1, Lrbc_st_fail
Lrbc_tr:
    beqz s8, Lrbc_st_fail
    addi t0, s8, -1
    add t1, s2, t0
    lbu t2, 0(t1)
    li t3, 0x0a
    beq t2, t3, Lrbc_tr1
    li t3, 0x0d
    beq t2, t3, Lrbc_tr1
    li t3, 0x20
    beq t2, t3, Lrbc_tr1
    li t3, 0x09
    bne t2, t3, Lrbc_ok_store
Lrbc_tr1:
    mv s8, t0
    j Lrbc_tr
Lrbc_ok_store:
    add t0, s2, s8
    sb zero, 0(t0)
    li s10, 1
    j Lrbc_cache_put
Lrbc_clpipe:
    lw a0, 0(sp)
    call close
Lrbc_st_fail:
    mv a0, s2
    mv a1, s3
    call pm_zero
    li s8, 0
    li s10, 0
Lrbc_cache_put:
    li s5, 0
Lrbc_cp:
    li t0, CMD_CACHE_MAX
    bgeu s5, t0, Lrbc_ret
    li t0, SZ_CC_SLOT
    mul t0, s5, t0
    add s6, s4, t0
    lw t0, OFF_CC_USED(s6)
    bnez t0, Lrbc_cpnx
    li t0, 1
    sw t0, OFF_CC_USED(s6)
    sw s10, OFF_CC_OK(s6)
    addi a0, s6, OFF_CC_CMD
    mv a1, s1
    li a2, 256
    call pm_scpy
    beqz s10, Lrbc_ret
    addi a0, s6, OFF_CC_VAL
    mv a1, s2
    li a2, PM_AUTH_KEY_MAX_V
    call pm_scpy
    j Lrbc_ret
Lrbc_cpnx:
    addi s5, s5, 1
    j Lrbc_cp
Lrbc_ret:
    sext.w a0, s8
    tail pm_ep_28
Lrbc_ovf:
    mv a0, s2
    mv a1, s3
    call pm_zero
    tail pm_ep_28_m1
Lrbc_fail0:
    sb zero, 0(s2)
    tail pm_ep_28_0

.p2align 2
l_lookup_env_cred:
    mv t0, ra
    call pm_pro_24m
    beqz s1, Llec_env
    lwu s3, OFF_AC_ENV_CNT(s1)
    li s4, 0
Llec_l:
    bgeu s4, s3, Llec_env
    li t0, OFF_AC_ENV
    add s5, s1, t0
    li t0, SZ_PM_AUTH_ENV
    mul t0, s4, t0
    add s5, s5, t0
    addi a0, s5, OFF_AE_NAME
    mv a1, s2
    call strcmp
    bnez a0, Llec_nx
    addi a0, s5, OFF_AE_VAL
    lbu t0, 0(a0)
    bnez t0, Llec_ret
Llec_nx:
    addi s4, s4, 1
    j Llec_l
Llec_env:
    mv a0, s2
    call getenv
    beqz a0, Llec_ret
    lbu t0, 0(a0)
    bnez t0, Llec_ret
    li a0, 0
Llec_ret:
    tail pm_ep_24

.p2align 2
l_is_vstart:
    andi t0, a0, 0xff
    addi t0, t0, -0x30
    li t1, 10
    bltu t0, t1, Livs_n
    j l_is_vcont
Livs_n:
    li a0, 0
    ret

.p2align 2
l_is_vcont:
    andi t0, a0, 0xff
    li t1, 0x5f
    beq t0, t1, Livc_y
    tail pm_is_alnum
Livc_y:
    li a0, 1
    ret

.globl pm_auth_resolve_value
.p2align 2
pm_auth_resolve_value:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -80
    beqz s3, Larv_0
    beqz s4, Larv_0
    sb zero, 0(s3)
    beqz s1, Larv_0
    lbu t0, 0(s1)
    beqz t0, Larv_0
    li t1, 0x21
    bne t0, t1, Larv_tpl
    addi a0, s1, 1
    mv a1, s3
    mv a2, s4
    call l_run_bang_cmd
    tail pm_ep_28
Larv_tpl:
    mv s5, s1
    li s6, 0
    addi s7, s4, -1
Larv_l:
    lbu s8, 0(s5)
    beqz s8, Larv_done
    li t0, 0x24
    bne s8, t0, Larv_emit1
    lbu s9, 1(s5)
    li t0, 0x24
    beq s9, t0, Larv_esc
    li t0, 0x21
    beq s9, t0, Larv_esc
    li t0, 0x7b
    beq s9, t0, Larv_brace
    mv a0, s9
    call l_is_vstart
    beqz a0, Larv_emit1
    addi s5, s5, 1
    li s10, 0
Larv_bn:
    lbu a0, 0(s5)
    beqz a0, Larv_sub
    call l_is_vcont
    beqz a0, Larv_sub
    li t0, 62
    bgeu s10, t0, Larv_bn_sk
    lbu t0, 0(s5)
    add t1, sp, s10
    sb t0, 0(t1)
    addi s10, s10, 1
Larv_bn_sk:
    addi s5, s5, 1
    j Larv_bn
Larv_brace:
    addi s9, s5, 2
    lbu a0, 0(s9)
    call l_is_vstart
    beqz a0, Larv_emit1
    li s10, 0
Larv_br:
    lbu t0, 0(s9)
    li t1, 0x7d
    beq t0, t1, Larv_br_ok
    beqz t0, Larv_emit1
    mv a0, t0
    call l_is_vcont
    beqz a0, Larv_emit1
    li t0, 62
    bgeu s10, t0, Larv_br_nx
    lbu t0, 0(s9)
    add t1, sp, s10
    sb t0, 0(t1)
    addi s10, s10, 1
Larv_br_nx:
    addi s9, s9, 1
    j Larv_br
Larv_br_ok:
    addi s5, s9, 1
Larv_sub:
    add t0, sp, s10
    sb zero, 0(t0)
    mv a0, s2
    mv a1, sp
    call l_lookup_env_cred
    beqz a0, Larv_fail
    mv t0, a0
Larv_subc:
    lbu t1, 0(t0)
    addi t0, t0, 1
    beqz t1, Larv_l
    bgeu s6, s7, Larv_ovf
    add t2, s3, s6
    sb t1, 0(t2)
    addi s6, s6, 1
    j Larv_subc
Larv_esc:
    bgeu s6, s7, Larv_ovf
    add t0, s3, s6
    sb s9, 0(t0)
    addi s6, s6, 1
    addi s5, s5, 2
    j Larv_l
Larv_emit1:
    bgeu s6, s7, Larv_ovf
    add t0, s3, s6
    sb s8, 0(t0)
    addi s6, s6, 1
    addi s5, s5, 1
    j Larv_l
Larv_done:
    add t0, s3, s6
    sb zero, 0(t0)
    sext.w a0, s6
    tail pm_ep_28
Larv_ovf:
    mv a0, s3
    mv a1, s4
    call pm_zero
    tail pm_ep_28_m1
Larv_fail:
    mv a0, s3
    mv a1, s4
    call pm_zero
Larv_0:
    tail pm_ep_28_0

.globl pm_auth_get_env
.p2align 2
pm_auth_get_env:
    mv t0, ra
    call pm_pro_26m
    beqz s3, Lage_0
    beqz s4, Lage_0
    sb zero, 0(s3)
    beqz s2, Lage_0
    beqz s1, Lage_proc
    li a0, 1
    li a1, SZ_PM_AUTH_CRED
    call calloc
    mv s5, a0
    beqz s5, Lage_proc
    mv a0, s1
    mv a1, s5
    call pm_auth_read
    li s6, 0
    li t0, 1
    bne a0, t0, Lage_free
    mv a0, s5
    mv a1, s2
    call l_lookup_env_cred
    mv s6, a0
Lage_free:
    beqz s6, Lage_free_proc
    mv a0, s6
    call strlen
    mv s7, a0
    bgeu s7, s4, Lage_free_ovf
    mv a0, s3
    mv a1, s6
    addi a2, s7, 1
    call memcpy
    j Lage_free_ret
Lage_free_ovf:
    li s7, -1
Lage_free_ret:
    mv a0, s5
    call pm_auth_zero_cred
    mv a0, s5
    call free
    sext.w a0, s7
    tail pm_ep_26
Lage_free_proc:
    mv a0, s5
    call pm_auth_zero_cred
    mv a0, s5
    call free
Lage_proc:
    mv a0, s2
    call getenv
    mv s6, a0
    beqz s6, Lage_0
    lbu t0, 0(s6)
    beqz t0, Lage_0
    mv a0, s6
    call strlen
    mv s7, a0
    bgeu s7, s4, Lage_ovf
    mv a0, s3
    mv a1, s6
    addi a2, s7, 1
    call memcpy
    sext.w a0, s7
    tail pm_ep_26
Lage_ovf:
    tail pm_ep_26_m1
Lage_0:
    tail pm_ep_26_0

.bss
.p2align 3
Lcmd_cache:
    .zero (SZ_CC_SLOT * CMD_CACHE_MAX)
.p2align 3
Llock_slots:
    .zero (SZ_LOCK_SLOT * LOCK_SLOT_MAX)
.p2align 3
Llock_tbl_spin:
    .zero 8

.section .note.GNU-stack,"",@progbits

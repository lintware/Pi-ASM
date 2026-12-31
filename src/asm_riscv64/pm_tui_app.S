.include "pm_asm_abi_linux_riscv64.inc"
.include "pm_common_defs.inc"

.equ TS_SCR, 0
.equ TS_AGENT, 8
.equ TS_POOL, 16
.equ TS_PCFG, 24
.equ TS_ISMOCK, 104
.equ TS_EXPAND, 108
.equ TS_STREAMING, 112
.equ TS_SPIN, 116
.equ TS_SCROLL, 120
.equ TS_ESCST, 124
.equ TS_CSIP, 128
.equ TS_LASTCR, 132
.equ TS_INLEN, 136
.equ TS_CURPOS, 144
.equ TS_CTRLC_MS, 152
.equ TS_INTOK, 160
.equ TS_OUTTOK, 168
.equ TS_SBUF, 176
.equ TS_ACTOOL, 200
.equ TS_NOTICE, 264
.equ TS_NKIND, 776
.equ TS_OWNSPOOL, 780
.equ TS_QUIT, 784
.equ TS_SUBDONE, 788
.equ TS_SUBMS, 792
.equ TS_CWD_DISP, 800
.equ TS_MODBUF, 1056
.equ TS_RAW_CWD, 1184
.equ TS_INBUF, 1440
.equ TS_LASTP, 2464
.equ TS_VLPTR, 3488
.equ TS_VLCNT, 3496
.equ TS_VLCAP, 3504
.equ TS_FARENA, 3512
.equ TS_CAT, 3544
.equ TS_PICK_ON, 3552
.equ TS_PICK_SEL, 3556
.equ TS_PICK_SCROLL, 3560
.equ TS_PICK_CNT, 3564
.equ TS_PICK_QLEN, 3568
.equ TS_PICK_Q, 3572
.equ TS_LOGIN_PTR, 3640
.equ TS_PICK_IDX, 3648
.equ SZ_TUI_ST, 4672

.equ TL_PROV, 0
.equ TL_STEP, 320
.equ TL_MASK, 324
.equ TL_METH, 328
.equ TL_MCNT, 332
.equ TL_LO_CNT, 336
.equ TL_PROMPT, 344
.equ TL_LO_TYPES, 472
.equ TL_OA_PTR, 536
.equ TL_LO_IDS, 544
.equ TL_CRED, 3616
.equ SZ_TUI_LOGIN, 29648

.equ OFF_TOA_MTX, 0
.equ OFF_TOA_TH, 64
.equ OFF_TOA_ACTIVE, 72
.equ OFF_TOA_DONE, 76
.equ OFF_TOA_RC, 80
.equ OFF_TOA_SIG, 84
.equ OFF_TOA_HAS_PASTE, 88
.equ OFF_TOA_UI_DIRTY, 92
.equ OFF_TOA_UI, 96
.equ OFF_TOA_PROV, 128
.equ OFF_TOA_URL, 176
.equ OFF_TOA_UCODE, 688
.equ OFF_TOA_STATUS, 752
.equ OFF_TOA_PASTE, 1008
.equ OFF_TOA_CRED, 2032
.equ SZ_TUI_OAUTH, 28064

.equ VL_TEXT, 0
.equ VL_LEN, 8
.equ VL_KIND, 12
.equ VL_FG, 16
.equ VL_BG, 20
.equ VL_ATTR, 24
.equ SZ_VL, 32

.equ PAL_DEF, 0
.equ PAL_TEXT, 1
.equ PAL_MUTED, 2
.equ PAL_DIM, 3
.equ PAL_ACCENT, 4
.equ PAL_BACCENT, 5
.equ PAL_BORDER, 6
.equ PAL_OK, 7
.equ PAL_ERR, 8
.equ PAL_WARN, 9
.equ PAL_USER_BG, 10
.equ PAL_TPEND_BG, 11
.equ PAL_TOK_BG, 12
.equ PAL_TERR_BG, 13
.equ PAL_MARK_BRD, 14
.equ PAL_MARK_ACC, 15
.equ PAL_MARK_HI, 16
.equ PAL_BMUTED, 17

.equ PM_ATTR_BOLD, 1
.equ PM_ATTR_REVERSE, 16

.equ HBI_GOT_ESC, 0
.equ HBI_CTRLC, 1
.equ HBI_CTRLD, 2
.equ HBI_CTRLO, 3
.equ HBI_HOME, 4
.equ HBI_END, 5
.equ HBI_CTRLK, 6
.equ HBI_CTRLU, 7
.equ HBI_CTRLW, 8
.equ HBI_CTRLL, 9
.equ HBI_BS, 10
.equ HBI_CR, 11
.equ HBI_ENTER, 12
.equ HBI_PK_CLOSE, 13
.equ HBI_PK_UP, 14
.equ HBI_PK_DN, 15
.equ HBI_PK_CR, 16
.equ HBI_PK_ENT, 17
.equ HBI_PK_BS, 18
.equ HBI_UP, 19
.equ HBI_DOWN, 20
.equ HBI_TILDE, 21
.equ HBI_E2_U, 22
.equ HBI_LEFT, 23
.equ HBI_RIGHT, 24
.equ HBI_PGUP, 25
.equ HBI_PGDN, 26
.equ HBI_DEL, 27

.text

.p2align 2
l_ta_sigwinch:
    lla t0, Lg_ta_winch
    li t1, 1
    sw t1, 0(t0)
    ret

.p2align 2
l_pal:
    lla t0, l_pi_pal
    slli t1, a0, 32
    srli t1, t1, 30
    add t0, t0, t1
    lwu a0, 0(t0)
    ret

.p2align 2
l_draw_t:
    lla t0, l_pi_pal
    slli t1, a6, 32
    srli t1, t1, 30
    add t1, t0, t1
    lwu a6, 0(t1)
    slli t1, a7, 32
    srli t1, t1, 30
    add t1, t0, t1
    lwu a7, 0(t1)
    tail pm_tui_draw_text

.p2align 2
l_draw_cstr:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -16
    mv s5, a4
    mv s6, a5
    mv s7, a6
    slli t0, a7, 48
    srli t0, t0, 48
    sd t0, 0(sp)
    mv a0, s5
    call strlen
    mv a5, a0
    mv a0, s1
    mv a1, s2
    mv a2, s3
    mv a3, s4
    mv a4, s5
    mv a6, s6
    mv a7, s7
    call l_draw_t
    tail pm_ep_26

.p2align 2
l_draw_cstr_def:
    li a6, PAL_DEF
    li a7, 0
    j l_draw_cstr

.p2align 2
l_hline_pal:
    mv t0, ra
    call pm_pro_22m
    mv a0, s3
    call l_pal
    mv s3, a0
    li a0, PAL_DEF
    call l_pal
    mv a3, a0
    mv a0, s1
    mv a1, s2
    mv a2, s3
    call pm_tui_draw_hline
    tail pm_ep_22

.p2align 2
l_fill_pal_row:
    mv t0, ra
    call pm_pro_22m
    mv a0, s3
    call l_pal
    mv a2, a0
    mv a0, s1
    mv a1, s2
    call pm_tui_fill_row
    tail pm_ep_22

.p2align 2
l_put_pal_cell:
    mv t0, ra
    call pm_pro_24m
    mv s5, a4
    li a0, PAL_TEXT
    call l_pal
    mv s6, a0
    li a0, PAL_DEF
    call l_pal
    mv a5, a0
    mv a0, s1
    mv a1, s2
    mv a2, s3
    mv a3, s4
    mv a4, s6
    mv a6, s5
    call pm_tui_put_cell
    tail pm_ep_24

.p2align 2
l_poll_stdin:
    mv t0, ra
    call pm_pro_20m
    addi sp, sp, -16
    sw zero, 0(sp)
    li t0, SYS_POLLIN
    sw t0, 4(sp)
    mv a0, sp
    li a1, 1
    mv a2, s1
    call poll
    tail pm_ep_20

.p2align 2
l_clear_inbuf:
    mv t0, ra
    call pm_pro_20m
    addi a0, s1, TS_INBUF
    li a1, 1024
    call pm_zero
    sd zero, TS_INLEN(s1)
    sd zero, TS_CURPOS(s1)
    tail pm_ep_20

.p2align 2
l_reset_pick:
    li t0, TS_PICK_ON
    add t0, a0, t0
    sw a1, 0(t0)
    sw zero, (TS_PICK_SEL - TS_PICK_ON)(t0)
    sw zero, (TS_PICK_SCROLL - TS_PICK_ON)(t0)
    sb zero, (TS_PICK_Q - TS_PICK_ON)(t0)
    sw zero, (TS_PICK_QLEN - TS_PICK_ON)(t0)
    ret

.p2align 2
l_pick_clamp:
    li t0, TS_PICK_ON
    add t0, a0, t0
    sw a1, (TS_PICK_CNT - TS_PICK_ON)(t0)
    slli a1, a1, 32
    srli a1, a1, 32
    lwu t1, (TS_PICK_SEL - TS_PICK_ON)(t0)
    beqz a1, Lpc_z
    bltu t1, a1, Lpc_sc
    addi t1, a1, -1
    j Lpc_sc
Lpc_z:
    li t1, 0
Lpc_sc:
    sw t1, (TS_PICK_SEL - TS_PICK_ON)(t0)
    lwu t2, (TS_PICK_SCROLL - TS_PICK_ON)(t0)
    bgeu t1, t2, Lpc_st
    mv t2, t1
Lpc_st:
    sw t2, (TS_PICK_SCROLL - TS_PICK_ON)(t0)
    ret

.p2align 2
l_cat_ensure:
    li t0, TS_CAT
    add t0, a0, t0
    ld a1, 0(t0)
    bnez a1, Lce_have
    mv t0, ra
    call pm_pro_20m
    call pm_catalog_global
    li t0, TS_CAT
    add t0, s1, t0
    sd a0, 0(t0)
    tail pm_ep_20
Lce_have:
    mv a0, a1
    ret

.p2align 2
l_skip_sp:
    lbu t0, 0(a0)
    li t1, 0x20
    bne t0, t1, Lssp_d
    addi a0, a0, 1
    j l_skip_sp
Lssp_d:
    ret

.p2align 2
l_set_notice:
    sw a1, TS_NKIND(a0)
    addi a0, a0, TS_NOTICE
    mv a1, a2
    li a2, 511
    tail pm_strcpy_n

.p2align 2
l_notice_id:
    mv t0, ra
    call pm_pro_22m
    mv a0, s3
    call pm_sp
    mv a2, a0
    mv a0, s1
    mv a1, s2
    call l_set_notice
    tail pm_ep_22

.p2align 2
l_notice_fmt:
    mv t0, ra
    call pm_pro_20m
    addi a0, s1, TS_NOTICE
    li a1, 511
    call pm_snpr_id
    sw s2, TS_NKIND(s1)
    tail pm_ep_20

.p2align 2
l_prompt_set:
    sw a1, TL_MASK(a0)
    addi a3, a0, (TL_PROV + OFF_PM_NAME)
    addi a0, a0, TL_PROMPT
    li a1, 128
    tail pm_snpr_id

.p2align 2
l_set_cred_key:
    li t0, (TL_CRED + OFF_AC_KEY)
    add a0, a0, t0
    li a2, 1023
    tail pm_strcpy_n

.p2align 2
l_set_cred_env:
    mv t0, ra
    call pm_pro_24m
    slli s2, s2, 32
    srli s2, s2, 32
    li t0, (TL_CRED + OFF_AC_ENV)
    add s5, s1, t0
    li t0, SZ_PM_AUTH_ENV
    mul t0, s2, t0
    add s5, s5, t0
    mv a1, s3
    call pm_sp1
    addi a0, s5, OFF_AE_NAME
    li a2, 47
    call pm_strcpy_n
    addi a0, s5, OFF_AE_VAL
    mv a1, s4
    li a2, 207
    call pm_strcpy_n
    addi t1, s2, 1
    li t0, (TL_CRED + OFF_AC_ENV_CNT)
    add t0, s1, t0
    sw t1, 0(t0)
    tail pm_ep_24

.p2align 2
l_login_save_cred:
    mv t0, ra
    call pm_pro_22m
    addi a0, s2, (TL_PROV + OFF_PM_ID)
    mv a1, s3
    call pm_auth_write
    li t0, -2
    beq a0, t0, Llsc_brok
    bnez a0, Llsc_fail
    call pm_catalog_reset_global
    call pm_catalog_global
    li t0, TS_CAT
    add t0, s1, t0
    sd a0, 0(t0)
    mv a0, s1
    li a1, 2
    li a2, TA_LG_SAVED
    addi a3, s2, (TL_PROV + OFF_PM_NAME)
    call l_notice_fmt
    tail pm_ep_22
Llsc_brok:
    li a2, TA_LG_BROK
    j Llsc_err
Llsc_fail:
    li a2, TA_LG_FAIL
Llsc_err:
    mv a0, s1
    li a1, 3
    call l_notice_id
    tail pm_ep_22

.p2align 2
l_cancel_login_notice:
    mv t0, ra
    call pm_pro_20m
    mv a0, s1
    call l_login_cancel
    mv a0, s1
    li a1, 1
    li a2, TA_LG_CANC
    call l_notice_id
    tail pm_ep_20

.p2align 2
l_fmt_cwd_branch:
    mv t0, ra
    call pm_pro_24m
    addi sp, sp, -672
    li a0, TA_HOME
    call pm_senv
    mv s3, a0
    beqz s3, Lfcb_raw
    call strlen
    mv s4, a0
    beqz s4, Lfcb_raw
    mv a0, s2
    mv a1, s3
    mv a2, s4
    call strncmp
    bnez a0, Lfcb_raw
    add t0, s2, s4
    lbu t1, 0(t0)
    beqz t1, Lfcb_home_exact
    li t2, 0x2f
    bne t1, t2, Lfcb_raw
    mv a0, s1
    li a1, 220
    li a2, TA_TILDE_S
    mv a3, t0
    call pm_snpr_id
    j Lfcb_git
Lfcb_home_exact:
    li t0, 0x7e
    sb t0, 0(s1)
    sb zero, 1(s1)
    j Lfcb_git
Lfcb_raw:
    mv a0, s1
    mv a1, s2
    li a2, 220
    call pm_strcpy_n
Lfcb_git:
    addi s3, sp, 32
    mv a0, s3
    mv a1, s2
    li a2, 255
    call pm_strcpy_n
Lfcb_walk:
    addi a0, sp, 288
    li a1, 256
    li a2, TA_GITHEAD
    mv a3, s3
    call pm_snpr_id
    addi a0, sp, 288
    li a1, SYS_O_RDONLY
    call open
    bltz a0, Lfcb_up
    mv s4, a0
    addi a1, sp, 544
    li a2, 127
    call read
    mv s5, a0
    mv a0, s4
    call close
    li t0, 5
    blt s5, t0, Lfcb_done
    addi s4, sp, 544
    add t0, s4, s5
    sb zero, 0(t0)
Lfcb_trim:
    beqz s5, Lfcb_done
    addi t0, s5, -1
    add t1, s4, t0
    lbu t2, 0(t1)
    li t3, 0x0a
    beq t2, t3, Lfcb_tr_cut
    li t3, 0x0d
    bne t2, t3, Lfcb_chkref
Lfcb_tr_cut:
    sb zero, 0(t1)
    mv s5, t0
    j Lfcb_trim
Lfcb_chkref:
    mv a0, s4
    li a1, TA_REFHEAD
    call pm_sstarts
    beqz a0, Lfcb_sha
    addi s4, s4, 16
    j Lfcb_app
Lfcb_sha:
    li t0, 7
    bleu s5, t0, Lfcb_app
    sb zero, 7(s4)
Lfcb_app:
    mv a0, s1
    call strlen
    li t0, 230
    bgeu a0, t0, Lfcb_done
    mv s5, a0
    add a0, s1, s5
    li t0, 255
    sub a1, t0, s5
    li a2, TA_BRFMT
    mv a3, s4
    call pm_snpr_id
    j Lfcb_done
Lfcb_up:
    mv a0, s3
    li a1, 0x2f
    call strrchr
    beqz a0, Lfcb_done
    beq a0, s3, Lfcb_done
    sb zero, 0(a0)
    j Lfcb_walk
Lfcb_done:
    tail pm_ep_24

.p2align 2
l_resolve_pm:
    mv t0, ra
    call pm_pro_24m
    lwu t0, TS_ISMOCK(s1)
    beqz t0, Lrpm_live
    li a0, TA_MOCK
    call pm_sp
    sd a0, 0(s2)
    sd a0, 0(s3)
    tail pm_ep_24
Lrpm_live:
    addi a0, s1, TS_PCFG
    call pm_provider_detect
    mv s4, a0
    ld t0, (TS_PCFG + OFF_PCFG_PNAME)(s1)
    beqz t0, Lrpm_pdef
    lbu t1, 0(t0)
    bnez t1, Lrpm_pset
Lrpm_pdef:
    li a0, TA_OAI
    li t1, 1
    bne s4, t1, Lrpm_pdef_sp
    li a0, TA_ANTH
Lrpm_pdef_sp:
    call pm_sp
    mv t0, a0
Lrpm_pset:
    sd t0, 0(s2)
    addi s5, s1, TS_MODBUF
    lbu t0, 0(s5)
    bnez t0, Lrpm_sm
    ld s5, (TS_PCFG + OFF_PCFG_MODEL)(s1)
    beqz s5, Lrpm_env
    lbu t0, 0(s5)
    bnez t0, Lrpm_sm
Lrpm_env:
    li a0, TA_ENV_PIMOD
    call pm_senv
    mv s5, a0
    beqz s5, Lrpm_def
    lbu t0, 0(s5)
    bnez t0, Lrpm_sm
Lrpm_def:
    li a0, TA_DEF_OMOD
    li t1, 1
    bne s4, t1, Lrpm_def_sp
    li a0, TA_DEF_AMOD
Lrpm_def_sp:
    call pm_sp
    mv s5, a0
Lrpm_sm:
    sd s5, 0(s3)
    tail pm_ep_24

.p2align 2
l_fmt_ctxw:
    slli a1, a1, 32
    srli a1, a1, 32
    bnez a1, Lfcw_chk
    li a1, 200000
Lfcw_chk:
    li t0, 1000000
    bgeu a1, t0, Lfcw_m
    li t0, 1000
    divu a3, a1, t0
    li a2, TA_CTX_K
    j Lfcw_sn
Lfcw_m:
    li t0, 100000
    divu t1, a1, t0
    li t0, 10
    divu a3, t1, t0
    remu a4, t1, t0
    li a2, TA_CTX_M
Lfcw_sn:
    li a1, 16
    tail pm_snpr_id

.p2align 2
l_ci_contains:
    beqz a1, Lcic_yes
    lbu t0, 0(a1)
    beqz t0, Lcic_yes
    beqz a0, Lcic_no
Lcic_out:
    lbu t0, 0(a0)
    beqz t0, Lcic_no
    li a2, 0
Lcic_in:
    add t0, a1, a2
    lbu t1, 0(t0)
    beqz t1, Lcic_yes
    add t0, a0, a2
    lbu t2, 0(t0)
    beqz t2, Lcic_no
    addi t3, t1, -0x41
    li t4, 26
    bgeu t3, t4, Lcic_c2
    addi t1, t1, 0x20
Lcic_c2:
    addi t3, t2, -0x41
    bgeu t3, t4, Lcic_cmp
    addi t2, t2, 0x20
Lcic_cmp:
    bne t1, t2, Lcic_nx
    addi a2, a2, 1
    j Lcic_in
Lcic_nx:
    addi a0, a0, 1
    j Lcic_out
Lcic_yes:
    li a0, 1
    ret
Lcic_no:
    li a0, 0
    ret

.p2align 2
l_apply_entry:
    mv t0, ra
    call pm_pro_22m
    beqz s2, Lae_ret
    lwu t0, OFF_ME_KIND(s2)
    sw t0, (TS_PCFG + OFF_PCFG_KIND)(s1)
    addi t0, s2, OFF_ME_URL
    sd t0, (TS_PCFG + OFF_PCFG_URL)(s1)
    addi t0, s2, OFF_ME_WIRE
    sd t0, (TS_PCFG + OFF_PCFG_MODEL)(s1)
    addi t0, s2, OFF_ME_PROV
    sd t0, (TS_PCFG + OFF_PCFG_PNAME)(s1)
    lbu t1, OFF_ME_ENVK(s2)
    li t0, 0
    beqz t1, Lae_st_ek
    addi t0, s2, OFF_ME_ENVK
Lae_st_ek:
    sd t0, (TS_PCFG + OFF_PCFG_KEYENV)(s1)
    lbu t1, OFF_ME_ACMD(s2)
    li t0, 0
    beqz t1, Lae_st_ac
    addi t0, s2, OFF_ME_ACMD
Lae_st_ac:
    sd t0, (TS_PCFG + OFF_PCFG_ACMD)(s1)
    lwu t0, OFF_ME_CTXW(s2)
    sw t0, (TS_PCFG + OFF_PCFG_CTXW)(s1)
    lbu t0, OFF_ME_ASRC(s2)
    sb t0, (TS_PCFG + OFF_PCFG_ASRC)(s1)
    sb zero, TS_MODBUF(s1)
    mv a0, s1
    li a1, 2
    li a2, TA_SWFMT
    addi a3, s2, OFF_ME_PROV
    addi a4, s2, OFF_ME_ID
    addi a5, s2, OFF_ME_URL
    call l_notice_fmt
Lae_ret:
    tail pm_ep_22

.p2align 2
l_picker_refilter:
    mv t0, ra
    call pm_pro_26m
    mv a0, s1
    call l_cat_ensure
    ld s3, OFF_CAT_ENT(a0)
    ld s4, OFF_CAT_CNT(a0)
    li s5, 0
    li s6, 0
    li t0, TS_PICK_Q
    add s7, s1, t0
Lpr_l:
    bgeu s6, s4, Lpr_done
    li t0, 512
    bgeu s5, t0, Lpr_done
    li t0, SZ_PM_ME
    mul t0, s6, t0
    add s8, s3, t0
    lbu t0, 0(s7)
    beqz t0, Lpr_hit
    addi a0, s8, OFF_ME_PROV
    mv a1, s7
    call l_ci_contains
    bnez a0, Lpr_hit
    addi a0, s8, OFF_ME_ID
    mv a1, s7
    call l_ci_contains
    bnez a0, Lpr_hit
    addi a0, s8, OFF_ME_WIRE
    mv a1, s7
    call l_ci_contains
    bnez a0, Lpr_hit
    addi a0, s8, OFF_ME_SRC
    mv a1, s7
    call l_ci_contains
    beqz a0, Lpr_nx
Lpr_hit:
    li t0, TS_PICK_IDX
    add t0, s1, t0
    slli t1, s5, 1
    add t0, t0, t1
    sh s6, 0(t0)
    addi s5, s5, 1
Lpr_nx:
    addi s6, s6, 1
    j Lpr_l
Lpr_done:
    mv a0, s1
    mv a1, s5
    call l_pick_clamp
    tail pm_ep_26

.p2align 2
l_set_pick_query:
    mv t0, ra
    call pm_pro_20m
    beqz s2, Lspq_d
    lbu t0, 0(s2)
    beqz t0, Lspq_d
    li t0, TS_PICK_Q
    add a0, s1, t0
    mv a1, s2
    li a2, 62
    call pm_strcpy_n
    li t0, TS_PICK_Q
    add a0, s1, t0
    call strlen
    li t0, TS_PICK_QLEN
    add t0, s1, t0
    sw a0, 0(t0)
Lspq_d:
    tail pm_ep_20

.p2align 2
l_picker_open:
    mv t0, ra
    call pm_pro_24m
    mv a0, s1
    li a1, 1
    call l_reset_pick
    mv a0, s1
    mv a1, s2
    call l_set_pick_query
    mv a0, s1
    call l_picker_refilter
    bnez s2, Lpo_ret
    ld s3, (TS_PCFG + OFF_PCFG_MODEL)(s1)
    beqz s3, Lpo_ret
    li t0, TS_CAT
    add t0, s1, t0
    ld s4, 0(t0)
    ld s4, OFF_CAT_ENT(s4)
    li t0, TS_PICK_CNT
    add t0, s1, t0
    lwu s5, 0(t0)
    li s6, 0
Lpo_fl:
    bgeu s6, s5, Lpo_ret
    li t0, TS_PICK_IDX
    add t0, s1, t0
    slli t1, s6, 1
    add t0, t0, t1
    lhu t1, 0(t0)
    li t2, SZ_PM_ME
    mul t1, t1, t2
    add t1, s4, t1
    addi a0, t1, OFF_ME_WIRE
    mv a1, s3
    call strcasecmp
    bnez a0, Lpo_fnx
    li t0, TS_PICK_SEL
    add t0, s1, t0
    sw s6, 0(t0)
    li t1, 0
    li t2, 4
    bleu s6, t2, Lpo_stsc
    addi t1, s6, -4
Lpo_stsc:
    sw t1, (TS_PICK_SCROLL - TS_PICK_SEL)(t0)
    j Lpo_ret
Lpo_fnx:
    addi s6, s6, 1
    j Lpo_fl
Lpo_ret:
    tail pm_ep_24

.p2align 2
l_oa_cb_show:
    mv t0, ra
    call pm_pro_22m
    beqz s3, Loas_ret
    mv a0, s3
    call pthread_mutex_lock
    beqz s1, Loas_uc
    addi a0, s3, OFF_TOA_URL
    mv a1, s1
    li a2, 511
    call pm_strcpy_n
Loas_uc:
    beqz s2, Loas_drt
    addi a0, s3, OFF_TOA_UCODE
    mv a1, s2
    li a2, 63
    call pm_strcpy_n
Loas_drt:
    li t0, 1
    sw t0, OFF_TOA_UI_DIRTY(s3)
    mv a0, s3
    call pthread_mutex_unlock
Loas_ret:
    tail pm_ep_22

.p2align 2
l_oa_cb_status:
    mv t0, ra
    call pm_pro_20m
    beqz s2, Loast_ret
    mv a0, s2
    call pthread_mutex_lock
    beqz s1, Loast_drt
    addi a0, s2, OFF_TOA_STATUS
    mv a1, s1
    li a2, 255
    call pm_strcpy_n
Loast_drt:
    li t0, 1
    sw t0, OFF_TOA_UI_DIRTY(s2)
    mv a0, s2
    call pthread_mutex_unlock
Loast_ret:
    tail pm_ep_20

.p2align 2
l_oa_cb_pasted:
    mv t0, ra
    call pm_pro_22m
    beqz s3, Loap_0
    beqz s1, Loap_0
    beqz s2, Loap_0
    mv a0, s3
    call pthread_mutex_lock
    lwu t0, OFF_TOA_HAS_PASTE(s3)
    beqz t0, Loap_u0
    mv a0, s1
    addi a1, s3, OFF_TOA_PASTE
    addi a2, s2, -1
    call pm_strcpy_n
    addi a0, s3, OFF_TOA_PASTE
    li a1, 1024
    call pm_zero
    sw zero, OFF_TOA_HAS_PASTE(s3)
    mv a0, s3
    call pthread_mutex_unlock
    tail pm_ep_22_1
Loap_u0:
    mv a0, s3
    call pthread_mutex_unlock
Loap_0:
    tail pm_ep_22_0

.p2align 2
l_oa_worker_fn:
    mv t0, ra
    call pm_pro_20m
    addi a0, s1, OFF_TOA_PROV
    addi a1, s1, OFF_TOA_UI
    addi a2, s1, OFF_TOA_SIG
    addi a3, s1, OFF_TOA_CRED
    call pm_oauth_login
    mv s2, a0
    mv a0, s1
    call pthread_mutex_lock
    sw s2, OFF_TOA_RC(s1)
    li t0, 1
    sw t0, OFF_TOA_DONE(s1)
    sw t0, OFF_TOA_UI_DIRTY(s1)
    mv a0, s1
    call pthread_mutex_unlock
    tail pm_ep_20_0

.p2align 2
l_login_oauth_cleanup:
    mv t0, ra
    call pm_pro_22m
    li t0, TS_LOGIN_PTR
    add t0, s1, t0
    ld s2, 0(t0)
    beqz s2, Lloc_ret
    ld s3, TL_OA_PTR(s2)
    beqz s3, Lloc_ret
    lwu t0, OFF_TOA_ACTIVE(s3)
    beqz t0, Lloc_des
    li t0, 1
    fence rw, w
    sb t0, OFF_TOA_SIG(s3)
    ld a0, OFF_TOA_TH(s3)
    li a1, 0
    call pthread_join
    sw zero, OFF_TOA_ACTIVE(s3)
Lloc_des:
    mv a0, s3
    call pthread_mutex_destroy
    mv a0, s3
    li a1, SZ_TUI_OAUTH
    call pm_zero_free
    sd zero, TL_OA_PTR(s2)
Lloc_ret:
    tail pm_ep_22

.p2align 2
l_login_start_oauth:
    mv t0, ra
    call pm_pro_24m
    mv s4, s2
    mv a0, s1
    call l_login_oauth_cleanup
    call l_login_ensure
    mv s2, a0
    li a0, 1
    li a1, SZ_TUI_OAUTH
    call calloc
    mv s3, a0
    beqz s3, Llso_fail
    sd s3, TL_OA_PTR(s2)
    mv a0, s3
    li a1, 0
    call pthread_mutex_init
    addi a1, s2, (TL_PROV + OFF_PM_ID)
    beqz s4, Llso_cpprov
    mv a1, s4
Llso_cpprov:
    addi a0, s3, OFF_TOA_PROV
    li a2, 47
    call pm_strcpy_n
    lla t0, l_oa_cb_show
    sd t0, (OFF_TOA_UI + OFF_OAUI_SHOW)(s3)
    lla t0, l_oa_cb_status
    sd t0, (OFF_TOA_UI + OFF_OAUI_STATUS)(s3)
    lla t0, l_oa_cb_pasted
    sd t0, (OFF_TOA_UI + OFF_OAUI_PASTED)(s3)
    sd s3, (OFF_TOA_UI + OFF_OAUI_CTX)(s3)
    mv a0, s1
    call l_clear_inbuf
    li t0, TS_PICK_ON
    add t0, s1, t0
    li t1, 6
    sw t1, 0(t0)
    mv a0, s2
    li a1, 1
    li a2, TA_OA_PROMPT
    call l_prompt_set
    mv a0, s1
    li a1, 1
    li a2, TA_OA_START
    addi a3, s2, (TL_PROV + OFF_PM_NAME)
    call l_notice_fmt
    li t0, 1
    sw t0, OFF_TOA_ACTIVE(s3)
    addi a0, s3, OFF_TOA_TH
    li a1, 0
    lla a2, l_oa_worker_fn
    mv a3, s3
    call pthread_create
    beqz a0, Llso_ret
    sw zero, OFF_TOA_ACTIVE(s3)
    mv a0, s1
    call l_login_oauth_cleanup
Llso_fail:
    li t0, TS_PICK_ON
    add t0, s1, t0
    sw zero, 0(t0)
    mv a0, s1
    li a1, 3
    li a2, TA_OA_FAIL
    call l_notice_id
Llso_ret:
    tail pm_ep_24

.p2align 2
l_login_oauth_paste:
    mv t0, ra
    call pm_pro_22m
    li t0, TS_LOGIN_PTR
    add t0, s1, t0
    ld s2, 0(t0)
    beqz s2, Llop_z
    ld s3, TL_OA_PTR(s2)
    beqz s3, Llop_z
    ld s4, TS_INLEN(s1)
    beqz s4, Llop_z
    li t0, 1023
    bleu s4, t0, Llop_lok
    mv s4, t0
Llop_lok:
    mv a0, s3
    call pthread_mutex_lock
    addi a0, s3, OFF_TOA_PASTE
    addi a1, s1, TS_INBUF
    mv a2, s4
    call memcpy
    addi t0, s3, OFF_TOA_PASTE
    add t0, t0, s4
    sb zero, 0(t0)
    li t0, 1
    sw t0, OFF_TOA_HAS_PASTE(s3)
    mv a0, s3
    call pthread_mutex_unlock
Llop_z:
    mv a0, s1
    call l_clear_inbuf
    tail pm_ep_22

.p2align 2
l_login_oauth_tick:
    mv t0, ra
    call pm_pro_24m
    li t0, TS_LOGIN_PTR
    add t0, s1, t0
    ld s2, 0(t0)
    beqz s2, Llot_ret
    ld s3, TL_OA_PTR(s2)
    beqz s3, Llot_ret
    mv a0, s3
    call pthread_mutex_lock
    lwu t0, OFF_TOA_UI_DIRTY(s3)
    beqz t0, Llot_chk_done
    sw zero, OFF_TOA_UI_DIRTY(s3)
    lbu t0, OFF_TOA_UCODE(s3)
    beqz t0, Llot_n_url
    lbu t0, OFF_TOA_URL(s3)
    beqz t0, Llot_n_st
    mv a0, s1
    li a1, 1
    li a2, TA_OA_DEV
    addi a3, s3, OFF_TOA_URL
    addi a4, s3, OFF_TOA_UCODE
    call l_notice_fmt
    j Llot_chk_done
Llot_n_url:
    lbu t0, OFF_TOA_URL(s3)
    beqz t0, Llot_n_st
    mv a0, s1
    li a1, 1
    li a2, TA_OA_URL
    addi a3, s3, OFF_TOA_URL
    call l_notice_fmt
    j Llot_chk_done
Llot_n_st:
    lbu t0, OFF_TOA_STATUS(s3)
    beqz t0, Llot_chk_done
    mv a0, s1
    li a1, 1
    addi a2, s3, OFF_TOA_STATUS
    call l_set_notice
Llot_chk_done:
    lwu s4, OFF_TOA_DONE(s3)
    lw s5, OFF_TOA_RC(s3)
    mv a0, s3
    call pthread_mutex_unlock
    beqz s4, Llot_ret
    ld a0, OFF_TOA_TH(s3)
    li a1, 0
    call pthread_join
    sw zero, OFF_TOA_ACTIVE(s3)
    bnez s5, Llot_err
    mv a0, s1
    mv a1, s2
    addi a2, s3, OFF_TOA_CRED
    call l_login_save_cred
    j Llot_finish
Llot_err:
    lbu t0, OFF_TOA_SIG(s3)
    fence r, rw
    beqz t0, Llot_err_msg
    mv a0, s1
    li a1, 1
    li a2, TA_LG_CANC
    call l_notice_id
    j Llot_finish
Llot_err_msg:
    lbu t0, OFF_TOA_STATUS(s3)
    beqz t0, Llot_err_def
    mv a0, s1
    li a1, 3
    addi a2, s3, OFF_TOA_STATUS
    call l_set_notice
    j Llot_finish
Llot_err_def:
    mv a0, s1
    li a1, 3
    li a2, TA_OA_FAIL
    call l_notice_id
Llot_finish:
    mv a0, s1
    call l_login_oauth_cleanup
    mv a0, s1
    call l_clear_inbuf
    li t0, TS_PICK_ON
    add t0, s1, t0
    sw zero, 0(t0)
    sw zero, TL_MASK(s2)
Llot_ret:
    tail pm_ep_24

.p2align 2
l_login_ensure:
    li t0, TS_LOGIN_PTR
    add t0, s1, t0
    ld a0, 0(t0)
    bnez a0, Lle_ret
    addi sp, sp, -16
    sd ra, 8(sp)
    li a0, 1
    li a1, SZ_TUI_LOGIN
    call calloc
    li t0, TS_LOGIN_PTR
    add t0, s1, t0
    sd a0, 0(t0)
    ld ra, 8(sp)
    addi sp, sp, 16
Lle_ret:
    ret

.p2align 2
l_login_cancel:
    mv t0, ra
    call pm_pro_20m
    mv a0, s1
    call l_login_oauth_cleanup
    mv a0, s1
    call l_clear_inbuf
    li t0, TS_PICK_ON
    add t0, s1, t0
    sw zero, 0(t0)
    li t0, TS_LOGIN_PTR
    add t0, s1, t0
    ld s2, 0(t0)
    beqz s2, Llc_ret
    li t0, TL_CRED
    add a0, s2, t0
    call pm_auth_zero_cred
    sw zero, TL_MASK(s2)
    sw zero, TL_STEP(s2)
Llc_ret:
    tail pm_ep_20

.p2align 2
l_login_refilter:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -336
    li t0, TS_PICK_ON
    add t0, s1, t0
    lwu s2, 0(t0)
    li s5, 0
    li t0, TS_PICK_Q
    add s7, s1, t0
    li t0, 3
    beq s2, t0, Llr_logout
    call pm_auth_provider_count
    mv s4, a0
    li s6, 0
Llr_ll:
    bgeu s6, s4, Llr_done
    li t0, 512
    bgeu s5, t0, Llr_done
    mv a0, s6
    mv a1, sp
    call pm_auth_provider_get
    beqz a0, Llr_lnx
    lbu t0, 0(s7)
    beqz t0, Llr_lhit
    addi a0, sp, OFF_PM_ID
    mv a1, s7
    call l_ci_contains
    bnez a0, Llr_lhit
    addi a0, sp, OFF_PM_NAME
    mv a1, s7
    call l_ci_contains
    beqz a0, Llr_lnx
Llr_lhit:
    li t0, TS_PICK_IDX
    add t0, s1, t0
    slli t1, s5, 1
    add t0, t0, t1
    sh s6, 0(t0)
    addi s5, s5, 1
Llr_lnx:
    addi s6, s6, 1
    j Llr_ll
Llr_logout:
    call l_login_ensure
    mv s3, a0
    lwu s4, TL_LO_CNT(s3)
    li s6, 0
Llr_ol:
    bgeu s6, s4, Llr_done
    li t0, 48
    mul t0, s6, t0
    addi t1, s3, TL_LO_IDS
    add s8, t1, t0
    lbu t0, 0(s7)
    beqz t0, Llr_ohit
    mv a0, s8
    mv a1, s7
    call l_ci_contains
    beqz a0, Llr_onx
Llr_ohit:
    li t0, TS_PICK_IDX
    add t0, s1, t0
    slli t1, s5, 1
    add t0, t0, t1
    sh s6, 0(t0)
    addi s5, s5, 1
Llr_onx:
    addi s6, s6, 1
    j Llr_ol
Llr_done:
    mv a0, s1
    mv a1, s5
    call l_pick_clamp
    tail pm_ep_26

.p2align 2
l_login_list_load:
    mv t0, ra
    call pm_pro_20
    call l_login_ensure
    mv s2, a0
    addi a0, s2, TL_LO_IDS
    addi a1, s2, TL_LO_TYPES
    li a2, 64
    call pm_auth_list
    sw a0, TL_LO_CNT(s2)
    tail pm_ep_20

.p2align 2
l_login_open:
    mv t0, ra
    call pm_pro_22m
    call l_login_list_load
    mv a0, s1
    li a1, 2
    call l_reset_pick
    mv a0, s1
    mv a1, s2
    call l_set_pick_query
    mv a0, s1
    call l_login_refilter
    tail pm_ep_22

.p2align 2
l_logout_open:
    mv t0, ra
    call pm_pro_20m
    call l_login_list_load
    bnez a0, Lloo_show
    mv a0, s1
    li a1, 1
    li a2, TA_LO_NONE
    call l_notice_id
    tail pm_ep_20
Lloo_show:
    mv a0, s1
    li a1, 3
    call l_reset_pick
    mv a0, s1
    call l_login_refilter
    tail pm_ep_20

.p2align 2
l_login_start_prov:
    mv t0, ra
    call pm_pro_24m
    call l_login_ensure
    mv s3, a0
    slli a0, s2, 32
    srli a0, a0, 32
    addi a1, s3, TL_PROV
    call pm_auth_provider_get
    beqz a0, Llsp_ret
    li t0, TL_CRED
    add a0, s3, t0
    call pm_auth_zero_cred
    sw zero, TL_STEP(s3)
    sw zero, TL_METH(s3)
    lwu s4, (TL_PROV + OFF_PM_FLAGS)(s3)
    lwu s5, (TL_PROV + OFF_PM_KIND)(s3)
    andi t0, s4, PM_PFLAG_HONESTY_V
    beqz t0, Llsp_chk_unsup
    li a2, TA_LG_HON
    j Llsp_refuse
Llsp_chk_unsup:
    andi t0, s4, PM_PFLAG_UNSUP_V
    beqz t0, Llsp_enter
    li a2, TA_LG_UNSUP
    bnez s5, Llsp_refuse
    li a2, TA_LG_CLS
Llsp_refuse:
    li t0, TS_PICK_ON
    add t0, s1, t0
    sw zero, 0(t0)
    mv a0, s1
    li a1, 3
    addi a3, s3, (TL_PROV + OFF_PM_NAME)
    call l_notice_fmt
    j Llsp_ret
Llsp_enter:
    mv a0, s1
    call l_clear_inbuf
    li t0, (TL_CRED + OFF_AC_TYPE)
    add t0, s3, t0
    li t1, 1
    sw t1, 0(t0)
    andi t0, s4, (PM_PFLAG_CLOUD_V | PM_PFLAG_OAUTH_V)
    beqz t0, Llsp_no_meth
    li t1, 3
    andi t0, s4, PM_PFLAG_CLOUD_V
    bnez t0, Llsp_meth_go
    li t1, 2
    li t2, 9
    bne s5, t2, Llsp_meth_go
    li t1, 3
Llsp_meth_go:
    sw t1, TL_MCNT(s3)
    li t0, TS_PICK_CNT
    add t0, s1, t0
    sw t1, 0(t0)
    mv a0, s1
    li a1, 4
    call l_reset_pick
    j Llsp_ret
Llsp_no_meth:
    li t0, TS_PICK_ON
    add t0, s1, t0
    li t1, 5
    sw t1, 0(t0)
    li a1, 1
    li a2, TA_LG_P_KEY
    li t0, 4
    beq s5, t0, Llsp_pset
    andi t0, s4, PM_PFLAG_EXTRA_URL_V
    beqz t0, Llsp_pset
    li a1, 0
    li a2, TA_LG_P_URL
Llsp_pset:
    mv a0, s3
    call l_prompt_set
Llsp_ret:
    tail pm_ep_24

.p2align 2
l_login_pick_method:
    mv t0, ra
    call pm_pro_24m
    slli s2, s2, 32
    srli s2, s2, 32
    call l_login_ensure
    mv s3, a0
    sw s2, TL_METH(s3)
    sw zero, TL_STEP(s3)
    li t0, TL_CRED
    add a0, s3, t0
    call pm_auth_zero_cred
    li t0, (TL_CRED + OFF_AC_TYPE)
    add t0, s3, t0
    li t1, 1
    sw t1, 0(t0)
    mv a0, s1
    call l_clear_inbuf
    lwu s4, (TL_PROV + OFF_PM_KIND)(s3)
    lwu s5, (TL_PROV + OFF_PM_FLAGS)(s3)
    andi t0, s5, PM_PFLAG_OAUTH_V
    beqz t0, Llpm_cloud
    bnez s2, Llpm_oa_nz
    mv a0, s1
    li a1, 0
    call l_login_start_oauth
    tail pm_ep_24
Llpm_oa_nz:
    andi t0, s5, PM_PFLAG_API_KEY_V
    bnez t0, Llpm_oa_rad
    li a0, TA_ID_CODEX_DEV
    j Llpm_oa_dev
Llpm_oa_rad:
    li t0, 9
    bne s4, t0, Llpm_oa_key
    li t0, 1
    bne s2, t0, Llpm_oa_key
    li a0, TA_ID_RAD_DEV
Llpm_oa_dev:
    call pm_sp
    mv a1, a0
    mv a0, s1
    call l_login_start_oauth
    tail pm_ep_24
Llpm_oa_key:
    li a1, 1
    li a2, TA_LG_P_KEY
    j Llpm_setp
Llpm_cloud:
    li t0, 8
    beq s4, t0, Llpm_br
    li a1, 1
    li a2, TA_LG_P_KEY
    beqz s2, Llpm_setp
    li a1, 0
    li a2, TA_LG_P_VPROJ
    j Llpm_setp
Llpm_br:
    li a1, 1
    li a2, TA_LG_P_BRTOK
    beqz s2, Llpm_setp
    li a1, 0
    li a2, TA_LG_P_BRPF
    li t0, 1
    beq s2, t0, Llpm_setp
    li a2, TA_LG_P_BRCH
Llpm_setp:
    li t0, TS_PICK_ON
    add t0, s1, t0
    li t1, 5
    sw t1, 0(t0)
    mv a0, s3
    call l_prompt_set
    tail pm_ep_24

.p2align 2
l_login_on_input:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -1056
    call l_login_ensure
    mv s2, a0
    ld s3, TS_INLEN(s1)
    li t0, 1023
    bleu s3, t0, Lloi_lok
    mv s3, t0
Lloi_lok:
    mv a0, sp
    addi a1, s1, TS_INBUF
    mv a2, s3
    call memcpy
    add t0, sp, s3
    sb zero, 0(t0)
    mv a0, s1
    call l_clear_inbuf
    lwu s4, (TL_PROV + OFF_PM_FLAGS)(s2)
    lwu s5, TL_STEP(s2)
    lwu s7, (TL_PROV + OFF_PM_KIND)(s2)
    andi t0, s4, PM_PFLAG_CLOUD_V
    bnez t0, Lloi_cloud
    li t0, 4
    beq s7, t0, Lloi_azure
    andi t0, s4, PM_PFLAG_EXTRA_URL_V
    bnez t0, Lloi_llama
    beqz s5, Lloi_std0
    li t0, 1
    bne s5, t0, Lloi_cf2
    andi t0, s4, PM_PFLAG_CF_GW_V
    li a0, 2
    beqz t0, Lloi_exec
    li a0, 3
    j Lloi_exec
Lloi_std0:
    andi t0, s4, (PM_PFLAG_CF_ACCT_V | PM_PFLAG_CF_GW_V)
    snez a0, t0
    j Lloi_exec
Lloi_cf2:
    li a0, 4
    j Lloi_exec
Lloi_llama:
    addi a0, s5, 5
    j Lloi_exec
Lloi_azure:
    addi a0, s5, 7
    j Lloi_exec
Lloi_cloud:
    lwu s6, TL_METH(s2)
    li t0, 8
    beq s7, t0, Lloi_br
    beqz s6, Lloi_vx_ak
    beqz s5, Lloi_vx0
    li t0, 1
    bne s5, t0, Lloi_vx2
    li a0, 10
    li t0, 2
    bne s6, t0, Lloi_exec
    li a0, 11
    j Lloi_exec
Lloi_vx_ak:
    li a0, 0
    j Lloi_exec
Lloi_vx0:
    li a0, 9
    j Lloi_exec
Lloi_vx2:
    li a0, 12
    j Lloi_exec
Lloi_br:
    li t0, 2
    beq s6, t0, Lloi_save
    bnez s5, Lloi_br1
    addi a0, s6, 13
    j Lloi_exec
Lloi_br1:
    li a0, 15
Lloi_exec:
    mv s4, a0
    li a0, TA_LOGIN_STEPS
    call pm_sp
    slli t0, s4, 3
    add s5, a0, t0
    lhu s6, 0(s5)
    andi t0, s6, 3
    mv s7, sp
    bnez s3, Lloi_have_val
    beqz t0, Lloi_empty_err
    li t1, 1
    beq t0, t1, Lloi_save
    lhu a0, 4(s5)
    call pm_sp
    mv s7, a0
Lloi_have_val:
    andi t0, s6, 4
    beqz t0, Lloi_do_env
    mv a0, s2
    mv a1, s7
    call l_set_cred_key
    j Lloi_post
Lloi_do_env:
    lhu a2, 2(s5)
    andi t0, s6, 16
    beqz t0, Lloi_env_slot
    mv a0, s7
    li a1, TA_HTTP_PFX
    call pm_sstarts
    li a2, TA_ENV_AZRES
    beqz a0, Lloi_env_slot
    li a2, TA_ENV_AZURL
Lloi_env_slot:
    srli a1, s6, 5
    andi a1, a1, 3
    andi t0, s6, 8
    beqz t0, Lloi_env_go
    li t0, (TL_CRED + OFF_AC_ENV_CNT)
    add t0, s2, t0
    lwu a1, 0(t0)
Lloi_env_go:
    mv a0, s2
    mv a3, s7
    call l_set_cred_env
Lloi_post:
    lhu a2, 6(s5)
    beqz a2, Lloi_save
    srli t0, s6, 8
    andi t0, t0, 3
    sw t0, TL_STEP(s2)
    srli a1, s6, 7
    andi a1, a1, 1
    mv a0, s2
    call l_prompt_set
    j Lloi_zret
Lloi_save:
    mv a0, sp
    li a1, 1024
    call pm_zero
    mv a0, s1
    mv a1, s2
    li t0, TL_CRED
    add a2, s2, t0
    call l_login_save_cred
    li t0, TL_CRED
    add a0, s2, t0
    call pm_auth_zero_cred
    li t0, TS_PICK_ON
    add t0, s1, t0
    sw zero, 0(t0)
    sw zero, TL_MASK(s2)
    sw zero, TL_STEP(s2)
    tail pm_ep_26
Lloi_empty_err:
    mv a0, s1
    call l_login_cancel
    mv a0, s1
    li a1, 3
    li a2, TA_LG_EMPTY
    call l_notice_id
Lloi_zret:
    mv a0, sp
    li a1, 1024
    call pm_zero
    tail pm_ep_26

.p2align 2
l_draw_picker:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -624
    slli s3, s3, 32
    srli s3, s3, 32
    slli s4, s4, 32
    srli s4, s4, 32
    slli s5, a4, 32
    srli s5, s5, 32
    mv a0, s2
    mv a1, s4
    li a2, PAL_BMUTED
    call l_hline_pal
    addi s6, s4, 1
    li t0, TS_PICK_ON
    add t0, s1, t0
    lwu t1, (TS_PICK_CNT - TS_PICK_ON)(t0)
    sd t1, 8(sp)
    addi t2, t0, (TS_PICK_Q - TS_PICK_ON)
    lbu t3, 0(t2)
    bnez t3, Ldp_hq
    li a0, TA_PK_ALL
    call pm_sp
    mv t2, a0
Ldp_hq:
    sd t2, 0(sp)
    li t0, TS_PICK_ON
    add t0, s1, t0
    lwu t1, 0(t0)
    li t2, 4
    bne t1, t2, Ldp_htbl
    ld t2, (TS_LOGIN_PTR - TS_PICK_ON)(t0)
    addi t2, t2, (TL_PROV + OFF_PM_NAME)
    sd t2, 0(sp)
Ldp_htbl:
    addi s7, t1, -1
    li a0, TA_PK_HDRS
    call pm_sp
    slli t0, s7, 1
    add t0, a0, t0
    lhu a2, 0(t0)
    addi a0, sp, 32
    li a1, 192
    ld a3, 0(sp)
    ld a4, 8(sp)
    call pm_snpr_id
    mv a0, s2
    li a1, 1
    mv a2, s6
    addi a3, s3, -2
    addi a4, sp, 32
    li a5, PAL_ACCENT
    li a6, PAL_DEF
    li a7, PM_ATTR_BOLD
    call l_draw_cstr
    addi s5, s5, -2
    li t0, TS_PICK_ON
    add t0, s1, t0
    lwu s7, (TS_PICK_SCROLL - TS_PICK_ON)(t0)
    lwu s8, (TS_PICK_SEL - TS_PICK_ON)(t0)
    bgeu s8, s7, Ldp_sc_lo
    mv s7, s8
Ldp_sc_lo:
    add t1, s7, s5
    bltu s8, t1, Ldp_sc_ok
    sub s7, s8, s5
    addi s7, s7, 1
Ldp_sc_ok:
    sw s7, (TS_PICK_SCROLL - TS_PICK_ON)(t0)
    lwu t1, (TS_PICK_CNT - TS_PICK_ON)(t0)
    sw t1, 232(sp)
    lwu t1, 0(t0)
    sw t1, 252(sp)
    li t2, 1
    bne t1, t2, Ldp_l_init
    ld s9, (TS_CAT - TS_PICK_ON)(t0)
    ld s9, OFF_CAT_ENT(s9)
Ldp_l_init:
    li s10, 0
Ldp_l:
    bgeu s10, s5, Ldp_ret
    add t0, s7, s10
    lwu t1, 232(sp)
    bgeu t0, t1, Ldp_ret
    addi s6, s4, 2
    add s6, s6, s10
    sw t0, 236(sp)
    li t1, PAL_DEF
    bne t0, s8, Ldp_bg_st
    li t1, PAL_USER_BG
Ldp_bg_st:
    sw t1, 248(sp)
    beqz t1, Ldp_dispatch
    mv a0, s2
    mv a1, s6
    mv a2, t1
    call l_fill_pal_row
Ldp_dispatch:
    lwu t0, 236(sp)
    li a0, TA_PK_SP
    bne t0, s8, Ldp_arw_sp
    li a0, TA_PK_ARW
Ldp_arw_sp:
    call pm_sp
    sd a0, 0(sp)
    lwu t0, 236(sp)
    li t1, TS_PICK_IDX
    add t1, s1, t1
    slli t2, t0, 1
    add t1, t1, t2
    lhu t2, 0(t1)
    lwu t3, 252(sp)
    li t4, 2
    beq t3, t4, Ldp_row_login
    li t4, 3
    beq t3, t4, Ldp_row_logout
    li t4, 4
    beq t3, t4, Ldp_row_meth
    li t4, SZ_PM_ME
    mul t4, t2, t4
    add t4, s9, t4
    sd t4, 240(sp)
    addi a0, sp, 216
    lwu a1, OFF_ME_CTXW(t4)
    call l_fmt_ctxw
    ld t4, 240(sp)
    ld a3, 0(sp)
    addi a4, t4, OFF_ME_PROV
    addi a5, t4, OFF_ME_ID
    addi a6, sp, 216
    addi a7, t4, OFF_ME_SRC
    li a2, TA_PK_ROW
    j Ldp_row_sn
Ldp_row_login:
    mv a0, t2
    addi a1, sp, 272
    call pm_auth_provider_get
    lwu t0, (272 + OFF_PM_FLAGS)(sp)
    li t1, TA_ST_API
    andi t2, t0, PM_PFLAG_OAUTH_V
    beqz t2, Ldp_rl_h
    li t1, TA_ST_OA
Ldp_rl_h:
    andi t2, t0, PM_PFLAG_HONESTY_V
    beqz t2, Ldp_rl_u
    li t1, TA_ST_DIS
    j Ldp_rl_fmt
Ldp_rl_u:
    andi t2, t0, PM_PFLAG_UNSUP_V
    beqz t2, Ldp_rl_env
    li t1, TA_ST_UNS
    j Ldp_rl_fmt
Ldp_rl_env:
    sw t1, 264(sp)
    li t2, TS_LOGIN_PTR
    add t2, s1, t2
    ld t3, 0(t2)
    beqz t3, Ldp_rl_env2
    lwu t4, TL_LO_CNT(t3)
    li t5, 0
Ldp_rl_sl:
    bgeu t5, t4, Ldp_rl_env2
    sw t4, 256(sp)
    sw t5, 260(sp)
    li t6, 48
    mul t6, t5, t6
    addi a0, t3, TL_LO_IDS
    add a0, a0, t6
    addi a1, sp, (272 + OFF_PM_ID)
    call strcasecmp
    lwu t4, 256(sp)
    lwu t5, 260(sp)
    li t2, TS_LOGIN_PTR
    add t2, s1, t2
    ld t3, 0(t2)
    bnez a0, Ldp_rl_snx
    li t1, TA_ST_STO
    j Ldp_rl_fmt
Ldp_rl_snx:
    addi t5, t5, 1
    j Ldp_rl_sl
Ldp_rl_env2:
    lwu t1, 264(sp)
    lbu t0, (272 + OFF_PM_ENVK)(sp)
    beqz t0, Ldp_rl_fmt
    addi a0, sp, (272 + OFF_PM_ENVK)
    call getenv
    lwu t1, 264(sp)
    beqz a0, Ldp_rl_fmt
    lbu t0, 0(a0)
    beqz t0, Ldp_rl_fmt
    li t1, TA_ST_ENV
Ldp_rl_fmt:
    mv a0, t1
    call pm_sp
    mv a6, a0
    ld a3, 0(sp)
    addi a4, sp, (272 + OFF_PM_NAME)
    addi a5, sp, (272 + OFF_PM_ID)
    li a2, TA_LG_ROW
    j Ldp_row_sn
Ldp_row_logout:
    li t0, TS_LOGIN_PTR
    add t0, s1, t0
    ld t1, 0(t0)
    li t3, 48
    mul t3, t2, t3
    addi t4, t1, TL_LO_IDS
    add t4, t4, t3
    sd t4, 8(sp)
    addi t4, t1, TL_LO_TYPES
    add t4, t4, t2
    lbu t3, 0(t4)
    li a0, TA_ST_API
    li t4, 2
    bne t3, t4, Ldp_rlo_sp
    li a0, TA_ST_OA
Ldp_rlo_sp:
    call pm_sp
    mv a5, a0
    ld a3, 0(sp)
    ld a4, 8(sp)
    li a2, TA_LO_ROW
    j Ldp_row_sn
Ldp_row_meth:
    li t0, TS_LOGIN_PTR
    add t0, s1, t0
    ld t1, 0(t0)
    lwu t2, (TL_PROV + OFF_PM_FLAGS)(t1)
    lwu t3, (TL_PROV + OFF_PM_KIND)(t1)
    andi t4, t2, PM_PFLAG_OAUTH_V
    beqz t4, Ldp_rm_cloud
    li t5, 0
    andi t4, t2, PM_PFLAG_API_KEY_V
    beqz t4, Ldp_rm_lu
    li t4, 9
    beq t3, t4, Ldp_rm_lu
    li t5, 1
    j Ldp_rm_lu
Ldp_rm_cloud:
    li t5, 2
    li t4, 8
    beq t3, t4, Ldp_rm_lu
    li t5, 3
Ldp_rm_lu:
    lwu t0, 236(sp)
    slli t1, t5, 1
    add t5, t5, t1
    add t5, t5, t0
    sw t5, 264(sp)
    li a0, TA_METH_TBL
    call pm_sp
    lwu t5, 264(sp)
    slli t5, t5, 1
    add t5, a0, t5
    lhu a0, 0(t5)
    call pm_sp
    mv a4, a0
    ld a3, 0(sp)
    li a2, TA_MT_ROW
Ldp_row_sn:
    addi a0, sp, 48
    li a1, 160
    call pm_snpr_id
    lwu t0, 236(sp)
    li a5, PAL_TEXT
    li a7, 0
    bne t0, s8, Ldp_row_dr
    li a5, PAL_ACCENT
    li a7, PM_ATTR_BOLD
Ldp_row_dr:
    mv a0, s2
    li a1, 1
    mv a2, s6
    addi a3, s3, -2
    addi a4, sp, 48
    lwu a6, 248(sp)
    call l_draw_cstr
    addi s10, s10, 1
    j Ldp_l
Ldp_ret:
    tail pm_ep_28

.p2align 2
l_push_vl:
    mv t0, ra
    call pm_pro_26m
    mv s5, a4
    mv s6, a5
    mv s7, a6
    li t0, TS_VLPTR
    add t0, s1, t0
    ld t1, 8(t0)
    ld t2, 16(t0)
    bltu t1, t2, Lpvl_put
    slli s8, t2, 1
    bnez s8, Lpvl_re
    li s8, 256
Lpvl_re:
    ld a0, 0(t0)
    slli a1, s8, 5
    call realloc
    beqz a0, Lpvl_ret
    li t0, TS_VLPTR
    add t0, s1, t0
    sd a0, 0(t0)
    sd s8, 16(t0)
Lpvl_put:
    li t0, TS_VLPTR
    add t0, s1, t0
    ld t1, 8(t0)
    ld t2, 0(t0)
    slli t3, t1, 5
    add t3, t2, t3
    sd s2, VL_TEXT(t3)
    sw s3, VL_LEN(t3)
    sw s4, VL_KIND(t3)
    sw s5, VL_FG(t3)
    sw s6, VL_BG(t3)
    sw s7, VL_ATTR(t3)
    addi t1, t1, 1
    sd t1, 8(t0)
Lpvl_ret:
    tail pm_ep_26

.p2align 2
l_push_vl0:
    li a6, 0
    mv a5, a3
    mv a4, a2
    mv a3, a1
    li a1, 0
    li a2, 0
    j l_push_vl

.p2align 2
l_push_blank:
    li a1, 0
    li a2, PAL_DEF
    li a3, PAL_DEF
    j l_push_vl0

.p2align 2
l_push_wrapped:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -48
    mv s5, a4
    mv s6, a5
    mv s7, a6
    mv s8, a7
    lwu t0, 16(s0)
    sw t0, 0(sp)
    slli s4, s4, 32
    srli s4, s4, 32
    li t0, 8
    bgeu s4, t0, Lpw_mwok
    li s4, 8
Lpw_mwok:
    li s9, 0
    li s10, 0
    beqz s3, Lpw_empty
Lpw_outer:
    bgeu s9, s3, Lpw_done
    mv t0, s9
Lpw_findnl:
    bgeu t0, s3, Lpw_have_nl
    add t1, s2, t0
    lbu t1, 0(t1)
    li t2, 0x0a
    beq t1, t2, Lpw_have_nl
    addi t0, t0, 1
    j Lpw_findnl
Lpw_have_nl:
    mv t2, t0
    bleu t2, s9, Lpw_seg
    addi t3, t2, -1
    add t4, s2, t3
    lbu t4, 0(t4)
    li t5, 0x0d
    bne t4, t5, Lpw_seg
    mv t2, t3
Lpw_seg:
    sd t0, 8(sp)
    sd t2, 16(sp)
    mv t4, s9
Lpw_wrap:
    ld t2, 16(sp)
    sub t5, t2, t4
    lwu t0, 0(sp)
    beqz t0, Lpw_nolim
    bgeu s10, t0, Lpw_count_rem
Lpw_nolim:
    bleu t5, s4, Lpw_emit
    mv t5, s4
    mv t6, t5
    li t0, 0
    li t1, 20
    bleu t5, t1, Lpw_spback
    addi t0, t5, -20
Lpw_spback:
    bleu t6, t0, Lpw_emit
    addi t6, t6, -1
    add t1, t4, t6
    add t1, s2, t1
    lbu t1, 0(t1)
    li t2, 0x20
    bne t1, t2, Lpw_spback
    mv t5, t6
Lpw_emit:
    sd t4, 24(sp)
    sd t5, 32(sp)
    mv a0, s1
    add a1, s2, t4
    mv a2, t5
    mv a3, s5
    mv a4, s6
    mv a5, s7
    mv a6, s8
    call l_push_vl
    addi s10, s10, 1
    ld t4, 24(sp)
    ld t5, 32(sp)
    add t4, t4, t5
    ld t2, 16(sp)
    bgeu t4, t2, Lpw_nextnl
    add t1, s2, t4
    lbu t1, 0(t1)
    li t2, 0x20
    bne t1, t2, Lpw_wrap
    addi t4, t4, 1
    j Lpw_wrap
Lpw_nextnl:
    ld t0, 8(sp)
    addi s9, t0, 1
    j Lpw_outer
Lpw_count_rem:
    li a0, 1
Lpw_cr_l:
    bgeu s9, s3, Lpw_ret
    add t1, s2, s9
    lbu t1, 0(t1)
    li t2, 0x0a
    bne t1, t2, Lpw_cr_nx
    addi a0, a0, 1
Lpw_cr_nx:
    addi s9, s9, 1
    j Lpw_cr_l
Lpw_empty:
    mv a0, s1
    li a1, 0
    li a2, 0
    mv a3, s5
    mv a4, s6
    mv a5, s7
    mv a6, s8
    call l_push_vl
Lpw_done:
    li a0, 0
Lpw_ret:
    tail pm_ep_28

.p2align 2
l_push_md_text:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -16
    li s5, 0
    li s6, 0
Lpmd_l:
    bgeu s5, s3, Lpmd_d
    mv s7, s5
Lpmd_nl:
    bgeu s7, s3, Lpmd_hn
    add t0, s2, s7
    lbu t0, 0(t0)
    li t1, 0x0a
    beq t0, t1, Lpmd_hn
    addi s7, s7, 1
    j Lpmd_nl
Lpmd_hn:
    mv s8, s7
    bleu s8, s5, Lpmd_chkf
    addi t0, s8, -1
    add t1, s2, t0
    lbu t1, 0(t1)
    li t2, 0x0d
    bne t1, t2, Lpmd_chkf
    mv s8, t0
Lpmd_chkf:
    sub s9, s8, s5
    addi s10, s6, 6
    li t0, 3
    bltu s9, t0, Lpmd_emit
    add t0, s2, s5
    lbu t1, 0(t0)
    li t2, 0x60
    bne t1, t2, Lpmd_emit
    lbu t1, 1(t0)
    bne t1, t2, Lpmd_emit
    lbu t1, 2(t0)
    bne t1, t2, Lpmd_emit
    xori s6, s6, 1
    li s10, 6
Lpmd_emit:
    sd zero, 0(sp)
    mv a0, s1
    add a1, s2, s5
    mv a2, s9
    mv a3, s4
    mv a4, s10
    li a5, PAL_TEXT
    li a6, PAL_DEF
    li a7, 0
    call l_push_wrapped
    addi s5, s7, 1
    j Lpmd_l
Lpmd_d:
    tail pm_ep_28

.p2align 2
l_arena_fmt_id:
    mv t0, ra
    call pm_pro_24m
    li t0, TS_FARENA
    add a0, s1, t0
    li a1, 256
    li a2, 8
    call pm_arena_alloc
    mv s5, a0
    beqz s5, Laf_null
    li a1, 256
    mv a2, s2
    mv a3, s3
    mv a4, s4
    call pm_snpr_id
    mv a1, a0
    mv a0, s5
    tail pm_ep_24
Laf_null:
    li a0, 0
    li a1, 0
    tail pm_ep_24

.p2align 2
l_push_fmt_vl:
    mv t0, ra
    call pm_pro_28m
    mv s5, a4
    mv s6, a5
    mv s7, a6
    mv s8, a7
    call l_arena_fmt_id
    beqz a0, Lpfv_d
    mv a2, a1
    mv a1, a0
    mv a0, s1
    mv a3, s5
    mv a4, s6
    mv a5, s7
    mv a6, s8
    call l_push_vl
Lpfv_d:
    tail pm_ep_28

.p2align 2
l_push_cstr_id:
    mv t0, ra
    call pm_pro_24m
    mv a0, s2
    call pm_sp
    mv s2, a0
    call strlen
    mv a2, a0
    mv a0, s1
    mv a1, s2
    mv a3, s3
    mv a4, s4
    li a5, PAL_DEF
    li a6, 0
    call l_push_vl
    tail pm_ep_24

.p2align 2
l_build_vlines:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -32
    li t0, TS_VLCNT
    add t0, s1, t0
    sd zero, 0(t0)
    li t0, TS_FARENA
    add a0, s1, t0
    call pm_arena_reset
    slli s2, s2, 32
    srli s2, s2, 32
    addi s3, s2, -2
    li t0, 16
    bge s3, t0, Lbv_w_ok
    li s3, 16
Lbv_w_ok:
    mv a0, s1
    call l_push_blank
    li s4, 1
Lbv_mk:
    mv a0, s1
    mv a1, s4
    li a2, PAL_DIM
    li a3, PAL_DEF
    call l_push_vl0
    addi s4, s4, 1
    li t0, 4
    bltu s4, t0, Lbv_mk
    mv a0, s1
    call l_push_blank
    lwu t0, TS_EXPAND(s1)
    bnez t0, Lbv_exp
    mv a0, s1
    li a1, TA_HDR_MORE
    li a2, 4
    li a3, PAL_DIM
    call l_push_cstr_id
    j Lbv_onb
Lbv_exp:
    mv a0, s1
    li a1, TA_EXP1
    li a2, 4
    li a3, PAL_DIM
    call l_push_cstr_id
    mv a0, s1
    li a1, TA_EXP2
    li a2, 4
    li a3, PAL_MUTED
    call l_push_cstr_id
    mv a0, s1
    li a1, TA_EXP3
    li a2, 4
    li a3, PAL_DIM
    call l_push_cstr_id
Lbv_onb:
    mv a0, s1
    li a1, TA_HDR_ONB
    li a2, 4
    li a3, PAL_DIM
    call l_push_cstr_id
    ld s4, TS_AGENT(s1)
    beqz s4, Lbv_stream
    li t0, OFF_AG_MSGS
    add t0, s4, t0
    ld s5, 0(t0)
    ld s6, 8(t0)
    li s7, 0
Lbv_mloop:
    bgeu s7, s6, Lbv_stream
    li t0, SZ_PM_MSG
    mul t0, s7, t0
    add s8, s5, t0
    lwu s9, OFF_MSG_ROLE(s8)
    li t0, 1
    beq s9, t0, Lbv_user
    li t0, 2
    beq s9, t0, Lbv_asst
    li t0, 3
    beq s9, t0, Lbv_tool
    j Lbv_mnext
Lbv_user:
    mv a0, s1
    call l_push_blank
    mv a0, s1
    li a1, 5
    li a2, PAL_TEXT
    li a3, PAL_USER_BG
    call l_push_vl0
    sd zero, 0(sp)
    mv a0, s1
    ld a1, OFF_MSG_TEXT(s8)
    ld a2, OFF_MSG_TEXT_LEN(s8)
    mv a3, s3
    li a4, 5
    li a5, PAL_TEXT
    li a6, PAL_USER_BG
    li a7, 0
    call l_push_wrapped
    mv a0, s1
    li a1, 5
    li a2, PAL_TEXT
    li a3, PAL_USER_BG
    call l_push_vl0
    j Lbv_mnext
Lbv_asst:
    ld a1, OFF_MSG_TEXT(s8)
    ld a2, OFF_MSG_TEXT_LEN(s8)
    ld t0, OFF_MSG_ERRMSG(s8)
    bnez a2, Lbv_asst_go
    bnez t0, Lbv_asst_err
    j Lbv_mnext
Lbv_asst_go:
    mv a0, s1
    call l_push_blank
    mv a0, s1
    ld a1, OFF_MSG_TEXT(s8)
    ld a2, OFF_MSG_TEXT_LEN(s8)
    mv a3, s3
    call l_push_md_text
Lbv_asst_err:
    ld s10, OFF_MSG_ERRMSG(s8)
    beqz s10, Lbv_mnext
    lbu t0, 0(s10)
    beqz t0, Lbv_mnext
    mv a0, s1
    call l_push_blank
    mv a0, s1
    li a1, TA_ERRFMT
    mv a2, s10
    call l_arena_fmt_id
    beqz a0, Lbv_mnext
    sd zero, 0(sp)
    mv a2, a1
    mv a1, a0
    mv a0, s1
    mv a3, s3
    li a4, 10
    li a5, PAL_ERR
    li a6, PAL_TERR_BG
    li a7, PM_ATTR_BOLD
    call l_push_wrapped
    j Lbv_mnext
Lbv_tool:
    mv a0, s1
    call l_push_blank
    lbu s9, OFF_MSG_IS_ERR(s8)
    li s10, PAL_TOK_BG
    beqz s9, Lbv_tbg_ok
    li s10, PAL_TERR_BG
Lbv_tbg_ok:
    li a0, TA_TOOL_DEF
    call pm_sp
    ld a2, OFF_MSG_TNAME(s8)
    bnez a2, Lbv_tn_ok
    mv a2, a0
Lbv_tn_ok:
    sd a2, 16(sp)
    li a0, TA_OK
    beqz s9, Lbv_ts_sp
    li a0, TA_ERR
Lbv_ts_sp:
    call pm_sp
    mv a3, a0
    ld a2, 16(sp)
    mv a0, s1
    li a1, TA_THDR
    li a4, 8
    li a5, PAL_TEXT
    mv a6, s10
    li a7, PM_ATTR_BOLD
    call l_push_fmt_vl
Lbv_tbody:
    ld a1, OFF_MSG_TEXT(s8)
    ld a2, OFF_MSG_TEXT_LEN(s8)
    beqz a2, Lbv_mnext
    lwu t0, TS_EXPAND(s1)
    li t1, 4
    beqz t0, Lbv_tb_lim
    li t1, 20
Lbv_tb_lim:
    sd t1, 0(sp)
    li a5, PAL_MUTED
    beqz s9, Lbv_tb_fg
    li a5, PAL_ERR
Lbv_tb_fg:
    mv a0, s1
    mv a3, s3
    li a4, 9
    mv a6, s10
    li a7, 0
    call l_push_wrapped
    beqz a0, Lbv_mnext
    mv a2, a0
    mv a0, s1
    li a1, TA_MOREL
    li a4, 9
    li a5, PAL_DIM
    mv a6, s10
    li a7, 0
    call l_push_fmt_vl
Lbv_mnext:
    addi s7, s7, 1
    j Lbv_mloop
Lbv_stream:
    lwu t0, TS_STREAMING(s1)
    beqz t0, Lbv_notice
    ld a1, TS_SBUF(s1)
    ld a2, (TS_SBUF + OFF_BUF_LEN)(s1)
    beqz a2, Lbv_actool
    mv a0, s1
    call l_push_blank
    mv a0, s1
    ld a1, TS_SBUF(s1)
    ld a2, (TS_SBUF + OFF_BUF_LEN)(s1)
    mv a3, s3
    call l_push_md_text
Lbv_actool:
    lbu t0, TS_ACTOOL(s1)
    beqz t0, Lbv_notice
    mv a0, s1
    call l_push_blank
    mv a0, s1
    li a1, TA_TRUN
    addi a2, s1, TS_ACTOOL
    li a4, 8
    li a5, PAL_TEXT
    li a6, PAL_TPEND_BG
    li a7, PM_ATTR_BOLD
    call l_push_fmt_vl
Lbv_notice:
    lwu s9, TS_NKIND(s1)
    beqz s9, Lbv_done
    lbu t0, TS_NOTICE(s1)
    beqz t0, Lbv_done
    mv a0, s1
    call l_push_blank
    li s10, PAL_TPEND_BG
    li s8, PAL_TEXT
    li t0, 2
    bne s9, t0, Lbv_nc3
    li s10, PAL_TOK_BG
    li s8, PAL_OK
    j Lbv_nc_emit
Lbv_nc3:
    li t0, 3
    bne s9, t0, Lbv_nc_emit
    li s10, PAL_TERR_BG
    li s8, PAL_ERR
Lbv_nc_emit:
    addi a0, s1, TS_NOTICE
    call strlen
    li t0, 12
    sd t0, 0(sp)
    mv a2, a0
    mv a0, s1
    addi a1, s1, TS_NOTICE
    mv a3, s3
    li a4, 10
    mv a5, s8
    mv a6, s10
    li a7, 0
    call l_push_wrapped
Lbv_done:
    tail pm_ep_28

.p2align 2
l_draw_mark_row:
    mv t0, ra
    call pm_pro_24m
    addi sp, sp, -16
    lwu s4, OFF_SCR_COLS(s1)
    li a0, TA_MARK_TBL
    call pm_sp
    mv s5, a0
    li s6, 9
Ldmr_l:
    beqz s6, Ldmr_d
    lbu t0, 0(s5)
    bne t0, s3, Ldmr_nx
    lbu t1, 2(s5)
    andi t2, t1, 0x80
    beqz t2, Ldmr_wfix
    andi t1, t1, 0x7f
    sub t1, s4, t1
    blez t1, Ldmr_nx
Ldmr_wfix:
    sw t1, 0(sp)
    lbu t0, 6(s5)
    lbu t1, 7(s5)
    slli t1, t1, 8
    or a0, t0, t1
    call pm_sp
    mv a4, a0
    lwu a3, 0(sp)
    mv a0, s1
    lbu a1, 1(s5)
    mv a2, s2
    lbu a5, 3(s5)
    li a6, PAL_DEF
    lbu a7, 4(s5)
    call l_draw_cstr
Ldmr_nx:
    addi s5, s5, 8
    addi s6, s6, -1
    j Ldmr_l
Ldmr_d:
    tail pm_ep_24

.p2align 2
l_render_state:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -432
    ld s2, TS_SCR(s1)
    li a0, PAL_DEF
    call l_pal
    mv a1, a0
    mv a0, s2
    call pm_tui_clear
    lwu s3, OFF_SCR_COLS(s2)
    lwu s4, OFF_SCR_ROWS(s2)
    li s5, 1
    li t0, 6
    bltu s4, t0, Lrs_vhok
    addi s5, s4, -5
Lrs_vhok:
    sw zero, 396(sp)
    li t0, TS_PICK_ON
    add t0, s1, t0
    lwu t0, 0(t0)
    beqz t0, Lrs_bld
    li t1, 5
    bgeu t0, t1, Lrs_bld
    li t1, 12
    bltu s4, t1, Lrs_bld
    addi t1, s4, -7
    li t2, 12
    bleu t1, t2, Lrs_phok
    mv t1, t2
Lrs_phok:
    sw t1, 396(sp)
    sub s5, s5, t1
Lrs_bld:
    mv a0, s1
    mv a1, s3
    call l_build_vlines
    li t0, TS_VLCNT
    add t0, s1, t0
    ld s6, 0(t0)
    li s7, 0
    bleu s6, s5, Lrs_sc0
    sub t0, s6, s5
    lwu t1, TS_SCROLL(s1)
    bleu t1, t0, Lrs_sc_ok
    mv t1, t0
Lrs_sc_ok:
    sw t1, TS_SCROLL(s1)
    sub s7, t0, t1
    j Lrs_vloop_init
Lrs_sc0:
    sw zero, TS_SCROLL(s1)
Lrs_vloop_init:
    li s8, 0
    li t0, TS_VLPTR
    add t0, s1, t0
    ld s9, 0(t0)
Lrs_vloop:
    bgeu s8, s5, Lrs_editor
    add t0, s7, s8
    bgeu t0, s6, Lrs_editor
    slli t0, t0, 5
    add s10, s9, t0
    lwu t0, VL_KIND(s10)
    beqz t0, Lrs_vnext
    addi a2, t0, -1
    li t1, 3
    bltu a2, t1, Lrs_km_go
    li t1, 6
    beq t0, t1, Lrs_kmd
    li t1, 7
    beq t0, t1, Lrs_kmd
    lwu a2, VL_BG(s10)
    beqz a2, Lrs_ktxt
    mv a0, s2
    mv a1, s8
    call l_fill_pal_row
Lrs_ktxt:
    lwu a5, VL_LEN(s10)
    beqz a5, Lrs_vnext
    lwu t0, VL_ATTR(s10)
    sd t0, 0(sp)
    mv a0, s2
    li a1, 1
    mv a2, s8
    addi a3, s3, -2
    ld a4, VL_TEXT(s10)
    lwu a6, VL_FG(s10)
    lwu a7, VL_BG(s10)
    call l_draw_t
    j Lrs_vnext
Lrs_km_go:
    mv a0, s2
    mv a1, s8
    call l_draw_mark_row
    j Lrs_vnext
Lrs_kmd:
    addi t0, t0, -6
    sw t0, 400(sp)
    li a0, PAL_DEF
    call l_pal
    mv a7, a0
    mv a0, s2
    li a1, 1
    mv a2, s8
    addi a3, s3, -2
    ld a4, VL_TEXT(s10)
    lwu a5, VL_LEN(s10)
    lwu a6, 400(sp)
    call pm_tui_draw_markdown_line
Lrs_vnext:
    addi s8, s8, 1
    j Lrs_vloop
Lrs_editor:
    lwu a4, 396(sp)
    beqz a4, Lrs_ed_go
    mv a0, s1
    mv a1, s2
    mv a2, s3
    mv a3, s5
    call l_draw_picker
Lrs_ed_go:
    li t0, 5
    bltu s4, t0, Lrs_emit
    li s6, PAL_BACCENT
    ld t0, TS_INLEN(s1)
    beqz t0, Lrs_rcol
    lbu t0, TS_INBUF(s1)
    li t1, 0x21
    bne t0, t1, Lrs_rcol
    li s6, PAL_BORDER
Lrs_rcol:
    addi s8, s4, -5
    mv a0, s2
    mv a1, s8
    mv a2, s6
    call l_hline_pal
    lwu t0, TS_STREAMING(s1)
    beqz t0, Lrs_top_sc
    li a0, TA_SPIN
    call pm_sp
    lwu t0, TS_SPIN(s1)
    andi t0, t0, 7
    slli t0, t0, 2
    add a3, a0, t0
    addi a0, sp, 32
    li a1, 96
    li a2, TA_WORK
    call pm_snpr_id
    addi a4, sp, 32
    li a5, PAL_ACCENT
    li a7, 0
    j Lrs_top_draw
Lrs_top_sc:
    lwu t0, TS_SCROLL(s1)
    beqz t0, Lrs_top_sl
    li a0, TA_SCROLLED
    li s7, PAL_MUTED
    j Lrs_top_id
Lrs_top_sl:
    li t0, TS_PICK_ON
    add t0, s1, t0
    lwu t0, 0(t0)
    li t1, 5
    bltu t0, t1, Lrs_top_sl2
    li t0, TS_LOGIN_PTR
    add t0, s1, t0
    ld t0, 0(t0)
    beqz t0, Lrs_input
    addi a4, t0, TL_PROMPT
    li a5, PAL_ACCENT
    li a7, PM_ATTR_BOLD
    j Lrs_top_draw
Lrs_top_sl2:
    ld t0, TS_INLEN(s1)
    beqz t0, Lrs_input
    lbu t0, TS_INBUF(s1)
    li t1, 0x2f
    bne t0, t1, Lrs_input
    li a0, TA_SLHINT
    li s7, PAL_DIM
Lrs_top_id:
    call pm_sp
    mv a4, a0
    mv a5, s7
    li a7, 0
Lrs_top_draw:
    mv a0, s2
    li a1, 2
    mv a2, s8
    addi a3, s3, -4
    li a6, PAL_DEF
    call l_draw_cstr
Lrs_input:
    addi s8, s4, -4
    ld s9, TS_INLEN(s1)
    ld s10, TS_CURPOS(s1)
    addi t0, s3, -3
    li t1, 4
    bge t0, t1, Lrs_inw_ok
    li t0, 4
Lrs_inw_ok:
    li t1, 0
    bltu s10, t0, Lrs_in_draw
    sub t1, s10, t0
    addi t1, t1, 1
Lrs_in_draw:
    sd t1, 16(sp)
    li s7, 0
    li t0, TS_PICK_ON
    add t0, s1, t0
    lwu t0, 0(t0)
    li t2, 5
    bltu t0, t2, Lrs_in_plain
    li t0, TS_LOGIN_PTR
    add t0, s1, t0
    ld t0, 0(t0)
    beqz t0, Lrs_in_plain
    lwu s7, TL_MASK(t0)
    beqz s7, Lrs_in_plain
    bleu s9, t1, Lrs_cur
    sub t2, s9, t1
    addi t3, s3, -2
    bleu t2, t3, Lrs_ml_ok
    mv t2, t3
Lrs_ml_ok:
    sd t2, 24(sp)
    li t4, 0
Lrs_mask_l:
    ld t2, 24(sp)
    bgeu t4, t2, Lrs_cur
    sw t4, 40(sp)
    mv a0, s2
    addi a1, t4, 1
    mv a2, s8
    li a3, 0x2a
    li a4, 0
    call l_put_pal_cell
    lwu t4, 40(sp)
    addi t4, t4, 1
    j Lrs_mask_l
Lrs_in_plain:
    bleu s9, t1, Lrs_cur
    sub a5, s9, t1
    sd zero, 0(sp)
    mv a0, s2
    li a1, 1
    mv a2, s8
    addi a3, s3, -2
    addi a4, s1, TS_INBUF
    add a4, a4, t1
    li a6, PAL_TEXT
    li a7, PAL_DEF
    call l_draw_t
Lrs_cur:
    ld t1, 16(sp)
    sub t2, s10, t1
    addi a1, t2, 1
    bgeu a1, s3, Lrs_botrule
    li a3, 0x20
    bgeu s10, s9, Lrs_cur_put
    li a3, 0x2a
    bnez s7, Lrs_cur_put
    addi t0, s1, TS_INBUF
    add t0, t0, s10
    lbu a3, 0(t0)
Lrs_cur_put:
    mv a0, s2
    mv a2, s8
    li a4, PM_ATTR_REVERSE
    call l_put_pal_cell
Lrs_botrule:
    addi s8, s4, -3
    mv a0, s2
    mv a1, s8
    mv a2, s6
    call l_hline_pal
    addi s8, s4, -2
    mv a0, s2
    li a1, 0
    mv a2, s8
    mv a3, s3
    addi a4, s1, TS_CWD_DISP
    li a5, PAL_DIM
    call l_draw_cstr_def
    addi s8, s4, -1
    ld t0, TS_CTRLC_MS(s1)
    beqz t0, Lrs_stats
    call pm_now_ms
    ld t0, TS_CTRLC_MS(s1)
    sub t1, a0, t0
    li t2, 1500
    bgeu t1, t2, Lrs_clr_cc
    li a0, TA_CC2
    call pm_sp
    mv a4, a0
    mv a0, s2
    li a1, 0
    mv a2, s8
    mv a3, s3
    li a5, PAL_WARN
    call l_draw_cstr_def
    li s9, 27
    j Lrs_right_foot
Lrs_clr_cc:
    sd zero, TS_CTRLC_MS(s1)
Lrs_stats:
    ld t0, TS_AGENT(s1)
    li a0, 0
    beqz t0, Lrs_pct
    li t1, OFF_AG_MSGS
    add t1, t0, t1
    ld a0, 0(t1)
    ld a1, 8(t1)
    call pm_estimate_context_tokens
Lrs_pct:
    lwu t0, (TS_PCFG + OFF_PCFG_CTXW)(s1)
    bnez t0, Lrs_pct_go
    li t0, 200000
Lrs_pct_go:
    sw t0, 392(sp)
    li t1, 1000
    mul a0, a0, t1
    divu a0, a0, t0
    bleu a0, t1, Lrs_pct_cap
    mv a0, t1
Lrs_pct_cap:
    li t1, 10
    divu t2, a0, t1
    remu t3, a0, t1
    sd t2, 352(sp)
    sd t3, 360(sp)
    addi a0, sp, 368
    lwu a1, 392(sp)
    call l_fmt_ctxw
    ld t2, 352(sp)
    ld t3, 360(sp)
    addi t4, sp, 368
    ld t5, TS_INTOK(s1)
    ld t6, TS_OUTTOK(s1)
    or t0, t5, t6
    beqz t0, Lrs_st_noio
    mv a3, t5
    mv a4, t6
    mv a5, t2
    mv a6, t3
    mv a7, t4
    li a2, TA_ST_IO
    j Lrs_st_sn
Lrs_st_noio:
    mv a3, t2
    mv a4, t3
    mv a5, t4
    li a2, TA_ST_0
Lrs_st_sn:
    addi a0, sp, 48
    li a1, 128
    call pm_snpr_id
    mv s9, a0
    mv a0, s2
    li a1, 0
    mv a2, s8
    mv a3, s3
    addi a4, sp, 48
    li a5, PAL_DIM
    call l_draw_cstr_def
Lrs_right_foot:
    mv a0, s1
    addi a1, sp, 176
    addi a2, sp, 184
    call l_resolve_pm
    addi a0, sp, 192
    li a1, 160
    li a2, TA_PMFMT
    ld a3, 176(sp)
    ld a4, 184(sp)
    call pm_snpr_id
    mv s10, a0
    slli s9, s9, 32
    srli s9, s9, 32
    slli s10, s10, 32
    srli s10, s10, 32
    add t0, s9, s10
    addi t0, t0, 2
    bltu s3, t0, Lrs_emit
    sub a1, s3, s10
    mv a0, s2
    mv a2, s8
    mv a3, s10
    addi a4, sp, 192
    li a5, PAL_DIM
    call l_draw_cstr_def
Lrs_emit:
    mv a0, s2
    call pm_tui_diff_and_emit
    beqz a0, Lrs_ret
    mv a2, a0
    li a0, 1
    ld a1, (OFF_SCR_OUTBUF + OFF_BUF_DATA)(s2)
    call pm_write_all
Lrs_ret:
    tail pm_ep_28

.p2align 2
l_tui_on_agent_ev:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -32
    mv s2, s3
    lwu s3, OFF_EV_TYPE(s1)
    li t0, 4
    beq s3, t0, Ltae_mstart
    li t0, 5
    beq s3, t0, Ltae_mupd
    li t0, 6
    beq s3, t0, Ltae_mend
    li t0, 7
    beq s3, t0, Ltae_tstart
    li t0, 9
    beq s3, t0, Ltae_tend
    j Ltae_poll
Ltae_mstart:
    addi a0, s2, TS_SBUF
    call pm_buf_clear
    j Ltae_draw
Ltae_mupd:
    ld s4, OFF_EV_MSG(s1)
    beqz s4, Ltae_draw
    addi a0, s2, TS_SBUF
    call pm_buf_clear
    ld a1, OFF_MSG_TEXT(s4)
    ld a2, OFF_MSG_TEXT_LEN(s4)
    beqz a1, Ltae_draw
    beqz a2, Ltae_draw
    addi a0, s2, TS_SBUF
    call pm_buf_append
    j Ltae_draw
Ltae_mend:
    addi a0, s2, TS_SBUF
    call pm_buf_clear
    ld t0, OFF_EV_MSG(s1)
    beqz t0, Ltae_draw
    lwu t1, OFF_MSG_ROLE(t0)
    li t2, 2
    bne t1, t2, Ltae_draw
    ld t1, (OFF_MSG_USAGE + OFF_USG_IN)(t0)
    ld t2, (OFF_MSG_USAGE + OFF_USG_OUT)(t0)
    ld t3, TS_INTOK(s2)
    ld t4, TS_OUTTOK(s2)
    add t3, t3, t1
    add t4, t4, t2
    sd t3, TS_INTOK(s2)
    sd t4, TS_OUTTOK(s2)
    j Ltae_draw
Ltae_tstart:
    ld a1, OFF_EV_TNAME(s1)
    beqz a1, Ltae_draw
    addi a0, s2, TS_ACTOOL
    li a2, 63
    call pm_strcpy_n
    j Ltae_draw
Ltae_tend:
    sb zero, TS_ACTOOL(s2)
Ltae_draw:
    lwu t0, TS_SPIN(s2)
    addi t0, t0, 1
    sw t0, TS_SPIN(s2)
    mv a0, s2
    call l_render_state
Ltae_poll:
    li a0, 0
    call l_poll_stdin
    blez a0, Ltae_ret
    li a0, 0
    addi a1, sp, 16
    li a2, 8
    call read
    blez a0, Ltae_ret
    lbu t0, 16(sp)
    li t1, 3
    beq t0, t1, Ltae_abort
    li t1, 27
    bne t0, t1, Ltae_ret
Ltae_abort:
    ld a0, TS_AGENT(s2)
    call pm_agent_abort
Ltae_ret:
    tail pm_ep_22

.p2align 2
l_handle_submit:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -1088
    ld s2, TS_INLEN(s1)
    addi s3, s1, TS_INBUF
    add t0, s3, s2
    sb zero, 0(t0)
    beqz s2, Lhs_done
    addi s4, sp, 48
    mv a0, s4
    mv a1, s3
    addi a2, s2, 1
    call memcpy
    li t0, TS_LASTP
    add a0, s1, t0
    mv a1, s4
    addi a2, s2, 1
    call memcpy
    sd zero, TS_INLEN(s1)
    sd zero, TS_CURPOS(s1)
    sw zero, TS_SCROLL(s1)
    sd zero, TS_CTRLC_MS(s1)
    sw zero, TS_NKIND(s1)
    lbu t0, 0(s4)
    li t1, 0x2f
    beq t0, t1, Lhs_slash
    li t1, 0x21
    beq t0, t1, Lhs_bash
    li t0, 1
    sw t0, TS_STREAMING(s1)
    mv a0, s1
    call l_render_state
    ld a0, TS_AGENT(s1)
    mv a1, s4
    call pm_agent_prompt_text
    sw zero, TS_STREAMING(s1)
    sb zero, TS_ACTOOL(s1)
    addi a0, s1, TS_SBUF
    call pm_buf_clear
    j Lhs_done
Lhs_bash:
    addi s5, s4, 1
    lbu t0, 0(s5)
    beqz t0, Lhs_done
    addi sp, sp, -144
    mv a0, sp
    addi a1, s1, TS_RAW_CWD
    mv a2, s5
    li t0, 15
    fcvt.d.w fa0, t0
    li a3, 0
    li a4, 0
    call pm_exec_bash
    lbu s6, OFF_TRES_IS_ERR(sp)
    li s7, 2
    beqz s6, Lhs_b_ok
    li s7, 3
Lhs_b_ok:
    li a0, TA_OK
    call pm_sp
    ld s8, OFF_TRES_TEXT(sp)
    mv a2, a0
    beqz s8, Lhs_b_sn
    mv a2, s8
Lhs_b_sn:
    mv a0, s1
    mv a1, s7
    call l_set_notice
    mv a0, sp
    call pm_tool_result_free
    addi sp, sp, 144
    j Lhs_done
Lhs_slash:
    mv a0, s4
    li a1, TA_CMD_EXACT
    call pm_cstr_table_match
    bltz a0, Lhs_pfx
    li t0, 2
    blt a0, t0, Lhs_quit
    beq a0, t0, Lhs_clear
    li t0, 3
    beq a0, t0, Lhs_help
    li t0, 4
    beq a0, t0, Lhs_settings
    li t0, 5
    beq a0, t0, Lhs_compact
    li t0, 6
    beq a0, t0, Lhs_mod_pick
    li t0, 7
    beq a0, t0, Lhs_login_pick
    mv a0, s1
    call l_logout_open
    j Lhs_done
Lhs_pfx:
    mv a0, s4
    li a1, TA_CMD_PFX
    call pm_cstr_pfx_match
    bltz a0, Lhs_native
    mv s5, a1
    beqz a0, Lhs_model
    li t0, 1
    beq a0, t0, Lhs_prov
    li t0, 2
    beq a0, t0, Lhs_sub
    li t0, 3
    beq a0, t0, Lhs_login_arg
    mv a0, s5
    call pm_extension_load
    li a2, TA_LOADED
    beqz a0, Lhs_ext_n
    li a2, TA_LOAD_FAILED
Lhs_ext_n:
    mv a0, s1
    li a1, 1
    call l_notice_id
    j Lhs_done
Lhs_native:
    mv a0, s4
    call pm_extension_dispatch
    beqz a0, Lhs_unknown
    mv a2, a0
    mv a0, s1
    li a1, 1
    call l_set_notice
    j Lhs_done
Lhs_unknown:
    li a2, TA_UNKCMD
    j Lhs_n1_id
Lhs_login_pick:
    mv a0, s1
    li a1, 0
    call l_login_open
    j Lhs_done
Lhs_login_arg:
    mv a0, s5
    call l_skip_sp
    mv s5, a0
    lbu t0, 0(s5)
    beqz t0, Lhs_login_pick
    li a1, 0
    call pm_auth_provider_find
    bltz a0, Lhs_lga_filt
    mv a1, a0
    mv a0, s1
    call l_login_start_prov
    j Lhs_done
Lhs_lga_filt:
    mv a0, s1
    mv a1, s5
    call l_login_open
    j Lhs_done
Lhs_quit:
    li t0, 1
    sw t0, TS_QUIT(s1)
    j Lhs_done
Lhs_clear:
    ld a0, TS_AGENT(s1)
    call pm_agent_reset
    sd zero, TS_INTOK(s1)
    sd zero, TS_OUTTOK(s1)
    sw zero, TS_NKIND(s1)
    j Lhs_done
Lhs_help:
    li a2, TA_HELPTXT
Lhs_n1_id:
    mv a0, s1
    li a1, 1
    call l_notice_id
    j Lhs_done
Lhs_settings:
    mv a0, s1
    addi a1, sp, 16
    addi a2, sp, 24
    call l_resolve_pm
    li a0, TA_DEF
    call pm_sp
    ld a5, (TS_PCFG + OFF_PCFG_URL)(s1)
    bnez a5, Lhs_set_go
    mv a5, a0
Lhs_set_go:
    ld a3, 16(sp)
    ld a4, 24(sp)
    mv a0, s1
    li a1, 1
    li a2, TA_SETFMT
    call l_notice_fmt
    j Lhs_done
Lhs_compact:
    ld t0, TS_AGENT(s1)
    li t1, OFF_AG_MSGS
    add t1, t0, t1
    ld a0, 0(t1)
    ld a1, 8(t1)
    sd a1, 16(sp)
    call pm_estimate_context_tokens
    mv a4, a0
    ld a3, 16(sp)
    mv a0, s1
    li a1, 1
    li a2, TA_COMPFMT
    call l_notice_fmt
    j Lhs_done
Lhs_mod_pick:
    mv a0, s1
    li a1, 0
    call l_picker_open
    j Lhs_done
Lhs_model:
    mv a0, s5
    call l_skip_sp
    mv s5, a0
    lbu t0, 0(s5)
    beqz t0, Lhs_mod_pick
    mv a0, s1
    call l_cat_ensure
    mv s6, a0
    li a1, 0
    mv a2, s5
    call pm_catalog_find
    bnez a0, Lhs_mod_apply
    mv a0, s6
    ld a1, (TS_PCFG + OFF_PCFG_PNAME)(s1)
    mv a2, s5
    call pm_catalog_find
    bnez a0, Lhs_mod_apply
    mv a0, s1
    mv a1, s5
    call l_picker_open
    li t0, TS_PICK_CNT
    add t0, s1, t0
    lwu t0, 0(t0)
    beqz t0, Lhs_mod_manual
    li t1, 1
    bne t0, t1, Lhs_done
    li t0, TS_PICK_ON
    add t0, s1, t0
    sw zero, 0(t0)
    li t0, TS_PICK_IDX
    add t0, s1, t0
    lhu t1, 0(t0)
    ld t2, OFF_CAT_ENT(s6)
    li t3, SZ_PM_ME
    mul t1, t1, t3
    add a0, t2, t1
Lhs_mod_apply:
    mv a1, a0
    mv a0, s1
    call l_apply_entry
    j Lhs_done
Lhs_mod_manual:
    li t0, TS_PICK_ON
    add t0, s1, t0
    sw zero, 0(t0)
    addi a0, s1, TS_MODBUF
    mv a1, s5
    li a2, 127
    call pm_strcpy_n
    addi a3, s1, TS_MODBUF
    sd a3, (TS_PCFG + OFF_PCFG_MODEL)(s1)
    mv a0, s1
    li a1, 2
    li a2, TA_MODSET
    call l_notice_fmt
    j Lhs_done
Lhs_prov:
    mv a0, s5
    call l_skip_sp
    mv s5, a0
    lbu t0, 0(s5)
    beqz t0, Lhs_settings
    mv a0, s1
    call l_cat_ensure
    mv a1, s5
    li a2, 0
    call pm_catalog_find
    bnez a0, Lhs_mod_apply
    mv a0, s5
    li a1, TA_ANTH
    call pm_scmp
    li t0, 2
    bnez a0, Lhs_prov_st
    li t0, 1
Lhs_prov_st:
    sw t0, (TS_PCFG + OFF_PCFG_KIND)(s1)
    mv a0, s1
    li a1, 2
    li a2, TA_PROVSET
    mv a3, s5
    call l_notice_fmt
    j Lhs_done
Lhs_sub:
    li s6, 16
    lbu t0, 0(s5)
    li t1, 0x20
    bne t0, t1, Lhs_sub_run
    addi a0, s5, 1
    call atol
    li t0, 1
    bge a0, t0, Lhs_sub_minok
    li a0, 1
Lhs_sub_minok:
    li t0, 2048
    mv s6, a0
    ble a0, t0, Lhs_sub_run
    li s6, 2048
Lhs_sub_run:
    sd zero, 32(sp)
    li a0, TA_SUBW
    call pm_sp
    mv a2, a0
    ld a0, TS_POOL(s1)
    addi a1, s1, TS_RAW_CWD
    mv a3, s6
    la a4, pm_default_mock_stream
    addi a5, sp, 32
    call pm_subagent_run_demo
    sw a0, TS_SUBDONE(s1)
    ld a5, 32(sp)
    sd a5, TS_SUBMS(s1)
    mv a3, a0
    mv a4, s6
    mv a0, s1
    li a1, 2
    li a2, TA_SUBFMT
    call l_notice_fmt
Lhs_done:
    tail pm_ep_26

.p2align 2
l_inbuf_del_at:
    ld t0, TS_INLEN(a0)
    bgeu a1, t0, Libda_d
    addi t1, a0, TS_INBUF
    mv t2, a1
Libda_mv:
    addi t3, t2, 1
    bgeu t3, t0, Libda_end
    add t4, t1, t3
    lbu t4, 0(t4)
    add t5, t1, t2
    sb t4, 0(t5)
    addi t2, t2, 1
    j Libda_mv
Libda_end:
    addi t0, t0, -1
    sd t0, TS_INLEN(a0)
Libda_d:
    ret

.p2align 2
l_hb_disp:
    mv t0, a1
Lhbd_l:
    lbu t1, 0(t0)
    beqz t1, Lhbd_no
    beq t1, a0, Lhbd_hit
    addi t0, t0, 2
    j Lhbd_l
Lhbd_hit:
    lbu t1, 1(t0)
    lla t2, Lhb_jtbl
    slli t1, t1, 2
    add t2, t2, t1
    jr t2
Lhbd_no:
    ret

.p2align 2
l_handle_byte:
    mv t0, ra
    call pm_pro_22m
    andi s2, s2, 0xff
    lwu s3, TS_ESCST(s1)
    bnez s3, Lhb_esc
    lwu t0, TS_LASTCR(s1)
    sw zero, TS_LASTCR(s1)
    beqz t0, Lhb_norm
    li t0, 0x0a
    beq s2, t0, Lhb_ret
Lhb_norm:
    li t0, TS_PICK_ON
    add t0, s1, t0
    lwu t0, 0(t0)
    beqz t0, Lhb_norm_ed
    li t1, 5
    bltu t0, t1, Lhb_pick_key
Lhb_norm_ed:
    mv a0, s2
    lla a1, Lhb_tbl_ed
    call l_hb_disp
    li t0, 0x20
    bltu s2, t0, Lhb_ret
    sd zero, TS_CTRLC_MS(s1)
    ld t0, TS_INLEN(s1)
    ld t1, TS_CURPOS(s1)
    li t2, 1020
    bgeu t0, t2, Lhb_ret
    addi t2, s1, TS_INBUF
    bgeu t1, t0, Lhb_ins_put
    mv t3, t0
Lhb_sh_r:
    addi t4, t3, -1
    add t5, t2, t4
    lbu t5, 0(t5)
    add t6, t2, t3
    sb t5, 0(t6)
    mv t3, t4
    bltu t1, t3, Lhb_sh_r
Lhb_ins_put:
    add t5, t2, t1
    sb s2, 0(t5)
    addi t0, t0, 1
    addi t1, t1, 1
    sd t0, TS_INLEN(s1)
    sd t1, TS_CURPOS(s1)
    j Lhb_ret
Lhb_pick_key:
    mv a0, s2
    lla a1, Lhb_tbl_pk
    call l_hb_disp
    li t0, 0x20
    bltu s2, t0, Lhb_ret
    li t0, TS_PICK_QLEN
    add t0, s1, t0
    lwu t1, 0(t0)
    li t2, 62
    bgeu t1, t2, Lhb_ret
    addi t2, t0, (TS_PICK_Q - TS_PICK_QLEN)
    add t3, t2, t1
    sb s2, 0(t3)
    addi t1, t1, 1
    sb zero, 1(t3)
    sw t1, 0(t0)
Lhb_pk_rf:
    mv a0, s1
    li t0, TS_PICK_ON
    add t0, s1, t0
    lwu t0, 0(t0)
    li t1, 1
    beq t0, t1, Lhb_pk_rm
    call l_login_refilter
    j Lhb_ret
Lhb_pk_rm:
    call l_picker_refilter
    j Lhb_ret
Lhb_esc:
    li t0, 1
    beq s3, t0, Lhb_e1
    li t0, 2
    beq s3, t0, Lhb_e2
    sw zero, TS_ESCST(s1)
    mv a0, s2
    lla a1, Lhb_tbl_ss3
    call l_hb_disp
    j Lhb_ret
Lhb_e1:
    li t0, 0x5b
    beq s2, t0, Lhb_e1_csi
    li t0, 0x4f
    beq s2, t0, Lhb_e1_ss3
    sw zero, TS_ESCST(s1)
    j Lhb_ret
Lhb_e1_csi:
    li t0, 2
    sw t0, TS_ESCST(s1)
    sw zero, TS_CSIP(s1)
    j Lhb_ret
Lhb_e1_ss3:
    li t0, 3
    sw t0, TS_ESCST(s1)
    j Lhb_ret
Lhb_e2:
    li t0, 0x40
    bltu s2, t0, Lhb_e2_par
    li t0, 0x7e
    bltu t0, s2, Lhb_e2_end
    sw zero, TS_ESCST(s1)
    lwu s4, TS_CSIP(s1)
    mv a0, s2
    lla a1, Lhb_tbl_csi
    call l_hb_disp
    j Lhb_ret
Lhb_e2_par:
    addi t0, s2, -0x30
    li t1, 10
    bgeu t0, t1, Lhb_ret
    lwu t1, TS_CSIP(s1)
    li t2, 10
    mulw t1, t1, t2
    addw t1, t1, t0
    sw t1, TS_CSIP(s1)
    j Lhb_ret
Lhb_e2_end:
    sw zero, TS_ESCST(s1)
    j Lhb_ret

.option push
.option norvc
.option norelax
.p2align 2
Lhb_jtbl:
    j Lhb_got_esc
    j Lhb_ctrlc
    j Lhb_ctrld
    j Lhb_ctrlo
    j Lhb_home
    j Lhb_end
    j Lhb_ctrlk
    j Lhb_ctrlu
    j Lhb_ctrlw
    j Lhb_ctrll
    j Lhb_bs
    j Lhb_cr
    j Lhb_enter
    j Lhb_pk_close
    j Lhb_pk_up
    j Lhb_pk_dn
    j Lhb_pk_cr
    j Lhb_pk_ent
    j Lhb_pk_bs
    j Lhb_up
    j Lhb_down
    j Lhb_tilde
    j Lhb_e2_u
    j Lhb_left
    j Lhb_right
    j Lhb_pgup
    j Lhb_pgdn
    j Lhb_del
.option pop

Lhb_e2_u:
    li t0, 13
    beq s4, t0, Lhb_enter
    j Lhb_ret
Lhb_tilde:
    mv a0, s4
    lla a1, Lhb_tbl_tilde
    call l_hb_disp
    j Lhb_ret
Lhb_pk_bs:
    li t0, TS_PICK_QLEN
    add t0, s1, t0
    lwu t1, 0(t0)
    beqz t1, Lhb_ret
    addi t1, t1, -1
    addi t2, t0, (TS_PICK_Q - TS_PICK_QLEN)
    add t2, t2, t1
    sb zero, 0(t2)
    sw t1, 0(t0)
    j Lhb_pk_rf
Lhb_pk_up:
    li t0, TS_PICK_SEL
    add t0, s1, t0
    lwu t1, 0(t0)
    beqz t1, Lhb_ret
    addi t1, t1, -1
    sw t1, 0(t0)
    j Lhb_ret
Lhb_pk_dn:
    li t0, TS_PICK_SEL
    add t0, s1, t0
    lwu t1, 0(t0)
    lwu t2, (TS_PICK_CNT - TS_PICK_SEL)(t0)
    addi t1, t1, 1
    bgeu t1, t2, Lhb_ret
    sw t1, 0(t0)
    j Lhb_ret
Lhb_pk_cr:
    li t0, 1
    sw t0, TS_LASTCR(s1)
Lhb_pk_ent:
    li t0, TS_PICK_ON
    add t0, s1, t0
    lwu s3, 0(t0)
    sw zero, 0(t0)
    lwu t1, (TS_PICK_CNT - TS_PICK_ON)(t0)
    beqz t1, Lhb_ret
    lwu t2, (TS_PICK_SEL - TS_PICK_ON)(t0)
    bgeu t2, t1, Lhb_ret
    addi t3, t0, (TS_PICK_IDX - TS_PICK_ON)
    slli t4, t2, 1
    add t3, t3, t4
    lhu t4, 0(t3)
    li t5, 2
    beq s3, t5, Lhb_pk_ent_lg
    li t5, 3
    beq s3, t5, Lhb_pk_ent_lo
    li t5, 4
    beq s3, t5, Lhb_pk_ent_mt
    ld t5, (TS_CAT - TS_PICK_ON)(t0)
    ld t5, OFF_CAT_ENT(t5)
    li t6, SZ_PM_ME
    mul t4, t4, t6
    add a1, t5, t4
    mv a0, s1
    call l_apply_entry
    j Lhb_ret
Lhb_pk_ent_lg:
    mv a0, s1
    mv a1, t4
    call l_login_start_prov
    j Lhb_ret
Lhb_pk_ent_mt:
    mv a0, s1
    mv a1, t2
    call l_login_pick_method
    j Lhb_ret
Lhb_pk_ent_lo:
    ld t5, (TS_LOGIN_PTR - TS_PICK_ON)(t0)
    li t6, 48
    mul t4, t4, t6
    addi t5, t5, TL_LO_IDS
    add s4, t5, t4
    mv a0, s4
    call pm_auth_delete
    call pm_catalog_reset_global
    call pm_catalog_global
    li t0, TS_CAT
    add t0, s1, t0
    sd a0, 0(t0)
    mv a0, s1
    li a1, 2
    li a2, TA_LO_DONE
    mv a3, s4
    call l_notice_fmt
    j Lhb_ret
Lhb_pk_close:
    li t0, TS_PICK_ON
    add t0, s1, t0
    sw zero, 0(t0)
    j Lhb_ret
Lhb_got_esc:
    li t0, 1
    sw t0, TS_ESCST(s1)
    sw zero, TS_CSIP(s1)
    j Lhb_ret
Lhb_ctrlc:
    li t0, TS_PICK_ON
    add t0, s1, t0
    lwu t0, 0(t0)
    li t1, 5
    bltu t0, t1, Lhb_cc_norm
    mv a0, s1
    call l_cancel_login_notice
    j Lhb_ret
Lhb_cc_norm:
    ld t0, TS_INLEN(s1)
    beqz t0, Lhb_cc_empty
    sd zero, TS_INLEN(s1)
    sd zero, TS_CURPOS(s1)
    sd zero, TS_CTRLC_MS(s1)
    j Lhb_ret
Lhb_cc_empty:
    call pm_now_ms
    ld t0, TS_CTRLC_MS(s1)
    beqz t0, Lhb_cc_arm
    sub t1, a0, t0
    li t2, 1500
    bgeu t1, t2, Lhb_cc_arm
    li t0, 1
    sw t0, TS_QUIT(s1)
    j Lhb_ret
Lhb_cc_arm:
    sd a0, TS_CTRLC_MS(s1)
    j Lhb_ret
Lhb_ctrld:
    ld t0, TS_INLEN(s1)
    bnez t0, Lhb_ret
    li t0, 1
    sw t0, TS_QUIT(s1)
    j Lhb_ret
Lhb_ctrlo:
    lwu t0, TS_EXPAND(s1)
    xori t0, t0, 1
    sw t0, TS_EXPAND(s1)
    j Lhb_ret
Lhb_home:
    sd zero, TS_CURPOS(s1)
    j Lhb_ret
Lhb_end:
    ld t0, TS_INLEN(s1)
    sd t0, TS_CURPOS(s1)
    j Lhb_ret
Lhb_ctrlk:
    ld t0, TS_CURPOS(s1)
    sd t0, TS_INLEN(s1)
    j Lhb_ret
Lhb_ctrlu:
    sd zero, TS_INLEN(s1)
    sd zero, TS_CURPOS(s1)
    j Lhb_ret
Lhb_ctrll:
    ld t0, TS_SCR(s1)
    li t1, 1
    sb t1, OFF_SCR_FIRST(t0)
    ld a0, OFF_SCR_FRONT(t0)
    li a1, 0xff
    lwu t1, OFF_SCR_COLS(t0)
    lwu t2, OFF_SCR_ROWS(t0)
    mul a2, t1, t2
    slli a2, a2, 4
    call memset
    j Lhb_ret
Lhb_bs:
    ld a1, TS_CURPOS(s1)
    beqz a1, Lhb_ret
    addi a1, a1, -1
    sd a1, TS_CURPOS(s1)
    mv a0, s1
    call l_inbuf_del_at
    j Lhb_ret
Lhb_cr:
    li t0, 1
    sw t0, TS_LASTCR(s1)
Lhb_enter:
    li t0, TS_PICK_ON
    add t0, s1, t0
    lwu t0, 0(t0)
    li t1, 5
    beq t0, t1, Lhb_ent_lg
    li t1, 6
    beq t0, t1, Lhb_ent_oa
    bnez t0, Lhb_pk_ent
    mv a0, s1
    call l_handle_submit
    j Lhb_ret
Lhb_ent_lg:
    mv a0, s1
    call l_login_on_input
    j Lhb_ret
Lhb_ent_oa:
    mv a0, s1
    call l_login_oauth_paste
    j Lhb_ret
Lhb_left:
    ld t0, TS_CURPOS(s1)
    beqz t0, Lhb_ret
    addi t0, t0, -1
    sd t0, TS_CURPOS(s1)
    j Lhb_ret
Lhb_right:
    ld t0, TS_INLEN(s1)
    ld t1, TS_CURPOS(s1)
    bgeu t1, t0, Lhb_ret
    addi t1, t1, 1
    sd t1, TS_CURPOS(s1)
    j Lhb_ret
Lhb_up:
    li t0, TS_PICK_ON
    add t0, s1, t0
    lwu t0, 0(t0)
    beqz t0, Lhb_up_ed
    li t1, 5
    bltu t0, t1, Lhb_pk_up
    j Lhb_ret
Lhb_up_ed:
    ld t0, TS_INLEN(s1)
    bnez t0, Lhb_sc_up
    li t0, TS_LASTP
    add a0, s1, t0
    lbu t1, 0(a0)
    beqz t1, Lhb_sc_up
    call strlen
    mv s3, a0
    addi a0, s1, TS_INBUF
    li t0, TS_LASTP
    add a1, s1, t0
    addi a2, s3, 1
    call memcpy
    sd s3, TS_INLEN(s1)
    sd s3, TS_CURPOS(s1)
    j Lhb_ret
Lhb_sc_up:
    lwu t0, TS_SCROLL(s1)
    addi t0, t0, 1
    sw t0, TS_SCROLL(s1)
    j Lhb_ret
Lhb_down:
    li t0, TS_PICK_ON
    add t0, s1, t0
    lwu t0, 0(t0)
    beqz t0, Lhb_dn_ed
    li t1, 5
    bltu t0, t1, Lhb_pk_dn
    j Lhb_ret
Lhb_dn_ed:
    lwu t0, TS_SCROLL(s1)
    beqz t0, Lhb_ret
    addi t0, t0, -1
    sw t0, TS_SCROLL(s1)
    j Lhb_ret
Lhb_pgup:
    lwu t0, TS_SCROLL(s1)
    addi t0, t0, 8
    sw t0, TS_SCROLL(s1)
    j Lhb_ret
Lhb_pgdn:
    lwu t0, TS_SCROLL(s1)
    addi t0, t0, -8
    bgez t0, Lhb_pgdn_st
    li t0, 0
Lhb_pgdn_st:
    sw t0, TS_SCROLL(s1)
    j Lhb_ret
Lhb_del:
    mv a0, s1
    ld a1, TS_CURPOS(s1)
    call l_inbuf_del_at
    j Lhb_ret
Lhb_ctrlw:
    ld t0, TS_INLEN(s1)
    ld t1, TS_CURPOS(s1)
    beqz t1, Lhb_ret
    addi t2, s1, TS_INBUF
    mv t3, t1
Lhb_cw_sp:
    beqz t3, Lhb_cw_sh
    addi t4, t3, -1
    add t5, t2, t4
    lbu t5, 0(t5)
    li t6, 0x20
    bne t5, t6, Lhb_cw_wd
    mv t3, t4
    j Lhb_cw_sp
Lhb_cw_wd:
    beqz t3, Lhb_cw_sh
    addi t4, t3, -1
    add t5, t2, t4
    lbu t5, 0(t5)
    li t6, 0x20
    beq t5, t6, Lhb_cw_sh
    mv t3, t4
    j Lhb_cw_wd
Lhb_cw_sh:
    sub t4, t1, t3
    mv t5, t3
Lhb_cw_mv:
    add t6, t5, t4
    bgeu t6, t0, Lhb_cw_done
    add a0, t2, t6
    lbu a0, 0(a0)
    add a1, t2, t5
    sb a0, 0(a1)
    addi t5, t5, 1
    j Lhb_cw_mv
Lhb_cw_done:
    sub t0, t0, t4
    sd t0, TS_INLEN(s1)
    sd t3, TS_CURPOS(s1)
Lhb_ret:
    tail pm_ep_22

.globl pm_tui_run_interactive
.p2align 2
pm_tui_run_interactive:
    la a2, pm_default_mock_stream
    li a3, 0
    li a4, 0
    tail pm_tui_run_interactive_cfg

.globl pm_tui_run_interactive_cfg
.p2align 2
pm_tui_run_interactive_cfg:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -624
    mv s5, a4
    call pm_str_ensure
    li a0, 1
    call isatty
    beqz a0, Lta_notty
    li a0, 0
    addi a1, sp, 32
    call tcgetattr
    bnez a0, Lta_notty
    addi a0, sp, 112
    addi a1, sp, 32
    li a2, SIZEOF_TERMIOS
    call memcpy
    lwu t0, (112 + OFF_TERMIOS_LFLAG)(sp)
    li t1, ~(SYS_TERMIOS_ECHO | SYS_TERMIOS_ICANON | SYS_TERMIOS_ISIG | SYS_TERMIOS_IEXTEN)
    and t0, t0, t1
    sw t0, (112 + OFF_TERMIOS_LFLAG)(sp)
    lwu t0, (112 + OFF_TERMIOS_IFLAG)(sp)
    li t1, ~(SYS_TERMIOS_IXON | SYS_TERMIOS_ICRNL)
    and t0, t0, t1
    sw t0, (112 + OFF_TERMIOS_IFLAG)(sp)
    sb zero, (112 + OFF_TERMIOS_CC + SYS_VMIN)(sp)
    sb zero, (112 + OFF_TERMIOS_CC + SYS_VTIME)(sp)
    li a0, 0
    li a1, SYS_TCSAFLUSH
    addi a2, sp, 112
    call tcsetattr
    li a0, SYS_SIGWINCH
    lla a1, l_ta_sigwinch
    call signal
    li a0, 1
    li a1, SZ_TUI_ST
    call calloc
    mv s6, a0
    addi s7, sp, 192
    sd s7, TS_SCR(s6)
    mv a0, s7
    li a1, 120
    li a2, 36
    call pm_tui_screen_init
    call l_ta_sigwinch
    li t0, TS_FARENA
    add a0, s6, t0
    li a1, 65536
    call pm_arena_init
    addi a0, s6, TS_SBUF
    li a1, 512
    call pm_buf_init
    bnez s1, Lta_hcwd
    li a0, TA_DOT
    call pm_sp
    mv s1, a0
Lta_hcwd:
    addi a0, s6, TS_RAW_CWD
    mv a1, s1
    li a2, 255
    call pm_strcpy_n
    addi a0, s6, TS_CWD_DISP
    addi a1, s6, TS_RAW_CWD
    call l_fmt_cwd_branch
    la s8, pm_default_mock_stream
    bnez s3, Lta_chk_mock
    mv s3, s8
Lta_chk_mock:
    xor t0, s3, s8
    seqz t0, t0
    sw t0, TS_ISMOCK(s6)
    li a0, 1
    li a1, SZ_PM_AGENT
    call calloc
    mv s9, a0
    sd s9, TS_AGENT(s6)
    addi a0, sp, 304
    li a1, 128
    call pm_zero
    addi t0, s6, TS_RAW_CWD
    sd t0, (304 + OFF_ACFG_CWD)(sp)
    sd s3, (304 + OFF_ACFG_STREAM)(sp)
    sd s4, (304 + OFF_ACFG_SCTX)(sp)
    lwu t0, TS_ISMOCK(s6)
    bnez t0, Lta_aginit
    beqz s4, Lta_pdef
    addi a0, s6, TS_PCFG
    mv a1, s4
    li a2, SZ_PM_PROV_CFG
    call memcpy
Lta_pdef:
    call pm_catalog_global
    li t0, TS_CAT
    add t0, s6, t0
    sd a0, 0(t0)
    ld t0, (TS_PCFG + OFF_PCFG_URL)(s6)
    ld t1, (TS_PCFG + OFF_PCFG_MODEL)(s6)
    ld t2, (TS_PCFG + OFF_PCFG_PNAME)(s6)
    or t0, t0, t1
    or t0, t0, t2
    bnez t0, Lta_pdef2
    li a0, TA_ENV_PIMOD
    call pm_senv
    beqz a0, Lta_pdef2
    lbu t0, 0(a0)
    beqz t0, Lta_pdef2
    sd a0, (TS_PCFG + OFF_PCFG_MODEL)(s6)
    li t0, TS_CAT
    add t0, s6, t0
    ld a0, 0(t0)
    addi a1, s6, TS_PCFG
    call pm_catalog_apply_cfg
Lta_pdef2:
    addi t0, s9, OFF_AG_TOOLS
    sd t0, (TS_PCFG + OFF_PCFG_TOOLS)(s6)
    addi t0, s6, TS_PCFG
    sd t0, (304 + OFF_ACFG_SCTX)(sp)
    ld t0, (TS_PCFG + OFF_PCFG_SYS)(s6)
    sd t0, (304 + OFF_ACFG_SYS)(sp)
Lta_aginit:
    mv a0, s9
    addi a1, sp, 304
    call pm_agent_init
    addi a0, s9, OFF_AG_TOOLS
    call pm_register_builtin_tools
    mv s10, s3
    beqz s5, Lta_mkpool
    ld t0, OFF_STCTX_POOL(s5)
    bnez t0, Lta_bind
Lta_mkpool:
    li a0, 0
    call pm_subagent_pool_create
    mv t0, a0
    li t1, 1
    sw t1, TS_OWNSPOOL(s6)
    bnez s5, Lta_bind
    addi s5, sp, 448
    sd t0, OFF_STCTX_POOL(s5)
    sd s10, OFF_STCTX_SFN(s5)
    ld t1, (304 + OFF_ACFG_SCTX)(sp)
    sd t1, OFF_STCTX_SCTX(s5)
    lwu t1, TS_ISMOCK(s6)
    li t2, 0
    bnez t1, Lta_mkp_pc
    addi t2, s6, TS_PCFG
Lta_mkp_pc:
    sd t2, OFF_STCTX_PCFG(s5)
Lta_bind:
    sd t0, TS_POOL(s6)
    mv a0, s9
    mv a1, s5
    call pm_agent_bind_subagent_tool
    mv a0, s9
    lla a1, l_tui_on_agent_ev
    mv a2, s6
    call pm_agent_subscribe
    li a1, TA_ALT_ON
    call pm_sp1
    li a0, 1
    li a2, 18
    call pm_write_all
Lta_loop:
    lwu t0, TS_QUIT(s6)
    bnez t0, Lta_cleanup
    lla t0, Lg_ta_winch
    lwu t1, 0(t0)
    beqz t1, Lta_draw
    sw zero, 0(t0)
    li a0, 1
    li a1, SYS_TIOCGWINSZ
    addi a2, sp, 504
    call ioctl
    bnez a0, Lta_draw
    lhu a1, (504 + OFF_WINSIZE_COL)(sp)
    lhu a2, (504 + OFF_WINSIZE_ROW)(sp)
    beqz a1, Lta_draw
    beqz a2, Lta_draw
    mv a0, s7
    call pm_tui_screen_resize
Lta_draw:
    li t0, TS_PICK_ON
    add t0, s6, t0
    lwu t0, 0(t0)
    li t1, 6
    bne t0, t1, Lta_draw_go
    mv a0, s6
    call l_login_oauth_tick
Lta_draw_go:
    mv a0, s6
    call l_render_state
    li a0, 50
    call l_poll_stdin
    bltz a0, Lta_loop
    beqz a0, Lta_idle
    li a0, 0
    addi a1, sp, 528
    li a2, 64
    call read
    blez a0, Lta_cleanup
    mv s8, a0
    li s9, 0
Lta_inloop:
    bge s9, s8, Lta_in_done
    addi t0, sp, 528
    add t0, t0, s9
    lbu a1, 0(t0)
    mv a0, s6
    call l_handle_byte
    lwu t0, TS_QUIT(s6)
    bnez t0, Lta_cleanup
    addi s9, s9, 1
    j Lta_inloop
Lta_in_done:
    lwu t0, TS_ESCST(s6)
    li t1, 1
    bne t0, t1, Lta_loop
    li a0, 15
    call l_poll_stdin
    bgtz a0, Lta_loop
Lta_idle:
    lwu t0, TS_ESCST(s6)
    li t1, 1
    bne t0, t1, Lta_loop
    sw zero, TS_ESCST(s6)
    li t0, TS_PICK_ON
    add t0, s6, t0
    lwu t0, 0(t0)
    li t1, 5
    bltu t0, t1, Lta_esc_clr
    mv a0, s6
    call l_cancel_login_notice
    j Lta_loop
Lta_esc_clr:
    sw zero, TS_NKIND(s6)
    li t0, TS_PICK_ON
    add t0, s6, t0
    sw zero, 0(t0)
    j Lta_loop
Lta_cleanup:
    li a1, TA_ALT_OFF
    call pm_sp1
    li a0, 1
    li a2, 14
    call pm_write_all
    li a0, 0
    li a1, SYS_TCSAFLUSH
    addi a2, sp, 32
    call tcsetattr
    ld a0, TS_AGENT(s6)
    call pm_agent_destroy
    ld a0, TS_AGENT(s6)
    call free
    lwu t0, TS_OWNSPOOL(s6)
    beqz t0, Lta_des_res
    ld a0, TS_POOL(s6)
    call pm_subagent_pool_destroy
Lta_des_res:
    addi a0, s6, TS_SBUF
    call pm_buf_free
    li t0, TS_FARENA
    add a0, s6, t0
    call pm_arena_destroy
    li t0, TS_VLPTR
    add t0, s6, t0
    ld a0, 0(t0)
    call free
    mv a0, s6
    call l_login_oauth_cleanup
    li t0, TS_LOGIN_PTR
    add t0, s6, t0
    ld a0, 0(t0)
    li a1, SZ_TUI_LOGIN
    call pm_zero_free
    addi a0, s6, TS_INBUF
    li a1, 1024
    call pm_zero
    mv a0, s6
    call free
    mv a0, s7
    call pm_tui_screen_destroy
    li a0, 0
    j Lta_ret
Lta_notty:
    li a0, 1
Lta_ret:
    tail pm_ep_28

.section .rodata
.p2align 2
l_pi_pal:
    .word 0xff000000, 0x00dee0e1, 0x009da5a9, 0x007e888e, 0x00ff8a3d, 0x005a616e
    .word 0x005fa8cc, 0x0068b78d, 0x00ea7f81, 0x00cd9a22, 0x00213b49, 0x0034383a
    .word 0x00254131, 0x005b282a, 0x005a616e, 0x00ff8a3d, 0x00f2f3f5, 0x00768186
Lhb_tbl_base:
Lhb_tbl_ed:
    .byte 0x1b, HBI_GOT_ESC
    .byte 0x03, HBI_CTRLC
    .byte 0x04, HBI_CTRLD
    .byte 0x0f, HBI_CTRLO
    .byte 0x01, HBI_HOME
    .byte 0x05, HBI_END
    .byte 0x0b, HBI_CTRLK
    .byte 0x15, HBI_CTRLU
    .byte 0x17, HBI_CTRLW
    .byte 0x0c, HBI_CTRLL
    .byte 0x7f, HBI_BS
    .byte 0x08, HBI_BS
    .byte 0x0d, HBI_CR
    .byte 0x0a, HBI_ENTER
    .byte 0, 0
Lhb_tbl_pk:
    .byte 0x1b, HBI_GOT_ESC
    .byte 0x03, HBI_PK_CLOSE
    .byte 0x10, HBI_PK_UP
    .byte 0x0e, HBI_PK_DN
    .byte 0x0d, HBI_PK_CR
    .byte 0x0a, HBI_PK_ENT
    .byte 0x7f, HBI_PK_BS
    .byte 0x08, HBI_PK_BS
    .byte 0, 0
Lhb_tbl_csi:
    .byte 0x41, HBI_UP
    .byte 0x42, HBI_DOWN
    .byte 0x7e, HBI_TILDE
    .byte 0x75, HBI_E2_U
Lhb_tbl_ss3:
    .byte 0x48, HBI_HOME
    .byte 0x46, HBI_END
    .byte 0x44, HBI_LEFT
    .byte 0x43, HBI_RIGHT
    .byte 0, 0
Lhb_tbl_tilde:
    .byte 5, HBI_PGUP
    .byte 6, HBI_PGDN
    .byte 3, HBI_DEL
    .byte 1, HBI_HOME
    .byte 7, HBI_HOME
    .byte 4, HBI_END
    .byte 8, HBI_END
    .byte 0, 0

.bss
.p2align 2
Lg_ta_winch:
    .zero 4

.section .note.GNU-stack,"",@progbits

.include "pm_asm_abi.inc"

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

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.p2align 2
l_ta_sigwinch:
    adrp x9, Lg_ta_winch@PAGE
    add x9, x9, Lg_ta_winch@PAGEOFF
    mov w10, #1
    str w10, [x9]
    ret

.p2align 2
l_pal:
    adrp x9, l_pi_pal@PAGE
    add x9, x9, l_pi_pal@PAGEOFF
    ldr w0, [x9, w0, uxtw #2]
    ret

.p2align 2
l_draw_t:
    sub sp, sp, #16
    stp x29, x30, [sp, #0]
    mov x9, x6
    mov x10, x7
    adrp x11, l_pi_pal@PAGE
    add x11, x11, l_pi_pal@PAGEOFF
    ldr w6, [x11, w9, uxtw #2]
    ldr w7, [x11, w10, uxtw #2]
    ldr w12, [sp, #16]
    sub sp, sp, #16
    strh w12, [sp]
    bl _pm_tui_draw_text
    add sp, sp, #16
    ldp x29, x30, [sp, #0]
    add sp, sp, #16
    ret

.p2align 2
l_draw_cstr:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #16
    mov x23, x4
    mov w24, w5
    mov w25, w6
    str w7, [sp]
    mov x0, x23
    bl _strlen
    mov x5, x0
    mov x0, x19
    mov w1, w20
    mov w2, w21
    mov w3, w22
    mov x4, x23
    mov w6, w24
    mov w7, w25
    bl l_draw_t
    b _pm_ep_26

.p2align 2
l_fmt_cwd_branch:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #672
    adrp x0, Ls_home@PAGE
    add x0, x0, Ls_home@PAGEOFF
    bl _getenv
    mov x21, x0
    cbz x21, Lfcb_raw
    mov x0, x21
    bl _strlen
    mov x22, x0
    cbz x22, Lfcb_raw
    mov x0, x20
    mov x1, x21
    mov x2, x22
    bl _strncmp
    cbnz w0, Lfcb_raw
    ldrb w9, [x20, x22]
    cbz w9, Lfcb_home_exact
    cmp w9, #0x2f
    b.ne Lfcb_raw
    add x9, x20, x22
    str x9, [sp]
    mov x0, x19
    mov w1, #220
    adrp x2, Ls_tilde_s@PAGE
    add x2, x2, Ls_tilde_s@PAGEOFF
    bl _snprintf
    b Lfcb_git
Lfcb_home_exact:
    mov w9, #0x7e
    strh w9, [x19]
    b Lfcb_git
Lfcb_raw:
    mov x0, x19
    mov x1, x20
    mov w2, #220
    bl _strncpy
    strb wzr, [x19, #220]
Lfcb_git:
    add x21, sp, #32
    mov x0, x21
    mov x1, x20
    mov w2, #255
    bl _strncpy
    strb wzr, [x21, #255]
Lfcb_walk:
    str x21, [sp]
    add x0, sp, #288
    mov w1, #256
    adrp x2, Ls_githead@PAGE
    add x2, x2, Ls_githead@PAGEOFF
    bl _snprintf
    add x0, sp, #288
    mov w1, #SYS_O_RDONLY
    bl _open
    tbnz w0, #31, Lfcb_up
    mov w22, w0
    add x1, sp, #544
    mov w2, #127
    bl _read
    mov x23, x0
    mov w0, w22
    bl _close
    cmp x23, #5
    b.lt Lfcb_done
    add x22, sp, #544
    strb wzr, [x22, x23]
Lfcb_trim:
    cbz x23, Lfcb_done
    sub x9, x23, #1
    ldrb w10, [x22, x9]
    cmp w10, #0x0a
    ccmp w10, #0x0d, #4, ne
    b.ne Lfcb_chkref
    strb wzr, [x22, x9]
    mov x23, x9
    b Lfcb_trim
Lfcb_chkref:
    mov x0, x22
    adrp x1, Ls_refhead@PAGE
    add x1, x1, Ls_refhead@PAGEOFF
    mov w2, #16
    bl _strncmp
    cbnz w0, Lfcb_sha
    add x22, x22, #16
    b Lfcb_app
Lfcb_sha:
    cmp x23, #7
    b.ls Lfcb_app
    strb wzr, [x22, #7]
Lfcb_app:
    mov x0, x19
    bl _strlen
    cmp x0, #230
    b.hs Lfcb_done
    add x9, x19, x0
    mov w10, #255
    sub w1, w10, w0
    str x22, [sp]
    mov x0, x9
    adrp x2, Ls_brfmt@PAGE
    add x2, x2, Ls_brfmt@PAGEOFF
    bl _snprintf
    b Lfcb_done
Lfcb_up:
    mov x0, x21
    mov w1, #0x2f
    bl _strrchr
    cbz x0, Lfcb_done
    cmp x0, x21
    b.eq Lfcb_done
    strb wzr, [x0]
    b Lfcb_walk
Lfcb_done:
    b _pm_ep_24

.p2align 2
l_resolve_pm:
    mov x9, x30
    bl _pm_pro_24m
    ldr w9, [x19, #TS_ISMOCK]
    cbz w9, Lrpm_live
    adrp x0, Ls_mock@PAGE
    add x0, x0, Ls_mock@PAGEOFF
    str x0, [x20]
    str x0, [x21]
    b _pm_ep_24
Lrpm_live:
    add x0, x19, #TS_PCFG
    bl _pm_provider_detect
    mov w22, w0
    ldr x9, [x19, #(TS_PCFG + OFF_PCFG_PNAME)]
    cbz x9, Lrpm_pdef
    ldrb w10, [x9]
    cbnz w10, Lrpm_pset
Lrpm_pdef:
    adrp x9, Ls_anth@PAGE
    add x9, x9, Ls_anth@PAGEOFF
    adrp x10, Ls_oai@PAGE
    add x10, x10, Ls_oai@PAGEOFF
    cmp w22, #1
    csel x9, x9, x10, eq
Lrpm_pset:
    str x9, [x20]
    add x23, x19, #TS_MODBUF
    ldrb w9, [x23]
    cbnz w9, Lrpm_sm
    ldr x23, [x19, #(TS_PCFG + OFF_PCFG_MODEL)]
    cbz x23, Lrpm_env
    ldrb w9, [x23]
    cbnz w9, Lrpm_sm
Lrpm_env:
    adrp x0, Ls_env_pimod@PAGE
    add x0, x0, Ls_env_pimod@PAGEOFF
    bl _getenv
    mov x23, x0
    cbz x23, Lrpm_def
    ldrb w9, [x23]
    cbnz w9, Lrpm_sm
Lrpm_def:
    adrp x9, Ls_def_amod@PAGE
    add x9, x9, Ls_def_amod@PAGEOFF
    adrp x10, Ls_def_omod@PAGE
    add x10, x10, Ls_def_omod@PAGEOFF
    cmp w22, #1
    csel x23, x9, x10, eq
Lrpm_sm:
    str x23, [x21]
    b _pm_ep_24

.p2align 2
l_fmt_ctxw:
    mov x9, x30
    bl _pm_pro_20m
    sub sp, sp, #32
    cbnz w20, Lfcw_chk
    movz w20, #0x0d40
    movk w20, #0x0003, lsl #16
Lfcw_chk:
    movz w9, #0x4240
    movk w9, #0x000f, lsl #16
    cmp w20, w9
    b.hs Lfcw_m
    mov w9, #1000
    udiv w10, w20, w9
    str x10, [sp, #0]
    mov x0, x19
    mov w1, #16
    adrp x2, Ls_ctx_k@PAGE
    add x2, x2, Ls_ctx_k@PAGEOFF
    bl _snprintf
    b _pm_ep_20
Lfcw_m:
    movz w9, #0x86a0
    movk w9, #0x0001, lsl #16
    udiv w10, w20, w9
    mov w9, #10
    udiv w11, w10, w9
    msub w12, w11, w9, w10
    stp x11, x12, [sp, #0]
    mov x0, x19
    mov w1, #16
    adrp x2, Ls_ctx_m@PAGE
    add x2, x2, Ls_ctx_m@PAGEOFF
    bl _snprintf
    b _pm_ep_20

.p2align 2
l_ci_contains:
    cbz x1, Lcic_yes
    ldrb w9, [x1]
    cbz w9, Lcic_yes
    cbz x0, Lcic_no
Lcic_out:
    ldrb w9, [x0]
    cbz w9, Lcic_no
    mov x2, #0
Lcic_in:
    ldrb w10, [x1, x2]
    cbz w10, Lcic_yes
    ldrb w11, [x0, x2]
    cbz w11, Lcic_no
    sub w12, w10, #0x41
    cmp w12, #26
    add w13, w10, #0x20
    csel w10, w13, w10, lo
    sub w12, w11, #0x41
    cmp w12, #26
    add w13, w11, #0x20
    csel w11, w13, w11, lo
    cmp w10, w11
    b.ne Lcic_nx
    add x2, x2, #1
    b Lcic_in
Lcic_nx:
    add x0, x0, #1
    b Lcic_out
Lcic_yes:
    mov w0, #1
    ret
Lcic_no:
    mov w0, #0
    ret

.p2align 2
l_apply_entry:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #32
    cbz x20, Lae_ret
    ldr w9, [x20, #OFF_ME_KIND]
    str w9, [x19, #(TS_PCFG + OFF_PCFG_KIND)]
    add x9, x20, #OFF_ME_URL
    str x9, [x19, #(TS_PCFG + OFF_PCFG_URL)]
    add x9, x20, #OFF_ME_WIRE
    str x9, [x19, #(TS_PCFG + OFF_PCFG_MODEL)]
    add x9, x20, #OFF_ME_PROV
    str x9, [x19, #(TS_PCFG + OFF_PCFG_PNAME)]
    ldrb w10, [x20, #OFF_ME_ENVK]
    add x9, x20, #OFF_ME_ENVK
    cmp w10, #0
    csel x9, x9, xzr, ne
    str x9, [x19, #(TS_PCFG + OFF_PCFG_KEYENV)]
    ldrb w10, [x20, #OFF_ME_ACMD]
    add x9, x20, #OFF_ME_ACMD
    cmp w10, #0
    csel x9, x9, xzr, ne
    str x9, [x19, #(TS_PCFG + OFF_PCFG_ACMD)]
    ldr w9, [x20, #OFF_ME_CTXW]
    str w9, [x19, #(TS_PCFG + OFF_PCFG_CTXW)]
    ldrb w9, [x20, #OFF_ME_ASRC]
    strb w9, [x19, #(TS_PCFG + OFF_PCFG_ASRC)]
    strb wzr, [x19, #TS_MODBUF]
    add x9, x20, #OFF_ME_PROV
    add x10, x20, #OFF_ME_ID
    add x11, x20, #OFF_ME_URL
    stp x9, x10, [sp, #0]
    str x11, [sp, #16]
    add x0, x19, #TS_NOTICE
    mov w1, #511
    adrp x2, Ls_swfmt@PAGE
    add x2, x2, Ls_swfmt@PAGEOFF
    bl _snprintf
    mov w9, #2
    str w9, [x19, #TS_NKIND]
Lae_ret:
    b _pm_ep_22

.p2align 2
l_picker_refilter:
    mov x9, x30
    bl _pm_pro_26m
    ldr x20, [x19, #TS_CAT]
    cbnz x20, Lpr_hascat
    bl _pm_catalog_global
    mov x20, x0
    str x20, [x19, #TS_CAT]
Lpr_hascat:
    ldr x21, [x20, #OFF_CAT_ENT]
    ldr x22, [x20, #OFF_CAT_CNT]
    mov w23, #0
    mov x24, #0
    add x25, x19, #TS_PICK_Q
Lpr_l:
    cmp x24, x22
    b.hs Lpr_done
    cmp w23, #512
    b.hs Lpr_done
    mov w9, #SZ_PM_ME
    madd x26, x24, x9, x21
    ldrb w9, [x25]
    cbz w9, Lpr_hit
    add x0, x26, #OFF_ME_PROV
    mov x1, x25
    bl l_ci_contains
    cbnz w0, Lpr_hit
    add x0, x26, #OFF_ME_ID
    mov x1, x25
    bl l_ci_contains
    cbnz w0, Lpr_hit
    add x0, x26, #OFF_ME_WIRE
    mov x1, x25
    bl l_ci_contains
    cbnz w0, Lpr_hit
    add x0, x26, #OFF_ME_SRC
    mov x1, x25
    bl l_ci_contains
    cbz w0, Lpr_nx
Lpr_hit:
    add x9, x19, #TS_PICK_IDX
    strh w24, [x9, w23, uxtw #1]
    add w23, w23, #1
Lpr_nx:
    add x24, x24, #1
    b Lpr_l
Lpr_done:
    str w23, [x19, #TS_PICK_CNT]
    ldr w9, [x19, #TS_PICK_SEL]
    cbz w23, Lpr_zsel
    cmp w9, w23
    b.lo Lpr_sc
    sub w9, w23, #1
    b Lpr_sc
Lpr_zsel:
    mov w9, #0
Lpr_sc:
    str w9, [x19, #TS_PICK_SEL]
    ldr w10, [x19, #TS_PICK_SCROLL]
    cmp w9, w10
    csel w10, w9, w10, lo
    str w10, [x19, #TS_PICK_SCROLL]
    b _pm_ep_26

.p2align 2
l_picker_open:
    mov x9, x30
    bl _pm_pro_24m
    mov w9, #1
    str w9, [x19, #TS_PICK_ON]
    str wzr, [x19, #TS_PICK_SEL]
    str wzr, [x19, #TS_PICK_SCROLL]
    strb wzr, [x19, #TS_PICK_Q]
    str wzr, [x19, #TS_PICK_QLEN]
    cbz x20, Lpo_ref
    ldrb w9, [x20]
    cbz w9, Lpo_ref
    add x0, x19, #TS_PICK_Q
    mov x1, x20
    mov w2, #62
    bl _strncpy
    strb wzr, [x19, #(TS_PICK_Q + 62)]
    add x0, x19, #TS_PICK_Q
    bl _strlen
    str w0, [x19, #TS_PICK_QLEN]
Lpo_ref:
    mov x0, x19
    bl l_picker_refilter
    cbnz x20, Lpo_ret
    ldr x21, [x19, #(TS_PCFG + OFF_PCFG_MODEL)]
    cbz x21, Lpo_ret
    ldr x22, [x19, #TS_CAT]
    ldr x22, [x22, #OFF_CAT_ENT]
    ldr w23, [x19, #TS_PICK_CNT]
    mov w24, #0
Lpo_fl:
    cmp w24, w23
    b.hs Lpo_ret
    add x9, x19, #TS_PICK_IDX
    ldrh w10, [x9, w24, uxtw #1]
    mov w11, #SZ_PM_ME
    madd x12, x10, x11, x22
    add x0, x12, #OFF_ME_WIRE
    mov x1, x21
    bl _strcasecmp
    cbnz w0, Lpo_fnx
    str w24, [x19, #TS_PICK_SEL]
    cmp w24, #4
    sub w9, w24, #4
    csel w9, w9, wzr, hi
    str w9, [x19, #TS_PICK_SCROLL]
    b Lpo_ret
Lpo_fnx:
    add w24, w24, #1
    b Lpo_fl
Lpo_ret:
    b _pm_ep_24

.p2align 2
l_oa_cb_show:
    mov x9, x30
    bl _pm_pro_22m
    cbz x21, Loas_ret
    mov x0, x21
    bl _pthread_mutex_lock
    cbz x19, Loas_uc
    add x0, x21, #OFF_TOA_URL
    mov x1, x19
    mov w2, #511
    bl _strncpy
    strb wzr, [x21, #(OFF_TOA_URL + 511)]
Loas_uc:
    cbz x20, Loas_drt
    add x0, x21, #OFF_TOA_UCODE
    mov x1, x20
    mov w2, #63
    bl _strncpy
    strb wzr, [x21, #(OFF_TOA_UCODE + 63)]
Loas_drt:
    mov w9, #1
    str w9, [x21, #OFF_TOA_UI_DIRTY]
    mov x0, x21
    bl _pthread_mutex_unlock
Loas_ret:
    b _pm_ep_22

.p2align 2
l_oa_cb_status:
    mov x9, x30
    bl _pm_pro_20m
    cbz x20, Loast_ret
    mov x0, x20
    bl _pthread_mutex_lock
    cbz x19, Loast_drt
    add x0, x20, #OFF_TOA_STATUS
    mov x1, x19
    mov w2, #255
    bl _strncpy
    strb wzr, [x20, #(OFF_TOA_STATUS + 255)]
Loast_drt:
    mov w9, #1
    str w9, [x20, #OFF_TOA_UI_DIRTY]
    mov x0, x20
    bl _pthread_mutex_unlock
Loast_ret:
    b _pm_ep_20

.p2align 2
l_oa_cb_pasted:
    mov x9, x30
    bl _pm_pro_22m
    cbz x21, Loap_0
    cbz x19, Loap_0
    cbz x20, Loap_0
    mov x0, x21
    bl _pthread_mutex_lock
    ldr w9, [x21, #OFF_TOA_HAS_PASTE]
    cbz w9, Loap_u0
    mov x0, x19
    add x1, x21, #OFF_TOA_PASTE
    sub x2, x20, #1
    bl _strncpy
    sub x9, x20, #1
    strb wzr, [x19, x9]
    add x0, x21, #OFF_TOA_PASTE
    mov w1, #1024
    bl _pm_zero
    str wzr, [x21, #OFF_TOA_HAS_PASTE]
    mov x0, x21
    bl _pthread_mutex_unlock
    mov w0, #1
    b _pm_ep_22
Loap_u0:
    mov x0, x21
    bl _pthread_mutex_unlock
Loap_0:
    mov w0, #0
    b _pm_ep_22

.p2align 2
l_oa_worker_fn:
    mov x9, x30
    bl _pm_pro_20m
    add x0, x19, #OFF_TOA_PROV
    add x1, x19, #OFF_TOA_UI
    add x2, x19, #OFF_TOA_SIG
    add x3, x19, #OFF_TOA_CRED
    bl _pm_oauth_login
    mov w20, w0
    mov x0, x19
    bl _pthread_mutex_lock
    str w20, [x19, #OFF_TOA_RC]
    mov w9, #1
    str w9, [x19, #OFF_TOA_DONE]
    str w9, [x19, #OFF_TOA_UI_DIRTY]
    mov x0, x19
    bl _pthread_mutex_unlock
    mov x0, #0
    b _pm_ep_20

.p2align 2
l_login_oauth_cleanup:
    mov x9, x30
    bl _pm_pro_22m
    ldr x20, [x19, #TS_LOGIN_PTR]
    cbz x20, Lloc_ret
    ldr x21, [x20, #TL_OA_PTR]
    cbz x21, Lloc_ret
    ldr w9, [x21, #OFF_TOA_ACTIVE]
    cbz w9, Lloc_des
    mov w9, #1
    add x10, x21, #OFF_TOA_SIG
    stlrb w9, [x10]
    ldr x0, [x21, #OFF_TOA_TH]
    mov x1, #0
    bl _pthread_join
    str wzr, [x21, #OFF_TOA_ACTIVE]
Lloc_des:
    mov x0, x21
    bl _pthread_mutex_destroy
    mov x0, x21
    mov w1, #SZ_TUI_OAUTH
    bl _pm_zero
    mov x0, x21
    bl _free
    str xzr, [x20, #TL_OA_PTR]
Lloc_ret:
    b _pm_ep_22

.p2align 2
l_login_start_oauth:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #32
    mov x22, x20
    mov x0, x19
    bl l_login_oauth_cleanup
    bl l_login_ensure
    mov x20, x0
    mov x0, #1
    mov w1, #SZ_TUI_OAUTH
    bl _calloc
    mov x21, x0
    cbz x21, Llso_fail
    str x21, [x20, #TL_OA_PTR]
    mov x0, x21
    mov x1, #0
    bl _pthread_mutex_init
    add x1, x20, #(TL_PROV + OFF_PM_ID)
    cmp x22, #0
    csel x1, x22, x1, ne
    add x0, x21, #OFF_TOA_PROV
    mov w2, #47
    bl _strncpy
    adrp x9, l_oa_cb_show@PAGE
    add x9, x9, l_oa_cb_show@PAGEOFF
    adrp x10, l_oa_cb_status@PAGE
    add x10, x10, l_oa_cb_status@PAGEOFF
    stp x9, x10, [x21, #(OFF_TOA_UI + OFF_OAUI_SHOW)]
    adrp x9, l_oa_cb_pasted@PAGE
    add x9, x9, l_oa_cb_pasted@PAGEOFF
    stp x9, x21, [x21, #(OFF_TOA_UI + OFF_OAUI_PASTED)]
    add x0, x19, #TS_INBUF
    mov w1, #1024
    bl _pm_zero
    stp xzr, xzr, [x19, #TS_INLEN]
    mov w9, #6
    str w9, [x19, #TS_PICK_ON]
    mov w9, #1
    str w9, [x20, #TL_MASK]
    add x9, x20, #(TL_PROV + OFF_PM_NAME)
    str x9, [sp, #0]
    add x0, x20, #TL_PROMPT
    mov w1, #128
    adrp x2, Ls_oa_prompt@PAGE
    add x2, x2, Ls_oa_prompt@PAGEOFF
    bl _snprintf
    add x9, x20, #(TL_PROV + OFF_PM_NAME)
    str x9, [sp, #0]
    add x0, x19, #TS_NOTICE
    mov w1, #511
    adrp x2, Ls_oa_start@PAGE
    add x2, x2, Ls_oa_start@PAGEOFF
    bl _snprintf
    mov w9, #1
    str w9, [x19, #TS_NKIND]
    str w9, [x21, #OFF_TOA_ACTIVE]
    add x0, x21, #OFF_TOA_TH
    mov x1, #0
    adrp x2, l_oa_worker_fn@PAGE
    add x2, x2, l_oa_worker_fn@PAGEOFF
    mov x3, x21
    bl _pthread_create
    cbz w0, Llso_ret
    str wzr, [x21, #OFF_TOA_ACTIVE]
    mov x0, x19
    bl l_login_oauth_cleanup
Llso_fail:
    str wzr, [x19, #TS_PICK_ON]
    mov x0, x19
    mov w1, #3
    adrp x2, Ls_oa_fail@PAGE
    add x2, x2, Ls_oa_fail@PAGEOFF
    bl l_set_notice
Llso_ret:
    b _pm_ep_24

.p2align 2
l_login_oauth_paste:
    mov x9, x30
    bl _pm_pro_22m
    ldr x20, [x19, #TS_LOGIN_PTR]
    cbz x20, Llop_z
    ldr x21, [x20, #TL_OA_PTR]
    cbz x21, Llop_z
    ldr x22, [x19, #TS_INLEN]
    cbz x22, Llop_z
    cmp x22, #1023
    mov x9, #1023
    csel x22, x9, x22, hi
    mov x0, x21
    bl _pthread_mutex_lock
    add x0, x21, #OFF_TOA_PASTE
    add x1, x19, #TS_INBUF
    mov x2, x22
    bl _memcpy
    add x9, x21, #OFF_TOA_PASTE
    strb wzr, [x9, x22]
    mov w9, #1
    str w9, [x21, #OFF_TOA_HAS_PASTE]
    mov x0, x21
    bl _pthread_mutex_unlock
Llop_z:
    add x0, x19, #TS_INBUF
    mov w1, #1024
    bl _pm_zero
    stp xzr, xzr, [x19, #TS_INLEN]
    b _pm_ep_22

.p2align 2
l_login_oauth_tick:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #32
    ldr x20, [x19, #TS_LOGIN_PTR]
    cbz x20, Llot_ret
    ldr x21, [x20, #TL_OA_PTR]
    cbz x21, Llot_ret
    mov x0, x21
    bl _pthread_mutex_lock
    ldr w9, [x21, #OFF_TOA_UI_DIRTY]
    cbz w9, Llot_chk_done
    str wzr, [x21, #OFF_TOA_UI_DIRTY]
    ldrb w9, [x21, #OFF_TOA_UCODE]
    cbz w9, Llot_n_url
    ldrb w9, [x21, #OFF_TOA_URL]
    cbz w9, Llot_n_st
    add x9, x21, #OFF_TOA_URL
    add x10, x21, #OFF_TOA_UCODE
    stp x9, x10, [sp, #0]
    add x0, x19, #TS_NOTICE
    mov w1, #511
    adrp x2, Ls_oa_dev@PAGE
    add x2, x2, Ls_oa_dev@PAGEOFF
    bl _snprintf
    mov w9, #1
    str w9, [x19, #TS_NKIND]
    b Llot_chk_done
Llot_n_url:
    ldrb w9, [x21, #OFF_TOA_URL]
    cbz w9, Llot_n_st
    add x9, x21, #OFF_TOA_URL
    str x9, [sp, #0]
    add x0, x19, #TS_NOTICE
    mov w1, #511
    adrp x2, Ls_oa_url@PAGE
    add x2, x2, Ls_oa_url@PAGEOFF
    bl _snprintf
    mov w9, #1
    str w9, [x19, #TS_NKIND]
    b Llot_chk_done
Llot_n_st:
    ldrb w9, [x21, #OFF_TOA_STATUS]
    cbz w9, Llot_chk_done
    mov x0, x19
    mov w1, #1
    add x2, x21, #OFF_TOA_STATUS
    bl l_set_notice
Llot_chk_done:
    ldr w22, [x21, #OFF_TOA_DONE]
    ldr w23, [x21, #OFF_TOA_RC]
    mov x0, x21
    bl _pthread_mutex_unlock
    cbz w22, Llot_ret
    ldr x0, [x21, #OFF_TOA_TH]
    mov x1, #0
    bl _pthread_join
    str wzr, [x21, #OFF_TOA_ACTIVE]
    cbnz w23, Llot_err
    add x0, x20, #(TL_PROV + OFF_PM_ID)
    add x1, x21, #OFF_TOA_CRED
    bl _pm_auth_write
    mov w24, w0
    cmp w24, #-2
    b.eq Llot_brok
    cbnz w24, Llot_wfail
    bl _pm_catalog_reset_global
    bl _pm_catalog_global
    str x0, [x19, #TS_CAT]
    add x9, x20, #(TL_PROV + OFF_PM_NAME)
    str x9, [sp, #0]
    add x0, x19, #TS_NOTICE
    mov w1, #511
    adrp x2, Ls_lg_saved@PAGE
    add x2, x2, Ls_lg_saved@PAGEOFF
    bl _snprintf
    mov w9, #2
    str w9, [x19, #TS_NKIND]
    b Llot_finish
Llot_brok:
    mov x0, x19
    mov w1, #3
    adrp x2, Ls_lg_brok@PAGE
    add x2, x2, Ls_lg_brok@PAGEOFF
    bl l_set_notice
    b Llot_finish
Llot_wfail:
    mov x0, x19
    mov w1, #3
    adrp x2, Ls_lg_fail@PAGE
    add x2, x2, Ls_lg_fail@PAGEOFF
    bl l_set_notice
    b Llot_finish
Llot_err:
    add x9, x21, #OFF_TOA_SIG
    ldarb w9, [x9]
    cbz w9, Llot_err_msg
    mov x0, x19
    mov w1, #1
    adrp x2, Ls_lg_canc@PAGE
    add x2, x2, Ls_lg_canc@PAGEOFF
    bl l_set_notice
    b Llot_finish
Llot_err_msg:
    ldrb w9, [x21, #OFF_TOA_STATUS]
    cbz w9, Llot_err_def
    mov x0, x19
    mov w1, #3
    add x2, x21, #OFF_TOA_STATUS
    bl l_set_notice
    b Llot_finish
Llot_err_def:
    mov x0, x19
    mov w1, #3
    adrp x2, Ls_oa_fail@PAGE
    add x2, x2, Ls_oa_fail@PAGEOFF
    bl l_set_notice
Llot_finish:
    mov x0, x19
    bl l_login_oauth_cleanup
    add x0, x19, #TS_INBUF
    mov w1, #1024
    bl _pm_zero
    stp xzr, xzr, [x19, #TS_INLEN]
    str wzr, [x19, #TS_PICK_ON]
    str wzr, [x20, #TL_MASK]
Llot_ret:
    b _pm_ep_24

.p2align 2
l_login_ensure:
    ldr x0, [x19, #TS_LOGIN_PTR]
    cbnz x0, Lle_ret
    stp x29, x30, [sp, #-16]!
    mov x0, #1
    mov w1, #SZ_TUI_LOGIN
    bl _calloc
    str x0, [x19, #TS_LOGIN_PTR]
    ldp x29, x30, [sp], #16
Lle_ret:
    ret

.p2align 2
l_login_cancel:
    mov x9, x30
    bl _pm_pro_20m
    mov x0, x19
    bl l_login_oauth_cleanup
    add x0, x19, #TS_INBUF
    mov w1, #1024
    bl _pm_zero
    stp xzr, xzr, [x19, #TS_INLEN]
    str wzr, [x19, #TS_PICK_ON]
    ldr x20, [x19, #TS_LOGIN_PTR]
    cbz x20, Llc_ret
    add x0, x20, #TL_CRED
    bl _pm_auth_zero_cred
    str wzr, [x20, #TL_MASK]
    str wzr, [x20, #TL_STEP]
Llc_ret:
    b _pm_ep_20

.p2align 2
l_login_refilter:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #336
    ldr w20, [x19, #TS_PICK_ON]
    mov w23, #0
    add x25, x19, #TS_PICK_Q
    cmp w20, #3
    b.eq Llr_logout
    bl _pm_auth_provider_count
    mov x22, x0
    mov x24, #0
Llr_ll:
    cmp x24, x22
    b.hs Llr_done
    cmp w23, #512
    b.hs Llr_done
    mov x0, x24
    mov x1, sp
    bl _pm_auth_provider_get
    cbz w0, Llr_lnx
    ldrb w9, [x25]
    cbz w9, Llr_lhit
    add x0, sp, #OFF_PM_ID
    mov x1, x25
    bl l_ci_contains
    cbnz w0, Llr_lhit
    add x0, sp, #OFF_PM_NAME
    mov x1, x25
    bl l_ci_contains
    cbz w0, Llr_lnx
Llr_lhit:
    add x9, x19, #TS_PICK_IDX
    strh w24, [x9, w23, uxtw #1]
    add w23, w23, #1
Llr_lnx:
    add x24, x24, #1
    b Llr_ll
Llr_logout:
    bl l_login_ensure
    mov x21, x0
    ldr w22, [x21, #TL_LO_CNT]
    mov w24, #0
Llr_ol:
    cmp w24, w22
    b.hs Llr_done
    mov w9, #48
    add x26, x21, #TL_LO_IDS
    madd x26, x24, x9, x26
    ldrb w9, [x25]
    cbz w9, Llr_ohit
    mov x0, x26
    mov x1, x25
    bl l_ci_contains
    cbz w0, Llr_onx
Llr_ohit:
    add x9, x19, #TS_PICK_IDX
    strh w24, [x9, w23, uxtw #1]
    add w23, w23, #1
Llr_onx:
    add w24, w24, #1
    b Llr_ol
Llr_done:
    str w23, [x19, #TS_PICK_CNT]
    ldr w9, [x19, #TS_PICK_SEL]
    cbz w23, Llr_zs
    cmp w9, w23
    b.lo Llr_sc
    sub w9, w23, #1
    b Llr_sc
Llr_zs:
    mov w9, #0
Llr_sc:
    str w9, [x19, #TS_PICK_SEL]
    ldr w10, [x19, #TS_PICK_SCROLL]
    cmp w9, w10
    csel w10, w9, w10, lo
    str w10, [x19, #TS_PICK_SCROLL]
    b _pm_ep_26

.p2align 2
l_login_open:
    mov x9, x30
    bl _pm_pro_22m
    bl l_login_ensure
    mov x21, x0
    add x0, x21, #TL_LO_IDS
    add x1, x21, #TL_LO_TYPES
    mov w2, #64
    bl _pm_auth_list
    str w0, [x21, #TL_LO_CNT]
    mov w9, #2
    str w9, [x19, #TS_PICK_ON]
    str wzr, [x19, #TS_PICK_SEL]
    str wzr, [x19, #TS_PICK_SCROLL]
    strb wzr, [x19, #TS_PICK_Q]
    str wzr, [x19, #TS_PICK_QLEN]
    cbz x20, Llo_ref
    ldrb w9, [x20]
    cbz w9, Llo_ref
    add x0, x19, #TS_PICK_Q
    mov x1, x20
    mov w2, #62
    bl _strncpy
    strb wzr, [x19, #(TS_PICK_Q + 62)]
    add x0, x19, #TS_PICK_Q
    bl _strlen
    str w0, [x19, #TS_PICK_QLEN]
Llo_ref:
    mov x0, x19
    bl l_login_refilter
    b _pm_ep_22

.p2align 2
l_logout_open:
    mov x9, x30
    bl _pm_pro_22m
    bl l_login_ensure
    mov x20, x0
    add x0, x20, #TL_LO_IDS
    add x1, x20, #TL_LO_TYPES
    mov w2, #64
    bl _pm_auth_list
    str w0, [x20, #TL_LO_CNT]
    cbnz w0, Lloo_show
    mov x0, x19
    mov w1, #1
    adrp x2, Ls_lo_none@PAGE
    add x2, x2, Ls_lo_none@PAGEOFF
    bl l_set_notice
    b _pm_ep_22
Lloo_show:
    mov w9, #3
    str w9, [x19, #TS_PICK_ON]
    str wzr, [x19, #TS_PICK_SEL]
    str wzr, [x19, #TS_PICK_SCROLL]
    strb wzr, [x19, #TS_PICK_Q]
    str wzr, [x19, #TS_PICK_QLEN]
    mov x0, x19
    bl l_login_refilter
    b _pm_ep_22

.p2align 2
l_login_start_prov:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #32
    bl l_login_ensure
    mov x21, x0
    mov w0, w20
    add x1, x21, #TL_PROV
    bl _pm_auth_provider_get
    cbz w0, Llsp_ret
    add x0, x21, #TL_CRED
    bl _pm_auth_zero_cred
    str wzr, [x21, #TL_STEP]
    str wzr, [x21, #TL_METH]
    ldr w22, [x21, #(TL_PROV + OFF_PM_FLAGS)]
    ldr w23, [x21, #(TL_PROV + OFF_PM_KIND)]
    tst w22, #PM_PFLAG_HONESTY_V
    b.eq Llsp_chk_unsup
    str wzr, [x19, #TS_PICK_ON]
    add x9, x21, #(TL_PROV + OFF_PM_NAME)
    str x9, [sp, #0]
    add x0, x19, #TS_NOTICE
    mov w1, #511
    adrp x2, Ls_lg_hon@PAGE
    add x2, x2, Ls_lg_hon@PAGEOFF
    bl _snprintf
    mov w9, #3
    str w9, [x19, #TS_NKIND]
    b Llsp_ret
Llsp_chk_unsup:
    tst w22, #PM_PFLAG_UNSUP_V
    b.eq Llsp_enter
    str wzr, [x19, #TS_PICK_ON]
    add x9, x21, #(TL_PROV + OFF_PM_NAME)
    str x9, [sp, #0]
    adrp x2, Ls_lg_unsup@PAGE
    add x2, x2, Ls_lg_unsup@PAGEOFF
    adrp x3, Ls_lg_cls@PAGE
    add x3, x3, Ls_lg_cls@PAGEOFF
    cmp w23, #0
    csel x2, x3, x2, eq
    add x0, x19, #TS_NOTICE
    mov w1, #511
    bl _snprintf
    mov w9, #3
    str w9, [x19, #TS_NKIND]
    b Llsp_ret
Llsp_enter:
    add x0, x19, #TS_INBUF
    mov w1, #1024
    bl _pm_zero
    stp xzr, xzr, [x19, #TS_INLEN]
    mov w9, #1
    str w9, [x21, #(TL_CRED + OFF_AC_TYPE)]
    tst w22, #PM_PFLAG_CLOUD_V
    b.eq Llsp_chk_oa
    mov w9, #4
    str w9, [x19, #TS_PICK_ON]
    mov w9, #3
    str w9, [x21, #TL_MCNT]
    str w9, [x19, #TS_PICK_CNT]
    str wzr, [x19, #TS_PICK_SEL]
    str wzr, [x19, #TS_PICK_SCROLL]
    strb wzr, [x19, #TS_PICK_Q]
    str wzr, [x19, #TS_PICK_QLEN]
    b Llsp_ret
Llsp_chk_oa:
    tst w22, #PM_PFLAG_OAUTH_V
    b.eq Llsp_no_meth
    mov w9, #4
    str w9, [x19, #TS_PICK_ON]
    mov w9, #2
    cmp w23, #9
    mov w10, #3
    csel w9, w10, w9, eq
    str w9, [x21, #TL_MCNT]
    str w9, [x19, #TS_PICK_CNT]
    str wzr, [x19, #TS_PICK_SEL]
    str wzr, [x19, #TS_PICK_SCROLL]
    strb wzr, [x19, #TS_PICK_Q]
    str wzr, [x19, #TS_PICK_QLEN]
    b Llsp_ret
Llsp_no_meth:
    mov w9, #5
    str w9, [x19, #TS_PICK_ON]
    add x9, x21, #(TL_PROV + OFF_PM_NAME)
    str x9, [sp, #0]
    cmp w23, #4
    b.eq Llsp_ask_key
    tst w22, #PM_PFLAG_EXTRA_URL_V
    b.eq Llsp_ask_key
    str wzr, [x21, #TL_MASK]
    add x0, x21, #TL_PROMPT
    mov w1, #128
    adrp x2, Ls_lg_p_url@PAGE
    add x2, x2, Ls_lg_p_url@PAGEOFF
    bl _snprintf
    b Llsp_ret
Llsp_ask_key:
    mov w9, #1
    str w9, [x21, #TL_MASK]
    add x0, x21, #TL_PROMPT
    mov w1, #128
    adrp x2, Ls_lg_p_key@PAGE
    add x2, x2, Ls_lg_p_key@PAGEOFF
    bl _snprintf
Llsp_ret:
    b _pm_ep_24

.p2align 2
l_login_pick_method:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #32
    bl l_login_ensure
    mov x21, x0
    str w20, [x21, #TL_METH]
    str wzr, [x21, #TL_STEP]
    add x0, x21, #TL_CRED
    bl _pm_auth_zero_cred
    mov w9, #1
    str w9, [x21, #(TL_CRED + OFF_AC_TYPE)]
    add x0, x19, #TS_INBUF
    mov w1, #1024
    bl _pm_zero
    stp xzr, xzr, [x19, #TS_INLEN]
    ldr w22, [x21, #(TL_PROV + OFF_PM_KIND)]
    ldr w23, [x21, #(TL_PROV + OFF_PM_FLAGS)]
    tst w23, #PM_PFLAG_OAUTH_V
    b.eq Llpm_cloud
    cbnz w20, Llpm_oa_nz
    mov x0, x19
    mov x1, #0
    bl l_login_start_oauth
    b _pm_ep_24
Llpm_oa_nz:
    tst w23, #PM_PFLAG_API_KEY_V
    b.ne Llpm_oa_rad
    mov x0, x19
    adrp x1, Ls_id_codex_dev@PAGE
    add x1, x1, Ls_id_codex_dev@PAGEOFF
    bl l_login_start_oauth
    b _pm_ep_24
Llpm_oa_rad:
    cmp w22, #9
    b.ne Llpm_oa_key
    cmp w20, #1
    b.ne Llpm_oa_key
    mov x0, x19
    adrp x1, Ls_id_rad_dev@PAGE
    add x1, x1, Ls_id_rad_dev@PAGEOFF
    bl l_login_start_oauth
    b _pm_ep_24
Llpm_oa_key:
    mov w9, #5
    str w9, [x19, #TS_PICK_ON]
    mov w9, #1
    str w9, [x21, #TL_MASK]
    add x9, x21, #(TL_PROV + OFF_PM_NAME)
    str x9, [sp, #0]
    add x0, x21, #TL_PROMPT
    mov w1, #128
    adrp x2, Ls_lg_p_key@PAGE
    add x2, x2, Ls_lg_p_key@PAGEOFF
    bl _snprintf
    b _pm_ep_24
Llpm_cloud:
    mov w9, #5
    str w9, [x19, #TS_PICK_ON]
    add x9, x21, #(TL_PROV + OFF_PM_NAME)
    str x9, [sp, #0]
    cmp w22, #8
    b.eq Llpm_br
    cmp w20, #0
    b.ne Llpm_vx_proj
    mov w9, #1
    str w9, [x21, #TL_MASK]
    add x0, x21, #TL_PROMPT
    mov w1, #128
    adrp x2, Ls_lg_p_key@PAGE
    add x2, x2, Ls_lg_p_key@PAGEOFF
    bl _snprintf
    b _pm_ep_24
Llpm_vx_proj:
    str wzr, [x21, #TL_MASK]
    add x0, x21, #TL_PROMPT
    mov w1, #128
    adrp x2, Ls_lg_p_vproj@PAGE
    add x2, x2, Ls_lg_p_vproj@PAGEOFF
    bl _snprintf
    b _pm_ep_24
Llpm_br:
    cbz w20, Llpm_br0
    cmp w20, #1
    b.eq Llpm_br1
    str wzr, [x21, #TL_MASK]
    add x0, x21, #TL_PROMPT
    mov w1, #128
    adrp x2, Ls_lg_p_brch@PAGE
    add x2, x2, Ls_lg_p_brch@PAGEOFF
    bl _snprintf
    b _pm_ep_24
Llpm_br0:
    mov w9, #1
    str w9, [x21, #TL_MASK]
    add x0, x21, #TL_PROMPT
    mov w1, #128
    adrp x2, Ls_lg_p_brtok@PAGE
    add x2, x2, Ls_lg_p_brtok@PAGEOFF
    bl _snprintf
    b _pm_ep_24
Llpm_br1:
    str wzr, [x21, #TL_MASK]
    add x0, x21, #TL_PROMPT
    mov w1, #128
    adrp x2, Ls_lg_p_brpf@PAGE
    add x2, x2, Ls_lg_p_brpf@PAGEOFF
    bl _snprintf
    b _pm_ep_24

.p2align 2
l_login_on_input:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #1072
    bl l_login_ensure
    mov x20, x0
    ldr x21, [x19, #TS_INLEN]
    cmp x21, #1023
    mov x9, #1023
    csel x21, x9, x21, hi
    add x0, sp, #32
    add x1, x19, #TS_INBUF
    mov x2, x21
    bl _memcpy
    add x9, sp, #32
    strb wzr, [x9, x21]
    add x0, x19, #TS_INBUF
    mov w1, #1024
    bl _pm_zero
    stp xzr, xzr, [x19, #TS_INLEN]
    ldr w22, [x20, #(TL_PROV + OFF_PM_FLAGS)]
    ldr w23, [x20, #TL_STEP]
    ldr w25, [x20, #(TL_PROV + OFF_PM_KIND)]
    tst w22, #PM_PFLAG_CLOUD_V
    b.ne Lloi_cloud
    cmp w25, #4
    b.eq Lloi_azure
    tst w22, #PM_PFLAG_EXTRA_URL_V
    b.ne Lloi_llama
    cbnz w23, Lloi_step_gt0
    cbz x21, Lloi_empty_err
    add x0, x20, #TL_CRED
    add x0, x0, #OFF_AC_KEY
    add x1, sp, #32
    mov w2, #1023
    bl _strncpy
    add x0, x20, #TL_CRED
    add x0, x0, #OFF_AC_KEY
    strb wzr, [x0, #1023]
    tst w22, #(PM_PFLAG_CF_ACCT_V | PM_PFLAG_CF_GW_V)
    b.eq Lloi_save
    mov w9, #1
    str w9, [x20, #TL_STEP]
    str wzr, [x20, #TL_MASK]
    add x9, x20, #(TL_PROV + OFF_PM_NAME)
    str x9, [sp, #0]
    add x0, x20, #TL_PROMPT
    mov w1, #128
    adrp x2, Ls_lg_p_cfac@PAGE
    add x2, x2, Ls_lg_p_cfac@PAGEOFF
    bl _snprintf
    b Lloi_zret
Lloi_step_gt0:
    cmp w23, #1
    b.ne Lloi_step2
    cbz x21, Lloi_empty_err
    add x24, x20, #TL_CRED
    mov w9, #OFF_AC_ENV
    add x24, x24, x9
    add x0, x24, #OFF_AE_NAME
    adrp x1, Ls_env_cfac@PAGE
    add x1, x1, Ls_env_cfac@PAGEOFF
    mov w2, #47
    bl _strncpy
    add x0, x24, #OFF_AE_VAL
    add x1, sp, #32
    mov w2, #207
    bl _strncpy
    mov w9, #1
    str w9, [x20, #(TL_CRED + OFF_AC_ENV_CNT)]
    tst w22, #PM_PFLAG_CF_GW_V
    b.eq Lloi_save
    mov w9, #2
    str w9, [x20, #TL_STEP]
    str wzr, [x20, #TL_MASK]
    add x9, x20, #(TL_PROV + OFF_PM_NAME)
    str x9, [sp, #0]
    add x0, x20, #TL_PROMPT
    mov w1, #128
    adrp x2, Ls_lg_p_cfgw@PAGE
    add x2, x2, Ls_lg_p_cfgw@PAGEOFF
    bl _snprintf
    b Lloi_zret
Lloi_step2:
    cbz x21, Lloi_empty_err
    add x24, x20, #TL_CRED
    mov w9, #(OFF_AC_ENV + SZ_PM_AUTH_ENV)
    add x24, x24, x9
    add x0, x24, #OFF_AE_NAME
    adrp x1, Ls_env_cfgw@PAGE
    add x1, x1, Ls_env_cfgw@PAGEOFF
    mov w2, #47
    bl _strncpy
    add x0, x24, #OFF_AE_VAL
    add x1, sp, #32
    mov w2, #207
    bl _strncpy
    mov w9, #2
    str w9, [x20, #(TL_CRED + OFF_AC_ENV_CNT)]
    b Lloi_save
Lloi_llama:
    cbnz w23, Lloi_ll_s1
    add x24, x20, #TL_CRED
    mov w9, #OFF_AC_ENV
    add x24, x24, x9
    add x0, x24, #OFF_AE_NAME
    adrp x1, Ls_env_llurl@PAGE
    add x1, x1, Ls_env_llurl@PAGEOFF
    mov w2, #47
    bl _strncpy
    adrp x1, Ls_ll_defurl@PAGE
    add x1, x1, Ls_ll_defurl@PAGEOFF
    add x9, sp, #32
    cmp x21, #0
    csel x1, x9, x1, ne
    add x0, x24, #OFF_AE_VAL
    mov w2, #207
    bl _strncpy
    mov w9, #1
    str w9, [x20, #(TL_CRED + OFF_AC_ENV_CNT)]
    mov w9, #1
    str w9, [x20, #TL_STEP]
    str w9, [x20, #TL_MASK]
    add x9, x20, #(TL_PROV + OFF_PM_NAME)
    str x9, [sp, #0]
    add x0, x20, #TL_PROMPT
    mov w1, #128
    adrp x2, Ls_lg_p_optk@PAGE
    add x2, x2, Ls_lg_p_optk@PAGEOFF
    bl _snprintf
    b Lloi_zret
Lloi_ll_s1:
    adrp x1, Ls_ll_defk@PAGE
    add x1, x1, Ls_ll_defk@PAGEOFF
    add x9, sp, #32
    cmp x21, #0
    csel x1, x9, x1, ne
    add x0, x20, #TL_CRED
    add x0, x0, #OFF_AC_KEY
    mov w2, #1023
    bl _strncpy
    b Lloi_save
Lloi_azure:
    cbnz w23, Lloi_az_s1
    cbz x21, Lloi_empty_err
    add x0, x20, #TL_CRED
    add x0, x0, #OFF_AC_KEY
    add x1, sp, #32
    mov w2, #1023
    bl _strncpy
    mov w9, #1
    str w9, [x20, #TL_STEP]
    str wzr, [x20, #TL_MASK]
    add x0, x20, #TL_PROMPT
    mov w1, #128
    adrp x2, Ls_lg_p_azurl@PAGE
    add x2, x2, Ls_lg_p_azurl@PAGEOFF
    bl _snprintf
    b Lloi_zret
Lloi_az_s1:
    cbz x21, Lloi_save
    add x0, sp, #32
    adrp x1, Ls_http_pfx@PAGE
    add x1, x1, Ls_http_pfx@PAGEOFF
    mov w2, #4
    bl _strncmp
    adrp x1, Ls_env_azurl@PAGE
    add x1, x1, Ls_env_azurl@PAGEOFF
    adrp x9, Ls_env_azres@PAGE
    add x9, x9, Ls_env_azres@PAGEOFF
    cmp w0, #0
    csel x1, x1, x9, eq
    add x24, x20, #TL_CRED
    mov w9, #OFF_AC_ENV
    add x24, x24, x9
    add x0, x24, #OFF_AE_NAME
    mov w2, #47
    bl _strncpy
    add x0, x24, #OFF_AE_VAL
    add x1, sp, #32
    mov w2, #207
    bl _strncpy
    mov w9, #1
    str w9, [x20, #(TL_CRED + OFF_AC_ENV_CNT)]
    b Lloi_save
Lloi_cloud:
    ldr w24, [x20, #TL_METH]
    cmp w25, #8
    b.eq Lloi_br
    cbz w24, Lloi_vx_ak
    cbz w23, Lloi_vx_s0
    cmp w23, #1
    b.eq Lloi_vx_s1
    cbz x21, Lloi_empty_err
    add x9, x20, #TL_CRED
    mov w10, #(OFF_AC_ENV + 2 * SZ_PM_AUTH_ENV)
    add x9, x9, x10
    add x0, x9, #OFF_AE_NAME
    adrp x1, Ls_env_gac@PAGE
    add x1, x1, Ls_env_gac@PAGEOFF
    mov w2, #47
    bl _strncpy
    add x9, x20, #TL_CRED
    mov w10, #(OFF_AC_ENV + 2 * SZ_PM_AUTH_ENV)
    add x9, x9, x10
    add x0, x9, #OFF_AE_VAL
    add x1, sp, #32
    mov w2, #207
    bl _strncpy
    mov w9, #3
    str w9, [x20, #(TL_CRED + OFF_AC_ENV_CNT)]
    b Lloi_save
Lloi_vx_ak:
    cbz x21, Lloi_empty_err
    add x0, x20, #TL_CRED
    add x0, x0, #OFF_AC_KEY
    add x1, sp, #32
    mov w2, #1023
    bl _strncpy
    b Lloi_save
Lloi_vx_s0:
    cbz x21, Lloi_empty_err
    add x9, x20, #TL_CRED
    mov w10, #OFF_AC_ENV
    add x9, x9, x10
    add x0, x9, #OFF_AE_NAME
    adrp x1, Ls_env_vproj@PAGE
    add x1, x1, Ls_env_vproj@PAGEOFF
    mov w2, #47
    bl _strncpy
    add x9, x20, #TL_CRED
    mov w10, #OFF_AC_ENV
    add x9, x9, x10
    add x0, x9, #OFF_AE_VAL
    add x1, sp, #32
    mov w2, #207
    bl _strncpy
    mov w9, #1
    str w9, [x20, #(TL_CRED + OFF_AC_ENV_CNT)]
    str w9, [x20, #TL_STEP]
    str wzr, [x20, #TL_MASK]
    add x0, x20, #TL_PROMPT
    mov w1, #128
    adrp x2, Ls_lg_p_vloc@PAGE
    add x2, x2, Ls_lg_p_vloc@PAGEOFF
    bl _snprintf
    b Lloi_zret
Lloi_vx_s1:
    cbz x21, Lloi_empty_err
    add x9, x20, #TL_CRED
    mov w10, #(OFF_AC_ENV + SZ_PM_AUTH_ENV)
    add x9, x9, x10
    add x0, x9, #OFF_AE_NAME
    adrp x1, Ls_env_vloc@PAGE
    add x1, x1, Ls_env_vloc@PAGEOFF
    mov w2, #47
    bl _strncpy
    add x9, x20, #TL_CRED
    mov w10, #(OFF_AC_ENV + SZ_PM_AUTH_ENV)
    add x9, x9, x10
    add x0, x9, #OFF_AE_VAL
    add x1, sp, #32
    mov w2, #207
    bl _strncpy
    mov w9, #2
    str w9, [x20, #(TL_CRED + OFF_AC_ENV_CNT)]
    cmp w24, #2
    b.ne Lloi_save
    mov w9, #2
    str w9, [x20, #TL_STEP]
    str wzr, [x20, #TL_MASK]
    add x0, x20, #TL_PROMPT
    mov w1, #128
    adrp x2, Ls_lg_p_gac@PAGE
    add x2, x2, Ls_lg_p_gac@PAGEOFF
    bl _snprintf
    b Lloi_zret
Lloi_br:
    cmp w24, #2
    b.eq Lloi_save
    cbz w23, Lloi_br_s0
    cbz x21, Lloi_save
    ldr w9, [x20, #(TL_CRED + OFF_AC_ENV_CNT)]
    add x11, x20, #TL_CRED
    mov w10, #OFF_AC_ENV
    add x11, x11, x10
    mov w10, #SZ_PM_AUTH_ENV
    madd x11, x9, x10, x11
    str x11, [sp, #16]
    add x0, x11, #OFF_AE_NAME
    adrp x1, Ls_env_awsreg@PAGE
    add x1, x1, Ls_env_awsreg@PAGEOFF
    mov w2, #47
    bl _strncpy
    ldr x11, [sp, #16]
    add x0, x11, #OFF_AE_VAL
    add x1, sp, #32
    mov w2, #207
    bl _strncpy
    ldr w9, [x20, #(TL_CRED + OFF_AC_ENV_CNT)]
    add w9, w9, #1
    str w9, [x20, #(TL_CRED + OFF_AC_ENV_CNT)]
    b Lloi_save
Lloi_br_s0:
    cbz x21, Lloi_empty_err
    cbnz w24, Lloi_br_pf
    add x0, x20, #TL_CRED
    add x0, x0, #OFF_AC_KEY
    add x1, sp, #32
    mov w2, #1023
    bl _strncpy
    b Lloi_br_askreg
Lloi_br_pf:
    add x9, x20, #TL_CRED
    mov w10, #OFF_AC_ENV
    add x9, x9, x10
    add x0, x9, #OFF_AE_NAME
    adrp x1, Ls_env_awspf@PAGE
    add x1, x1, Ls_env_awspf@PAGEOFF
    mov w2, #47
    bl _strncpy
    add x9, x20, #TL_CRED
    mov w10, #OFF_AC_ENV
    add x9, x9, x10
    add x0, x9, #OFF_AE_VAL
    add x1, sp, #32
    mov w2, #207
    bl _strncpy
    mov w9, #1
    str w9, [x20, #(TL_CRED + OFF_AC_ENV_CNT)]
Lloi_br_askreg:
    mov w9, #1
    str w9, [x20, #TL_STEP]
    str wzr, [x20, #TL_MASK]
    add x0, x20, #TL_PROMPT
    mov w1, #128
    adrp x2, Ls_lg_p_brreg@PAGE
    add x2, x2, Ls_lg_p_brreg@PAGEOFF
    bl _snprintf
    b Lloi_zret
Lloi_save:
    add x0, sp, #32
    mov w1, #1024
    bl _pm_zero
    add x0, x20, #(TL_PROV + OFF_PM_ID)
    add x1, x20, #TL_CRED
    bl _pm_auth_write
    mov w24, w0
    add x0, x20, #TL_CRED
    bl _pm_auth_zero_cred
    str wzr, [x19, #TS_PICK_ON]
    str wzr, [x20, #TL_MASK]
    str wzr, [x20, #TL_STEP]
    cmp w24, #-2
    b.eq Lloi_broken
    cbnz w24, Lloi_fail
    bl _pm_catalog_reset_global
    bl _pm_catalog_global
    str x0, [x19, #TS_CAT]
    add x9, x20, #(TL_PROV + OFF_PM_NAME)
    str x9, [sp, #0]
    add x0, x19, #TS_NOTICE
    mov w1, #511
    adrp x2, Ls_lg_saved@PAGE
    add x2, x2, Ls_lg_saved@PAGEOFF
    bl _snprintf
    mov w9, #2
    str w9, [x19, #TS_NKIND]
    b _pm_ep_26
Lloi_broken:
    mov x0, x19
    mov w1, #3
    adrp x2, Ls_lg_brok@PAGE
    add x2, x2, Ls_lg_brok@PAGEOFF
    bl l_set_notice
    b _pm_ep_26
Lloi_fail:
    mov x0, x19
    mov w1, #3
    adrp x2, Ls_lg_fail@PAGE
    add x2, x2, Ls_lg_fail@PAGEOFF
    bl l_set_notice
    b _pm_ep_26
Lloi_empty_err:
    mov x0, x19
    bl l_login_cancel
    mov x0, x19
    mov w1, #3
    adrp x2, Ls_lg_empty@PAGE
    add x2, x2, Ls_lg_empty@PAGEOFF
    bl l_set_notice
Lloi_zret:
    add x0, sp, #32
    mov w1, #1024
    bl _pm_zero
    b _pm_ep_26

.p2align 2
l_draw_picker:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #624
    mov w23, w4
    mov w0, #PAL_BMUTED
    bl l_pal
    mov w24, w0
    mov w0, #PAL_DEF
    bl l_pal
    mov w25, w0
    mov x0, x20
    mov w1, w22
    mov w2, w24
    mov w3, w25
    bl _pm_tui_draw_hline
    add w24, w22, #1
    ldr w9, [x19, #TS_PICK_CNT]
    add x10, x19, #TS_PICK_Q
    ldrb w11, [x10]
    adrp x12, Ls_pk_all@PAGE
    add x12, x12, Ls_pk_all@PAGEOFF
    cmp w11, #0
    csel x10, x10, x12, ne
    stp x10, x9, [sp, #0]
    ldr w13, [x19, #TS_PICK_ON]
    adrp x2, Ls_pk_hdr@PAGE
    add x2, x2, Ls_pk_hdr@PAGEOFF
    cmp w13, #2
    b.ne Ldp_chk_h3
    adrp x2, Ls_lg_hdr@PAGE
    add x2, x2, Ls_lg_hdr@PAGEOFF
    b Ldp_hdr_fmt
Ldp_chk_h3:
    cmp w13, #3
    b.ne Ldp_chk_h4
    adrp x2, Ls_lo_hdr@PAGE
    add x2, x2, Ls_lo_hdr@PAGEOFF
    b Ldp_hdr_fmt
Ldp_chk_h4:
    cmp w13, #4
    b.ne Ldp_hdr_fmt
    ldr x14, [x19, #TS_LOGIN_PTR]
    add x14, x14, #(TL_PROV + OFF_PM_NAME)
    str x14, [sp, #0]
    adrp x2, Ls_mt_hdr@PAGE
    add x2, x2, Ls_mt_hdr@PAGEOFF
Ldp_hdr_fmt:
    add x0, sp, #32
    mov w1, #192
    bl _snprintf
    mov x0, x20
    mov w1, #1
    mov w2, w24
    sub w3, w21, #2
    add x4, sp, #32
    mov w5, #PAL_ACCENT
    mov w6, #PAL_DEF
    mov w7, #PM_ATTR_BOLD
    bl l_draw_cstr
    sub w23, w23, #2
    ldr w25, [x19, #TS_PICK_SCROLL]
    ldr w26, [x19, #TS_PICK_SEL]
    cmp w26, w25
    csel w25, w26, w25, lo
    add w9, w25, w23
    cmp w26, w9
    b.lo Ldp_sc_ok
    sub w25, w26, w23
    add w25, w25, #1
Ldp_sc_ok:
    str w25, [x19, #TS_PICK_SCROLL]
    ldr w9, [x19, #TS_PICK_CNT]
    str w9, [sp, #232]
    ldr w9, [x19, #TS_PICK_ON]
    str w9, [sp, #252]
    cmp w9, #1
    b.ne Ldp_l_init
    ldr x27, [x19, #TS_CAT]
    ldr x27, [x27, #OFF_CAT_ENT]
Ldp_l_init:
    mov w28, #0
Ldp_l:
    cmp w28, w23
    b.hs Ldp_ret
    add w9, w25, w28
    ldr w10, [sp, #232]
    cmp w9, w10
    b.hs Ldp_ret
    add w24, w22, #2
    add w24, w24, w28
    str w9, [sp, #236]
    cmp w9, w26
    mov w15, #PAL_USER_BG
    mov w16, #PAL_DEF
    csel w15, w15, w16, eq
    str w15, [sp, #248]
    cbz w15, Ldp_dispatch
    mov w0, w15
    bl l_pal
    mov w2, w0
    mov x0, x20
    mov w1, w24
    bl _pm_tui_fill_row
Ldp_dispatch:
    ldr w9, [sp, #236]
    add x11, x19, #TS_PICK_IDX
    ldrh w12, [x11, w9, uxtw #1]
    ldr w10, [sp, #252]
    cmp w10, #2
    b.eq Ldp_row_login
    cmp w10, #3
    b.eq Ldp_row_logout
    cmp w10, #4
    b.eq Ldp_row_meth
    mov w13, #SZ_PM_ME
    madd x14, x12, x13, x27
    str x14, [sp, #240]
    add x0, sp, #216
    ldr w1, [x14, #OFF_ME_CTXW]
    bl l_fmt_ctxw
    ldr x14, [sp, #240]
    ldr w9, [sp, #236]
    adrp x10, Ls_pk_arw@PAGE
    add x10, x10, Ls_pk_arw@PAGEOFF
    adrp x11, Ls_pk_sp@PAGE
    add x11, x11, Ls_pk_sp@PAGEOFF
    cmp w9, w26
    csel x10, x10, x11, eq
    add x11, x14, #OFF_ME_PROV
    add x12, x14, #OFF_ME_ID
    add x13, sp, #216
    add x15, x14, #OFF_ME_SRC
    stp x10, x11, [sp, #0]
    stp x12, x13, [sp, #16]
    str x15, [sp, #32]
    add x0, sp, #48
    mov w1, #160
    adrp x2, Ls_pk_row@PAGE
    add x2, x2, Ls_pk_row@PAGEOFF
    bl _snprintf
    b Ldp_draw_row
Ldp_row_login:
    mov w0, w12
    add x1, sp, #272
    bl _pm_auth_provider_get
    ldr w13, [sp, #(272 + OFF_PM_FLAGS)]
    adrp x14, Ls_st_api@PAGE
    add x14, x14, Ls_st_api@PAGEOFF
    adrp x15, Ls_st_oa@PAGE
    add x15, x15, Ls_st_oa@PAGEOFF
    tst w13, #PM_PFLAG_OAUTH_V
    csel x14, x15, x14, ne
    str x14, [sp, #264]
    tst w13, #PM_PFLAG_HONESTY_V
    b.eq Ldp_rl_u
    adrp x14, Ls_st_dis@PAGE
    add x14, x14, Ls_st_dis@PAGEOFF
    str x14, [sp, #264]
    b Ldp_rl_fmt
Ldp_rl_u:
    tst w13, #PM_PFLAG_UNSUP_V
    b.eq Ldp_rl_env
    adrp x14, Ls_st_uns@PAGE
    add x14, x14, Ls_st_uns@PAGEOFF
    str x14, [sp, #264]
    b Ldp_rl_fmt
Ldp_rl_env:
    ldr x15, [x19, #TS_LOGIN_PTR]
    cbz x15, Ldp_rl_env2
    ldr w9, [x15, #TL_LO_CNT]
    mov w10, #0
Ldp_rl_sl:
    cmp w10, w9
    b.hs Ldp_rl_env2
    str w9, [sp, #256]
    str w10, [sp, #260]
    mov w11, #48
    add x12, x15, #TL_LO_IDS
    madd x0, x10, x11, x12
    add x1, sp, #(272 + OFF_PM_ID)
    bl _strcasecmp
    ldr w9, [sp, #256]
    ldr w10, [sp, #260]
    ldr x15, [x19, #TS_LOGIN_PTR]
    cbnz w0, Ldp_rl_snx
    adrp x14, Ls_st_sto@PAGE
    add x14, x14, Ls_st_sto@PAGEOFF
    str x14, [sp, #264]
    b Ldp_rl_fmt
Ldp_rl_snx:
    add w10, w10, #1
    b Ldp_rl_sl
Ldp_rl_env2:
    ldrb w9, [sp, #(272 + OFF_PM_ENVK)]
    cbz w9, Ldp_rl_fmt
    add x0, sp, #(272 + OFF_PM_ENVK)
    bl _getenv
    cbz x0, Ldp_rl_fmt
    ldrb w9, [x0]
    cbz w9, Ldp_rl_fmt
    adrp x14, Ls_st_env@PAGE
    add x14, x14, Ls_st_env@PAGEOFF
    str x14, [sp, #264]
Ldp_rl_fmt:
    ldr x14, [sp, #264]
    ldr w9, [sp, #236]
    adrp x10, Ls_pk_arw@PAGE
    add x10, x10, Ls_pk_arw@PAGEOFF
    adrp x11, Ls_pk_sp@PAGE
    add x11, x11, Ls_pk_sp@PAGEOFF
    cmp w9, w26
    csel x10, x10, x11, eq
    add x11, sp, #(272 + OFF_PM_NAME)
    add x12, sp, #(272 + OFF_PM_ID)
    stp x10, x11, [sp, #0]
    stp x12, x14, [sp, #16]
    add x0, sp, #48
    mov w1, #160
    adrp x2, Ls_lg_row@PAGE
    add x2, x2, Ls_lg_row@PAGEOFF
    bl _snprintf
    b Ldp_draw_row
Ldp_row_logout:
    ldr x13, [x19, #TS_LOGIN_PTR]
    mov w14, #48
    add x15, x13, #TL_LO_IDS
    madd x11, x12, x14, x15
    add x15, x13, #TL_LO_TYPES
    ldrb w14, [x15, w12, uxtw]
    adrp x12, Ls_st_api@PAGE
    add x12, x12, Ls_st_api@PAGEOFF
    adrp x15, Ls_st_oa@PAGE
    add x15, x15, Ls_st_oa@PAGEOFF
    cmp w14, #2
    csel x12, x15, x12, eq
    ldr w9, [sp, #236]
    adrp x10, Ls_pk_arw@PAGE
    add x10, x10, Ls_pk_arw@PAGEOFF
    adrp x14, Ls_pk_sp@PAGE
    add x14, x14, Ls_pk_sp@PAGEOFF
    cmp w9, w26
    csel x10, x10, x14, eq
    stp x10, x11, [sp, #0]
    str x12, [sp, #16]
    add x0, sp, #48
    mov w1, #160
    adrp x2, Ls_lo_row@PAGE
    add x2, x2, Ls_lo_row@PAGEOFF
    bl _snprintf
    b Ldp_draw_row
Ldp_row_meth:
    ldr x13, [x19, #TS_LOGIN_PTR]
    ldr w14, [x13, #(TL_PROV + OFF_PM_FLAGS)]
    ldr w9, [sp, #236]
    tst w14, #PM_PFLAG_OAUTH_V
    b.eq Ldp_rm_cloud
    tst w14, #PM_PFLAG_API_KEY_V
    b.ne Ldp_rm_oa_api
    adrp x11, Ls_mt_oa_br@PAGE
    add x11, x11, Ls_mt_oa_br@PAGEOFF
    adrp x12, Ls_mt_oa_dev@PAGE
    add x12, x12, Ls_mt_oa_dev@PAGEOFF
    cmp w9, #0
    csel x11, x11, x12, eq
    b Ldp_rm_fmt
Ldp_rm_oa_api:
    ldr w15, [x13, #(TL_PROV + OFF_PM_KIND)]
    cmp w15, #9
    b.ne Ldp_rm_oa2
    adrp x11, Ls_mt_oa_br@PAGE
    add x11, x11, Ls_mt_oa_br@PAGEOFF
    cmp w9, #1
    b.ne Ldp_rm_r2
    adrp x11, Ls_mt_oa_dev@PAGE
    add x11, x11, Ls_mt_oa_dev@PAGEOFF
    b Ldp_rm_fmt
Ldp_rm_r2:
    cmp w9, #2
    b.ne Ldp_rm_fmt
    adrp x11, Ls_mt_oa1@PAGE
    add x11, x11, Ls_mt_oa1@PAGEOFF
    b Ldp_rm_fmt
Ldp_rm_oa2:
    adrp x11, Ls_mt_oa0@PAGE
    add x11, x11, Ls_mt_oa0@PAGEOFF
    adrp x12, Ls_mt_oa1@PAGE
    add x12, x12, Ls_mt_oa1@PAGEOFF
    cmp w9, #0
    csel x11, x11, x12, eq
    b Ldp_rm_fmt
Ldp_rm_cloud:
    ldr w14, [x13, #(TL_PROV + OFF_PM_KIND)]
    adrp x11, Ls_mt_br0@PAGE
    add x11, x11, Ls_mt_br0@PAGEOFF
    cmp w14, #8
    b.eq Ldp_rm_br
    adrp x11, Ls_mt_vx0@PAGE
    add x11, x11, Ls_mt_vx0@PAGEOFF
    cmp w9, #1
    b.ne Ldp_rm_v2
    adrp x11, Ls_mt_vx1@PAGE
    add x11, x11, Ls_mt_vx1@PAGEOFF
    b Ldp_rm_fmt
Ldp_rm_v2:
    cmp w9, #2
    b.ne Ldp_rm_fmt
    adrp x11, Ls_mt_vx2@PAGE
    add x11, x11, Ls_mt_vx2@PAGEOFF
    b Ldp_rm_fmt
Ldp_rm_br:
    cmp w9, #1
    b.ne Ldp_rm_b2
    adrp x11, Ls_mt_br1@PAGE
    add x11, x11, Ls_mt_br1@PAGEOFF
    b Ldp_rm_fmt
Ldp_rm_b2:
    cmp w9, #2
    b.ne Ldp_rm_fmt
    adrp x11, Ls_mt_br2@PAGE
    add x11, x11, Ls_mt_br2@PAGEOFF
Ldp_rm_fmt:
    adrp x10, Ls_pk_arw@PAGE
    add x10, x10, Ls_pk_arw@PAGEOFF
    adrp x14, Ls_pk_sp@PAGE
    add x14, x14, Ls_pk_sp@PAGEOFF
    cmp w9, w26
    csel x10, x10, x14, eq
    stp x10, x11, [sp, #0]
    add x0, sp, #48
    mov w1, #160
    adrp x2, Ls_mt_row@PAGE
    add x2, x2, Ls_mt_row@PAGEOFF
    bl _snprintf
Ldp_draw_row:
    ldr w9, [sp, #236]
    cmp w9, w26
    mov w5, #PAL_ACCENT
    mov w10, #PAL_TEXT
    csel w5, w5, w10, eq
    mov w7, #PM_ATTR_BOLD
    csel w7, w7, wzr, eq
    mov x0, x20
    mov w1, #1
    mov w2, w24
    sub w3, w21, #2
    add x4, sp, #48
    ldr w6, [sp, #248]
    bl l_draw_cstr
    add w28, w28, #1
    b Ldp_l
Ldp_ret:
    b _pm_ep_28

.p2align 2
l_push_vl:
    mov x9, x30
    bl _pm_pro_26m
    mov w23, w4
    mov w24, w5
    mov w25, w6
    ldr x9, [x19, #TS_VLCNT]
    ldr x10, [x19, #TS_VLCAP]
    cmp x9, x10
    b.lo Lpvl_put
    mov x11, #256
    lsl x10, x10, #1
    cmp x10, #0
    csel x26, x11, x10, eq
    ldr x0, [x19, #TS_VLPTR]
    lsl x1, x26, #5
    bl _realloc
    cbz x0, Lpvl_ret
    str x0, [x19, #TS_VLPTR]
    str x26, [x19, #TS_VLCAP]
Lpvl_put:
    ldr x9, [x19, #TS_VLCNT]
    ldr x10, [x19, #TS_VLPTR]
    add x11, x10, x9, lsl #5
    str x20, [x11, #VL_TEXT]
    stp w21, w22, [x11, #VL_LEN]
    stp w23, w24, [x11, #VL_FG]
    str w25, [x11, #VL_ATTR]
    add x9, x9, #1
    str x9, [x19, #TS_VLCNT]
Lpvl_ret:
    b _pm_ep_26

.p2align 2
l_push_wrapped:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #48
    mov w23, w4
    mov w24, w5
    mov w25, w6
    mov w26, w7
    ldr w9, [x29, #16]
    str w9, [sp, #0]
    cmp w22, #8
    mov w9, #8
    csel w22, w9, w22, lo
    mov x27, #0
    mov w28, #0
    cbz x21, Lpw_empty
Lpw_outer:
    cmp x27, x21
    b.hs Lpw_done
    mov x10, x27
Lpw_findnl:
    cmp x10, x21
    b.hs Lpw_have_nl
    ldrb w11, [x20, x10]
    cmp w11, #0x0a
    b.eq Lpw_have_nl
    add x10, x10, #1
    b Lpw_findnl
Lpw_have_nl:
    mov x12, x10
    cmp x12, x27
    b.ls Lpw_seg
    sub x13, x12, #1
    ldrb w11, [x20, x13]
    cmp w11, #0x0d
    csel x12, x13, x12, eq
Lpw_seg:
    str x10, [sp, #8]
    str x12, [sp, #16]
    mov x14, x27
Lpw_wrap:
    ldr x12, [sp, #16]
    sub x15, x12, x14
    ldr w9, [sp, #0]
    cbz w9, Lpw_nolim
    cmp w28, w9
    b.hs Lpw_count_rem
Lpw_nolim:
    cmp x15, x22
    b.ls Lpw_emit
    mov x15, x22
    mov x16, x15
    sub x17, x15, #20
    cmp x15, #20
    csel x17, x17, xzr, hi
Lpw_spback:
    cmp x16, x17
    b.ls Lpw_emit
    sub x16, x16, #1
    add x9, x14, x16
    ldrb w11, [x20, x9]
    cmp w11, #0x20
    b.ne Lpw_spback
    mov x15, x16
Lpw_emit:
    str x14, [sp, #24]
    str x15, [sp, #32]
    mov x0, x19
    add x1, x20, x14
    mov w2, w15
    mov w3, w23
    mov w4, w24
    mov w5, w25
    mov w6, w26
    bl l_push_vl
    add w28, w28, #1
    ldr x14, [sp, #24]
    ldr x15, [sp, #32]
    add x14, x14, x15
    ldr x12, [sp, #16]
    cmp x14, x12
    b.hs Lpw_nextnl
    ldrb w11, [x20, x14]
    cmp w11, #0x20
    b.ne Lpw_wrap
    add x14, x14, #1
    b Lpw_wrap
Lpw_nextnl:
    ldr x10, [sp, #8]
    add x27, x10, #1
    b Lpw_outer
Lpw_count_rem:
    mov w0, #1
Lpw_cr_l:
    cmp x27, x21
    b.hs Lpw_ret
    ldrb w11, [x20, x27]
    cmp w11, #0x0a
    cinc w0, w0, eq
    add x27, x27, #1
    b Lpw_cr_l
Lpw_empty:
    mov x0, x19
    mov x1, #0
    mov w2, #0
    mov w3, w23
    mov w4, w24
    mov w5, w25
    mov w6, w26
    bl l_push_vl
Lpw_done:
    mov w0, #0
Lpw_ret:
    b _pm_ep_28

.p2align 2
l_push_md_text:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #32
    mov x23, #0
    mov w24, #0
Lpmd_l:
    cmp x23, x21
    b.hs Lpmd_d
    mov x25, x23
Lpmd_nl:
    cmp x25, x21
    b.hs Lpmd_hn
    ldrb w9, [x20, x25]
    cmp w9, #0x0a
    b.eq Lpmd_hn
    add x25, x25, #1
    b Lpmd_nl
Lpmd_hn:
    mov x26, x25
    cmp x26, x23
    b.ls Lpmd_chkf
    sub x9, x26, #1
    ldrb w10, [x20, x9]
    cmp w10, #0x0d
    csel x26, x9, x26, eq
Lpmd_chkf:
    sub x27, x26, x23
    mov w28, #6
    cbnz w24, Lpmd_inc
    cmp x27, #3
    b.lo Lpmd_emit
    add x9, x20, x23
    ldrh w10, [x9]
    mov w11, #0x6060
    cmp w10, w11
    b.ne Lpmd_emit
    ldrb w10, [x9, #2]
    cmp w10, #0x60
    b.ne Lpmd_emit
    mov w24, #1
    b Lpmd_emit
Lpmd_inc:
    mov w28, #7
    cmp x27, #3
    b.lo Lpmd_emit
    add x9, x20, x23
    ldrh w10, [x9]
    mov w11, #0x6060
    cmp w10, w11
    b.ne Lpmd_emit
    ldrb w10, [x9, #2]
    cmp w10, #0x60
    b.ne Lpmd_emit
    mov w24, #0
    mov w28, #6
Lpmd_emit:
    str wzr, [sp]
    mov x0, x19
    add x1, x20, x23
    mov x2, x27
    mov w3, w22
    mov w4, w28
    mov w5, #PAL_TEXT
    mov w6, #PAL_DEF
    mov w7, #0
    bl l_push_wrapped
    add x23, x25, #1
    b Lpmd_l
Lpmd_d:
    b _pm_ep_28

.p2align 2
l_arena_fmt:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #64
    stp x4, x5, [sp, #0]
    str x6, [sp, #16]
    add x0, x19, #TS_FARENA
    mov x1, #256
    mov x2, #8
    bl _pm_arena_alloc
    mov x23, x0
    cbz x23, Laf_null
    mov x0, x23
    mov w1, #256
    mov x2, x20
    ldr x12, [sp, #0]
    stp x21, x22, [sp, #0]
    str x12, [sp, #16]
    bl _snprintf
    mov x1, x0
    mov x0, x23
    b _pm_ep_24
Laf_null:
    mov x0, #0
    mov x1, #0
    b _pm_ep_24

.p2align 2
l_push_blank:
    mov x1, #0
    mov w2, #0
    mov w3, #0
    mov w4, #PAL_DEF
    mov w5, #PAL_DEF
    mov w6, #0
    b l_push_vl

.p2align 2
l_push_cstr_vl:
    mov x9, x30
    bl _pm_pro_24m
    mov x0, x20
    bl _strlen
    mov x2, x0
    mov x0, x19
    mov x1, x20
    mov w3, w21
    mov w4, w22
    mov w5, #PAL_DEF
    mov w6, #0
    bl l_push_vl
    b _pm_ep_24

.p2align 2
l_build_vlines:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #64
    str xzr, [x19, #TS_VLCNT]
    add x0, x19, #TS_FARENA
    bl _pm_arena_reset
    sub w21, w20, #2
    cmp w21, #16
    mov w9, #16
    csel w21, w9, w21, lo
    mov x0, x19
    bl l_push_blank
    mov x0, x19
    mov x1, #0
    mov w2, #0
    mov w3, #1
    mov w4, #PAL_DIM
    mov w5, #PAL_DEF
    mov w6, #0
    bl l_push_vl
    mov x0, x19
    mov x1, #0
    mov w2, #0
    mov w3, #2
    mov w4, #PAL_DIM
    mov w5, #PAL_DEF
    mov w6, #0
    bl l_push_vl
    mov x0, x19
    mov x1, #0
    mov w2, #0
    mov w3, #11
    mov w4, #PAL_DIM
    mov w5, #PAL_DEF
    mov w6, #0
    bl l_push_vl
    mov x0, x19
    bl l_push_blank
    ldr w9, [x19, #TS_EXPAND]
    cbnz w9, Lbv_exp
    mov x0, x19
    adrp x1, Ls_hdr_more@PAGE
    add x1, x1, Ls_hdr_more@PAGEOFF
    mov w2, #3
    mov w3, #PAL_DIM
    bl l_push_cstr_vl
    b Lbv_onb
Lbv_exp:
    mov x0, x19
    adrp x1, Ls_exp1@PAGE
    add x1, x1, Ls_exp1@PAGEOFF
    mov w2, #3
    mov w3, #PAL_DIM
    bl l_push_cstr_vl
    mov x0, x19
    adrp x1, Ls_exp2@PAGE
    add x1, x1, Ls_exp2@PAGEOFF
    mov w2, #4
    mov w3, #PAL_MUTED
    bl l_push_cstr_vl
    mov x0, x19
    adrp x1, Ls_exp3@PAGE
    add x1, x1, Ls_exp3@PAGEOFF
    mov w2, #3
    mov w3, #PAL_DIM
    bl l_push_cstr_vl
Lbv_onb:
    mov x0, x19
    adrp x1, Ls_hdr_onb@PAGE
    add x1, x1, Ls_hdr_onb@PAGEOFF
    mov w2, #3
    mov w3, #PAL_DIM
    bl l_push_cstr_vl
    ldr x22, [x19, #TS_AGENT]
    cbz x22, Lbv_stream
    ldr x23, [x22, #OFF_AG_MSGS]
    ldr x24, [x22, #OFF_AG_MSG_CNT]
    mov x25, #0
Lbv_mloop:
    cmp x25, x24
    b.hs Lbv_stream
    mov w9, #SZ_PM_MSG
    madd x26, x25, x9, x23
    ldr w27, [x26, #OFF_MSG_ROLE]
    cmp w27, #1
    b.eq Lbv_user
    cmp w27, #2
    b.eq Lbv_asst
    cmp w27, #3
    b.eq Lbv_tool
    b Lbv_mnext
Lbv_user:
    mov x0, x19
    bl l_push_blank
    mov x0, x19
    mov x1, #0
    mov w2, #0
    mov w3, #5
    mov w4, #PAL_TEXT
    mov w5, #PAL_USER_BG
    mov w6, #0
    bl l_push_vl
    str wzr, [sp]
    mov x0, x19
    ldp x1, x2, [x26, #OFF_MSG_TEXT]
    mov w3, w21
    mov w4, #5
    mov w5, #PAL_TEXT
    mov w6, #PAL_USER_BG
    mov w7, #0
    bl l_push_wrapped
    mov x0, x19
    mov x1, #0
    mov w2, #0
    mov w3, #5
    mov w4, #PAL_TEXT
    mov w5, #PAL_USER_BG
    mov w6, #0
    bl l_push_vl
    b Lbv_mnext
Lbv_asst:
    ldp x1, x2, [x26, #OFF_MSG_TEXT]
    ldr x9, [x26, #OFF_MSG_ERRMSG]
    cbnz x2, Lbv_asst_go
    cbnz x9, Lbv_asst_err
    b Lbv_mnext
Lbv_asst_go:
    mov x0, x19
    bl l_push_blank
    mov x0, x19
    ldp x1, x2, [x26, #OFF_MSG_TEXT]
    mov w3, w21
    bl l_push_md_text
Lbv_asst_err:
    ldr x28, [x26, #OFF_MSG_ERRMSG]
    cbz x28, Lbv_mnext
    ldrb w9, [x28]
    cbz w9, Lbv_mnext
    mov x0, x19
    bl l_push_blank
    mov x0, x19
    adrp x1, Ls_errfmt@PAGE
    add x1, x1, Ls_errfmt@PAGEOFF
    mov x2, x28
    mov x3, #0
    mov x4, #0
    bl l_arena_fmt
    cbz x0, Lbv_mnext
    str wzr, [sp]
    mov x2, x1
    mov x1, x0
    mov x0, x19
    mov w3, w21
    mov w4, #10
    mov w5, #PAL_ERR
    mov w6, #PAL_TERR_BG
    mov w7, #PM_ATTR_BOLD
    bl l_push_wrapped
    b Lbv_mnext
Lbv_tool:
    mov x0, x19
    bl l_push_blank
    ldrb w27, [x26, #OFF_MSG_IS_ERR]
    mov w28, #PAL_TOK_BG
    mov w9, #PAL_TERR_BG
    cmp w27, #0
    csel w28, w9, w28, ne
    ldr x2, [x26, #OFF_MSG_TNAME]
    adrp x9, Ls_tool_def@PAGE
    add x9, x9, Ls_tool_def@PAGEOFF
    cmp x2, #0
    csel x2, x2, x9, ne
    adrp x3, Ls_ok@PAGE
    add x3, x3, Ls_ok@PAGEOFF
    adrp x9, Ls_err@PAGE
    add x9, x9, Ls_err@PAGEOFF
    cmp w27, #0
    csel x3, x9, x3, ne
    mov x0, x19
    adrp x1, Ls_thdr@PAGE
    add x1, x1, Ls_thdr@PAGEOFF
    mov x4, #0
    bl l_arena_fmt
    cbz x0, Lbv_tbody
    mov x2, x1
    mov x1, x0
    mov x0, x19
    mov w3, #8
    mov w4, #PAL_TEXT
    mov w5, w28
    mov w6, #PM_ATTR_BOLD
    bl l_push_vl
Lbv_tbody:
    ldp x1, x2, [x26, #OFF_MSG_TEXT]
    cbz x2, Lbv_mnext
    ldr w9, [x19, #TS_EXPAND]
    mov w10, #4
    mov w11, #20
    cmp w9, #0
    csel w10, w11, w10, ne
    str w10, [sp]
    mov w9, #PAL_MUTED
    mov w10, #PAL_ERR
    cmp w27, #0
    csel w5, w10, w9, ne
    mov x0, x19
    mov w3, w21
    mov w4, #9
    mov w6, w28
    mov w7, #0
    bl l_push_wrapped
    cbz w0, Lbv_mnext
    mov x2, x0
    mov x0, x19
    adrp x1, Ls_morel@PAGE
    add x1, x1, Ls_morel@PAGEOFF
    mov x3, #0
    mov x4, #0
    bl l_arena_fmt
    cbz x0, Lbv_mnext
    mov x2, x1
    mov x1, x0
    mov x0, x19
    mov w3, #9
    mov w4, #PAL_DIM
    mov w5, w28
    mov w6, #0
    bl l_push_vl
Lbv_mnext:
    add x25, x25, #1
    b Lbv_mloop
Lbv_stream:
    ldr w9, [x19, #TS_STREAMING]
    cbz w9, Lbv_notice
    ldp x1, x2, [x19, #TS_SBUF]
    cbz x2, Lbv_actool
    mov x0, x19
    bl l_push_blank
    mov x0, x19
    ldp x1, x2, [x19, #TS_SBUF]
    mov w3, w21
    bl l_push_md_text
Lbv_actool:
    ldrb w9, [x19, #TS_ACTOOL]
    cbz w9, Lbv_notice
    mov x0, x19
    bl l_push_blank
    mov x0, x19
    adrp x1, Ls_trun@PAGE
    add x1, x1, Ls_trun@PAGEOFF
    add x2, x19, #TS_ACTOOL
    mov x3, #0
    mov x4, #0
    bl l_arena_fmt
    cbz x0, Lbv_notice
    mov x2, x1
    mov x1, x0
    mov x0, x19
    mov w3, #8
    mov w4, #PAL_TEXT
    mov w5, #PAL_TPEND_BG
    mov w6, #PM_ATTR_BOLD
    bl l_push_vl
Lbv_notice:
    ldr w27, [x19, #TS_NKIND]
    cbz w27, Lbv_done
    ldrb w9, [x19, #TS_NOTICE]
    cbz w9, Lbv_done
    mov x0, x19
    bl l_push_blank
    mov w28, #PAL_TPEND_BG
    mov w26, #PAL_TEXT
    cmp w27, #2
    b.ne Lbv_nc3
    mov w28, #PAL_TOK_BG
    mov w26, #PAL_OK
    b Lbv_nc_emit
Lbv_nc3:
    cmp w27, #3
    b.ne Lbv_nc_emit
    mov w28, #PAL_TERR_BG
    mov w26, #PAL_ERR
Lbv_nc_emit:
    add x0, x19, #TS_NOTICE
    bl _strlen
    mov w9, #12
    str w9, [sp]
    mov x2, x0
    mov x0, x19
    add x1, x19, #TS_NOTICE
    mov w3, w21
    mov w4, #10
    mov w5, w26
    mov w6, w28
    mov w7, #0
    bl l_push_wrapped
Lbv_done:
    b _pm_ep_28

.p2align 2
l_draw_mark_top:
    mov x9, x30
    bl _pm_pro_24m
    mov w22, w20
    ldr w23, [x19, #OFF_SCR_COLS]
    mov x0, x19
    mov w1, #1
    mov w2, w22
    mov w3, #5
    adrp x4, Ls_mk_top@PAGE
    add x4, x4, Ls_mk_top@PAGEOFF
    mov w5, #PAL_MARK_BRD
    mov w6, #PAL_DEF
    mov w7, #0
    bl l_draw_cstr
    subs w3, w23, #9
    b.le Ldmt_d
    mov x0, x19
    mov w1, #8
    mov w2, w22
    adrp x4, Ls_mk_pi@PAGE
    add x4, x4, Ls_mk_pi@PAGEOFF
    mov w5, #PAL_MARK_HI
    mov w6, #PAL_DEF
    mov w7, #PM_ATTR_BOLD
    bl l_draw_cstr
    subs w3, w23, #11
    b.le Ldmt_d
    mov x0, x19
    mov w1, #10
    mov w2, w22
    adrp x4, Ls_mk_asm@PAGE
    add x4, x4, Ls_mk_asm@PAGEOFF
    mov w5, #PAL_MARK_ACC
    mov w6, #PAL_DEF
    mov w7, #PM_ATTR_BOLD
    bl l_draw_cstr
    subs w3, w23, #17
    b.le Ldmt_d
    mov x0, x19
    mov w1, #16
    mov w2, w22
    adrp x4, Ls_ver@PAGE
    add x4, x4, Ls_ver@PAGEOFF
    mov w5, #PAL_DIM
    mov w6, #PAL_DEF
    mov w7, #0
    bl l_draw_cstr
Ldmt_d:
    b _pm_ep_24

.p2align 2
l_draw_mark_mid:
    mov x9, x30
    bl _pm_pro_24m
    mov w22, w20
    ldr w23, [x19, #OFF_SCR_COLS]
    mov x0, x19
    mov w1, #1
    mov w2, w22
    mov w3, #5
    adrp x4, Ls_mk_side@PAGE
    add x4, x4, Ls_mk_side@PAGEOFF
    mov w5, #PAL_MARK_BRD
    mov w6, #PAL_DEF
    mov w7, #0
    bl l_draw_cstr
    mov x0, x19
    mov w1, #3
    mov w2, w22
    mov w3, #1
    adrp x4, Ls_mk_core@PAGE
    add x4, x4, Ls_mk_core@PAGEOFF
    mov w5, #PAL_MARK_ACC
    mov w6, #PAL_DEF
    mov w7, #PM_ATTR_BOLD
    bl l_draw_cstr
    subs w3, w23, #9
    b.le Ldmm_d
    mov x0, x19
    mov w1, #8
    mov w2, w22
    adrp x4, Ls_mk_sub@PAGE
    add x4, x4, Ls_mk_sub@PAGEOFF
    mov w5, #PAL_DIM
    mov w6, #PAL_DEF
    mov w7, #0
    bl l_draw_cstr
Ldmm_d:
    b _pm_ep_24

.p2align 2
l_draw_mark_bot:
    mov x9, x30
    bl _pm_pro_24m
    mov w22, w20
    ldr w23, [x19, #OFF_SCR_COLS]
    mov x0, x19
    mov w1, #1
    mov w2, w22
    mov w3, #5
    adrp x4, Ls_mk_bot@PAGE
    add x4, x4, Ls_mk_bot@PAGEOFF
    mov w5, #PAL_MARK_BRD
    mov w6, #PAL_DEF
    mov w7, #0
    bl l_draw_cstr
    subs w3, w23, #9
    b.le Ldmb_d
    mov x0, x19
    mov w1, #8
    mov w2, w22
    adrp x4, Ls_hdr_hints@PAGE
    add x4, x4, Ls_hdr_hints@PAGEOFF
    mov w5, #PAL_MUTED
    mov w6, #PAL_DEF
    mov w7, #0
    bl l_draw_cstr
Ldmb_d:
    b _pm_ep_24

.p2align 2
l_render_state:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #432
    ldr x20, [x19, #TS_SCR]
    mov w0, #PAL_DEF
    bl l_pal
    mov w1, w0
    mov x0, x20
    bl _pm_tui_clear
    ldp w21, w22, [x20, #OFF_SCR_COLS]
    sub w23, w22, #5
    cmp w22, #6
    mov w9, #1
    csel w23, w23, w9, hs
    str wzr, [sp, #396]
    ldr w9, [x19, #TS_PICK_ON]
    cbz w9, Lrs_bld
    cmp w9, #5
    b.hs Lrs_bld
    cmp w22, #12
    b.lo Lrs_bld
    sub w10, w22, #7
    cmp w10, #12
    mov w11, #12
    csel w10, w11, w10, hi
    str w10, [sp, #396]
    sub w23, w23, w10
Lrs_bld:
    mov x0, x19
    mov w1, w21
    bl l_build_vlines
    ldr x24, [x19, #TS_VLCNT]
    mov x25, #0
    cmp x24, x23
    b.ls Lrs_sc0
    sub x9, x24, x23
    ldr w10, [x19, #TS_SCROLL]
    cmp x10, x9
    csel x10, x9, x10, hi
    str w10, [x19, #TS_SCROLL]
    sub x25, x9, x10
    b Lrs_vloop_init
Lrs_sc0:
    str wzr, [x19, #TS_SCROLL]
Lrs_vloop_init:
    mov w26, #0
    ldr x27, [x19, #TS_VLPTR]
Lrs_vloop:
    cmp w26, w23
    b.hs Lrs_editor
    add x9, x25, x26
    cmp x9, x24
    b.hs Lrs_editor
    add x28, x27, x9, lsl #5
    ldr w9, [x28, #VL_KIND]
    cbz w9, Lrs_vnext
    cmp w9, #1
    b.eq Lrs_k1
    cmp w9, #2
    b.eq Lrs_k2
    cmp w9, #11
    b.eq Lrs_k11
    cmp w9, #6
    b.eq Lrs_k6
    cmp w9, #7
    b.eq Lrs_k7
    ldr w0, [x28, #VL_BG]
    cbz w0, Lrs_ktxt
    bl l_pal
    mov w2, w0
    mov x0, x20
    mov w1, w26
    bl _pm_tui_fill_row
Lrs_ktxt:
    ldr w5, [x28, #VL_LEN]
    cbz w5, Lrs_vnext
    ldr w9, [x28, #VL_ATTR]
    str w9, [sp]
    mov x0, x20
    mov w1, #1
    mov w2, w26
    sub w3, w21, #2
    ldr x4, [x28, #VL_TEXT]
    ldr w6, [x28, #VL_FG]
    ldr w7, [x28, #VL_BG]
    bl l_draw_t
    b Lrs_vnext
Lrs_k1:
    mov x0, x20
    mov w1, w26
    bl l_draw_mark_top
    b Lrs_vnext
Lrs_k2:
    mov x0, x20
    mov w1, w26
    bl l_draw_mark_mid
    b Lrs_vnext
Lrs_k11:
    mov x0, x20
    mov w1, w26
    bl l_draw_mark_bot
    b Lrs_vnext
Lrs_k6:
    mov w0, #PAL_DEF
    bl l_pal
    mov w7, w0
    mov x0, x20
    mov w1, #1
    mov w2, w26
    sub w3, w21, #2
    ldr x4, [x28, #VL_TEXT]
    ldr w5, [x28, #VL_LEN]
    mov w6, #0
    bl _pm_tui_draw_markdown_line
    b Lrs_vnext
Lrs_k7:
    mov w0, #PAL_DEF
    bl l_pal
    mov w7, w0
    mov x0, x20
    mov w1, #1
    mov w2, w26
    sub w3, w21, #2
    ldr x4, [x28, #VL_TEXT]
    ldr w5, [x28, #VL_LEN]
    mov w6, #1
    bl _pm_tui_draw_markdown_line
Lrs_vnext:
    add w26, w26, #1
    b Lrs_vloop
Lrs_editor:
    ldr w4, [sp, #396]
    cbz w4, Lrs_ed_go
    mov x0, x19
    mov x1, x20
    mov w2, w21
    mov w3, w23
    bl l_draw_picker
Lrs_ed_go:
    cmp w22, #5
    b.lo Lrs_emit
    mov w0, #PAL_BACCENT
    ldr x9, [x19, #TS_INLEN]
    cbz x9, Lrs_rcol
    ldrb w10, [x19, #TS_INBUF]
    cmp w10, #0x21
    mov w11, #PAL_BORDER
    csel w0, w11, w0, eq
Lrs_rcol:
    bl l_pal
    mov w24, w0
    mov w0, #PAL_DEF
    bl l_pal
    mov w25, w0
    sub w26, w22, #5
    mov x0, x20
    mov w1, w26
    mov w2, w24
    mov w3, w25
    bl _pm_tui_draw_hline
    ldr w9, [x19, #TS_STREAMING]
    cbz w9, Lrs_top_sc
    ldr w9, [x19, #TS_SPIN]
    and w9, w9, #7
    adrp x10, Ls_spin@PAGE
    add x10, x10, Ls_spin@PAGEOFF
    add x10, x10, w9, uxtw #2
    str x10, [sp]
    add x0, sp, #32
    mov w1, #96
    adrp x2, Ls_work@PAGE
    add x2, x2, Ls_work@PAGEOFF
    bl _snprintf
    mov x0, x20
    mov w1, #2
    mov w2, w26
    sub w3, w21, #4
    add x4, sp, #32
    mov w5, #PAL_ACCENT
    mov w6, #PAL_DEF
    mov w7, #0
    bl l_draw_cstr
    b Lrs_input
Lrs_top_sc:
    ldr w9, [x19, #TS_SCROLL]
    cbz w9, Lrs_top_sl
    mov x0, x20
    mov w1, #2
    mov w2, w26
    sub w3, w21, #4
    adrp x4, Ls_scrolled@PAGE
    add x4, x4, Ls_scrolled@PAGEOFF
    mov w5, #PAL_MUTED
    mov w6, #PAL_DEF
    mov w7, #0
    bl l_draw_cstr
    b Lrs_input
Lrs_top_sl:
    ldr w9, [x19, #TS_PICK_ON]
    cmp w9, #5
    b.lo Lrs_top_sl2
    ldr x10, [x19, #TS_LOGIN_PTR]
    cbz x10, Lrs_input
    mov x0, x20
    mov w1, #2
    mov w2, w26
    sub w3, w21, #4
    add x4, x10, #TL_PROMPT
    mov w5, #PAL_ACCENT
    mov w6, #PAL_DEF
    mov w7, #PM_ATTR_BOLD
    bl l_draw_cstr
    b Lrs_input
Lrs_top_sl2:
    ldr x9, [x19, #TS_INLEN]
    cbz x9, Lrs_input
    ldrb w10, [x19, #TS_INBUF]
    cmp w10, #0x2f
    b.ne Lrs_input
    mov x0, x20
    mov w1, #2
    mov w2, w26
    sub w3, w21, #4
    adrp x4, Ls_slhint@PAGE
    add x4, x4, Ls_slhint@PAGEOFF
    mov w5, #PAL_DIM
    mov w6, #PAL_DEF
    mov w7, #0
    bl l_draw_cstr
Lrs_input:
    sub w26, w22, #4
    ldr x27, [x19, #TS_INLEN]
    ldr x28, [x19, #TS_CURPOS]
    sub w9, w21, #3
    cmp w9, #4
    mov w10, #4
    csel w9, w10, w9, lo
    mov x10, #0
    cmp x28, x9
    b.lo Lrs_in_draw
    sub x10, x28, x9
    add x10, x10, #1
Lrs_in_draw:
    str x10, [sp, #16]
    ldr w9, [x19, #TS_PICK_ON]
    cmp w9, #5
    b.lo Lrs_in_plain
    ldr x11, [x19, #TS_LOGIN_PTR]
    cbz x11, Lrs_in_plain
    ldr w9, [x11, #TL_MASK]
    cbz w9, Lrs_in_plain
    cmp x27, x10
    b.ls Lrs_cur_masked
    sub x12, x27, x10
    sub w13, w21, #2
    uxtw x13, w13
    cmp x12, x13
    csel x12, x13, x12, hi
    str x12, [sp, #24]
    mov w0, #PAL_TEXT
    bl l_pal
    str w0, [sp, #32]
    mov w0, #PAL_DEF
    bl l_pal
    str w0, [sp, #36]
    mov w14, #0
Lrs_mask_l:
    ldr x12, [sp, #24]
    cmp w14, w12
    b.hs Lrs_cur_masked
    str w14, [sp, #40]
    mov x0, x20
    add w1, w14, #1
    mov w2, w26
    mov w3, #0x2a
    ldr w4, [sp, #32]
    ldr w5, [sp, #36]
    mov w6, #0
    bl _pm_tui_put_cell
    ldr w14, [sp, #40]
    add w14, w14, #1
    b Lrs_mask_l
Lrs_cur_masked:
    ldr x10, [sp, #16]
    sub x11, x28, x10
    add w1, w11, #1
    cmp w1, w21
    b.hs Lrs_botrule
    mov w3, #0x20
    cmp x28, x27
    mov w9, #0x2a
    csel w3, w9, w3, lo
    b Lrs_cur_put
Lrs_in_plain:
    cmp x27, x10
    b.ls Lrs_cur
    sub x5, x27, x10
    str wzr, [sp]
    mov x0, x20
    mov w1, #1
    mov w2, w26
    sub w3, w21, #2
    add x4, x19, #TS_INBUF
    add x4, x4, x10
    mov w6, #PAL_TEXT
    mov w7, #PAL_DEF
    bl l_draw_t
Lrs_cur:
    ldr x10, [sp, #16]
    sub x11, x28, x10
    add w1, w11, #1
    cmp w1, w21
    b.hs Lrs_botrule
    mov w3, #0x20
    cmp x28, x27
    b.hs Lrs_cur_put
    add x12, x19, #TS_INBUF
    ldrb w3, [x12, x28]
Lrs_cur_put:
    str w1, [sp, #24]
    str w3, [sp, #28]
    mov w0, #PAL_TEXT
    bl l_pal
    mov w4, w0
    mov w0, #PAL_DEF
    bl l_pal
    mov w5, w0
    mov x0, x20
    ldr w1, [sp, #24]
    mov w2, w26
    ldr w3, [sp, #28]
    mov w6, #PM_ATTR_REVERSE
    bl _pm_tui_put_cell
Lrs_botrule:
    sub w26, w22, #3
    mov x0, x20
    mov w1, w26
    mov w2, w24
    mov w3, w25
    bl _pm_tui_draw_hline
    sub w26, w22, #2
    mov x0, x20
    mov w1, #0
    mov w2, w26
    mov w3, w21
    add x4, x19, #TS_CWD_DISP
    mov w5, #PAL_DIM
    mov w6, #PAL_DEF
    mov w7, #0
    bl l_draw_cstr
    sub w26, w22, #1
    ldr x9, [x19, #TS_CTRLC_MS]
    cbz x9, Lrs_stats
    bl _pm_now_ms
    ldr x9, [x19, #TS_CTRLC_MS]
    sub x0, x0, x9
    cmp x0, #1500
    b.hs Lrs_clr_cc
    mov x0, x20
    mov w1, #0
    mov w2, w26
    mov w3, w21
    adrp x4, Ls_cc2@PAGE
    add x4, x4, Ls_cc2@PAGEOFF
    mov w5, #PAL_WARN
    mov w6, #PAL_DEF
    mov w7, #0
    bl l_draw_cstr
    mov w27, #27
    b Lrs_right_foot
Lrs_clr_cc:
    str xzr, [x19, #TS_CTRLC_MS]
Lrs_stats:
    ldr x9, [x19, #TS_AGENT]
    mov x0, #0
    cbz x9, Lrs_pct
    ldr x0, [x9, #OFF_AG_MSGS]
    ldr x1, [x9, #OFF_AG_MSG_CNT]
    bl _pm_estimate_context_tokens
Lrs_pct:
    ldr w10, [x19, #(TS_PCFG + OFF_PCFG_CTXW)]
    cbnz w10, Lrs_pct_go
    movz w10, #0x0d40
    movk w10, #0x0003, lsl #16
Lrs_pct_go:
    str w10, [sp, #392]
    mov w9, #1000
    mul x0, x0, x9
    uxtw x10, w10
    udiv x0, x0, x10
    cmp x0, #1000
    mov w9, #1000
    csel x0, x9, x0, hi
    mov w9, #10
    udiv x10, x0, x9
    msub x11, x10, x9, x0
    stp x10, x11, [sp, #352]
    add x0, sp, #368
    ldr w1, [sp, #392]
    bl l_fmt_ctxw
    ldp x10, x11, [sp, #352]
    add x15, sp, #368
    ldp x12, x13, [x19, #TS_INTOK]
    orr x14, x12, x13
    cbz x14, Lrs_st_noio
    stp x12, x13, [sp, #0]
    stp x10, x11, [sp, #16]
    str x15, [sp, #32]
    add x0, sp, #48
    mov w1, #128
    adrp x2, Ls_st_io@PAGE
    add x2, x2, Ls_st_io@PAGEOFF
    bl _snprintf
    b Lrs_st_draw
Lrs_st_noio:
    stp x10, x11, [sp, #0]
    str x15, [sp, #16]
    add x0, sp, #48
    mov w1, #128
    adrp x2, Ls_st_0@PAGE
    add x2, x2, Ls_st_0@PAGEOFF
    bl _snprintf
Lrs_st_draw:
    mov w27, w0
    mov x0, x20
    mov w1, #0
    mov w2, w26
    mov w3, w21
    add x4, sp, #48
    mov w5, #PAL_DIM
    mov w6, #PAL_DEF
    mov w7, #0
    bl l_draw_cstr
Lrs_right_foot:
    mov x0, x19
    add x1, sp, #176
    add x2, sp, #184
    bl l_resolve_pm
    ldp x9, x10, [sp, #176]
    stp x9, x10, [sp, #0]
    add x0, sp, #192
    mov w1, #160
    adrp x2, Ls_pmfmt@PAGE
    add x2, x2, Ls_pmfmt@PAGEOFF
    bl _snprintf
    mov w28, w0
    add w9, w27, w28
    add w9, w9, #2
    cmp w9, w21
    b.hi Lrs_emit
    sub w1, w21, w28
    mov x0, x20
    mov w2, w26
    mov w3, w28
    add x4, sp, #192
    mov w5, #PAL_DIM
    mov w6, #PAL_DEF
    mov w7, #0
    bl l_draw_cstr
Lrs_emit:
    mov x0, x20
    bl _pm_tui_diff_and_emit
    cbz x0, Lrs_ret
    mov x2, x0
    mov w0, #1
    ldr x1, [x20, #(OFF_SCR_OUTBUF + OFF_BUF_DATA)]
    bl _pm_write_all
Lrs_ret:
    b _pm_ep_28

.p2align 2
l_tui_on_agent_ev:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #32
    mov x20, x21
    ldr w21, [x19, #OFF_EV_TYPE]
    cmp w21, #4
    b.eq Ltae_mstart
    cmp w21, #5
    b.eq Ltae_mupd
    cmp w21, #6
    b.eq Ltae_mend
    cmp w21, #7
    b.eq Ltae_tstart
    cmp w21, #9
    b.eq Ltae_tend
    b Ltae_poll
Ltae_mstart:
    add x0, x20, #TS_SBUF
    bl _pm_buf_clear
    b Ltae_draw
Ltae_mupd:
    ldr x22, [x19, #OFF_EV_MSG]
    cbz x22, Ltae_draw
    add x0, x20, #TS_SBUF
    bl _pm_buf_clear
    ldp x1, x2, [x22, #OFF_MSG_TEXT]
    cbz x1, Ltae_draw
    cbz x2, Ltae_draw
    add x0, x20, #TS_SBUF
    bl _pm_buf_append
    b Ltae_draw
Ltae_mend:
    add x0, x20, #TS_SBUF
    bl _pm_buf_clear
    ldr x9, [x19, #OFF_EV_MSG]
    cbz x9, Ltae_draw
    ldr w10, [x9, #OFF_MSG_ROLE]
    cmp w10, #2
    b.ne Ltae_draw
    ldp x11, x12, [x9, #(OFF_MSG_USAGE + OFF_USG_IN)]
    ldp x13, x14, [x20, #TS_INTOK]
    add x13, x13, x11
    add x14, x14, x12
    stp x13, x14, [x20, #TS_INTOK]
    b Ltae_draw
Ltae_tstart:
    ldr x1, [x19, #OFF_EV_TNAME]
    cbz x1, Ltae_draw
    add x0, x20, #TS_ACTOOL
    mov w2, #63
    bl _strncpy
    strb wzr, [x20, #(TS_ACTOOL + 63)]
    b Ltae_draw
Ltae_tend:
    strb wzr, [x20, #TS_ACTOOL]
Ltae_draw:
    ldr w9, [x20, #TS_SPIN]
    add w9, w9, #1
    str w9, [x20, #TS_SPIN]
    mov x0, x20
    bl l_render_state
Ltae_poll:
    mov w9, #SYS_POLLIN
    str wzr, [sp, #0]
    str w9, [sp, #4]
    mov x0, sp
    mov w1, #1
    mov w2, #0
    bl _poll
    cmp w0, #0
    b.le Ltae_ret
    mov w0, #0
    add x1, sp, #16
    mov w2, #8
    bl _read
    cmp x0, #0
    b.le Ltae_ret
    ldrb w9, [sp, #16]
    cmp w9, #3
    ccmp w9, #27, #4, ne
    b.ne Ltae_ret
    ldr x0, [x20, #TS_AGENT]
    bl _pm_agent_abort
Ltae_ret:
    b _pm_ep_22

.p2align 2
l_set_notice:
    mov x9, x30
    bl _pm_pro_22m
    str w20, [x19, #TS_NKIND]
    add x0, x19, #TS_NOTICE
    mov x1, x21
    mov w2, #511
    bl _strncpy
    strb wzr, [x19, #(TS_NOTICE + 511)]
    b _pm_ep_22

.p2align 2
l_handle_submit:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #1088
    ldr x20, [x19, #TS_INLEN]
    add x21, x19, #TS_INBUF
    strb wzr, [x21, x20]
    cbz x20, Lhs_done
    add x22, sp, #48
    mov x0, x22
    mov x1, x21
    add x2, x20, #1
    bl _memcpy
    add x0, x19, #TS_LASTP
    mov x1, x22
    add x2, x20, #1
    bl _memcpy
    stp xzr, xzr, [x19, #TS_INLEN]
    str wzr, [x19, #TS_SCROLL]
    str xzr, [x19, #TS_CTRLC_MS]
    str wzr, [x19, #TS_NKIND]
    ldrb w9, [x22]
    cmp w9, #0x2f
    b.eq Lhs_slash
    cmp w9, #0x21
    b.eq Lhs_bash
    mov w9, #1
    str w9, [x19, #TS_STREAMING]
    mov x0, x19
    bl l_render_state
    ldr x0, [x19, #TS_AGENT]
    mov x1, x22
    bl _pm_agent_prompt_text
    str wzr, [x19, #TS_STREAMING]
    strb wzr, [x19, #TS_ACTOOL]
    add x0, x19, #TS_SBUF
    bl _pm_buf_clear
    b Lhs_done
Lhs_bash:
    add x23, x22, #1
    ldrb w9, [x23]
    cbz w9, Lhs_done
    sub sp, sp, #144
    mov x8, sp
    add x0, x19, #TS_RAW_CWD
    mov x1, x23
    fmov d0, #15.0
    mov x2, #0
    mov x3, #0
    bl _pm_exec_bash
    ldrb w24, [sp, #OFF_TRES_IS_ERR]
    mov w25, #2
    mov w9, #3
    cmp w24, #0
    csel w25, w9, w25, ne
    ldr x26, [sp, #OFF_TRES_TEXT]
    adrp x9, Ls_ok@PAGE
    add x9, x9, Ls_ok@PAGEOFF
    cmp x26, #0
    csel x26, x26, x9, ne
    mov x0, x19
    mov w1, w25
    mov x2, x26
    bl l_set_notice
    mov x0, sp
    bl _pm_tool_result_free
    add sp, sp, #144
    b Lhs_done
Lhs_slash:
    mov x0, x22
    adrp x1, Ls_cmd_quit@PAGE
    add x1, x1, Ls_cmd_quit@PAGEOFF
    bl _strcmp
    cbz w0, Lhs_quit
    mov x0, x22
    adrp x1, Ls_cmd_exit@PAGE
    add x1, x1, Ls_cmd_exit@PAGEOFF
    bl _strcmp
    cbz w0, Lhs_quit
    mov x0, x22
    adrp x1, Ls_cmd_clear@PAGE
    add x1, x1, Ls_cmd_clear@PAGEOFF
    bl _strcmp
    cbz w0, Lhs_clear
    mov x0, x22
    adrp x1, Ls_cmd_help@PAGE
    add x1, x1, Ls_cmd_help@PAGEOFF
    bl _strcmp
    cbz w0, Lhs_help
    mov x0, x22
    adrp x1, Ls_cmd_set@PAGE
    add x1, x1, Ls_cmd_set@PAGEOFF
    bl _strcmp
    cbz w0, Lhs_settings
    mov x0, x22
    adrp x1, Ls_cmd_comp@PAGE
    add x1, x1, Ls_cmd_comp@PAGEOFF
    bl _strcmp
    cbz w0, Lhs_compact
    mov x0, x22
    adrp x1, Ls_cmd_mod0@PAGE
    add x1, x1, Ls_cmd_mod0@PAGEOFF
    bl _strcmp
    cbz w0, Lhs_mod_pick
    mov x0, x22
    adrp x1, Ls_cmd_mod@PAGE
    add x1, x1, Ls_cmd_mod@PAGEOFF
    mov w2, #7
    bl _strncmp
    cbz w0, Lhs_model
    mov x0, x22
    adrp x1, Ls_cmd_prov@PAGE
    add x1, x1, Ls_cmd_prov@PAGEOFF
    mov w2, #10
    bl _strncmp
    cbz w0, Lhs_prov
    mov x0, x22
    adrp x1, Ls_cmd_sub@PAGE
    add x1, x1, Ls_cmd_sub@PAGEOFF
    mov w2, #10
    bl _strncmp
    cbz w0, Lhs_sub
    mov x0, x22
    adrp x1, Ls_cmd_login0@PAGE
    add x1, x1, Ls_cmd_login0@PAGEOFF
    bl _strcmp
    cbz w0, Lhs_login_pick
    mov x0, x22
    adrp x1, Ls_cmd_login@PAGE
    add x1, x1, Ls_cmd_login@PAGEOFF
    mov w2, #7
    bl _strncmp
    cbz w0, Lhs_login_arg
    mov x0, x22
    adrp x1, Ls_cmd_logout@PAGE
    add x1, x1, Ls_cmd_logout@PAGEOFF
    bl _strcmp
    cbz w0, Lhs_logout_pick
    mov x0, x22
    adrp x1, Ls_trust@PAGE
    add x1, x1, Ls_trust@PAGEOFF
    mov w2, #17
    bl _strncmp
    cbnz w0, Lhs_native
    add x0, x22, #17
    bl _pm_extension_load
    adrp x2, Ls_loaded@PAGE
    add x2, x2, Ls_loaded@PAGEOFF
    cbz w0, Lhs_native_notice
    adrp x2, Ls_load_failed@PAGE
    add x2, x2, Ls_load_failed@PAGEOFF
    b Lhs_native_notice
Lhs_native:
    mov x0, x22
    bl _pm_extension_dispatch
    cbz x0, Lhs_unknown
    mov x2, x0
Lhs_native_notice:
    mov x0, x19
    mov w1, #1
    bl l_set_notice
    b Lhs_done
Lhs_unknown:
    mov x0, x19
    mov w1, #1
    adrp x2, Ls_unkcmd@PAGE
    add x2, x2, Ls_unkcmd@PAGEOFF
    bl l_set_notice
    b Lhs_done
Lhs_login_pick:
    mov x0, x19
    mov x1, #0
    bl l_login_open
    b Lhs_done
Lhs_login_arg:
    add x23, x22, #7
Lhs_lga_ws:
    ldrb w9, [x23]
    cmp w9, #0x20
    b.ne Lhs_lga_go
    add x23, x23, #1
    b Lhs_lga_ws
Lhs_lga_go:
    ldrb w9, [x23]
    cbz w9, Lhs_login_pick
    mov x0, x23
    mov x1, #0
    bl _pm_auth_provider_find
    tbnz w0, #31, Lhs_lga_filt
    mov w1, w0
    mov x0, x19
    bl l_login_start_prov
    b Lhs_done
Lhs_lga_filt:
    mov x0, x19
    mov x1, x23
    bl l_login_open
    b Lhs_done
Lhs_logout_pick:
    mov x0, x19
    bl l_logout_open
    b Lhs_done
Lhs_quit:
    mov w9, #1
    str w9, [x19, #TS_QUIT]
    b Lhs_done
Lhs_clear:
    ldr x0, [x19, #TS_AGENT]
    bl _pm_agent_reset
    stp xzr, xzr, [x19, #TS_INTOK]
    str wzr, [x19, #TS_NKIND]
    b Lhs_done
Lhs_help:
    mov x0, x19
    mov w1, #1
    adrp x2, Ls_helptxt@PAGE
    add x2, x2, Ls_helptxt@PAGEOFF
    bl l_set_notice
    b Lhs_done
Lhs_settings:
    mov x0, x19
    add x1, sp, #16
    add x2, sp, #24
    bl l_resolve_pm
    ldp x9, x10, [sp, #16]
    ldr x11, [x19, #(TS_PCFG + OFF_PCFG_URL)]
    adrp x12, Ls_def@PAGE
    add x12, x12, Ls_def@PAGEOFF
    cmp x11, #0
    csel x11, x11, x12, ne
    stp x9, x10, [sp, #0]
    str x11, [sp, #16]
    add x0, x19, #TS_NOTICE
    mov w1, #511
    adrp x2, Ls_setfmt@PAGE
    add x2, x2, Ls_setfmt@PAGEOFF
    bl _snprintf
    mov w9, #1
    str w9, [x19, #TS_NKIND]
    b Lhs_done
Lhs_compact:
    ldr x9, [x19, #TS_AGENT]
    ldr x0, [x9, #OFF_AG_MSGS]
    ldr x1, [x9, #OFF_AG_MSG_CNT]
    str x1, [sp, #16]
    bl _pm_estimate_context_tokens
    ldr x9, [sp, #16]
    stp x9, x0, [sp, #0]
    add x0, x19, #TS_NOTICE
    mov w1, #511
    adrp x2, Ls_compfmt@PAGE
    add x2, x2, Ls_compfmt@PAGEOFF
    bl _snprintf
    mov w9, #1
    str w9, [x19, #TS_NKIND]
    b Lhs_done
Lhs_mod_pick:
    mov x0, x19
    mov x1, #0
    bl l_picker_open
    b Lhs_done
Lhs_model:
    add x23, x22, #7
Lhs_mod_ws:
    ldrb w9, [x23]
    cmp w9, #0x20
    b.ne Lhs_mod_go
    add x23, x23, #1
    b Lhs_mod_ws
Lhs_mod_go:
    ldrb w9, [x23]
    cbz w9, Lhs_mod_pick
    ldr x24, [x19, #TS_CAT]
    cbnz x24, Lhs_mod_lu
    bl _pm_catalog_global
    mov x24, x0
    str x24, [x19, #TS_CAT]
Lhs_mod_lu:
    mov x0, x24
    mov x1, #0
    mov x2, x23
    bl _pm_catalog_find
    cbnz x0, Lhs_mod_apply
    mov x0, x24
    ldr x1, [x19, #(TS_PCFG + OFF_PCFG_PNAME)]
    mov x2, x23
    bl _pm_catalog_find
    cbnz x0, Lhs_mod_apply
    mov x0, x19
    mov x1, x23
    bl l_picker_open
    ldr w9, [x19, #TS_PICK_CNT]
    cbz w9, Lhs_mod_manual
    cmp w9, #1
    b.ne Lhs_done
    str wzr, [x19, #TS_PICK_ON]
    ldrh w10, [x19, #TS_PICK_IDX]
    ldr x11, [x24, #OFF_CAT_ENT]
    mov w12, #SZ_PM_ME
    madd x0, x10, x12, x11
Lhs_mod_apply:
    mov x1, x0
    mov x0, x19
    bl l_apply_entry
    b Lhs_done
Lhs_mod_manual:
    str wzr, [x19, #TS_PICK_ON]
    add x0, x19, #TS_MODBUF
    mov x1, x23
    mov w2, #127
    bl _strncpy
    strb wzr, [x19, #(TS_MODBUF + 127)]
    add x9, x19, #TS_MODBUF
    str x9, [x19, #(TS_PCFG + OFF_PCFG_MODEL)]
    str x9, [sp, #0]
    add x0, x19, #TS_NOTICE
    mov w1, #511
    adrp x2, Ls_modset@PAGE
    add x2, x2, Ls_modset@PAGEOFF
    bl _snprintf
    mov w9, #2
    str w9, [x19, #TS_NKIND]
    b Lhs_done
Lhs_prov:
    add x23, x22, #10
Lhs_pr_ws:
    ldrb w9, [x23]
    cmp w9, #0x20
    b.ne Lhs_pr_go
    add x23, x23, #1
    b Lhs_pr_ws
Lhs_pr_go:
    ldrb w9, [x23]
    cbz w9, Lhs_settings
    ldr x24, [x19, #TS_CAT]
    cbnz x24, Lhs_pr_lu
    bl _pm_catalog_global
    mov x24, x0
    str x24, [x19, #TS_CAT]
Lhs_pr_lu:
    mov x0, x24
    mov x1, x23
    mov x2, #0
    bl _pm_catalog_find
    cbnz x0, Lhs_mod_apply
    mov x0, x23
    adrp x1, Ls_anth@PAGE
    add x1, x1, Ls_anth@PAGEOFF
    bl _strcmp
    cbnz w0, Lhs_p_oai
    mov w9, #1
    str w9, [x19, #(TS_PCFG + OFF_PCFG_KIND)]
    b Lhs_p_ok
Lhs_p_oai:
    mov w9, #2
    str w9, [x19, #(TS_PCFG + OFF_PCFG_KIND)]
Lhs_p_ok:
    str x23, [sp, #0]
    add x0, x19, #TS_NOTICE
    mov w1, #511
    adrp x2, Ls_provset@PAGE
    add x2, x2, Ls_provset@PAGEOFF
    bl _snprintf
    mov w9, #2
    str w9, [x19, #TS_NKIND]
    b Lhs_done
Lhs_sub:
    mov x23, #16
    ldrb w9, [x22, #10]
    cmp w9, #0x20
    b.ne Lhs_sub_run
    add x0, x22, #11
    bl _atol
    cmp x0, #1
    mov w9, #1
    csel x0, x9, x0, lt
    cmp x0, #2048
    mov w9, #2048
    csel x23, x9, x0, gt
Lhs_sub_run:
    str xzr, [sp, #32]
    ldr x0, [x19, #TS_POOL]
    add x1, x19, #TS_RAW_CWD
    adrp x2, Ls_subw@PAGE
    add x2, x2, Ls_subw@PAGEOFF
    mov x3, x23
    adrp x4, _pm_default_mock_stream@GOTPAGE
    ldr x4, [x4, _pm_default_mock_stream@GOTPAGEOFF]
    add x5, sp, #32
    bl _pm_subagent_run_demo
    str w0, [x19, #TS_SUBDONE]
    ldr x9, [sp, #32]
    str x9, [x19, #TS_SUBMS]
    stp x0, x23, [sp, #0]
    str x9, [sp, #16]
    add x0, x19, #TS_NOTICE
    mov w1, #511
    adrp x2, Ls_subfmt@PAGE
    add x2, x2, Ls_subfmt@PAGEOFF
    bl _snprintf
    mov w9, #2
    str w9, [x19, #TS_NKIND]
Lhs_done:
    b _pm_ep_26

.p2align 2
l_handle_byte:
    mov x9, x30
    bl _pm_pro_22m
    ldr w21, [x19, #TS_ESCST]
    cbnz w21, Lhb_esc
    ldr w9, [x19, #TS_LASTCR]
    str wzr, [x19, #TS_LASTCR]
    cbz w9, Lhb_norm
    cmp w20, #0x0a
    b.eq Lhb_ret
Lhb_norm:
    ldr w9, [x19, #TS_PICK_ON]
    cbz w9, Lhb_norm_ed
    cmp w9, #5
    b.lo Lhb_pick_key
Lhb_norm_ed:
    cmp w20, #0x1b
    b.eq Lhb_got_esc
    cmp w20, #0x03
    b.eq Lhb_ctrlc
    cmp w20, #0x04
    b.eq Lhb_ctrld
    cmp w20, #0x0f
    b.eq Lhb_ctrlo
    cmp w20, #0x01
    b.eq Lhb_home
    cmp w20, #0x05
    b.eq Lhb_end
    cmp w20, #0x0b
    b.eq Lhb_ctrlk
    cmp w20, #0x15
    b.eq Lhb_ctrlu
    cmp w20, #0x17
    b.eq Lhb_ctrlw
    cmp w20, #0x0c
    b.eq Lhb_ctrll
    cmp w20, #0x7f
    ccmp w20, #0x08, #4, ne
    b.eq Lhb_bs
    cmp w20, #0x0d
    b.eq Lhb_cr
    cmp w20, #0x0a
    b.eq Lhb_enter
    cmp w20, #0x20
    b.lo Lhb_ret
    str xzr, [x19, #TS_CTRLC_MS]
    ldp x9, x10, [x19, #TS_INLEN]
    cmp x9, #1020
    b.hs Lhb_ret
    add x11, x19, #TS_INBUF
    cmp x10, x9
    b.hs Lhb_ins_put
    mov x12, x9
Lhb_sh_r:
    sub x13, x12, #1
    ldrb w14, [x11, x13]
    strb w14, [x11, x12]
    mov x12, x13
    cmp x12, x10
    b.hi Lhb_sh_r
Lhb_ins_put:
    strb w20, [x11, x10]
    add x9, x9, #1
    add x10, x10, #1
    stp x9, x10, [x19, #TS_INLEN]
    b Lhb_ret
Lhb_pick_key:
    cmp w20, #0x1b
    b.eq Lhb_got_esc
    cmp w20, #0x03
    b.eq Lhb_pk_close
    cmp w20, #0x10
    b.eq Lhb_pk_up
    cmp w20, #0x0e
    b.eq Lhb_pk_dn
    cmp w20, #0x0d
    b.eq Lhb_pk_cr
    cmp w20, #0x0a
    b.eq Lhb_pk_ent
    cmp w20, #0x7f
    ccmp w20, #0x08, #4, ne
    b.eq Lhb_pk_bs
    cmp w20, #0x20
    b.lo Lhb_ret
    ldr w9, [x19, #TS_PICK_QLEN]
    cmp w9, #62
    b.hs Lhb_ret
    add x10, x19, #TS_PICK_Q
    strb w20, [x10, w9, uxtw]
    add w9, w9, #1
    strb wzr, [x10, w9, uxtw]
    str w9, [x19, #TS_PICK_QLEN]
    mov x0, x19
    ldr w10, [x19, #TS_PICK_ON]
    cmp w10, #1
    b.eq Lhb_pk_rm
    bl l_login_refilter
    b Lhb_ret
Lhb_pk_rm:
    bl l_picker_refilter
    b Lhb_ret
Lhb_pk_bs:
    ldr w9, [x19, #TS_PICK_QLEN]
    cbz w9, Lhb_ret
    sub w9, w9, #1
    add x10, x19, #TS_PICK_Q
    strb wzr, [x10, w9, uxtw]
    str w9, [x19, #TS_PICK_QLEN]
    mov x0, x19
    ldr w10, [x19, #TS_PICK_ON]
    cmp w10, #1
    b.eq Lhb_pk_rm
    bl l_login_refilter
    b Lhb_ret
Lhb_pk_up:
    ldr w9, [x19, #TS_PICK_SEL]
    cbz w9, Lhb_ret
    sub w9, w9, #1
    str w9, [x19, #TS_PICK_SEL]
    b Lhb_ret
Lhb_pk_dn:
    ldr w9, [x19, #TS_PICK_SEL]
    ldr w10, [x19, #TS_PICK_CNT]
    add w11, w9, #1
    cmp w11, w10
    b.hs Lhb_ret
    str w11, [x19, #TS_PICK_SEL]
    b Lhb_ret
Lhb_pk_cr:
    mov w9, #1
    str w9, [x19, #TS_LASTCR]
Lhb_pk_ent:
    ldr w21, [x19, #TS_PICK_ON]
    str wzr, [x19, #TS_PICK_ON]
    ldr w9, [x19, #TS_PICK_CNT]
    cbz w9, Lhb_ret
    ldr w10, [x19, #TS_PICK_SEL]
    cmp w10, w9
    b.hs Lhb_ret
    add x11, x19, #TS_PICK_IDX
    ldrh w12, [x11, w10, uxtw #1]
    cmp w21, #2
    b.eq Lhb_pk_ent_lg
    cmp w21, #3
    b.eq Lhb_pk_ent_lo
    cmp w21, #4
    b.eq Lhb_pk_ent_mt
    ldr x13, [x19, #TS_CAT]
    ldr x13, [x13, #OFF_CAT_ENT]
    mov w14, #SZ_PM_ME
    madd x1, x12, x14, x13
    mov x0, x19
    bl l_apply_entry
    b Lhb_ret
Lhb_pk_ent_lg:
    mov x0, x19
    mov w1, w12
    bl l_login_start_prov
    b Lhb_ret
Lhb_pk_ent_mt:
    mov x0, x19
    mov w1, w10
    bl l_login_pick_method
    b Lhb_ret
Lhb_pk_ent_lo:
    ldr x13, [x19, #TS_LOGIN_PTR]
    mov w14, #48
    add x15, x13, #TL_LO_IDS
    madd x22, x12, x14, x15
    mov x0, x22
    bl _pm_auth_delete
    bl _pm_catalog_reset_global
    bl _pm_catalog_global
    str x0, [x19, #TS_CAT]
    sub sp, sp, #16
    str x22, [sp, #0]
    add x0, x19, #TS_NOTICE
    mov w1, #511
    adrp x2, Ls_lo_done@PAGE
    add x2, x2, Ls_lo_done@PAGEOFF
    bl _snprintf
    add sp, sp, #16
    mov w9, #2
    str w9, [x19, #TS_NKIND]
    b Lhb_ret
Lhb_pk_close:
    str wzr, [x19, #TS_PICK_ON]
    b Lhb_ret
Lhb_got_esc:
    mov w9, #1
    str w9, [x19, #TS_ESCST]
    str wzr, [x19, #TS_CSIP]
    b Lhb_ret
Lhb_ctrlc:
    ldr w9, [x19, #TS_PICK_ON]
    cmp w9, #5
    b.lo Lhb_cc_norm
    mov x0, x19
    bl l_login_cancel
    mov x0, x19
    mov w1, #1
    adrp x2, Ls_lg_canc@PAGE
    add x2, x2, Ls_lg_canc@PAGEOFF
    bl l_set_notice
    b Lhb_ret
Lhb_cc_norm:
    ldr x9, [x19, #TS_INLEN]
    cbz x9, Lhb_cc_empty
    stp xzr, xzr, [x19, #TS_INLEN]
    str xzr, [x19, #TS_CTRLC_MS]
    b Lhb_ret
Lhb_cc_empty:
    bl _pm_now_ms
    ldr x9, [x19, #TS_CTRLC_MS]
    cbz x9, Lhb_cc_arm
    sub x10, x0, x9
    cmp x10, #1500
    b.hs Lhb_cc_arm
    mov w9, #1
    str w9, [x19, #TS_QUIT]
    b Lhb_ret
Lhb_cc_arm:
    str x0, [x19, #TS_CTRLC_MS]
    b Lhb_ret
Lhb_ctrld:
    ldr x9, [x19, #TS_INLEN]
    cbnz x9, Lhb_ret
    mov w9, #1
    str w9, [x19, #TS_QUIT]
    b Lhb_ret
Lhb_ctrlo:
    ldr w9, [x19, #TS_EXPAND]
    eor w9, w9, #1
    str w9, [x19, #TS_EXPAND]
    b Lhb_ret
Lhb_home:
    str xzr, [x19, #TS_CURPOS]
    b Lhb_ret
Lhb_end:
    ldr x9, [x19, #TS_INLEN]
    str x9, [x19, #TS_CURPOS]
    b Lhb_ret
Lhb_ctrlk:
    ldr x9, [x19, #TS_CURPOS]
    str x9, [x19, #TS_INLEN]
    b Lhb_ret
Lhb_ctrlu:
    stp xzr, xzr, [x19, #TS_INLEN]
    b Lhb_ret
Lhb_ctrlw:
    ldp x9, x10, [x19, #TS_INLEN]
    cbz x10, Lhb_ret
    add x11, x19, #TS_INBUF
    mov x12, x10
Lhb_cw_sp:
    cbz x12, Lhb_cw_sh
    sub x13, x12, #1
    ldrb w14, [x11, x13]
    cmp w14, #0x20
    b.ne Lhb_cw_wd
    mov x12, x13
    b Lhb_cw_sp
Lhb_cw_wd:
    cbz x12, Lhb_cw_sh
    sub x13, x12, #1
    ldrb w14, [x11, x13]
    cmp w14, #0x20
    b.eq Lhb_cw_sh
    mov x12, x13
    b Lhb_cw_wd
Lhb_cw_sh:
    sub x13, x10, x12
    mov x14, x12
Lhb_cw_mv:
    add x15, x14, x13
    cmp x15, x9
    b.hs Lhb_cw_done
    ldrb w16, [x11, x15]
    strb w16, [x11, x14]
    add x14, x14, #1
    b Lhb_cw_mv
Lhb_cw_done:
    sub x9, x9, x13
    stp x9, x12, [x19, #TS_INLEN]
    b Lhb_ret
Lhb_ctrll:
    ldr x9, [x19, #TS_SCR]
    mov w10, #1
    strb w10, [x9, #OFF_SCR_FIRST]
    ldr x0, [x9, #OFF_SCR_FRONT]
    mov w1, #0xff
    ldp w2, w3, [x9, #OFF_SCR_COLS]
    umull x2, w2, w3
    lsl x2, x2, #4
    bl _memset
    b Lhb_ret
Lhb_bs:
    ldp x9, x10, [x19, #TS_INLEN]
    cbz x10, Lhb_ret
    add x11, x19, #TS_INBUF
    sub x12, x10, #1
Lhb_bs_mv:
    add x13, x12, #1
    cmp x13, x9
    b.hs Lhb_bs_done
    ldrb w14, [x11, x13]
    strb w14, [x11, x12]
    add x12, x12, #1
    b Lhb_bs_mv
Lhb_bs_done:
    sub x9, x9, #1
    sub x10, x10, #1
    stp x9, x10, [x19, #TS_INLEN]
    b Lhb_ret
Lhb_cr:
    mov w9, #1
    str w9, [x19, #TS_LASTCR]
Lhb_enter:
    ldr w9, [x19, #TS_PICK_ON]
    cmp w9, #5
    b.eq Lhb_ent_lg
    cmp w9, #6
    b.eq Lhb_ent_oa
    cbnz w9, Lhb_pk_ent
    mov x0, x19
    bl l_handle_submit
    b Lhb_ret
Lhb_ent_lg:
    mov x0, x19
    bl l_login_on_input
    b Lhb_ret
Lhb_ent_oa:
    mov x0, x19
    bl l_login_oauth_paste
    b Lhb_ret
Lhb_esc:
    cmp w21, #1
    b.eq Lhb_e1
    cmp w21, #2
    b.eq Lhb_e2
    str wzr, [x19, #TS_ESCST]
    cmp w20, #0x48
    b.eq Lhb_home
    cmp w20, #0x46
    b.eq Lhb_end
    cmp w20, #0x44
    b.eq Lhb_left
    cmp w20, #0x43
    b.eq Lhb_right
    b Lhb_ret
Lhb_e1:
    cmp w20, #0x5b
    b.eq Lhb_e1_csi
    cmp w20, #0x4f
    b.eq Lhb_e1_ss3
    str wzr, [x19, #TS_ESCST]
    b Lhb_ret
Lhb_e1_csi:
    mov w9, #2
    str w9, [x19, #TS_ESCST]
    str wzr, [x19, #TS_CSIP]
    b Lhb_ret
Lhb_e1_ss3:
    mov w9, #3
    str w9, [x19, #TS_ESCST]
    b Lhb_ret
Lhb_e2:
    cmp w20, #0x40
    b.lo Lhb_e2_par
    cmp w20, #0x7e
    b.hi Lhb_e2_end
    str wzr, [x19, #TS_ESCST]
    ldr w22, [x19, #TS_CSIP]
    cmp w20, #0x44
    b.eq Lhb_left
    cmp w20, #0x43
    b.eq Lhb_right
    cmp w20, #0x48
    b.eq Lhb_home
    cmp w20, #0x46
    b.eq Lhb_end
    cmp w20, #0x41
    b.eq Lhb_up
    cmp w20, #0x42
    b.eq Lhb_down
    cmp w20, #0x7e
    b.eq Lhb_tilde
    cmp w20, #0x75
    b.ne Lhb_ret
    cmp w22, #13
    b.eq Lhb_enter
    b Lhb_ret
Lhb_e2_par:
    sub w9, w20, #0x30
    cmp w9, #10
    b.hs Lhb_ret
    ldr w10, [x19, #TS_CSIP]
    mov w11, #10
    mul w10, w10, w11
    add w10, w10, w9
    str w10, [x19, #TS_CSIP]
    b Lhb_ret
Lhb_e2_end:
    str wzr, [x19, #TS_ESCST]
    b Lhb_ret
Lhb_left:
    ldr x9, [x19, #TS_CURPOS]
    cbz x9, Lhb_ret
    sub x9, x9, #1
    str x9, [x19, #TS_CURPOS]
    b Lhb_ret
Lhb_right:
    ldp x9, x10, [x19, #TS_INLEN]
    cmp x10, x9
    b.hs Lhb_ret
    add x10, x10, #1
    str x10, [x19, #TS_CURPOS]
    b Lhb_ret
Lhb_up:
    ldr w9, [x19, #TS_PICK_ON]
    cbz w9, Lhb_up_ed
    cmp w9, #5
    b.lo Lhb_pk_up
    b Lhb_ret
Lhb_up_ed:
    ldr x9, [x19, #TS_INLEN]
    cbnz x9, Lhb_sc_up
    ldrb w10, [x19, #TS_LASTP]
    cbz w10, Lhb_sc_up
    add x0, x19, #TS_LASTP
    bl _strlen
    mov x21, x0
    add x0, x19, #TS_INBUF
    add x1, x19, #TS_LASTP
    add x2, x21, #1
    bl _memcpy
    stp x21, x21, [x19, #TS_INLEN]
    b Lhb_ret
Lhb_sc_up:
    ldr w9, [x19, #TS_SCROLL]
    add w9, w9, #1
    str w9, [x19, #TS_SCROLL]
    b Lhb_ret
Lhb_down:
    ldr w9, [x19, #TS_PICK_ON]
    cbz w9, Lhb_dn_ed
    cmp w9, #5
    b.lo Lhb_pk_dn
    b Lhb_ret
Lhb_dn_ed:
    ldr w9, [x19, #TS_SCROLL]
    cbz w9, Lhb_ret
    sub w9, w9, #1
    str w9, [x19, #TS_SCROLL]
    b Lhb_ret
Lhb_tilde:
    cmp w22, #5
    b.eq Lhb_pgup
    cmp w22, #6
    b.eq Lhb_pgdn
    cmp w22, #3
    b.eq Lhb_del
    cmp w22, #1
    ccmp w22, #7, #4, ne
    b.eq Lhb_home
    cmp w22, #4
    ccmp w22, #8, #4, ne
    b.eq Lhb_end
    b Lhb_ret
Lhb_pgup:
    ldr w9, [x19, #TS_SCROLL]
    add w9, w9, #8
    str w9, [x19, #TS_SCROLL]
    b Lhb_ret
Lhb_pgdn:
    ldr w9, [x19, #TS_SCROLL]
    subs w9, w9, #8
    csel w9, wzr, w9, lt
    str w9, [x19, #TS_SCROLL]
    b Lhb_ret
Lhb_del:
    ldp x9, x10, [x19, #TS_INLEN]
    cmp x10, x9
    b.hs Lhb_ret
    add x11, x19, #TS_INBUF
    mov x12, x10
Lhb_del_mv:
    add x13, x12, #1
    cmp x13, x9
    b.hs Lhb_del_d
    ldrb w14, [x11, x13]
    strb w14, [x11, x12]
    add x12, x12, #1
    b Lhb_del_mv
Lhb_del_d:
    sub x9, x9, #1
    str x9, [x19, #TS_INLEN]
Lhb_ret:
    b _pm_ep_22

.globl _pm_tui_run_interactive
.p2align 2
_pm_tui_run_interactive:
    adrp x2, _pm_default_mock_stream@GOTPAGE
    ldr x2, [x2, _pm_default_mock_stream@GOTPAGEOFF]
    mov x3, #0
    mov x4, #0
    b _pm_tui_run_interactive_cfg

.globl _pm_tui_run_interactive_cfg
.p2align 2
_pm_tui_run_interactive_cfg:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #624
    mov x23, x4
    mov w0, #1
    bl _isatty
    cbz w0, Lta_notty
    mov w0, #0
    add x1, sp, #32
    bl _tcgetattr
    cbnz w0, Lta_notty
    add x0, sp, #112
    add x1, sp, #32
    mov w2, #SIZEOF_TERMIOS
    bl _memcpy
    ldr x9, [sp, #(112 + OFF_TERMIOS_LFLAG)]
    mov w10, #0x588
    bic x9, x9, x10
    str x9, [sp, #(112 + OFF_TERMIOS_LFLAG)]
    ldr x9, [sp, #(112 + OFF_TERMIOS_IFLAG)]
    bic x9, x9, #0x300
    str x9, [sp, #(112 + OFF_TERMIOS_IFLAG)]
    strh wzr, [sp, #(112 + OFF_TERMIOS_CC + SYS_VMIN)]
    mov w0, #0
    mov w1, #SYS_TCSAFLUSH
    add x2, sp, #112
    bl _tcsetattr
    mov w0, #SYS_SIGWINCH
    adrp x1, l_ta_sigwinch@PAGE
    add x1, x1, l_ta_sigwinch@PAGEOFF
    bl _signal
    mov w0, #1
    mov w1, #SZ_TUI_ST
    bl _calloc
    mov x24, x0
    add x25, sp, #192
    str x25, [x24, #TS_SCR]
    mov x0, x25
    mov w1, #120
    mov w2, #36
    bl _pm_tui_screen_init
    bl l_ta_sigwinch
    add x0, x24, #TS_FARENA
    movz x1, #0x1, lsl #16
    bl _pm_arena_init
    add x0, x24, #TS_SBUF
    mov w1, #512
    bl _pm_buf_init
    cbnz x19, Lta_hcwd
    adrp x19, Ls_dot@PAGE
    add x19, x19, Ls_dot@PAGEOFF
Lta_hcwd:
    add x0, x24, #TS_RAW_CWD
    mov x1, x19
    mov w2, #255
    bl _strncpy
    add x0, x24, #TS_CWD_DISP
    add x1, x24, #TS_RAW_CWD
    bl l_fmt_cwd_branch
    adrp x26, _pm_default_mock_stream@GOTPAGE
    ldr x26, [x26, _pm_default_mock_stream@GOTPAGEOFF]
    cbnz x21, Lta_chk_mock
    mov x21, x26
Lta_chk_mock:
    cmp x21, x26
    cset w9, eq
    str w9, [x24, #TS_ISMOCK]
    mov w0, #1
    mov w1, #SZ_PM_AGENT
    bl _calloc
    mov x27, x0
    str x27, [x24, #TS_AGENT]
    add x0, sp, #304
    mov x1, #128
    bl _pm_zero
    add x9, x24, #TS_RAW_CWD
    str x9, [sp, #(304 + OFF_ACFG_CWD)]
    str x21, [sp, #(304 + OFF_ACFG_STREAM)]
    str x22, [sp, #(304 + OFF_ACFG_SCTX)]
    ldr w9, [x24, #TS_ISMOCK]
    cbnz w9, Lta_aginit
    cbz x22, Lta_pdef
    add x0, x24, #TS_PCFG
    mov x1, x22
    mov w2, #SZ_PM_PROV_CFG
    bl _memcpy
Lta_pdef:
    bl _pm_catalog_global
    str x0, [x24, #TS_CAT]
    ldp x9, x10, [x24, #(TS_PCFG + OFF_PCFG_URL)]
    ldr x11, [x24, #(TS_PCFG + OFF_PCFG_PNAME)]
    orr x9, x9, x10
    orr x9, x9, x11
    cbnz x9, Lta_pdef2
    adrp x0, Ls_env_pimod@PAGE
    add x0, x0, Ls_env_pimod@PAGEOFF
    bl _getenv
    cbz x0, Lta_pdef2
    ldrb w9, [x0]
    cbz w9, Lta_pdef2
    str x0, [x24, #(TS_PCFG + OFF_PCFG_MODEL)]
    ldr x0, [x24, #TS_CAT]
    add x1, x24, #TS_PCFG
    bl _pm_catalog_apply_cfg
Lta_pdef2:
    add x9, x27, #OFF_AG_TOOLS
    str x9, [x24, #(TS_PCFG + OFF_PCFG_TOOLS)]
    add x9, x24, #TS_PCFG
    str x9, [sp, #(304 + OFF_ACFG_SCTX)]
    ldr x10, [x24, #(TS_PCFG + OFF_PCFG_SYS)]
    str x10, [sp, #(304 + OFF_ACFG_SYS)]
Lta_aginit:
    mov x0, x27
    add x1, sp, #304
    bl _pm_agent_init
    add x0, x27, #OFF_AG_TOOLS
    bl _pm_register_builtin_tools
    mov x28, x21
    cbz x23, Lta_mkpool
    ldr x9, [x23, #OFF_STCTX_POOL]
    cbnz x9, Lta_bind
Lta_mkpool:
    mov x0, #0
    bl _pm_subagent_pool_create
    mov x9, x0
    mov w10, #1
    str w10, [x24, #TS_OWNSPOOL]
    cbnz x23, Lta_bind
    add x23, sp, #448
    str x9, [x23, #OFF_STCTX_POOL]
    str x28, [x23, #OFF_STCTX_SFN]
    ldr x10, [sp, #(304 + OFF_ACFG_SCTX)]
    str x10, [x23, #OFF_STCTX_SCTX]
    ldr w11, [x24, #TS_ISMOCK]
    add x12, x24, #TS_PCFG
    cmp w11, #0
    csel x12, x12, xzr, eq
    str x12, [x23, #OFF_STCTX_PCFG]
Lta_bind:
    str x9, [x24, #TS_POOL]
    mov x0, x27
    mov x1, x23
    bl _pm_agent_bind_subagent_tool
    mov x0, x27
    adrp x1, l_tui_on_agent_ev@PAGE
    add x1, x1, l_tui_on_agent_ev@PAGEOFF
    mov x2, x24
    bl _pm_agent_subscribe
    mov w0, #1
    adrp x1, Ls_alt_on@PAGE
    add x1, x1, Ls_alt_on@PAGEOFF
    mov w2, #18
    bl _pm_write_all
Lta_loop:
    ldr w9, [x24, #TS_QUIT]
    cbnz w9, Lta_cleanup
    adrp x9, Lg_ta_winch@PAGE
    add x9, x9, Lg_ta_winch@PAGEOFF
    ldr w10, [x9]
    cbz w10, Lta_draw
    str wzr, [x9]
    add x10, sp, #504
    str x10, [sp]
    mov w0, #1
    movz w1, #0x7468
    movk w1, #0x4008, lsl #16
    bl _ioctl
    cbnz w0, Lta_draw
    ldrh w1, [sp, #(504 + OFF_WINSIZE_COL)]
    ldrh w2, [sp, #(504 + OFF_WINSIZE_ROW)]
    cbz w1, Lta_draw
    cbz w2, Lta_draw
    mov x0, x25
    bl _pm_tui_screen_resize
Lta_draw:
    ldr w9, [x24, #TS_PICK_ON]
    cmp w9, #6
    b.ne Lta_draw_go
    mov x0, x24
    bl l_login_oauth_tick
Lta_draw_go:
    mov x0, x24
    bl l_render_state
    mov w9, #SYS_POLLIN
    str wzr, [sp, #512]
    str w9, [sp, #516]
    add x0, sp, #512
    mov w1, #1
    mov w2, #50
    bl _poll
    cmp w0, #0
    b.lt Lta_loop
    b.eq Lta_idle
    mov w0, #0
    add x1, sp, #528
    mov w2, #64
    bl _read
    cmp x0, #0
    b.le Lta_cleanup
    mov x26, x0
    mov x27, #0
Lta_inloop:
    cmp x27, x26
    b.ge Lta_in_done
    add x9, sp, #528
    ldrb w1, [x9, x27]
    mov x0, x24
    bl l_handle_byte
    ldr w9, [x24, #TS_QUIT]
    cbnz w9, Lta_cleanup
    add x27, x27, #1
    b Lta_inloop
Lta_in_done:
    ldr w9, [x24, #TS_ESCST]
    cmp w9, #1
    b.ne Lta_loop
    mov w9, #SYS_POLLIN
    str wzr, [sp, #512]
    str w9, [sp, #516]
    add x0, sp, #512
    mov w1, #1
    mov w2, #15
    bl _poll
    cmp w0, #0
    b.gt Lta_loop
    str wzr, [x24, #TS_ESCST]
    ldr w9, [x24, #TS_PICK_ON]
    cmp w9, #5
    b.lo Lta_esc_clr
    mov x0, x24
    bl l_login_cancel
    mov x0, x24
    mov w1, #1
    adrp x2, Ls_lg_canc@PAGE
    add x2, x2, Ls_lg_canc@PAGEOFF
    bl l_set_notice
    b Lta_loop
Lta_esc_clr:
    str wzr, [x24, #TS_NKIND]
    str wzr, [x24, #TS_PICK_ON]
    b Lta_loop
Lta_idle:
    ldr w9, [x24, #TS_ESCST]
    cmp w9, #1
    b.ne Lta_loop
    str wzr, [x24, #TS_ESCST]
    ldr w9, [x24, #TS_PICK_ON]
    cmp w9, #5
    b.lo Lta_esc_clr
    mov x0, x24
    bl l_login_cancel
    mov x0, x24
    mov w1, #1
    adrp x2, Ls_lg_canc@PAGE
    add x2, x2, Ls_lg_canc@PAGEOFF
    bl l_set_notice
    b Lta_loop
Lta_cleanup:
    mov w0, #1
    adrp x1, Ls_alt_off@PAGE
    add x1, x1, Ls_alt_off@PAGEOFF
    mov w2, #14
    bl _pm_write_all
    mov w0, #0
    mov w1, #SYS_TCSAFLUSH
    add x2, sp, #32
    bl _tcsetattr
    ldr x0, [x24, #TS_AGENT]
    bl _pm_agent_destroy
    ldr x0, [x24, #TS_AGENT]
    bl _free
    ldr w9, [x24, #TS_OWNSPOOL]
    cbz w9, Lta_des_res
    ldr x0, [x24, #TS_POOL]
    bl _pm_subagent_pool_destroy
Lta_des_res:
    add x0, x24, #TS_SBUF
    bl _pm_buf_free
    add x0, x24, #TS_FARENA
    bl _pm_arena_destroy
    ldr x0, [x24, #TS_VLPTR]
    bl _free
    mov x0, x24
    bl l_login_oauth_cleanup
    ldr x0, [x24, #TS_LOGIN_PTR]
    cbz x0, Lta_fr_st
    mov w1, #SZ_TUI_LOGIN
    bl _pm_zero
    ldr x0, [x24, #TS_LOGIN_PTR]
    bl _free
Lta_fr_st:
    add x0, x24, #TS_INBUF
    mov w1, #1024
    bl _pm_zero
    mov x0, x24
    bl _free
    mov x0, x25
    bl _pm_tui_screen_destroy
    mov w0, #0
    b Lta_ret
Lta_notty:
    mov w0, #1
Lta_ret:
    b _pm_ep_28

.section __TEXT,__const
.p2align 2
l_pi_pal:
    .word 0xff000000, 0x00dee0e1, 0x009da5a9, 0x007e888e, 0x00ff8a3d, 0x005a616e
    .word 0x005fa8cc, 0x0068b78d, 0x00ea7f81, 0x00cd9a22, 0x00213b49, 0x0034383a
    .word 0x00254131, 0x005b282a, 0x005a616e, 0x00ff8a3d, 0x00f2f3f5, 0x00768186
Ls_home:
    .asciz "HOME"
Ls_tilde_s:
    .asciz "~%s"
Ls_githead:
    .asciz "%s/.git/HEAD"
Ls_refhead:
    .asciz "ref: refs/heads/"
Ls_brfmt:
    .asciz " (%s)"
Ls_mock:
    .asciz "mock"
Ls_anth:
    .asciz "anthropic"
Ls_oai:
    .asciz "openai"
Ls_env_pimod:
    .asciz "PI_MODEL"
Ls_def_amod:
    .asciz "claude-sonnet-4-20250514"
Ls_def_omod:
    .asciz "gpt-4o"
Ls_mk_top:
    .asciz "\xe2\x95\xad\xe2\x94\x80\xe2\x94\x80\xe2\x94\x80\xe2\x95\xae"
Ls_mk_side:
    .asciz "\xe2\x94\x82   \xe2\x94\x82"
Ls_mk_core:
    .asciz "\xe2\x97\x86"
Ls_mk_bot:
    .asciz "\xe2\x95\xb0\xe2\x94\x80\xe2\x94\x80\xe2\x94\x80\xe2\x95\xaf"
Ls_mk_pi:
    .asciz "Pi"
Ls_mk_asm:
    .asciz "-ASM"
Ls_mk_sub:
    .asciz "ARM64 \xc2\xb7 NEON \xc2\xb7 Metal"
Ls_ver:
    .asciz "v1.4.0"
Ls_hdr_hints:
    .asciz "escape interrupt \xc2\xb7 ctrl+c/d exit \xc2\xb7 / commands \xc2\xb7 ! bash \xc2\xb7 ctrl+o more"
Ls_hdr_more:
    .asciz "Press ctrl+o to show full startup help and loaded resources."
Ls_hdr_onb:
    .asciz "Type a prompt to start, /model to switch models, or /help for commands."
Ls_exp1:
    .asciz "esc interrupt \xc2\xb7 ctrl+c clear / 2x exit \xc2\xb7 ctrl+d exit \xc2\xb7 ctrl+o collapse \xc2\xb7 PgUp/PgDn scroll"
Ls_exp2:
    .asciz "/help  /login [provider]  /logout  /model <id>  /provider <name>  /compact  /clear  /settings  /subagents [N]  /quit"
Ls_exp3:
    .asciz "!cmd run bash  \xc2\xb7  Tools: read, write, edit, bash, grep, find, ls, subagent"
Ls_errfmt:
    .asciz "Error: %s"
Ls_tool_def:
    .asciz "tool"
Ls_ok:
    .asciz "ok"
Ls_err:
    .asciz "error"
Ls_thdr:
    .asciz "%s  %s"
Ls_morel:
    .asciz "... (+%u more lines, ctrl+o to expand)"
Ls_trun:
    .asciz "running %s..."
Ls_spin:
    .asciz "\xe2\xa0\x8b"
    .asciz "\xe2\xa0\x99"
    .asciz "\xe2\xa0\xb9"
    .asciz "\xe2\xa0\xb8"
    .asciz "\xe2\xa0\xbc"
    .asciz "\xe2\xa0\xb4"
    .asciz "\xe2\xa0\xa6"
    .asciz "\xe2\xa0\xa7"
Ls_work:
    .asciz " %s Working... (esc to interrupt) "
Ls_scrolled:
    .asciz " \xe2\x86\x91 scrolled (PgDn/Down) "
Ls_slhint:
    .asciz " /help \xc2\xb7 /login \xc2\xb7 /logout \xc2\xb7 /model \xc2\xb7 /provider \xc2\xb7 /compact \xc2\xb7 /clear \xc2\xb7 /settings \xc2\xb7 /subagents \xc2\xb7 /quit "
Ls_cc2:
    .asciz "Press Ctrl+C again to exit"
Ls_st_io:
    .asciz "\xe2\x86\x91%llu \xe2\x86\x93%llu %llu.%llu%%/%s (auto)"
Ls_st_0:
    .asciz "%llu.%llu%%/%s (auto)"
Ls_ctx_k:
    .asciz "%uk"
Ls_ctx_m:
    .asciz "%u.%uM"
Ls_swfmt:
    .asciz "Switched to %s/%s (%s)"
Ls_pk_all:
    .asciz "(type to filter)"
Ls_pk_hdr:
    .asciz "Select Model  filter: %s  (%u matches \xc2\xb7 \xe2\x86\x91/\xe2\x86\x93 \xc2\xb7 enter \xc2\xb7 esc)"
Ls_pk_arw:
    .asciz "\xe2\x96\xb8 "
Ls_pk_sp:
    .asciz "  "
Ls_pk_row:
    .asciz "%s%s/%s  %s  [%s]"
Ls_pmfmt:
    .asciz "(%s) %s"
Ls_trust:
    .asciz "/trust-extension "
Ls_loaded:
    .asciz "Native commands registered."
Ls_load_failed:
    .asciz "Extension failed. Use /trust-extension /absolute/path.dylib (trusted native code only)."
Ls_cmd_quit:
    .asciz "/quit"
Ls_cmd_exit:
    .asciz "/exit"
Ls_cmd_clear:
    .asciz "/clear"
Ls_cmd_help:
    .asciz "/help"
Ls_cmd_set:
    .asciz "/settings"
Ls_cmd_comp:
    .asciz "/compact"
Ls_cmd_mod0:
    .asciz "/model"
Ls_cmd_mod:
    .asciz "/model "
Ls_cmd_prov:
    .asciz "/provider "
Ls_cmd_sub:
    .asciz "/subagents"
Ls_cmd_login0:
    .asciz "/login"
Ls_cmd_login:
    .asciz "/login "
Ls_cmd_logout:
    .asciz "/logout"
Ls_unkcmd:
    .asciz "Unknown command. Try /help, /login [provider], /logout, /model <id>, /provider <name>, /compact, /clear, /settings, /subagents [N], /quit"
Ls_helptxt:
    .asciz "Commands: /help  /login [provider]  /logout  /model <id>  /provider <name>  /compact  /clear  /settings  /subagents [N]  /quit\n/trust-extension /absolute/path.dylib runs unsandboxed native code\nKeys: esc interrupt, ctrl+c clear (2x exit), ctrl+d exit, ctrl+o expand, !cmd bash, PgUp/PgDn scroll"
Ls_lg_hdr:
    .asciz "Select Provider to Login  filter: %s  (%u matches \xc2\xb7 \xe2\x86\x91/\xe2\x86\x93 \xc2\xb7 enter \xc2\xb7 esc)"
Ls_lo_hdr:
    .asciz "Select Provider to Logout  filter: %s  (%u stored \xc2\xb7 \xe2\x86\x91/\xe2\x86\x93 \xc2\xb7 enter \xc2\xb7 esc)"
Ls_lg_row:
    .asciz "%s%-24s (%s)  [%s]"
Ls_lo_row:
    .asciz "%s%-28s [%s]"
Ls_st_api:
    .asciz "api key"
Ls_st_oa:
    .asciz "oauth"
Ls_st_env:
    .asciz "env"
Ls_st_sto:
    .asciz "stored"
Ls_st_dis:
    .asciz "disabled"
Ls_st_uns:
    .asciz "unsupported"
Ls_lo_none:
    .asciz "No stored credentials to remove. Use /login first."
Ls_lo_done:
    .asciz "Removed stored credentials for %s."
Ls_lg_hon:
    .asciz "%s is disabled: Pi's sign-in uses another app's client ID or headers."
Ls_lg_unsup:
    .asciz "%s protocol is not supported yet; login refused."
Ls_lg_cls:
    .asciz "%s has no chat models (classifier-only, out of scope)."
Ls_lg_p_key:
    .asciz " Login to %s \xc2\xb7 Enter API key (masked \xc2\xb7 enter \xc2\xb7 esc) "
Ls_lg_p_url:
    .asciz " Login to %s \xc2\xb7 Enter server URL (blank for default \xc2\xb7 enter \xc2\xb7 esc) "
Ls_lg_p_optk:
    .asciz " Login to %s \xc2\xb7 Enter API key (optional, masked \xc2\xb7 enter \xc2\xb7 esc) "
Ls_lg_p_cfac:
    .asciz " Login to %s \xc2\xb7 Enter Cloudflare account ID (enter \xc2\xb7 esc) "
Ls_lg_p_cfgw:
    .asciz " Login to %s \xc2\xb7 Enter Cloudflare AI Gateway ID (enter \xc2\xb7 esc) "
Ls_env_cfac:
    .asciz "CLOUDFLARE_ACCOUNT_ID"
Ls_env_cfgw:
    .asciz "CLOUDFLARE_GATEWAY_ID"
Ls_env_llurl:
    .asciz "LLAMA_BASE_URL"
Ls_ll_defurl:
    .asciz "http://127.0.0.1:8080/v1"
Ls_ll_defk:
    .asciz "local"
Ls_lg_saved:
    .asciz "Saved credentials for %s. Models ready in /model."
Ls_lg_brok:
    .asciz "Cannot save: auth.json is malformed and was not overwritten."
Ls_lg_fail:
    .asciz "Failed to save credentials to auth.json."
Ls_lg_empty:
    .asciz "Input cannot be empty. Login cancelled."
Ls_lg_canc:
    .asciz "Login cancelled."
Ls_mt_hdr:
    .asciz "Select method for %s (\xe2\x86\x91/\xe2\x86\x93 \xc2\xb7 enter \xc2\xb7 esc)"
Ls_mt_row:
    .asciz "%s%s"
Ls_mt_br0:
    .asciz "Bearer token"
Ls_mt_br1:
    .asciz "AWS profile"
Ls_mt_br2:
    .asciz "Existing AWS credential chain (IAM / env)"
Ls_mt_vx0:
    .asciz "Google Cloud API key"
Ls_mt_vx1:
    .asciz "Application Default Credentials (gcloud ADC)"
Ls_mt_vx2:
    .asciz "Service account / credentials JSON file"
Ls_mt_oa0:
    .asciz "Sign in with account (OAuth)"
Ls_mt_oa1:
    .asciz "API key"
Ls_mt_oa_br:
    .asciz "Sign in with browser (OAuth)"
Ls_mt_oa_dev:
    .asciz "Sign in with device code (headless)"
Ls_id_codex_dev:
    .asciz "openai-codex-device"
Ls_id_rad_dev:
    .asciz "radius-device"
Ls_oa_prompt:
    .asciz " Sign in to %s \xc2\xb7 Paste redirect URL or code + enter \xc2\xb7 esc to cancel "
Ls_oa_start:
    .asciz "Starting account sign-in for %s..."
Ls_oa_url:
    .asciz "Open %s (paste redirect URL + enter, or esc)"
Ls_oa_dev:
    .asciz "Open %s and enter code: %s"
Ls_oa_fail:
    .asciz "Account sign-in failed."
Ls_lg_p_azurl:
    .asciz " Login to Azure \xc2\xb7 Enter base URL or resource name (optional \xc2\xb7 enter \xc2\xb7 esc) "
Ls_lg_p_brtok:
    .asciz " Login to %s \xc2\xb7 Enter Bedrock bearer token (masked \xc2\xb7 enter \xc2\xb7 esc) "
Ls_lg_p_brpf:
    .asciz " Login to %s \xc2\xb7 Enter AWS profile name (enter \xc2\xb7 esc) "
Ls_lg_p_brreg:
    .asciz " Login to Amazon Bedrock \xc2\xb7 Enter AWS region (blank for us-east-1 \xc2\xb7 enter \xc2\xb7 esc) "
Ls_lg_p_brch:
    .asciz " Login to %s \xc2\xb7 Ambient AWS chain (AWS_PROFILE / IAM) \xc2\xb7 press enter to save "
Ls_lg_p_vproj:
    .asciz " Login to %s \xc2\xb7 Enter Google Cloud project ID (enter \xc2\xb7 esc) "
Ls_lg_p_vloc:
    .asciz " Login to Google Vertex AI \xc2\xb7 Enter location (e.g. us-central1 \xc2\xb7 enter \xc2\xb7 esc) "
Ls_lg_p_gac:
    .asciz " Login to Google Vertex AI \xc2\xb7 Enter credentials JSON path (enter \xc2\xb7 esc) "
Ls_http_pfx:
    .asciz "http"
Ls_env_azurl:
    .asciz "AZURE_OPENAI_BASE_URL"
Ls_env_azres:
    .asciz "AZURE_OPENAI_RESOURCE_NAME"
Ls_env_awspf:
    .asciz "AWS_PROFILE"
Ls_env_awsreg:
    .asciz "AWS_REGION"
Ls_env_vproj:
    .asciz "GOOGLE_CLOUD_PROJECT"
Ls_env_vloc:
    .asciz "GOOGLE_CLOUD_LOCATION"
Ls_env_gac:
    .asciz "GOOGLE_APPLICATION_CREDENTIALS"
Ls_def:
    .asciz "default"
Ls_setfmt:
    .asciz "Provider: %s  \xc2\xb7  Model: %s  \xc2\xb7  Base URL: %s"
Ls_compfmt:
    .asciz "Session context: %zu messages, ~%llu estimated tokens / 200k"
Ls_modset:
    .asciz "Active model set to %s"
Ls_provset:
    .asciz "Active provider set to %s"
Ls_subw:
    .asciz "w"
Ls_subfmt:
    .asciz "subagents  %u/%zu completed \xc2\xb7 %.2fms"
Ls_dot:
    .asciz "."
Ls_alt_on:
    .ascii "\033[?1049h\033[?25l\033[2J"
Ls_alt_off:
    .ascii "\033[?25h\033[?1049l"

.zerofill __DATA,__bss,Lg_ta_winch,4,2
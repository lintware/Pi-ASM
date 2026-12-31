.include "pm_asm_abi_linux_x86_64.inc"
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

.equ HBI_E2_U, 0
.equ HBI_TILDE, 1
.equ HBI_PK_BS, 2
.equ HBI_PK_UP, 3
.equ HBI_PK_DN, 4
.equ HBI_PK_CR, 5
.equ HBI_PK_ENT, 6
.equ HBI_PK_CLOSE, 7
.equ HBI_GOT_ESC, 8
.equ HBI_CTRLC, 9
.equ HBI_CTRLD, 10
.equ HBI_CTRLO, 11
.equ HBI_HOME, 12
.equ HBI_END, 13
.equ HBI_CTRLK, 14
.equ HBI_CTRLU, 15
.equ HBI_CTRLW, 16
.equ HBI_CTRLL, 17
.equ HBI_BS, 18
.equ HBI_CR, 19
.equ HBI_ENTER, 20
.equ HBI_LEFT, 21
.equ HBI_RIGHT, 22
.equ HBI_UP, 23
.equ HBI_DOWN, 24
.equ HBI_PGUP, 25
.equ HBI_PGDN, 26
.equ HBI_DEL, 27

.text

.p2align 4
.Lta_sigwinch:
    movl $1, .Lg_ta_winch(%rip)
    ret

.p2align 4
.Lpal:
    movl %edi, %eax
    leaq .Lpi_pal(%rip), %rcx
    movl (%rcx, %rax, 4), %eax
    ret

.p2align 4
.Ldraw_t:
    subq $40, %rsp
    leaq .Lpi_pal(%rip), %r11
    movl 48(%rsp), %eax
    movl (%r11, %rax, 4), %eax
    movl %eax, 0(%rsp)
    movl 56(%rsp), %eax
    movl (%r11, %rax, 4), %eax
    movl %eax, 8(%rsp)
    movl 64(%rsp), %eax
    movl %eax, 16(%rsp)
    call pm_tui_draw_text@PLT
    addq $40, %rsp
    ret

.p2align 4
.Ldraw_cstr:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $56, %rsp
    movq %rdi, %rbx
    movl %esi, %r12d
    movl %edx, %r13d
    movl %ecx, %r14d
    movq %r8, %r15
    movl %r9d, 32(%rsp)
    movl 16(%rbp), %eax
    movl %eax, 36(%rsp)
    movl 24(%rbp), %eax
    movl %eax, 40(%rsp)
    movq %r15, %rdi
    call strlen@PLT
    movq %rbx, %rdi
    movl %r12d, %esi
    movl %r13d, %edx
    movl %r14d, %ecx
    movq %r15, %r8
    movq %rax, %r9
    movl 32(%rsp), %eax
    movl %eax, 0(%rsp)
    movl 36(%rsp), %eax
    movl %eax, 8(%rsp)
    movl 40(%rsp), %eax
    movl %eax, 16(%rsp)
    call .Ldraw_t
    addq $56, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Ldraw_cstr_def:
    subq $24, %rsp
    movl $PAL_DEF, 0(%rsp)
    movl $0, 8(%rsp)
    call .Ldraw_cstr
    addq $24, %rsp
    ret

.p2align 4
.Lhline_pal:
    movl %edx, %eax
    leaq .Lpi_pal(%rip), %r8
    movl (%r8, %rax, 4), %edx
    movl (PAL_DEF * 4)(%r8), %ecx
    jmp pm_tui_draw_hline@PLT

.p2align 4
.Lfill_pal_row:
    movl %edx, %eax
    leaq .Lpi_pal(%rip), %r8
    movl (%r8, %rax, 4), %edx
    jmp pm_tui_fill_row@PLT

.p2align 4
.Lput_pal_cell:
    subq $24, %rsp
    movl %r8d, 0(%rsp)
    leaq .Lpi_pal(%rip), %rax
    movl (PAL_TEXT * 4)(%rax), %r8d
    movl (PAL_DEF * 4)(%rax), %r9d
    call pm_tui_put_cell@PLT
    addq $24, %rsp
    ret

.p2align 4
.Lpoll_stdin:
    subq $24, %rsp
    movl $0, 0(%rsp)
    movw $SYS_POLLIN, 4(%rsp)
    movw $0, 6(%rsp)
    movl %edi, %edx
    movq %rsp, %rdi
    movl $1, %esi
    call poll@PLT
    addq $24, %rsp
    ret

.p2align 4
.Lclear_inbuf:
    pushq %rbx
    movq %rdi, %rbx
    leaq TS_INBUF(%rbx), %rdi
    movl $1024, %esi
    call pm_zero@PLT
    movq $0, TS_INLEN(%rbx)
    movq $0, TS_CURPOS(%rbx)
    popq %rbx
    ret

.p2align 4
.Lreset_pick:
    movl %esi, TS_PICK_ON(%rdi)
    movl $0, TS_PICK_SEL(%rdi)
    movl $0, TS_PICK_SCROLL(%rdi)
    movb $0, TS_PICK_Q(%rdi)
    movl $0, TS_PICK_QLEN(%rdi)
    ret

.p2align 4
.Lpick_clamp:
    movl %esi, TS_PICK_CNT(%rdi)
    movl TS_PICK_SEL(%rdi), %eax
    testl %esi, %esi
    jz .Lpc_z
    cmpl %esi, %eax
    jb .Lpc_sc
    leal -1(%esi), %eax
    jmp .Lpc_sc
.Lpc_z:
    xorl %eax, %eax
.Lpc_sc:
    movl %eax, TS_PICK_SEL(%rdi)
    movl TS_PICK_SCROLL(%rdi), %ecx
    cmpl %ecx, %eax
    cmovbl %eax, %ecx
    movl %ecx, TS_PICK_SCROLL(%rdi)
    ret

.p2align 4
.Lcat_ensure:
    movq TS_CAT(%rdi), %rax
    testq %rax, %rax
    jnz .Lce_have
    pushq %rbx
    movq %rdi, %rbx
    call pm_catalog_global@PLT
    movq %rax, TS_CAT(%rbx)
    popq %rbx
.Lce_have:
    ret

.p2align 4
.Lskip_sp:
    movq %rdi, %rax
.Lssp_l:
    cmpb $0x20, (%rax)
    jne .Lssp_d
    incq %rax
    jmp .Lssp_l
.Lssp_d:
    ret

.p2align 4
.Lset_notice:
    movl %esi, TS_NKIND(%rdi)
    leaq TS_NOTICE(%rdi), %rdi
    movq %rdx, %rsi
    movl $511, %edx
    jmp pm_strcpy_n@PLT

.p2align 4
.Lnotice_id:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movl %esi, %r12d
    movl %edx, %edi
    call pm_sp@PLT
    movq %rbx, %rdi
    movl %r12d, %esi
    movq %rax, %rdx
    call .Lset_notice
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.p2align 4
.Lnotice_fmt:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    movq %rdi, %rbx
    movl %esi, %r12d
    movq %rcx, %r13
    movq %r8, %r14
    movq %r9, %r15
    movl %edx, %edi
    call pm_sp@PLT
    leaq TS_NOTICE(%rbx), %rdi
    movl $511, %esi
    movq %rax, %rdx
    movq %r13, %rcx
    movq %r14, %r8
    movq %r15, %r9
    xorl %eax, %eax
    call snprintf@PLT
    movl %r12d, TS_NKIND(%rbx)
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Lprompt_set:
    pushq %rbx
    movq %rdi, %rbx
    movl %esi, TL_MASK(%rbx)
    movl %edx, %edi
    call pm_sp@PLT
    leaq TL_PROMPT(%rbx), %rdi
    movl $128, %esi
    movq %rax, %rdx
    leaq (TL_PROV + OFF_PM_NAME)(%rbx), %rcx
    xorl %eax, %eax
    call snprintf@PLT
    popq %rbx
    ret

.p2align 4
.Lset_cred_key:
    leaq (TL_CRED + OFF_AC_KEY)(%rdi), %rdi
    movl $1023, %edx
    jmp pm_strcpy_n@PLT

.p2align 4
.Lset_cred_env:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $8, %rsp
    movq %rdi, %rbx
    movl %esi, %r12d
    movq %rcx, %r14
    movl %esi, %eax
    imulq $SZ_PM_AUTH_ENV, %rax, %r13
    addq %rbx, %r13
    addq $(TL_CRED + OFF_AC_ENV), %r13
    movl %edx, %edi
    call pm_sp@PLT
    leaq OFF_AE_NAME(%r13), %rdi
    movq %rax, %rsi
    movl $47, %edx
    call pm_strcpy_n@PLT
    leaq OFF_AE_VAL(%r13), %rdi
    movq %r14, %rsi
    movl $207, %edx
    call pm_strcpy_n@PLT
    leal 1(%r12d), %eax
    movl %eax, (TL_CRED + OFF_AC_ENV_CNT)(%rbx)
    addq $8, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Llogin_save_cred:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    leaq (TL_PROV + OFF_PM_ID)(%r12), %rdi
    movq %rdx, %rsi
    call pm_auth_write@PLT
    cmpl $-2, %eax
    je .Llsc_brok
    testl %eax, %eax
    jnz .Llsc_fail
    call pm_catalog_reset_global@PLT
    call pm_catalog_global@PLT
    movq %rax, TS_CAT(%rbx)
    movq %rbx, %rdi
    movl $2, %esi
    movl $TA_LG_SAVED, %edx
    leaq (TL_PROV + OFF_PM_NAME)(%r12), %rcx
    call .Lnotice_fmt
    jmp .Llsc_ret
.Llsc_brok:
    movl $TA_LG_BROK, %edx
    jmp .Llsc_err
.Llsc_fail:
    movl $TA_LG_FAIL, %edx
.Llsc_err:
    movq %rbx, %rdi
    movl $3, %esi
    call .Lnotice_id
.Llsc_ret:
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.p2align 4
.Lcancel_login_notice:
    pushq %rbx
    movq %rdi, %rbx
    call .Llogin_cancel
    movq %rbx, %rdi
    movl $1, %esi
    movl $TA_LG_CANC, %edx
    call .Lnotice_id
    popq %rbx
    ret

.p2align 4
.Lfmt_cwd_branch:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $656, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movl $TA_HOME, %edi
    call pm_senv@PLT
    movq %rax, %r13
    testq %r13, %r13
    jz .Lfcb_raw
    movq %r13, %rdi
    call strlen@PLT
    movq %rax, %r14
    testq %r14, %r14
    jz .Lfcb_raw
    movq %r12, %rdi
    movq %r13, %rsi
    movq %r14, %rdx
    call strncmp@PLT
    testl %eax, %eax
    jnz .Lfcb_raw
    movzbl (%r12, %r14), %eax
    testl %eax, %eax
    jz .Lfcb_home_exact
    cmpl $0x2f, %eax
    jne .Lfcb_raw
    movl $TA_TILDE_S, %edi
    call pm_sp@PLT
    movq %rbx, %rdi
    movl $220, %esi
    movq %rax, %rdx
    leaq (%r12, %r14), %rcx
    xorl %eax, %eax
    call snprintf@PLT
    jmp .Lfcb_git
.Lfcb_home_exact:
    movw $0x007e, (%rbx)
    jmp .Lfcb_git
.Lfcb_raw:
    movq %rbx, %rdi
    movq %r12, %rsi
    movl $220, %edx
    call pm_strcpy_n@PLT
.Lfcb_git:
    movq %rsp, %r13
    movq %r13, %rdi
    movq %r12, %rsi
    movl $255, %edx
    call pm_strcpy_n@PLT
.Lfcb_walk:
    movl $TA_GITHEAD, %edi
    call pm_sp@PLT
    leaq 256(%rsp), %rdi
    movl $256, %esi
    movq %rax, %rdx
    movq %r13, %rcx
    xorl %eax, %eax
    call snprintf@PLT
    leaq 256(%rsp), %rdi
    movl $SYS_O_RDONLY, %esi
    xorl %eax, %eax
    call open@PLT
    testl %eax, %eax
    js .Lfcb_up
    movl %eax, %r14d
    movl %r14d, %edi
    leaq 512(%rsp), %rsi
    movl $127, %edx
    call read@PLT
    movq %rax, %r15
    movl %r14d, %edi
    call close@PLT
    cmpq $5, %r15
    jl .Lfcb_done
    leaq 512(%rsp), %r14
    movb $0, (%r14, %r15)
.Lfcb_trim:
    testq %r15, %r15
    jz .Lfcb_done
    movzbl -1(%r14, %r15), %eax
    cmpl $0x0a, %eax
    je .Lfcb_tr_do
    cmpl $0x0d, %eax
    jne .Lfcb_chkref
.Lfcb_tr_do:
    decq %r15
    movb $0, (%r14, %r15)
    jmp .Lfcb_trim
.Lfcb_chkref:
    movq %r14, %rdi
    movl $TA_REFHEAD, %esi
    call pm_sstarts@PLT
    testl %eax, %eax
    jz .Lfcb_sha
    addq $16, %r14
    jmp .Lfcb_app
.Lfcb_sha:
    cmpq $7, %r15
    jbe .Lfcb_app
    movb $0, 7(%r14)
.Lfcb_app:
    movq %rbx, %rdi
    call strlen@PLT
    cmpq $230, %rax
    jae .Lfcb_done
    movq %rax, %r15
    movl $TA_BRFMT, %edi
    call pm_sp@PLT
    leaq (%rbx, %r15), %rdi
    movl $255, %esi
    subl %r15d, %esi
    movq %rax, %rdx
    movq %r14, %rcx
    xorl %eax, %eax
    call snprintf@PLT
    jmp .Lfcb_done
.Lfcb_up:
    movq %r13, %rdi
    movl $0x2f, %esi
    call strrchr@PLT
    testq %rax, %rax
    jz .Lfcb_done
    cmpq %r13, %rax
    je .Lfcb_done
    movb $0, (%rax)
    jmp .Lfcb_walk
.Lfcb_done:
    addq $656, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Lresolve_pm:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    cmpl $0, TS_ISMOCK(%rbx)
    jz .Lrpm_live
    movl $TA_MOCK, %edi
    call pm_sp@PLT
    movq %rax, (%r12)
    movq %rax, (%r13)
    jmp .Lrpm_ret
.Lrpm_live:
    leaq TS_PCFG(%rbx), %rdi
    call pm_provider_detect@PLT
    movl %eax, %r14d
    movq (TS_PCFG + OFF_PCFG_PNAME)(%rbx), %rax
    testq %rax, %rax
    jz .Lrpm_pdef
    cmpb $0, (%rax)
    jne .Lrpm_pset
.Lrpm_pdef:
    movl $TA_OAI, %edi
    movl $TA_ANTH, %ecx
    cmpl $1, %r14d
    cmovel %ecx, %edi
    call pm_sp@PLT
.Lrpm_pset:
    movq %rax, (%r12)
    leaq TS_MODBUF(%rbx), %rax
    cmpb $0, (%rax)
    jne .Lrpm_sm
    movq (TS_PCFG + OFF_PCFG_MODEL)(%rbx), %rax
    testq %rax, %rax
    jz .Lrpm_env
    cmpb $0, (%rax)
    jne .Lrpm_sm
.Lrpm_env:
    movl $TA_ENV_PIMOD, %edi
    call pm_senv@PLT
    testq %rax, %rax
    jz .Lrpm_def
    cmpb $0, (%rax)
    jne .Lrpm_sm
.Lrpm_def:
    movl $TA_DEF_OMOD, %edi
    movl $TA_DEF_AMOD, %ecx
    cmpl $1, %r14d
    cmovel %ecx, %edi
    call pm_sp@PLT
.Lrpm_sm:
    movq %rax, (%r13)
.Lrpm_ret:
    addq $8, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Lfmt_ctxw:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movl %esi, %r12d
    testl %r12d, %r12d
    jnz .Lfcw_chk
    movl $200000, %r12d
.Lfcw_chk:
    cmpl $1000000, %r12d
    jae .Lfcw_m
    movl %r12d, %eax
    xorl %edx, %edx
    movl $1000, %ecx
    divl %ecx
    movl %eax, %r12d
    movl $TA_CTX_K, %edi
    call pm_sp@PLT
    movq %rbx, %rdi
    movl $16, %esi
    movq %rax, %rdx
    movl %r12d, %ecx
    xorl %eax, %eax
    call snprintf@PLT
    jmp .Lfcw_ret
.Lfcw_m:
    movl %r12d, %eax
    xorl %edx, %edx
    movl $100000, %ecx
    divl %ecx
    xorl %edx, %edx
    movl $10, %ecx
    divl %ecx
    movl %eax, %r12d
    movl %edx, %r13d
    movl $TA_CTX_M, %edi
    call pm_sp@PLT
    movq %rbx, %rdi
    movl $16, %esi
    movq %rax, %rdx
    movl %r12d, %ecx
    movl %r13d, %r8d
    xorl %eax, %eax
    call snprintf@PLT
.Lfcw_ret:
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Lci_contains:
    testq %rsi, %rsi
    jz .Lcic_yes
    cmpb $0, (%rsi)
    je .Lcic_yes
    testq %rdi, %rdi
    jz .Lcic_no
.Lcic_out:
    cmpb $0, (%rdi)
    je .Lcic_no
    xorl %ecx, %ecx
.Lcic_in:
    movzbl (%rsi, %rcx), %eax
    testl %eax, %eax
    jz .Lcic_yes
    movzbl (%rdi, %rcx), %edx
    testl %edx, %edx
    jz .Lcic_no
    leal -0x41(%rax), %r8d
    cmpl $26, %r8d
    leal 0x20(%rax), %r9d
    cmovbl %r9d, %eax
    leal -0x41(%rdx), %r8d
    cmpl $26, %r8d
    leal 0x20(%rdx), %r9d
    cmovbl %r9d, %edx
    cmpl %edx, %eax
    jne .Lcic_nx
    incq %rcx
    jmp .Lcic_in
.Lcic_nx:
    incq %rdi
    jmp .Lcic_out
.Lcic_yes:
    movl $1, %eax
    ret
.Lcic_no:
    xorl %eax, %eax
    ret

.p2align 4
.Lapply_entry:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    testq %r12, %r12
    jz .Lae_ret
    movl OFF_ME_KIND(%r12), %eax
    movl %eax, (TS_PCFG + OFF_PCFG_KIND)(%rbx)
    leaq OFF_ME_URL(%r12), %rax
    movq %rax, (TS_PCFG + OFF_PCFG_URL)(%rbx)
    leaq OFF_ME_WIRE(%r12), %rax
    movq %rax, (TS_PCFG + OFF_PCFG_MODEL)(%rbx)
    leaq OFF_ME_PROV(%r12), %rax
    movq %rax, (TS_PCFG + OFF_PCFG_PNAME)(%rbx)
    leaq OFF_ME_ENVK(%r12), %rax
    xorl %ecx, %ecx
    cmpb $0, (%rax)
    cmoveq %rcx, %rax
    movq %rax, (TS_PCFG + OFF_PCFG_KEYENV)(%rbx)
    leaq OFF_ME_ACMD(%r12), %rax
    xorl %ecx, %ecx
    cmpb $0, (%rax)
    cmoveq %rcx, %rax
    movq %rax, (TS_PCFG + OFF_PCFG_ACMD)(%rbx)
    movl OFF_ME_CTXW(%r12), %eax
    movl %eax, (TS_PCFG + OFF_PCFG_CTXW)(%rbx)
    movzbl OFF_ME_ASRC(%r12), %eax
    movb %al, (TS_PCFG + OFF_PCFG_ASRC)(%rbx)
    movb $0, TS_MODBUF(%rbx)
    movq %rbx, %rdi
    movl $2, %esi
    movl $TA_SWFMT, %edx
    leaq OFF_ME_PROV(%r12), %rcx
    leaq OFF_ME_ID(%r12), %r8
    leaq OFF_ME_URL(%r12), %r9
    call .Lnotice_fmt
.Lae_ret:
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.p2align 4
.Lpicker_refilter:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $32, %rsp
    movq %rdi, %rbx
    call .Lcat_ensure
    movq OFF_CAT_ENT(%rax), %rcx
    movq OFF_CAT_CNT(%rax), %rdx
    movq %rcx, 0(%rsp)
    movq %rdx, 8(%rsp)
    xorl %r12d, %r12d
    xorl %r13d, %r13d
    leaq TS_PICK_Q(%rbx), %r14
.Lpr_l:
    cmpq 8(%rsp), %r13
    jae .Lpr_done
    cmpl $512, %r12d
    jae .Lpr_done
    imulq $SZ_PM_ME, %r13, %r15
    addq 0(%rsp), %r15
    cmpb $0, (%r14)
    je .Lpr_hit
    leaq OFF_ME_PROV(%r15), %rdi
    movq %r14, %rsi
    call .Lci_contains
    testl %eax, %eax
    jnz .Lpr_hit
    leaq OFF_ME_ID(%r15), %rdi
    movq %r14, %rsi
    call .Lci_contains
    testl %eax, %eax
    jnz .Lpr_hit
    leaq OFF_ME_WIRE(%r15), %rdi
    movq %r14, %rsi
    call .Lci_contains
    testl %eax, %eax
    jnz .Lpr_hit
    leaq OFF_ME_SRC(%r15), %rdi
    movq %r14, %rsi
    call .Lci_contains
    testl %eax, %eax
    jz .Lpr_nx
.Lpr_hit:
    movl %r12d, %eax
    movw %r13w, TS_PICK_IDX(%rbx, %rax, 2)
    incl %r12d
.Lpr_nx:
    incq %r13
    jmp .Lpr_l
.Lpr_done:
    movq %rbx, %rdi
    movl %r12d, %esi
    call .Lpick_clamp
    addq $32, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Lset_pick_query:
    pushq %rbx
    movq %rdi, %rbx
    testq %rsi, %rsi
    jz .Lspq_d
    cmpb $0, (%rsi)
    je .Lspq_d
    leaq TS_PICK_Q(%rbx), %rdi
    movl $62, %edx
    call pm_strcpy_n@PLT
    leaq TS_PICK_Q(%rbx), %rdi
    call strlen@PLT
    movl %eax, TS_PICK_QLEN(%rbx)
.Lspq_d:
    popq %rbx
    ret

.p2align 4
.Lpicker_open:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $16, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movl $1, %esi
    call .Lreset_pick
    movq %rbx, %rdi
    movq %r12, %rsi
    call .Lset_pick_query
    movq %rbx, %rdi
    call .Lpicker_refilter
    testq %r12, %r12
    jnz .Lpo_ret
    movq (TS_PCFG + OFF_PCFG_MODEL)(%rbx), %r12
    testq %r12, %r12
    jz .Lpo_ret
    movq TS_CAT(%rbx), %rax
    movq OFF_CAT_ENT(%rax), %r13
    movl TS_PICK_CNT(%rbx), %r14d
    xorl %r15d, %r15d
.Lpo_fl:
    cmpl %r14d, %r15d
    jae .Lpo_ret
    movl %r15d, %eax
    movzwl TS_PICK_IDX(%rbx, %rax, 2), %eax
    imulq $SZ_PM_ME, %rax, %rax
    leaq OFF_ME_WIRE(%r13, %rax), %rdi
    movq %r12, %rsi
    call strcasecmp@PLT
    testl %eax, %eax
    jnz .Lpo_fnx
    movl %r15d, TS_PICK_SEL(%rbx)
    leal -4(%r15d), %eax
    xorl %ecx, %ecx
    cmpl $4, %r15d
    cmovbel %ecx, %eax
    movl %eax, TS_PICK_SCROLL(%rbx)
    jmp .Lpo_ret
.Lpo_fnx:
    incl %r15d
    jmp .Lpo_fl
.Lpo_ret:
    addq $16, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Loa_cb_show:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    testq %r13, %r13
    jz .Loas_ret
    movq %r13, %rdi
    call pthread_mutex_lock@PLT
    testq %rbx, %rbx
    jz .Loas_uc
    leaq OFF_TOA_URL(%r13), %rdi
    movq %rbx, %rsi
    movl $511, %edx
    call pm_strcpy_n@PLT
.Loas_uc:
    testq %r12, %r12
    jz .Loas_drt
    leaq OFF_TOA_UCODE(%r13), %rdi
    movq %r12, %rsi
    movl $63, %edx
    call pm_strcpy_n@PLT
.Loas_drt:
    movl $1, OFF_TOA_UI_DIRTY(%r13)
    movq %r13, %rdi
    call pthread_mutex_unlock@PLT
.Loas_ret:
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Loa_cb_status:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    testq %r12, %r12
    jz .Loast_ret
    movq %r12, %rdi
    call pthread_mutex_lock@PLT
    testq %rbx, %rbx
    jz .Loast_drt
    leaq OFF_TOA_STATUS(%r12), %rdi
    movq %rbx, %rsi
    movl $255, %edx
    call pm_strcpy_n@PLT
.Loast_drt:
    movl $1, OFF_TOA_UI_DIRTY(%r12)
    movq %r12, %rdi
    call pthread_mutex_unlock@PLT
.Loast_ret:
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.p2align 4
.Loa_cb_pasted:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    testq %r13, %r13
    jz .Loap_0
    testq %rbx, %rbx
    jz .Loap_0
    testq %r12, %r12
    jz .Loap_0
    movq %r13, %rdi
    call pthread_mutex_lock@PLT
    cmpl $0, OFF_TOA_HAS_PASTE(%r13)
    jz .Loap_u0
    movq %rbx, %rdi
    leaq OFF_TOA_PASTE(%r13), %rsi
    leaq -1(%r12), %rdx
    call pm_strcpy_n@PLT
    leaq OFF_TOA_PASTE(%r13), %rdi
    movl $1024, %esi
    call pm_zero@PLT
    movl $0, OFF_TOA_HAS_PASTE(%r13)
    movq %r13, %rdi
    call pthread_mutex_unlock@PLT
    movl $1, %eax
    jmp .Loap_ret
.Loap_u0:
    movq %r13, %rdi
    call pthread_mutex_unlock@PLT
.Loap_0:
    xorl %eax, %eax
.Loap_ret:
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Loa_worker_fn:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    leaq OFF_TOA_PROV(%rbx), %rdi
    leaq OFF_TOA_UI(%rbx), %rsi
    leaq OFF_TOA_SIG(%rbx), %rdx
    leaq OFF_TOA_CRED(%rbx), %rcx
    call pm_oauth_login@PLT
    movl %eax, %r12d
    movq %rbx, %rdi
    call pthread_mutex_lock@PLT
    movl %r12d, OFF_TOA_RC(%rbx)
    movl $1, OFF_TOA_DONE(%rbx)
    movl $1, OFF_TOA_UI_DIRTY(%rbx)
    movq %rbx, %rdi
    call pthread_mutex_unlock@PLT
    xorl %eax, %eax
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.p2align 4
.Llogin_oauth_cleanup:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq TS_LOGIN_PTR(%rdi), %rbx
    testq %rbx, %rbx
    jz .Lloc_ret
    movq TL_OA_PTR(%rbx), %r12
    testq %r12, %r12
    jz .Lloc_ret
    cmpl $0, OFF_TOA_ACTIVE(%r12)
    jz .Lloc_des
    movb $1, OFF_TOA_SIG(%r12)
    mfence
    movq OFF_TOA_TH(%r12), %rdi
    xorl %esi, %esi
    call pthread_join@PLT
    movl $0, OFF_TOA_ACTIVE(%r12)
.Lloc_des:
    movq %r12, %rdi
    call pthread_mutex_destroy@PLT
    movq %r12, %rdi
    movl $SZ_TUI_OAUTH, %esi
    call pm_zero_free@PLT
    movq $0, TL_OA_PTR(%rbx)
.Lloc_ret:
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Llogin_start_oauth:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r14
    call .Llogin_oauth_cleanup
    movq %rbx, %rdi
    call .Llogin_ensure
    movq %rax, %r12
    movl $1, %edi
    movl $SZ_TUI_OAUTH, %esi
    call calloc@PLT
    movq %rax, %r13
    testq %r13, %r13
    jz .Llso_fail
    movq %r13, TL_OA_PTR(%r12)
    movq %r13, %rdi
    xorl %esi, %esi
    call pthread_mutex_init@PLT
    leaq (TL_PROV + OFF_PM_ID)(%r12), %rsi
    testq %r14, %r14
    cmovneq %r14, %rsi
    leaq OFF_TOA_PROV(%r13), %rdi
    movl $47, %edx
    call pm_strcpy_n@PLT
    leaq .Loa_cb_show(%rip), %rax
    movq %rax, (OFF_TOA_UI + OFF_OAUI_SHOW)(%r13)
    leaq .Loa_cb_status(%rip), %rax
    movq %rax, (OFF_TOA_UI + OFF_OAUI_STATUS)(%r13)
    leaq .Loa_cb_pasted(%rip), %rax
    movq %rax, (OFF_TOA_UI + OFF_OAUI_PASTED)(%r13)
    movq %r13, (OFF_TOA_UI + OFF_OAUI_CTX)(%r13)
    movq %rbx, %rdi
    call .Lclear_inbuf
    movl $6, TS_PICK_ON(%rbx)
    movq %r12, %rdi
    movl $1, %esi
    movl $TA_OA_PROMPT, %edx
    call .Lprompt_set
    movq %rbx, %rdi
    movl $1, %esi
    movl $TA_OA_START, %edx
    leaq (TL_PROV + OFF_PM_NAME)(%r12), %rcx
    call .Lnotice_fmt
    movl $1, OFF_TOA_ACTIVE(%r13)
    leaq OFF_TOA_TH(%r13), %rdi
    xorl %esi, %esi
    leaq .Loa_worker_fn(%rip), %rdx
    movq %r13, %rcx
    call pthread_create@PLT
    testl %eax, %eax
    jz .Llso_ret
    movl $0, OFF_TOA_ACTIVE(%r13)
    movq %rbx, %rdi
    call .Llogin_oauth_cleanup
.Llso_fail:
    movl $0, TS_PICK_ON(%rbx)
    movq %rbx, %rdi
    movl $3, %esi
    movl $TA_OA_FAIL, %edx
    call .Lnotice_id
.Llso_ret:
    addq $8, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Llogin_oauth_paste:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq TS_LOGIN_PTR(%rbx), %rax
    testq %rax, %rax
    jz .Llop_z
    movq TL_OA_PTR(%rax), %r12
    testq %r12, %r12
    jz .Llop_z
    movq TS_INLEN(%rbx), %r13
    testq %r13, %r13
    jz .Llop_z
    movl $1023, %eax
    cmpq %rax, %r13
    cmovaq %rax, %r13
    movq %r12, %rdi
    call pthread_mutex_lock@PLT
    leaq OFF_TOA_PASTE(%r12), %rdi
    leaq TS_INBUF(%rbx), %rsi
    movq %r13, %rdx
    call memcpy@PLT
    movb $0, OFF_TOA_PASTE(%r12, %r13)
    movl $1, OFF_TOA_HAS_PASTE(%r12)
    movq %r12, %rdi
    call pthread_mutex_unlock@PLT
.Llop_z:
    movq %rbx, %rdi
    call .Lclear_inbuf
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Llogin_oauth_tick:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    movq %rdi, %rbx
    movq TS_LOGIN_PTR(%rbx), %r12
    testq %r12, %r12
    jz .Llot_ret
    movq TL_OA_PTR(%r12), %r13
    testq %r13, %r13
    jz .Llot_ret
    movq %r13, %rdi
    call pthread_mutex_lock@PLT
    cmpl $0, OFF_TOA_UI_DIRTY(%r13)
    jz .Llot_chk_done
    movl $0, OFF_TOA_UI_DIRTY(%r13)
    cmpb $0, OFF_TOA_UCODE(%r13)
    je .Llot_n_url
    cmpb $0, OFF_TOA_URL(%r13)
    je .Llot_n_st
    movq %rbx, %rdi
    movl $1, %esi
    movl $TA_OA_DEV, %edx
    leaq OFF_TOA_URL(%r13), %rcx
    leaq OFF_TOA_UCODE(%r13), %r8
    call .Lnotice_fmt
    jmp .Llot_chk_done
.Llot_n_url:
    cmpb $0, OFF_TOA_URL(%r13)
    je .Llot_n_st
    movq %rbx, %rdi
    movl $1, %esi
    movl $TA_OA_URL, %edx
    leaq OFF_TOA_URL(%r13), %rcx
    call .Lnotice_fmt
    jmp .Llot_chk_done
.Llot_n_st:
    cmpb $0, OFF_TOA_STATUS(%r13)
    je .Llot_chk_done
    movq %rbx, %rdi
    movl $1, %esi
    leaq OFF_TOA_STATUS(%r13), %rdx
    call .Lset_notice
.Llot_chk_done:
    movl OFF_TOA_DONE(%r13), %r14d
    movl OFF_TOA_RC(%r13), %r15d
    movq %r13, %rdi
    call pthread_mutex_unlock@PLT
    testl %r14d, %r14d
    jz .Llot_ret
    movq OFF_TOA_TH(%r13), %rdi
    xorl %esi, %esi
    call pthread_join@PLT
    movl $0, OFF_TOA_ACTIVE(%r13)
    testl %r15d, %r15d
    jnz .Llot_err
    movq %rbx, %rdi
    movq %r12, %rsi
    leaq OFF_TOA_CRED(%r13), %rdx
    call .Llogin_save_cred
    jmp .Llot_finish
.Llot_err:
    cmpb $0, OFF_TOA_SIG(%r13)
    je .Llot_err_msg
    movq %rbx, %rdi
    movl $1, %esi
    movl $TA_LG_CANC, %edx
    call .Lnotice_id
    jmp .Llot_finish
.Llot_err_msg:
    cmpb $0, OFF_TOA_STATUS(%r13)
    je .Llot_err_def
    movq %rbx, %rdi
    movl $3, %esi
    leaq OFF_TOA_STATUS(%r13), %rdx
    call .Lset_notice
    jmp .Llot_finish
.Llot_err_def:
    movq %rbx, %rdi
    movl $3, %esi
    movl $TA_OA_FAIL, %edx
    call .Lnotice_id
.Llot_finish:
    movq %rbx, %rdi
    call .Llogin_oauth_cleanup
    movq %rbx, %rdi
    call .Lclear_inbuf
    movl $0, TS_PICK_ON(%rbx)
    movl $0, TL_MASK(%r12)
.Llot_ret:
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Llogin_ensure:
    movq TS_LOGIN_PTR(%rdi), %rax
    testq %rax, %rax
    jnz .Lle_ret
    pushq %rbx
    movq %rdi, %rbx
    movl $1, %edi
    movl $SZ_TUI_LOGIN, %esi
    call calloc@PLT
    movq %rax, TS_LOGIN_PTR(%rbx)
    popq %rbx
.Lle_ret:
    ret

.p2align 4
.Llogin_cancel:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    call .Llogin_oauth_cleanup
    movq %rbx, %rdi
    call .Lclear_inbuf
    movl $0, TS_PICK_ON(%rbx)
    movq TS_LOGIN_PTR(%rbx), %r12
    testq %r12, %r12
    jz .Llc_ret
    leaq TL_CRED(%r12), %rdi
    call pm_auth_zero_cred@PLT
    movl $0, TL_MASK(%r12)
    movl $0, TL_STEP(%r12)
.Llc_ret:
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.p2align 4
.Llogin_refilter:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $336, %rsp
    movq %rdi, %rbx
    xorl %r12d, %r12d
    leaq TS_PICK_Q(%rbx), %r15
    cmpl $3, TS_PICK_ON(%rbx)
    je .Llr_logout
    call pm_auth_provider_count@PLT
    movq %rax, %r13
    xorl %r14d, %r14d
.Llr_ll:
    cmpq %r13, %r14
    jae .Llr_done
    cmpl $512, %r12d
    jae .Llr_done
    movq %r14, %rdi
    movq %rsp, %rsi
    call pm_auth_provider_get@PLT
    testl %eax, %eax
    jz .Llr_lnx
    cmpb $0, (%r15)
    je .Llr_lhit
    leaq OFF_PM_ID(%rsp), %rdi
    movq %r15, %rsi
    call .Lci_contains
    testl %eax, %eax
    jnz .Llr_lhit
    leaq OFF_PM_NAME(%rsp), %rdi
    movq %r15, %rsi
    call .Lci_contains
    testl %eax, %eax
    jz .Llr_lnx
.Llr_lhit:
    movl %r12d, %eax
    movw %r14w, TS_PICK_IDX(%rbx, %rax, 2)
    incl %r12d
.Llr_lnx:
    incq %r14
    jmp .Llr_ll
.Llr_logout:
    movq %rbx, %rdi
    call .Llogin_ensure
    movq %rax, %r13
    movl TL_LO_CNT(%r13), %eax
    movl %eax, 320(%rsp)
    xorl %r14d, %r14d
.Llr_ol:
    cmpl 320(%rsp), %r14d
    jae .Llr_done
    cmpb $0, (%r15)
    je .Llr_ohit
    imulq $48, %r14, %rdi
    leaq TL_LO_IDS(%r13, %rdi), %rdi
    movq %r15, %rsi
    call .Lci_contains
    testl %eax, %eax
    jz .Llr_onx
.Llr_ohit:
    movl %r12d, %eax
    movw %r14w, TS_PICK_IDX(%rbx, %rax, 2)
    incl %r12d
.Llr_onx:
    incq %r14
    jmp .Llr_ol
.Llr_done:
    movq %rbx, %rdi
    movl %r12d, %esi
    call .Lpick_clamp
    addq $336, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Llogin_list_load:
    pushq %rbx
    call .Llogin_ensure
    movq %rax, %rbx
    leaq TL_LO_IDS(%rbx), %rdi
    leaq TL_LO_TYPES(%rbx), %rsi
    movl $64, %edx
    call pm_auth_list@PLT
    movl %eax, TL_LO_CNT(%rbx)
    popq %rbx
    ret

.p2align 4
.Llogin_open:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    call .Llogin_list_load
    movq %rbx, %rdi
    movl $2, %esi
    call .Lreset_pick
    movq %rbx, %rdi
    movq %r12, %rsi
    call .Lset_pick_query
    movq %rbx, %rdi
    call .Llogin_refilter
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.p2align 4
.Llogout_open:
    pushq %rbx
    movq %rdi, %rbx
    call .Llogin_list_load
    testl %eax, %eax
    jnz .Lloo_show
    movq %rbx, %rdi
    movl $1, %esi
    movl $TA_LO_NONE, %edx
    call .Lnotice_id
    popq %rbx
    ret
.Lloo_show:
    movq %rbx, %rdi
    movl $3, %esi
    call .Lreset_pick
    movq %rbx, %rdi
    call .Llogin_refilter
    popq %rbx
    ret

.p2align 4
.Llogin_start_prov:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    movq %rdi, %rbx
    movl %esi, %r12d
    call .Llogin_ensure
    movq %rax, %r13
    movl %r12d, %edi
    leaq TL_PROV(%r13), %rsi
    call pm_auth_provider_get@PLT
    testl %eax, %eax
    jz .Llsp_ret
    leaq TL_CRED(%r13), %rdi
    call pm_auth_zero_cred@PLT
    movl $0, TL_STEP(%r13)
    movl $0, TL_METH(%r13)
    movl (TL_PROV + OFF_PM_FLAGS)(%r13), %r14d
    movl (TL_PROV + OFF_PM_KIND)(%r13), %r15d
    testl $PM_PFLAG_HONESTY_V, %r14d
    jz .Llsp_chk_unsup
    movl $TA_LG_HON, %edx
    jmp .Llsp_refuse
.Llsp_chk_unsup:
    testl $PM_PFLAG_UNSUP_V, %r14d
    jz .Llsp_enter
    movl $TA_LG_UNSUP, %edx
    movl $TA_LG_CLS, %eax
    testl %r15d, %r15d
    cmovel %eax, %edx
.Llsp_refuse:
    movl $0, TS_PICK_ON(%rbx)
    movq %rbx, %rdi
    movl $3, %esi
    leaq (TL_PROV + OFF_PM_NAME)(%r13), %rcx
    call .Lnotice_fmt
    jmp .Llsp_ret
.Llsp_enter:
    movq %rbx, %rdi
    call .Lclear_inbuf
    movl $1, (TL_CRED + OFF_AC_TYPE)(%r13)
    testl $(PM_PFLAG_CLOUD_V | PM_PFLAG_OAUTH_V), %r14d
    jz .Llsp_no_meth
    movl $3, %eax
    testl $PM_PFLAG_CLOUD_V, %r14d
    jnz .Llsp_meth_go
    movl $2, %eax
    movl $3, %ecx
    cmpl $9, %r15d
    cmovel %ecx, %eax
.Llsp_meth_go:
    movl %eax, TL_MCNT(%r13)
    movl %eax, TS_PICK_CNT(%rbx)
    movq %rbx, %rdi
    movl $4, %esi
    call .Lreset_pick
    jmp .Llsp_ret
.Llsp_no_meth:
    movl $5, TS_PICK_ON(%rbx)
    movl $1, %esi
    movl $TA_LG_P_KEY, %edx
    cmpl $4, %r15d
    je .Llsp_pset
    testl $PM_PFLAG_EXTRA_URL_V, %r14d
    jz .Llsp_pset
    xorl %esi, %esi
    movl $TA_LG_P_URL, %edx
.Llsp_pset:
    movq %r13, %rdi
    call .Lprompt_set
.Llsp_ret:
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Llogin_pick_method:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    movq %rdi, %rbx
    movl %esi, %r12d
    call .Llogin_ensure
    movq %rax, %r13
    movl %r12d, TL_METH(%r13)
    movl $0, TL_STEP(%r13)
    leaq TL_CRED(%r13), %rdi
    call pm_auth_zero_cred@PLT
    movl $1, (TL_CRED + OFF_AC_TYPE)(%r13)
    movq %rbx, %rdi
    call .Lclear_inbuf
    movl (TL_PROV + OFF_PM_KIND)(%r13), %r14d
    movl (TL_PROV + OFF_PM_FLAGS)(%r13), %r15d
    testl $PM_PFLAG_OAUTH_V, %r15d
    jz .Llpm_cloud
    testl %r12d, %r12d
    jnz .Llpm_oa_nz
    movq %rbx, %rdi
    xorl %esi, %esi
    call .Llogin_start_oauth
    jmp .Llpm_ret
.Llpm_oa_nz:
    testl $PM_PFLAG_API_KEY_V, %r15d
    jnz .Llpm_oa_rad
    movl $TA_ID_CODEX_DEV, %edi
    jmp .Llpm_oa_dev
.Llpm_oa_rad:
    cmpl $9, %r14d
    jne .Llpm_oa_key
    cmpl $1, %r12d
    jne .Llpm_oa_key
    movl $TA_ID_RAD_DEV, %edi
.Llpm_oa_dev:
    call pm_sp@PLT
    movq %rbx, %rdi
    movq %rax, %rsi
    call .Llogin_start_oauth
    jmp .Llpm_ret
.Llpm_oa_key:
    movl $1, %esi
    movl $TA_LG_P_KEY, %edx
    jmp .Llpm_setp
.Llpm_cloud:
    cmpl $8, %r14d
    je .Llpm_br
    movl $1, %esi
    movl $TA_LG_P_KEY, %edx
    testl %r12d, %r12d
    jz .Llpm_setp
    xorl %esi, %esi
    movl $TA_LG_P_VPROJ, %edx
    jmp .Llpm_setp
.Llpm_br:
    movl $1, %esi
    movl $TA_LG_P_BRTOK, %edx
    testl %r12d, %r12d
    jz .Llpm_setp
    xorl %esi, %esi
    movl $TA_LG_P_BRCH, %edx
    movl $TA_LG_P_BRPF, %eax
    cmpl $1, %r12d
    cmovel %eax, %edx
.Llpm_setp:
    movl $5, TS_PICK_ON(%rbx)
    movq %r13, %rdi
    call .Lprompt_set
.Llpm_ret:
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Llogin_on_input:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $1040, %rsp
    movq %rdi, %rbx
    call .Llogin_ensure
    movq %rax, %r12
    movq TS_INLEN(%rbx), %r13
    movl $1023, %eax
    cmpq %rax, %r13
    cmovaq %rax, %r13
    movq %rsp, %rdi
    leaq TS_INBUF(%rbx), %rsi
    movq %r13, %rdx
    call memcpy@PLT
    movb $0, (%rsp, %r13)
    movq %rbx, %rdi
    call .Lclear_inbuf
    movl (TL_PROV + OFF_PM_FLAGS)(%r12), %eax
    movl TL_STEP(%r12), %ecx
    movl (TL_PROV + OFF_PM_KIND)(%r12), %edx
    testl $PM_PFLAG_CLOUD_V, %eax
    jnz .Lloi_cloud
    cmpl $4, %edx
    je .Lloi_azure
    testl $PM_PFLAG_EXTRA_URL_V, %eax
    jnz .Lloi_llama
    testl %ecx, %ecx
    jz .Lloi_std0
    cmpl $1, %ecx
    jne .Lloi_cf2
    movl $2, %r14d
    movl $3, %edx
    testl $PM_PFLAG_CF_GW_V, %eax
    cmovnel %edx, %r14d
    jmp .Lloi_exec
.Lloi_std0:
    xorl %r14d, %r14d
    testl $(PM_PFLAG_CF_ACCT_V | PM_PFLAG_CF_GW_V), %eax
    setne %r14b
    jmp .Lloi_exec
.Lloi_cf2:
    movl $4, %r14d
    jmp .Lloi_exec
.Lloi_llama:
    leal 5(%ecx), %r14d
    jmp .Lloi_exec
.Lloi_azure:
    leal 7(%ecx), %r14d
    jmp .Lloi_exec
.Lloi_cloud:
    movl TL_METH(%r12), %eax
    cmpl $8, %edx
    je .Lloi_br
    testl %eax, %eax
    jz .Lloi_vx_ak
    testl %ecx, %ecx
    jz .Lloi_vx0
    cmpl $1, %ecx
    jne .Lloi_vx2
    movl $10, %r14d
    movl $11, %edx
    cmpl $2, %eax
    cmovel %edx, %r14d
    jmp .Lloi_exec
.Lloi_vx_ak:
    xorl %r14d, %r14d
    jmp .Lloi_exec
.Lloi_vx0:
    movl $9, %r14d
    jmp .Lloi_exec
.Lloi_vx2:
    movl $12, %r14d
    jmp .Lloi_exec
.Lloi_br:
    cmpl $2, %eax
    je .Lloi_save
    testl %ecx, %ecx
    jnz .Lloi_br1
    leal 13(%eax), %r14d
    jmp .Lloi_exec
.Lloi_br1:
    movl $15, %r14d
.Lloi_exec:
    movl $TA_LOGIN_STEPS, %edi
    call pm_sp@PLT
    movl %r14d, %ecx
    leaq (%rax, %rcx, 8), %r14
    movzwl 0(%r14), %r15d
    movl %r15d, %eax
    andl $3, %eax
    movq %rsp, %rcx
    testq %r13, %r13
    jnz .Lloi_have_val
    testl %eax, %eax
    jz .Lloi_empty_err
    cmpl $1, %eax
    je .Lloi_save
    movzwl 4(%r14), %edi
    call pm_sp@PLT
    movq %rax, %rcx
.Lloi_have_val:
    testl $4, %r15d
    jz .Lloi_do_env
    movq %r12, %rdi
    movq %rcx, %rsi
    call .Lset_cred_key
    jmp .Lloi_post
.Lloi_do_env:
    movq %rcx, 1024(%rsp)
    movzwl 2(%r14), %edx
    testl $16, %r15d
    jz .Lloi_env_slot
    movq %rcx, %rdi
    movl $TA_HTTP_PFX, %esi
    call pm_sstarts@PLT
    movl $TA_ENV_AZRES, %edx
    movl $TA_ENV_AZURL, %ecx
    testl %eax, %eax
    cmovnel %ecx, %edx
.Lloi_env_slot:
    movl %r15d, %esi
    shrl $5, %esi
    andl $3, %esi
    testl $8, %r15d
    jz .Lloi_env_go
    movl (TL_CRED + OFF_AC_ENV_CNT)(%r12), %esi
.Lloi_env_go:
    movq %r12, %rdi
    movq 1024(%rsp), %rcx
    call .Lset_cred_env
.Lloi_post:
    movzwl 6(%r14), %edx
    testl %edx, %edx
    jz .Lloi_save
    movl %r15d, %eax
    shrl $8, %eax
    andl $3, %eax
    movl %eax, TL_STEP(%r12)
    movl %r15d, %esi
    shrl $7, %esi
    andl $1, %esi
    movq %r12, %rdi
    call .Lprompt_set
    jmp .Lloi_zret
.Lloi_save:
    movq %rsp, %rdi
    movl $1024, %esi
    call pm_zero@PLT
    movq %rbx, %rdi
    movq %r12, %rsi
    leaq TL_CRED(%r12), %rdx
    call .Llogin_save_cred
    leaq TL_CRED(%r12), %rdi
    call pm_auth_zero_cred@PLT
    movl $0, TS_PICK_ON(%rbx)
    movl $0, TL_MASK(%r12)
    movl $0, TL_STEP(%r12)
    jmp .Lloi_ret
.Lloi_empty_err:
    movq %rbx, %rdi
    call .Llogin_cancel
    movq %rbx, %rdi
    movl $3, %esi
    movl $TA_LG_EMPTY, %edx
    call .Lnotice_id
.Lloi_zret:
    movq %rsp, %rdi
    movl $1024, %esi
    call pm_zero@PLT
.Lloi_ret:
    addq $1040, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Ldraw_picker:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $648, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movl %edx, 560(%rsp)
    movl %ecx, 564(%rsp)
    movl %r8d, 568(%rsp)
    movq %r12, %rdi
    movl %ecx, %esi
    movl $PAL_BMUTED, %edx
    call .Lhline_pal
    leaq TS_PICK_Q(%rbx), %rax
    cmpb $0, (%rax)
    jne .Ldp_hq
    movl $TA_PK_ALL, %edi
    call pm_sp@PLT
.Ldp_hq:
    movl TS_PICK_ON(%rbx), %ecx
    cmpl $4, %ecx
    jne .Ldp_htbl
    movq TS_LOGIN_PTR(%rbx), %rax
    leaq (TL_PROV + OFF_PM_NAME)(%rax), %rax
.Ldp_htbl:
    movq %rax, 576(%rsp)
    decl %ecx
    movl %ecx, 584(%rsp)
    movl $TA_PK_HDRS, %edi
    call pm_sp@PLT
    movl 584(%rsp), %ecx
    movzwl (%rax, %rcx, 2), %edi
    call pm_sp@PLT
    leaq 32(%rsp), %rdi
    movl $192, %esi
    movq %rax, %rdx
    movq 576(%rsp), %rcx
    movl TS_PICK_CNT(%rbx), %r8d
    xorl %eax, %eax
    call snprintf@PLT
    movq %r12, %rdi
    movl $1, %esi
    movl 564(%rsp), %edx
    incl %edx
    movl 560(%rsp), %ecx
    subl $2, %ecx
    leaq 32(%rsp), %r8
    movl $PAL_ACCENT, %r9d
    movl $PAL_DEF, 0(%rsp)
    movl $PM_ATTR_BOLD, 8(%rsp)
    call .Ldraw_cstr
    movl 568(%rsp), %eax
    subl $2, %eax
    movl %eax, 568(%rsp)
    movl TS_PICK_SCROLL(%rbx), %r13d
    movl TS_PICK_SEL(%rbx), %r14d
    cmpl %r13d, %r14d
    cmovbl %r14d, %r13d
    leal (%r13d, %eax), %ecx
    cmpl %ecx, %r14d
    jb .Ldp_sc_ok
    movl %r14d, %r13d
    subl %eax, %r13d
    incl %r13d
.Ldp_sc_ok:
    movl %r13d, TS_PICK_SCROLL(%rbx)
    movl TS_PICK_CNT(%rbx), %eax
    movl %eax, 588(%rsp)
    movl TS_PICK_ON(%rbx), %eax
    movl %eax, 592(%rsp)
    movq $0, 600(%rsp)
    cmpl $1, %eax
    jne .Ldp_l_init
    movq TS_CAT(%rbx), %rax
    movq OFF_CAT_ENT(%rax), %rax
    movq %rax, 600(%rsp)
.Ldp_l_init:
    xorl %r15d, %r15d
.Ldp_l:
    cmpl 568(%rsp), %r15d
    jae .Ldp_ret
    leal (%r13d, %r15d), %eax
    cmpl 588(%rsp), %eax
    jae .Ldp_ret
    movl %eax, 596(%rsp)
    movl 564(%rsp), %ecx
    leal 2(%ecx, %r15d), %ecx
    movl %ecx, 608(%rsp)
    movl $PAL_DEF, %edx
    movl $PAL_USER_BG, %ecx
    cmpl %r14d, %eax
    cmovel %ecx, %edx
    movl %edx, 612(%rsp)
    testl %edx, %edx
    jz .Ldp_dispatch
    movq %r12, %rdi
    movl 608(%rsp), %esi
    call .Lfill_pal_row
.Ldp_dispatch:
    movl 596(%rsp), %eax
    movl $TA_PK_SP, %edi
    movl $TA_PK_ARW, %ecx
    cmpl %r14d, %eax
    cmovel %ecx, %edi
    call pm_sp@PLT
    movq %rax, 616(%rsp)
    movl 596(%rsp), %eax
    movzwl TS_PICK_IDX(%rbx, %rax, 2), %ecx
    movl %ecx, 624(%rsp)
    movl 592(%rsp), %eax
    cmpl $2, %eax
    je .Ldp_row_login
    cmpl $3, %eax
    je .Ldp_row_logout
    cmpl $4, %eax
    je .Ldp_row_meth
    imulq $SZ_PM_ME, %rcx, %rax
    addq 600(%rsp), %rax
    movq %rax, 632(%rsp)
    leaq 224(%rsp), %rdi
    movl OFF_ME_CTXW(%rax), %esi
    call .Lfmt_ctxw
    movl $TA_PK_ROW, %edi
    call pm_sp@PLT
    movq 632(%rsp), %r10
    leaq 32(%rsp), %rdi
    movl $160, %esi
    movq %rax, %rdx
    movq 616(%rsp), %rcx
    leaq OFF_ME_PROV(%r10), %r8
    leaq OFF_ME_ID(%r10), %r9
    leaq 224(%rsp), %rax
    movq %rax, 0(%rsp)
    leaq OFF_ME_SRC(%r10), %rax
    movq %rax, 8(%rsp)
    xorl %eax, %eax
    call snprintf@PLT
    jmp .Ldp_row_draw
.Ldp_row_login:
    movl %ecx, %edi
    leaq 240(%rsp), %rsi
    call pm_auth_provider_get@PLT
    movl (240 + OFF_PM_FLAGS)(%rsp), %eax
    movl $TA_ST_API, %ecx
    movl $TA_ST_OA, %edx
    testl $PM_PFLAG_OAUTH_V, %eax
    cmovnel %edx, %ecx
    testl $PM_PFLAG_HONESTY_V, %eax
    jz .Ldp_rl_u
    movl $TA_ST_DIS, %ecx
    jmp .Ldp_rl_fmt
.Ldp_rl_u:
    testl $PM_PFLAG_UNSUP_V, %eax
    jz .Ldp_rl_env
    movl $TA_ST_UNS, %ecx
    jmp .Ldp_rl_fmt
.Ldp_rl_env:
    movl %ecx, 628(%rsp)
    movq TS_LOGIN_PTR(%rbx), %rax
    testq %rax, %rax
    jz .Ldp_rl_env2
    movl TL_LO_CNT(%rax), %ecx
    movl %ecx, 632(%rsp)
    movl $0, 636(%rsp)
.Ldp_rl_sl:
    movl 636(%rsp), %eax
    cmpl 632(%rsp), %eax
    jae .Ldp_rl_env2
    movq TS_LOGIN_PTR(%rbx), %rdx
    imulq $48, %rax, %rax
    leaq TL_LO_IDS(%rdx, %rax), %rdi
    leaq (240 + OFF_PM_ID)(%rsp), %rsi
    call strcasecmp@PLT
    testl %eax, %eax
    jnz .Ldp_rl_snx
    movl $TA_ST_STO, %ecx
    jmp .Ldp_rl_fmt
.Ldp_rl_snx:
    incl 636(%rsp)
    jmp .Ldp_rl_sl
.Ldp_rl_env2:
    movl 628(%rsp), %ecx
    cmpb $0, (240 + OFF_PM_ENVK)(%rsp)
    je .Ldp_rl_fmt
    leaq (240 + OFF_PM_ENVK)(%rsp), %rdi
    call getenv@PLT
    movl 628(%rsp), %ecx
    testq %rax, %rax
    jz .Ldp_rl_fmt
    cmpb $0, (%rax)
    je .Ldp_rl_fmt
    movl $TA_ST_ENV, %ecx
.Ldp_rl_fmt:
    movl %ecx, %edi
    call pm_sp@PLT
    movq %rax, 632(%rsp)
    movl $TA_LG_ROW, %edi
    call pm_sp@PLT
    leaq 32(%rsp), %rdi
    movl $160, %esi
    movq %rax, %rdx
    movq 616(%rsp), %rcx
    leaq (240 + OFF_PM_NAME)(%rsp), %r8
    leaq (240 + OFF_PM_ID)(%rsp), %r9
    movq 632(%rsp), %rax
    movq %rax, 0(%rsp)
    xorl %eax, %eax
    call snprintf@PLT
    jmp .Ldp_row_draw
.Ldp_row_logout:
    movq TS_LOGIN_PTR(%rbx), %rdx
    movl 624(%rsp), %eax
    movzbl TL_LO_TYPES(%rdx, %rax), %ecx
    movl $TA_ST_API, %edi
    movl $TA_ST_OA, %r8d
    cmpl $2, %ecx
    cmovel %r8d, %edi
    call pm_sp@PLT
    movq %rax, 632(%rsp)
    movl $TA_LO_ROW, %edi
    call pm_sp@PLT
    movq TS_LOGIN_PTR(%rbx), %r10
    movl 624(%rsp), %r8d
    imulq $48, %r8, %r8
    leaq TL_LO_IDS(%r10, %r8), %r8
    leaq 32(%rsp), %rdi
    movl $160, %esi
    movq %rax, %rdx
    movq 616(%rsp), %rcx
    movq 632(%rsp), %r9
    xorl %eax, %eax
    call snprintf@PLT
    jmp .Ldp_row_draw
.Ldp_row_meth:
    movq TS_LOGIN_PTR(%rbx), %rdx
    movl (TL_PROV + OFF_PM_FLAGS)(%rdx), %eax
    movl (TL_PROV + OFF_PM_KIND)(%rdx), %ecx
    testl $PM_PFLAG_OAUTH_V, %eax
    jz .Ldp_rm_cloud
    xorl %edx, %edx
    testl $PM_PFLAG_API_KEY_V, %eax
    jz .Ldp_rm_lu
    movl $1, %r8d
    cmpl $9, %ecx
    cmovnel %r8d, %edx
    jmp .Ldp_rm_lu
.Ldp_rm_cloud:
    movl $3, %edx
    movl $2, %r8d
    cmpl $8, %ecx
    cmovel %r8d, %edx
.Ldp_rm_lu:
    leal (%edx, %edx, 2), %edx
    addl 596(%rsp), %edx
    movl %edx, 628(%rsp)
    movl $TA_METH_TBL, %edi
    call pm_sp@PLT
    movl 628(%rsp), %ecx
    movzwl (%rax, %rcx, 2), %edi
    call pm_sp@PLT
    movq %rax, 632(%rsp)
    movl $TA_MT_ROW, %edi
    call pm_sp@PLT
    leaq 32(%rsp), %rdi
    movl $160, %esi
    movq %rax, %rdx
    movq 616(%rsp), %rcx
    movq 632(%rsp), %r8
    xorl %eax, %eax
    call snprintf@PLT
.Ldp_row_draw:
    movl 596(%rsp), %eax
    movl $PAL_TEXT, %r9d
    movl $PAL_ACCENT, %ecx
    cmpl %r14d, %eax
    cmovel %ecx, %r9d
    xorl %edx, %edx
    movl $PM_ATTR_BOLD, %ecx
    cmpl %r14d, %eax
    cmovel %ecx, %edx
    movl 612(%rsp), %eax
    movl %eax, 0(%rsp)
    movl %edx, 8(%rsp)
    movq %r12, %rdi
    movl $1, %esi
    movl 608(%rsp), %edx
    movl 560(%rsp), %ecx
    subl $2, %ecx
    leaq 32(%rsp), %r8
    call .Ldraw_cstr
    incl %r15d
    jmp .Ldp_l
.Ldp_ret:
    addq $648, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lpush_vl:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $24, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movl %edx, %r13d
    movl %ecx, %r14d
    movl %r8d, 0(%rsp)
    movl %r9d, 4(%rsp)
    movl 16(%rbp), %eax
    movl %eax, 8(%rsp)
    movq TS_VLCNT(%rbx), %rax
    movq TS_VLCAP(%rbx), %rcx
    cmpq %rcx, %rax
    jb .Lpvl_put
    shlq $1, %rcx
    movl $256, %edx
    testq %rcx, %rcx
    cmovzq %rdx, %rcx
    movq %rcx, %r15
    movq TS_VLPTR(%rbx), %rdi
    movq %r15, %rsi
    shlq $5, %rsi
    call realloc@PLT
    testq %rax, %rax
    jz .Lpvl_ret
    movq %rax, TS_VLPTR(%rbx)
    movq %r15, TS_VLCAP(%rbx)
.Lpvl_put:
    movq TS_VLCNT(%rbx), %rax
    movq TS_VLPTR(%rbx), %rcx
    movq %rax, %rdx
    shlq $5, %rdx
    addq %rdx, %rcx
    movq %r12, VL_TEXT(%rcx)
    movl %r13d, VL_LEN(%rcx)
    movl %r14d, VL_KIND(%rcx)
    movl 0(%rsp), %edx
    movl %edx, VL_FG(%rcx)
    movl 4(%rsp), %edx
    movl %edx, VL_BG(%rcx)
    movl 8(%rsp), %edx
    movl %edx, VL_ATTR(%rcx)
    incq %rax
    movq %rax, TS_VLCNT(%rbx)
.Lpvl_ret:
    addq $24, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lpush_vl0:
    subq $24, %rsp
    movl %ecx, %r9d
    movl %edx, %r8d
    movl %esi, %ecx
    xorl %esi, %esi
    xorl %edx, %edx
    movl $0, 0(%rsp)
    call .Lpush_vl
    addq $24, %rsp
    ret

.p2align 4
.Lpush_blank:
    xorl %esi, %esi
    movl $PAL_DEF, %edx
    movl $PAL_DEF, %ecx
    jmp .Lpush_vl0

.p2align 4
.Lpush_wrapped:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $88, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    cmpl $8, %ecx
    movl $8, %eax
    cmovbl %eax, %ecx
    movl %ecx, 16(%rsp)
    movl %r8d, 20(%rsp)
    movl %r9d, 24(%rsp)
    movl 16(%rbp), %eax
    movl %eax, 28(%rsp)
    movl 24(%rbp), %eax
    movl %eax, 32(%rsp)
    movl 32(%rbp), %eax
    movl %eax, 36(%rsp)
    xorl %r14d, %r14d
    xorl %r15d, %r15d
    testq %r13, %r13
    jz .Lpw_empty
.Lpw_outer:
    cmpq %r13, %r14
    jae .Lpw_done
    movq %r14, %rax
.Lpw_findnl:
    cmpq %r13, %rax
    jae .Lpw_have_nl
    cmpb $0x0a, (%r12, %rax)
    je .Lpw_have_nl
    incq %rax
    jmp .Lpw_findnl
.Lpw_have_nl:
    movq %rax, %rcx
    cmpq %r14, %rcx
    jbe .Lpw_seg
    cmpb $0x0d, -1(%r12, %rcx)
    jne .Lpw_seg
    decq %rcx
.Lpw_seg:
    movq %rax, 40(%rsp)
    movq %rcx, 48(%rsp)
    movq %r14, %rdx
.Lpw_wrap:
    movq 48(%rsp), %rcx
    movq %rcx, %rsi
    subq %rdx, %rsi
    movl 36(%rsp), %eax
    testl %eax, %eax
    jz .Lpw_nolim
    cmpl %eax, %r15d
    jae .Lpw_count_rem
.Lpw_nolim:
    movl 16(%rsp), %eax
    cmpq %rax, %rsi
    jbe .Lpw_emit
    movq %rax, %rsi
    movq %rsi, %r8
    leaq -20(%rsi), %r9
    xorl %eax, %eax
    cmpq $20, %rsi
    cmovbeq %rax, %r9
.Lpw_spback:
    cmpq %r9, %r8
    jbe .Lpw_emit
    decq %r8
    leaq (%rdx, %r8), %rax
    cmpb $0x20, (%r12, %rax)
    jne .Lpw_spback
    movq %r8, %rsi
.Lpw_emit:
    movq %rdx, 56(%rsp)
    movq %rsi, 64(%rsp)
    movq %rbx, %rdi
    leaq (%r12, %rdx), %rsi
    movl 64(%rsp), %edx
    movl 20(%rsp), %ecx
    movl 24(%rsp), %r8d
    movl 28(%rsp), %r9d
    movl 32(%rsp), %eax
    movl %eax, 0(%rsp)
    call .Lpush_vl
    incl %r15d
    movq 56(%rsp), %rdx
    addq 64(%rsp), %rdx
    cmpq 48(%rsp), %rdx
    jae .Lpw_nextnl
    cmpb $0x20, (%r12, %rdx)
    jne .Lpw_wrap
    incq %rdx
    jmp .Lpw_wrap
.Lpw_nextnl:
    movq 40(%rsp), %rax
    leaq 1(%rax), %r14
    jmp .Lpw_outer
.Lpw_count_rem:
    movl $1, %eax
.Lpw_cr_l:
    cmpq %r13, %r14
    jae .Lpw_ret
    cmpb $0x0a, (%r12, %r14)
    sete %cl
    movzbl %cl, %ecx
    addl %ecx, %eax
    incq %r14
    jmp .Lpw_cr_l
.Lpw_empty:
    movq %rbx, %rdi
    xorl %esi, %esi
    xorl %edx, %edx
    movl 20(%rsp), %ecx
    movl 24(%rsp), %r8d
    movl 28(%rsp), %r9d
    movl 32(%rsp), %eax
    movl %eax, 0(%rsp)
    call .Lpush_vl
.Lpw_done:
    xorl %eax, %eax
.Lpw_ret:
    addq $88, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lpush_md_text:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $48, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movl %ecx, 32(%rsp)
    xorl %r14d, %r14d
    xorl %r15d, %r15d
.Lpmd_l:
    cmpq %r13, %r14
    jae .Lpmd_d
    movq %r14, %rax
.Lpmd_nl:
    cmpq %r13, %rax
    jae .Lpmd_hn
    cmpb $0x0a, (%r12, %rax)
    je .Lpmd_hn
    incq %rax
    jmp .Lpmd_nl
.Lpmd_hn:
    movq %rax, 40(%rsp)
    movq %rax, %rcx
    cmpq %r14, %rcx
    jbe .Lpmd_chkf
    cmpb $0x0d, -1(%r12, %rcx)
    jne .Lpmd_chkf
    decq %rcx
.Lpmd_chkf:
    subq %r14, %rcx
    leal 6(%r15d), %r8d
    cmpq $3, %rcx
    jb .Lpmd_emit
    leaq (%r12, %r14), %rdx
    cmpw $0x6060, (%rdx)
    jne .Lpmd_emit
    cmpb $0x60, 2(%rdx)
    jne .Lpmd_emit
    xorl $1, %r15d
    movl $6, %r8d
.Lpmd_emit:
    movq %rbx, %rdi
    leaq (%r12, %r14), %rsi
    movq %rcx, %rdx
    movl 32(%rsp), %ecx
    movl $PAL_TEXT, %r9d
    movl $PAL_DEF, 0(%rsp)
    movl $0, 8(%rsp)
    movl $0, 16(%rsp)
    call .Lpush_wrapped
    movq 40(%rsp), %rax
    leaq 1(%rax), %r14
    jmp .Lpmd_l
.Lpmd_d:
    addq $48, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Larena_fmt_id:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    movl %esi, %r12d
    movq %rdx, %r13
    movq %rcx, %r14
    leaq TS_FARENA(%rdi), %rdi
    movl $256, %esi
    movl $8, %edx
    call pm_arena_alloc@PLT
    movq %rax, %rbx
    testq %rbx, %rbx
    jz .Laf_null
    movl %r12d, %edi
    call pm_sp@PLT
    movq %rbx, %rdi
    movl $256, %esi
    movq %rax, %rdx
    movq %r13, %rcx
    movq %r14, %r8
    xorl %eax, %eax
    call snprintf@PLT
    testl %eax, %eax
    movl $0, %ecx
    cmovll %ecx, %eax
    cmpl $255, %eax
    movl $255, %ecx
    cmovgl %ecx, %eax
    movslq %eax, %rdx
    movq %rbx, %rax
    jmp .Laf_ret
.Laf_null:
    xorl %eax, %eax
    xorl %edx, %edx
.Laf_ret:
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Lpush_fmt_vl:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $24, %rsp
    movq %rdi, %rbx
    movl %r8d, %r12d
    movl %r9d, %r13d
    movl 16(%rbp), %r14d
    movl 24(%rbp), %r15d
    call .Larena_fmt_id
    testq %rax, %rax
    jz .Lpfv_d
    movq %rbx, %rdi
    movq %rax, %rsi
    movl %r12d, %ecx
    movl %r13d, %r8d
    movl %r14d, %r9d
    movl %r15d, 0(%rsp)
    call .Lpush_vl
.Lpfv_d:
    addq $24, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lpush_cstr_id:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $24, %rsp
    movq %rdi, %rbx
    movl %edx, %r12d
    movl %ecx, %r13d
    movl %esi, %edi
    call pm_sp@PLT
    movq %rax, %r14
    movq %r14, %rdi
    call strlen@PLT
    movq %rbx, %rdi
    movq %r14, %rsi
    movl %eax, %edx
    movl %r12d, %ecx
    movl %r13d, %r8d
    movl $PAL_DEF, %r9d
    movl $0, 0(%rsp)
    call .Lpush_vl
    addq $24, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Lbuild_vlines:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $72, %rsp
    movq %rdi, %rbx
    movq $0, TS_VLCNT(%rbx)
    leal -2(%esi), %r12d
    cmpl $16, %r12d
    movl $16, %eax
    cmovbl %eax, %r12d
    leaq TS_FARENA(%rbx), %rdi
    call pm_arena_reset@PLT
    movq %rbx, %rdi
    call .Lpush_blank
    movl $1, %r13d
.Lbv_mk:
    movq %rbx, %rdi
    movl %r13d, %esi
    movl $PAL_DIM, %edx
    movl $PAL_DEF, %ecx
    call .Lpush_vl0
    incl %r13d
    cmpl $4, %r13d
    jb .Lbv_mk
    movq %rbx, %rdi
    call .Lpush_blank
    cmpl $0, TS_EXPAND(%rbx)
    jnz .Lbv_exp
    movq %rbx, %rdi
    movl $TA_HDR_MORE, %esi
    movl $4, %edx
    movl $PAL_DIM, %ecx
    call .Lpush_cstr_id
    jmp .Lbv_onb
.Lbv_exp:
    movq %rbx, %rdi
    movl $TA_EXP1, %esi
    movl $4, %edx
    movl $PAL_DIM, %ecx
    call .Lpush_cstr_id
    movq %rbx, %rdi
    movl $TA_EXP2, %esi
    movl $4, %edx
    movl $PAL_MUTED, %ecx
    call .Lpush_cstr_id
    movq %rbx, %rdi
    movl $TA_EXP3, %esi
    movl $4, %edx
    movl $PAL_DIM, %ecx
    call .Lpush_cstr_id
.Lbv_onb:
    movq %rbx, %rdi
    movl $TA_HDR_ONB, %esi
    movl $4, %edx
    movl $PAL_DIM, %ecx
    call .Lpush_cstr_id
    movq TS_AGENT(%rbx), %rax
    testq %rax, %rax
    jz .Lbv_stream
    movq OFF_AG_MSGS(%rax), %rcx
    movq OFF_AG_MSG_CNT(%rax), %rdx
    movq %rcx, 32(%rsp)
    movq %rdx, 40(%rsp)
    xorl %r13d, %r13d
.Lbv_mloop:
    cmpq 40(%rsp), %r13
    jae .Lbv_stream
    imulq $SZ_PM_MSG, %r13, %r14
    addq 32(%rsp), %r14
    movl OFF_MSG_ROLE(%r14), %eax
    cmpl $1, %eax
    je .Lbv_user
    cmpl $2, %eax
    je .Lbv_asst
    cmpl $3, %eax
    je .Lbv_tool
    jmp .Lbv_mnext
.Lbv_user:
    movq %rbx, %rdi
    call .Lpush_blank
    movq %rbx, %rdi
    movl $5, %esi
    movl $PAL_TEXT, %edx
    movl $PAL_USER_BG, %ecx
    call .Lpush_vl0
    movq %rbx, %rdi
    movq OFF_MSG_TEXT(%r14), %rsi
    movq OFF_MSG_TEXT_LEN(%r14), %rdx
    movl %r12d, %ecx
    movl $5, %r8d
    movl $PAL_TEXT, %r9d
    movl $PAL_USER_BG, 0(%rsp)
    movl $0, 8(%rsp)
    movl $0, 16(%rsp)
    call .Lpush_wrapped
    movq %rbx, %rdi
    movl $5, %esi
    movl $PAL_TEXT, %edx
    movl $PAL_USER_BG, %ecx
    call .Lpush_vl0
    jmp .Lbv_mnext
.Lbv_asst:
    cmpq $0, OFF_MSG_TEXT_LEN(%r14)
    jnz .Lbv_asst_go
    cmpq $0, OFF_MSG_ERRMSG(%r14)
    jnz .Lbv_asst_err
    jmp .Lbv_mnext
.Lbv_asst_go:
    movq %rbx, %rdi
    call .Lpush_blank
    movq %rbx, %rdi
    movq OFF_MSG_TEXT(%r14), %rsi
    movq OFF_MSG_TEXT_LEN(%r14), %rdx
    movl %r12d, %ecx
    call .Lpush_md_text
.Lbv_asst_err:
    movq OFF_MSG_ERRMSG(%r14), %rax
    testq %rax, %rax
    jz .Lbv_mnext
    cmpb $0, (%rax)
    je .Lbv_mnext
    movq %rax, 48(%rsp)
    movq %rbx, %rdi
    call .Lpush_blank
    movq %rbx, %rdi
    movl $TA_ERRFMT, %esi
    movq 48(%rsp), %rdx
    xorl %ecx, %ecx
    call .Larena_fmt_id
    testq %rax, %rax
    jz .Lbv_mnext
    movq %rbx, %rdi
    movq %rax, %rsi
    movl %r12d, %ecx
    movl $10, %r8d
    movl $PAL_ERR, %r9d
    movl $PAL_TERR_BG, 0(%rsp)
    movl $PM_ATTR_BOLD, 8(%rsp)
    movl $0, 16(%rsp)
    call .Lpush_wrapped
    jmp .Lbv_mnext
.Lbv_tool:
    movq %rbx, %rdi
    call .Lpush_blank
    movzbl OFF_MSG_IS_ERR(%r14), %eax
    movl %eax, 48(%rsp)
    movl $PAL_TOK_BG, %r15d
    movl $PAL_TERR_BG, %ecx
    testl %eax, %eax
    cmovnel %ecx, %r15d
    movl $TA_TOOL_DEF, %edi
    call pm_sp@PLT
    movq OFF_MSG_TNAME(%r14), %rcx
    testq %rcx, %rcx
    cmovzq %rax, %rcx
    movq %rcx, 56(%rsp)
    movl $TA_OK, %edi
    movl $TA_ERR, %ecx
    cmpl $0, 48(%rsp)
    cmovnel %ecx, %edi
    call pm_sp@PLT
    movq %rbx, %rdi
    movl $TA_THDR, %esi
    movq 56(%rsp), %rdx
    movq %rax, %rcx
    movl $8, %r8d
    movl $PAL_TEXT, %r9d
    movl %r15d, 0(%rsp)
    movl $PM_ATTR_BOLD, 8(%rsp)
    call .Lpush_fmt_vl
.Lbv_tbody:
    movq OFF_MSG_TEXT_LEN(%r14), %rdx
    testq %rdx, %rdx
    jz .Lbv_mnext
    movl $4, %eax
    movl $20, %ecx
    cmpl $0, TS_EXPAND(%rbx)
    cmovnel %ecx, %eax
    movl %eax, 16(%rsp)
    movl $PAL_MUTED, %r9d
    movl $PAL_ERR, %ecx
    cmpl $0, 48(%rsp)
    cmovnel %ecx, %r9d
    movq %rbx, %rdi
    movq OFF_MSG_TEXT(%r14), %rsi
    movl %r12d, %ecx
    movl $9, %r8d
    movl %r15d, 0(%rsp)
    movl $0, 8(%rsp)
    call .Lpush_wrapped
    testl %eax, %eax
    jz .Lbv_mnext
    movl %eax, %edx
    movq %rbx, %rdi
    movl $TA_MOREL, %esi
    xorl %ecx, %ecx
    movl $9, %r8d
    movl $PAL_DIM, %r9d
    movl %r15d, 0(%rsp)
    movl $0, 8(%rsp)
    call .Lpush_fmt_vl
.Lbv_mnext:
    incq %r13
    jmp .Lbv_mloop
.Lbv_stream:
    cmpl $0, TS_STREAMING(%rbx)
    jz .Lbv_notice
    movq (TS_SBUF + OFF_BUF_LEN)(%rbx), %rdx
    testq %rdx, %rdx
    jz .Lbv_actool
    movq %rbx, %rdi
    call .Lpush_blank
    movq %rbx, %rdi
    movq (TS_SBUF + OFF_BUF_DATA)(%rbx), %rsi
    movq (TS_SBUF + OFF_BUF_LEN)(%rbx), %rdx
    movl %r12d, %ecx
    call .Lpush_md_text
.Lbv_actool:
    cmpb $0, TS_ACTOOL(%rbx)
    je .Lbv_notice
    movq %rbx, %rdi
    call .Lpush_blank
    movq %rbx, %rdi
    movl $TA_TRUN, %esi
    leaq TS_ACTOOL(%rbx), %rdx
    xorl %ecx, %ecx
    movl $8, %r8d
    movl $PAL_TEXT, %r9d
    movl $PAL_TPEND_BG, 0(%rsp)
    movl $PM_ATTR_BOLD, 8(%rsp)
    call .Lpush_fmt_vl
.Lbv_notice:
    movl TS_NKIND(%rbx), %eax
    testl %eax, %eax
    jz .Lbv_done
    cmpb $0, TS_NOTICE(%rbx)
    je .Lbv_done
    movl %eax, 48(%rsp)
    movq %rbx, %rdi
    call .Lpush_blank
    movl 48(%rsp), %eax
    movl $PAL_TPEND_BG, %r14d
    movl $PAL_TEXT, %r15d
    cmpl $2, %eax
    jne .Lbv_nc3
    movl $PAL_TOK_BG, %r14d
    movl $PAL_OK, %r15d
    jmp .Lbv_nc_emit
.Lbv_nc3:
    cmpl $3, %eax
    jne .Lbv_nc_emit
    movl $PAL_TERR_BG, %r14d
    movl $PAL_ERR, %r15d
.Lbv_nc_emit:
    leaq TS_NOTICE(%rbx), %rdi
    call strlen@PLT
    movq %rbx, %rdi
    leaq TS_NOTICE(%rbx), %rsi
    movq %rax, %rdx
    movl %r12d, %ecx
    movl $10, %r8d
    movl %r15d, %r9d
    movl %r14d, 0(%rsp)
    movl $0, 8(%rsp)
    movl $12, 16(%rsp)
    call .Lpush_wrapped
.Lbv_done:
    addq $72, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Ldraw_mark_row:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $32, %rsp
    movq %rdi, %rbx
    movl %esi, %r12d
    movl %edx, %r13d
    movl OFF_SCR_COLS(%rbx), %eax
    movl %eax, 16(%rsp)
    movl $TA_MARK_TBL, %edi
    call pm_sp@PLT
    movq %rax, %r14
    movl $9, %r15d
.Ldmr_l:
    testl %r15d, %r15d
    jz .Ldmr_d
    movzbl 0(%r14), %eax
    cmpl %r13d, %eax
    jne .Ldmr_nx
    movzbl 2(%r14), %eax
    testl $0x80, %eax
    jz .Ldmr_wfix
    andl $0x7f, %eax
    movl 16(%rsp), %ecx
    subl %eax, %ecx
    jle .Ldmr_nx
    movl %ecx, %eax
.Ldmr_wfix:
    movl %eax, 20(%rsp)
    movzwl 6(%r14), %edi
    call pm_sp@PLT
    movq %rbx, %rdi
    movzbl 1(%r14), %esi
    movl %r12d, %edx
    movl 20(%rsp), %ecx
    movq %rax, %r8
    movzbl 3(%r14), %r9d
    movl $PAL_DEF, 0(%rsp)
    movzbl 4(%r14), %eax
    movl %eax, 8(%rsp)
    call .Ldraw_cstr
.Ldmr_nx:
    addq $8, %r14
    decl %r15d
    jmp .Ldmr_l
.Ldmr_d:
    addq $32, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Lrender_state:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $488, %rsp
    movq %rdi, %rbx
    movq TS_SCR(%rbx), %r12
    movl $PAL_DEF, %edi
    call .Lpal
    movq %r12, %rdi
    movl %eax, %esi
    call pm_tui_clear@PLT
    movl OFF_SCR_COLS(%r12), %r13d
    movl OFF_SCR_ROWS(%r12), %r14d
    leal -5(%r14d), %r15d
    cmpl $6, %r14d
    movl $1, %eax
    cmovbl %eax, %r15d
    movl $0, 412(%rsp)
    movl TS_PICK_ON(%rbx), %eax
    testl %eax, %eax
    jz .Lrs_bld
    cmpl $5, %eax
    jae .Lrs_bld
    cmpl $12, %r14d
    jb .Lrs_bld
    leal -7(%r14d), %ecx
    movl $12, %eax
    cmpl %eax, %ecx
    cmoval %eax, %ecx
    movl %ecx, 412(%rsp)
    subl %ecx, %r15d
.Lrs_bld:
    movq %rbx, %rdi
    movl %r13d, %esi
    call .Lbuild_vlines
    movq TS_VLCNT(%rbx), %rax
    movq %rax, 416(%rsp)
    xorl %ecx, %ecx
    movl %r15d, %edx
    cmpq %rdx, %rax
    jbe .Lrs_sc0
    subq %rdx, %rax
    movl TS_SCROLL(%rbx), %ecx
    cmpq %rax, %rcx
    cmovaq %rax, %rcx
    movl %ecx, TS_SCROLL(%rbx)
    subq %rcx, %rax
    movq %rax, %rcx
    jmp .Lrs_vloop_init
.Lrs_sc0:
    movl $0, TS_SCROLL(%rbx)
.Lrs_vloop_init:
    movq %rcx, 424(%rsp)
    movl $0, 432(%rsp)
.Lrs_vloop:
    movl 432(%rsp), %ecx
    cmpl %r15d, %ecx
    jae .Lrs_editor
    movq 424(%rsp), %rax
    addq %rcx, %rax
    cmpq 416(%rsp), %rax
    jae .Lrs_editor
    movq TS_VLPTR(%rbx), %rdx
    shlq $5, %rax
    addq %rax, %rdx
    movq %rdx, 440(%rsp)
    movl VL_KIND(%rdx), %eax
    testl %eax, %eax
    jz .Lrs_vnext
    leal -1(%eax), %esi
    cmpl $3, %esi
    jb .Lrs_km_go
    cmpl $6, %eax
    je .Lrs_kmd
    cmpl $7, %eax
    je .Lrs_kmd
    movl VL_BG(%rdx), %edx
    testl %edx, %edx
    jz .Lrs_ktxt
    movq %r12, %rdi
    movl %ecx, %esi
    call .Lfill_pal_row
.Lrs_ktxt:
    movq 440(%rsp), %rdx
    movl VL_LEN(%rdx), %r9d
    testl %r9d, %r9d
    jz .Lrs_vnext
    movl VL_FG(%rdx), %eax
    movl %eax, 0(%rsp)
    movl VL_BG(%rdx), %eax
    movl %eax, 8(%rsp)
    movl VL_ATTR(%rdx), %eax
    movl %eax, 16(%rsp)
    movq %r12, %rdi
    movl $1, %esi
    movl 432(%rsp), %edx
    leal -2(%r13d), %ecx
    movq 440(%rsp), %rax
    movq VL_TEXT(%rax), %r8
    call .Ldraw_t
    jmp .Lrs_vnext
.Lrs_km_go:
    movq %r12, %rdi
    movl %esi, %edx
    movl %ecx, %esi
    call .Ldraw_mark_row
    jmp .Lrs_vnext
.Lrs_kmd:
    subl $6, %eax
    movl %eax, 448(%rsp)
    movl $PAL_DEF, %edi
    call .Lpal
    movl 448(%rsp), %ecx
    movl %ecx, 0(%rsp)
    movl %eax, 8(%rsp)
    movq 440(%rsp), %rax
    movq %r12, %rdi
    movl $1, %esi
    movl 432(%rsp), %edx
    leal -2(%r13d), %ecx
    movq VL_TEXT(%rax), %r8
    movl VL_LEN(%rax), %r9d
    call pm_tui_draw_markdown_line@PLT
.Lrs_vnext:
    incl 432(%rsp)
    jmp .Lrs_vloop
.Lrs_editor:
    movl 412(%rsp), %r8d
    testl %r8d, %r8d
    jz .Lrs_ed_go
    movq %rbx, %rdi
    movq %r12, %rsi
    movl %r13d, %edx
    movl %r15d, %ecx
    call .Ldraw_picker
.Lrs_ed_go:
    cmpl $5, %r14d
    jb .Lrs_emit
    movl $PAL_BACCENT, %r15d
    cmpq $0, TS_INLEN(%rbx)
    jz .Lrs_rcol
    cmpb $0x21, TS_INBUF(%rbx)
    movl $PAL_BORDER, %eax
    cmovel %eax, %r15d
.Lrs_rcol:
    leal -5(%r14d), %eax
    movl %eax, 432(%rsp)
    movq %r12, %rdi
    movl %eax, %esi
    movl %r15d, %edx
    call .Lhline_pal
    cmpl $0, TS_STREAMING(%rbx)
    jz .Lrs_top_sc
    movl $TA_SPIN, %edi
    call pm_sp@PLT
    movl TS_SPIN(%rbx), %ecx
    andl $7, %ecx
    leaq (%rax, %rcx, 4), %rcx
    movq %rcx, 440(%rsp)
    movl $TA_WORK, %edi
    call pm_sp@PLT
    leaq 32(%rsp), %rdi
    movl $96, %esi
    movq %rax, %rdx
    movq 440(%rsp), %rcx
    xorl %eax, %eax
    call snprintf@PLT
    leaq 32(%rsp), %r8
    movl $PAL_ACCENT, %r9d
    xorl %eax, %eax
    jmp .Lrs_top_draw
.Lrs_top_sc:
    cmpl $0, TS_SCROLL(%rbx)
    jz .Lrs_top_sl
    movl $TA_SCROLLED, %edi
    movl $PAL_MUTED, %r9d
    jmp .Lrs_top_id
.Lrs_top_sl:
    cmpl $5, TS_PICK_ON(%rbx)
    jb .Lrs_top_sl2
    movq TS_LOGIN_PTR(%rbx), %rax
    testq %rax, %rax
    jz .Lrs_input
    leaq TL_PROMPT(%rax), %r8
    movl $PAL_ACCENT, %r9d
    movl $PM_ATTR_BOLD, %eax
    jmp .Lrs_top_draw
.Lrs_top_sl2:
    cmpq $0, TS_INLEN(%rbx)
    jz .Lrs_input
    cmpb $0x2f, TS_INBUF(%rbx)
    jne .Lrs_input
    movl $TA_SLHINT, %edi
    movl $PAL_DIM, %r9d
.Lrs_top_id:
    movl %r9d, 448(%rsp)
    call pm_sp@PLT
    movq %rax, %r8
    movl 448(%rsp), %r9d
    xorl %eax, %eax
.Lrs_top_draw:
    movl $PAL_DEF, 0(%rsp)
    movl %eax, 8(%rsp)
    movq %r12, %rdi
    movl $2, %esi
    movl 432(%rsp), %edx
    leal -4(%r13d), %ecx
    call .Ldraw_cstr
.Lrs_input:
    leal -4(%r14d), %eax
    movl %eax, 432(%rsp)
    movq TS_INLEN(%rbx), %rcx
    movq TS_CURPOS(%rbx), %rdx
    movq %rcx, 456(%rsp)
    movq %rdx, 464(%rsp)
    leal -3(%r13d), %eax
    cmpl $4, %eax
    movl $4, %esi
    cmovbl %esi, %eax
    xorl %esi, %esi
    cmpq %rax, %rdx
    jb .Lrs_in_draw
    movq %rdx, %rsi
    subq %rax, %rsi
    incq %rsi
.Lrs_in_draw:
    movq %rsi, 440(%rsp)
    movl $0, 448(%rsp)
    cmpl $5, TS_PICK_ON(%rbx)
    jb .Lrs_in_plain
    movq TS_LOGIN_PTR(%rbx), %rax
    testq %rax, %rax
    jz .Lrs_in_plain
    movl TL_MASK(%rax), %eax
    movl %eax, 448(%rsp)
    testl %eax, %eax
    jz .Lrs_in_plain
    cmpq %rsi, %rcx
    jbe .Lrs_cur
    subq %rsi, %rcx
    leal -2(%r13d), %eax
    cmpq %rax, %rcx
    cmovaq %rax, %rcx
    movq %rcx, 472(%rsp)
    movl $0, 480(%rsp)
.Lrs_mask_l:
    movl 480(%rsp), %eax
    cmpq 472(%rsp), %rax
    jae .Lrs_cur
    movq %r12, %rdi
    leal 1(%eax), %esi
    movl 432(%rsp), %edx
    movl $0x2a, %ecx
    xorl %r8d, %r8d
    call .Lput_pal_cell
    incl 480(%rsp)
    jmp .Lrs_mask_l
.Lrs_in_plain:
    cmpq %rsi, %rcx
    jbe .Lrs_cur
    movq %rcx, %r9
    subq %rsi, %r9
    leaq TS_INBUF(%rbx, %rsi), %r8
    movl $PAL_TEXT, 0(%rsp)
    movl $PAL_DEF, 8(%rsp)
    movl $0, 16(%rsp)
    movq %r12, %rdi
    movl $1, %esi
    movl 432(%rsp), %edx
    leal -2(%r13d), %ecx
    call .Ldraw_t
.Lrs_cur:
    movq 464(%rsp), %rax
    subq 440(%rsp), %rax
    leal 1(%eax), %esi
    cmpl %r13d, %esi
    jae .Lrs_botrule
    movl $0x20, %ecx
    movq 464(%rsp), %rax
    cmpq 456(%rsp), %rax
    jae .Lrs_cur_put
    movl $0x2a, %ecx
    cmpl $0, 448(%rsp)
    jnz .Lrs_cur_put
    movzbl TS_INBUF(%rbx, %rax), %ecx
.Lrs_cur_put:
    movq %r12, %rdi
    movl 432(%rsp), %edx
    movl $PM_ATTR_REVERSE, %r8d
    call .Lput_pal_cell
.Lrs_botrule:
    leal -3(%r14d), %esi
    movq %r12, %rdi
    movl %r15d, %edx
    call .Lhline_pal
    leal -2(%r14d), %edx
    movq %r12, %rdi
    xorl %esi, %esi
    movl %r13d, %ecx
    leaq TS_CWD_DISP(%rbx), %r8
    movl $PAL_DIM, %r9d
    call .Ldraw_cstr_def
    leal -1(%r14d), %eax
    movl %eax, 432(%rsp)
    cmpq $0, TS_CTRLC_MS(%rbx)
    jz .Lrs_stats
    call pm_now_ms@PLT
    subq TS_CTRLC_MS(%rbx), %rax
    cmpq $1500, %rax
    jae .Lrs_clr_cc
    movl $TA_CC2, %edi
    call pm_sp@PLT
    movq %r12, %rdi
    xorl %esi, %esi
    movl 432(%rsp), %edx
    movl %r13d, %ecx
    movq %rax, %r8
    movl $PAL_WARN, %r9d
    call .Ldraw_cstr_def
    movl $27, %r15d
    jmp .Lrs_right_foot
.Lrs_clr_cc:
    movq $0, TS_CTRLC_MS(%rbx)
.Lrs_stats:
    movq TS_AGENT(%rbx), %rax
    xorl %ecx, %ecx
    testq %rax, %rax
    jz .Lrs_pct
    movq OFF_AG_MSGS(%rax), %rdi
    movq OFF_AG_MSG_CNT(%rax), %rsi
    call pm_estimate_context_tokens@PLT
    movq %rax, %rcx
.Lrs_pct:
    movl (TS_PCFG + OFF_PCFG_CTXW)(%rbx), %r8d
    testl %r8d, %r8d
    jnz .Lrs_pct_go
    movl $200000, %r8d
.Lrs_pct_go:
    movl %r8d, 408(%rsp)
    imulq $1000, %rcx, %rax
    xorl %edx, %edx
    divq %r8
    movl $1000, %ecx
    cmpq %rcx, %rax
    cmovaq %rcx, %rax
    xorl %edx, %edx
    movl $10, %ecx
    divq %rcx
    movq %rax, 368(%rsp)
    movq %rdx, 376(%rsp)
    leaq 384(%rsp), %rdi
    movl 408(%rsp), %esi
    call .Lfmt_ctxw
    movq TS_INTOK(%rbx), %rax
    orq TS_OUTTOK(%rbx), %rax
    jz .Lrs_st_noio
    movl $TA_ST_IO, %edi
    call pm_sp@PLT
    leaq 32(%rsp), %rdi
    movl $128, %esi
    movq %rax, %rdx
    movq TS_INTOK(%rbx), %rcx
    movq TS_OUTTOK(%rbx), %r8
    movq 368(%rsp), %r9
    movq 376(%rsp), %rax
    movq %rax, 0(%rsp)
    leaq 384(%rsp), %rax
    movq %rax, 8(%rsp)
    xorl %eax, %eax
    call snprintf@PLT
    jmp .Lrs_st_draw
.Lrs_st_noio:
    movl $TA_ST_0, %edi
    call pm_sp@PLT
    leaq 32(%rsp), %rdi
    movl $128, %esi
    movq %rax, %rdx
    movq 368(%rsp), %rcx
    movq 376(%rsp), %r8
    leaq 384(%rsp), %r9
    xorl %eax, %eax
    call snprintf@PLT
.Lrs_st_draw:
    movl %eax, %r15d
    movq %r12, %rdi
    xorl %esi, %esi
    movl 432(%rsp), %edx
    movl %r13d, %ecx
    leaq 32(%rsp), %r8
    movl $PAL_DIM, %r9d
    call .Ldraw_cstr_def
.Lrs_right_foot:
    movq %rbx, %rdi
    leaq 176(%rsp), %rsi
    leaq 184(%rsp), %rdx
    call .Lresolve_pm
    movl $TA_PMFMT, %edi
    call pm_sp@PLT
    leaq 192(%rsp), %rdi
    movl $160, %esi
    movq %rax, %rdx
    movq 176(%rsp), %rcx
    movq 184(%rsp), %r8
    xorl %eax, %eax
    call snprintf@PLT
    movl %eax, %ecx
    leal 2(%r15d, %ecx), %edx
    cmpl %r13d, %edx
    ja .Lrs_emit
    movl %r13d, %esi
    subl %ecx, %esi
    movq %r12, %rdi
    movl 432(%rsp), %edx
    leaq 192(%rsp), %r8
    movl $PAL_DIM, %r9d
    call .Ldraw_cstr_def
.Lrs_emit:
    movq %r12, %rdi
    call pm_tui_diff_and_emit@PLT
    testq %rax, %rax
    jz .Lrs_ret
    movl $1, %edi
    movq (OFF_SCR_OUTBUF + OFF_BUF_DATA)(%r12), %rsi
    movq %rax, %rdx
    call pm_write_all@PLT
.Lrs_ret:
    addq $488, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Ltui_on_agent_ev:
    pushq %rbx
    pushq %r12
    subq $24, %rsp
    movq %rdi, %rbx
    movq %rdx, %r12
    movl OFF_EV_TYPE(%rbx), %eax
    cmpl $4, %eax
    je .Ltae_mstart
    cmpl $5, %eax
    je .Ltae_mupd
    cmpl $6, %eax
    je .Ltae_mend
    cmpl $7, %eax
    je .Ltae_tstart
    cmpl $9, %eax
    je .Ltae_tend
    jmp .Ltae_poll
.Ltae_mstart:
    leaq TS_SBUF(%r12), %rdi
    call pm_buf_clear@PLT
    jmp .Ltae_draw
.Ltae_mupd:
    movq OFF_EV_MSG(%rbx), %rax
    testq %rax, %rax
    jz .Ltae_draw
    leaq TS_SBUF(%r12), %rdi
    call pm_buf_clear@PLT
    movq OFF_EV_MSG(%rbx), %rax
    movq OFF_MSG_TEXT(%rax), %rsi
    movq OFF_MSG_TEXT_LEN(%rax), %rdx
    testq %rsi, %rsi
    jz .Ltae_draw
    testq %rdx, %rdx
    jz .Ltae_draw
    leaq TS_SBUF(%r12), %rdi
    call pm_buf_append@PLT
    jmp .Ltae_draw
.Ltae_mend:
    leaq TS_SBUF(%r12), %rdi
    call pm_buf_clear@PLT
    movq OFF_EV_MSG(%rbx), %rax
    testq %rax, %rax
    jz .Ltae_draw
    cmpl $2, OFF_MSG_ROLE(%rax)
    jne .Ltae_draw
    movq (OFF_MSG_USAGE + OFF_USG_IN)(%rax), %rcx
    movq (OFF_MSG_USAGE + OFF_USG_OUT)(%rax), %rdx
    addq %rcx, TS_INTOK(%r12)
    addq %rdx, TS_OUTTOK(%r12)
    jmp .Ltae_draw
.Ltae_tstart:
    movq OFF_EV_TNAME(%rbx), %rsi
    testq %rsi, %rsi
    jz .Ltae_draw
    leaq TS_ACTOOL(%r12), %rdi
    movl $63, %edx
    call pm_strcpy_n@PLT
    jmp .Ltae_draw
.Ltae_tend:
    movb $0, TS_ACTOOL(%r12)
.Ltae_draw:
    incl TS_SPIN(%r12)
    movq %r12, %rdi
    call .Lrender_state
.Ltae_poll:
    xorl %edi, %edi
    call .Lpoll_stdin
    testl %eax, %eax
    jle .Ltae_ret
    xorl %edi, %edi
    movq %rsp, %rsi
    movl $8, %edx
    call read@PLT
    testq %rax, %rax
    jle .Ltae_ret
    movzbl 0(%rsp), %eax
    cmpl $3, %eax
    je .Ltae_ab
    cmpl $27, %eax
    jne .Ltae_ret
.Ltae_ab:
    movq TS_AGENT(%r12), %rdi
    call pm_agent_abort@PLT
.Ltae_ret:
    addq $24, %rsp
    popq %r12
    popq %rbx
    ret

.p2align 4
.Lta_pfx_match:
    pushq %rbx
    movq %rdi, %rbx
    movl %esi, %edi
    call pm_sp@PLT
    movq %rax, %rsi
    xorl %r8d, %r8d
.Ltpm_next:
    cmpb $0, (%rsi)
    je .Ltpm_no
    xorl %ecx, %ecx
.Ltpm_cmp:
    movzbl (%rsi, %rcx), %eax
    testl %eax, %eax
    jz .Ltpm_hit
    movzbl (%rbx, %rcx), %edx
    cmpl %edx, %eax
    jne .Ltpm_sk
    incq %rcx
    jmp .Ltpm_cmp
.Ltpm_sk:
    movzbl (%rsi), %eax
    incq %rsi
    testl %eax, %eax
    jnz .Ltpm_sk
    incl %r8d
    jmp .Ltpm_next
.Ltpm_no:
    movl $-1, %eax
    xorl %edx, %edx
    popq %rbx
    ret
.Ltpm_hit:
    leaq (%rbx, %rcx), %rdx
    movl %r8d, %eax
    popq %rbx
    ret

.p2align 4
.Lhandle_submit:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $1224, %rsp
    movq %rdi, %rbx
    movq TS_INLEN(%rbx), %r12
    leaq TS_INBUF(%rbx), %rsi
    movb $0, (%rsi, %r12)
    testq %r12, %r12
    jz .Lhs_done
    leaq 192(%rsp), %r13
    movq %r13, %rdi
    leaq 1(%r12), %rdx
    call memcpy@PLT
    leaq TS_LASTP(%rbx), %rdi
    movq %r13, %rsi
    leaq 1(%r12), %rdx
    call memcpy@PLT
    movq $0, TS_INLEN(%rbx)
    movq $0, TS_CURPOS(%rbx)
    movl $0, TS_SCROLL(%rbx)
    movq $0, TS_CTRLC_MS(%rbx)
    movl $0, TS_NKIND(%rbx)
    movzbl (%r13), %eax
    cmpl $0x2f, %eax
    je .Lhs_slash
    cmpl $0x21, %eax
    je .Lhs_bash
    movl $1, TS_STREAMING(%rbx)
    movq %rbx, %rdi
    call .Lrender_state
    movq TS_AGENT(%rbx), %rdi
    movq %r13, %rsi
    call pm_agent_prompt_text@PLT
    movl $0, TS_STREAMING(%rbx)
    movb $0, TS_ACTOOL(%rbx)
    leaq TS_SBUF(%rbx), %rdi
    call pm_buf_clear@PLT
    jmp .Lhs_done
.Lhs_bash:
    leaq 1(%r13), %rdx
    cmpb $0, (%rdx)
    je .Lhs_done
    leaq 32(%rsp), %rdi
    leaq TS_RAW_CWD(%rbx), %rsi
    movsd .Lconst_15_0(%rip), %xmm0
    xorl %ecx, %ecx
    xorl %r8d, %r8d
    call pm_exec_bash@PLT
    movzbl (32 + OFF_TRES_IS_ERR)(%rsp), %eax
    movl $2, %r14d
    movl $3, %ecx
    testl %eax, %eax
    cmovnel %ecx, %r14d
    movl $TA_OK, %edi
    call pm_sp@PLT
    movq (32 + OFF_TRES_TEXT)(%rsp), %rdx
    testq %rdx, %rdx
    cmovzq %rax, %rdx
    movq %rbx, %rdi
    movl %r14d, %esi
    call .Lset_notice
    leaq 32(%rsp), %rdi
    call pm_tool_result_free@PLT
    jmp .Lhs_done
.Lhs_slash:
    movq %r13, %rdi
    movl $TA_CMD_EXACT, %esi
    call pm_cstr_table_match@PLT
    testl %eax, %eax
    js .Lhs_pfx
    cmpl $2, %eax
    jb .Lhs_quit
    je .Lhs_clear
    cmpl $3, %eax
    je .Lhs_help
    cmpl $4, %eax
    je .Lhs_settings
    cmpl $5, %eax
    je .Lhs_compact
    cmpl $6, %eax
    je .Lhs_mod_pick
    cmpl $7, %eax
    je .Lhs_login_pick
    movq %rbx, %rdi
    call .Llogout_open
    jmp .Lhs_done
.Lhs_pfx:
    movq %r13, %rdi
    movl $TA_CMD_PFX, %esi
    call .Lta_pfx_match
    testl %eax, %eax
    js .Lhs_native
    movq %rdx, %r14
    testl %eax, %eax
    jz .Lhs_model
    cmpl $1, %eax
    je .Lhs_prov
    cmpl $2, %eax
    je .Lhs_sub
    cmpl $3, %eax
    je .Lhs_login_arg
    movq %r14, %rdi
    call pm_extension_load@PLT
    movl $TA_LOAD_FAILED, %edx
    movl $TA_LOADED, %ecx
    testl %eax, %eax
    cmovel %ecx, %edx
    movq %rbx, %rdi
    movl $1, %esi
    call .Lnotice_id
    jmp .Lhs_done
.Lhs_native:
    movq %r13, %rdi
    call pm_extension_dispatch@PLT
    testq %rax, %rax
    jz .Lhs_unknown
    movq %rbx, %rdi
    movl $1, %esi
    movq %rax, %rdx
    call .Lset_notice
    jmp .Lhs_done
.Lhs_unknown:
    movl $TA_UNKCMD, %edx
    jmp .Lhs_n1_id
.Lhs_login_pick:
    movq %rbx, %rdi
    xorl %esi, %esi
    call .Llogin_open
    jmp .Lhs_done
.Lhs_login_arg:
    movq %r14, %rdi
    call .Lskip_sp
    movq %rax, %r14
    cmpb $0, (%r14)
    je .Lhs_login_pick
    movq %r14, %rdi
    xorl %esi, %esi
    call pm_auth_provider_find@PLT
    testl %eax, %eax
    js .Lhs_lga_filt
    movq %rbx, %rdi
    movl %eax, %esi
    call .Llogin_start_prov
    jmp .Lhs_done
.Lhs_lga_filt:
    movq %rbx, %rdi
    movq %r14, %rsi
    call .Llogin_open
    jmp .Lhs_done
.Lhs_quit:
    movl $1, TS_QUIT(%rbx)
    jmp .Lhs_done
.Lhs_clear:
    movq TS_AGENT(%rbx), %rdi
    call pm_agent_reset@PLT
    movq $0, TS_INTOK(%rbx)
    movq $0, TS_OUTTOK(%rbx)
    movl $0, TS_NKIND(%rbx)
    jmp .Lhs_done
.Lhs_help:
    movl $TA_HELPTXT, %edx
.Lhs_n1_id:
    movq %rbx, %rdi
    movl $1, %esi
    call .Lnotice_id
    jmp .Lhs_done
.Lhs_settings:
    movq %rbx, %rdi
    leaq 0(%rsp), %rsi
    leaq 8(%rsp), %rdx
    call .Lresolve_pm
    movl $TA_DEF, %edi
    call pm_sp@PLT
    movq (TS_PCFG + OFF_PCFG_URL)(%rbx), %r9
    testq %r9, %r9
    cmovzq %rax, %r9
    movq %rbx, %rdi
    movl $1, %esi
    movl $TA_SETFMT, %edx
    movq 0(%rsp), %rcx
    movq 8(%rsp), %r8
    call .Lnotice_fmt
    jmp .Lhs_done
.Lhs_compact:
    movq TS_AGENT(%rbx), %rax
    movq OFF_AG_MSGS(%rax), %rdi
    movq OFF_AG_MSG_CNT(%rax), %rsi
    movq %rsi, 0(%rsp)
    call pm_estimate_context_tokens@PLT
    movq %rbx, %rdi
    movl $1, %esi
    movl $TA_COMPFMT, %edx
    movq 0(%rsp), %rcx
    movq %rax, %r8
    call .Lnotice_fmt
    jmp .Lhs_done
.Lhs_mod_pick:
    movq %rbx, %rdi
    xorl %esi, %esi
    call .Lpicker_open
    jmp .Lhs_done
.Lhs_model:
    movq %r14, %rdi
    call .Lskip_sp
    movq %rax, %r14
    cmpb $0, (%r14)
    je .Lhs_mod_pick
    movq %rbx, %rdi
    call .Lcat_ensure
    movq %rax, %r15
    movq %r15, %rdi
    xorl %esi, %esi
    movq %r14, %rdx
    call pm_catalog_find@PLT
    testq %rax, %rax
    jnz .Lhs_mod_apply
    movq %r15, %rdi
    movq (TS_PCFG + OFF_PCFG_PNAME)(%rbx), %rsi
    movq %r14, %rdx
    call pm_catalog_find@PLT
    testq %rax, %rax
    jnz .Lhs_mod_apply
    movq %rbx, %rdi
    movq %r14, %rsi
    call .Lpicker_open
    movl TS_PICK_CNT(%rbx), %eax
    testl %eax, %eax
    jz .Lhs_mod_manual
    cmpl $1, %eax
    jne .Lhs_done
    movl $0, TS_PICK_ON(%rbx)
    movzwl TS_PICK_IDX(%rbx), %eax
    imulq $SZ_PM_ME, %rax, %rax
    addq OFF_CAT_ENT(%r15), %rax
.Lhs_mod_apply:
    movq %rbx, %rdi
    movq %rax, %rsi
    call .Lapply_entry
    jmp .Lhs_done
.Lhs_mod_manual:
    movl $0, TS_PICK_ON(%rbx)
    leaq TS_MODBUF(%rbx), %rdi
    movq %r14, %rsi
    movl $127, %edx
    call pm_strcpy_n@PLT
    leaq TS_MODBUF(%rbx), %rcx
    movq %rcx, (TS_PCFG + OFF_PCFG_MODEL)(%rbx)
    movq %rbx, %rdi
    movl $2, %esi
    movl $TA_MODSET, %edx
    call .Lnotice_fmt
    jmp .Lhs_done
.Lhs_prov:
    movq %r14, %rdi
    call .Lskip_sp
    movq %rax, %r14
    cmpb $0, (%r14)
    je .Lhs_settings
    movq %rbx, %rdi
    call .Lcat_ensure
    movq %rax, %rdi
    movq %r14, %rsi
    xorl %edx, %edx
    call pm_catalog_find@PLT
    testq %rax, %rax
    jnz .Lhs_mod_apply
    movq %r14, %rdi
    movl $TA_ANTH, %esi
    call pm_scmp@PLT
    movl $2, %ecx
    movl $1, %edx
    testl %eax, %eax
    cmovel %edx, %ecx
    movl %ecx, (TS_PCFG + OFF_PCFG_KIND)(%rbx)
    movq %rbx, %rdi
    movl $2, %esi
    movl $TA_PROVSET, %edx
    movq %r14, %rcx
    call .Lnotice_fmt
    jmp .Lhs_done
.Lhs_sub:
    movl $16, %r15d
    cmpb $0x20, (%r14)
    jne .Lhs_sub_run
    leaq 1(%r14), %rdi
    call atol@PLT
    movl $1, %ecx
    cmpq $1, %rax
    cmovlq %rcx, %rax
    movl $2048, %ecx
    cmpq %rcx, %rax
    cmovgq %rcx, %rax
    movq %rax, %r15
.Lhs_sub_run:
    movq $0, 16(%rsp)
    movl $TA_SUBW, %edi
    call pm_sp@PLT
    movq TS_POOL(%rbx), %rdi
    leaq TS_RAW_CWD(%rbx), %rsi
    movq %rax, %rdx
    movq %r15, %rcx
    movq pm_default_mock_stream@GOTPCREL(%rip), %r8
    leaq 16(%rsp), %r9
    call pm_subagent_run_demo@PLT
    movl %eax, TS_SUBDONE(%rbx)
    movq 16(%rsp), %rcx
    movq %rcx, TS_SUBMS(%rbx)
    movl %eax, %r14d
    movl $TA_SUBFMT, %edi
    call pm_sp@PLT
    leaq TS_NOTICE(%rbx), %rdi
    movl $511, %esi
    movq %rax, %rdx
    movl %r14d, %ecx
    movq %r15, %r8
    movsd 16(%rsp), %xmm0
    movl $1, %eax
    call snprintf@PLT
    movl $2, TS_NKIND(%rbx)
.Lhs_done:
    addq $1224, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Linbuf_del_at:
    movq TS_INLEN(%rdi), %rax
    cmpq %rax, %rsi
    jae .Libda_d
    leaq TS_INBUF(%rdi), %rcx
    movq %rsi, %rdx
.Libda_mv:
    leaq 1(%rdx), %r8
    cmpq %rax, %r8
    jae .Libda_end
    movzbl (%rcx, %r8), %r9d
    movb %r9b, (%rcx, %rdx)
    movq %r8, %rdx
    jmp .Libda_mv
.Libda_end:
    decq %rax
    movq %rax, TS_INLEN(%rdi)
.Libda_d:
    ret

.p2align 4
.Lhb_disp:
.Lhbd_l:
    movzbl (%rsi), %eax
    testl %eax, %eax
    jz .Lhbd_no
    cmpl %edi, %eax
    je .Lhbd_hit
    addq $2, %rsi
    jmp .Lhbd_l
.Lhbd_hit:
    movzbl 1(%rsi), %eax
    leaq .Lhb_jt(%rip), %rcx
    movslq (%rcx, %rax, 4), %rax
    addq %rcx, %rax
    ret
.Lhbd_no:
    xorl %eax, %eax
    ret

.p2align 4
.Lhandle_byte:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movl %esi, %r12d
    movl TS_ESCST(%rbx), %eax
    testl %eax, %eax
    jnz .Lhb_esc
    movl TS_LASTCR(%rbx), %eax
    movl $0, TS_LASTCR(%rbx)
    testl %eax, %eax
    jz .Lhb_norm
    cmpl $0x0a, %r12d
    je .Lhb_ret
.Lhb_norm:
    movl TS_PICK_ON(%rbx), %eax
    testl %eax, %eax
    jz .Lhb_norm_ed
    cmpl $5, %eax
    jb .Lhb_pick_key
.Lhb_norm_ed:
    movl %r12d, %edi
    leaq .Lhb_tbl_ed(%rip), %rsi
    call .Lhb_disp
    testq %rax, %rax
    jz .Lhb_ed_char
    jmp *%rax
.Lhb_ed_char:
    cmpl $0x20, %r12d
    jb .Lhb_ret
    movq $0, TS_CTRLC_MS(%rbx)
    movq TS_INLEN(%rbx), %rax
    movq TS_CURPOS(%rbx), %rcx
    cmpq $1020, %rax
    jae .Lhb_ret
    leaq TS_INBUF(%rbx), %rdx
    cmpq %rax, %rcx
    jae .Lhb_ins_put
    movq %rax, %r8
.Lhb_sh_r:
    leaq -1(%r8), %r9
    movzbl (%rdx, %r9), %r10d
    movb %r10b, (%rdx, %r8)
    movq %r9, %r8
    cmpq %rcx, %r8
    ja .Lhb_sh_r
.Lhb_ins_put:
    movb %r12b, (%rdx, %rcx)
    incq %rax
    incq %rcx
    movq %rax, TS_INLEN(%rbx)
    movq %rcx, TS_CURPOS(%rbx)
    jmp .Lhb_ret
.Lhb_pick_key:
    movl %r12d, %edi
    leaq .Lhb_tbl_pk(%rip), %rsi
    call .Lhb_disp
    testq %rax, %rax
    jz .Lhb_pk_char
    jmp *%rax
.Lhb_pk_char:
    cmpl $0x20, %r12d
    jb .Lhb_ret
    movl TS_PICK_QLEN(%rbx), %eax
    cmpl $62, %eax
    jae .Lhb_ret
    movb %r12b, TS_PICK_Q(%rbx, %rax)
    incl %eax
    movb $0, TS_PICK_Q(%rbx, %rax)
    movl %eax, TS_PICK_QLEN(%rbx)
.Lhb_pk_rf:
    movq %rbx, %rdi
    cmpl $1, TS_PICK_ON(%rbx)
    je .Lhb_pk_rm
    call .Llogin_refilter
    jmp .Lhb_ret
.Lhb_pk_rm:
    call .Lpicker_refilter
    jmp .Lhb_ret
.Lhb_esc:
    cmpl $1, %eax
    je .Lhb_e1
    cmpl $2, %eax
    je .Lhb_e2
    movl $0, TS_ESCST(%rbx)
    movl %r12d, %edi
    leaq .Lhb_tbl_ss3(%rip), %rsi
    call .Lhb_disp
    testq %rax, %rax
    jz .Lhb_ret
    jmp *%rax
.Lhb_e1:
    cmpl $0x5b, %r12d
    je .Lhb_e1_csi
    cmpl $0x4f, %r12d
    je .Lhb_e1_ss3
    movl $0, TS_ESCST(%rbx)
    jmp .Lhb_ret
.Lhb_e1_csi:
    movl $2, TS_ESCST(%rbx)
    movl $0, TS_CSIP(%rbx)
    jmp .Lhb_ret
.Lhb_e1_ss3:
    movl $3, TS_ESCST(%rbx)
    jmp .Lhb_ret
.Lhb_e2:
    cmpl $0x40, %r12d
    jb .Lhb_e2_par
    cmpl $0x7e, %r12d
    ja .Lhb_e2_end
    movl $0, TS_ESCST(%rbx)
    movl TS_CSIP(%rbx), %r13d
    movl %r12d, %edi
    leaq .Lhb_tbl_csi(%rip), %rsi
    call .Lhb_disp
    testq %rax, %rax
    jz .Lhb_ret
    jmp *%rax
.Lhb_e2_par:
    leal -0x30(%r12d), %eax
    cmpl $10, %eax
    jae .Lhb_ret
    movl TS_CSIP(%rbx), %ecx
    imull $10, %ecx, %ecx
    addl %eax, %ecx
    movl %ecx, TS_CSIP(%rbx)
    jmp .Lhb_ret
.Lhb_e2_end:
    movl $0, TS_ESCST(%rbx)
    jmp .Lhb_ret
.Lhb_e2_u:
    cmpl $13, %r13d
    je .Lhb_enter
    jmp .Lhb_ret
.Lhb_tilde:
    movl %r13d, %edi
    leaq .Lhb_tbl_tilde(%rip), %rsi
    call .Lhb_disp
    testq %rax, %rax
    jz .Lhb_ret
    jmp *%rax
.Lhb_pk_bs:
    movl TS_PICK_QLEN(%rbx), %eax
    testl %eax, %eax
    jz .Lhb_ret
    decl %eax
    movb $0, TS_PICK_Q(%rbx, %rax)
    movl %eax, TS_PICK_QLEN(%rbx)
    jmp .Lhb_pk_rf
.Lhb_pk_up:
    movl TS_PICK_SEL(%rbx), %eax
    testl %eax, %eax
    jz .Lhb_ret
    decl %eax
    movl %eax, TS_PICK_SEL(%rbx)
    jmp .Lhb_ret
.Lhb_pk_dn:
    movl TS_PICK_SEL(%rbx), %eax
    incl %eax
    cmpl TS_PICK_CNT(%rbx), %eax
    jae .Lhb_ret
    movl %eax, TS_PICK_SEL(%rbx)
    jmp .Lhb_ret
.Lhb_pk_cr:
    movl $1, TS_LASTCR(%rbx)
.Lhb_pk_ent:
    movl TS_PICK_ON(%rbx), %r13d
    movl $0, TS_PICK_ON(%rbx)
    movl TS_PICK_CNT(%rbx), %eax
    testl %eax, %eax
    jz .Lhb_ret
    movl TS_PICK_SEL(%rbx), %ecx
    cmpl %eax, %ecx
    jae .Lhb_ret
    movzwl TS_PICK_IDX(%rbx, %rcx, 2), %edx
    cmpl $2, %r13d
    je .Lhb_pk_ent_lg
    cmpl $3, %r13d
    je .Lhb_pk_ent_lo
    cmpl $4, %r13d
    je .Lhb_pk_ent_mt
    movq TS_CAT(%rbx), %rax
    movq OFF_CAT_ENT(%rax), %rax
    imulq $SZ_PM_ME, %rdx, %rdx
    leaq (%rax, %rdx), %rsi
    movq %rbx, %rdi
    call .Lapply_entry
    jmp .Lhb_ret
.Lhb_pk_ent_lg:
    movq %rbx, %rdi
    movl %edx, %esi
    call .Llogin_start_prov
    jmp .Lhb_ret
.Lhb_pk_ent_mt:
    movq %rbx, %rdi
    movl %ecx, %esi
    call .Llogin_pick_method
    jmp .Lhb_ret
.Lhb_pk_ent_lo:
    movq TS_LOGIN_PTR(%rbx), %rax
    imulq $48, %rdx, %rdx
    leaq TL_LO_IDS(%rax, %rdx), %r13
    movq %r13, %rdi
    call pm_auth_delete@PLT
    call pm_catalog_reset_global@PLT
    call pm_catalog_global@PLT
    movq %rax, TS_CAT(%rbx)
    movq %rbx, %rdi
    movl $2, %esi
    movl $TA_LO_DONE, %edx
    movq %r13, %rcx
    call .Lnotice_fmt
    jmp .Lhb_ret
.Lhb_pk_close:
    movl $0, TS_PICK_ON(%rbx)
    jmp .Lhb_ret
.Lhb_got_esc:
    movl $1, TS_ESCST(%rbx)
    movl $0, TS_CSIP(%rbx)
    jmp .Lhb_ret
.Lhb_ctrlc:
    cmpl $5, TS_PICK_ON(%rbx)
    jb .Lhb_cc_norm
    movq %rbx, %rdi
    call .Lcancel_login_notice
    jmp .Lhb_ret
.Lhb_cc_norm:
    cmpq $0, TS_INLEN(%rbx)
    jz .Lhb_cc_empty
    movq $0, TS_INLEN(%rbx)
    movq $0, TS_CURPOS(%rbx)
    movq $0, TS_CTRLC_MS(%rbx)
    jmp .Lhb_ret
.Lhb_cc_empty:
    call pm_now_ms@PLT
    movq TS_CTRLC_MS(%rbx), %rcx
    testq %rcx, %rcx
    jz .Lhb_cc_arm
    movq %rax, %rdx
    subq %rcx, %rdx
    cmpq $1500, %rdx
    jae .Lhb_cc_arm
    movl $1, TS_QUIT(%rbx)
    jmp .Lhb_ret
.Lhb_cc_arm:
    movq %rax, TS_CTRLC_MS(%rbx)
    jmp .Lhb_ret
.Lhb_ctrld:
    cmpq $0, TS_INLEN(%rbx)
    jnz .Lhb_ret
    movl $1, TS_QUIT(%rbx)
    jmp .Lhb_ret
.Lhb_ctrlo:
    xorl $1, TS_EXPAND(%rbx)
    jmp .Lhb_ret
.Lhb_home:
    movq $0, TS_CURPOS(%rbx)
    jmp .Lhb_ret
.Lhb_end:
    movq TS_INLEN(%rbx), %rax
    movq %rax, TS_CURPOS(%rbx)
    jmp .Lhb_ret
.Lhb_ctrlk:
    movq TS_CURPOS(%rbx), %rax
    movq %rax, TS_INLEN(%rbx)
    jmp .Lhb_ret
.Lhb_ctrlu:
    movq $0, TS_INLEN(%rbx)
    movq $0, TS_CURPOS(%rbx)
    jmp .Lhb_ret
.Lhb_ctrll:
    movq TS_SCR(%rbx), %rax
    movb $1, OFF_SCR_FIRST(%rax)
    movq OFF_SCR_FRONT(%rax), %rdi
    movl $0xff, %esi
    movl OFF_SCR_COLS(%rax), %edx
    movl OFF_SCR_ROWS(%rax), %ecx
    imulq %rcx, %rdx
    shlq $4, %rdx
    call memset@PLT
    jmp .Lhb_ret
.Lhb_bs:
    movq TS_CURPOS(%rbx), %rsi
    testq %rsi, %rsi
    jz .Lhb_ret
    decq %rsi
    movq %rsi, TS_CURPOS(%rbx)
    movq %rbx, %rdi
    call .Linbuf_del_at
    jmp .Lhb_ret
.Lhb_cr:
    movl $1, TS_LASTCR(%rbx)
.Lhb_enter:
    movl TS_PICK_ON(%rbx), %eax
    cmpl $5, %eax
    je .Lhb_ent_lg
    cmpl $6, %eax
    je .Lhb_ent_oa
    testl %eax, %eax
    jnz .Lhb_pk_ent
    movq %rbx, %rdi
    call .Lhandle_submit
    jmp .Lhb_ret
.Lhb_ent_lg:
    movq %rbx, %rdi
    call .Llogin_on_input
    jmp .Lhb_ret
.Lhb_ent_oa:
    movq %rbx, %rdi
    call .Llogin_oauth_paste
    jmp .Lhb_ret
.Lhb_left:
    movq TS_CURPOS(%rbx), %rax
    testq %rax, %rax
    jz .Lhb_ret
    decq %rax
    movq %rax, TS_CURPOS(%rbx)
    jmp .Lhb_ret
.Lhb_right:
    movq TS_CURPOS(%rbx), %rax
    cmpq TS_INLEN(%rbx), %rax
    jae .Lhb_ret
    incq %rax
    movq %rax, TS_CURPOS(%rbx)
    jmp .Lhb_ret
.Lhb_up:
    movl TS_PICK_ON(%rbx), %eax
    testl %eax, %eax
    jz .Lhb_up_ed
    cmpl $5, %eax
    jb .Lhb_pk_up
    jmp .Lhb_ret
.Lhb_up_ed:
    cmpq $0, TS_INLEN(%rbx)
    jnz .Lhb_sc_up
    cmpb $0, TS_LASTP(%rbx)
    je .Lhb_sc_up
    leaq TS_LASTP(%rbx), %rdi
    call strlen@PLT
    movq %rax, %r13
    leaq TS_INBUF(%rbx), %rdi
    leaq TS_LASTP(%rbx), %rsi
    leaq 1(%r13), %rdx
    call memcpy@PLT
    movq %r13, TS_INLEN(%rbx)
    movq %r13, TS_CURPOS(%rbx)
    jmp .Lhb_ret
.Lhb_sc_up:
    incl TS_SCROLL(%rbx)
    jmp .Lhb_ret
.Lhb_down:
    movl TS_PICK_ON(%rbx), %eax
    testl %eax, %eax
    jz .Lhb_dn_ed
    cmpl $5, %eax
    jb .Lhb_pk_dn
    jmp .Lhb_ret
.Lhb_dn_ed:
    movl TS_SCROLL(%rbx), %eax
    testl %eax, %eax
    jz .Lhb_ret
    decl %eax
    movl %eax, TS_SCROLL(%rbx)
    jmp .Lhb_ret
.Lhb_pgup:
    addl $8, TS_SCROLL(%rbx)
    jmp .Lhb_ret
.Lhb_pgdn:
    movl TS_SCROLL(%rbx), %eax
    subl $8, %eax
    xorl %ecx, %ecx
    cmovll %ecx, %eax
    movl %eax, TS_SCROLL(%rbx)
    jmp .Lhb_ret
.Lhb_del:
    movq %rbx, %rdi
    movq TS_CURPOS(%rbx), %rsi
    call .Linbuf_del_at
    jmp .Lhb_ret
.Lhb_ctrlw:
    movq TS_INLEN(%rbx), %rax
    movq TS_CURPOS(%rbx), %rcx
    testq %rcx, %rcx
    jz .Lhb_ret
    leaq TS_INBUF(%rbx), %rdx
    movq %rcx, %r8
.Lhb_cw_sp:
    testq %r8, %r8
    jz .Lhb_cw_sh
    cmpb $0x20, -1(%rdx, %r8)
    jne .Lhb_cw_wd
    decq %r8
    jmp .Lhb_cw_sp
.Lhb_cw_wd:
    testq %r8, %r8
    jz .Lhb_cw_sh
    cmpb $0x20, -1(%rdx, %r8)
    je .Lhb_cw_sh
    decq %r8
    jmp .Lhb_cw_wd
.Lhb_cw_sh:
    movq %rcx, %r9
    subq %r8, %r9
    movq %r8, %r10
.Lhb_cw_mv:
    leaq (%r10, %r9), %r11
    cmpq %rax, %r11
    jae .Lhb_cw_done
    movzbl (%rdx, %r11), %esi
    movb %sil, (%rdx, %r10)
    incq %r10
    jmp .Lhb_cw_mv
.Lhb_cw_done:
    subq %r9, %rax
    movq %rax, TS_INLEN(%rbx)
    movq %r8, TS_CURPOS(%rbx)
.Lhb_ret:
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_tui_run_interactive
.type pm_tui_run_interactive, @function
.p2align 4
pm_tui_run_interactive:
    movq pm_default_mock_stream@GOTPCREL(%rip), %rdx
    xorl %ecx, %ecx
    xorl %r8d, %r8d
    jmp pm_tui_run_interactive_cfg

.globl pm_tui_run_interactive_cfg
.type pm_tui_run_interactive_cfg, @function
.p2align 4
pm_tui_run_interactive_cfg:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $648, %rsp
    movq %rdi, 576(%rsp)
    movq %rdx, 584(%rsp)
    movq %rcx, 592(%rsp)
    movq %r8, 600(%rsp)
    call pm_str_ensure@PLT
    movl $1, %edi
    call isatty@PLT
    testl %eax, %eax
    jz .Lta_notty
    xorl %edi, %edi
    leaq 32(%rsp), %rsi
    call tcgetattr@PLT
    testl %eax, %eax
    jnz .Lta_notty
    leaq 112(%rsp), %rdi
    leaq 32(%rsp), %rsi
    movl $SIZEOF_TERMIOS, %edx
    call memcpy@PLT
    andl $~(SYS_TERMIOS_ECHO | SYS_TERMIOS_ICANON | SYS_TERMIOS_ISIG | SYS_TERMIOS_IEXTEN), (112 + OFF_TERMIOS_LFLAG)(%rsp)
    andl $~(SYS_TERMIOS_ICRNL | SYS_TERMIOS_IXON), (112 + OFF_TERMIOS_IFLAG)(%rsp)
    movb $0, (112 + OFF_TERMIOS_CC + SYS_VMIN)(%rsp)
    movb $0, (112 + OFF_TERMIOS_CC + SYS_VTIME)(%rsp)
    xorl %edi, %edi
    movl $SYS_TCSAFLUSH, %esi
    leaq 112(%rsp), %rdx
    call tcsetattr@PLT
    movl $SYS_SIGWINCH, %edi
    leaq .Lta_sigwinch(%rip), %rsi
    call signal@PLT
    movl $1, %edi
    movl $SZ_TUI_ST, %esi
    call calloc@PLT
    movq %rax, %rbx
    leaq 192(%rsp), %r12
    movq %r12, TS_SCR(%rbx)
    movq %r12, %rdi
    movl $120, %esi
    movl $36, %edx
    call pm_tui_screen_init@PLT
    call .Lta_sigwinch
    leaq TS_FARENA(%rbx), %rdi
    movl $65536, %esi
    call pm_arena_init@PLT
    leaq TS_SBUF(%rbx), %rdi
    movl $512, %esi
    call pm_buf_init@PLT
    movq 576(%rsp), %rsi
    testq %rsi, %rsi
    jnz .Lta_hcwd
    movl $TA_DOT, %edi
    call pm_sp@PLT
    movq %rax, %rsi
.Lta_hcwd:
    leaq TS_RAW_CWD(%rbx), %rdi
    movl $255, %edx
    call pm_strcpy_n@PLT
    leaq TS_CWD_DISP(%rbx), %rdi
    leaq TS_RAW_CWD(%rbx), %rsi
    call .Lfmt_cwd_branch
    movq pm_default_mock_stream@GOTPCREL(%rip), %rax
    movq 584(%rsp), %r13
    testq %r13, %r13
    cmovzq %rax, %r13
    xorl %ecx, %ecx
    cmpq %rax, %r13
    sete %cl
    movl %ecx, TS_ISMOCK(%rbx)
    movl $1, %edi
    movl $SZ_PM_AGENT, %esi
    call calloc@PLT
    movq %rax, %r14
    movq %r14, TS_AGENT(%rbx)
    leaq 304(%rsp), %rdi
    movl $SZ_PM_AGENT_CFG, %esi
    call pm_zero@PLT
    leaq TS_RAW_CWD(%rbx), %rax
    movq %rax, (304 + OFF_ACFG_CWD)(%rsp)
    movq %r13, (304 + OFF_ACFG_STREAM)(%rsp)
    movq 592(%rsp), %rax
    movq %rax, (304 + OFF_ACFG_SCTX)(%rsp)
    cmpl $0, TS_ISMOCK(%rbx)
    jnz .Lta_aginit
    movq 592(%rsp), %rsi
    testq %rsi, %rsi
    jz .Lta_pdef
    leaq TS_PCFG(%rbx), %rdi
    movl $SZ_PM_PROV_CFG, %edx
    call memcpy@PLT
.Lta_pdef:
    call pm_catalog_global@PLT
    movq %rax, TS_CAT(%rbx)
    movq (TS_PCFG + OFF_PCFG_URL)(%rbx), %rax
    orq (TS_PCFG + OFF_PCFG_MODEL)(%rbx), %rax
    orq (TS_PCFG + OFF_PCFG_PNAME)(%rbx), %rax
    jnz .Lta_pdef2
    movl $TA_ENV_PIMOD, %edi
    call pm_senv@PLT
    testq %rax, %rax
    jz .Lta_pdef2
    cmpb $0, (%rax)
    je .Lta_pdef2
    movq %rax, (TS_PCFG + OFF_PCFG_MODEL)(%rbx)
    movq TS_CAT(%rbx), %rdi
    leaq TS_PCFG(%rbx), %rsi
    call pm_catalog_apply_cfg@PLT
.Lta_pdef2:
    leaq OFF_AG_TOOLS(%r14), %rax
    movq %rax, (TS_PCFG + OFF_PCFG_TOOLS)(%rbx)
    leaq TS_PCFG(%rbx), %rax
    movq %rax, (304 + OFF_ACFG_SCTX)(%rsp)
    movq (TS_PCFG + OFF_PCFG_SYS)(%rbx), %rax
    movq %rax, (304 + OFF_ACFG_SYS)(%rsp)
.Lta_aginit:
    movq %r14, %rdi
    leaq 304(%rsp), %rsi
    call pm_agent_init@PLT
    leaq OFF_AG_TOOLS(%r14), %rdi
    call pm_register_builtin_tools@PLT
    movq 600(%rsp), %r15
    testq %r15, %r15
    jz .Lta_mkpool
    movq OFF_STCTX_POOL(%r15), %rax
    testq %rax, %rax
    jnz .Lta_bind
.Lta_mkpool:
    xorl %edi, %edi
    call pm_subagent_pool_create@PLT
    movl $1, TS_OWNSPOOL(%rbx)
    testq %r15, %r15
    jnz .Lta_bind
    leaq 448(%rsp), %r15
    movq %rax, OFF_STCTX_POOL(%r15)
    movq %r13, OFF_STCTX_SFN(%r15)
    movq (304 + OFF_ACFG_SCTX)(%rsp), %rcx
    movq %rcx, OFF_STCTX_SCTX(%r15)
    leaq TS_PCFG(%rbx), %rcx
    xorl %edx, %edx
    cmpl $0, TS_ISMOCK(%rbx)
    cmovneq %rdx, %rcx
    movq %rcx, OFF_STCTX_PCFG(%r15)
.Lta_bind:
    movq %rax, TS_POOL(%rbx)
    movq %r14, %rdi
    movq %r15, %rsi
    call pm_agent_bind_subagent_tool@PLT
    movq %r14, %rdi
    leaq .Ltui_on_agent_ev(%rip), %rsi
    movq %rbx, %rdx
    call pm_agent_subscribe@PLT
    movl $TA_ALT_ON, %edi
    call pm_sp@PLT
    movl $1, %edi
    movq %rax, %rsi
    movl $18, %edx
    call pm_write_all@PLT
.Lta_loop:
    cmpl $0, TS_QUIT(%rbx)
    jnz .Lta_cleanup
    cmpl $0, .Lg_ta_winch(%rip)
    jz .Lta_draw
    movl $0, .Lg_ta_winch(%rip)
    movl $1, %edi
    movl $SYS_TIOCGWINSZ, %esi
    leaq 496(%rsp), %rdx
    xorl %eax, %eax
    call ioctl@PLT
    testl %eax, %eax
    jnz .Lta_draw
    movzwl (496 + OFF_WINSIZE_COL)(%rsp), %esi
    movzwl (496 + OFF_WINSIZE_ROW)(%rsp), %edx
    testl %esi, %esi
    jz .Lta_draw
    testl %edx, %edx
    jz .Lta_draw
    movq %r12, %rdi
    call pm_tui_screen_resize@PLT
.Lta_draw:
    cmpl $6, TS_PICK_ON(%rbx)
    jne .Lta_draw_go
    movq %rbx, %rdi
    call .Llogin_oauth_tick
.Lta_draw_go:
    movq %rbx, %rdi
    call .Lrender_state
    movl $50, %edi
    call .Lpoll_stdin
    testl %eax, %eax
    js .Lta_loop
    jz .Lta_idle
    xorl %edi, %edi
    leaq 512(%rsp), %rsi
    movl $64, %edx
    call read@PLT
    testq %rax, %rax
    jle .Lta_cleanup
    movq %rax, %r13
    xorl %r14d, %r14d
.Lta_inloop:
    cmpq %r13, %r14
    jge .Lta_in_done
    movq %rbx, %rdi
    movzbl 512(%rsp, %r14), %esi
    call .Lhandle_byte
    cmpl $0, TS_QUIT(%rbx)
    jnz .Lta_cleanup
    incq %r14
    jmp .Lta_inloop
.Lta_in_done:
    cmpl $1, TS_ESCST(%rbx)
    jne .Lta_loop
    movl $15, %edi
    call .Lpoll_stdin
    testl %eax, %eax
    jg .Lta_loop
.Lta_idle:
    cmpl $1, TS_ESCST(%rbx)
    jne .Lta_loop
    movl $0, TS_ESCST(%rbx)
    cmpl $5, TS_PICK_ON(%rbx)
    jb .Lta_esc_clr
    movq %rbx, %rdi
    call .Lcancel_login_notice
    jmp .Lta_loop
.Lta_esc_clr:
    movl $0, TS_NKIND(%rbx)
    movl $0, TS_PICK_ON(%rbx)
    jmp .Lta_loop
.Lta_cleanup:
    movl $TA_ALT_OFF, %edi
    call pm_sp@PLT
    movl $1, %edi
    movq %rax, %rsi
    movl $14, %edx
    call pm_write_all@PLT
    xorl %edi, %edi
    movl $SYS_TCSAFLUSH, %esi
    leaq 32(%rsp), %rdx
    call tcsetattr@PLT
    movq TS_AGENT(%rbx), %rdi
    call pm_agent_destroy@PLT
    movq TS_AGENT(%rbx), %rdi
    call free@PLT
    cmpl $0, TS_OWNSPOOL(%rbx)
    jz .Lta_des_res
    movq TS_POOL(%rbx), %rdi
    call pm_subagent_pool_destroy@PLT
.Lta_des_res:
    leaq TS_SBUF(%rbx), %rdi
    call pm_buf_free@PLT
    leaq TS_FARENA(%rbx), %rdi
    call pm_arena_destroy@PLT
    movq TS_VLPTR(%rbx), %rdi
    call free@PLT
    movq %rbx, %rdi
    call .Llogin_oauth_cleanup
    movq TS_LOGIN_PTR(%rbx), %rdi
    movl $SZ_TUI_LOGIN, %esi
    call pm_zero_free@PLT
    leaq TS_INBUF(%rbx), %rdi
    movl $1024, %esi
    call pm_zero@PLT
    movq %rbx, %rdi
    call free@PLT
    movq %r12, %rdi
    call pm_tui_screen_destroy@PLT
    xorl %eax, %eax
    jmp .Lta_ret
.Lta_notty:
    movl $1, %eax
.Lta_ret:
    addq $648, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.section .rodata
.p2align 3
.Lconst_15_0:
    .double 15.0
.p2align 2
.Lpi_pal:
    .long 0xff000000, 0x00dee0e1, 0x009da5a9, 0x007e888e, 0x00ff8a3d, 0x005a616e
    .long 0x005fa8cc, 0x0068b78d, 0x00ea7f81, 0x00cd9a22, 0x00213b49, 0x0034383a
    .long 0x00254131, 0x005b282a, 0x005a616e, 0x00ff8a3d, 0x00f2f3f5, 0x00768186
.Lhb_jt:
    .long .Lhb_e2_u - .Lhb_jt
    .long .Lhb_tilde - .Lhb_jt
    .long .Lhb_pk_bs - .Lhb_jt
    .long .Lhb_pk_up - .Lhb_jt
    .long .Lhb_pk_dn - .Lhb_jt
    .long .Lhb_pk_cr - .Lhb_jt
    .long .Lhb_pk_ent - .Lhb_jt
    .long .Lhb_pk_close - .Lhb_jt
    .long .Lhb_got_esc - .Lhb_jt
    .long .Lhb_ctrlc - .Lhb_jt
    .long .Lhb_ctrld - .Lhb_jt
    .long .Lhb_ctrlo - .Lhb_jt
    .long .Lhb_home - .Lhb_jt
    .long .Lhb_end - .Lhb_jt
    .long .Lhb_ctrlk - .Lhb_jt
    .long .Lhb_ctrlu - .Lhb_jt
    .long .Lhb_ctrlw - .Lhb_jt
    .long .Lhb_ctrll - .Lhb_jt
    .long .Lhb_bs - .Lhb_jt
    .long .Lhb_cr - .Lhb_jt
    .long .Lhb_enter - .Lhb_jt
    .long .Lhb_left - .Lhb_jt
    .long .Lhb_right - .Lhb_jt
    .long .Lhb_up - .Lhb_jt
    .long .Lhb_down - .Lhb_jt
    .long .Lhb_pgup - .Lhb_jt
    .long .Lhb_pgdn - .Lhb_jt
    .long .Lhb_del - .Lhb_jt
.Lhb_tbl_ed:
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
.Lhb_tbl_pk:
    .byte 0x1b, HBI_GOT_ESC
    .byte 0x03, HBI_PK_CLOSE
    .byte 0x10, HBI_PK_UP
    .byte 0x0e, HBI_PK_DN
    .byte 0x0d, HBI_PK_CR
    .byte 0x0a, HBI_PK_ENT
    .byte 0x7f, HBI_PK_BS
    .byte 0x08, HBI_PK_BS
    .byte 0, 0
.Lhb_tbl_csi:
    .byte 0x41, HBI_UP
    .byte 0x42, HBI_DOWN
    .byte 0x7e, HBI_TILDE
    .byte 0x75, HBI_E2_U
.Lhb_tbl_ss3:
    .byte 0x48, HBI_HOME
    .byte 0x46, HBI_END
    .byte 0x44, HBI_LEFT
    .byte 0x43, HBI_RIGHT
    .byte 0, 0
.Lhb_tbl_tilde:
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
.Lg_ta_winch:
    .zero 4

.section .note.GNU-stack,"",@progbits

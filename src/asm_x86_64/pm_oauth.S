.include "pm_asm_abi_linux_x86_64.inc"
.include "pm_common_defs.inc"

.equ CB_FL_REQ_CID, 1
.equ CB_FL_STRICT_PFX, 2
.equ CB_FL_BARE_CODE, 4
.equ CB_FL_HASH_STATE, 8

.equ OFF_CB_FD, 0
.equ OFF_CB_PORT, 4
.equ OFF_CB_FLAGS, 6
.equ OFF_CB_PATH, 8
.equ OFF_CB_STATE, 16
.equ OFF_CB_PFX, 24
.equ OFF_CB_UI, 32
.equ OFF_CB_SIG, 40
.equ OFF_CB_TIMEOUT, 48
.equ OFF_CB_CODE, 56
.equ OFF_CB_CID, 64
.equ SZ_CB_CFG, 80

.equ OFF_DP_FN, 0
.equ OFF_DP_CTX, 8
.equ OFF_DP_SIG, 16
.equ OFF_DP_UI, 24
.equ OFF_DP_INT_S, 32
.equ OFF_DP_EXP_S, 40
.equ OFF_DP_WAIT0, 48
.equ SZ_DP_OPT, 64

.equ OFF_CDP_URL, 0
.equ OFF_CDP_DAI, 8
.equ OFF_CDP_UC, 16
.equ OFF_CDP_SIG, 24
.equ OFF_CDP_CODE, 32
.equ OFF_CDP_VERIF, 40
.equ SZ_CDP_CTX, 48

.equ OFF_SDP_URL, 0
.equ OFF_SDP_CID, 8
.equ OFF_SDP_DCODE, 16
.equ OFF_SDP_SIG, 24
.equ OFF_SDP_UI, 32
.equ OFF_SDP_CRED, 40
.equ OFF_SDP_IDTOK, 48
.equ OFF_SDP_SKEW, 56
.equ OFF_SDP_MODE, 64
.equ SZ_SDP_CTX, 80

.equ LX_MSG_NOSIGNAL, 0x4000
.equ SYS_SHUT_WR, 1
.equ SEC_BUF_INIT_CAP, 32768

.equ SZ_DEV_DESC, 24
.equ OFF_DD_UMODE, 0
.equ OFF_DD_BASE, 2
.equ OFF_DD_DEVP, 4
.equ OFF_DD_TOKP, 6
.equ OFF_DD_CID, 8
.equ OFF_DD_SCOPE, 10
.equ OFF_DD_REF, 12
.equ OFF_DD_EXP, 14
.equ OFF_DD_INT, 16
.equ OFF_DD_SKEWS, 18
.equ OFF_DD_URIM, 20
.equ OFF_DD_WAIT0, 21
.equ OFF_DD_MODE, 22

.equ SZ_REF_DESC, 14
.equ OFF_RD_UMODE, 0
.equ OFF_RD_BASE, 2
.equ OFF_RD_TOKP, 4
.equ OFF_RD_CID, 6
.equ OFF_RD_SKEWS, 8
.equ OFF_RD_KIND, 10
.equ OFF_RD_ACCEPT, 11
.equ OFF_RD_PFLAGS, 12

.section .rodata
.p2align 2
Lstd_dev_tbl:
    .word 0, OS_XAI_BASE, OS_XAI_DEV_P, OS_XAI_TOK_P, OS_XAI_CID, OS_XAI_SCOPE, OS_ORIGINATOR, 0, 0, 300
    .byte 0, 1, 0, 0
    .word 1, 0, OS_KIMI_DEV_P, OS_KIMI_TOK_P, OS_KIMI_CID, 0, 0, 900, 5, 0
    .byte 1, 1, 1, 0
    .word 0, OS_META_AUTH_BASE, OS_META_DEV_P, OS_META_TOK_P, OS_META_CID, 0, 0, 900, 0, 0
    .byte 2, 1, 2, 0
    .word 2, 0, OS_RAD_DEV_P, OS_RAD_TOK_P, OS_RAD_CID, OS_RAD_SCOPE, 0, 0, 0, 60
    .byte 3, 0, 3, 0

.p2align 1
Lstd_ref_tbl:
    .word 0, OS_OAI_BASE, OS_CODEX_TOK_P, OS_CODEX_CID, 0
    .byte 0, 0, 0, 0
    .word 0, OS_OAI_BASE, OS_CGPT_TOK_P, 0, 0
    .byte 1, 1, 0, 0
    .word 0, OS_XAI_BASE, OS_XAI_TOK_P, OS_XAI_CID, 300
    .byte 2, 1, 1, 0
    .word 1, 0, OS_KIMI_TOK_P, OS_KIMI_CID, 0
    .byte 3, 1, 0, 0
    .word 2, 0, OS_RAD_TOK_P, OS_RAD_CID, 60
    .byte 4, 1, 2, 0

.p2align 1
Lcf_tbl:
    .word OFF_AC_KEY, CAP_AC_KEY
    .word OFF_AC_REFRESH, CAP_AC_REFRESH
    .word OFF_AC_EXTRA_ID, CAP_AC_EXTRA_ID
    .word OFF_AC_EXTRA_SC, CAP_AC_EXTRA_SC

Lxdg_open:
    .asciz "xdg-open"

.p2align 2
Lsha256_iv:
    .long 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a
    .long 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19

.p2align 2
Lsha256_k:
    .long 0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5
    .long 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174
    .long 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da
    .long 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967
    .long 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85
    .long 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070
    .long 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3
    .long 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2

.section .text

.weak pm_oauth_test_override
.p2align 4
pm_oauth_test_override:
    xorl %eax, %eax
    ret

.p2align 4
l_rand_buf:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq %rdi, %rbx
    movq %rsi, %r12
Lrb_l:
    testq %r12, %r12
    jz Lrb_done
    movq %rbx, %rdi
    movq %r12, %rsi
    xorl %edx, %edx
    call getrandom@PLT
    testq %rax, %rax
    jg Lrb_adv
    jz Lrb_done
    call __errno_location@PLT
    cmpl $SYS_EINTR, (%rax)
    je Lrb_l
    jmp Lrb_done
Lrb_adv:
    addq %rax, %rbx
    subq %rax, %r12
    jmp Lrb_l
Lrb_done:
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_sha256_block:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $264, %rsp
    movq %rdi, 256(%rsp)
    xorl %ecx, %ecx
Lshab_ld:
    movl (%rsi, %rcx, 4), %eax
    bswapl %eax
    movl %eax, (%rsp, %rcx, 4)
    incq %rcx
    cmpq $16, %rcx
    jb Lshab_ld
Lshab_exp:
    movl -60(%rsp, %rcx, 4), %eax
    movl %eax, %edx
    rorl $7, %edx
    movl %eax, %edi
    rorl $18, %edi
    xorl %edi, %edx
    shrl $3, %eax
    xorl %eax, %edx
    movl -8(%rsp, %rcx, 4), %eax
    movl %eax, %edi
    rorl $17, %edi
    movl %eax, %esi
    rorl $19, %esi
    xorl %esi, %edi
    shrl $10, %eax
    xorl %eax, %edi
    addl -64(%rsp, %rcx, 4), %edx
    addl -28(%rsp, %rcx, 4), %edx
    addl %edi, %edx
    movl %edx, (%rsp, %rcx, 4)
    incq %rcx
    cmpq $64, %rcx
    jb Lshab_exp
    movq 256(%rsp), %rdi
    movl 0(%rdi), %r8d
    movl 4(%rdi), %r9d
    movl 8(%rdi), %r10d
    movl 12(%rdi), %r11d
    movl 16(%rdi), %r12d
    movl 20(%rdi), %r13d
    movl 24(%rdi), %r14d
    movl 28(%rdi), %r15d
    leaq Lsha256_k(%rip), %rbx
    xorl %ecx, %ecx
Lshab_rnd:
    movl %r12d, %eax
    movl %eax, %edx
    rorl $6, %edx
    movl %eax, %esi
    rorl $11, %esi
    xorl %esi, %edx
    rorl $25, %eax
    xorl %eax, %edx
    movl %r13d, %eax
    xorl %r14d, %eax
    andl %r12d, %eax
    xorl %r14d, %eax
    movl %r15d, %esi
    addl %edx, %esi
    addl %eax, %esi
    addl (%rbx, %rcx, 4), %esi
    addl (%rsp, %rcx, 4), %esi
    movl %r8d, %eax
    movl %eax, %edx
    rorl $2, %edx
    movl %eax, %edi
    rorl $13, %edi
    xorl %edi, %edx
    rorl $22, %eax
    xorl %eax, %edx
    movl %r8d, %eax
    movl %r8d, %edi
    andl %r9d, %eax
    orl %r9d, %edi
    andl %r10d, %edi
    orl %eax, %edi
    addl %edx, %edi
    movl %r14d, %r15d
    movl %r13d, %r14d
    movl %r12d, %r13d
    leal (%r11d, %esi), %r12d
    movl %r10d, %r11d
    movl %r9d, %r10d
    movl %r8d, %r9d
    leal (%esi, %edi), %r8d
    incq %rcx
    cmpq $64, %rcx
    jb Lshab_rnd
    movq 256(%rsp), %rdi
    addl %r8d, 0(%rdi)
    addl %r9d, 4(%rdi)
    addl %r10d, 8(%rdi)
    addl %r11d, 12(%rdi)
    addl %r12d, 16(%rdi)
    addl %r13d, 20(%rdi)
    addl %r14d, 24(%rdi)
    addl %r15d, 28(%rdi)
    movq %rsp, %rdi
    movl $256, %esi
    call pm_zero
    addq $264, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_sha256:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $96, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rsi, %r14
    movq %rsp, %rdi
    leaq Lsha256_iv(%rip), %rsi
    movl $32, %edx
    call memcpy@PLT
Lsha_blk:
    cmpq $64, %r12
    jb Lsha_pad
    movq %rsp, %rdi
    movq %rbx, %rsi
    call l_sha256_block
    addq $64, %rbx
    subq $64, %r12
    jmp Lsha_blk
Lsha_pad:
    leaq 32(%rsp), %rdi
    movl $64, %esi
    call pm_zero
    testq %r12, %r12
    jz Lsha_mark
    leaq 32(%rsp), %rdi
    movq %rbx, %rsi
    movq %r12, %rdx
    call memcpy@PLT
Lsha_mark:
    movb $0x80, 32(%rsp, %r12)
    cmpq $56, %r12
    jb Lsha_len
    movq %rsp, %rdi
    leaq 32(%rsp), %rsi
    call l_sha256_block
    leaq 32(%rsp), %rdi
    movl $64, %esi
    call pm_zero
Lsha_len:
    movq %r14, %rax
    shlq $3, %rax
    bswapq %rax
    movq %rax, 88(%rsp)
    movq %rsp, %rdi
    leaq 32(%rsp), %rsi
    call l_sha256_block
    xorl %ecx, %ecx
Lsha_out:
    movl (%rsp, %rcx, 4), %eax
    bswapl %eax
    movl %eax, (%r13, %rcx, 4)
    incq %rcx
    cmpq $8, %rcx
    jb Lsha_out
    movq %rsp, %rdi
    movl $96, %esi
    call pm_zero
    addq $96, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_tov:
    pushq %rbp
    movq %rsp, %rbp
    call pm_sp
    movq %rax, %rdi
    call pm_oauth_test_override@PLT
    testq %rax, %rax
    jz Ltov_0
    cmpb $0, (%rax)
    jne Ltov_ret
Ltov_0:
    xorl %eax, %eax
Ltov_ret:
    popq %rbp
    ret

.p2align 4
l_tov_u64:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $8, %rsp
    movq %rsi, %rbx
    call l_tov
    testq %rax, %rax
    jz Ltovu_def
    movq %rax, %rdi
    xorl %esi, %esi
    movl $10, %edx
    call strtoull@PLT
    testq %rax, %rax
    jnz Ltovu_ret
Ltovu_def:
    movq %rbx, %rax
Ltovu_ret:
    addq $8, %rsp
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_ui_status:
    testq %rdi, %rdi
    jz Luis_ret
    movq OFF_OUI_STATUS(%rdi), %rax
    testq %rax, %rax
    jz Luis_ret
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq %rdi, %rbx
    movq %rax, %r12
    movl %esi, %edi
    call pm_sp
    movq %rax, %rdi
    movq OFF_OUI_CTX(%rbx), %rsi
    call *%r12
    popq %r12
    popq %rbx
    popq %rbp
Luis_ret:
    ret

.p2align 4
l_ui_show:
    testq %rdi, %rdi
    jz Luish_ret
    movq OFF_OUI_SHOW(%rdi), %rax
    testq %rax, %rax
    jz Luish_ret
    pushq %rbp
    movq %rsp, %rbp
    movq %rdi, %rcx
    movq %rsi, %rdi
    movq %rdx, %rsi
    movq OFF_OUI_CTX(%rcx), %rdx
    call *%rax
    popq %rbp
Luish_ret:
    ret

.p2align 4
l_is_aborted:
    testq %rdi, %rdi
    jz Liab_0
    movzbl (%rdi), %eax
    testl %eax, %eax
    setne %al
    movzbl %al, %eax
    ret
Liab_0:
    xorl %eax, %eax
    ret

.p2align 4
l_sec_buf_init_n:
    movl $SEC_BUF_INIT_CAP, %edx
    jmp pm_buf_init_n

.p2align 4
l_jgs_ne:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $8, %rsp
    movq %rdx, %rbx
    call pm_jgs
    testl %eax, %eax
    jz Ljne_0
    cmpq $0, 8(%rbx)
    setne %al
    movzbl %al, %eax
    jmp Ljne_ret
Ljne_0:
    xorl %eax, %eax
Ljne_ret:
    addq $8, %rsp
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_cred_fill:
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
    movq %rdx, %r13
    movq %rcx, %r14
    call pm_auth_zero_cred
    movl $2, OFF_AC_TYPE(%rbx)
    movq %r13, OFF_AC_EXPIRES(%rbx)
    leaq Lcf_tbl(%rip), %r15
    movl $0, 0(%rsp)
Lcf_l:
    cmpl $4, 0(%rsp)
    jae Lcf_ok
    movzwl 0(%r15), %eax
    movzwl 2(%r15), %ecx
    addq $4, %r15
    movq 0(%r14), %rsi
    movq 8(%r14), %rdx
    addq $16, %r14
    testq %rdx, %rdx
    jz Lcf_nx
    cmpq %rcx, %rdx
    jae Lcf_long
    leaq (%rbx, %rax), %rdi
    movb $0, (%rdi, %rdx)
    call memcpy@PLT
Lcf_nx:
    incl 0(%rsp)
    jmp Lcf_l
Lcf_ok:
    xorl %eax, %eax
    jmp Lcf_ret
Lcf_long:
    movq %rbx, %rdi
    call pm_auth_zero_cred
    movq %r12, %rdi
    movl $OS_ST_TOKEN_LONG, %esi
    call l_ui_status
    movl $-1, %eax
Lcf_ret:
    addq $24, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_base_url:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq %rdi, %rbx
    movl %esi, %r12d
    movl %edx, %edi
    call l_tov
    testq %rax, %rax
    jnz Lbu_app
    movl %r12d, %edi
    call pm_sp
Lbu_app:
    movq %rbx, %rdi
    movq %rax, %rsi
    call pm_buf_append_cstr
    movq %rbx, %rdi
    call pm_buf_strip_slash
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_kimi_base_url:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $8, %rsp
    movq %rdi, %rbx
    movl $OS_TENV_BASE, %edi
    call l_tov
    testq %rax, %rax
    jnz Lkbu_app
    movl $OS_ENV_KIMI_1, %edi
    call pm_senv
    testq %rax, %rax
    jz Lkbu_e2
    cmpb $0, (%rax)
    jne Lkbu_app
Lkbu_e2:
    movl $OS_ENV_KIMI_2, %edi
    call pm_senv
    testq %rax, %rax
    jz Lkbu_def
    cmpb $0, (%rax)
    jne Lkbu_app
Lkbu_def:
    movl $OS_KIMI_BASE, %edi
    call pm_sp
Lkbu_app:
    movq %rbx, %rdi
    movq %rax, %rsi
    call pm_buf_append_cstr
    movq %rbx, %rdi
    call pm_buf_strip_slash
    addq $8, %rsp
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_radius_base_url:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $8, %rsp
    movq %rdi, %rbx
    movl $OS_TENV_BASE, %edi
    call l_tov
    testq %rax, %rax
    jnz Lrbu_app
    movl $OS_RAD_BASE, %edi
    call pm_sp
Lrbu_app:
    movq %rbx, %rdi
    movq %rax, %rsi
    call pm_buf_append_cstr
    movq OFF_BUF_DATA(%rbx), %rax
    movq OFF_BUF_LEN(%rbx), %rdx
    xorl %ecx, %ecx
Lrbu_sch:
    leaq 2(%rcx), %rsi
    cmpq %rdx, %rsi
    jae Lrbu_fin
    cmpb $0x3a, (%rax, %rcx)
    jne Lrbu_sch_nx
    cmpb $0x2f, 1(%rax, %rcx)
    jne Lrbu_sch_nx
    cmpb $0x2f, 2(%rax, %rcx)
    jne Lrbu_sch_nx
    addq $3, %rcx
Lrbu_host:
    cmpq %rdx, %rcx
    jae Lrbu_fin
    movzbl (%rax, %rcx), %esi
    cmpl $0x2f, %esi
    je Lrbu_cut
    cmpl $0x3f, %esi
    je Lrbu_cut
    cmpl $0x23, %esi
    je Lrbu_cut
    incq %rcx
    jmp Lrbu_host
Lrbu_sch_nx:
    incq %rcx
    jmp Lrbu_sch
Lrbu_cut:
    movb $0, (%rax, %rcx)
    movq %rcx, OFF_BUF_LEN(%rbx)
Lrbu_fin:
    movq %rbx, %rdi
    call pm_buf_strip_slash
    addq $8, %rsp
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_base_url_mode:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movl %esi, %r12d
    movl %edx, %r13d
    movl %ecx, %r14d
    call pm_buf_clear
    movq %rbx, %rdi
    testl %r12d, %r12d
    jz Lbum_std
    cmpl $1, %r12d
    je Lbum_kimi
    call l_radius_base_url
    jmp Lbum_p
Lbum_kimi:
    call l_kimi_base_url
    jmp Lbum_p
Lbum_std:
    movl %r13d, %esi
    movl $OS_TENV_BASE, %edx
    call l_base_url
Lbum_p:
    movq %rbx, %rdi
    movl %r14d, %esi
    call pm_bcs
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_hdrs_form:
    movl $OS_HDR_FORM, %edx
l_hdrs_ct:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq %rdi, %rbx
    movl %edx, %r12d
    testl %esi, %esi
    jz Lhf_ct
    movl $OS_HDR_ACCEPT, %edi
    call pm_sp
    movq %rax, (%rbx)
    addq $8, %rbx
Lhf_ct:
    testl %r12d, %r12d
    jz Lhf_end
    movl %r12d, %edi
    call pm_sp
    movq %rax, (%rbx)
    addq $8, %rbx
Lhf_end:
    movq $0, (%rbx)
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_b64url_encode:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movl $OS_B64URL, %edi
    call pm_sp
    movq %rax, %r8
    xorl %r9d, %r9d
    xorl %r10d, %r10d
    xorl %r11d, %r11d
    xorl %ecx, %ecx
Lb64e_l:
    cmpq %r12, %r9
    jae Lb64e_tail
    movzbl (%rbx, %r9), %edx
    incq %r9
    shll $8, %r11d
    orl %edx, %r11d
    addl $8, %ecx
Lb64e_emit:
    cmpl $6, %ecx
    jl Lb64e_l
    subl $6, %ecx
    movl %r11d, %edx
    shrl %cl, %edx
    andl $63, %edx
    movzbl (%r8, %rdx), %eax
    movb %al, (%r13, %r10)
    incq %r10
    jmp Lb64e_emit
Lb64e_tail:
    testl %ecx, %ecx
    jz Lb64e_done
    movl $6, %eax
    subl %ecx, %eax
    movl %eax, %ecx
    movl %r11d, %edx
    shll %cl, %edx
    andl $63, %edx
    movzbl (%r8, %rdx), %eax
    movb %al, (%r13, %r10)
    incq %r10
Lb64e_done:
    movb $0, (%r13, %r10)
    movq %r10, %rax
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_gen_uuid_v4:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $24, %rsp
    movq %rdi, %rbx
    movq %rsp, %rdi
    movl $16, %esi
    call l_rand_buf
    movzbl 6(%rsp), %eax
    andl $0x0f, %eax
    orl $0x40, %eax
    movb %al, 6(%rsp)
    movzbl 8(%rsp), %eax
    andl $0x3f, %eax
    orl $0x80, %eax
    movb %al, 8(%rsp)
    movq %rsp, %rdi
    movl $16, %esi
    movq %rbx, %rdx
    call pm_hex_encode
    movq $31, %rcx
    movq $36, %rdx
    movb $0, (%rbx, %rdx)
Luuid_d:
    decq %rdx
    movzbl (%rbx, %rcx), %eax
    movb %al, (%rbx, %rdx)
    cmpq $20, %rcx
    je Luuid_ins
    cmpq $16, %rcx
    je Luuid_ins
    cmpq $12, %rcx
    je Luuid_ins
    cmpq $8, %rcx
    jne Luuid_nx
Luuid_ins:
    decq %rdx
    movb $0x2d, (%rbx, %rdx)
Luuid_nx:
    decq %rcx
    jns Luuid_d
    movq %rsp, %rdi
    movl $16, %esi
    call pm_zero
    addq $24, %rsp
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_pkce_gen:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    subq $64, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rsp, %rdi
    movl $32, %esi
    call l_rand_buf
    movq %rsp, %rdi
    movl $32, %esi
    movq %rbx, %rdx
    call l_b64url_encode
    movq %rbx, %rdi
    movq %rax, %rsi
    leaq 32(%rsp), %rdx
    call l_sha256
    leaq 32(%rsp), %rdi
    movl $32, %esi
    movq %r12, %rdx
    call l_b64url_encode
    movq %rsp, %rdi
    movl $64, %esi
    call pm_zero
    addq $64, %rsp
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_form_add:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movl %edx, %r12d
    movq %rcx, %r13
    movl (%rsi), %eax
    movl $1, (%rsi)
    testl %eax, %eax
    jz Lfa_k
    movq %rbx, %rdi
    movl $0x26, %esi
    call pm_buf_append_char
Lfa_k:
    movq %rbx, %rdi
    movl %r12d, %esi
    call pm_bcs
    movq %rbx, %rdi
    movl $0x3d, %esi
    call pm_buf_append_char
    movq %r13, %rdi
    call strlen@PLT
    movq %rbx, %rdi
    movq %r13, %rsi
    movq %rax, %rdx
    call pm_cl_urlencode
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_form_add_id:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movl %edx, %r13d
    movl %ecx, %edi
    call pm_sp
    movq %rbx, %rdi
    movq %r12, %rsi
    movl %r13d, %edx
    movq %rax, %rcx
    call l_form_add
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_form_emit:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $16, %rsp
    movq %rdi, %rbx
    movq %rdx, %r12
    movl $0, 0(%rsp)
    movl %esi, %edi
    call pm_sp
    movq %rax, %r13
Lfe_l:
    movzwl 0(%r13), %r14d
    addq $2, %r13
    testl %r14d, %r14d
    jz Lfe_done
    movzwl 0(%r13), %ecx
    addq $2, %r13
    movq %rbx, %rdi
    movq %rsp, %rsi
    movl %r14d, %edx
    testl $0x8000, %ecx
    jnz Lfe_dyn
    call l_form_add_id
    jmp Lfe_l
Lfe_dyn:
    andl $0x7fff, %ecx
    movq (%r12, %rcx, 8), %rcx
    call l_form_add
    jmp Lfe_l
Lfe_done:
    addq $16, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_hex_nibble:
    leal -0x30(%rdi), %eax
    cmpl $10, %eax
    jb Lhn_r
    movl %edi, %eax
    orl $0x20, %eax
    subl $0x61, %eax
    cmpl $6, %eax
    jae Lhn_no
    addl $10, %eax
Lhn_r:
    ret
Lhn_no:
    movl $-1, %eax
    ret

.p2align 4
l_url_decode:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    xorl %r14d, %r14d
Lud_l:
    cmpq %r12, %r14
    jae Lud_done
    movzbl (%rbx, %r14), %r15d
    cmpl $0x2b, %r15d
    jne Lud_pct
    movq %r13, %rdi
    movl $0x20, %esi
    call pm_buf_append_char
    incq %r14
    jmp Lud_l
Lud_pct:
    cmpl $0x25, %r15d
    jne Lud_lit
    leaq 2(%r14), %rax
    cmpq %r12, %rax
    jae Lud_lit
    movzbl 1(%rbx, %r14), %edi
    call l_hex_nibble
    testl %eax, %eax
    js Lud_lit
    movl %eax, 0(%rsp)
    movzbl 2(%rbx, %r14), %edi
    call l_hex_nibble
    testl %eax, %eax
    js Lud_lit
    movl 0(%rsp), %esi
    shll $4, %esi
    orl %eax, %esi
    movq %r13, %rdi
    call pm_buf_append_char
    addq $3, %r14
    jmp Lud_l
Lud_lit:
    movq %r13, %rdi
    movl %r15d, %esi
    call pm_buf_append_char
    incq %r14
    jmp Lud_l
Lud_done:
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_query_get:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $40, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movl %edx, 24(%rsp)
    movq %rcx, 0(%rsp)
    movq %rcx, %rdi
    call pm_buf_clear
    movl 24(%rsp), %edi
    call pm_sp
    movq %rax, 8(%rsp)
    movq %rax, %rdi
    call strlen@PLT
    movq %rax, 16(%rsp)
    xorl %r13d, %r13d
Lqg_l:
    cmpq %r12, %r13
    jae Lqg_no
    movq %r13, %r14
Lqg_amp:
    cmpq %r12, %r14
    jae Lqg_seg
    cmpb $0x26, (%rbx, %r14)
    je Lqg_seg
    incq %r14
    jmp Lqg_amp
Lqg_seg:
    movq %r13, %r15
Lqg_eq:
    cmpq %r14, %r15
    jae Lqg_nx
    cmpb $0x3d, (%rbx, %r15)
    je Lqg_chk
    incq %r15
    jmp Lqg_eq
Lqg_chk:
    movq %r15, %rax
    subq %r13, %rax
    cmpq 16(%rsp), %rax
    jne Lqg_nx
    leaq (%rbx, %r13), %rdi
    movq 8(%rsp), %rsi
    movq 16(%rsp), %rdx
    call memcmp@PLT
    testl %eax, %eax
    jnz Lqg_nx
    leaq 1(%rbx, %r15), %rdi
    movq %r14, %rsi
    subq %r15, %rsi
    decq %rsi
    movq 0(%rsp), %rdx
    call l_url_decode
    movl $1, %eax
    jmp Lqg_ret
Lqg_nx:
    leaq 1(%r14), %r13
    jmp Lqg_l
Lqg_no:
    xorl %eax, %eax
Lqg_ret:
    addq $40, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_scope_has_token:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movl %edx, %edi
    call pm_sp
    movq %rax, %r13
    movq %rax, %rdi
    call strlen@PLT
    movq %rax, %r14
    xorl %r15d, %r15d
Lsht_skip:
    cmpq %r12, %r15
    jae Lsht_no
    cmpb $0x20, (%rbx, %r15)
    ja Lsht_tok
    incq %r15
    jmp Lsht_skip
Lsht_tok:
    movq %r15, %rax
Lsht_end:
    cmpq %r12, %rax
    jae Lsht_cmp
    cmpb $0x20, (%rbx, %rax)
    jbe Lsht_cmp
    incq %rax
    jmp Lsht_end
Lsht_cmp:
    movq %rax, 0(%rsp)
    subq %r15, %rax
    cmpq %r14, %rax
    jne Lsht_nx
    leaq (%rbx, %r15), %rdi
    movq %r13, %rsi
    movq %r14, %rdx
    call memcmp@PLT
    testl %eax, %eax
    jz Lsht_yes
Lsht_nx:
    movq 0(%rsp), %r15
    jmp Lsht_skip
Lsht_yes:
    movl $1, %eax
    jmp Lsht_ret
Lsht_no:
    xorl %eax, %eax
Lsht_ret:
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_has_ctrl_chars:
    xorl %ecx, %ecx
Lhcc_l:
    cmpq %rsi, %rcx
    jae Lhcc_no
    movzbl (%rdi, %rcx), %eax
    cmpl $0x20, %eax
    jb Lhcc_yes
    cmpl $0x7f, %eax
    je Lhcc_yes
    incq %rcx
    jmp Lhcc_l
Lhcc_yes:
    movl $1, %eax
    ret
Lhcc_no:
    xorl %eax, %eax
    ret

.p2align 4
l_is_uuid:
    cmpq $36, %rsi
    jne Liu_no
    xorl %ecx, %ecx
Liu_l:
    cmpq $36, %rcx
    jae Liu_yes
    movzbl (%rdi, %rcx), %eax
    cmpq $8, %rcx
    je Liu_dash
    cmpq $13, %rcx
    je Liu_dash
    cmpq $18, %rcx
    je Liu_dash
    cmpq $23, %rcx
    je Liu_dash
    leal -0x30(%rax), %edx
    cmpl $10, %edx
    jb Liu_nx
    orl $0x20, %eax
    subl $0x61, %eax
    cmpl $6, %eax
    jb Liu_nx
    jmp Liu_no
Liu_dash:
    cmpl $0x2d, %eax
    jne Liu_no
Liu_nx:
    incq %rcx
    jmp Liu_l
Liu_yes:
    movl $1, %eax
    ret
Liu_no:
    xorl %eax, %eax
    ret

.p2align 4
l_get_or_create_device_id:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $6296, %rsp
    movq %rdi, %rbx
    leaq 112(%rsp), %rdi
    movl $1024, %esi
    call pm_auth_agent_dir
    testl %eax, %eax
    jle Lgcd_fb
    movl %eax, %r12d
    movl $OS_SET_FILE, %edi
    call pm_sp
    movq %rax, %r13
    movq %rax, %rdi
    call strlen@PLT
    leaq (%r12, %rax), %rcx
    cmpq $1024, %rcx
    jae Lgcd_fb
    leaq 112(%rsp, %r12), %rdi
    movq %r13, %rsi
    leaq 1(%rax), %rdx
    call memcpy@PLT
    leaq 112(%rsp), %rdi
    leaq 1136(%rsp), %rsi
    movl $1056, %edx
    movl $15000, %ecx
    call pm_auth_lock
    testl %eax, %eax
    jnz Lgcd_fb
    xorl %r12d, %r12d
    xorl %r13d, %r13d
    leaq 112(%rsp), %rdi
    leaq 72(%rsp), %rsi
    leaq 88(%rsp), %rdx
    movl $0x100000, %ecx
    call pm_auth_read_file_raw
    testq %rax, %rax
    jnz Lgcd_rd_ok
    cmpl $1, 88(%rsp)
    je Lgcd_gen
    jmp Lgcd_gen_only
Lgcd_rd_ok:
    movq %rax, %r12
    movq 72(%rsp), %r13
    movq %rsp, %rdi
    xorl %esi, %esi
    movq %r12, %rdx
    movq %r13, %rcx
    call pm_parse_json_obj
    movq %rax, %r14
    testq %r14, %r14
    jz Lgcd_free_a
    movq %r14, %rdi
    movl $OS_K_DEVID, %esi
    leaq 32(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lgcd_gen_with_root
    movq 32(%rsp), %rdi
    movq 40(%rsp), %rsi
    call l_is_uuid
    testl %eax, %eax
    jz Lgcd_gen_with_root
    movq %rbx, %rdi
    movq 32(%rsp), %rsi
    movq 40(%rsp), %rdx
    call memcpy@PLT
    movb $0, 36(%rbx)
    jmp Lgcd_noa
Lgcd_free_a:
    movq %rsp, %rdi
    call pm_arena_destroy
    testq %r12, %r12
    jz Lgcd_gen_only
    movq %r12, %rdi
    call free@PLT
Lgcd_gen_only:
    movq %rbx, %rdi
    call l_gen_uuid_v4
    jmp Lgcd_unl
Lgcd_gen:
    xorl %r14d, %r14d
Lgcd_gen_with_root:
    movq %rbx, %rdi
    call l_gen_uuid_v4
    leaq 48(%rsp), %rdi
    movl $512, %esi
    call pm_buf_init
    leaq 48(%rsp), %rdi
    movl $OS_J_OPEN, %esi
    call pm_bcs
    movl $0, 92(%rsp)
    testq %r14, %r14
    jz Lgcd_emit_id
    movq OFF_JVAL_OBJ_ENTRIES(%r14), %rax
    movq OFF_JVAL_OBJ_COUNT(%r14), %rcx
    movq %rax, 96(%rsp)
    movq %rcx, 104(%rsp)
    xorl %r15d, %r15d
Lgcd_el:
    cmpq 104(%rsp), %r15
    jae Lgcd_emit_id
    imulq $SZ_PM_JSON_KV, %r15, %rax
    addq 96(%rsp), %rax
    movq %rax, 80(%rsp)
    movq OFF_JKV_KEY(%rax), %rdi
    movq (OFF_JKV_KEY + 8)(%rax), %rsi
    movl $OS_K_DEVID, %edx
    call pm_seq
    testl %eax, %eax
    jnz Lgcd_enx
    cmpl $0, 92(%rsp)
    jz Lgcd_ek0
    leaq 48(%rsp), %rdi
    movl $OS_J_SEP, %esi
    call pm_bcs
Lgcd_ek0:
    movq 80(%rsp), %rax
    leaq 48(%rsp), %rdi
    movl $OS_J_IND2, %esi
    movq OFF_JKV_KEY(%rax), %rdx
    movq (OFF_JKV_KEY + 8)(%rax), %rcx
    call pm_bkvn
    leaq 48(%rsp), %rdi
    movl $OS_J_COL, %esi
    call pm_bcs
    movq 80(%rsp), %rax
    movq OFF_JKV_VAL(%rax), %rdi
    leaq 48(%rsp), %rsi
    call pm_json_stringify
    incl 92(%rsp)
Lgcd_enx:
    incq %r15
    jmp Lgcd_el
Lgcd_emit_id:
    cmpl $0, 92(%rsp)
    jz Lgcd_id0
    leaq 48(%rsp), %rdi
    movl $OS_J_SEP, %esi
    call pm_bcs
Lgcd_id0:
    leaq 48(%rsp), %rdi
    movl $OS_J_DEVID_K, %esi
    movq %rbx, %rdx
    movl $36, %ecx
    call pm_bkvn
    leaq 48(%rsp), %rdi
    movl $OS_J_CLOSE, %esi
    call pm_bcs
    leaq 112(%rsp), %rdi
    leaq 2192(%rsp), %rsi
    call realpath@PLT
    testq %rax, %rax
    jnz Lgcd_wtmp
    leaq 2192(%rsp), %rdi
    leaq 112(%rsp), %rsi
    movl $1024, %edx
    call memcpy@PLT
Lgcd_wtmp:
    leaq 2192(%rsp), %rdi
    movq (48 + OFF_BUF_DATA)(%rsp), %rsi
    movq (48 + OFF_BUF_LEN)(%rsp), %rdx
    call pm_auth_atomic_write
    leaq 48(%rsp), %rdi
    call pm_buf_free
Lgcd_noa:
    testq %r14, %r14
    jz Lgcd_nof
    movq %rsp, %rdi
    call pm_arena_destroy
Lgcd_nof:
    testq %r12, %r12
    jz Lgcd_unl
    movq %r12, %rdi
    call free@PLT
Lgcd_unl:
    leaq 1136(%rsp), %rdi
    call pm_auth_unlock
    jmp Lgcd_ret
Lgcd_fb:
    movq %rbx, %rdi
    call l_gen_uuid_v4
Lgcd_ret:
    addq $6296, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_url_is_trusted:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq %rdi, %rbx
    movl %esi, %r12d
    testq %rbx, %rbx
    jz Luit_no
    movq %rbx, %rdi
    call strlen@PLT
    movq %rbx, %rdi
    movq %rax, %rsi
    call l_has_ctrl_chars
    testl %eax, %eax
    jnz Luit_no
    movq %rbx, %rdi
    movl $OS_HTTPS_PFX, %esi
    call pm_sstarts
    testl %eax, %eax
    jnz Luit_yes
    testl %r12d, %r12d
    jnz Luit_test_http
    movq %rbx, %rdi
    movl $OS_HTTP_PFX, %esi
    call pm_sstarts
    testl %eax, %eax
    jnz Luit_yes
    jmp Luit_no
Luit_test_http:
    movl $OS_TENV_BASE, %edi
    call l_tov
    testq %rax, %rax
    jz Luit_no
    movq %rbx, %rdi
    movl $OS_HTTP_LOOP, %esi
    call pm_sstarts
    testl %eax, %eax
    jnz Luit_yes
Luit_no:
    xorl %eax, %eax
    jmp Luit_ret
Luit_yes:
    movl $1, %eax
Luit_ret:
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_open_browser:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $120, %rsp
    movq %rdi, %rbx
    movl $OS_TENV_NOBROWSER, %edi
    call l_tov
    testq %rax, %rax
    jnz Lob_ret
    movq %rbx, %rdi
    xorl %esi, %esi
    call l_url_is_trusted
    testl %eax, %eax
    jz Lob_ret
    movq %rsp, %rdi
    call posix_spawn_file_actions_init@PLT
    movl $OS_DEVNULL, %edi
    call pm_sp
    movq %rax, %r12
    xorl %r13d, %r13d
Lob_fd:
    movq %rsp, %rdi
    movl %r13d, %esi
    movq %r12, %rdx
    movl $SYS_O_RDONLY, %ecx
    movl $SYS_O_WRONLY, %eax
    testl %r13d, %r13d
    cmovnel %eax, %ecx
    xorl %r8d, %r8d
    call posix_spawn_file_actions_addopen@PLT
    incl %r13d
    cmpl $3, %r13d
    jb Lob_fd
    leaq Lxdg_open(%rip), %r12
    movq %r12, 80(%rsp)
    movq %rbx, 88(%rsp)
    movq $0, 96(%rsp)
    movq environ@GOTPCREL(%rip), %rax
    movq (%rax), %r9
    leaq 104(%rsp), %rdi
    movq %r12, %rsi
    movq %rsp, %rdx
    xorl %ecx, %ecx
    leaq 80(%rsp), %r8
    call posix_spawnp@PLT
    movl %eax, %r13d
    movq %rsp, %rdi
    call posix_spawn_file_actions_destroy@PLT
    testl %r13d, %r13d
    jnz Lob_ret
    movl 104(%rsp), %edi
    leaq 108(%rsp), %rsi
    xorl %edx, %edx
    call waitpid@PLT
Lob_ret:
    addq $120, %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_abortable_sleep:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    call pm_now_ms
    leaq (%rax, %rbx), %r13
Lasl_l:
    movq %r12, %rdi
    call l_is_aborted
    testl %eax, %eax
    jnz Lasl_ab
    call pm_now_ms
    movq %r13, %rcx
    subq %rax, %rcx
    jle Lasl_ok
    movl $25, %eax
    cmpq %rax, %rcx
    cmovaq %rax, %rcx
    imull $1000, %ecx, %edi
    call usleep@PLT
    jmp Lasl_l
Lasl_ok:
    xorl %eax, %eax
    jmp Lasl_ret
Lasl_ab:
    movl $-2, %eax
Lasl_ret:
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_http_collect:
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
    movq %rdx, %r13
    cmpq $0x40000, %r12
    ja Lhc_err
    movq OFF_BUF_LEN(%r13), %r14
    leaq (%r14, %r12), %r15
    cmpq $0x40000, %r15
    ja Lhc_err
    movq OFF_BUF_CAP(%r13), %rcx
    leaq 1(%r15), %rax
    cmpq %rcx, %rax
    jbe Lhc_copy
    movq %rcx, 0(%rsp)
    leaq (%rcx, %rcx), %rdx
    cmpq %rax, %rdx
    cmovbq %rax, %rdx
    movq %rdx, 8(%rsp)
    movq %rdx, %rdi
    call malloc@PLT
    testq %rax, %rax
    jz Lhc_err
    movq %rax, 16(%rsp)
    movq OFF_BUF_DATA(%r13), %rsi
    testq %rsi, %rsi
    jz Lhc_swap
    testq %r14, %r14
    jz Lhc_zero_old
    movq %rax, %rdi
    movq %r14, %rdx
    call memcpy@PLT
Lhc_zero_old:
    movq OFF_BUF_DATA(%r13), %rdi
    movq 0(%rsp), %rsi
    call pm_zero_free
Lhc_swap:
    movq 16(%rsp), %rax
    movq 8(%rsp), %rdx
    movq %rax, OFF_BUF_DATA(%r13)
    movq %rdx, OFF_BUF_CAP(%r13)
Lhc_copy:
    movq OFF_BUF_DATA(%r13), %rax
    testq %rax, %rax
    jz Lhc_err
    testq %r12, %r12
    jz Lhc_nul
    leaq (%rax, %r14), %rdi
    movq %rbx, %rsi
    movq %r12, %rdx
    call memcpy@PLT
Lhc_nul:
    movq OFF_BUF_DATA(%r13), %rax
    movb $0, (%rax, %r15)
    movq %r15, OFF_BUF_LEN(%r13)
    xorl %eax, %eax
    jmp Lhc_ret
Lhc_err:
    movl $1, %eax
Lhc_ret:
    addq $24, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_http_to_watch:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $8, %rsp
    movq %rdi, %rbx
Lhtw_l:
    movl 4(%rbx), %eax
    testl %eax, %eax
    jnz Lhtw_done
    movq 8(%rbx), %rdi
    call l_is_aborted
    testl %eax, %eax
    jnz Lhtw_trig
    call pm_now_ms
    cmpq 16(%rbx), %rax
    jae Lhtw_trig
    movl $20000, %edi
    call usleep@PLT
    jmp Lhtw_l
Lhtw_trig:
    movb $1, %al
    xchgb %al, 0(%rbx)
Lhtw_done:
    xorl %eax, %eax
    addq $8, %rsp
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_http_do_to:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $360, %rsp
    movq %rdi, 320(%rsp)
    movq %rsi, 328(%rsp)
    movq %rdx, 336(%rsp)
    movq %rcx, 344(%rsp)
    movq %r8, %rbx
    movq %r9, %r12
    movq 16(%rbp), %r13
    movq 24(%rbp), %r14
    movq $0, (%r13)
    movq %r12, %rdi
    call pm_buf_clear
    movq %rbx, %rdi
    call l_is_aborted
    testl %eax, %eax
    jnz Lhdt_ab
    testq %r14, %r14
    jz Lhdt_err
    movq $0, 288(%rsp)
    movq %rbx, 296(%rsp)
    call pm_now_ms
    addq %r14, %rax
    movq %rax, 304(%rsp)
    movq $0, 312(%rsp)
    leaq 312(%rsp), %rdi
    xorl %esi, %esi
    leaq l_http_to_watch(%rip), %rdx
    leaq 288(%rsp), %rcx
    call pthread_create@PLT
    movl %eax, 352(%rsp)
    movq 320(%rsp), %rdi
    movq 328(%rsp), %rsi
    movq 336(%rsp), %rdx
    movq 344(%rsp), %rcx
    leaq 288(%rsp), %r8
    leaq l_http_collect(%rip), %r9
    movq %r12, 0(%rsp)
    movq %r13, 8(%rsp)
    leaq 32(%rsp), %rax
    movq %rax, 16(%rsp)
    movq $256, 24(%rsp)
    call pm_http_stream
    movl %eax, %r15d
    movl $1, %eax
    xchgl %eax, 292(%rsp)
    cmpl $0, 352(%rsp)
    jnz Lhdt_nojoin
    movq 312(%rsp), %rdi
    xorl %esi, %esi
    call pthread_join@PLT
Lhdt_nojoin:
    leaq 32(%rsp), %rdi
    movl $256, %esi
    call pm_zero
    movq %rbx, %rdi
    call l_is_aborted
    testl %eax, %eax
    jnz Lhdt_ab
    testl %r15d, %r15d
    jnz Lhdt_err
    movzbl 288(%rsp), %eax
    testl %eax, %eax
    jnz Lhdt_err
    xorl %eax, %eax
    jmp Lhdt_ret
Lhdt_ab:
    movl $-2, %eax
    jmp Lhdt_ret
Lhdt_err:
    movl $-1, %eax
Lhdt_ret:
    addq $360, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_http_do:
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
    movq %rdx, %r13
    movq %rcx, %r14
    movq %r8, %r15
    movq %r9, 16(%rsp)
    movl $OS_TENV_TIMEOUT, %edi
    movl $30000, %esi
    call l_tov_u64
    movq 16(%rbp), %rcx
    movq %rcx, 0(%rsp)
    movq %rax, 8(%rsp)
    movq %rbx, %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    movq %r14, %rcx
    movq %r15, %r8
    movq 16(%rsp), %r9
    call l_http_do_to
    addq $24, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_http_do_2xx:
    pushq %rbp
    movq %rsp, %rbp
    subq $16, %rsp
    leaq 8(%rsp), %rax
    movq %rax, 0(%rsp)
    call l_http_do
    testl %eax, %eax
    jnz Lhd2_ret
    movq 8(%rsp), %rcx
    subq $200, %rcx
    cmpq $100, %rcx
    setae %al
    movzbl %al, %eax
    negl %eax
Lhd2_ret:
    addq $16, %rsp
    popq %rbp
    ret

.p2align 4
l_json_parse_resp:
    movq OFF_BUF_DATA(%rsi), %rdx
    movq OFF_BUF_LEN(%rsi), %rcx
    xorl %esi, %esi
    jmp pm_parse_json_obj

.p2align 4
l_json_pos_num:
    xorl %ecx, %ecx
l_json_num_checked:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    subq $16, %rsp
    movq %rdx, %rbx
    movl %ecx, %r12d
    movq %rsp, %rdx
    call pm_jgn
    testl %eax, %eax
    jz Ljpn_no
    movq 0(%rsp), %rax
    shrq $52, %rax
    andl $0x7ff, %eax
    cmpl $0x7ff, %eax
    je Ljpn_no
    movsd 0(%rsp), %xmm0
    xorpd %xmm1, %xmm1
    ucomisd %xmm1, %xmm0
    jp Ljpn_no
    jb Ljpn_no
    ja Ljpn_ok
    testl %r12d, %r12d
    jz Ljpn_no
Ljpn_ok:
    cvttsd2siq %xmm0, %rax
    testq %rax, %rax
    js Ljpn_no
    movq %rax, (%rbx)
    movl $1, %eax
    jmp Ljpn_ret
Ljpn_no:
    xorl %eax, %eax
Ljpn_ret:
    addq $16, %rsp
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_json_nonneg_num_or_str:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $24, %rsp
    movq %rdi, %rbx
    movl %esi, %r12d
    movq %rdx, %r13
    movl $1, %ecx
    call l_json_num_checked
    testl %eax, %eax
    jnz Ljnns_ok
    movq %rbx, %rdi
    movl %r12d, %esi
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    jz Ljnns_no
    movq 0(%rsp), %rsi
    movq 8(%rsp), %rcx
    testq %rcx, %rcx
    jz Ljnns_no
    xorl %edx, %edx
Ljnns_ws:
    cmpq %rcx, %rdx
    jae Ljnns_no
    cmpb $0x20, (%rsi, %rdx)
    ja Ljnns_dig
    incq %rdx
    jmp Ljnns_ws
Ljnns_dig:
    xorl %eax, %eax
    xorl %r8d, %r8d
Ljnns_dl:
    cmpq %rcx, %rdx
    jae Ljnns_end
    movzbl (%rsi, %rdx), %r9d
    cmpl $0x20, %r9d
    jbe Ljnns_trail
    subl $0x30, %r9d
    cmpl $10, %r9d
    jae Ljnns_no
    imulq $10, %rax, %rax
    addq %r9, %rax
    movl $1, %r8d
    incq %rdx
    jmp Ljnns_dl
Ljnns_trail:
    cmpq %rcx, %rdx
    jae Ljnns_end
    cmpb $0x20, (%rsi, %rdx)
    ja Ljnns_no
    incq %rdx
    jmp Ljnns_trail
Ljnns_end:
    testl %r8d, %r8d
    jz Ljnns_no
    movq %rax, (%r13)
Ljnns_ok:
    movl $1, %eax
    jmp Ljnns_ret
Ljnns_no:
    xorl %eax, %eax
Ljnns_ret:
    addq $24, %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_cb_host_port:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movl %edi, %ebx
    movq %rsi, %r12
    movq %rdx, %r13
    movl $OS_ENV_CB_HOST, %edi
    call pm_senv
    testq %rax, %rax
    jz Lchp_defh
    cmpb $0, (%rax)
    jne Lchp_st
Lchp_defh:
    movl $OS_LOOPBACK, %edi
    call pm_sp
Lchp_st:
    movq %rax, (%r12)
    testq %r13, %r13
    jz Lchp_done
    movl $OS_TENV_PORT, %edi
    movq %rbx, %rsi
    call l_tov_u64
    movl %eax, (%r13)
Lchp_done:
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_build_redir_uri:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movq %rsi, %r12
    movzwl %dx, %r13d
    movq %rcx, %r14
    movl $OS_HTTP_PFX, %esi
    call pm_bcs
    movq %rbx, %rdi
    movq %r12, %rsi
    call pm_buf_append_cstr
    movq %rbx, %rdi
    movl $0x3a, %esi
    call pm_buf_append_char
    movq %rbx, %rdi
    movq %r13, %rsi
    call pm_buf_append_u64
    movq %rbx, %rdi
    movq %r14, %rsi
    call pm_buf_append_cstr
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_dev_show:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq %rdi, %rbx
    movq %rsi, %r12
    call l_ui_show
    movq %r12, %rdi
    call l_open_browser
    movq %rbx, %rdi
    movl $OS_ST_WAIT_DEV, %esi
    call l_ui_status
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_cb_show_and_wait:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rdi, OFF_CB_UI(%r13)
    movq %rcx, OFF_CB_SIG(%r13)
    imulq $1000, %r8, %rax
    movq %rax, OFF_CB_TIMEOUT(%r13)
    movq %rbx, %rdi
    movq %r12, %rsi
    xorl %edx, %edx
    call l_ui_show
    movq %r12, %rdi
    call l_open_browser
    movq %rbx, %rdi
    movl $OS_ST_WAIT, %esi
    call l_ui_status
    movq %r13, %rdi
    call l_cb_wait
    movl %eax, %r14d
    movl OFF_CB_FD(%r13), %edi
    testl %edi, %edi
    js Lcsw_nocl
    call close@PLT
Lcsw_nocl:
    testl %r14d, %r14d
    jnz Lcsw_ret
    movq %rbx, %rdi
    movl $OS_ST_EXCH, %esi
    call l_ui_status
Lcsw_ret:
    movl %r14d, %eax
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_poll_fd:
    pushq %rbp
    movq %rsp, %rbp
    subq $16, %rsp
    movl %edi, 0(%rsp)
    movl $SYS_POLLIN, 4(%rsp)
    movq %rsp, %rdi
    movl %esi, %edx
    movl $1, %esi
    call poll@PLT
    addq $16, %rsp
    popq %rbp
    ret

.p2align 4
l_sock_setup:
    movl $SYS_F_SETFD, %esi
    movl $SYS_FD_CLOEXEC, %edx
    xorl %eax, %eax
    jmp fcntl@PLT

.p2align 4
l_cb_start:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $40, %rsp
    movq %rdi, %rbx
    movw %si, 8(%rsp)
    movq %rdx, %r12
    movq %rcx, %r13
    movq %r8, %r14
    movl $-1, (%r12)
    movw $0, (%r13)
    testq %r14, %r14
    jz Lcbs_sock
    movl $0, (%r14)
Lcbs_sock:
    movl $SYS_AF_INET, %edi
    movl $SYS_SOCK_STREAM, %esi
    xorl %edx, %edx
    call socket@PLT
    testl %eax, %eax
    js Lcbs_err
    movl %eax, %r15d
    movl %eax, %edi
    call l_sock_setup
    movl $1, 0(%rsp)
    movl %r15d, %edi
    movl $SYS_SOL_SOCKET, %esi
    movl $SYS_SO_REUSEADDR, %edx
    leaq 0(%rsp), %rcx
    movl $4, %r8d
    call setsockopt@PLT
    movq $0, 16(%rsp)
    movq $0, 24(%rsp)
    movw $SYS_AF_INET, (16 + OFF_SIN_FAMILY)(%rsp)
    movzwl 8(%rsp), %eax
    rolw $8, %ax
    movw %ax, (16 + OFF_SIN_PORT)(%rsp)
    movl $SYS_AF_INET, %edi
    movq %rbx, %rsi
    leaq (16 + OFF_SIN_ADDR)(%rsp), %rdx
    call inet_pton@PLT
    cmpl $1, %eax
    je Lcbs_bind
    movl $0x0100007f, (16 + OFF_SIN_ADDR)(%rsp)
Lcbs_bind:
    movl %r15d, %edi
    leaq 16(%rsp), %rsi
    movl $SIZEOF_SOCKADDR_IN, %edx
    call bind@PLT
    testl %eax, %eax
    jnz Lcbs_close_err
    movl %r15d, %edi
    movl $8, %esi
    call listen@PLT
    testl %eax, %eax
    jnz Lcbs_close_err
    movl $SIZEOF_SOCKADDR_IN, 4(%rsp)
    movl %r15d, %edi
    leaq 16(%rsp), %rsi
    leaq 4(%rsp), %rdx
    call getsockname@PLT
    testl %eax, %eax
    jnz Lcbs_close_err
    movzwl (16 + OFF_SIN_PORT)(%rsp), %eax
    rolw $8, %ax
    movw %ax, (%r13)
    movl %r15d, %edi
    movl $SYS_F_SETFL, %esi
    movl $SYS_O_NONBLOCK, %edx
    xorl %eax, %eax
    call fcntl@PLT
    movl %r15d, (%r12)
    xorl %eax, %eax
    jmp Lcbs_ret
Lcbs_close_err:
    call __errno_location@PLT
    movl (%rax), %ebx
    movl %r15d, %edi
    call close@PLT
    jmp Lcbs_sterr
Lcbs_err:
    call __errno_location@PLT
    movl (%rax), %ebx
Lcbs_sterr:
    testq %r14, %r14
    jz Lcbs_retm1
    movl %ebx, (%r14)
Lcbs_retm1:
    movl $-1, %eax
Lcbs_ret:
    addq $40, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_send_http_cstr:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movl %edi, %ebx
    movl %esi, %edi
    call pm_sp
    movq %rax, %r12
    movq %rax, %rdi
    call strlen@PLT
    movq %rax, %r13
    xorl %r14d, %r14d
Lshc_l:
    cmpq %r13, %r14
    jae Lshc_done
    movl %ebx, %edi
    leaq (%r12, %r14), %rsi
    movq %r13, %rdx
    subq %r14, %rdx
    movl $LX_MSG_NOSIGNAL, %ecx
    call send@PLT
    testq %rax, %rax
    jg Lshc_adv
    jz Lshc_done
    call __errno_location@PLT
    cmpl $SYS_EINTR, (%rax)
    je Lshc_l
    jmp Lshc_done
Lshc_adv:
    addq %rax, %r14
    jmp Lshc_l
Lshc_done:
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_cb_drain_headers:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $520, %rsp
    movl %edi, %ebx
    movq %rsi, %r12
    movq %rdx, %r13
    xorl %r14d, %r14d
    xorl %r15d, %r15d
Lcdh_scan:
    xorl %ecx, %ecx
Lcdh_sl:
    cmpq %r13, %rcx
    jae Lcdh_poll
    movzbl (%r12, %rcx), %eax
    incq %rcx
    cmpl $0x0a, %eax
    jne Lcdh_cr
    testl %r15d, %r15d
    jnz Lcdh_done
    movl $1, %r15d
    jmp Lcdh_sl
Lcdh_cr:
    cmpl $0x0d, %eax
    je Lcdh_sl
    xorl %r15d, %r15d
    jmp Lcdh_sl
Lcdh_poll:
    cmpq $0x10000, %r14
    jae Lcdh_done
    movl %ebx, %edi
    movl $100, %esi
    call l_poll_fd
    testl %eax, %eax
    jle Lcdh_done
    movl %ebx, %edi
    movq %rsp, %rsi
    movl $512, %edx
    call read@PLT
    testq %rax, %rax
    jle Lcdh_done
    addq %rax, %r14
    movq %rsp, %r12
    movq %rax, %r13
    jmp Lcdh_scan
Lcdh_done:
    movq %rsp, %rdi
    movl $512, %esi
    call pm_zero
    addq $520, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_cb_report_err_str:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %r12, %rdi
    movq %r13, %rsi
    movl $OS_ERR_DENIED, %edx
    call pm_seq
    testl %eax, %eax
    jnz Lcre_den
    movq %r12, %rdi
    movq %r13, %rsi
    movl $OS_ERR_ADENIED, %edx
    call pm_seq
    movl $OS_ST_FAILED, %esi
    movl $OS_ST_DENIED, %ecx
    testl %eax, %eax
    cmovnel %ecx, %esi
    jmp Lcre_send
Lcre_den:
    movl $OS_ST_DENIED, %esi
Lcre_send:
    movq %rbx, %rdi
    call l_ui_status
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_cb_chk_state:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq OFF_CB_STATE(%rdx), %rbx
    testq %rbx, %rbx
    jz Lccs_ok
    movl %ecx, %r12d
    movq %r8, %r13
    movl $OS_P_STATE, %edx
    movq %r13, %rcx
    call l_query_get
    testl %eax, %eax
    jnz Lccs_cmp
    testl %r12d, %r12d
    jnz Lccs_bad
    jmp Lccs_ok
Lccs_cmp:
    movq OFF_BUF_DATA(%r13), %rdi
    movq OFF_BUF_LEN(%r13), %rsi
    movq %rbx, %rdx
    call pm_str_eq_c
    testl %eax, %eax
    jz Lccs_bad
Lccs_ok:
    xorl %eax, %eax
    jmp Lccs_ret
Lccs_bad:
    movl $-1, %eax
Lccs_ret:
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_cb_chk_err:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq %rdx, %rbx
    movq %rcx, %r12
    movl $OS_P_ERROR, %edx
    call l_query_get
    testl %eax, %eax
    jz Lcce_no
    cmpq $0, OFF_BUF_LEN(%r12)
    jz Lcce_no
    movq OFF_CB_UI(%rbx), %rdi
    movq OFF_BUF_DATA(%r12), %rsi
    movq OFF_BUF_LEN(%r12), %rdx
    call l_cb_report_err_str
    movl $1, %eax
    jmp Lcce_ret
Lcce_no:
    xorl %eax, %eax
Lcce_ret:
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_cb_get_code_cid:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movl $OS_P_CODE, %edx
    movq OFF_CB_CODE(%r13), %rcx
    call l_query_get
    testl %eax, %eax
    jz Lcgcc_bad
    movq OFF_CB_CODE(%r13), %rax
    cmpq $0, OFF_BUF_LEN(%rax)
    jz Lcgcc_bad
    movzwl OFF_CB_FLAGS(%r13), %eax
    testl $CB_FL_REQ_CID, %eax
    jz Lcgcc_ok
    movq %rbx, %rdi
    movq %r12, %rsi
    movl $OS_P_CID, %edx
    movq OFF_CB_CID(%r13), %rcx
    call l_query_get
    testl %eax, %eax
    jz Lcgcc_bad
    movq OFF_CB_CID(%r13), %rax
    cmpq $0, OFF_BUF_LEN(%rax)
    jz Lcgcc_bad
Lcgcc_ok:
    xorl %eax, %eax
    jmp Lcgcc_ret
Lcgcc_bad:
    movl $-1, %eax
Lcgcc_ret:
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_cb_handle_client:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $4184, %rsp
    movl %edi, %ebx
    movq %rsi, %r12
    call l_sock_setup
    call pm_now_ms
    leaq 2000(%rax), %r13
    xorl %r14d, %r14d
Lchc_rd:
    movq OFF_CB_SIG(%r12), %rdi
    call l_is_aborted
    testl %eax, %eax
    jnz Lchc_keep
    call pm_now_ms
    movq %r13, %rcx
    subq %rax, %rcx
    jle Lchc_keep
    movl $50, %eax
    cmpq %rax, %rcx
    cmovaq %rax, %rcx
    movl %ebx, %edi
    movl %ecx, %esi
    call l_poll_fd
    testl %eax, %eax
    js Lchc_keep
    jz Lchc_rd
    movl %ebx, %edi
    leaq 64(%rsp, %r14), %rsi
    movl $4095, %edx
    subq %r14, %rdx
    call read@PLT
    testq %rax, %rax
    jle Lchc_got_eof
    addq %rax, %r14
    movb $0, 64(%rsp, %r14)
    xorl %ecx, %ecx
Lchc_fcr:
    cmpq %r14, %rcx
    jae Lchc_chk_full
    cmpb $0x0a, 64(%rsp, %rcx)
    je Lchc_parse
    incq %rcx
    jmp Lchc_fcr
Lchc_chk_full:
    cmpq $4090, %r14
    jb Lchc_rd
Lchc_got_eof:
    testq %r14, %r14
    jz Lchc_keep
Lchc_parse:
    movl %ebx, %edi
    leaq 64(%rsp), %rsi
    movq %r14, %rdx
    call l_cb_drain_headers
    cmpq $6, %r14
    jb Lchc_404
    cmpl $0x20544547, 64(%rsp)
    jne Lchc_404
    leaq 68(%rsp), %r15
    xorl %ecx, %ecx
Lchc_sp:
    leaq 4(%rcx), %rax
    cmpq %r14, %rax
    jae Lchc_404
    movzbl (%r15, %rcx), %eax
    cmpl $0x20, %eax
    je Lchc_end_t
    cmpl $0x0d, %eax
    je Lchc_end_t
    cmpl $0x0a, %eax
    je Lchc_end_t
    incq %rcx
    jmp Lchc_sp
Lchc_end_t:
    xorl %edx, %edx
Lchc_fq:
    cmpq %rcx, %rdx
    jae Lchc_noq
    cmpb $0x3f, (%r15, %rdx)
    je Lchc_hasq
    incq %rdx
    jmp Lchc_fq
Lchc_hasq:
    movq %rdx, 40(%rsp)
    leaq 1(%r15, %rdx), %rax
    movq %rax, 24(%rsp)
    subq %rdx, %rcx
    decq %rcx
    movq %rcx, 32(%rsp)
    jmp Lchc_chk_path
Lchc_noq:
    movq %rcx, 40(%rsp)
    movq %r15, 24(%rsp)
    movq $0, 32(%rsp)
Lchc_chk_path:
    movq %r15, %rdi
    movq 40(%rsp), %rsi
    movq OFF_CB_PATH(%r12), %rdx
    call pm_str_eq_c
    testl %eax, %eax
    jz Lchc_404
    movq %rsp, %rdi
    movl $128, %esi
    call pm_buf_init
    movq 24(%rsp), %rdi
    movq 32(%rsp), %rsi
    movq %r12, %rdx
    movl $1, %ecx
    movq %rsp, %r8
    call l_cb_chk_state
    testl %eax, %eax
    jnz Lchc_400_state
    movq 24(%rsp), %rdi
    movq 32(%rsp), %rsi
    movq %r12, %rdx
    movq %rsp, %rcx
    call l_cb_chk_err
    testl %eax, %eax
    jz Lchc_get_code
    movl $OS_HTTP_400_BAD, %esi
    movl $-1, 48(%rsp)
    jmp Lchc_send_free
Lchc_get_code:
    movq 24(%rsp), %rdi
    movq 32(%rsp), %rsi
    movq %r12, %rdx
    call l_cb_get_code_cid
    testl %eax, %eax
    jnz Lchc_400_bad
    movl $OS_HTTP_200, %esi
    movl $0, 48(%rsp)
    jmp Lchc_send_free
Lchc_400_state:
    movl $OS_HTTP_400_STATE, %esi
    movl $1, 48(%rsp)
    jmp Lchc_send_free
Lchc_400_bad:
    movl $OS_HTTP_400_BAD, %esi
    movl $1, 48(%rsp)
Lchc_send_free:
    movl %ebx, %edi
    call l_send_http_cstr
    movq %rsp, %rdi
    call pm_buf_zero_free
    jmp Lchc_fin
Lchc_404:
    movl %ebx, %edi
    movl $OS_HTTP_404, %esi
    call l_send_http_cstr
Lchc_keep:
    movl $1, 48(%rsp)
Lchc_fin:
    movl %ebx, %edi
    movl $SYS_SHUT_WR, %esi
    call shutdown@PLT
    movl %ebx, %edi
    movl $50, %esi
    call l_poll_fd
    testl %eax, %eax
    jle Lchc_cl
    movl %ebx, %edi
    leaq 64(%rsp), %rsi
    movl $256, %edx
    call read@PLT
Lchc_cl:
    movl %ebx, %edi
    call close@PLT
    leaq 64(%rsp), %rdi
    movl $4096, %esi
    call pm_zero
    movl 48(%rsp), %eax
    addq $4184, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_cb_parse_manual:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $40, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
Lpm_tr0:
    movzbl (%rbx), %eax
    testl %eax, %eax
    jz Lpm_err
    cmpl $0x20, %eax
    ja Lpm_tr1
    incq %rbx
    jmp Lpm_tr0
Lpm_tr1:
    movq %rbx, %rdi
    call strlen@PLT
    movq %rax, %r13
Lpm_tr2:
    testq %r13, %r13
    jz Lpm_err
    cmpb $0x20, -1(%rbx, %r13)
    ja Lpm_go
    decq %r13
    jmp Lpm_tr2
Lpm_go:
    movq %rsp, %rdi
    movl $128, %esi
    call pm_buf_init
    movq %rbx, %rdi
    movl $OS_HTTP_PFX, %esi
    call pm_sstarts
    testl %eax, %eax
    jnz Lpm_url
    movq %rbx, %rdi
    movl $OS_HTTPS_PFX, %esi
    call pm_sstarts
    testl %eax, %eax
    jnz Lpm_url
    movzwl OFF_CB_FLAGS(%r12), %r14d
    testl $CB_FL_STRICT_PFX, %r14d
    jnz Lpm_bad_url
    testl $CB_FL_HASH_STATE, %r14d
    jz Lpm_chk_ceq
    xorl %r15d, %r15d
Lpm_fh:
    cmpq %r13, %r15
    jae Lpm_chk_ceq
    cmpb $0x23, (%rbx, %r15)
    je Lpm_hash
    incq %r15
    jmp Lpm_fh
Lpm_hash:
    testq %r15, %r15
    jz Lpm_err_buf
    movq OFF_CB_STATE(%r12), %rdx
    testq %rdx, %rdx
    jz Lpm_hash_cp
    leaq 1(%r15), %rax
    movq %r13, %rsi
    subq %rax, %rsi
    jz Lpm_hash_cp
    leaq (%rbx, %rax), %rdi
    call pm_str_eq_c
    testl %eax, %eax
    jz Lpm_state_err
Lpm_hash_cp:
    movq OFF_CB_CODE(%r12), %rdi
    movq %rbx, %rsi
    movq %r15, %rdx
    call pm_buf_set
    jmp Lpm_ok
Lpm_chk_ceq:
    movq %rbx, %rdi
    movq %r13, %rsi
    movl $OS_P_CODE, %edx
    movq OFF_CB_CODE(%r12), %rcx
    call l_query_get
    testl %eax, %eax
    jz Lpm_bare
    movq OFF_CB_STATE(%r12), %r15
    testq %r15, %r15
    jz Lpm_chk_clen
    movq %rbx, %rdi
    movq %r13, %rsi
    movl $OS_P_STATE, %edx
    movq %rsp, %rcx
    call l_query_get
    testl %eax, %eax
    jz Lpm_chk_clen
    movq OFF_BUF_LEN(%rsp), %rsi
    testq %rsi, %rsi
    jz Lpm_chk_clen
    movq OFF_BUF_DATA(%rsp), %rdi
    movq %r15, %rdx
    call pm_str_eq_c
    testl %eax, %eax
    jz Lpm_state_err
    jmp Lpm_chk_clen
Lpm_bare:
    testl $CB_FL_BARE_CODE, %r14d
    jz Lpm_err_buf
    movq OFF_CB_CODE(%r12), %rdi
    movq %rbx, %rsi
    movq %r13, %rdx
    call pm_buf_set
    jmp Lpm_ok
Lpm_url:
    movzwl OFF_CB_FLAGS(%r12), %r14d
    testl $CB_FL_STRICT_PFX, %r14d
    jz Lpm_url_q
    movq OFF_CB_PFX(%r12), %rax
    testq %rax, %rax
    jz Lpm_url_q
    movq %rax, %rdi
    call strlen@PLT
    movq %rax, %r15
    cmpq %r15, %r13
    jbe Lpm_bad_url
    movq %rbx, %rdi
    movq OFF_CB_PFX(%r12), %rsi
    movq %r15, %rdx
    call memcmp@PLT
    testl %eax, %eax
    jnz Lpm_bad_url
    cmpb $0x3f, (%rbx, %r15)
    jne Lpm_bad_url
Lpm_url_q:
    xorl %ecx, %ecx
Lpm_uq_f:
    cmpq %r13, %rcx
    jae Lpm_err_buf
    cmpb $0x3f, (%rbx, %rcx)
    je Lpm_uq_found
    incq %rcx
    jmp Lpm_uq_f
Lpm_uq_found:
    leaq 1(%rbx, %rcx), %rax
    movq %rax, 24(%rsp)
    movq %r13, %rdx
    subq %rcx, %rdx
    decq %rdx
    xorl %ecx, %ecx
Lpm_uq_h:
    cmpq %rdx, %rcx
    jae Lpm_uq_go
    cmpb $0x23, (%rax, %rcx)
    je Lpm_uq_tr
    incq %rcx
    jmp Lpm_uq_h
Lpm_uq_tr:
    movq %rcx, %rdx
Lpm_uq_go:
    movq %rdx, 32(%rsp)
    movq 24(%rsp), %rdi
    movq %rdx, %rsi
    movq %r12, %rdx
    movq %rsp, %rcx
    call l_cb_chk_err
    testl %eax, %eax
    jnz Lpm_err_buf
    movq 24(%rsp), %rdi
    movq 32(%rsp), %rsi
    movq %r12, %rdx
    movl %r14d, %ecx
    andl $CB_FL_STRICT_PFX, %ecx
    movq %rsp, %r8
    call l_cb_chk_state
    testl %eax, %eax
    jnz Lpm_state_err
    movq 24(%rsp), %rdi
    movq 32(%rsp), %rsi
    movq %r12, %rdx
    call l_cb_get_code_cid
    testl %eax, %eax
    jnz Lpm_err_buf
    jmp Lpm_ok
Lpm_chk_clen:
    movq OFF_CB_CODE(%r12), %rax
    cmpq $0, OFF_BUF_LEN(%rax)
    jz Lpm_err_buf
Lpm_ok:
    movq %rsp, %rdi
    call pm_buf_zero_free
    xorl %eax, %eax
    jmp Lpm_ret
Lpm_state_err:
    movl $OS_ST_STATE_ERR, %esi
    jmp Lpm_ui_err
Lpm_bad_url:
    movl $OS_ST_BAD_URL, %esi
Lpm_ui_err:
    movq OFF_CB_UI(%r12), %rdi
    call l_ui_status
Lpm_err_buf:
    movq %rsp, %rdi
    call pm_buf_zero_free
Lpm_err:
    movl $-1, %eax
Lpm_ret:
    addq $40, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_cb_wait:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %rdi, %rbx
    movl $1, %edi
    movl $8192, %esi
    call calloc@PLT
    movq %rax, %r12
    testq %r12, %r12
    jz Lcbw_err0
    movl $OS_TENV_TIMEOUT, %edi
    movq OFF_CB_TIMEOUT(%rbx), %rsi
    call l_tov_u64
    movq %rax, %r13
    call pm_now_ms
    addq %rax, %r13
Lcbw_l:
    movq OFF_CB_SIG(%rbx), %rdi
    call l_is_aborted
    testl %eax, %eax
    jnz Lcbw_cancel
    movq OFF_CB_UI(%rbx), %r15
    testq %r15, %r15
    jz Lcbw_poll
    movq OFF_OUI_PASTED(%r15), %rax
    testq %rax, %rax
    jz Lcbw_poll
    movb $0, (%r12)
    movq %r12, %rdi
    movl $8192, %esi
    movq OFF_OUI_CTX(%r15), %rdx
    call *%rax
    testl %eax, %eax
    jz Lcbw_poll
    movq %r12, %rdi
    call strlen@PLT
    cmpq $8191, %rax
    jae Lcbw_plong
    movq %r12, %rdi
    movq %rbx, %rsi
    call l_cb_parse_manual
    movl %eax, %r14d
    jmp Lcbw_ret
Lcbw_plong:
    movq OFF_CB_UI(%rbx), %rdi
    movl $OS_ST_PASTE_LONG, %esi
    call l_ui_status
    jmp Lcbw_err
Lcbw_poll:
    movl OFF_CB_FD(%rbx), %r14d
    testl %r14d, %r14d
    js Lcbw_sleep
    movl %r14d, %edi
    movl $50, %esi
    call l_poll_fd
    testl %eax, %eax
    jle Lcbw_time
    movl %r14d, %edi
    xorl %esi, %esi
    xorl %edx, %edx
    call accept@PLT
    testl %eax, %eax
    js Lcbw_time
    movl %eax, %edi
    movq %rbx, %rsi
    call l_cb_handle_client
    testl %eax, %eax
    jz Lcbw_ok
    js Lcbw_err
    jmp Lcbw_time
Lcbw_sleep:
    movl $50000, %edi
    call usleep@PLT
Lcbw_time:
    call pm_now_ms
    cmpq %r13, %rax
    jb Lcbw_l
    movq OFF_CB_UI(%rbx), %rdi
    movl $OS_ST_TIMEOUT, %esi
    call l_ui_status
    jmp Lcbw_err
Lcbw_cancel:
    movq OFF_CB_UI(%rbx), %rdi
    movl $OS_ST_CANCEL, %esi
    call l_ui_status
    movl $-2, %r14d
    jmp Lcbw_ret
Lcbw_ok:
    xorl %r14d, %r14d
    jmp Lcbw_ret
Lcbw_err:
    movl $-1, %r14d
Lcbw_ret:
    movq %r12, %rdi
    movl $8192, %esi
    call pm_zero_free
    movl %r14d, %eax
    jmp Lcbw_out
Lcbw_err0:
    movl $-1, %eax
Lcbw_out:
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_device_poll:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $24, %rsp
    movq %rdi, %rbx
    movl $OS_TENV_POLLMIN, %edi
    movl $1000, %esi
    call l_tov_u64
    movq %rax, %r12
    movl $OS_TENV_POLLMIN, %edi
    call l_tov
    movl $5000, %ecx
    testq %rax, %rax
    cmovneq %r12, %rcx
    movq %rcx, 8(%rsp)
    movq OFF_DP_INT_S(%rbx), %rax
    movl $5, %ecx
    cmpq $0, %rax
    cmovleq %rcx, %rax
    imulq $1000, %rax, %r13
    cmpq %r12, %r13
    cmovbq %r12, %r13
    movl $OS_TENV_POLLMIN, %edi
    call l_tov
    testq %rax, %rax
    jz Ldp_dl
    cmpq %r12, %r13
    cmovaq %r12, %r13
Ldp_dl:
    movq OFF_DP_EXP_S(%rbx), %rax
    movl $900, %ecx
    cmpq $0, %rax
    cmovleq %rcx, %rax
    imulq $1000, %rax, %rsi
    movl $OS_TENV_TIMEOUT, %edi
    call l_tov_u64
    movq %rax, %r14
    call pm_now_ms
    addq %rax, %r14
    cmpq $0, OFF_DP_WAIT0(%rbx)
    jnz Ldp_wait
Ldp_loop:
    call pm_now_ms
    cmpq %r14, %rax
    jae Ldp_to
    movq OFF_DP_SIG(%rbx), %rdi
    call l_is_aborted
    testl %eax, %eax
    jnz Ldp_ab
    movq $0, 0(%rsp)
    movq OFF_DP_FN(%rbx), %rax
    movq OFF_DP_CTX(%rbx), %rdi
    movq %rsp, %rsi
    call *%rax
    testl %eax, %eax
    jz Ldp_ok
    cmpl $-2, %eax
    je Ldp_ab
    testl %eax, %eax
    js Ldp_err
    cmpl $2, %eax
    jne Ldp_wait
    movq 0(%rsp), %rax
    cmpq $0, %rax
    jle Ldp_inc
    imulq $1000, %rax, %r13
    cmpq %r12, %r13
    cmovbq %r12, %r13
    jmp Ldp_wait
Ldp_inc:
    addq 8(%rsp), %r13
Ldp_wait:
    call pm_now_ms
    movq %r14, %rcx
    subq %rax, %rcx
    jle Ldp_to
    movq %r13, %rdi
    cmpq %rcx, %rdi
    cmovaq %rcx, %rdi
    movq OFF_DP_SIG(%rbx), %rsi
    call l_abortable_sleep
    testl %eax, %eax
    jz Ldp_loop
Ldp_ab:
    movq OFF_DP_UI(%rbx), %rdi
    movl $OS_ST_CANCEL, %esi
    call l_ui_status
    movl $-2, %eax
    jmp Ldp_ret
Ldp_to:
    movq OFF_DP_UI(%rbx), %rdi
    movl $OS_ST_TIMEOUT, %esi
    call l_ui_status
Ldp_err:
    movl $-1, %eax
    jmp Ldp_ret
Ldp_ok:
    xorl %eax, %eax
Ldp_ret:
    addq $24, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_codex_parse_token:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $240, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rsp, %rdi
    movq %rbx, %rsi
    call l_json_parse_resp
    movq %rax, %r14
    testq %r14, %r14
    jz Lcpt_err_a
    movq %r14, %rdi
    movl $OS_JK_ACCESS, %esi
    leaq 32(%rsp), %rdx
    call l_jgs_ne
    testl %eax, %eax
    jz Lcpt_err_a
    movq %r14, %rdi
    movl $OS_JK_REFRESH, %esi
    leaq 48(%rsp), %rdx
    call l_jgs_ne
    testl %eax, %eax
    jz Lcpt_err_a
    movq %r14, %rdi
    movl $OS_JK_EXPIRES, %esi
    leaq 224(%rsp), %rdx
    call l_json_pos_num
    testl %eax, %eax
    jz Lcpt_err_a
    movq 32(%rsp), %rdi
    movq 40(%rsp), %rsi
    leaq 96(%rsp), %rdx
    movl $CAP_AC_EXTRA_ID, %ecx
    call pm_extract_chatgpt_acct
    testq %rax, %rax
    jz Lcpt_err_a
    leaq 96(%rsp), %rcx
    movq %rcx, 64(%rsp)
    movq %rax, 72(%rsp)
    movq $0, 80(%rsp)
    movq $0, 88(%rsp)
    call pm_now_ms
    movq 224(%rsp), %rdx
    imulq $1000, %rdx, %rdx
    addq %rax, %rdx
    movq %r12, %rdi
    movq %r13, %rsi
    leaq 32(%rsp), %rcx
    call l_cred_fill
    movl %eax, %r14d
    leaq 96(%rsp), %rdi
    movl $CAP_AC_EXTRA_ID, %esi
    call pm_zero
    jmp Lcpt_fin_a
Lcpt_err_a:
    movl $-1, %r14d
Lcpt_fin_a:
    movq %rsp, %rdi
    call pm_arena_zero_destroy
    movl %r14d, %eax
    addq $240, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_codex_exchange:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $136, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rcx, %r14
    movq %r8, %r15
    movq %r9, 120(%rsp)
    movq %rsp, %rdi
    movl $256, %esi
    call pm_buf_init
    leaq 24(%rsp), %rdi
    movl $2, %esi
    call l_sec_buf_init_n
    movq %rsp, %rdi
    xorl %esi, %esi
    movl $OS_OAI_BASE, %edx
    movl $OS_CODEX_TOK_P, %ecx
    call l_base_url_mode
    movq %rbx, 96(%rsp)
    movq %r12, 104(%rsp)
    movq %r13, 112(%rsp)
    leaq 24(%rsp), %rdi
    movl $OS_F_CODEX_EXCH, %esi
    leaq 96(%rsp), %rdx
    call l_form_emit
    leaq 72(%rsp), %rdi
    xorl %esi, %esi
    call l_hdrs_form
    movq (0 + OFF_BUF_DATA)(%rsp), %rdi
    leaq 72(%rsp), %rsi
    movq (24 + OFF_BUF_DATA)(%rsp), %rdx
    movq (24 + OFF_BUF_LEN)(%rsp), %rcx
    movq %r14, %r8
    leaq 48(%rsp), %r9
    call l_http_do_2xx
    movl %eax, %ebx
    testl %ebx, %ebx
    jnz Lce_fin
    leaq 48(%rsp), %rdi
    movq 120(%rsp), %rsi
    movq %r15, %rdx
    call l_codex_parse_token
    movl %eax, %ebx
Lce_fin:
    movq %rsp, %rdi
    movl $3, %esi
    call pm_buf_zero_free_n
    movl %ebx, %eax
    addq $136, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_login_codex_browser:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $408, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rsp, %rdi
    movl $3, %esi
    movl $256, %edx
    call pm_buf_init_n
    leaq 160(%rsp), %rdi
    leaq 208(%rsp), %rsi
    call l_pkce_gen
    leaq 256(%rsp), %rdi
    movl $16, %esi
    call l_rand_buf
    leaq 256(%rsp), %rdi
    movl $16, %esi
    leaq 272(%rsp), %rdx
    call pm_hex_encode
    leaq 256(%rsp), %rdi
    movl $16, %esi
    call pm_zero
    movl $1455, %edi
    leaq 320(%rsp), %rsi
    leaq 328(%rsp), %rdx
    call l_cb_host_port
    movl 328(%rsp), %r14d
    movq 320(%rsp), %rdi
    movl %r14d, %esi
    leaq (72 + OFF_CB_FD)(%rsp), %rdx
    leaq (72 + OFF_CB_PORT)(%rsp), %rcx
    leaq 332(%rsp), %r8
    call l_cb_start
    testl %eax, %eax
    jz Llcb_redir
    movl $-1, (72 + OFF_CB_FD)(%rsp)
    movw %r14w, (72 + OFF_CB_PORT)(%rsp)
Llcb_redir:
    movl $OS_LOCALHOST, %edi
    call pm_sp
    movq %rax, %r15
    movl $OS_CODEX_CB_PATH, %edi
    call pm_sp
    movq %rax, %rcx
    leaq 24(%rsp), %rdi
    movq %r15, %rsi
    movzwl (72 + OFF_CB_PORT)(%rsp), %edx
    call l_build_redir_uri
    movq %rsp, %rdi
    xorl %esi, %esi
    movl $OS_OAI_BASE, %edx
    movl $OS_CODEX_AUTH_P, %ecx
    call l_base_url_mode
    movq %rsp, %rdi
    movl $0x3f, %esi
    call pm_buf_append_char
    movq (24 + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, 336(%rsp)
    leaq 208(%rsp), %rax
    movq %rax, 344(%rsp)
    leaq 272(%rsp), %rax
    movq %rax, 352(%rsp)
    movq %rsp, %rdi
    movl $OS_F_CODEX_AUTH, %esi
    leaq 336(%rsp), %rdx
    call l_form_emit
    movw $(CB_FL_BARE_CODE | CB_FL_HASH_STATE), (72 + OFF_CB_FLAGS)(%rsp)
    movl $OS_CODEX_CB_PATH, %edi
    call pm_sp
    movq %rax, (72 + OFF_CB_PATH)(%rsp)
    leaq 272(%rsp), %rax
    movq %rax, (72 + OFF_CB_STATE)(%rsp)
    movq $0, (72 + OFF_CB_PFX)(%rsp)
    leaq 48(%rsp), %rax
    movq %rax, (72 + OFF_CB_CODE)(%rsp)
    movq $0, (72 + OFF_CB_CID)(%rsp)
    movq %rbx, %rdi
    movq (0 + OFF_BUF_DATA)(%rsp), %rsi
    leaq 72(%rsp), %rdx
    movq %r12, %rcx
    movl $900, %r8d
    call l_cb_show_and_wait
    movl %eax, %r14d
    testl %r14d, %r14d
    jnz Llcb_fin
    movq (48 + OFF_BUF_DATA)(%rsp), %rdi
    leaq 160(%rsp), %rsi
    movq (24 + OFF_BUF_DATA)(%rsp), %rdx
    movq %r12, %rcx
    movq %rbx, %r8
    movq %r13, %r9
    call l_codex_exchange
    movl %eax, %r14d
Llcb_fin:
    leaq 160(%rsp), %rdi
    movl $160, %esi
    call pm_zero
    movq %rsp, %rdi
    movl $3, %esi
    call pm_buf_zero_free_n
    movl %r14d, %eax
    addq $408, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_codex_dev_poll_cb:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $168, %rsp
    movq %rdi, %rbx
    leaq 16(%rsp), %rdi
    movl $2, %esi
    movl $256, %edx
    call pm_buf_init_n
    leaq 16(%rsp), %rdi
    movl $OS_J_DAI0, %esi
    movq OFF_CDP_DAI(%rbx), %rdx
    call pm_bkv
    leaq 16(%rsp), %rdi
    movl $OS_J_UC, %esi
    movq OFF_CDP_UC(%rbx), %rdx
    call pm_bkv
    leaq 16(%rsp), %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    leaq 64(%rsp), %rdi
    xorl %esi, %esi
    movl $OS_HDR_JSON, %edx
    call l_hdrs_ct
    leaq 88(%rsp), %rax
    movq %rax, 0(%rsp)
    movq OFF_CDP_URL(%rbx), %rdi
    leaq 64(%rsp), %rsi
    movq (16 + OFF_BUF_DATA)(%rsp), %rdx
    movq (16 + OFF_BUF_LEN)(%rsp), %rcx
    movq OFF_CDP_SIG(%rbx), %r8
    leaq 40(%rsp), %r9
    call l_http_do
    movl %eax, %r12d
    testl %r12d, %r12d
    jnz Lcdpc_fin
    movq 88(%rsp), %r13
    leaq -200(%r13), %rax
    cmpq $100, %rax
    jae Lcdpc_chk_pend
    leaq 96(%rsp), %rdi
    leaq 40(%rsp), %rsi
    call l_json_parse_resp
    movq %rax, %r14
    testq %r14, %r14
    jz Lcdpc_err_a
    movq %r14, %rdi
    movl $OS_JK_AUTH_CODE, %esi
    leaq 128(%rsp), %rdx
    call l_jgs_ne
    testl %eax, %eax
    jz Lcdpc_err_a
    movq %r14, %rdi
    movl $OS_JK_CODE_VERIF, %esi
    leaq 144(%rsp), %rdx
    call l_jgs_ne
    testl %eax, %eax
    jz Lcdpc_err_a
    movq OFF_CDP_CODE(%rbx), %rdi
    movq 128(%rsp), %rsi
    movq 136(%rsp), %rdx
    call pm_buf_set
    movq OFF_CDP_VERIF(%rbx), %rdi
    movq 144(%rsp), %rsi
    movq 152(%rsp), %rdx
    call pm_buf_set
    xorl %r12d, %r12d
    jmp Lcdpc_fin_a
Lcdpc_chk_pend:
    cmpq $403, %r13
    je Lcdpc_pend
    cmpq $404, %r13
    je Lcdpc_pend
    leaq 96(%rsp), %rdi
    leaq 40(%rsp), %rsi
    call l_json_parse_resp
    movq %rax, %r14
    testq %r14, %r14
    jz Lcdpc_err_a
    movq %r14, %rdi
    movl $OS_JK_ERROR, %esi
    call pm_jog
    testq %rax, %rax
    jz Lcdpc_err_a
    movl OFF_JVAL_TYPE(%rax), %ecx
    cmpl $3, %ecx
    je Lcdpc_estr
    cmpl $5, %ecx
    jne Lcdpc_err_a
    movq %rax, %rdi
    movl $OS_JK_CODE, %esi
    leaq 128(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lcdpc_err_a
    movq 128(%rsp), %r14
    movq 136(%rsp), %r15
    jmp Lcdpc_ecmp
Lcdpc_estr:
    movq OFF_JVAL_STR(%rax), %r14
    movq (OFF_JVAL_STR + 8)(%rax), %r15
Lcdpc_ecmp:
    movq %r14, %rdi
    movq %r15, %rsi
    movl $OS_ERR_CODEX_PEND, %edx
    call pm_seq
    testl %eax, %eax
    jnz Lcdpc_pend_a
    movq %r14, %rdi
    movq %r15, %rsi
    movl $OS_ERR_SLOW, %edx
    call pm_seq
    testl %eax, %eax
    jnz Lcdpc_slow_a
Lcdpc_err_a:
    movl $-1, %r12d
    jmp Lcdpc_fin_a
Lcdpc_pend_a:
    movl $1, %r12d
    jmp Lcdpc_fin_a
Lcdpc_slow_a:
    movl $2, %r12d
Lcdpc_fin_a:
    leaq 96(%rsp), %rdi
    call pm_arena_zero_destroy
    jmp Lcdpc_fin
Lcdpc_pend:
    movl $1, %r12d
Lcdpc_fin:
    leaq 16(%rsp), %rdi
    movl $2, %esi
    call pm_buf_zero_free_n
    movl %r12d, %eax
    addq $168, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_login_codex_device:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $408, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rsp, %rdi
    movl $7, %esi
    movl $128, %edx
    call pm_buf_init_n
    movq %rsp, %rdi
    xorl %esi, %esi
    movl $OS_OAI_BASE, %edx
    movl $OS_CODEX_DEV_UC_P, %ecx
    call l_base_url_mode
    movl $OS_CODEX_CID, %edi
    call pm_sp
    movq %rax, %rdx
    leaq 24(%rsp), %rdi
    movl $OS_J_CID0, %esi
    call pm_bkv
    leaq 24(%rsp), %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    leaq 168(%rsp), %rdi
    xorl %esi, %esi
    movl $OS_HDR_JSON, %edx
    call l_hdrs_ct
    movq (0 + OFF_BUF_DATA)(%rsp), %rdi
    leaq 168(%rsp), %rsi
    movq (24 + OFF_BUF_DATA)(%rsp), %rdx
    movq (24 + OFF_BUF_LEN)(%rsp), %rcx
    movq %r12, %r8
    leaq 48(%rsp), %r9
    call l_http_do_2xx
    movl %eax, %r14d
    testl %r14d, %r14d
    jnz Llcd_fin
    leaq 192(%rsp), %rdi
    leaq 48(%rsp), %rsi
    call l_json_parse_resp
    movq %rax, %r15
    testq %r15, %r15
    jz Llcd_err_a
    movq %r15, %rdi
    movl $OS_JK_DEV_AUTH_ID, %esi
    leaq 224(%rsp), %rdx
    call l_jgs_ne
    testl %eax, %eax
    jz Llcd_err_a
    movq %r15, %rdi
    movl $OS_JK_USER_CODE, %esi
    leaq 240(%rsp), %rdx
    call l_jgs_ne
    testl %eax, %eax
    jz Llcd_err_a
    movq 240(%rsp), %rdi
    movq 248(%rsp), %rsi
    call l_has_ctrl_chars
    testl %eax, %eax
    jnz Llcd_err_a
    movq %r15, %rdi
    movl $OS_JK_INTERVAL, %esi
    leaq 256(%rsp), %rdx
    call l_json_nonneg_num_or_str
    testl %eax, %eax
    jz Llcd_err_a
    leaq 72(%rsp), %rdi
    movq 224(%rsp), %rsi
    movq 232(%rsp), %rdx
    call pm_buf_append
    leaq 96(%rsp), %rdi
    movq 240(%rsp), %rsi
    movq 248(%rsp), %rdx
    call pm_buf_append
    leaq 192(%rsp), %rdi
    call pm_arena_zero_destroy
    movq %rsp, %rdi
    xorl %esi, %esi
    movl $OS_OAI_BASE, %edx
    movl $OS_CODEX_DEV_VR_P, %ecx
    call l_base_url_mode
    movq %rbx, %rdi
    movq (0 + OFF_BUF_DATA)(%rsp), %rsi
    movq (96 + OFF_BUF_DATA)(%rsp), %rdx
    call l_dev_show
    movq %rsp, %rdi
    xorl %esi, %esi
    movl $OS_OAI_BASE, %edx
    movl $OS_CODEX_DEV_TK_P, %ecx
    call l_base_url_mode
    movq (0 + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, (264 + OFF_CDP_URL)(%rsp)
    movq (72 + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, (264 + OFF_CDP_DAI)(%rsp)
    movq (96 + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, (264 + OFF_CDP_UC)(%rsp)
    movq %r12, (264 + OFF_CDP_SIG)(%rsp)
    leaq 120(%rsp), %rax
    movq %rax, (264 + OFF_CDP_CODE)(%rsp)
    leaq 144(%rsp), %rax
    movq %rax, (264 + OFF_CDP_VERIF)(%rsp)
    leaq l_codex_dev_poll_cb(%rip), %rax
    movq %rax, (312 + OFF_DP_FN)(%rsp)
    leaq 264(%rsp), %rax
    movq %rax, (312 + OFF_DP_CTX)(%rsp)
    movq %r12, (312 + OFF_DP_SIG)(%rsp)
    movq %rbx, (312 + OFF_DP_UI)(%rsp)
    movq 256(%rsp), %rax
    movq %rax, (312 + OFF_DP_INT_S)(%rsp)
    movq $900, (312 + OFF_DP_EXP_S)(%rsp)
    movq $0, (312 + OFF_DP_WAIT0)(%rsp)
    leaq 312(%rsp), %rdi
    call l_device_poll
    movl %eax, %r14d
    testl %r14d, %r14d
    jnz Llcd_fin
    movq %rbx, %rdi
    movl $OS_ST_EXCH, %esi
    call l_ui_status
    movq %rsp, %rdi
    xorl %esi, %esi
    movl $OS_OAI_BASE, %edx
    movl $OS_CODEX_DEV_RD_P, %ecx
    call l_base_url_mode
    movq (120 + OFF_BUF_DATA)(%rsp), %rdi
    movq (144 + OFF_BUF_DATA)(%rsp), %rsi
    movq (0 + OFF_BUF_DATA)(%rsp), %rdx
    movq %r12, %rcx
    movq %rbx, %r8
    movq %r13, %r9
    call l_codex_exchange
    movl %eax, %r14d
    jmp Llcd_fin
Llcd_err_a:
    leaq 192(%rsp), %rdi
    call pm_arena_zero_destroy
    movl $-1, %r14d
Llcd_fin:
    movq %rsp, %rdi
    movl $7, %esi
    call pm_buf_zero_free_n
    movl %r14d, %eax
    addq $408, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_chatgpt_parse_token:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $120, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movl %edx, %r13d
    movq %rcx, %r14
    movq %r8, 104(%rsp)
    movq %rsp, %rdi
    movq %rbx, %rsi
    call l_json_parse_resp
    movq %rax, %r15
    testq %r15, %r15
    jz Lcgpt_err
    testl %r13d, %r13d
    jz Lcgpt_acc
    movq %r15, %rdi
    movl $OS_JK_ID_TOKEN, %esi
    leaq 32(%rsp), %rdx
    call l_jgs_ne
    testl %eax, %eax
    jz Lcgpt_err
Lcgpt_acc:
    movq %r15, %rdi
    movl $OS_JK_ACCESS, %esi
    leaq 32(%rsp), %rdx
    call l_jgs_ne
    testl %eax, %eax
    jz Lcgpt_err
    movq %r15, %rdi
    movl $OS_JK_REFRESH, %esi
    leaq 48(%rsp), %rdx
    call l_jgs_ne
    testl %eax, %eax
    jz Lcgpt_err
    movq %r15, %rdi
    movl $OS_JK_SCOPE, %esi
    leaq 80(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lcgpt_err
    movq 80(%rsp), %rdi
    movq 88(%rsp), %rsi
    movl $OS_CGPT_DIRECT_SC, %edx
    call l_scope_has_token
    testl %eax, %eax
    jz Lcgpt_err
    movq %r15, %rdi
    movl $OS_JK_EXPIRES, %esi
    leaq 96(%rsp), %rdx
    call l_json_pos_num
    testl %eax, %eax
    jz Lcgpt_err
    movq %r12, %rdi
    call strlen@PLT
    movq %r12, 64(%rsp)
    movq %rax, 72(%rsp)
    call pm_now_ms
    movq 96(%rsp), %rdx
    imulq $1000, %rdx, %rdx
    addq %rax, %rdx
    subq $180000, %rdx
    movq %r14, %rdi
    movq 104(%rsp), %rsi
    leaq 32(%rsp), %rcx
    call l_cred_fill
    movl %eax, %ebx
    jmp Lcgpt_fin
Lcgpt_err:
    movl $-1, %ebx
Lcgpt_fin:
    movq %rsp, %rdi
    call pm_arena_zero_destroy
    movl %ebx, %eax
    addq $120, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_login_chatgpt:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $632, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rsp, %rdi
    movl $4, %esi
    movl $256, %edx
    call pm_buf_init_n
    leaq 96(%rsp), %rdi
    movl $2, %esi
    call l_sec_buf_init_n
    leaq 224(%rsp), %rdi
    leaq 272(%rsp), %rsi
    call l_pkce_gen
    leaq 320(%rsp), %rdi
    movl $32, %esi
    call l_rand_buf
    leaq 320(%rsp), %rdi
    movl $32, %esi
    leaq 352(%rsp), %rdx
    call l_b64url_encode
    leaq 320(%rsp), %rdi
    movl $32, %esi
    call l_rand_buf
    leaq 320(%rsp), %rdi
    movl $32, %esi
    leaq 400(%rsp), %rdx
    call l_b64url_encode
    leaq 320(%rsp), %rdi
    movl $32, %esi
    call pm_zero
    movl $OS_URN_UUID, %edi
    call pm_sp
    leaq 448(%rsp), %rdi
    movq %rax, %rsi
    movl $9, %edx
    call memcpy@PLT
    leaq 457(%rsp), %rdi
    call l_get_or_create_device_id
    movl $1455, %edi
    leaq 544(%rsp), %rsi
    leaq 552(%rsp), %rdx
    call l_cb_host_port
    movq 544(%rsp), %rdi
    movl 552(%rsp), %esi
    leaq (144 + OFF_CB_FD)(%rsp), %rdx
    leaq (144 + OFF_CB_PORT)(%rsp), %rcx
    leaq 512(%rsp), %r8
    call l_cb_start
    testl %eax, %eax
    jz Llcg_redir
    movq %rbx, %rdi
    movl $OS_ST_PORT_BUSY, %esi
    call l_ui_status
    movl $-1, %r14d
    jmp Llcg_fin
Llcg_redir:
    movl $OS_LOOPBACK, %edi
    call pm_sp
    movq %rax, %r15
    movl $OS_CODEX_CB_PATH, %edi
    call pm_sp
    movq %rax, %rcx
    leaq 24(%rsp), %rdi
    movq %r15, %rsi
    movzwl (144 + OFF_CB_PORT)(%rsp), %edx
    call l_build_redir_uri
    movq %rsp, %rdi
    xorl %esi, %esi
    movl $OS_OAI_BASE, %edx
    movl $OS_CGPT_AUTH_P, %ecx
    call l_base_url_mode
    movq %rsp, %rdi
    movl $0x3f, %esi
    call pm_buf_append_char
    leaq 448(%rsp), %rax
    movq %rax, 560(%rsp)
    movq (24 + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, 568(%rsp)
    leaq 352(%rsp), %rax
    movq %rax, 576(%rsp)
    leaq 272(%rsp), %rax
    movq %rax, 584(%rsp)
    leaq 400(%rsp), %rax
    movq %rax, 592(%rsp)
    movq %rsp, %rdi
    movl $OS_F_CGPT_AUTH, %esi
    leaq 560(%rsp), %rdx
    call l_form_emit
    movw $(CB_FL_REQ_CID | CB_FL_STRICT_PFX), (144 + OFF_CB_FLAGS)(%rsp)
    movl $OS_CODEX_CB_PATH, %edi
    call pm_sp
    movq %rax, (144 + OFF_CB_PATH)(%rsp)
    leaq 352(%rsp), %rax
    movq %rax, (144 + OFF_CB_STATE)(%rsp)
    movq (24 + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, (144 + OFF_CB_PFX)(%rsp)
    leaq 48(%rsp), %rax
    movq %rax, (144 + OFF_CB_CODE)(%rsp)
    leaq 72(%rsp), %rax
    movq %rax, (144 + OFF_CB_CID)(%rsp)
    movq %rbx, %rdi
    movq (0 + OFF_BUF_DATA)(%rsp), %rsi
    leaq 144(%rsp), %rdx
    movq %r12, %rcx
    movl $900, %r8d
    call l_cb_show_and_wait
    movl %eax, %r14d
    testl %r14d, %r14d
    jnz Llcg_fin
    movq %rsp, %rdi
    xorl %esi, %esi
    movl $OS_OAI_BASE, %edx
    movl $OS_CGPT_TOK_P, %ecx
    call l_base_url_mode
    movq (72 + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, 560(%rsp)
    movq (48 + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, 568(%rsp)
    leaq 224(%rsp), %rax
    movq %rax, 576(%rsp)
    movq (24 + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, 584(%rsp)
    leaq 96(%rsp), %rdi
    movl $OS_F_CGPT_EXCH, %esi
    leaq 560(%rsp), %rdx
    call l_form_emit
    leaq 520(%rsp), %rdi
    movl $1, %esi
    call l_hdrs_form
    movq (0 + OFF_BUF_DATA)(%rsp), %rdi
    leaq 520(%rsp), %rsi
    movq (96 + OFF_BUF_DATA)(%rsp), %rdx
    movq (96 + OFF_BUF_LEN)(%rsp), %rcx
    movq %r12, %r8
    leaq 120(%rsp), %r9
    call l_http_do_2xx
    movl %eax, %r14d
    testl %r14d, %r14d
    jnz Llcg_fin
    leaq 120(%rsp), %rdi
    movq (72 + OFF_BUF_DATA)(%rsp), %rsi
    movl $1, %edx
    movq %r13, %rcx
    movq %rbx, %r8
    call l_chatgpt_parse_token
    movl %eax, %r14d
Llcg_fin:
    leaq 224(%rsp), %rdi
    movl $288, %esi
    call pm_zero
    movq %rsp, %rdi
    movl $6, %esi
    call pm_buf_zero_free_n
    movl %r14d, %eax
    addq $632, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_parse_std_token:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $136, %rsp
    movq %rsi, %rbx
    movq %rdx, %r12
    movq %rcx, %r13
    movq %r8, 104(%rsp)
    movl %r9d, 112(%rsp)
    movq %rdi, %rsi
    movq %rsp, %rdi
    call l_json_parse_resp
    movq %rax, %r14
    testq %r14, %r14
    jz Lpst_err
    movq %r14, %rdi
    movl $OS_JK_ACCESS, %esi
    leaq 32(%rsp), %rdx
    call l_jgs_ne
    testl %eax, %eax
    jz Lpst_err
    movq %r14, %rdi
    movl $OS_JK_REFRESH, %esi
    leaq 48(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jnz Lpst_ref_ok
    testq %r13, %r13
    jz Lpst_err
    movq %r13, %rdi
    call strlen@PLT
    testq %rax, %rax
    jz Lpst_err
    movq %r13, 48(%rsp)
    movq %rax, 56(%rsp)
    jmp Lpst_exp
Lpst_ref_ok:
    cmpq $0, 56(%rsp)
    jz Lpst_err
Lpst_exp:
    movq %r14, %rdi
    movl $OS_JK_EXPIRES, %esi
    leaq 96(%rsp), %rdx
    call l_json_pos_num
    testl %eax, %eax
    jnz Lpst_scope
    testl $1, 112(%rsp)
    jz Lpst_err
    movq %r14, %rdi
    movl $OS_JK_EXPIRES, %esi
    call pm_jog
    testq %rax, %rax
    jnz Lpst_err
    movq $3600, 96(%rsp)
Lpst_scope:
    movq $0, 64(%rsp)
    movq $0, 72(%rsp)
    movq $0, 80(%rsp)
    movq $0, 88(%rsp)
    testl $2, 112(%rsp)
    jz Lpst_fill
    movq %r14, %rdi
    movl $OS_JK_SCOPE, %esi
    leaq 80(%rsp), %rdx
    call pm_jgs
Lpst_fill:
    call pm_now_ms
    movq 96(%rsp), %rdx
    imulq $1000, %rdx, %rdx
    addq %rax, %rdx
    subq 104(%rsp), %rdx
    movq %rbx, %rdi
    movq %r12, %rsi
    leaq 32(%rsp), %rcx
    call l_cred_fill
    movl %eax, %r15d
    jmp Lpst_fin
Lpst_err:
    movl $-1, %r15d
Lpst_fin:
    movq %rsp, %rdi
    call pm_arena_zero_destroy
    movl %r15d, %eax
    addq $136, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_std_dev_poll_cb:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $184, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    leaq 16(%rsp), %rdi
    movl $2, %esi
    call l_sec_buf_init_n
    movq OFF_SDP_CID(%rbx), %rax
    movq %rax, 152(%rsp)
    movq OFF_SDP_DCODE(%rbx), %rax
    movq %rax, 160(%rsp)
    leaq 16(%rsp), %rdi
    movl $OS_F_STD_POLL, %esi
    leaq 152(%rsp), %rdx
    call l_form_emit
    leaq 64(%rsp), %rdi
    movl $1, %esi
    call l_hdrs_form
    leaq 88(%rsp), %rax
    movq %rax, 0(%rsp)
    movq OFF_SDP_URL(%rbx), %rdi
    leaq 64(%rsp), %rsi
    movq (16 + OFF_BUF_DATA)(%rsp), %rdx
    movq (16 + OFF_BUF_LEN)(%rsp), %rcx
    movq OFF_SDP_SIG(%rbx), %r8
    leaq 40(%rsp), %r9
    call l_http_do
    movl %eax, %r13d
    testl %r13d, %r13d
    jnz Lsdpc_fin
    movq 88(%rsp), %r14
    movl OFF_SDP_MODE(%rbx), %r15d
    cmpl $1, %r15d
    jne Lsdpc_chk2xx
    cmpq $500, %r14
    jge Lsdpc_fail
Lsdpc_chk2xx:
    leaq -200(%r14), %rax
    cmpq $100, %rax
    jae Lsdpc_err_parse
    cmpl $1, %r15d
    je Lsdpc_chk_acc
    cmpl $2, %r15d
    jne Lsdpc_std_tok
Lsdpc_chk_acc:
    leaq 96(%rsp), %rdi
    leaq 40(%rsp), %rsi
    call l_json_parse_resp
    movq %rax, %r14
    testq %r14, %r14
    jz Lsdpc_err_a
    movq %r14, %rdi
    movl $OS_JK_ACCESS, %esi
    leaq 128(%rsp), %rdx
    call l_jgs_ne
    testl %eax, %eax
    jz Lsdpc_200_to_err
    cmpl $1, %r15d
    je Lsdpc_kimi_ok
    movq OFF_SDP_IDTOK(%rbx), %rdi
    movq 128(%rsp), %rsi
    movq 136(%rsp), %rdx
    call pm_buf_set
    xorl %r13d, %r13d
    jmp Lsdpc_fin_a
Lsdpc_kimi_ok:
    leaq 96(%rsp), %rdi
    call pm_arena_zero_destroy
    jmp Lsdpc_std_tok
Lsdpc_200_to_err:
    leaq 96(%rsp), %rdi
    call pm_arena_zero_destroy
    jmp Lsdpc_err_parse
Lsdpc_std_tok:
    xorl %r9d, %r9d
    movl $1, %eax
    testl %r15d, %r15d
    cmovel %eax, %r9d
    movl $2, %eax
    cmpl $3, %r15d
    cmovel %eax, %r9d
    leaq 40(%rsp), %rdi
    movq OFF_SDP_CRED(%rbx), %rsi
    movq OFF_SDP_UI(%rbx), %rdx
    xorl %ecx, %ecx
    movq OFF_SDP_SKEW(%rbx), %r8
    call l_parse_std_token
    movl %eax, %r13d
    jmp Lsdpc_fin
Lsdpc_err_parse:
    leaq 96(%rsp), %rdi
    leaq 40(%rsp), %rsi
    call l_json_parse_resp
    movq %rax, %r14
    testq %r14, %r14
    jz Lsdpc_err_a
    movq %r14, %rdi
    movl $OS_JK_ERROR, %esi
    leaq 128(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lsdpc_err_a
    movq 128(%rsp), %rdi
    movq 136(%rsp), %rsi
    movl $OS_DEV_ERR_TBL, %edx
    call pm_str_table_match
    testl %eax, %eax
    jz Lsdpc_pend_a
    cmpl $1, %eax
    je Lsdpc_slow_a
    cmpl $4, %eax
    je Lsdpc_exp_a
    cmpl $2, %eax
    je Lsdpc_den_a
    cmpl $3, %eax
    jne Lsdpc_err_a
Lsdpc_den_a:
    movl $OS_ST_DENIED, %esi
    jmp Lsdpc_ui_err
Lsdpc_exp_a:
    movl $OS_ST_EXPIRED, %esi
Lsdpc_ui_err:
    movq OFF_SDP_UI(%rbx), %rdi
    call l_ui_status
Lsdpc_err_a:
    movl $-1, %r13d
    jmp Lsdpc_fin_a
Lsdpc_slow_a:
    movq %r14, %rdi
    movl $OS_JK_INTERVAL, %esi
    leaq 144(%rsp), %rdx
    call l_json_pos_num
    testl %eax, %eax
    jz Lsdpc_slow_ret
    movq 144(%rsp), %rax
    movq %rax, (%r12)
Lsdpc_slow_ret:
    movl $2, %r13d
    jmp Lsdpc_fin_a
Lsdpc_pend_a:
    movl $1, %r13d
Lsdpc_fin_a:
    leaq 96(%rsp), %rdi
    call pm_arena_zero_destroy
    jmp Lsdpc_fin
Lsdpc_fail:
    movl $-1, %r13d
Lsdpc_fin:
    leaq 16(%rsp), %rdi
    movl $2, %esi
    call pm_buf_zero_free_n
    movl %r13d, %eax
    addq $184, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_meta_mint_key:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $248, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rcx, %r14
    movq %r8, 232(%rsp)
    leaq 16(%rsp), %rdi
    movl $256, %esi
    call pm_buf_init
    leaq 40(%rsp), %rdi
    movl $2, %esi
    call l_sec_buf_init_n
    movl $OS_TENV_MINT, %edi
    call l_tov
    testq %rax, %rax
    jnz Lmmk_app
    movl $OS_TENV_BASE, %edi
    call l_tov
    testq %rax, %rax
    jnz Lmmk_app
    movl $OS_META_MINT_BASE, %edi
    call pm_sp
Lmmk_app:
    leaq 16(%rsp), %rdi
    movq %rax, %rsi
    call pm_buf_append_cstr
    leaq 16(%rsp), %rdi
    call pm_buf_strip_slash
    leaq 16(%rsp), %rdi
    movl $OS_META_MINT_P, %esi
    call pm_bcs
    leaq 40(%rsp), %rdi
    movl $OS_HDR_AUTH_BR, %esi
    movq %rbx, %rdx
    call pm_bcs_cstr
    movl $OS_HDR_ACCEPT, %edi
    call pm_sp
    movq %rax, 88(%rsp)
    movq (40 + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, 96(%rsp)
    movl $OS_HDR_JSON, %edi
    call pm_sp
    movq %rax, 104(%rsp)
    movl $OS_HDR_META_VER, %edi
    call pm_sp
    movq %rax, 112(%rsp)
    movq $0, 120(%rsp)
    movl $OS_EOBJ, %edi
    call pm_sp
    movq %rax, %rdx
    leaq 128(%rsp), %rax
    movq %rax, 0(%rsp)
    movq 232(%rsp), %rax
    movq %rax, 8(%rsp)
    movq (16 + OFF_BUF_DATA)(%rsp), %rdi
    leaq 88(%rsp), %rsi
    movl $2, %ecx
    movq %r12, %r8
    leaq 64(%rsp), %r9
    call l_http_do_to
    movl %eax, %r15d
    leaq 40(%rsp), %rdi
    call pm_buf_zero_free
    testl %r15d, %r15d
    jnz Lmmk_fin
    movq 128(%rsp), %rax
    subq $200, %rax
    cmpq $100, %rax
    jae Lmmk_err
    leaq 136(%rsp), %rdi
    leaq 64(%rsp), %rsi
    call l_json_parse_resp
    testq %rax, %rax
    jz Lmmk_err_a
    movq %rax, %rdi
    movl $OS_JK_API_KEY, %esi
    leaq 168(%rsp), %rdx
    call l_jgs_ne
    testl %eax, %eax
    jz Lmmk_err_a
    movq %rbx, %rdi
    call strlen@PLT
    movq %rbx, 184(%rsp)
    movq %rax, 192(%rsp)
    movq $0, 200(%rsp)
    movq $0, 208(%rsp)
    movq $0, 216(%rsp)
    movq $0, 224(%rsp)
    call pm_now_ms
    leaq 86400000(%rax), %rdx
    movq %r14, %rdi
    movq %r13, %rsi
    leaq 168(%rsp), %rcx
    call l_cred_fill
    movl %eax, %r15d
    jmp Lmmk_fin_a
Lmmk_err_a:
    movl $-1, %r15d
Lmmk_fin_a:
    leaq 136(%rsp), %rdi
    call pm_arena_zero_destroy
    jmp Lmmk_fin
Lmmk_err:
    movl $-1, %r15d
Lmmk_fin:
    leaq 64(%rsp), %rdi
    call pm_buf_zero_free
    leaq 16(%rsp), %rdi
    call pm_buf_zero_free
    movl %r15d, %eax
    addq $248, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_try_uri:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    subq $16, %rsp
    movq %rdx, %rbx
    movl %ecx, %r12d
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    jz Ltu_miss
    movq 8(%rsp), %rdx
    testq %rdx, %rdx
    jz Ltu_emp
    movq %rbx, %rdi
    movq 0(%rsp), %rsi
    call pm_buf_set
    movq OFF_BUF_DATA(%rbx), %rdi
    movl %r12d, %esi
    call l_url_is_trusted
    movl $-1, %ecx
    movl $2, %edx
    testl %eax, %eax
    cmovnel %edx, %ecx
    movl %ecx, %eax
    jmp Ltu_ret
Ltu_emp:
    movl $1, %eax
    jmp Ltu_ret
Ltu_miss:
    xorl %eax, %eax
Ltu_ret:
    addq $16, %rsp
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_login_std_device:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $504, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movl %ecx, %eax
    imulq $SZ_DEV_DESC, %rax, %rax
    leaq Lstd_dev_tbl(%rip), %r14
    addq %rax, %r14
    movq %rsp, %rdi
    movl $7, %esi
    movl $256, %edx
    call pm_buf_init_n
    movq %rsp, %rdi
    movzwl OFF_DD_UMODE(%r14), %esi
    movzwl OFF_DD_BASE(%r14), %edx
    movzwl OFF_DD_DEVP(%r14), %ecx
    call l_base_url_mode
    movl $0, 168(%rsp)
    leaq 24(%rsp), %rdi
    leaq 168(%rsp), %rsi
    movl $OS_P_CID, %edx
    movzwl OFF_DD_CID(%r14), %ecx
    call l_form_add_id
    movzwl OFF_DD_SCOPE(%r14), %ecx
    testl %ecx, %ecx
    jz Llsd_chk_ref
    leaq 24(%rsp), %rdi
    leaq 168(%rsp), %rsi
    movl $OS_P_SCOPE, %edx
    call l_form_add_id
Llsd_chk_ref:
    movzwl OFF_DD_REF(%r14), %ecx
    testl %ecx, %ecx
    jz Llsd_post
    leaq 24(%rsp), %rdi
    leaq 168(%rsp), %rsi
    movl $OS_P_REFERRER, %edx
    call l_form_add_id
Llsd_post:
    leaq 176(%rsp), %rdi
    movl $1, %esi
    call l_hdrs_form
    movq (0 + OFF_BUF_DATA)(%rsp), %rdi
    leaq 176(%rsp), %rsi
    movq (24 + OFF_BUF_DATA)(%rsp), %rdx
    movq (24 + OFF_BUF_LEN)(%rsp), %rcx
    movq %r12, %r8
    leaq 48(%rsp), %r9
    call l_http_do_2xx
    movl %eax, %r15d
    testl %r15d, %r15d
    jnz Llsd_fin
    leaq 208(%rsp), %rdi
    leaq 48(%rsp), %rsi
    call l_json_parse_resp
    movq %rax, %r15
    testq %r15, %r15
    jz Llsd_err_a
    movq %r15, %rdi
    movl $OS_JK_DEV_CODE, %esi
    leaq 240(%rsp), %rdx
    call l_jgs_ne
    testl %eax, %eax
    jz Llsd_err_a
    movq %r15, %rdi
    movl $OS_JK_USER_CODE, %esi
    leaq 256(%rsp), %rdx
    call l_jgs_ne
    testl %eax, %eax
    jz Llsd_err_a
    movq 256(%rsp), %rdi
    movq 264(%rsp), %rsi
    call l_has_ctrl_chars
    testl %eax, %eax
    jnz Llsd_bad_uri
    movzbl OFF_DD_URIM(%r14), %eax
    movl %eax, 448(%rsp)
    cmpl $2, %eax
    je Llsd_uri_meta
    xorl %ecx, %ecx
    testl %eax, %eax
    sete %cl
    movl %ecx, 452(%rsp)
    movq %r15, %rdi
    movl $OS_JK_VERIF_URI, %esi
    leaq 120(%rsp), %rdx
    call l_try_uri
    testl %eax, %eax
    jz Llsd_err_a
    js Llsd_bad_uri
    cmpl $1, %eax
    jne Llsd_uri_c
    cmpl $0, 448(%rsp)
    je Llsd_err_a
    jmp Llsd_bad_uri
Llsd_uri_c:
    cmpl $3, 448(%rsp)
    je Llsd_uri_ok
    movq %r15, %rdi
    movl $OS_JK_VERIF_URIC, %esi
    leaq 120(%rsp), %rdx
    movl 452(%rsp), %ecx
    call l_try_uri
    testl %eax, %eax
    js Llsd_bad_uri
    jnz Llsd_uri_c1
    cmpl $1, 448(%rsp)
    je Llsd_err_a
    jmp Llsd_uri_ok
Llsd_uri_c1:
    cmpl $1, %eax
    jne Llsd_uri_ok
    cmpl $0, 448(%rsp)
    je Llsd_uri_ok
    jmp Llsd_bad_uri
Llsd_uri_meta:
    movq %r15, %rdi
    movl $OS_JK_VERIF_URIC, %esi
    leaq 120(%rsp), %rdx
    xorl %ecx, %ecx
    call l_try_uri
    cmpl $2, %eax
    je Llsd_uri_ok
    movq %r15, %rdi
    movl $OS_JK_VERIF_URI, %esi
    leaq 120(%rsp), %rdx
    xorl %ecx, %ecx
    call l_try_uri
    cmpl $2, %eax
    jne Llsd_bad_uri
Llsd_uri_ok:
    movzwl OFF_DD_EXP(%r14), %eax
    movq %rax, 288(%rsp)
    movq %r15, %rdi
    movl $OS_JK_EXPIRES, %esi
    leaq 288(%rsp), %rdx
    call l_json_pos_num
    testl %eax, %eax
    jnz Llsd_int
    cmpw $0, OFF_DD_EXP(%r14)
    je Llsd_err_a
Llsd_int:
    movzwl OFF_DD_INT(%r14), %eax
    movq %rax, 296(%rsp)
    movq %r15, %rdi
    movl $OS_JK_INTERVAL, %esi
    leaq 296(%rsp), %rdx
    call l_json_pos_num
    leaq 72(%rsp), %rdi
    movq 240(%rsp), %rsi
    movq 248(%rsp), %rdx
    call pm_buf_append
    leaq 96(%rsp), %rdi
    movq 256(%rsp), %rsi
    movq 264(%rsp), %rdx
    call pm_buf_append
    leaq 208(%rsp), %rdi
    call pm_arena_zero_destroy
    movq %rbx, %rdi
    movq (120 + OFF_BUF_DATA)(%rsp), %rsi
    movq (96 + OFF_BUF_DATA)(%rsp), %rdx
    call l_dev_show
    movq %rsp, %rdi
    movzwl OFF_DD_UMODE(%r14), %esi
    movzwl OFF_DD_BASE(%r14), %edx
    movzwl OFF_DD_TOKP(%r14), %ecx
    call l_base_url_mode
    movq (0 + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, (304 + OFF_SDP_URL)(%rsp)
    movzwl OFF_DD_CID(%r14), %edi
    call pm_sp
    movq %rax, (304 + OFF_SDP_CID)(%rsp)
    movq (72 + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, (304 + OFF_SDP_DCODE)(%rsp)
    movq %r12, (304 + OFF_SDP_SIG)(%rsp)
    movq %rbx, (304 + OFF_SDP_UI)(%rsp)
    movzbl OFF_DD_MODE(%r14), %eax
    movl %eax, 456(%rsp)
    xorl %ecx, %ecx
    movq %r13, %rdx
    cmpl $2, %eax
    cmoveq %rcx, %rdx
    movq %rdx, (304 + OFF_SDP_CRED)(%rsp)
    leaq 144(%rsp), %rdx
    cmpl $2, %eax
    cmovneq %rcx, %rdx
    movq %rdx, (304 + OFF_SDP_IDTOK)(%rsp)
    movzwl OFF_DD_SKEWS(%r14), %ecx
    imulq $1000, %rcx, %rcx
    movq %rcx, (304 + OFF_SDP_SKEW)(%rsp)
    movl %eax, (304 + OFF_SDP_MODE)(%rsp)
    leaq l_std_dev_poll_cb(%rip), %rax
    movq %rax, (384 + OFF_DP_FN)(%rsp)
    leaq 304(%rsp), %rax
    movq %rax, (384 + OFF_DP_CTX)(%rsp)
    movq %r12, (384 + OFF_DP_SIG)(%rsp)
    movq %rbx, (384 + OFF_DP_UI)(%rsp)
    movq 296(%rsp), %rax
    movq %rax, (384 + OFF_DP_INT_S)(%rsp)
    movq 288(%rsp), %rax
    movq %rax, (384 + OFF_DP_EXP_S)(%rsp)
    movzbl OFF_DD_WAIT0(%r14), %eax
    movq %rax, (384 + OFF_DP_WAIT0)(%rsp)
    leaq 384(%rsp), %rdi
    call l_device_poll
    movl %eax, %r15d
    testl %r15d, %r15d
    jnz Llsd_fin
    cmpl $2, 456(%rsp)
    jne Llsd_fin
    movq %rbx, %rdi
    movl $OS_ST_MINT, %esi
    call l_ui_status
    movl $OS_TENV_TIMEOUT, %edi
    movl $30000, %esi
    call l_tov_u64
    movq %rax, %r8
    movq (144 + OFF_BUF_DATA)(%rsp), %rdi
    movq %r12, %rsi
    movq %rbx, %rdx
    movq %r13, %rcx
    call l_meta_mint_key
    movl %eax, %r15d
    jmp Llsd_fin
Llsd_bad_uri:
    movq %rbx, %rdi
    movl $OS_ST_BAD_URI, %esi
    call l_ui_status
Llsd_err_a:
    leaq 208(%rsp), %rdi
    call pm_arena_zero_destroy
    movl $-1, %r15d
Llsd_fin:
    movq %rsp, %rdi
    movl $7, %esi
    call pm_buf_zero_free_n
    movl %r15d, %eax
    addq $504, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_refresh_meta:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    cmpb $0, OFF_AC_REFRESH(%rbx)
    je Lrm_err0
    movl $1, %edi
    movl $SZ_PM_AUTH_CRED, %esi
    call calloc@PLT
    movq %rax, %r14
    testq %r14, %r14
    jz Lrm_err0
    call pm_now_ms
    movq %r13, %r8
    subq %rax, %r8
    jle Lrm_err
    leaq OFF_AC_REFRESH(%rbx), %rdi
    movq %r12, %rsi
    xorl %edx, %edx
    movq %r14, %rcx
    call l_meta_mint_key
    movl %eax, %r12d
    testl %r12d, %r12d
    jnz Lrm_fin
    movq %rbx, %rdi
    movq %r14, %rsi
    movl $SZ_PM_AUTH_CRED, %edx
    call memcpy@PLT
    jmp Lrm_fin
Lrm_err:
    movl $-1, %r12d
Lrm_fin:
    movq %r14, %rdi
    call pm_auth_zero_cred
    movq %r14, %rdi
    call free@PLT
    movl %r12d, %eax
    jmp Lrm_ret
Lrm_err0:
    movl $-1, %eax
Lrm_ret:
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_refresh_std:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $184, %rsp
    movq %rdi, %rbx
    movq %rsi, %r14
    movq %rdx, %r15
    movl %ecx, %eax
    imulq $SZ_REF_DESC, %rax, %rax
    leaq Lstd_ref_tbl(%rip), %r13
    addq %rax, %r13
    cmpb $0, OFF_AC_REFRESH(%rbx)
    je Lrs_err0
    movzbl OFF_RD_KIND(%r13), %eax
    movl %eax, 140(%rsp)
    cmpl $1, %eax
    jne Lrs_alloc
    cmpb $0, OFF_AC_EXTRA_ID(%rbx)
    je Lrs_err0
Lrs_alloc:
    movl $1, %edi
    movl $SZ_PM_AUTH_CRED, %esi
    call calloc@PLT
    movq %rax, %r12
    testq %r12, %r12
    jz Lrs_err0
    leaq 16(%rsp), %rdi
    movl $256, %esi
    call pm_buf_init
    leaq 40(%rsp), %rdi
    movl $2, %esi
    call l_sec_buf_init_n
    leaq 16(%rsp), %rdi
    movzwl OFF_RD_UMODE(%r13), %esi
    movzwl OFF_RD_BASE(%r13), %edx
    movzwl OFF_RD_TOKP(%r13), %ecx
    call l_base_url_mode
    movl $0, 120(%rsp)
    leaq 40(%rsp), %rdi
    leaq 120(%rsp), %rsi
    movl $OS_P_GRANT, %edx
    movl $OS_P_GT_REF, %ecx
    call l_form_add_id
    movzwl OFF_RD_CID(%r13), %ecx
    testl %ecx, %ecx
    jz Lrs_cid_extra
    leaq 40(%rsp), %rdi
    leaq 120(%rsp), %rsi
    movl $OS_P_CID, %edx
    call l_form_add_id
    jmp Lrs_add_ref
Lrs_cid_extra:
    leaq 40(%rsp), %rdi
    leaq 120(%rsp), %rsi
    movl $OS_P_CID, %edx
    leaq OFF_AC_EXTRA_ID(%rbx), %rcx
    call l_form_add
Lrs_add_ref:
    leaq 40(%rsp), %rdi
    leaq 120(%rsp), %rsi
    movl $OS_P_GT_REF, %edx
    leaq OFF_AC_REFRESH(%rbx), %rcx
    call l_form_add
    cmpl $1, 140(%rsp)
    jne Lrs_hdrs
    leaq 40(%rsp), %rdi
    leaq 120(%rsp), %rsi
    movl $OS_P_RES, %edx
    movl $OS_CGPT_RES, %ecx
    call l_form_add_id
Lrs_hdrs:
    leaq 88(%rsp), %rdi
    movzbl OFF_RD_ACCEPT(%r13), %esi
    call l_hdrs_form
    movq $0, 128(%rsp)
    movl $0, 136(%rsp)
    movl $-1, 124(%rsp)
    cmpl $3, 140(%rsp)
    jne Lrs_req
    movl $OS_TENV_POLLMIN, %edi
    movl $1000, %esi
    call l_tov_u64
    movq %rax, 128(%rsp)
Lrs_try:
    movl 136(%rsp), %ecx
    testl %ecx, %ecx
    jz Lrs_req
    call pm_now_ms
    movq %r15, %rdx
    subq %rax, %rdx
    jle Lrs_fin
    movl 136(%rsp), %ecx
    decl %ecx
    movq 128(%rsp), %rdi
    shlq %cl, %rdi
    cmpq %rdx, %rdi
    cmovaq %rdx, %rdi
    movq %r14, %rsi
    call l_abortable_sleep
    testl %eax, %eax
    jz Lrs_req
    movl %eax, 124(%rsp)
    jmp Lrs_fin
Lrs_req:
    call pm_now_ms
    movq %r15, %rcx
    subq %rax, %rcx
    jle Lrs_fin
    leaq 112(%rsp), %rax
    movq %rax, 0(%rsp)
    movq %rcx, 8(%rsp)
    movq (16 + OFF_BUF_DATA)(%rsp), %rdi
    leaq 88(%rsp), %rsi
    movq (40 + OFF_BUF_DATA)(%rsp), %rdx
    movq (40 + OFF_BUF_LEN)(%rsp), %rcx
    movq %r14, %r8
    leaq 64(%rsp), %r9
    call l_http_do_to
    cmpl $-2, %eax
    jne Lrs_chk_rc
    movl $-2, 124(%rsp)
    jmp Lrs_fin
Lrs_chk_rc:
    testl %eax, %eax
    jnz Lrs_retry_chk
    movq 112(%rsp), %rax
    leaq -200(%rax), %rcx
    cmpq $100, %rcx
    jae Lrs_http_fail
    movl 140(%rsp), %eax
    testl %eax, %eax
    jz Lrs_p_codex
    cmpl $1, %eax
    je Lrs_p_cgpt
    xorl %ecx, %ecx
    leaq OFF_AC_REFRESH(%rbx), %rdx
    cmpl $2, %eax
    cmoveq %rdx, %rcx
    movzwl OFF_RD_SKEWS(%r13), %r8d
    imulq $1000, %r8, %r8
    leaq 64(%rsp), %rdi
    movq %r12, %rsi
    xorl %edx, %edx
    movzbl OFF_RD_PFLAGS(%r13), %r9d
    call l_parse_std_token
    jmp Lrs_p_done
Lrs_p_codex:
    leaq 64(%rsp), %rdi
    movq %r12, %rsi
    xorl %edx, %edx
    call l_codex_parse_token
    jmp Lrs_p_done
Lrs_p_cgpt:
    leaq 64(%rsp), %rdi
    leaq OFF_AC_EXTRA_ID(%rbx), %rsi
    xorl %edx, %edx
    movq %r12, %rcx
    xorl %r8d, %r8d
    call l_chatgpt_parse_token
Lrs_p_done:
    movl %eax, 124(%rsp)
    testl %eax, %eax
    jnz Lrs_fin
    movq %rbx, %rdi
    movq %r12, %rsi
    movl $SZ_PM_AUTH_CRED, %edx
    call memcpy@PLT
    jmp Lrs_fin
Lrs_http_fail:
    cmpl $3, 140(%rsp)
    jne Lrs_fin
    cmpq $401, %rax
    je Lrs_fin
    cmpq $403, %rax
    je Lrs_fin
    cmpq $429, %rax
    je Lrs_retry
    cmpq $500, %rax
    jl Lrs_fin
Lrs_retry_chk:
    cmpl $3, 140(%rsp)
    jne Lrs_fin
Lrs_retry:
    incl 136(%rsp)
    cmpl $4, 136(%rsp)
    jb Lrs_try
Lrs_fin:
    leaq 16(%rsp), %rdi
    movl $3, %esi
    call pm_buf_zero_free_n
    movq %r12, %rdi
    call pm_auth_zero_cred
    movq %r12, %rdi
    call free@PLT
    movl 124(%rsp), %eax
    jmp Lrs_ret
Lrs_err0:
    movl $-1, %eax
Lrs_ret:
    addq $184, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_login_openrouter:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $536, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rsp, %rdi
    movl $4, %esi
    movl $256, %edx
    call pm_buf_init_n
    leaq 96(%rsp), %rdi
    movl $2, %esi
    call l_sec_buf_init_n
    leaq 224(%rsp), %rdi
    leaq 272(%rsp), %rsi
    call l_pkce_gen
    leaq 320(%rsp), %rdi
    call l_gen_uuid_v4
    leaq 72(%rsp), %rdi
    movl $OS_OR_CB_PFX, %esi
    leaq 320(%rsp), %rdx
    call pm_bcs_cstr
    xorl %edi, %edi
    leaq 496(%rsp), %rsi
    xorl %edx, %edx
    call l_cb_host_port
    movq 496(%rsp), %r15
    movq %r15, %rdi
    xorl %esi, %esi
    leaq (144 + OFF_CB_FD)(%rsp), %rdx
    leaq (144 + OFF_CB_PORT)(%rsp), %rcx
    leaq 368(%rsp), %r8
    call l_cb_start
    testl %eax, %eax
    jnz Llor_err
    leaq 24(%rsp), %rdi
    movq %r15, %rsi
    movzwl (144 + OFF_CB_PORT)(%rsp), %edx
    movq (72 + OFF_BUF_DATA)(%rsp), %rcx
    call l_build_redir_uri
    movq %rsp, %rdi
    xorl %esi, %esi
    movl $OS_OR_BASE, %edx
    movl $OS_OR_AUTH_P, %ecx
    call l_base_url_mode
    movq %rsp, %rdi
    movl $0x3f, %esi
    call pm_buf_append_char
    movq (24 + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, 504(%rsp)
    leaq 272(%rsp), %rax
    movq %rax, 512(%rsp)
    movq %rsp, %rdi
    movl $OS_F_OR_AUTH, %esi
    leaq 504(%rsp), %rdx
    call l_form_emit
    movw $CB_FL_BARE_CODE, (144 + OFF_CB_FLAGS)(%rsp)
    movq (72 + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, (144 + OFF_CB_PATH)(%rsp)
    movq $0, (144 + OFF_CB_STATE)(%rsp)
    movq $0, (144 + OFF_CB_PFX)(%rsp)
    leaq 48(%rsp), %rax
    movq %rax, (144 + OFF_CB_CODE)(%rsp)
    movq $0, (144 + OFF_CB_CID)(%rsp)
    movq %rbx, %rdi
    movq (0 + OFF_BUF_DATA)(%rsp), %rsi
    leaq 144(%rsp), %rdx
    movq %r12, %rcx
    movl $300, %r8d
    call l_cb_show_and_wait
    movl %eax, %r14d
    testl %r14d, %r14d
    jnz Llor_fin
    movq %rsp, %rdi
    xorl %esi, %esi
    movl $OS_OR_BASE, %edx
    movl $OS_OR_TOK_P, %ecx
    call l_base_url_mode
    leaq 96(%rsp), %rdi
    movl $OS_J_OR0, %esi
    movq (48 + OFF_BUF_DATA)(%rsp), %rdx
    movq (48 + OFF_BUF_LEN)(%rsp), %rcx
    call pm_bkvn
    leaq 96(%rsp), %rdi
    movl $OS_J_OR1, %esi
    leaq 224(%rsp), %rdx
    call pm_bkv
    leaq 96(%rsp), %rdi
    movl $OS_J_OR2, %esi
    call pm_bcs
    leaq 376(%rsp), %rdi
    movl $1, %esi
    movl $OS_HDR_JSON, %edx
    call l_hdrs_ct
    movq (0 + OFF_BUF_DATA)(%rsp), %rdi
    leaq 376(%rsp), %rsi
    movq (96 + OFF_BUF_DATA)(%rsp), %rdx
    movq (96 + OFF_BUF_LEN)(%rsp), %rcx
    movq %r12, %r8
    leaq 120(%rsp), %r9
    call l_http_do_2xx
    movl %eax, %r14d
    testl %r14d, %r14d
    jnz Llor_fin
    leaq 400(%rsp), %rdi
    leaq 120(%rsp), %rsi
    call l_json_parse_resp
    testq %rax, %rax
    jz Llor_err_a
    movq %rax, %rdi
    movl $OS_JK_KEY, %esi
    leaq 432(%rsp), %rdx
    call l_jgs_ne
    testl %eax, %eax
    jz Llor_err_a
    movq $0, 448(%rsp)
    movq $0, 456(%rsp)
    movq $0, 464(%rsp)
    movq $0, 472(%rsp)
    movq $0, 480(%rsp)
    movq $0, 488(%rsp)
    movabsq $0x001fffffffffffff, %rdx
    movq %r13, %rdi
    movq %rbx, %rsi
    leaq 432(%rsp), %rcx
    call l_cred_fill
    movl %eax, %r14d
    jmp Llor_fin_a
Llor_err_a:
    movl $-1, %r14d
Llor_fin_a:
    leaq 400(%rsp), %rdi
    call pm_arena_zero_destroy
    jmp Llor_fin
Llor_err:
    movl $-1, %r14d
Llor_fin:
    leaq 224(%rsp), %rdi
    movl $144, %esi
    call pm_zero
    movq %rsp, %rdi
    movl $6, %esi
    call pm_buf_zero_free_n
    movl %r14d, %eax
    addq $536, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_login_radius_browser:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $536, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rsp, %rdi
    movl $4, %esi
    movl $256, %edx
    call pm_buf_init_n
    leaq 96(%rsp), %rdi
    movl $2, %esi
    call l_sec_buf_init_n
    movq %rsp, %rdi
    movl $2, %esi
    xorl %edx, %edx
    movl $OS_RAD_DISC_P, %ecx
    call l_base_url_mode
    leaq 368(%rsp), %rdi
    movl $1, %esi
    xorl %edx, %edx
    call l_hdrs_ct
    movq (0 + OFF_BUF_DATA)(%rsp), %rdi
    leaq 368(%rsp), %rsi
    xorl %edx, %edx
    xorl %ecx, %ecx
    movq %r12, %r8
    leaq 120(%rsp), %r9
    call l_http_do_2xx
    movl %eax, %r14d
    testl %r14d, %r14d
    jnz Llrb_fin
    leaq 400(%rsp), %rdi
    leaq 120(%rsp), %rsi
    call l_json_parse_resp
    testq %rax, %rax
    jz Llrb_err_a
    movq %rax, %rdi
    movl $OS_JK_AUTH_EP, %esi
    leaq 432(%rsp), %rdx
    call l_jgs_ne
    testl %eax, %eax
    jz Llrb_err_a
    leaq 72(%rsp), %rdi
    movq 432(%rsp), %rsi
    movq 440(%rsp), %rdx
    call pm_buf_append
    leaq 400(%rsp), %rdi
    call pm_arena_zero_destroy
    movq (72 + OFF_BUF_DATA)(%rsp), %rdi
    xorl %esi, %esi
    call l_url_is_trusted
    testl %eax, %eax
    jz Llrb_bad_uri
    leaq 224(%rsp), %rdi
    leaq 272(%rsp), %rsi
    call l_pkce_gen
    leaq 320(%rsp), %rdi
    call l_gen_uuid_v4
    movl $OS_TENV_PORT, %edi
    movl $1456, %esi
    call l_tov_u64
    movl %eax, %r14d
    movl $OS_LOOPBACK, %edi
    call pm_sp
    movq %rax, %r15
    movq %r15, %rdi
    movl %r14d, %esi
    leaq (144 + OFF_CB_FD)(%rsp), %rdx
    leaq (144 + OFF_CB_PORT)(%rsp), %rcx
    leaq 448(%rsp), %r8
    call l_cb_start
    testl %eax, %eax
    jz Llrb_redir
    movq %rbx, %rdi
    movl $OS_ST_PORT_BUSY, %esi
    call l_ui_status
    jmp Llrb_err
Llrb_redir:
    movl $OS_RAD_CB_PATH, %edi
    call pm_sp
    movq %rax, %rcx
    leaq 24(%rsp), %rdi
    movq %r15, %rsi
    movzwl (144 + OFF_CB_PORT)(%rsp), %edx
    call l_build_redir_uri
    movq %rsp, %rdi
    call pm_buf_clear
    movq (72 + OFF_BUF_DATA)(%rsp), %rsi
    movq (72 + OFF_BUF_LEN)(%rsp), %rcx
    xorl %edx, %edx
Llrb_cutq:
    cmpq %rcx, %rdx
    jae Llrb_cutq_d
    movzbl (%rsi, %rdx), %eax
    cmpl $0x3f, %eax
    je Llrb_cutq_d
    cmpl $0x23, %eax
    je Llrb_cutq_d
    incq %rdx
    jmp Llrb_cutq
Llrb_cutq_d:
    movq %rsp, %rdi
    call pm_buf_append
    movq %rsp, %rdi
    movl $0x3f, %esi
    call pm_buf_append_char
    movq (24 + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, 456(%rsp)
    leaq 272(%rsp), %rax
    movq %rax, 464(%rsp)
    leaq 320(%rsp), %rax
    movq %rax, 472(%rsp)
    movq %rsp, %rdi
    movl $OS_F_RAD_AUTH, %esi
    leaq 456(%rsp), %rdx
    call l_form_emit
    movw $CB_FL_BARE_CODE, (144 + OFF_CB_FLAGS)(%rsp)
    movl $OS_RAD_CB_PATH, %edi
    call pm_sp
    movq %rax, (144 + OFF_CB_PATH)(%rsp)
    leaq 320(%rsp), %rax
    movq %rax, (144 + OFF_CB_STATE)(%rsp)
    movq $0, (144 + OFF_CB_PFX)(%rsp)
    leaq 48(%rsp), %rax
    movq %rax, (144 + OFF_CB_CODE)(%rsp)
    movq $0, (144 + OFF_CB_CID)(%rsp)
    movq %rbx, %rdi
    movq (0 + OFF_BUF_DATA)(%rsp), %rsi
    leaq 144(%rsp), %rdx
    movq %r12, %rcx
    movl $900, %r8d
    call l_cb_show_and_wait
    movl %eax, %r14d
    testl %r14d, %r14d
    jnz Llrb_fin
    movq %rsp, %rdi
    movl $2, %esi
    xorl %edx, %edx
    movl $OS_RAD_TOK_P, %ecx
    call l_base_url_mode
    movq (24 + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, 456(%rsp)
    movq (48 + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, 464(%rsp)
    leaq 224(%rsp), %rax
    movq %rax, 472(%rsp)
    leaq 96(%rsp), %rdi
    movl $OS_F_RAD_EXCH, %esi
    leaq 456(%rsp), %rdx
    call l_form_emit
    leaq 368(%rsp), %rdi
    movl $1, %esi
    call l_hdrs_form
    movq (0 + OFF_BUF_DATA)(%rsp), %rdi
    leaq 368(%rsp), %rsi
    movq (96 + OFF_BUF_DATA)(%rsp), %rdx
    movq (96 + OFF_BUF_LEN)(%rsp), %rcx
    movq %r12, %r8
    leaq 120(%rsp), %r9
    call l_http_do_2xx
    movl %eax, %r14d
    testl %r14d, %r14d
    jnz Llrb_fin
    leaq 120(%rsp), %rdi
    movq %r13, %rsi
    movq %rbx, %rdx
    xorl %ecx, %ecx
    movl $60000, %r8d
    movl $2, %r9d
    call l_parse_std_token
    movl %eax, %r14d
    jmp Llrb_fin
Llrb_bad_uri:
    movq %rbx, %rdi
    movl $OS_ST_BAD_URI, %esi
    call l_ui_status
    jmp Llrb_err
Llrb_err_a:
    leaq 400(%rsp), %rdi
    call pm_arena_zero_destroy
Llrb_err:
    movl $-1, %r14d
Llrb_fin:
    leaq 224(%rsp), %rdi
    movl $144, %esi
    call pm_zero
    movq %rsp, %rdi
    movl $6, %esi
    call pm_buf_zero_free_n
    movl %r14d, %eax
    addq $536, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_oauth_login
.p2align 4
pm_oauth_login:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rcx, %r14
    testq %rbx, %rbx
    jz Loal_err
    testq %r14, %r14
    jz Loal_err
    movq %r14, %rdi
    call pm_auth_zero_cred
    call pm_str_ensure
    movq %r13, %rdi
    call l_is_aborted
    testl %eax, %eax
    jz Loal_disp
    movq %r12, %rdi
    movl $OS_ST_CANCEL, %esi
    call l_ui_status
    movl $-2, %eax
    jmp Loal_ret
Loal_disp:
    movq %rbx, %rdi
    movl $OS_PID_TBL, %esi
    call pm_cstr_table_match
    testl %eax, %eax
    js Loal_unsup
    movq %r12, %rdi
    movq %r13, %rsi
    movq %r14, %rdx
    testl %eax, %eax
    jz Loal_codex
    cmpl $1, %eax
    je Loal_cdev
    cmpl $4, %eax
    jb Loal_cgpt
    cmpl $7, %eax
    jb Loal_sdev
    je Loal_or
    cmpl $8, %eax
    je Loal_rad
    movl $3, %ecx
    call l_login_std_device
    jmp Loal_ret
Loal_sdev:
    leal -4(%rax), %ecx
    call l_login_std_device
    jmp Loal_ret
Loal_codex:
    call l_login_codex_browser
    jmp Loal_ret
Loal_cdev:
    call l_login_codex_device
    jmp Loal_ret
Loal_cgpt:
    call l_login_chatgpt
    jmp Loal_ret
Loal_or:
    call l_login_openrouter
    jmp Loal_ret
Loal_rad:
    call l_login_radius_browser
    jmp Loal_ret
Loal_unsup:
    movq %r12, %rdi
    movl $OS_ST_UNSUP, %esi
    call l_ui_status
Loal_err:
    movl $-1, %eax
Loal_ret:
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_oauth_refresh
.p2align 4
pm_oauth_refresh:
    xorl %edx, %edx
    jmp pm_oauth_refresh_sig

.globl pm_oauth_refresh_sig
.p2align 4
pm_oauth_refresh_sig:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    testq %rbx, %rbx
    jz Loar_err
    testq %r12, %r12
    jz Loar_err
    call pm_str_ensure
    movq %r13, %rdi
    call l_is_aborted
    testl %eax, %eax
    jz Loar_dl
    movl $-2, %eax
    jmp Loar_ret
Loar_dl:
    movl $OS_TENV_TIMEOUT, %edi
    movl $15000, %esi
    call l_tov_u64
    movq %rax, %r14
    call pm_now_ms
    addq %rax, %r14
    movq %rbx, %rdi
    movl $OS_PID_TBL, %esi
    call pm_cstr_table_match
    testl %eax, %eax
    js Loar_err
    movq %r12, %rdi
    movq %r13, %rsi
    movq %r14, %rdx
    cmpl $2, %eax
    jb Loar_codex
    cmpl $4, %eax
    jb Loar_cgpt
    cmpl $6, %eax
    jb Loar_xk
    je Loar_meta
    cmpl $7, %eax
    je Loar_or
    movl $4, %ecx
    call l_refresh_std
    jmp Loar_ret
Loar_codex:
    xorl %ecx, %ecx
    call l_refresh_std
    jmp Loar_ret
Loar_cgpt:
    movl $1, %ecx
    call l_refresh_std
    jmp Loar_ret
Loar_xk:
    leal -2(%rax), %ecx
    call l_refresh_std
    jmp Loar_ret
Loar_meta:
    call l_refresh_meta
    jmp Loar_ret
Loar_or:
    xorl %eax, %eax
    jmp Loar_ret
Loar_err:
    movl $-1, %eax
Loar_ret:
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.section .note.GNU-stack,"",@progbits

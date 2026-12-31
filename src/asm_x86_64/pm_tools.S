.include "pm_asm_abi_linux_x86_64.inc"
.include "pm_common_defs.inc"

.equ GCTX_PAT, 0
.equ GCTX_GLOB, 8
.equ GCTX_PAT_LEN, 16
.equ GCTX_CONTEXT, 24
.equ GCTX_LIMIT, 32
.equ GCTX_MATCHES, 40
.equ GCTX_ICASE, 48
.equ GCTX_LITERAL, 49
.equ GCTX_HAS_RE, 50
.equ GCTX_LIM_HIT, 51
.equ GCTX_ANY_TR, 52
.equ GCTX_METAL, 53
.equ GCTX_REGEX, 56
.equ GCTX_PAT_LOW, (56 + SIZEOF_REGEX_T)
.equ GCTX_OUT, (64 + SIZEOF_REGEX_T)
.equ GCTX_SIG, (88 + SIZEOF_REGEX_T)
.equ SZ_GCTX, (96 + SIZEOF_REGEX_T)

.section .text

.p2align 4
.Lstr_or_ts:
    testq %rdi, %rdi
    jz .Lsot_ts
    cmpb $0, (%rdi)
    jne .Lsot_ret
.Lsot_ts:
    movl %esi, %edi
    jmp pm_sp@PLT
.Lsot_ret:
    movq %rdi, %rax
    ret

.p2align 4
.Lts_err:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $8, %rsp
    movq %rdi, %rbx
    movl %esi, %edi
    call pm_sp@PLT
    movq %rbx, %rdi
    movq %rax, %rsi
    call pm_tool_result_err@PLT
    movq %rbx, %rax
    leaq -8(%rbp), %rsp
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lts_snpr3:
    subq $40, %rsp
    movq %rdi, 0(%rsp)
    movq %rsi, 8(%rsp)
    movq %rcx, 16(%rsp)
    movq %r8, 24(%rsp)
    movq %r9, 32(%rsp)
    movl %edx, %edi
    call pm_sp@PLT
    movq %rax, %rdx
    movq 0(%rsp), %rdi
    movq 8(%rsp), %rsi
    movq 16(%rsp), %rcx
    movq 24(%rsp), %r8
    movq 32(%rsp), %r9
    addq $40, %rsp
    xorl %eax, %eax
    jmp snprintf@PLT

.p2align 4
.Ljoin_opt_slash:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %r8, %r14
    movl $TS_EMPTY, %edi
    movl $TS_SLASH, %eax
    testl %ecx, %ecx
    cmovnel %eax, %edi
    call pm_sp@PLT
    movq %rbx, %rdi
    movq %r12, %rsi
    movl $TS_PCT_SSS, %edx
    movq %r13, %rcx
    movq %rax, %r8
    movq %r14, %r9
    call .Lts_snpr3
    leaq -32(%rbp), %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lfree_mask_zero:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movl %esi, %r12d
    movq %rdx, %r13
    xorl %r14d, %r14d
.Lfmz_lp:
    testl %r12d, %r12d
    jz .Lfmz_z
    testl $1, %r12d
    jz .Lfmz_nx
    movq (%rbx,%r14,8), %rdi
    call free@PLT
.Lfmz_nx:
    shrl $1, %r12d
    incq %r14
    jmp .Lfmz_lp
.Lfmz_z:
    movq %rbx, %rdi
    movq %r13, %rsi
    call pm_zero@PLT
    leaq -32(%rbp), %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lchk_aborted:
    testq %rsi, %rsi
    jz .Lca_no
    movzbl (%rsi), %eax
    testl %eax, %eax
    jz .Lca_no
    pushq %rbp
    movq %rsp, %rbp
    movl $TS_OP_ABORTED, %esi
    call .Lts_err
    movl $1, %eax
    popq %rbp
    ret
.Lca_no:
    xorl %eax, %eax
    ret

.p2align 4
.Lok_from_buf:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq %rdi, %rbx
    movq %rsi, %r12
    movq 0(%r12), %rsi
    movq 8(%r12), %rdx
    call pm_tool_result_ok@PLT
    movq %r12, %rdi
    call pm_buf_free@PLT
    movq %rbx, %rax
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lres_fmt:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    subq $512, %rsp
    movq %rdi, %rbx
    movl %r8d, %r12d
    movq %rcx, %r8
    movq %rdx, %rcx
    movl %esi, %edx
    movq %rsp, %rdi
    movl $512, %esi
    xorl %r9d, %r9d
    call .Lts_snpr3
    testl %r12d, %r12d
    jnz .Lrf_err
    movslq %eax, %rdx
    xorl %ecx, %ecx
    testl %eax, %eax
    cmovleq %rcx, %rdx
    movq %rbx, %rdi
    movq %rsp, %rsi
    call pm_tool_result_ok@PLT
    jmp .Lrf_done
.Lrf_err:
    movq %rbx, %rdi
    movq %rsp, %rsi
    call pm_tool_result_err@PLT
.Lrf_done:
    movq %rbx, %rax
    leaq -16(%rbp), %rsp
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lis_dir_entry:
    movzbl OFF_DIRENT_TYPE(%rdi), %eax
    cmpl $SYS_DT_DIR, %eax
    je .Lide_yes
    cmpl $SYS_DT_REG, %eax
    je .Lide_no
    pushq %rbp
    movq %rsp, %rbp
    subq $144, %rsp
    movq %rsi, %rdi
    movq %rsp, %rsi
    testl %edx, %edx
    jnz .Lide_ls
    call stat@PLT
    jmp .Lide_chk
.Lide_ls:
    call lstat@PLT
.Lide_chk:
    testl %eax, %eax
    jnz .Lide_neg
    movl OFF_STAT_MODE(%rsp), %eax
    andl $SYS_S_IFMT, %eax
    cmpl $SYS_S_IFDIR, %eax
    sete %al
    movzbl %al, %eax
    movq %rbp, %rsp
    popq %rbp
    ret
.Lide_neg:
    movl $-1, %eax
    movq %rbp, %rsp
    popq %rbp
    ret
.Lide_yes:
    movl $1, %eax
    ret
.Lide_no:
    xorl %eax, %eax
    ret

.p2align 4
.Lbuf_fmt:
    subq $40, %rsp
    movq %rdi, 0(%rsp)
    movq %rdx, 8(%rsp)
    movq %rcx, 16(%rsp)
    movq %r8, 24(%rsp)
    movq %r9, 32(%rsp)
    movl %esi, %edi
    call pm_sp@PLT
    movq %rax, %rsi
    movq 0(%rsp), %rdi
    movq 8(%rsp), %rdx
    movq 16(%rsp), %rcx
    movq 24(%rsp), %r8
    movq 32(%rsp), %r9
    addq $40, %rsp
    xorl %eax, %eax
    jmp pm_buf_append_fmt@PLT

.p2align 4
.Lbuf_app_nl:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $8, %rsp
    movq %rdi, %rbx
    call pm_buf_append@PLT
    movq %rbx, %rdi
    movl $10, %esi
    call pm_buf_append_char@PLT
    leaq -8(%rbp), %rsp
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lsep_dot:
    testl %esi, %esi
    jz .Lsd_r
    movl $TS_DOT_SP, %esi
    jmp pm_bcs@PLT
.Lsd_r:
    ret

.p2align 4
.Lerr_errno:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movl %esi, %r12d
    movq %rdx, %r13
    movl %ecx, %r14d
    testl %r14d, %r14d
    jnz .Lere_have
    call __errno_location@PLT
    movl (%rax), %r14d
.Lere_have:
    movl %r14d, %edi
    call strerror@PLT
    movq %rax, %rcx
    movq %rax, %rdx
    testq %r13, %r13
    cmovneq %r13, %rdx
    movq %rbx, %rdi
    movl %r12d, %esi
    movl $1, %r8d
    call .Lres_fmt
    leaq -32(%rbp), %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lfmtdup3:
    pushq %rbp
    movq %rsp, %rbp
    subq $320, %rsp
    movq %rcx, %r9
    movq %rdx, %r8
    movq %rsi, %rcx
    movl %edi, %edx
    movq %rsp, %rdi
    movl $320, %esi
    call .Lts_snpr3
    movq %rsp, %rdi
    call strdup@PLT
    movq %rbp, %rsp
    popq %rbp
    ret

.p2align 4
.Lset_eres_err:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $8, %rsp
    movq %rdi, %rbx
    movl %esi, %edi
    movq %rdx, %rsi
    movq %rcx, %rdx
    movq %r8, %rcx
    call .Lfmtdup3
    movq %rax, OFF_ERES_ERR(%rbx)
    leaq -8(%rbp), %rsp
    popq %rbx
    popq %rbp
    ret

.globl pm_trunc_free
.type pm_trunc_free, @function
.p2align 4
pm_trunc_free:
    movl $1, %esi
    movl $SZ_PM_TRUNC, %edx
    jmp .Lfree_mask_zero
.size pm_trunc_free, .-pm_trunc_free

.globl pm_format_size
.type pm_format_size, @function
.p2align 4
pm_format_size:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $16, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    call pm_str_ensure@PLT
    cmpq $1024, %rbx
    jae .Lfs_large
    movl $TS_PCT_ZUB, %edi
    call pm_sp@PLT
    movq %r12, %rdi
    movq %r13, %rsi
    movq %rax, %rdx
    movq %rbx, %rcx
    xorl %eax, %eax
    call snprintf@PLT
    jmp .Lfs_ret
.Lfs_large:
    testq %rbx, %rbx
    js .Lfs_u64_hi
    cvtsi2sdq %rbx, %xmm0
    jmp .Lfs_u64_done
.Lfs_u64_hi:
    movq %rbx, %rax
    movq %rbx, %rdx
    shrq $1, %rax
    andq $1, %rdx
    orq %rdx, %rax
    cvtsi2sdq %rax, %xmm0
    addsd %xmm0, %xmm0
.Lfs_u64_done:
    movl $1048576, %ecx
    movl $1024, %eax
    movl $TS_MB, %edi
    movl $TS_KB, %edx
    cmpq $1048576, %rbx
    cmovbl %eax, %ecx
    cmovbl %edx, %edi
    cvtsi2sdl %ecx, %xmm1
    divsd %xmm1, %xmm0
    movsd %xmm0, 0(%rsp)
    call pm_sp@PLT
    movq %rax, %r14
    movl $TS_PCT_1FS, %edi
    call pm_sp@PLT
    movq %r12, %rdi
    movq %r13, %rsi
    movq %rax, %rdx
    movq %r14, %rcx
    movsd 0(%rsp), %xmm0
    movl $1, %eax
    call snprintf@PLT
.Lfs_ret:
    leaq -32(%rbp), %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
.size pm_format_size, .-pm_format_size

.p2align 4
.Lcount_lines_in:
    testq %rsi, %rsi
    jz .Lcli_zero
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq %rdi, %rbx
    movq %rsi, %r12
    movl $10, %edx
    call pm_neon_count_byte@PLT
    cmpb $10, -1(%rbx,%r12,1)
    je .Lcli_done
    incq %rax
.Lcli_done:
    popq %r12
    popq %rbx
    popq %rbp
    ret
.Lcli_zero:
    xorl %eax, %eax
    ret

.p2align 4
.Lsplit_lines:
    testq %rsi, %rsi
    jnz .Lsl_nonempty
    movq $0, (%rdx)
    xorl %eax, %eax
    ret
.Lsl_nonempty:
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
    movq %rdx, 0(%rsp)
    movl $10, %edx
    call pm_neon_count_byte@PLT
    incq %rax
    shlq $4, %rax
    movq %rax, %rdi
    call malloc@PLT
    movq %rax, %r13
    xorl %r14d, %r14d
    xorl %r15d, %r15d
.Lsl_loop:
    cmpq %r12, %r15
    ja .Lsl_done
    leaq (%rbx,%r15,1), %rdi
    movq %r12, %rsi
    subq %r15, %rsi
    movl $10, %edx
    call pm_neon_memchr@PLT
    movq %rax, %rcx
    movq %r12, %rdx
    testq %rcx, %rcx
    jz .Lsl_got_end
    movq %rcx, %rdx
    subq %rbx, %rdx
.Lsl_got_end:
    leaq (%rbx,%r15,1), %r8
    movq %rdx, %r9
    subq %r15, %r9
    movq %r14, %r10
    shlq $4, %r10
    movq %r8, 0(%r13,%r10,1)
    movq %r9, 8(%r13,%r10,1)
    incq %r14
    testq %rcx, %rcx
    jz .Lsl_done
    leaq 1(%rdx), %r15
    cmpq %r12, %r15
    jne .Lsl_loop
.Lsl_done:
    movq 0(%rsp), %rax
    movq %r14, (%rax)
    movq %r13, %rax
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Ltrunc_init:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $24, %rsp
    movq %rdi, %r12
    movq %rsi, %rbx
    movq %rdx, %r13
    movq %rcx, %r14
    movq %r8, %r15
    call pm_str_ensure@PLT
    testq %rbx, %rbx
    jnz .Lti_hp
    movl $TS_EMPTY, %edi
    call pm_sp@PLT
    movq %rax, %rbx
.Lti_hp:
    movq %r12, %rdi
    movl $SZ_PM_TRUNC, %esi
    call pm_zero@PLT
    movq %r14, OFF_TR_MAX_LINES(%r12)
    movq %r15, OFF_TR_MAX_BYTES(%r12)
    movq %r13, OFF_TR_TOT_BYTES(%r12)
    movq %rbx, %rdi
    movq %r13, %rsi
    call .Lcount_lines_in
    movq %rax, 0(%rsp)
    movq %rax, OFF_TR_TOT_LINES(%r12)
    cmpq %r14, %rax
    ja .Lti_need
    cmpq %r15, %r13
    ja .Lti_need
    movq %rbx, %rdi
    movq %r13, %rsi
    call strndup@PLT
    movq %rax, OFF_TR_CONTENT(%r12)
    movq %r13, OFF_TR_LEN(%r12)
    movq %r13, OFF_TR_OUT_BYTES(%r12)
    movq 0(%rsp), %rax
    movq %rax, OFF_TR_OUT_LINES(%r12)
    xorl %eax, %eax
    jmp .Lti_ret
.Lti_need:
    movq %rbx, %rax
.Lti_ret:
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Ltrunc_finish:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rdx, %r12
    movl %ecx, %r13d
    movq %r8, %r14
    movl %r9d, %r15d
    movq %rsi, %rdi
    movq %rdx, %rsi
    call strndup@PLT
    movq %rax, OFF_TR_CONTENT(%rbx)
    movq %r12, OFF_TR_LEN(%rbx)
    movq %r12, OFF_TR_OUT_BYTES(%rbx)
    movb $1, OFF_TR_TRUNCATED(%rbx)
    movl %r13d, OFF_TR_BY(%rbx)
    movq %r14, OFF_TR_OUT_LINES(%rbx)
    movb %r15b, OFF_TR_PARTIAL(%rbx)
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_truncate_head
.type pm_truncate_head, @function
.p2align 4
pm_truncate_head:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $40, %rsp
    movq %rdi, %r12
    movq %rdx, %r13
    movq %rcx, %r14
    movq %r8, %r15
    call .Ltrunc_init
    movq %rax, %rbx
    testq %rbx, %rbx
    jz .Lth_ret
    movq %rbx, %rdi
    movq %r13, %rsi
    movl $10, %edx
    call pm_neon_memchr@PLT
    movq %r13, %rcx
    testq %rax, %rax
    jz .Lth_got_fl
    movq %rax, %rcx
    subq %rbx, %rcx
.Lth_got_fl:
    cmpq %r15, %rcx
    jbe .Lth_scan_init
    movl $TS_EMPTY, %edi
    call pm_sp@PLT
    movq %r12, %rdi
    movq %rax, %rsi
    xorl %edx, %edx
    movl $2, %ecx
    xorl %r8d, %r8d
    xorl %r9d, %r9d
    call .Ltrunc_finish
    movb $1, OFF_TR_FIRST_EXC(%r12)
    jmp .Lth_ret
.Lth_scan_init:
    movq $0, 0(%rsp)
    movq $0, 8(%rsp)
    movq $0, 16(%rsp)
    movl $1, 24(%rsp)
.Lth_scan:
    movq 0(%rsp), %rax
    cmpq %r13, %rax
    jae .Lth_scan_done
    cmpq %r14, 16(%rsp)
    jae .Lth_scan_done
    leaq (%rbx,%rax,1), %rdi
    movq %r13, %rsi
    subq %rax, %rsi
    movl $10, %edx
    call pm_neon_memchr@PLT
    movq %r13, %rcx
    testq %rax, %rax
    jz .Lth_got_nl
    movq %rax, %rcx
    subq %rbx, %rcx
.Lth_got_nl:
    cmpq %r15, %rcx
    jbe .Lth_take
    movl $2, 24(%rsp)
    jmp .Lth_scan_done
.Lth_take:
    movq %rcx, 8(%rsp)
    incq 16(%rsp)
    testq %rax, %rax
    jz .Lth_scan_done
    incq %rcx
    movq %rcx, 0(%rsp)
    jmp .Lth_scan
.Lth_scan_done:
    movq %r12, %rdi
    movq %rbx, %rsi
    movq 8(%rsp), %rdx
    movl 24(%rsp), %ecx
    movq 16(%rsp), %r8
    xorl %r9d, %r9d
    call .Ltrunc_finish
.Lth_ret:
    movq %r12, %rax
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
.size pm_truncate_head, .-pm_truncate_head

.globl pm_truncate_tail
.type pm_truncate_tail, @function
.p2align 4
pm_truncate_tail:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $24, %rsp
    movq %rdi, %r12
    movq %rdx, %r13
    movq %rcx, %r14
    movq %r8, %r15
    call .Ltrunc_init
    movq %rax, %rbx
    testq %rbx, %rbx
    jz .Ltt_ret
    movq %r13, %rax
    movq %r13, %rsi
    xorl %r8d, %r8d
    movl $1, %ecx
    xorl %r9d, %r9d
    testq %rax, %rax
    jz .Ltt_loop
    cmpb $10, -1(%rbx,%rax,1)
    jne .Ltt_loop
    decq %rax
.Ltt_loop:
    cmpq %r14, %r8
    jae .Ltt_done
    movq %rax, %rdx
.Ltt_find_ls:
    testq %rdx, %rdx
    jz .Ltt_got_ls
    cmpb $10, -1(%rbx,%rdx,1)
    je .Ltt_got_ls
    decq %rdx
    jmp .Ltt_find_ls
.Ltt_got_ls:
    movq %r13, %r10
    subq %rdx, %r10
    cmpq %r15, %r10
    jbe .Ltt_accept
    movl $2, %ecx
    testq %r8, %r8
    jnz .Ltt_done
    testq %r15, %r15
    jz .Ltt_done
    xorl %r11d, %r11d
    cmpq %r15, %r13
    jbe .Ltt_utf8
    movq %r13, %r11
    subq %r15, %r11
.Ltt_utf8:
    cmpq %r13, %r11
    jae .Ltt_utf8_done
    movzbl (%rbx,%r11,1), %r10d
    andl $0xC0, %r10d
    cmpl $0x80, %r10d
    jne .Ltt_utf8_done
    incq %r11
    jmp .Ltt_utf8
.Ltt_utf8_done:
    movq %r11, %rsi
    movl $1, %r8d
    movl $1, %r9d
    jmp .Ltt_done
.Ltt_accept:
    movq %rdx, %rsi
    incq %r8
    testq %rdx, %rdx
    jz .Ltt_done
    leaq -1(%rdx), %rax
    jmp .Ltt_loop
.Ltt_done:
    movq %r12, %rdi
    movq %r13, %rdx
    subq %rsi, %rdx
    addq %rbx, %rsi
    call .Ltrunc_finish
.Ltt_ret:
    movq %r12, %rax
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
.size pm_truncate_tail, .-pm_truncate_tail

.globl pm_truncate_line
.type pm_truncate_line, @function
.p2align 4
pm_truncate_line:
    cmpq %rdx, %rsi
    ja .Ltl_cut
    testq %rcx, %rcx
    jz .Ltl_fit_dup
    movb $0, (%rcx)
.Ltl_fit_dup:
    jmp strndup@PLT
.Ltl_cut:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $40, %rsp
    movq %rdi, %rbx
    movq %rdx, %r12
    movq %rcx, %r13
    call pm_str_ensure@PLT
.Ltl_utf8:
    testq %r12, %r12
    jz .Ltl_utf8_done
    movzbl (%rbx,%r12,1), %eax
    andl $0xC0, %eax
    cmpl $0x80, %eax
    jne .Ltl_utf8_done
    decq %r12
    jmp .Ltl_utf8
.Ltl_utf8_done:
    movq %rsp, %rdi
    leaq 20(%r12), %rsi
    call pm_buf_init@PLT
    movq %rsp, %rdi
    movq %rbx, %rsi
    movq %r12, %rdx
    call pm_buf_append@PLT
    movq %rsp, %rdi
    movl $TS_TRUNC_SFX, %esi
    call pm_bcs@PLT
    testq %r13, %r13
    jz .Ltl_no_flag
    movb $1, (%r13)
.Ltl_no_flag:
    movq OFF_BUF_DATA(%rsp), %rax
    leaq -24(%rbp), %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
.size pm_truncate_line, .-pm_truncate_line

.globl pm_tool_result_free
.type pm_tool_result_free, @function
.p2align 4
pm_tool_result_free:
    movl $0x1d, %esi
    movl $SZ_PM_TOOL_RES, %edx
    jmp .Lfree_mask_zero
.size pm_tool_result_free, .-pm_tool_result_free

.globl pm_tool_result_ok
.type pm_tool_result_ok, @function
.p2align 4
pm_tool_result_ok:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %r12
    movq %rsi, %rbx
    movq %rdx, %r13
    call pm_str_ensure@PLT
    movq %r12, %rdi
    movl $SZ_PM_TOOL_RES, %esi
    call pm_zero@PLT
    testq %rbx, %rbx
    jnz .Ltro_has_txt
    movl $TS_EMPTY, %edi
    call pm_sp@PLT
    movq %rax, %rbx
.Ltro_has_txt:
    movq %rbx, %rdi
    movq %r13, %rsi
    call strndup@PLT
    movq %rax, OFF_TRES_TEXT(%r12)
    movq %r13, OFF_TRES_TEXT_LEN(%r12)
    movq %r12, %rax
    leaq -24(%rbp), %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
.size pm_tool_result_ok, .-pm_tool_result_ok

.globl pm_tool_result_err
.type pm_tool_result_err, @function
.p2align 4
pm_tool_result_err:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq %rdi, %r12
    movq %rsi, %rbx
    call pm_str_ensure@PLT
    testq %rbx, %rbx
    jnz .Ltre_has_msg
    movl $TS_TOOL_ERR, %edi
    call pm_sp@PLT
    movq %rax, %rbx
.Ltre_has_msg:
    movq %rbx, %rdi
    call strlen@PLT
    movq %r12, %rdi
    movq %rbx, %rsi
    movq %rax, %rdx
    call pm_tool_result_ok@PLT
    movb $1, OFF_TRES_IS_ERR(%r12)
    movq %r12, %rax
    popq %r12
    popq %rbx
    popq %rbp
    ret
.size pm_tool_result_err, .-pm_tool_result_err

.p2align 4
.Lresolve_path:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rcx, %r14
    movl $TS_DOT, %esi
    call .Lstr_or_ts
    movq %rax, %rbx
    testq %r12, %r12
    jz .Lrp_use_base
    movzbl (%r12), %eax
    testl %eax, %eax
    jz .Lrp_use_base
    cmpl $46, %eax
    jne .Lrp_chk_at
    cmpb $0, 1(%r12)
    je .Lrp_use_base
.Lrp_chk_at:
    cmpl $64, %eax
    jne .Lrp_chk_sl
    incq %r12
    movzbl (%r12), %eax
.Lrp_chk_sl:
    cmpl $47, %eax
    jne .Lrp_chk_tilde
    movl $TS_PCT_S, %edx
    movq %r12, %rcx
    jmp .Lrp_fmt
.Lrp_chk_tilde:
    cmpl $126, %eax
    jne .Lrp_join
    movzbl 1(%r12), %ecx
    testl %ecx, %ecx
    jz .Lrp_home
    cmpl $47, %ecx
    jne .Lrp_join
.Lrp_home:
    movl $TS_HOME, %edi
    call pm_senv@PLT
    testq %rax, %rax
    jz .Lrp_join
    movl $TS_PCT_SS, %edx
    movq %rax, %rcx
    leaq 1(%r12), %r8
    jmp .Lrp_fmt
.Lrp_join:
    movl $TS_PCT_S_SL_S, %edx
    movq %rbx, %rcx
    movq %r12, %r8
    jmp .Lrp_fmt
.Lrp_use_base:
    movl $TS_PCT_S, %edx
    movq %rbx, %rcx
.Lrp_fmt:
    movq %r13, %rdi
    movq %r14, %rsi
    xorl %r9d, %r9d
    call .Lts_snpr3
    leaq -32(%rbp), %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Ldetect_image_mime:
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
    call pm_str_base@PLT
    leaq TS_IMG_SIGS(%rax), %r13
    leaq TS_IMG_MIMES(%rax), %r14
    leaq TS_IMG_OFFS(%rax), %rax
    movq %rax, 0(%rsp)
    xorl %r15d, %r15d
.Ldim_loop:
    cmpq $6, %r15
    jae .Ldim_none
    movq %r13, %rdi
    call strlen@PLT
    movq %rax, 8(%rsp)
    movq 0(%rsp), %rcx
    movzbl (%rcx,%r15,1), %edx
    leaq (%rdx,%rax,1), %rcx
    cmpq %rcx, %r12
    jb .Ldim_next
    leaq (%rbx,%rdx,1), %rdi
    movq %r13, %rsi
    movq %rax, %rdx
    call memcmp@PLT
    testl %eax, %eax
    jnz .Ldim_next
    cmpq $4, %r15
    jne .Ldim_hit
    movl $TS_RIFF, %edi
    call pm_sp@PLT
    movq %rbx, %rdi
    movq %rax, %rsi
    movl $4, %edx
    call memcmp@PLT
    testl %eax, %eax
    jnz .Ldim_next
.Ldim_hit:
    movq %r14, %rax
    jmp .Ldim_ret
.Ldim_next:
    addq 8(%rsp), %r13
    incq %r13
    movq %r14, %rdi
    call pm_cstr_next@PLT
    movq %rax, %r14
    incq %r15
    jmp .Ldim_loop
.Ldim_none:
    xorl %eax, %eax
.Ldim_ret:
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lread_whole_file:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $168, %rsp
    movq %rsi, 144(%rsp)
    movq %rdx, 152(%rsp)
    xorl %r13d, %r13d
    movl $0, 160(%rsp)
    movl $SYS_O_RDONLY, %esi
    xorl %edx, %edx
    xorl %eax, %eax
    call open@PLT
    movl %eax, %ebx
    testl %ebx, %ebx
    js .Lrwf_errno
    movl %ebx, %edi
    movq %rsp, %rsi
    call fstat@PLT
    testl %eax, %eax
    jnz .Lrwf_errno
    movq OFF_STAT_SIZE(%rsp), %r12
    movl $4096, %eax
    testq %r12, %r12
    cmovleq %rax, %r12
    leaq 1(%r12), %rdi
    call malloc@PLT
    movq %rax, %r13
    testq %r13, %r13
    jz .Lrwf_oom
    xorl %r14d, %r14d
.Lrwf_loop:
    cmpq %r12, %r14
    jne .Lrwf_read
    shlq $1, %r12
    movq %r13, %rdi
    leaq 1(%r12), %rsi
    call realloc@PLT
    testq %rax, %rax
    jz .Lrwf_oom
    movq %rax, %r13
.Lrwf_read:
    movl %ebx, %edi
    leaq (%r13,%r14,1), %rsi
    movq %r12, %rdx
    subq %r14, %rdx
    call read@PLT
    testq %rax, %rax
    js .Lrwf_rerr
    jz .Lrwf_eof
    addq %rax, %r14
    jmp .Lrwf_loop
.Lrwf_rerr:
    call __errno_location@PLT
    movl (%rax), %eax
    movl %eax, 160(%rsp)
    cmpl $SYS_EINTR, %eax
    je .Lrwf_loop
    jmp .Lrwf_fail
.Lrwf_eof:
    movl %ebx, %edi
    call close@PLT
    movb $0, (%r13,%r14,1)
    movq 144(%rsp), %rax
    movq %r14, (%rax)
    movq 152(%rsp), %rax
    testq %rax, %rax
    jz .Lrwf_ret_ok
    movl $0, (%rax)
.Lrwf_ret_ok:
    movq %r13, %rax
    jmp .Lrwf_ret
.Lrwf_oom:
    movl $SYS_ENOMEM, 160(%rsp)
    jmp .Lrwf_fail
.Lrwf_errno:
    call __errno_location@PLT
    movl (%rax), %eax
    movl %eax, 160(%rsp)
.Lrwf_fail:
    testl %ebx, %ebx
    js .Lrwf_noclose
    movl %ebx, %edi
    call close@PLT
.Lrwf_noclose:
    movq %r13, %rdi
    call free@PLT
    movq 152(%rsp), %rax
    testq %rax, %rax
    jz .Lrwf_null
    movl 160(%rsp), %ecx
    movl %ecx, (%rax)
.Lrwf_null:
    xorl %eax, %eax
.Lrwf_ret:
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lwrite_whole_file:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdx, %r12
    movq %rcx, %r13
    movq %r8, %r14
    movl $0x1a4, %edx
    xorl %eax, %eax
    call open@PLT
    movl %eax, %ebx
    testl %ebx, %ebx
    js .Lwwf_open_err
    movl %ebx, %edi
    movq %r12, %rsi
    movq %r13, %rdx
    call pm_write_all@PLT
    movl %eax, %r12d
    movl %ebx, %edi
    call close@PLT
    testl %r12d, %r12d
    jz .Lwwf_ok
    testq %r14, %r14
    jz .Lwwf_ret_m1
    movl %r12d, (%r14)
    jmp .Lwwf_ret_m1
.Lwwf_open_err:
    testq %r14, %r14
    jz .Lwwf_ret_m1
    call __errno_location@PLT
    movl (%rax), %eax
    movl %eax, (%r14)
.Lwwf_ret_m1:
    movl $-1, %eax
    jmp .Lwwf_ret
.Lwwf_ok:
    xorl %eax, %eax
.Lwwf_ret:
    leaq -32(%rbp), %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lfind_nth_nl:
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
    movl %r8d, 0(%rsp)
    xorl %r15d, %r15d
.Lfnn_loop:
    cmpq %r14, %r15
    jge .Lfnn_done
    cmpq %r12, %r13
    jae .Lfnn_done
    leaq (%rbx,%r13,1), %rdi
    movq %r12, %rsi
    subq %r13, %rsi
    movl $10, %edx
    call pm_neon_memchr@PLT
    testq %rax, %rax
    jz .Lfnn_ret_len
    movq %rax, %r13
    subq %rbx, %r13
    cmpl $0, 0(%rsp)
    jnz .Lfnn_inc
    leaq 1(%r15), %rcx
    cmpq %r14, %rcx
    jge .Lfnn_next
.Lfnn_inc:
    incq %r13
.Lfnn_next:
    incq %r15
    jmp .Lfnn_loop
.Lfnn_ret_len:
    movq %r12, %rax
    jmp .Lfnn_ret
.Lfnn_done:
    movq %r13, %rax
.Lfnn_ret:
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_exec_read
.type pm_exec_read, @function
.p2align 4
pm_exec_read:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $792, %rsp
    movq %rdi, %r12
    movq %rsi, 768(%rsp)
    movq %rdx, %r13
    movq %rcx, 736(%rsp)
    movq %r8, 744(%rsp)
    movb %r9b, 732(%rsp)
    movzbl 16(%rbp), %eax
    movb %al, 733(%rsp)
    movq 24(%rbp), %rax
    movq %rax, 760(%rsp)
    call pm_str_ensure@PLT
    movq %r12, %rdi
    movq 760(%rsp), %rsi
    call .Lchk_aborted
    testl %eax, %eax
    jnz .Ler_ret
    movq 768(%rsp), %rdi
    movq %r13, %rsi
    leaq 16(%rsp), %rdx
    movl $512, %ecx
    call .Lresolve_path
    movq $0, 720(%rsp)
    movl $0, 728(%rsp)
    leaq 16(%rsp), %rdi
    leaq 720(%rsp), %rsi
    leaq 728(%rsp), %rdx
    call .Lread_whole_file
    movq %rax, %rbx
    testq %rbx, %rbx
    jnz .Ler_got_raw
    movq %r12, %rdi
    movl $TS_ENOENT_OPEN, %esi
    leaq 16(%rsp), %rdx
    movl 728(%rsp), %ecx
    call .Lerr_errno
    jmp .Ler_ret
.Ler_got_raw:
    movq %r12, %rdi
    movq 760(%rsp), %rsi
    call .Lchk_aborted
    testl %eax, %eax
    jz .Ler_not_ab1
    movq %rbx, %rdi
    call free@PLT
    jmp .Ler_ret
.Ler_not_ab1:
    movq %rbx, %rdi
    movq 720(%rsp), %rsi
    call .Ldetect_image_mime
    testq %rax, %rax
    jz .Ler_text
    movq %rax, %r14
    movq %rbx, %rdi
    call free@PLT
    movq %r12, %rdi
    movl $TS_READ_IMG, %esi
    movq %r13, %rdx
    movq %r14, %rcx
    xorl %r8d, %r8d
    call .Lres_fmt
    movb $1, OFF_TRES_IS_IMG(%r12)
    leaq OFF_TRES_IMG_MIME(%r12), %rdi
    movq %r14, %rsi
    movl $31, %edx
    call pm_strcpy_n@PLT
    jmp .Ler_ret
.Ler_text:
    movq %rbx, %rdi
    movq 720(%rsp), %rsi
    movl $10, %edx
    call pm_neon_count_byte@PLT
    leaq 1(%rax), %r14
    xorl %r15d, %r15d
    cmpb $0, 732(%rsp)
    jz .Ler_sl_ok
    movq 736(%rsp), %rax
    testq %rax, %rax
    jle .Ler_sl_ok
    leaq -1(%rax), %r15
.Ler_sl_ok:
    cmpq %r14, %r15
    jb .Ler_sl_in
    movq %rbx, %rdi
    call free@PLT
    movq %r12, %rdi
    movl $TS_OFF_OOB, %esi
    movq 736(%rsp), %rdx
    movq %r14, %rcx
    movl $1, %r8d
    call .Lres_fmt
    jmp .Ler_ret
.Ler_sl_in:
    movq %rbx, %rdi
    movq 720(%rsp), %rsi
    xorl %edx, %edx
    movq %r15, %rcx
    movl $1, %r8d
    call .Lfind_nth_nl
    movq %rax, 784(%rsp)
    movq %r14, %rcx
    subq %r15, %rcx
    movq %rcx, 776(%rsp)
    movq 720(%rsp), %r13
    cmpb $0, 733(%rsp)
    jz .Ler_no_lim
    movq 744(%rsp), %rax
    testq %rax, %rax
    js .Ler_no_lim
    leaq (%r15,%rax,1), %rcx
    cmpq %r14, %rcx
    jae .Ler_no_lim
    movq %rax, 776(%rsp)
    movq %rbx, %rdi
    movq 720(%rsp), %rsi
    movq 784(%rsp), %rdx
    movq %rax, %rcx
    xorl %r8d, %r8d
    call .Lfind_nth_nl
    movq %rax, %r13
.Ler_no_lim:
    movq 784(%rsp), %rax
    subq %rax, %r13
    addq %rbx, %rax
    movq %rax, 784(%rsp)
    leaq 528(%rsp), %rdi
    movq %rax, %rsi
    movq %r13, %rdx
    movl $PM_DEFAULT_MAX_LINES_V, %ecx
    movl $PM_DEFAULT_MAX_BYTES_V, %r8d
    call pm_truncate_head@PLT
    movq $0, 752(%rsp)
    cmpb $0, (528 + OFF_TR_FIRST_EXC)(%rsp)
    jz .Ler_free_raw
    movq 784(%rsp), %rdi
    movq %r13, %rsi
    movl $10, %edx
    call pm_neon_memchr@PLT
    movq %r13, %rcx
    testq %rax, %rax
    jz .Ler_fl_store
    movq %rax, %rcx
    subq 784(%rsp), %rcx
.Ler_fl_store:
    movq %rcx, 752(%rsp)
.Ler_free_raw:
    movq %rbx, %rdi
    call free@PLT
    leaq 1(%r15), %rbx
    leaq 608(%rsp), %rdi
    movq (528 + OFF_TR_LEN)(%rsp), %rsi
    addq $128, %rsi
    call pm_buf_init@PLT
    movl $PM_DEFAULT_MAX_BYTES_V, %edi
    leaq 656(%rsp), %rsi
    movl $24, %edx
    call pm_format_size@PLT
    cmpb $0, (528 + OFF_TR_FIRST_EXC)(%rsp)
    jz .Ler_norm_out
    movq 752(%rsp), %rdi
    leaq 632(%rsp), %rsi
    movl $24, %edx
    call pm_format_size@PLT
    leaq 608(%rsp), %rdi
    movl $TS_LINE_EXC, %esi
    movq %rbx, %rdx
    leaq 632(%rsp), %rcx
    leaq 656(%rsp), %r8
    call .Lbuf_fmt
    jmp .Ler_make_res
.Ler_norm_out:
    leaq 608(%rsp), %rdi
    movq (528 + OFF_TR_CONTENT)(%rsp), %rsi
    movq (528 + OFF_TR_LEN)(%rsp), %rdx
    call pm_buf_append@PLT
    cmpb $0, (528 + OFF_TR_TRUNCATED)(%rsp)
    jz .Ler_chk_more
    movq (528 + OFF_TR_OUT_LINES)(%rsp), %r13
    addq %rbx, %r13
    decq %r13
    movb $0, 680(%rsp)
    cmpl $1, (528 + OFF_TR_BY)(%rsp)
    je .Ler_show_fmt
    leaq 680(%rsp), %rdi
    movl $36, %esi
    movl $TS_LIM_TAG, %edx
    leaq 656(%rsp), %rcx
    xorl %r8d, %r8d
    xorl %r9d, %r9d
    call .Lts_snpr3
.Ler_show_fmt:
    leaq 1(%r13), %rax
    movq %rax, 0(%rsp)
    leaq 608(%rsp), %rdi
    movl $TS_SHOWING, %esi
    movq %rbx, %rdx
    movq %r13, %rcx
    movq %r14, %r8
    leaq 680(%rsp), %r9
    call .Lbuf_fmt
    jmp .Ler_make_res
.Ler_chk_more:
    cmpb $0, 733(%rsp)
    jz .Ler_make_res
    movq 776(%rsp), %rax
    addq %r15, %rax
    cmpq %r14, %rax
    jae .Ler_make_res
    movq %r14, %rdx
    subq %rax, %rdx
    leaq 1(%rax), %rcx
    leaq 608(%rsp), %rdi
    movl $TS_MORE_LINES, %esi
    call .Lbuf_fmt
.Ler_make_res:
    movq %r12, %rdi
    leaq 608(%rsp), %rsi
    call .Lok_from_buf
    cmpb $0, (528 + OFF_TR_TRUNCATED)(%rsp)
    jz .Ler_cleanup
    movl $TS_BYTES, %edi
    movl $TS_LINES, %eax
    cmpl $1, (528 + OFF_TR_BY)(%rsp)
    cmovel %eax, %edi
    call pm_sp@PLT
    movl $TS_DETAILS_JSON, %edi
    movq %rax, %rsi
    movq %r14, %rdx
    movq (528 + OFF_TR_OUT_LINES)(%rsp), %rcx
    call .Lfmtdup3
    movq %rax, OFF_TRES_DETAILS(%r12)
.Ler_cleanup:
    leaq 528(%rsp), %rdi
    call pm_trunc_free@PLT
.Ler_ret:
    movq %r12, %rax
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
.size pm_exec_read, .-pm_exec_read

.p2align 4
.Lmkdir_p:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq %rdi, %rbx
    cmpb $0, (%rbx)
    je .Lmp_final
    leaq 1(%rbx), %r12
.Lmp_loop:
    movzbl (%r12), %eax
    testl %eax, %eax
    jz .Lmp_final
    cmpl $47, %eax
    jne .Lmp_next
    movb $0, (%r12)
    movq %rbx, %rdi
    movl $0x1ed, %esi
    call mkdir@PLT
    testl %eax, %eax
    jz .Lmp_restore
    call __errno_location@PLT
    cmpl $SYS_EEXIST, (%rax)
    je .Lmp_restore
    movb $47, (%r12)
    movl $-1, %eax
    jmp .Lmp_ret
.Lmp_restore:
    movb $47, (%r12)
.Lmp_next:
    incq %r12
    jmp .Lmp_loop
.Lmp_final:
    movq %rbx, %rdi
    movl $0x1ed, %esi
    call mkdir@PLT
    testl %eax, %eax
    jz .Lmp_ok
    call __errno_location@PLT
    cmpl $SYS_EEXIST, (%rax)
    setne %al
    movzbl %al, %eax
    negl %eax
    jmp .Lmp_ret
.Lmp_ok:
    xorl %eax, %eax
.Lmp_ret:
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_exec_write
.type pm_exec_write, @function
.p2align 4
pm_exec_write:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $536, %rsp
    movq %rdi, %r12
    movq %rsi, %rbx
    movq %rdx, %r13
    movq %rcx, %r14
    movq %r8, %r15
    movq %r9, 520(%rsp)
    call pm_str_ensure@PLT
    movq %r12, %rdi
    movq 520(%rsp), %rsi
    call .Lchk_aborted
    testl %eax, %eax
    jnz .Lew_ret
    movq %rbx, %rdi
    movq %r13, %rsi
    movq %rsp, %rdx
    movl $512, %ecx
    call .Lresolve_path
    movq %rsp, %rdi
    movl $47, %esi
    call strrchr@PLT
    movq %rax, %rbx
    testq %rbx, %rbx
    jz .Lew_write
    cmpq %rsp, %rbx
    jbe .Lew_write
    movb $0, (%rbx)
    movq %rsp, %rdi
    call .Lmkdir_p
    testl %eax, %eax
    jz .Lew_mkdir_ok
    movq %r12, %rdi
    movl $TS_MKDIR_ERR, %esi
    movq %rsp, %rdx
    xorl %ecx, %ecx
    call .Lerr_errno
    jmp .Lew_ret
.Lew_mkdir_ok:
    movb $47, (%rbx)
.Lew_write:
    movl $0, 512(%rsp)
    movq %rsp, %rdi
    movl $(SYS_O_WRONLY | SYS_O_CREAT | SYS_O_TRUNC), %esi
    movq %r14, %rdx
    movq %r15, %rcx
    leaq 512(%rsp), %r8
    call .Lwrite_whole_file
    testl %eax, %eax
    jz .Lew_ok
    movq %r12, %rdi
    movl $TS_WRITE_ERR, %esi
    movq %rsp, %rdx
    movl 512(%rsp), %ecx
    call .Lerr_errno
    jmp .Lew_ret
.Lew_ok:
    movq %r12, %rdi
    movl $TS_WROTE_OK, %esi
    movq %r13, %rdx
    xorl %ecx, %ecx
    xorl %r8d, %r8d
    call .Lres_fmt
.Lew_ret:
    movq %r12, %rax
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
.size pm_exec_write, .-pm_exec_write

.p2align 4
.Lnormalize_to_lf:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    leaq 1(%r12), %rdi
    call malloc@PLT
    xorl %ecx, %ecx
    xorl %edx, %edx
.Lnlf_loop:
    cmpq %r12, %rcx
    jae .Lnlf_done
    movzbl (%rbx,%rcx,1), %r8d
    cmpl $13, %r8d
    jne .Lnlf_store
    leaq 1(%rcx), %r9
    cmpq %r12, %r9
    jae .Lnlf_set_lf
    cmpb $10, (%rbx,%r9,1)
    cmoveq %r9, %rcx
.Lnlf_set_lf:
    movl $10, %r8d
.Lnlf_store:
    movb %r8b, (%rax,%rdx,1)
    incq %rdx
    incq %rcx
    jmp .Lnlf_loop
.Lnlf_done:
    movb $0, (%rax,%rdx,1)
    movq %rdx, (%r13)
    leaq -24(%rbp), %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lnorm_str_field:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq 8(%rdi), %rbx
    movq %rsi, %r12
    movq 0(%rdi), %rdi
    testq %rdi, %rdi
    jnz .Lnsf_go
    movl $TS_EMPTY, %edi
    call pm_sp@PLT
    movq %rax, %rdi
.Lnsf_go:
    movq %rbx, %rsi
    movq %r12, %rdx
    popq %r12
    popq %rbx
    popq %rbp
    jmp .Lnormalize_to_lf

.p2align 4
.Lnormalize_fuzzy:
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
    movq %rdx, 24(%rsp)
    movl $TS_FUZZY_TBL, %edi
    call pm_sp@PLT
    movq %rax, %r13
    movq %rsp, %rdi
    leaq 16(%r12), %rsi
    call pm_buf_init@PLT
    xorl %r14d, %r14d
.Lnf_loop:
    cmpq %r12, %r14
    ja .Lnf_done
    je .Lnf_eol
    movzbl (%rbx,%r14,1), %r15d
    cmpl $10, %r15d
    jne .Lnf_char
.Lnf_eol:
    movq OFF_BUF_DATA(%rsp), %rax
    movq OFF_BUF_LEN(%rsp), %rcx
.Lnf_trim:
    testq %rcx, %rcx
    jz .Lnf_trim_done
    movzbl -1(%rax,%rcx,1), %edx
    cmpl $32, %edx
    je .Lnf_trim_dec
    cmpl $9, %edx
    je .Lnf_trim_dec
    cmpl $13, %edx
    jne .Lnf_trim_done
.Lnf_trim_dec:
    decq %rcx
    jmp .Lnf_trim
.Lnf_trim_done:
    movq %rcx, OFF_BUF_LEN(%rsp)
    cmpq %r12, %r14
    jae .Lnf_next
    movq %rsp, %rdi
    movl $10, %esi
    call pm_buf_append_char@PLT
    jmp .Lnf_next
.Lnf_char:
    cmpl $0xC2, %r15d
    jne .Lnf_chk_e3
    leaq 1(%r14), %rcx
    cmpq %r12, %rcx
    jae .Lnf_emit
    cmpb $0xA0, (%rbx,%rcx,1)
    jne .Lnf_emit
    movl $32, %r15d
    movq %rcx, %r14
    jmp .Lnf_emit
.Lnf_chk_e3:
    leaq 2(%r14), %rcx
    cmpq %r12, %rcx
    jae .Lnf_emit
    movzbl 1(%rbx,%r14,1), %edx
    movzbl (%rbx,%rcx,1), %r8d
    xorl %r9d, %r9d
.Lnf_tbl_loop:
    cmpq $40, %r9
    jae .Lnf_emit
    movzbl 0(%r13,%r9,1), %eax
    cmpl %eax, %r15d
    jne .Lnf_tbl_next
    movzbl 1(%r13,%r9,1), %eax
    cmpl %eax, %edx
    jne .Lnf_tbl_next
    movzbl 2(%r13,%r9,1), %eax
    cmpl %eax, %r8d
    jb .Lnf_tbl_next
    movzbl 3(%r13,%r9,1), %eax
    cmpl %eax, %r8d
    ja .Lnf_tbl_next
    movzbl 4(%r13,%r9,1), %r15d
    movq %rcx, %r14
    jmp .Lnf_emit
.Lnf_tbl_next:
    addq $5, %r9
    jmp .Lnf_tbl_loop
.Lnf_emit:
    movq %rsp, %rdi
    movl %r15d, %esi
    call pm_buf_append_char@PLT
.Lnf_next:
    incq %r14
    jmp .Lnf_loop
.Lnf_done:
    movq OFF_BUF_DATA(%rsp), %rax
    movq OFF_BUF_LEN(%rsp), %rcx
    movb $0, (%rax,%rcx,1)
    movq 24(%rsp), %rdx
    movq %rcx, (%rdx)
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lcmp_matched_edit:
    movq (%rdi), %rax
    cmpq (%rsi), %rax
    seta %cl
    setb %dl
    movzbl %cl, %eax
    movzbl %dl, %edx
    subl %edx, %eax
    ret

.p2align 4
.Lemit_seg_lines:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $56, %rsp
    movq %rdi, 0(%rsp)
    movq %rsi, 8(%rsp)
    movzbl %dl, %eax
    movl %eax, 32(%rsp)
    movq %rcx, 16(%rsp)
    movq %r8, %rbx
    movq %r9, %r12
    xorl %r13d, %r13d
    xorl %r14d, %r14d
.Lesl_loop:
    cmpq %r12, %r14
    jae .Lesl_done
    leaq (%rbx,%r14,1), %rdi
    movq %r12, %rsi
    subq %r14, %rsi
    movl $10, %edx
    call pm_neon_memchr@PLT
    movq %rax, 24(%rsp)
    movq %r12, %r15
    testq %rax, %rax
    jz .Lesl_got_end
    movq %rax, %r15
    subq %rbx, %r15
.Lesl_got_end:
    movq 0(%rsp), %rdi
    movl $TS_DIFF_LN, %esi
    movl 32(%rsp), %edx
    movq 16(%rsp), %rcx
    addq %r13, %rcx
    call .Lbuf_fmt
    movq 0(%rsp), %rdi
    leaq (%rbx,%r14,1), %rsi
    movq %r15, %rdx
    subq %r14, %rdx
    call .Lbuf_app_nl
    movq 8(%rsp), %rdi
    movl 32(%rsp), %esi
    call pm_buf_append_char@PLT
    movq 8(%rsp), %rdi
    leaq (%rbx,%r14,1), %rsi
    movq %r15, %rdx
    subq %r14, %rdx
    call .Lbuf_app_nl
    incq %r13
    cmpq $0, 24(%rsp)
    jz .Lesl_done
    leaq 1(%r15), %r14
    cmpq %r12, %r14
    jne .Lesl_loop
.Lesl_done:
    movq %r13, %rax
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lgen_edit_diff_patch:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $152, %rsp
    movq %rdi, %r14
    movq %rsi, %rbx
    movq %rdx, %r12
    movq %rcx, %r13
    movq %r8, 80(%rsp)
    movq %r9, 72(%rsp)
    movq %rsp, %rdi
    movl $2, %esi
    movl $512, %edx
    call pm_buf_init_n@PLT
    leaq 24(%rsp), %rdi
    movl $TS_PATCH_HDR, %esi
    movq %r14, %rdx
    movq %r14, %rcx
    call .Lbuf_fmt
    movq $0, 88(%rsp)
    movl $0, 96(%rsp)
    xorl %r14d, %r14d
.Lgedp_loop:
    cmpq 80(%rsp), %r14
    jae .Lgedp_done
    movq %r14, %rax
    shlq $6, %rax
    leaq (%r13,%rax,1), %r15
    movq 0(%r15), %rax
    movq 8(%r15), %rcx
    movq %rax, %rdx
    addq %rax, %rcx
.Lgedp_ls:
    testq %rdx, %rdx
    jz .Lgedp_le
    cmpb $10, -1(%rbx,%rdx,1)
    je .Lgedp_le
    decq %rdx
    jmp .Lgedp_ls
.Lgedp_le:
    cmpq %r12, %rcx
    jae .Lgedp_got_bounds
    cmpb $10, (%rbx,%rcx,1)
    je .Lgedp_got_bounds
    incq %rcx
    jmp .Lgedp_le
.Lgedp_got_bounds:
    movq %rdx, 136(%rsp)
    movq %rcx, 144(%rsp)
    movq %rbx, %rdi
    movq %rdx, %rsi
    movl $10, %edx
    call pm_neon_count_byte@PLT
    incq %rax
    movq %rax, 104(%rsp)
    movq 88(%rsp), %rcx
    addq %rax, %rcx
    movq %rcx, 112(%rsp)
    cmpl $0, 96(%rsp)
    jnz .Lgedp_has_fl
    movl %ecx, 96(%rsp)
.Lgedp_has_fl:
    leaq 48(%rsp), %rdi
    movq 144(%rsp), %rsi
    subq 136(%rsp), %rsi
    addq 24(%r15), %rsi
    addq $16, %rsi
    call pm_buf_init@PLT
    leaq 48(%rsp), %rdi
    movq 136(%rsp), %rax
    leaq (%rbx,%rax,1), %rsi
    movq 0(%r15), %rdx
    subq %rax, %rdx
    call pm_buf_append@PLT
    leaq 48(%rsp), %rdi
    movq 40(%r15), %rsi
    movq 24(%r15), %rdx
    call pm_buf_append@PLT
    leaq 48(%rsp), %rdi
    movq 0(%r15), %rax
    addq 8(%r15), %rax
    leaq (%rbx,%rax,1), %rsi
    movq 144(%rsp), %rdx
    subq %rax, %rdx
    call pm_buf_append@PLT
    movq 136(%rsp), %rax
    leaq (%rbx,%rax,1), %rdi
    movq 144(%rsp), %rsi
    subq %rax, %rsi
    call .Lcount_lines_in
    movq %rax, 120(%rsp)
    movq (48 + OFF_BUF_DATA)(%rsp), %rdi
    movq (48 + OFF_BUF_LEN)(%rsp), %rsi
    call .Lcount_lines_in
    movq %rax, 128(%rsp)
    testq %r14, %r14
    jz .Lgedp_no_gap
    movq %rsp, %rdi
    movl $TS_DIFF_GAP, %esi
    call pm_bcs@PLT
.Lgedp_no_gap:
    leaq 24(%rsp), %rdi
    movl $TS_HUNK_HDR, %esi
    movq 104(%rsp), %rdx
    movq 120(%rsp), %rcx
    movq 112(%rsp), %r8
    movq 128(%rsp), %r9
    call .Lbuf_fmt
    movq %rsp, %rdi
    leaq 24(%rsp), %rsi
    movl $45, %edx
    movq 104(%rsp), %rcx
    movq 136(%rsp), %rax
    leaq (%rbx,%rax,1), %r8
    movq 144(%rsp), %r9
    subq %rax, %r9
    call .Lemit_seg_lines
    movq %rsp, %rdi
    leaq 24(%rsp), %rsi
    movl $43, %edx
    movq 112(%rsp), %rcx
    movq (48 + OFF_BUF_DATA)(%rsp), %r8
    movq (48 + OFF_BUF_LEN)(%rsp), %r9
    call .Lemit_seg_lines
    movq 128(%rsp), %rax
    subq 120(%rsp), %rax
    addq %rax, 88(%rsp)
    leaq 48(%rsp), %rdi
    call pm_buf_free@PLT
    incq %r14
    jmp .Lgedp_loop
.Lgedp_done:
    movq OFF_BUF_DATA(%rsp), %rax
    movq OFF_BUF_LEN(%rsp), %rcx
    testq %rcx, %rcx
    jz .Lgedp_store
    cmpb $10, -1(%rax,%rcx,1)
    jne .Lgedp_store
    movb $0, -1(%rax,%rcx,1)
.Lgedp_store:
    movq 72(%rsp), %rdx
    movq %rax, (%rdx)
    movq (24 + OFF_BUF_DATA)(%rsp), %rax
    movq 16(%rbp), %rdx
    movq %rax, (%rdx)
    movl 96(%rsp), %eax
    movq 24(%rbp), %rdx
    movl %eax, (%rdx)
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_edit_apply_result_free
.type pm_edit_apply_result_free, @function
.p2align 4
pm_edit_apply_result_free:
    movl $0x2d, %esi
    movl $SZ_PM_EDIT_RES, %edx
    jmp .Lfree_mask_zero
.size pm_edit_apply_result_free, .-pm_edit_apply_result_free

.globl pm_apply_edits_text
.type pm_apply_edits_text, @function
.p2align 4
pm_apply_edits_text:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $184, %rsp
    movq %rdi, %r12
    movq %rsi, %r14
    movq %rdx, %r15
    movq %rcx, 144(%rsp)
    movq %r8, 152(%rsp)
    movq %r9, 136(%rsp)
    call pm_str_ensure@PLT
    movq %r12, %rdi
    movl $SZ_PM_EDIT_RES, %esi
    call pm_zero@PLT
    cmpq $0, 152(%rsp)
    jnz .Laet_nonempty
    movq %r12, %rdi
    movl $TS_EDITS_EMPTY, %esi
    xorl %edx, %edx
    xorl %ecx, %ecx
    xorl %r8d, %r8d
    call .Lset_eres_err
    jmp .Laet_ret
.Laet_nonempty:
    xorl %eax, %eax
    cmpq $3, %r15
    jb .Laet_bom_set
    movzwl (%r14), %ecx
    movzbl 2(%r14), %edx
    shll $16, %edx
    orl %edx, %ecx
    cmpl $0x00BFBBEF, %ecx
    sete %al
.Laet_bom_set:
    movb %al, 112(%rsp)
    testb %al, %al
    jz .Laet_body_ok
    addq $3, %r14
    subq $3, %r15
.Laet_body_ok:
    movl $TS_CRLF, %edi
    call pm_sp@PLT
    movq %r14, %rdi
    movq %r15, %rsi
    movq %rax, %rdx
    movl $2, %ecx
    call pm_neon_find_substr@PLT
    testq %rax, %rax
    setns %al
    movb %al, 113(%rsp)
    movq $0, 64(%rsp)
    movq %r14, %rdi
    movq %r15, %rsi
    leaq 64(%rsp), %rdx
    call .Lnormalize_to_lf
    movq %rax, 96(%rsp)
    movq 152(%rsp), %rdi
    movl $64, %esi
    call calloc@PLT
    movq %rax, %r13
    movq $0, 104(%rsp)
    movb $0, 114(%rsp)
    xorl %ebx, %ebx
.Laet_prep:
    cmpq 152(%rsp), %rbx
    jae .Laet_prep_done
    movq %rbx, %rax
    shlq $6, %rax
    leaq (%r13,%rax,1), %r14
    movq %rbx, %rax
    shlq $5, %rax
    addq 144(%rsp), %rax
    movq %rax, %rdi
    leaq 16(%r14), %rsi
    call .Lnorm_str_field
    movq %rax, 32(%r14)
    movq %rbx, %rax
    shlq $5, %rax
    addq 144(%rsp), %rax
    leaq OFF_EOP_NEW(%rax), %rdi
    leaq 24(%r14), %rsi
    call .Lnorm_str_field
    movq %rax, 40(%r14)
    movq 16(%r14), %rcx
    testq %rcx, %rcx
    jnz .Laet_chk_exact
    movq %r12, %rdi
    movl $TS_OLDTEXT_EMPTY, %esi
    movq 136(%rsp), %rdx
    xorl %ecx, %ecx
    xorl %r8d, %r8d
    call .Lset_eres_err
    jmp .Laet_cleanup
.Laet_chk_exact:
    movq 96(%rsp), %rdi
    movq 64(%rsp), %rsi
    movq 32(%r14), %rdx
    call pm_neon_find_substr@PLT
    testq %rax, %rax
    jns .Laet_prep_next
    movb $1, 114(%rsp)
.Laet_prep_next:
    incq %rbx
    jmp .Laet_prep
.Laet_prep_done:
    movq 96(%rsp), %rax
    movq %rax, 176(%rsp)
    movq 64(%rsp), %rax
    movq %rax, 72(%rsp)
    cmpb $0, 114(%rsp)
    jz .Laet_match_init
    movq 96(%rsp), %rdi
    movq 64(%rsp), %rsi
    leaq 72(%rsp), %rdx
    call .Lnormalize_fuzzy
    movq %rax, 104(%rsp)
    movq %rax, 176(%rsp)
.Laet_match_init:
    xorl %ebx, %ebx
.Laet_match:
    cmpq 152(%rsp), %rbx
    jae .Laet_match_done
    movq %rbx, %rax
    shlq $6, %rax
    leaq (%r13,%rax,1), %r14
    movq 16(%r14), %rsi
    movq %rsi, 80(%rsp)
    movq $0, 160(%rsp)
    movq 32(%r14), %rdi
    movq %rdi, 168(%rsp)
    cmpb $0, 114(%rsp)
    jz .Laet_find_first
    leaq 80(%rsp), %rdx
    call .Lnormalize_fuzzy
    movq %rax, 160(%rsp)
    movq %rax, 168(%rsp)
.Laet_find_first:
    movq 176(%rsp), %rdi
    movq 72(%rsp), %rsi
    movq 168(%rsp), %rdx
    movq 80(%rsp), %rcx
    call pm_neon_find_substr@PLT
    testq %rax, %rax
    jns .Laet_found_one
    movq 160(%rsp), %rdi
    call free@PLT
    movq %r12, %rdi
    movl $TS_NOT_FOUND_EDIT, %esi
    movq %rbx, %rdx
    movq 136(%rsp), %rcx
    xorl %r8d, %r8d
    call .Lset_eres_err
    jmp .Laet_cleanup
.Laet_found_one:
    movq %rax, 128(%rsp)
    movq $1, 120(%rsp)
    movq 80(%rsp), %rcx
    testq %rcx, %rcx
    jz .Laet_occ_done
    addq %rcx, %rax
    movq %rax, 88(%rsp)
.Laet_occ_loop:
    movq 88(%rsp), %r8
    movq 80(%rsp), %rcx
    leaq (%r8,%rcx,1), %r9
    cmpq 72(%rsp), %r9
    ja .Laet_occ_done
    movq 176(%rsp), %rdi
    addq %r8, %rdi
    movq 72(%rsp), %rsi
    subq %r8, %rsi
    movq 168(%rsp), %rdx
    call pm_neon_find_substr@PLT
    testq %rax, %rax
    js .Laet_occ_done
    addq 80(%rsp), %rax
    addq %rax, 88(%rsp)
    incq 120(%rsp)
    jmp .Laet_occ_loop
.Laet_occ_done:
    movq 160(%rsp), %rdi
    call free@PLT
    movq 120(%rsp), %rdx
    cmpq $1, %rdx
    jbe .Laet_save_match
    movq %r12, %rdi
    movl $TS_FOUND_OCC, %esi
    movq 136(%rsp), %rcx
    xorl %r8d, %r8d
    call .Lset_eres_err
    jmp .Laet_cleanup
.Laet_save_match:
    movq 128(%rsp), %rax
    movq 80(%rsp), %rcx
    movq %rax, 0(%r14)
    movq %rcx, 8(%r14)
    incq %rbx
    jmp .Laet_match
.Laet_match_done:
    movq %r13, %rdi
    movq 152(%rsp), %rsi
    movl $64, %edx
    leaq .Lcmp_matched_edit(%rip), %rcx
    call qsort@PLT
    movl $1, %ebx
.Laet_ov_loop:
    cmpq 152(%rsp), %rbx
    jae .Laet_build_out
    leaq -1(%rbx), %rax
    shlq $6, %rax
    leaq (%r13,%rax,1), %rcx
    movq 0(%rcx), %rdx
    addq 8(%rcx), %rdx
    cmpq 64(%rcx), %rdx
    jbe .Laet_ov_next
    movq %r12, %rdi
    movl $TS_EDITS_OVERLAP, %esi
    movq 136(%rsp), %rdx
    xorl %ecx, %ecx
    xorl %r8d, %r8d
    call .Lset_eres_err
    jmp .Laet_cleanup
.Laet_ov_next:
    incq %rbx
    jmp .Laet_ov_loop
.Laet_build_out:
    leaq 16(%rsp), %rdi
    movq 72(%rsp), %rsi
    addq $256, %rsi
    call pm_buf_init@PLT
    xorl %ebx, %ebx
    movq $0, 160(%rsp)
.Laet_apply_loop:
    cmpq 152(%rsp), %rbx
    jae .Laet_apply_tail
    movq %rbx, %rax
    shlq $6, %rax
    leaq (%r13,%rax,1), %r14
    movq 160(%rsp), %rcx
    leaq 16(%rsp), %rdi
    movq 176(%rsp), %rsi
    addq %rcx, %rsi
    movq 0(%r14), %rdx
    subq %rcx, %rdx
    call pm_buf_append@PLT
    leaq 16(%rsp), %rdi
    movq 40(%r14), %rsi
    movq 24(%r14), %rdx
    call pm_buf_append@PLT
    movq 0(%r14), %rax
    addq 8(%r14), %rax
    movq %rax, 160(%rsp)
    incq %rbx
    jmp .Laet_apply_loop
.Laet_apply_tail:
    movq 160(%rsp), %rcx
    leaq 16(%rsp), %rdi
    movq 176(%rsp), %rsi
    addq %rcx, %rsi
    movq 72(%rsp), %rdx
    subq %rcx, %rdx
    call pm_buf_append@PLT
    movq (16 + OFF_BUF_LEN)(%rsp), %rax
    cmpq 72(%rsp), %rax
    jne .Laet_changed
    movq (16 + OFF_BUF_DATA)(%rsp), %rdi
    movq 176(%rsp), %rsi
    movq 72(%rsp), %rdx
    call pm_neon_memeq@PLT
    testl %eax, %eax
    jz .Laet_changed
    movq %r12, %rdi
    movl $TS_NO_CHANGES, %esi
    movq 136(%rsp), %rdx
    xorl %ecx, %ecx
    xorl %r8d, %r8d
    call .Lset_eres_err
    leaq 16(%rsp), %rdi
    call pm_buf_free@PLT
    jmp .Laet_cleanup
.Laet_changed:
    leaq OFF_ERES_PATCH(%r12), %rax
    movq %rax, 0(%rsp)
    leaq OFF_ERES_FIRST(%r12), %rax
    movq %rax, 8(%rsp)
    movq 136(%rsp), %rdi
    movq 176(%rsp), %rsi
    movq 72(%rsp), %rdx
    movq %r13, %rcx
    movq 152(%rsp), %r8
    leaq OFF_ERES_DIFF(%r12), %r9
    call .Lgen_edit_diff_patch
    movzbl 112(%rsp), %eax
    orb 113(%rsp), %al
    jnz .Laet_reencode
    movq (16 + OFF_BUF_DATA)(%rsp), %rax
    movq (16 + OFF_BUF_LEN)(%rsp), %rcx
    movq %rax, OFF_ERES_CONTENT(%r12)
    movq %rcx, OFF_ERES_LEN(%r12)
    jmp .Laet_cleanup
.Laet_reencode:
    leaq 40(%rsp), %rdi
    movq (16 + OFF_BUF_LEN)(%rsp), %rsi
    addq $64, %rsi
    call pm_buf_init@PLT
    cmpb $0, 112(%rsp)
    jz .Laet_re_loop_init
    movl $TS_UTF8_BOM, %edi
    call pm_sp@PLT
    leaq 40(%rsp), %rdi
    movq %rax, %rsi
    movl $3, %edx
    call pm_buf_append@PLT
.Laet_re_loop_init:
    movq (16 + OFF_BUF_DATA)(%rsp), %r14
    movq (16 + OFF_BUF_LEN)(%rsp), %r15
    xorl %ebx, %ebx
.Laet_re_loop:
    cmpq %r15, %rbx
    jae .Laet_re_done
    movzbl (%r14,%rbx,1), %eax
    movl %eax, 160(%rsp)
    cmpb $0, 113(%rsp)
    jz .Laet_re_emit
    cmpl $10, %eax
    jne .Laet_re_emit
    leaq 40(%rsp), %rdi
    movl $13, %esi
    call pm_buf_append_char@PLT
.Laet_re_emit:
    leaq 40(%rsp), %rdi
    movl 160(%rsp), %esi
    call pm_buf_append_char@PLT
    incq %rbx
    jmp .Laet_re_loop
.Laet_re_done:
    movq (40 + OFF_BUF_DATA)(%rsp), %rax
    movq (40 + OFF_BUF_LEN)(%rsp), %rcx
    movq %rax, OFF_ERES_CONTENT(%r12)
    movq %rcx, OFF_ERES_LEN(%r12)
    leaq 16(%rsp), %rdi
    call pm_buf_free@PLT
.Laet_cleanup:
    xorl %ebx, %ebx
.Laet_free_m:
    cmpq 152(%rsp), %rbx
    jae .Laet_free_rest
    movq %rbx, %rax
    shlq $6, %rax
    leaq (%r13,%rax,1), %r14
    movq 32(%r14), %rdi
    call free@PLT
    movq 40(%r14), %rdi
    call free@PLT
    incq %rbx
    jmp .Laet_free_m
.Laet_free_rest:
    movq %r13, %rdi
    call free@PLT
    movq 104(%rsp), %rdi
    call free@PLT
    movq 96(%rsp), %rdi
    call free@PLT
.Laet_ret:
    movq %r12, %rax
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
.size pm_apply_edits_text, .-pm_apply_edits_text

.p2align 4
.Ledit_err_code:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq %rdi, %rbx
    movq %rsi, %r12
    cmpl $SYS_ENOENT, %edx
    jne .Leec_chk_acc
    movl $TS_ENOENT, %edi
    jmp .Leec_ts
.Leec_chk_acc:
    cmpl $SYS_EACCES, %edx
    jne .Leec_strerr
    movl $TS_EACCES, %edi
.Leec_ts:
    call pm_sp@PLT
    jmp .Leec_emit
.Leec_strerr:
    movl %edx, %edi
    call strerror@PLT
.Leec_emit:
    movq %rbx, %rdi
    movl $TS_COULD_NOT_EDIT, %esi
    movq %r12, %rdx
    movq %rax, %rcx
    movl $1, %r8d
    call .Lres_fmt
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_exec_edit
.type pm_exec_edit, @function
.p2align 4
pm_exec_edit:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $600, %rsp
    movq %rdi, %r12
    movq %rsi, 576(%rsp)
    movq %rdx, %r13
    movq %rcx, %r14
    movq %r8, %r15
    movq %r9, 584(%rsp)
    call pm_str_ensure@PLT
    movq %r12, %rdi
    movq 584(%rsp), %rsi
    call .Lchk_aborted
    testl %eax, %eax
    jnz .Lee_ret
    testq %r15, %r15
    jnz .Lee_has_edits
    movq %r12, %rdi
    movl $TS_EDITS_EMPTY, %esi
    call .Lts_err
    jmp .Lee_ret
.Lee_has_edits:
    movq 576(%rsp), %rdi
    movq %r13, %rsi
    movq %rsp, %rdx
    movl $512, %ecx
    call .Lresolve_path
    movq %rsp, %rdi
    movl $(SYS_R_OK | SYS_W_OK), %esi
    call access@PLT
    testl %eax, %eax
    jz .Lee_read
    call __errno_location@PLT
    movl (%rax), %edx
    movq %r12, %rdi
    movq %r13, %rsi
    call .Ledit_err_code
    jmp .Lee_ret
.Lee_read:
    movq $0, 560(%rsp)
    movl $0, 568(%rsp)
    movq %rsp, %rdi
    leaq 560(%rsp), %rsi
    leaq 568(%rsp), %rdx
    call .Lread_whole_file
    movq %rax, %rbx
    testq %rbx, %rbx
    jnz .Lee_apply
    movq %r12, %rdi
    movq %r13, %rsi
    movl 568(%rsp), %edx
    call .Ledit_err_code
    jmp .Lee_ret
.Lee_apply:
    leaq 512(%rsp), %rdi
    movq %rbx, %rsi
    movq 560(%rsp), %rdx
    movq %r14, %rcx
    movq %r15, %r8
    movq %r13, %r9
    call pm_apply_edits_text@PLT
    movq %rbx, %rdi
    call free@PLT
    movq (512 + OFF_ERES_ERR)(%rsp), %rsi
    testq %rsi, %rsi
    jnz .Lee_ap_err
    movq %r12, %rdi
    movq 584(%rsp), %rsi
    call .Lchk_aborted
    testl %eax, %eax
    jnz .Lee_ap_free
    movq %rsp, %rdi
    movl $(SYS_O_WRONLY | SYS_O_TRUNC), %esi
    movq (512 + OFF_ERES_CONTENT)(%rsp), %rdx
    movq (512 + OFF_ERES_LEN)(%rsp), %rcx
    leaq 568(%rsp), %r8
    call .Lwrite_whole_file
    testl %eax, %eax
    jz .Lee_ok
    movq %r12, %rdi
    movq %r13, %rsi
    movl 568(%rsp), %edx
    call .Ledit_err_code
    jmp .Lee_ap_free
.Lee_ap_err:
    movq %r12, %rdi
    call pm_tool_result_err@PLT
.Lee_ap_free:
    leaq 512(%rsp), %rdi
    call pm_edit_apply_result_free@PLT
    jmp .Lee_ret
.Lee_ok:
    movq %r12, %rdi
    movl $TS_EDIT_OK, %esi
    movq %r15, %rdx
    movq %r13, %rcx
    xorl %r8d, %r8d
    call .Lres_fmt
    movq (512 + OFF_ERES_DIFF)(%rsp), %rax
    movq %rax, OFF_TRES_DIFF(%r12)
    movq (512 + OFF_ERES_PATCH)(%rsp), %rax
    movq %rax, OFF_TRES_PATCH(%r12)
    movl (512 + OFF_ERES_FIRST)(%rsp), %eax
    movl %eax, OFF_TRES_FIRST_LINE(%r12)
    movq $0, (512 + OFF_ERES_DIFF)(%rsp)
    movq $0, (512 + OFF_ERES_PATCH)(%rsp)
    jmp .Lee_ap_free
.Lee_ret:
    movq %r12, %rax
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
.size pm_exec_edit, .-pm_exec_edit

.p2align 4
.Lfinalize_truncated_list:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $152, %rsp
    movq %rdi, %r12
    movq %rsi, %rbx
    movl %edx, %r13d
    movq %rcx, 128(%rsp)
    movl %r8d, 136(%rsp)
    movl %r9d, 140(%rsp)
    cmpq $0, 16(%rbp)
    jnz .Lftl_nonempty
    movq %rbx, %rdi
    call pm_buf_free@PLT
    movl 24(%rbp), %edi
    call pm_sp@PLT
    movq %rax, %r14
    movq %r14, %rdi
    call strlen@PLT
    movq %r12, %rdi
    movq %r14, %rsi
    movq %rax, %rdx
    call pm_tool_result_ok@PLT
    jmp .Lftl_ret
.Lftl_nonempty:
    movq %rsp, %rdi
    movq OFF_BUF_DATA(%rbx), %rsi
    movq OFF_BUF_LEN(%rbx), %rdx
    movq $-1, %rcx
    movl $PM_DEFAULT_MAX_BYTES_V, %r8d
    call pm_truncate_head@PLT
    movq %rbx, %rdi
    call pm_buf_free@PLT
    leaq 80(%rsp), %rdi
    movq OFF_TR_LEN(%rsp), %rsi
    addq $160, %rsi
    call pm_buf_init@PLT
    leaq 80(%rsp), %rdi
    movq OFF_TR_CONTENT(%rsp), %rsi
    movq OFF_TR_LEN(%rsp), %rdx
    call pm_buf_append@PLT
    movzbl OFF_TR_TRUNCATED(%rsp), %eax
    orl %r13d, %eax
    orl 140(%rsp), %eax
    jz .Lftl_done
    leaq 80(%rsp), %rdi
    movl $TS_NL_NL_LB, %esi
    call pm_bcs@PLT
    movl $0, 144(%rsp)
    testl %r13d, %r13d
    jz .Lftl_chk_tr
    movl 136(%rsp), %edi
    call pm_sp@PLT
    leaq 80(%rsp), %rdi
    movl $TS_LIM_REACHED, %esi
    movq 128(%rsp), %rdx
    movq %rax, %rcx
    call .Lbuf_fmt
    movl $1, 144(%rsp)
.Lftl_chk_tr:
    cmpb $0, OFF_TR_TRUNCATED(%rsp)
    jz .Lftl_chk_lt
    movl $PM_DEFAULT_MAX_BYTES_V, %edi
    leaq 104(%rsp), %rsi
    movl $24, %edx
    call pm_format_size@PLT
    leaq 80(%rsp), %rdi
    movl 144(%rsp), %esi
    call .Lsep_dot
    leaq 80(%rsp), %rdi
    movl $TS_SZ_LIM, %esi
    leaq 104(%rsp), %rdx
    call .Lbuf_fmt
    movl $1, 144(%rsp)
.Lftl_chk_lt:
    cmpl $0, 140(%rsp)
    jz .Lftl_close
    leaq 80(%rsp), %rdi
    movl 144(%rsp), %esi
    call .Lsep_dot
    leaq 80(%rsp), %rdi
    movl $TS_SOME_TRUNC, %esi
    movl $PM_GREP_MAX_LINE_CHARS_V, %edx
    call .Lbuf_fmt
.Lftl_close:
    leaq 80(%rsp), %rdi
    movl $93, %esi
    call pm_buf_append_char@PLT
.Lftl_done:
    movq %rsp, %rdi
    call pm_trunc_free@PLT
    movq %r12, %rdi
    leaq 80(%rsp), %rsi
    call .Lok_from_buf
.Lftl_ret:
    movq %r12, %rax
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lprep_path_stat:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $24, %rsp
    movq %rdi, %r12
    movq %rsi, %r13
    movq %rdx, %r14
    movq %rcx, %r15
    movq %r8, %rbx
    movq %r9, 0(%rsp)
    call pm_str_ensure@PLT
    movq %r12, %rdi
    movq %r15, %rsi
    call .Lchk_aborted
    testl %eax, %eax
    jnz .Lpps_fail
    movq %r14, %rdi
    movl $TS_DOT, %esi
    call .Lstr_or_ts
    movq %r13, %rdi
    movq %rax, %rsi
    movq %rbx, %rdx
    movl $512, %ecx
    call .Lresolve_path
    movq %rbx, %rdi
    movq 0(%rsp), %rsi
    call stat@PLT
    testl %eax, %eax
    jz .Lpps_ok
    movq %r12, %rdi
    movl $TS_PATH_NOT_FOUND, %esi
    movq %rbx, %rdx
    xorl %ecx, %ecx
    movl $1, %r8d
    call .Lres_fmt
.Lpps_fail:
    xorl %eax, %eax
    jmp .Lpps_ret
.Lpps_ok:
    movl $1, %eax
.Lpps_ret:
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lcmp_str_ci:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq (%rdi), %rbx
    movq (%rsi), %r12
    movq %rbx, %rdi
    movq %r12, %rsi
    call strcasecmp@PLT
    testl %eax, %eax
    jnz .Lcsci_ret
    movq %rbx, %rdi
    movq %r12, %rsi
    call strcmp@PLT
.Lcsci_ret:
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_exec_ls
.type pm_exec_ls, @function
.p2align 4
pm_exec_ls:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $1480, %rsp
    movq %rdi, %r12
    movq %rcx, 1464(%rsp)
    movq %r8, %rcx
    leaq 16(%rsp), %r8
    leaq 1296(%rsp), %r9
    call .Lprep_path_stat
    testl %eax, %eax
    jz .Lls_ret
    movl (1296 + OFF_STAT_MODE)(%rsp), %eax
    andl $SYS_S_IFMT, %eax
    cmpl $SYS_S_IFDIR, %eax
    je .Lls_open
    movq %r12, %rdi
    movl $TS_NOT_A_DIR, %esi
    leaq 16(%rsp), %rdx
    xorl %ecx, %ecx
    movl $1, %r8d
    call .Lres_fmt
    jmp .Lls_ret
.Lls_open:
    leaq 16(%rsp), %rdi
    call opendir@PLT
    movq %rax, %rbx
    testq %rbx, %rbx
    jnz .Lls_got_dir
    movq %r12, %rdi
    movl $TS_CANT_READ_DIR, %esi
    xorl %edx, %edx
    xorl %ecx, %ecx
    call .Lerr_errno
    jmp .Lls_ret
.Lls_got_dir:
    cmpq $0, 1464(%rsp)
    jnz .Lls_eff_ok
    movq $PM_LS_DEFAULT_LIMIT_V, 1464(%rsp)
.Lls_eff_ok:
    movq $64, 1472(%rsp)
    xorl %r14d, %r14d
    movl $512, %edi
    call malloc@PLT
    movq %rax, %r13
.Lls_rd_loop:
    movq %rbx, %rdi
    call readdir@PLT
    movq %rax, %r15
    testq %r15, %r15
    jz .Lls_rd_done
    leaq OFF_DIRENT_NAME(%r15), %rax
    movzbl (%rax), %ecx
    cmpl $46, %ecx
    jne .Lls_keep
    movzbl 1(%rax), %edx
    testl %edx, %edx
    jz .Lls_rd_loop
    cmpl $46, %edx
    jne .Lls_keep
    cmpb $0, 2(%rax)
    je .Lls_rd_loop
.Lls_keep:
    cmpq 1472(%rsp), %r14
    jne .Lls_grow_ok
    shlq $1, 1472(%rsp)
    movq %r13, %rdi
    movq 1472(%rsp), %rsi
    shlq $3, %rsi
    call realloc@PLT
    movq %rax, %r13
.Lls_grow_ok:
    leaq 528(%rsp), %rdi
    movl $768, %esi
    movl $TS_PCT_S_SL_S, %edx
    leaq 16(%rsp), %rcx
    leaq OFF_DIRENT_NAME(%r15), %r8
    xorl %r9d, %r9d
    call .Lts_snpr3
    movq %r15, %rdi
    leaq 528(%rsp), %rsi
    xorl %edx, %edx
    call .Lis_dir_entry
    movl $TS_EMPTY, %edi
    movl $TS_SLASH, %ecx
    cmpl $1, %eax
    cmovel %ecx, %edi
    call pm_sp@PLT
    movl $TS_PCT_SS, %edi
    leaq OFF_DIRENT_NAME(%r15), %rsi
    movq %rax, %rdx
    xorl %ecx, %ecx
    call .Lfmtdup3
    movq %rax, (%r13,%r14,8)
    incq %r14
    jmp .Lls_rd_loop
.Lls_rd_done:
    movq %rbx, %rdi
    call closedir@PLT
    movq %r13, %rdi
    movq %r14, %rsi
    movl $8, %edx
    leaq .Lcmp_str_ci(%rip), %rcx
    call qsort@PLT
    leaq 1440(%rsp), %rdi
    movl $1024, %esi
    call pm_buf_init@PLT
    xorl %r15d, %r15d
.Lls_emit:
    cmpq %r14, %r15
    jae .Lls_emit_done
    movq (%r13,%r15,8), %rbx
    cmpq 1464(%rsp), %r15
    jae .Lls_free_nm
    testq %r15, %r15
    jz .Lls_no_nl
    leaq 1440(%rsp), %rdi
    movl $10, %esi
    call pm_buf_append_char@PLT
.Lls_no_nl:
    leaq 1440(%rsp), %rdi
    movq %rbx, %rsi
    call pm_buf_append_cstr@PLT
.Lls_free_nm:
    movq %rbx, %rdi
    call free@PLT
    incq %r15
    jmp .Lls_emit
.Lls_emit_done:
    movq %r13, %rdi
    call free@PLT
    movq %r14, 0(%rsp)
    movq $TS_EMPTY_DIR, 8(%rsp)
    movq %r12, %rdi
    leaq 1440(%rsp), %rsi
    cmpq 1464(%rsp), %r14
    seta %dl
    movzbl %dl, %edx
    movq 1464(%rsp), %rcx
    movl $TS_ENTRIES, %r8d
    xorl %r9d, %r9d
    call .Lfinalize_truncated_list
.Lls_ret:
    movq %r12, %rax
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
.size pm_exec_ls, .-pm_exec_ls

.p2align 4
.Lglob_match:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $776, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movl %edx, 768(%rsp)
    xorl %eax, %eax
    movl $SYS_FNM_CASEFOLD, %ecx
    testl %edx, %edx
    cmovnel %ecx, %eax
    movl %eax, 772(%rsp)
    cmpb $42, 0(%rbx)
    jne .Lgm_chk_mid
    cmpb $42, 1(%rbx)
    jne .Lgm_chk_mid
    cmpb $47, 2(%rbx)
    jne .Lgm_chk_mid
    movq %r12, %r13
.Lgm_lead_loop:
    testq %r13, %r13
    jz .Lgm_ret0
    leaq 3(%rbx), %rdi
    movq %r13, %rsi
    movl 768(%rsp), %edx
    call .Lglob_match
    testl %eax, %eax
    jnz .Lgm_ret1
    movq %r13, %rdi
    movl $47, %esi
    call strchr@PLT
    testq %rax, %rax
    jz .Lgm_ret0
    leaq 1(%rax), %r13
    jmp .Lgm_lead_loop
.Lgm_chk_mid:
    movq %rbx, %rdi
    movl $TS_MID_GLOB, %esi
    call pm_sstrstr@PLT
    movq %rax, %r13
    testq %r13, %r13
    jz .Lgm_fnm
    movq %r13, %r15
    subq %rbx, %r15
    cmpq $256, %r15
    jae .Lgm_fnm
    movq %rsp, %rdi
    movq %rbx, %rsi
    movq %r15, %rdx
    call memcpy@PLT
    movb $0, (%rsp,%r15,1)
    movq %r12, %rdi
    movl $47, %esi
    call strchr@PLT
    movq %rax, %r14
.Lgm_mid_loop:
    testq %r14, %r14
    jz .Lgm_fnm
    movq %r14, %r15
    subq %r12, %r15
    cmpq $512, %r15
    jae .Lgm_mid_next
    leaq 256(%rsp), %rdi
    movq %r12, %rsi
    movq %r15, %rdx
    call memcpy@PLT
    movb $0, 256(%rsp,%r15,1)
    movq %rsp, %rdi
    leaq 256(%rsp), %rsi
    movl 772(%rsp), %edx
    call fnmatch@PLT
    testl %eax, %eax
    jnz .Lgm_mid_next
    leaq 1(%r13), %rdi
    leaq 1(%r14), %rsi
    movl 768(%rsp), %edx
    call .Lglob_match
    testl %eax, %eax
    jnz .Lgm_ret1
.Lgm_mid_next:
    leaq 1(%r14), %rdi
    movl $47, %esi
    call strchr@PLT
    movq %rax, %r14
    jmp .Lgm_mid_loop
.Lgm_fnm:
    movq %rbx, %rdi
    movq %r12, %rsi
    movl 772(%rsp), %edx
    call fnmatch@PLT
    testl %eax, %eax
    sete %al
    movzbl %al, %eax
    jmp .Lgm_ret
.Lgm_ret1:
    movl $1, %eax
    jmp .Lgm_ret
.Lgm_ret0:
    xorl %eax, %eax
.Lgm_ret:
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lwalk_tree:
    testq %rdx, %rdx
    jz .Lwt_chk_stop0
    cmpb $0, (%rdx)
    jne .Lwt_early
.Lwt_chk_stop0:
    cmpb $0, (%rcx)
    jz .Lwt_enter
.Lwt_early:
    ret
.Lwt_enter:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $1336, %rsp
    movq %rdi, %rbx
    movq %rsi, 1280(%rsp)
    movq %rdx, 1288(%rsp)
    movq %rcx, 1296(%rsp)
    movq %r8, 1304(%rsp)
    movq %r9, 1312(%rsp)
    movq %rsp, %rdi
    movl $768, %esi
    movq %rbx, %rdx
    movq 1280(%rsp), %r8
    movzbl (%r8), %ecx
    call .Ljoin_opt_slash
    movq %rsp, %rdi
    call opendir@PLT
    movq %rax, %r12
    testq %r12, %r12
    jz .Lwt_ret
.Lwt_loop:
    movq %r12, %rdi
    call readdir@PLT
    movq %rax, %r13
    testq %r13, %r13
    jz .Lwt_close
    movq 1288(%rsp), %rax
    testq %rax, %rax
    jz .Lwt_chk_stop1
    cmpb $0, (%rax)
    jne .Lwt_close
.Lwt_chk_stop1:
    movq 1296(%rsp), %rax
    cmpb $0, (%rax)
    jne .Lwt_close
    leaq OFF_DIRENT_NAME(%r13), %r14
    movq %r14, %rdi
    movl $TS_SKIP_DIRS, %esi
    call pm_cstr_table_match@PLT
    testl %eax, %eax
    jns .Lwt_loop
    leaq 768(%rsp), %rdi
    movl $512, %esi
    movq 1280(%rsp), %rdx
    movzbl (%rdx), %ecx
    movq %r14, %r8
    call .Ljoin_opt_slash
    movq %rsp, %rdi
    movl $768, %esi
    movl $TS_PCT_S_SL_S, %edx
    movq %rbx, %rcx
    leaq 768(%rsp), %r8
    xorl %r9d, %r9d
    call .Lts_snpr3
    movq %r13, %rdi
    movq %rsp, %rsi
    movl $1, %edx
    call .Lis_dir_entry
    testl %eax, %eax
    js .Lwt_loop
    movl %eax, %r15d
    movq %rsp, %rdi
    leaq 768(%rsp), %rsi
    movq %r14, %rdx
    movl %r15d, %ecx
    movq 1312(%rsp), %r8
    call *1304(%rsp)
    testl %r15d, %r15d
    jz .Lwt_loop
    movq %rbx, %rdi
    leaq 768(%rsp), %rsi
    movq 1288(%rsp), %rdx
    movq 1296(%rsp), %rcx
    movq 1304(%rsp), %r8
    movq 1312(%rsp), %r9
    call .Lwalk_tree
    jmp .Lwt_loop
.Lwt_close:
    movq %r12, %rdi
    call closedir@PLT
.Lwt_ret:
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lon_find_entry:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rsi, %rbx
    movl %ecx, %r12d
    movq %r8, %r13
    cmpb $0, 8(%r13)
    cmoveq %rdx, %rsi
    movq 0(%r13), %rdi
    movzbl 9(%r13), %edx
    call .Lglob_match
    testl %eax, %eax
    jz .Lofe_ret
    movq 24(%r13), %rax
    cmpq 16(%r13), %rax
    jb .Lofe_add
    movb $1, 10(%r13)
    jmp .Lofe_ret
.Lofe_add:
    leaq 1(%rax), %rcx
    movq %rcx, 24(%r13)
    testq %rax, %rax
    jz .Lofe_app
    leaq 32(%r13), %rdi
    movl $10, %esi
    call pm_buf_append_char@PLT
.Lofe_app:
    leaq 32(%r13), %rdi
    movq %rbx, %rsi
    call pm_buf_append_cstr@PLT
    testl %r12d, %r12d
    jz .Lofe_ret
    leaq 32(%r13), %rdi
    movl $47, %esi
    call pm_buf_append_char@PLT
.Lofe_ret:
    leaq -24(%rbp), %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_exec_find
.type pm_exec_find, @function
.p2align 4
pm_exec_find:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $744, %rsp
    movq %rdi, %r12
    movq %rdx, %rbx
    movq %r8, 736(%rsp)
    movq %r9, 728(%rsp)
    movq %rcx, %rdx
    movq %r9, %rcx
    leaq 16(%rsp), %r8
    leaq 528(%rsp), %r9
    call .Lprep_path_stat
    testl %eax, %eax
    jz .Lef_ret
    testq %rbx, %rbx
    jnz .Lef_strip
    movl $TS_STAR, %edi
    call pm_sp@PLT
    movq %rax, %rbx
.Lef_strip:
    cmpb $46, 0(%rbx)
    jne .Lef_chk_case
    cmpb $47, 1(%rbx)
    jne .Lef_chk_case
    addq $2, %rbx
    jmp .Lef_strip
.Lef_chk_case:
    movl $1, %r13d
    movq %rbx, %rax
.Lef_case_loop:
    movzbl (%rax), %ecx
    incq %rax
    testl %ecx, %ecx
    jz .Lef_ctx_init
    subl $65, %ecx
    cmpl $25, %ecx
    ja .Lef_case_loop
    xorl %r13d, %r13d
.Lef_ctx_init:
    leaq 672(%rsp), %rdi
    movl $56, %esi
    call pm_zero@PLT
    movq %rbx, 672(%rsp)
    movq %rbx, %rdi
    movl $47, %esi
    call strchr@PLT
    testq %rax, %rax
    setne %al
    movb %al, 680(%rsp)
    movb %r13b, 681(%rsp)
    movq 736(%rsp), %rax
    testq %rax, %rax
    jnz .Lef_lim_ok
    movl $PM_FIND_DEFAULT_LIMIT_V, %eax
.Lef_lim_ok:
    movq %rax, 688(%rsp)
    leaq 704(%rsp), %rdi
    movl $2048, %esi
    call pm_buf_init@PLT
    movl $TS_EMPTY, %edi
    call pm_sp@PLT
    leaq 16(%rsp), %rdi
    movq %rax, %rsi
    movq 728(%rsp), %rdx
    leaq 682(%rsp), %rcx
    leaq .Lon_find_entry(%rip), %r8
    leaq 672(%rsp), %r9
    call .Lwalk_tree
    movq %r12, %rdi
    movq 728(%rsp), %rsi
    call .Lchk_aborted
    testl %eax, %eax
    jz .Lef_fin
    leaq 704(%rsp), %rdi
    call pm_buf_free@PLT
    jmp .Lef_ret
.Lef_fin:
    movq 696(%rsp), %rax
    movq %rax, 0(%rsp)
    movq $TS_NO_FILES, 8(%rsp)
    movq %r12, %rdi
    leaq 704(%rsp), %rsi
    movzbl 682(%rsp), %edx
    movq 688(%rsp), %rcx
    movl $TS_RESULTS, %r8d
    xorl %r9d, %r9d
    call .Lfinalize_truncated_list
.Lef_ret:
    movq %r12, %rax
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
.size pm_exec_find, .-pm_exec_find

.p2align 4
.Lline_matches_grep:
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
    cmpb $0, GCTX_LITERAL(%rbx)
    jz .Llmg_slow
    cmpb $0, GCTX_ICASE(%rbx)
    jnz .Llmg_slow
    movq %r12, %rdi
    movq %r13, %rsi
    movq GCTX_PAT(%rbx), %rdx
    movq GCTX_PAT_LEN(%rbx), %rcx
    call pm_neon_find_substr@PLT
    testq %rax, %rax
    setns %al
    movzbl %al, %eax
    jmp .Llmg_ret
.Llmg_slow:
    leaq 1(%r13), %rdi
    call malloc@PLT
    movq %rax, %r14
    cmpb $0, GCTX_LITERAL(%rbx)
    jz .Llmg_regex
    movq %r14, %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    call pm_neon_to_lower@PLT
    movq %r14, %rdi
    movq %r13, %rsi
    movq GCTX_PAT_LOW(%rbx), %rdx
    movq GCTX_PAT_LEN(%rbx), %rcx
    call pm_neon_find_substr@PLT
    testq %rax, %rax
    setns %al
    movzbl %al, %r15d
    jmp .Llmg_free
.Llmg_regex:
    movq %r14, %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    call memcpy@PLT
    movb $0, (%r14,%r13,1)
    leaq GCTX_REGEX(%rbx), %rdi
    movq %r14, %rsi
    xorl %edx, %edx
    xorl %ecx, %ecx
    xorl %r8d, %r8d
    call regexec@PLT
    testl %eax, %eax
    sete %al
    movzbl %al, %r15d
.Llmg_free:
    movq %r14, %rdi
    call free@PLT
    movl %r15d, %eax
.Llmg_ret:
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lgrep_file:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $120, %rsp
    movq %rdi, %rbx
    movq %rdx, 80(%rsp)
    movq GCTX_SIG(%rbx), %rax
    testq %rax, %rax
    jz .Lgf_chk_lh
    cmpb $0, (%rax)
    jne .Lgf_ret
.Lgf_chk_lh:
    cmpb $0, GCTX_LIM_HIT(%rbx)
    jne .Lgf_ret
    movq $0, 16(%rsp)
    movq %rsi, %rdi
    leaq 16(%rsp), %rsi
    xorl %edx, %edx
    call .Lread_whole_file
    movq %rax, 88(%rsp)
    testq %rax, %rax
    jz .Lgf_ret
    movq 16(%rsp), %r12
    testq %r12, %r12
    jz .Lgf_free_data
    movl $4096, %esi
    cmpq %rsi, %r12
    cmovbq %r12, %rsi
    movq 88(%rsp), %rdi
    xorl %edx, %edx
    call pm_neon_memchr@PLT
    testq %rax, %rax
    jnz .Lgf_free_data
    cmpb $0, GCTX_LITERAL(%rbx)
    jz .Lgf_split
    cmpb $0, GCTX_ICASE(%rbx)
    jnz .Lgf_split
    cmpb $0, GCTX_METAL(%rbx)
    jz .Lgf_neon_pre
    cmpq $0x400000, %r12
    jb .Lgf_neon_pre
    call pm_metal_is_available@PLT
    testb %al, %al
    jz .Lgf_neon_pre
    movq $0, 40(%rsp)
    movq $1, 0(%rsp)
    leaq 40(%rsp), %rax
    movq %rax, 8(%rsp)
    movq 88(%rsp), %rdi
    movq %r12, %rsi
    movq GCTX_PAT(%rbx), %rdx
    movq GCTX_PAT_LEN(%rbx), %rcx
    xorl %r8d, %r8d
    leaq 32(%rsp), %r9
    call pm_metal_grep_scan@PLT
    testl %eax, %eax
    jnz .Lgf_split
    cmpq $0, 40(%rsp)
    jz .Lgf_free_data
    jmp .Lgf_split
.Lgf_neon_pre:
    movq 88(%rsp), %rdi
    movq %r12, %rsi
    movq GCTX_PAT(%rbx), %rdx
    movq GCTX_PAT_LEN(%rbx), %rcx
    call pm_neon_find_substr@PLT
    testq %rax, %rax
    js .Lgf_free_data
.Lgf_split:
    movq $0, 24(%rsp)
    movq 88(%rsp), %rdi
    movq %r12, %rsi
    leaq 24(%rsp), %rdx
    call .Lsplit_lines
    movq %rax, %r14
    movq 24(%rsp), %r12
    movq %r12, %rdi
    movl $1, %esi
    call calloc@PLT
    movq %rax, %r15
    xorl %r13d, %r13d
.Lgf_scan_loop:
    cmpq %r12, %r13
    jae .Lgf_emit_init
    movq %r13, %rax
    shlq $4, %rax
    movq 0(%r14,%rax,1), %rsi
    movq 8(%r14,%rax,1), %rdx
    testq %rdx, %rdx
    jz .Lgf_scan_call
    cmpb $13, -1(%rsi,%rdx,1)
    jne .Lgf_scan_call
    decq %rdx
.Lgf_scan_call:
    movq %rbx, %rdi
    call .Lline_matches_grep
    testl %eax, %eax
    jz .Lgf_scan_next
    movb $1, (%r15,%r13,1)
.Lgf_scan_next:
    incq %r13
    jmp .Lgf_scan_loop
.Lgf_emit_init:
    xorl %r13d, %r13d
.Lgf_emit_outer:
    cmpq %r12, %r13
    jae .Lgf_free_all
    testb $1, (%r15,%r13,1)
    jz .Lgf_emit_onext
    movq GCTX_MATCHES(%rbx), %rax
    cmpq GCTX_LIMIT(%rbx), %rax
    jb .Lgf_count_hit
    movb $1, GCTX_LIM_HIT(%rbx)
    jmp .Lgf_free_all
.Lgf_count_hit:
    incq %rax
    movq %rax, GCTX_MATCHES(%rbx)
    movq GCTX_CONTEXT(%rbx), %rcx
    xorl %edx, %edx
    cmpq %rcx, %r13
    jbe .Lgf_lo_ok
    movq %r13, %rdx
    subq %rcx, %rdx
.Lgf_lo_ok:
    leaq (%r13,%rcx,1), %rax
    leaq -1(%r12), %rcx
    cmpq %r12, %rax
    cmovaeq %rcx, %rax
    movq %rax, 48(%rsp)
    movq %rdx, 56(%rsp)
.Lgf_ctx_loop:
    movq 56(%rsp), %rax
    cmpq 48(%rsp), %rax
    ja .Lgf_emit_onext
    movzbl (%r15,%rax,1), %ecx
    testl $2, %ecx
    jnz .Lgf_ctx_next
    movl %ecx, %edx
    orl $2, %edx
    movb %dl, (%r15,%rax,1)
    movl $45, %edx
    movl $58, %esi
    testl $1, %ecx
    cmovnel %esi, %edx
    movl %edx, 112(%rsp)
    movq %rax, %rcx
    shlq $4, %rcx
    movq 0(%r14,%rcx,1), %rsi
    movq 8(%r14,%rcx,1), %rdx
    testq %rdx, %rdx
    jz .Lgf_ll_ok
    cmpb $13, -1(%rsi,%rdx,1)
    jne .Lgf_ll_ok
    decq %rdx
.Lgf_ll_ok:
    movq %rsi, 64(%rsp)
    movq %rdx, 72(%rsp)
    movl $TS_EMPTY, %edi
    movl $TS_NL, %ecx
    cmpq $0, (GCTX_OUT + OFF_BUF_LEN)(%rbx)
    cmovnel %ecx, %edi
    call pm_sp@PLT
    movl 112(%rsp), %r8d
    movq %r8, 0(%rsp)
    leaq GCTX_OUT(%rbx), %rdi
    movl $TS_GREP_PFX, %esi
    movq %rax, %rdx
    movq 80(%rsp), %rcx
    movq 56(%rsp), %r9
    incq %r9
    call .Lbuf_fmt
    movq 64(%rsp), %rdi
    movq 72(%rsp), %rsi
    cmpq $PM_GREP_MAX_LINE_CHARS_V, %rsi
    ja .Lgf_trunc_line
    movq %rsi, %rdx
    movq %rdi, %rsi
    leaq GCTX_OUT(%rbx), %rdi
    call pm_buf_append@PLT
    jmp .Lgf_ctx_next
.Lgf_trunc_line:
    movl $PM_GREP_MAX_LINE_CHARS_V, %edx
    leaq GCTX_ANY_TR(%rbx), %rcx
    call pm_truncate_line@PLT
    movq %rax, 96(%rsp)
    leaq GCTX_OUT(%rbx), %rdi
    movq %rax, %rsi
    call pm_buf_append_cstr@PLT
    movq 96(%rsp), %rdi
    call free@PLT
.Lgf_ctx_next:
    incq 56(%rsp)
    jmp .Lgf_ctx_loop
.Lgf_emit_onext:
    incq %r13
    jmp .Lgf_emit_outer
.Lgf_free_all:
    movq %r15, %rdi
    call free@PLT
    movq %r14, %rdi
    call free@PLT
.Lgf_free_data:
    movq 88(%rsp), %rdi
    call free@PLT
.Lgf_ret:
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lon_grep_entry:
    testl %ecx, %ecx
    jnz .Loge_early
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
    movq %r8, %r14
    movq GCTX_GLOB(%r14), %r15
    testq %r15, %r15
    jz .Loge_run
    cmpb $0, (%r15)
    jz .Loge_run
    movq %r15, %rdi
    movl $47, %esi
    call strchr@PLT
    movq %r13, %rsi
    testq %rax, %rax
    cmovneq %r12, %rsi
    movq %r15, %rdi
    xorl %edx, %edx
    call .Lglob_match
    testl %eax, %eax
    jz .Loge_done
.Loge_run:
    movq %r14, %rdi
    movq %rbx, %rsi
    movq %r12, %rdx
    call .Lgrep_file
.Loge_done:
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
.Loge_early:
    ret

.globl pm_exec_grep
.type pm_exec_grep, @function
.p2align 4
pm_exec_grep:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $856, %rsp
    movq %rdi, %r12
    movq %rdx, %r13
    movq %r8, 832(%rsp)
    movb %r9b, 848(%rsp)
    movzbl 16(%rbp), %eax
    movb %al, 849(%rsp)
    movq 24(%rbp), %r14
    movq 32(%rbp), %r15
    movzbl 40(%rbp), %eax
    movb %al, 850(%rsp)
    movq 48(%rbp), %rax
    movq %rax, 840(%rsp)
    movq %rcx, %rdx
    movq %rax, %rcx
    leaq 16(%rsp), %r8
    leaq 528(%rsp), %r9
    call .Lprep_path_stat
    testl %eax, %eax
    jz .Leg_ret
    leaq 672(%rsp), %rbx
    movq %rbx, %rdi
    movl $SZ_GCTX, %esi
    call pm_zero@PLT
    testq %r13, %r13
    jnz .Leg_pat_ok
    movl $TS_EMPTY, %edi
    call pm_sp@PLT
    movq %rax, %r13
.Leg_pat_ok:
    movq %r13, GCTX_PAT(%rbx)
    movq %r13, %rdi
    call strlen@PLT
    movq %rax, GCTX_PAT_LEN(%rbx)
    movq 832(%rsp), %rax
    movq %rax, GCTX_GLOB(%rbx)
    movzbl 848(%rsp), %eax
    movb %al, GCTX_ICASE(%rbx)
    movl $TS_REGEX_META, %edi
    call pm_sp@PLT
    movq %r13, %rdi
    movq %rax, %rsi
    call strpbrk@PLT
    testq %rax, %rax
    sete %al
    cmpb $0, 849(%rsp)
    setne %cl
    orb %cl, %al
    movb %al, GCTX_LITERAL(%rbx)
    movq %r14, GCTX_CONTEXT(%rbx)
    testq %r15, %r15
    jnz .Leg_lim_ok
    movl $PM_GREP_DEFAULT_LIMIT_V, %r15d
.Leg_lim_ok:
    movq %r15, GCTX_LIMIT(%rbx)
    movzbl 850(%rsp), %eax
    movb %al, GCTX_METAL(%rbx)
    movq 840(%rsp), %rax
    movq %rax, GCTX_SIG(%rbx)
    leaq GCTX_OUT(%rbx), %rdi
    movl $4096, %esi
    call pm_buf_init@PLT
    cmpb $0, GCTX_LITERAL(%rbx)
    jz .Leg_comp_re
    cmpb $0, GCTX_ICASE(%rbx)
    jz .Leg_run
    movq GCTX_PAT_LEN(%rbx), %r14
    leaq 1(%r14), %rdi
    call malloc@PLT
    movq %rax, GCTX_PAT_LOW(%rbx)
    movq %rax, %rdi
    movq %r13, %rsi
    movq %r14, %rdx
    call pm_neon_to_lower@PLT
    movq GCTX_PAT_LOW(%rbx), %rax
    movb $0, (%rax,%r14,1)
    jmp .Leg_run
.Leg_comp_re:
    movl $(SYS_REG_EXTENDED | SYS_REG_NOSUB), %edx
    cmpb $0, GCTX_ICASE(%rbx)
    jz .Leg_do_re
    orl $SYS_REG_ICASE, %edx
.Leg_do_re:
    leaq GCTX_REGEX(%rbx), %rdi
    movq %r13, %rsi
    call regcomp@PLT
    testl %eax, %eax
    jz .Leg_re_ok
    leaq GCTX_OUT(%rbx), %rdi
    call pm_buf_free@PLT
    movq %r12, %rdi
    movl $TS_INV_REGEX, %esi
    call .Lts_err
    jmp .Leg_ret
.Leg_re_ok:
    movb $1, GCTX_HAS_RE(%rbx)
.Leg_run:
    movl (528 + OFF_STAT_MODE)(%rsp), %eax
    andl $SYS_S_IFMT, %eax
    cmpl $SYS_S_IFDIR, %eax
    jne .Leg_single
    movl $TS_EMPTY, %edi
    call pm_sp@PLT
    leaq 16(%rsp), %rdi
    movq %rax, %rsi
    movq 840(%rsp), %rdx
    leaq GCTX_LIM_HIT(%rbx), %rcx
    leaq .Lon_grep_entry(%rip), %r8
    movq %rbx, %r9
    call .Lwalk_tree
    jmp .Leg_after_run
.Leg_single:
    leaq 16(%rsp), %rdi
    movl $47, %esi
    call strrchr@PLT
    leaq 16(%rsp), %rdx
    testq %rax, %rax
    jz .Leg_single_go
    leaq 1(%rax), %rdx
.Leg_single_go:
    movq %rbx, %rdi
    leaq 16(%rsp), %rsi
    call .Lgrep_file
.Leg_after_run:
    cmpb $0, GCTX_HAS_RE(%rbx)
    jz .Leg_free_pl
    leaq GCTX_REGEX(%rbx), %rdi
    call regfree@PLT
.Leg_free_pl:
    movq GCTX_PAT_LOW(%rbx), %rdi
    call free@PLT
    movq %r12, %rdi
    movq 840(%rsp), %rsi
    call .Lchk_aborted
    testl %eax, %eax
    jz .Leg_fin
    leaq GCTX_OUT(%rbx), %rdi
    call pm_buf_free@PLT
    jmp .Leg_ret
.Leg_fin:
    movq GCTX_MATCHES(%rbx), %rax
    movq %rax, 0(%rsp)
    movq $TS_NO_MATCHES, 8(%rsp)
    movq %r12, %rdi
    leaq GCTX_OUT(%rbx), %rsi
    movzbl GCTX_LIM_HIT(%rbx), %edx
    movq GCTX_LIMIT(%rbx), %rcx
    movl $TS_MATCHES, %r8d
    movzbl GCTX_ANY_TR(%rbx), %r9d
    call .Lfinalize_truncated_list
.Leg_ret:
    movq %r12, %rax
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
.size pm_exec_grep, .-pm_exec_grep

.globl pm_exec_bash
.type pm_exec_bash, @function
.p2align 4
pm_exec_bash:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $2904, %rsp
    movq %rdi, %r12
    movq %rsi, 2416(%rsp)
    movq %rdx, 2424(%rsp)
    movsd %xmm0, 2408(%rsp)
    movq %rcx, 2432(%rsp)
    movq %r8, 2440(%rsp)
    call pm_str_ensure@PLT
    movq 2440(%rsp), %rax
    testq %rax, %rax
    jz .Leb_not_ab0
    cmpb $0, (%rax)
    jz .Leb_not_ab0
    movq %r12, %rdi
    movl $TS_CMD_ABORTED, %esi
    call .Lts_err
    jmp .Leb_ret
.Leb_not_ab0:
    movq 2416(%rsp), %rdi
    movl $TS_DOT, %esi
    call .Lstr_or_ts
    movq %rax, 2416(%rsp)
    movq %rax, %rdi
    leaq 2048(%rsp), %rsi
    call stat@PLT
    testl %eax, %eax
    jnz .Leb_bad_cwd
    movl (2048 + OFF_STAT_MODE)(%rsp), %eax
    andl $SYS_S_IFMT, %eax
    cmpl $SYS_S_IFDIR, %eax
    je .Leb_chk_shell
.Leb_bad_cwd:
    movq %r12, %rdi
    movl $TS_BAD_CWD, %esi
    movq 2416(%rsp), %rdx
    xorl %ecx, %ecx
    movl $1, %r8d
    call .Lres_fmt
    jmp .Leb_ret
.Leb_chk_shell:
    xorl %edi, %edi
    movq 2432(%rsp), %rax
    testq %rax, %rax
    jz .Leb_def_shell
    movq OFF_BOPTS_SHELL(%rax), %rdi
.Leb_def_shell:
    movl $TS_BIN_BASH, %esi
    call .Lstr_or_ts
    movq %rax, 2448(%rsp)
    movq %rax, %rdi
    movl $SYS_X_OK, %esi
    call access@PLT
    testl %eax, %eax
    jz .Leb_prep_cmd
    movq %r12, %rdi
    movl $TS_NO_SHELL, %esi
    movq 2448(%rsp), %rdx
    xorl %ecx, %ecx
    movl $1, %r8d
    call .Lres_fmt
    jmp .Leb_ret
.Leb_prep_cmd:
    movq 2424(%rsp), %rax
    movq %rax, 2456(%rsp)
    movq $0, 2272(%rsp)
    movq $0, 2280(%rsp)
    movq $0, 2288(%rsp)
    movq 2432(%rsp), %r13
    testq %r13, %r13
    jz .Leb_pipe
    movq OFF_BOPTS_PREFIX(%r13), %rax
    testq %rax, %rax
    jz .Leb_pipe
    cmpb $0, (%rax)
    jz .Leb_pipe
    leaq 2272(%rsp), %rdi
    movl $256, %esi
    call pm_buf_init@PLT
    leaq 2272(%rsp), %rdi
    movq OFF_BOPTS_PREFIX(%r13), %rsi
    call pm_buf_append_cstr@PLT
    leaq 2272(%rsp), %rdi
    movl $10, %esi
    call pm_buf_append_char@PLT
    leaq 2272(%rsp), %rdi
    movq 2424(%rsp), %rsi
    call pm_buf_append_cstr@PLT
    movq (2272 + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, 2456(%rsp)
.Leb_pipe:
    leaq 2376(%rsp), %rdi
    call pipe@PLT
    testl %eax, %eax
    jz .Leb_spawn
    leaq 2272(%rsp), %rdi
    call pm_buf_free@PLT
.Leb_exec_fail:
    movq %r12, %rdi
    movl $TS_EXEC_FAIL, %esi
    call .Lts_err
    jmp .Leb_ret
.Leb_spawn:
    movl 2376(%rsp), %edi
    movl $SYS_F_SETFD, %esi
    movl $SYS_FD_CLOEXEC, %edx
    xorl %eax, %eax
    call fcntl@PLT
    movl 2380(%rsp), %edi
    movl $SYS_F_SETFD, %esi
    movl $SYS_FD_CLOEXEC, %edx
    xorl %eax, %eax
    call fcntl@PLT
    leaq 2480(%rsp), %r13
    movq %r13, %rdi
    call posix_spawn_file_actions_init@PLT
    movq %r13, %rdi
    movq 2416(%rsp), %rsi
    call posix_spawn_file_actions_addchdir_np@PLT
    movl $TS_DEV_NULL, %edi
    call pm_sp@PLT
    movq %r13, %rdi
    xorl %esi, %esi
    movq %rax, %rdx
    movl $SYS_O_RDONLY, %ecx
    xorl %r8d, %r8d
    call posix_spawn_file_actions_addopen@PLT
    movq %r13, %rdi
    movl 2380(%rsp), %esi
    movl $1, %edx
    call posix_spawn_file_actions_adddup2@PLT
    movq %r13, %rdi
    movl 2380(%rsp), %esi
    movl $2, %edx
    call posix_spawn_file_actions_adddup2@PLT
    leaq 2560(%rsp), %rdi
    call posix_spawnattr_init@PLT
    leaq 2560(%rsp), %rdi
    movl $SYS_POSIX_SPAWN_SETPGROUP, %esi
    call posix_spawnattr_setflags@PLT
    movl $TS_DASH_C, %edi
    call pm_sp@PLT
    movq 2448(%rsp), %rcx
    movq %rcx, 2344(%rsp)
    movq %rax, 2352(%rsp)
    movq 2456(%rsp), %rcx
    movq %rcx, 2360(%rsp)
    movq $0, 2368(%rsp)
    movl $0, 2392(%rsp)
    movq environ@GOTPCREL(%rip), %rax
    movq (%rax), %r9
    leaq 2392(%rsp), %rdi
    movq 2448(%rsp), %rsi
    movq %r13, %rdx
    leaq 2560(%rsp), %rcx
    leaq 2344(%rsp), %r8
    call posix_spawn@PLT
    movl %eax, %r14d
    movq %r13, %rdi
    call posix_spawn_file_actions_destroy@PLT
    leaq 2560(%rsp), %rdi
    call posix_spawnattr_destroy@PLT
    movl 2380(%rsp), %edi
    call close@PLT
    leaq 2272(%rsp), %rdi
    call pm_buf_free@PLT
    testl %r14d, %r14d
    jz .Leb_spawn_ok
    movl 2376(%rsp), %edi
    call close@PLT
    jmp .Leb_exec_fail
.Leb_spawn_ok:
    movl 2376(%rsp), %ebx
    movl %ebx, %edi
    movl $SYS_F_SETFL, %esi
    movl $SYS_O_NONBLOCK, %edx
    xorl %eax, %eax
    call fcntl@PLT
    leaq 2296(%rsp), %rdi
    movl $4096, %esi
    call pm_buf_init@PLT
    call pm_cntvct@PLT
    movq %rax, 2464(%rsp)
    movw $0, 2400(%rsp)
.Leb_poll_loop:
    movq 2440(%rsp), %rax
    testq %rax, %rax
    jz .Leb_chk_to
    cmpb $0, (%rax)
    jz .Leb_chk_to
    movb $1, 2401(%rsp)
    jmp .Leb_poll_done
.Leb_chk_to:
    movsd 2408(%rsp), %xmm0
    xorpd %xmm1, %xmm1
    ucomisd %xmm1, %xmm0
    jbe .Leb_do_poll
    call pm_cntvct@PLT
    subq 2464(%rsp), %rax
    movq %rax, %rdi
    call pm_ticks_to_ms@PLT
    movl $1000, %eax
    cvtsi2sdl %eax, %xmm1
    divsd %xmm1, %xmm0
    ucomisd 2408(%rsp), %xmm0
    jb .Leb_do_poll
    movb $1, 2400(%rsp)
    jmp .Leb_poll_done
.Leb_do_poll:
    movl %ebx, 2384(%rsp)
    movw $(SYS_POLLIN | SYS_POLLHUP), 2388(%rsp)
    movw $0, 2390(%rsp)
    leaq 2384(%rsp), %rdi
    movl $1, %esi
    movl $20, %edx
    call poll@PLT
    testl %eax, %eax
    jle .Leb_poll_loop
    movl %ebx, %edi
    movq %rsp, %rsi
    movl $2048, %edx
    call read@PLT
    testq %rax, %rax
    jle .Leb_read_le0
    leaq 2296(%rsp), %rdi
    movq %rsp, %rsi
    movq %rax, %rdx
    call pm_buf_append@PLT
    jmp .Leb_poll_loop
.Leb_read_le0:
    testq %rax, %rax
    jz .Leb_poll_done
    call __errno_location@PLT
    movl (%rax), %eax
    cmpl $SYS_EAGAIN, %eax
    je .Leb_poll_loop
    cmpl $SYS_EINTR, %eax
    je .Leb_poll_loop
.Leb_poll_done:
    cmpw $0, 2400(%rsp)
    jz .Leb_wait
    movl 2392(%rsp), %r14d
    movl %r14d, %edi
    negl %edi
    movl $SYS_SIGTERM, %esi
    call kill@PLT
    xorl %edi, %edi
    xorl %esi, %esi
    movl $20, %edx
    call poll@PLT
    movl %r14d, %edi
    negl %edi
    movl $SYS_SIGKILL, %esi
    call kill@PLT
.Leb_wait:
    movl %ebx, %edi
    call close@PLT
    movl $0, 2396(%rsp)
    movl 2392(%rsp), %edi
    leaq 2396(%rsp), %rsi
    xorl %edx, %edx
    call waitpid@PLT
    movl 2396(%rsp), %eax
    movl %eax, %ecx
    andl $0x7f, %ecx
    jnz .Leb_chk_sig
    shrl $8, %eax
    andl $0xff, %eax
    movl %eax, %r14d
    jmp .Leb_trunc
.Leb_chk_sig:
    xorl %r14d, %r14d
    cmpl $0x7f, %ecx
    je .Leb_trunc
    leal 128(%rcx), %r14d
.Leb_trunc:
    leaq 2192(%rsp), %rdi
    movq (2296 + OFF_BUF_DATA)(%rsp), %rsi
    movq (2296 + OFF_BUF_LEN)(%rsp), %rdx
    movl $PM_DEFAULT_MAX_LINES_V, %ecx
    movl $PM_DEFAULT_MAX_BYTES_V, %r8d
    call pm_truncate_tail@PLT
    leaq 2296(%rsp), %rdi
    call pm_buf_free@PLT
    leaq 2320(%rsp), %r13
    movq %r13, %rdi
    movq (2192 + OFF_TR_LEN)(%rsp), %rsi
    addq $96, %rsi
    call pm_buf_init@PLT
    movzwl 2400(%rsp), %r15d
    orl %r14d, %r15d
    movq (2192 + OFF_TR_LEN)(%rsp), %rdx
    testq %rdx, %rdx
    jz .Leb_empty_out
    movq %r13, %rdi
    movq (2192 + OFF_TR_CONTENT)(%rsp), %rsi
    call pm_buf_append@PLT
    jmp .Leb_free_tr
.Leb_empty_out:
    testl %r15d, %r15d
    jnz .Leb_free_tr
    movq %r13, %rdi
    movl $TS_NO_OUTPUT, %esi
    call pm_bcs@PLT
.Leb_free_tr:
    leaq 2192(%rsp), %rdi
    call pm_trunc_free@PLT
    cmpb $0, 2400(%rsp)
    jz .Leb_chk_ab_msg
    movl $TS_CMD_TIMEOUT, %edi
    call pm_sp@PLT
    movq %r13, %rdi
    movq %rax, %rsi
    movsd 2408(%rsp), %xmm0
    movl $1, %eax
    call pm_buf_append_fmt@PLT
    jmp .Leb_finish
.Leb_chk_ab_msg:
    cmpb $0, 2401(%rsp)
    jz .Leb_chk_code_msg
    movq %r13, %rdi
    movl $TS_CMD_AB_NL, %esi
    call pm_bcs@PLT
    jmp .Leb_finish
.Leb_chk_code_msg:
    testl %r14d, %r14d
    jz .Leb_finish
    movq %r13, %rdi
    movl $TS_CMD_EXIT, %esi
    movslq %r14d, %rdx
    call .Lbuf_fmt
.Leb_finish:
    testl %r15d, %r15d
    jz .Leb_res_ok
    movq %r12, %rdi
    movq OFF_BUF_DATA(%r13), %rsi
    call pm_tool_result_err@PLT
    movq %r13, %rdi
    call pm_buf_free@PLT
    jmp .Leb_ret
.Leb_res_ok:
    movq %r12, %rdi
    movq %r13, %rsi
    call .Lok_from_buf
.Leb_ret:
    movq %r12, %rax
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
.size pm_exec_bash, .-pm_exec_bash

.p2align 4
.Ljstr_p:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $24, %rsp
    movl %edx, %r12d
    movq %rcx, %r13
    movq $0, 0(%rsp)
    movq $0, 8(%rsp)
    movq %rsp, %rdx
    call pm_jgs@PLT
    testb %al, %al
    jz .Ljp_def
    movq 0(%rsp), %rsi
    movq 8(%rsp), %rbx
    movl $511, %eax
    cmpq %rax, %rbx
    cmovaeq %rax, %rbx
    movq %r13, %rdi
    movq %rbx, %rdx
    call memcpy@PLT
    movb $0, (%r13,%rbx,1)
    movl $1, %eax
    jmp .Ljp_ret
.Ljp_def:
    testl %r12d, %r12d
    jz .Ljp_false
    movl %r12d, %edi
    call pm_sp@PLT
    movq %r13, %rdi
    movq %rax, %rsi
    movl $511, %edx
    call pm_strcpy_n@PLT
    movl $1, %eax
    jmp .Ljp_ret
.Ljp_false:
    xorl %eax, %eax
.Ljp_ret:
    leaq -24(%rbp), %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Lget_jlim:
    pushq %rbp
    movq %rsp, %rbp
    subq $16, %rsp
    cvtsi2sdq %rsi, %xmm0
    movsd %xmm0, 0(%rsp)
    movl $TS_LIMIT, %esi
    movq %rsp, %rdx
    call pm_jgn@PLT
    movsd 0(%rsp), %xmm0
    xorpd %xmm1, %xmm1
    ucomisd %xmm1, %xmm0
    jbe .Lgj_one
    cvttsd2siq %xmm0, %rax
    jmp .Lgj_ret
.Lgj_one:
    movl $1, %eax
.Lgj_ret:
    movq %rbp, %rsp
    popq %rbp
    ret

.p2align 4
.Ltool_read_exec:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $552, %rsp
    movq %rdi, %r12
    movq %rdx, %rbx
    movq %rcx, %r13
    movq %r8, %r14
    movq %rbx, %rdi
    movl $TS_PATH, %esi
    xorl %edx, %edx
    leaq 16(%rsp), %rcx
    call .Ljstr_p
    testl %eax, %eax
    jnz .Ltre_has_p
    movq %r12, %rdi
    movl $TS_MISSING_PATH, %esi
    call .Lts_err
    jmp .Ltre_ret
.Ltre_has_p:
    movq $0, 528(%rsp)
    movq $0, 536(%rsp)
    movq %rbx, %rdi
    movl $TS_OFFSET, %esi
    leaq 528(%rsp), %rdx
    call pm_jgn@PLT
    movzbl %al, %r15d
    movq %rbx, %rdi
    movl $TS_LIMIT, %esi
    leaq 536(%rsp), %rdx
    call pm_jgn@PLT
    movzbl %al, %eax
    movq %rax, 0(%rsp)
    movq %r14, 8(%rsp)
    cvttsd2siq 528(%rsp), %rcx
    cvttsd2siq 536(%rsp), %r8
    movq %r12, %rdi
    movq %r13, %rsi
    leaq 16(%rsp), %rdx
    movl %r15d, %r9d
    call pm_exec_read@PLT
.Ltre_ret:
    movq %r12, %rax
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Ltool_write_exec:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $528, %rsp
    movq %rdi, %r12
    movq %rdx, %rbx
    movq %rcx, %r13
    movq %r8, %r14
    movq $0, 512(%rsp)
    movq $0, 520(%rsp)
    movq %rbx, %rdi
    movl $TS_PATH, %esi
    xorl %edx, %edx
    movq %rsp, %rcx
    call .Ljstr_p
    testl %eax, %eax
    jz .Ltwe_miss
    movq %rbx, %rdi
    movl $TS_CONTENT, %esi
    leaq 512(%rsp), %rdx
    call pm_jgs@PLT
    testb %al, %al
    jnz .Ltwe_run
.Ltwe_miss:
    movq %r12, %rdi
    movl $TS_MISSING_PARAM, %esi
    call .Lts_err
    jmp .Ltwe_ret
.Ltwe_run:
    movq %r12, %rdi
    movq %r13, %rsi
    movq %rsp, %rdx
    movq 512(%rsp), %rcx
    movq 520(%rsp), %r8
    movq %r14, %r9
    call pm_exec_write@PLT
.Ltwe_ret:
    movq %r12, %rax
    leaq -32(%rbp), %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Ltool_edit_prepare_args:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $56, %rsp
    movq %rdi, 0(%rsp)
    movq %rsi, %rbx
    movq %rbx, %rdi
    movl $TS_OLDTEXT, %esi
    call pm_jog@PLT
    movq %rax, %r12
    movq %rbx, %rdi
    movl $TS_NEWTEXT, %esi
    call pm_jog@PLT
    movq %rax, %r13
    testq %r12, %r12
    jz .Ltepa_orig
    testq %r13, %r13
    jz .Ltepa_orig
    cmpl $3, OFF_JVAL_TYPE(%r12)
    jne .Ltepa_orig
    cmpl $3, OFF_JVAL_TYPE(%r13)
    jne .Ltepa_orig
    movq %rbx, %rdi
    movl $TS_EDITS, %esi
    call pm_jog@PLT
    movq %rax, %r14
    xorl %r15d, %r15d
    testq %r14, %r14
    jz .Ltepa_alloc
    cmpl $4, OFF_JVAL_TYPE(%r14)
    jne .Ltepa_alloc
    movq OFF_JVAL_ARR_COUNT(%r14), %r15
.Ltepa_alloc:
    leaq 1(%r15), %rax
    movq %rax, 8(%rsp)
    leaq 192(,%rax,8), %rax
    movq %rax, 16(%rsp)
    movq 0(%rsp), %rdi
    movq %rax, %rsi
    movl $8, %edx
    call pm_arena_alloc@PLT
    movq %rax, 24(%rsp)
    movq %rax, %rdi
    movq 16(%rsp), %rsi
    call pm_zero@PLT
    movq %rbx, %rdi
    movl $TS_PATH, %esi
    call pm_jog@PLT
    movq %rax, 32(%rsp)
    call pm_str_base@PLT
    movq %rax, %rbx
    movq 24(%rsp), %rcx
    leaq 96(%rcx), %rdx
    leaq 192(%rcx), %r8
    leaq TS_OLDTEXT(%rbx), %rax
    movq %rax, 0(%rdx)
    movq $7, 8(%rdx)
    movq %r12, 16(%rdx)
    leaq TS_NEWTEXT(%rbx), %rax
    movq %rax, 24(%rdx)
    movq $7, 32(%rdx)
    movq %r13, 40(%rdx)
    movl $5, OFF_JVAL_TYPE(%rcx)
    movq %rdx, OFF_JVAL_OBJ_ENTRIES(%rcx)
    movq $2, OFF_JVAL_OBJ_COUNT(%rcx)
    movq $2, OFF_JVAL_OBJ_CAP(%rcx)
    testq %r15, %r15
    jz .Ltepa_si
    movq %r8, 40(%rsp)
    movq %r8, %rdi
    movq OFF_JVAL_ARR_ITEMS(%r14), %rsi
    leaq (,%r15,8), %rdx
    call memcpy@PLT
    movq 40(%rsp), %r8
    movq 24(%rsp), %rcx
    leaq 96(%rcx), %rdx
.Ltepa_si:
    movq %rcx, (%r8,%r15,8)
    leaq 32(%rcx), %r9
    movl $4, OFF_JVAL_TYPE(%r9)
    movq %r8, OFF_JVAL_ARR_ITEMS(%r9)
    movq 8(%rsp), %rax
    movq %rax, OFF_JVAL_ARR_COUNT(%r9)
    movq %rax, OFF_JVAL_ARR_CAP(%r9)
    leaq TS_EDITS(%rbx), %rax
    movq %rax, 48(%rdx)
    movq $5, 56(%rdx)
    movq %r9, 64(%rdx)
    movl $1, %r10d
    movq 32(%rsp), %r11
    testq %r11, %r11
    jz .Ltepa_fin
    leaq TS_PATH(%rbx), %rax
    movq %rax, 72(%rdx)
    movq $4, 80(%rdx)
    movq %r11, 88(%rdx)
    movl $2, %r10d
.Ltepa_fin:
    leaq 64(%rcx), %rax
    movl $5, OFF_JVAL_TYPE(%rax)
    leaq 48(%rdx), %r8
    movq %r8, OFF_JVAL_OBJ_ENTRIES(%rax)
    movq %r10, OFF_JVAL_OBJ_COUNT(%rax)
    movq %r10, OFF_JVAL_OBJ_CAP(%rax)
    jmp .Ltepa_ret
.Ltepa_orig:
    movq %rbx, %rax
.Ltepa_ret:
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Ltool_edit_exec:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $536, %rsp
    movq %rdi, %r12
    movq %rdx, %rbx
    movq %rcx, 512(%rsp)
    movq %r8, 520(%rsp)
    movq %rbx, %rdi
    movl $TS_EDITS, %esi
    call pm_jog@PLT
    movq %rax, %r13
    movq %rbx, %rdi
    movl $TS_PATH, %esi
    xorl %edx, %edx
    movq %rsp, %rcx
    call .Ljstr_p
    testl %eax, %eax
    jz .Ltee_inv
    testq %r13, %r13
    jz .Ltee_inv
    cmpl $4, OFF_JVAL_TYPE(%r13)
    jne .Ltee_inv
    movq OFF_JVAL_ARR_COUNT(%r13), %r14
    testq %r14, %r14
    jnz .Ltee_alloc
.Ltee_inv:
    movq %r12, %rdi
    movl $TS_INV_EDIT, %esi
    call .Lts_err
    jmp .Ltee_ret
.Ltee_alloc:
    movq %r14, %rdi
    movl $SZ_PM_EDIT_OP, %esi
    call calloc@PLT
    movq %rax, %r15
    xorl %ebx, %ebx
.Ltee_loop:
    cmpq %r14, %rbx
    jae .Ltee_exec
    movq OFF_JVAL_ARR_ITEMS(%r13), %rax
    movq (%rax,%rbx,8), %rax
    movq %rax, 528(%rsp)
    movq %rbx, %rcx
    shlq $5, %rcx
    leaq (%r15,%rcx,1), %rdx
    movq %rax, %rdi
    movl $TS_OLDTEXT, %esi
    addq $OFF_EOP_OLD, %rdx
    call pm_jgs@PLT
    testb %al, %al
    jz .Ltee_bad_item
    movq %rbx, %rcx
    shlq $5, %rcx
    leaq (%r15,%rcx,1), %rdx
    movq 528(%rsp), %rdi
    movl $TS_NEWTEXT, %esi
    addq $OFF_EOP_NEW, %rdx
    call pm_jgs@PLT
    testb %al, %al
    jnz .Ltee_next
.Ltee_bad_item:
    movq %r15, %rdi
    call free@PLT
    movq %r12, %rdi
    movl $TS_EDIT_MISS_TXT, %esi
    call .Lts_err
    jmp .Ltee_ret
.Ltee_next:
    incq %rbx
    jmp .Ltee_loop
.Ltee_exec:
    movq %r12, %rdi
    movq 512(%rsp), %rsi
    movq %rsp, %rdx
    movq %r15, %rcx
    movq %r14, %r8
    movq 520(%rsp), %r9
    call pm_exec_edit@PLT
    movq %r15, %rdi
    call free@PLT
.Ltee_ret:
    movq %r12, %rax
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Ltool_ls_exec:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $512, %rsp
    movq %rdi, %r12
    movq %rdx, %rbx
    movq %rcx, %r13
    movq %r8, %r14
    movq %rbx, %rdi
    movl $TS_PATH, %esi
    movl $TS_DOT, %edx
    movq %rsp, %rcx
    call .Ljstr_p
    movq %rbx, %rdi
    movl $PM_LS_DEFAULT_LIMIT_V, %esi
    call .Lget_jlim
    movq %r12, %rdi
    movq %r13, %rsi
    movq %rsp, %rdx
    movq %rax, %rcx
    movq %r14, %r8
    call pm_exec_ls@PLT
    movq %r12, %rax
    leaq -32(%rbp), %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Ltool_find_exec:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $1024, %rsp
    movq %rdi, %r12
    movq %rdx, %rbx
    movq %rcx, %r13
    movq %r8, %r14
    movq %rbx, %rdi
    movl $TS_PATTERN, %esi
    xorl %edx, %edx
    movq %rsp, %rcx
    call .Ljstr_p
    testl %eax, %eax
    jnz .Ltfe_has_pat
    movq %r12, %rdi
    movl $TS_MISSING_PAT, %esi
    call .Lts_err
    jmp .Ltfe_ret
.Ltfe_has_pat:
    movq %rbx, %rdi
    movl $TS_PATH, %esi
    movl $TS_DOT, %edx
    leaq 512(%rsp), %rcx
    call .Ljstr_p
    movq %rbx, %rdi
    movl $PM_FIND_DEFAULT_LIMIT_V, %esi
    call .Lget_jlim
    movq %r12, %rdi
    movq %r13, %rsi
    movq %rsp, %rdx
    leaq 512(%rsp), %rcx
    movq %rax, %r8
    movq %r14, %r9
    call pm_exec_find@PLT
.Ltfe_ret:
    movq %r12, %rax
    leaq -32(%rbp), %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Ltool_grep_exec:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $1608, %rsp
    movq %rdi, %r12
    movq %rdx, %rbx
    movq %rcx, %r13
    movq %r8, %r14
    movq %rbx, %rdi
    movl $TS_PATTERN, %esi
    xorl %edx, %edx
    leaq 48(%rsp), %rcx
    call .Ljstr_p
    testl %eax, %eax
    jnz .Ltge_has_pat
    movq %r12, %rdi
    movl $TS_MISSING_PAT, %esi
    call .Lts_err
    jmp .Ltge_ret
.Ltge_has_pat:
    movq %rbx, %rdi
    movl $TS_PATH, %esi
    movl $TS_DOT, %edx
    leaq 560(%rsp), %rcx
    call .Ljstr_p
    movq %rbx, %rdi
    movl $TS_GLOB, %esi
    xorl %edx, %edx
    leaq 1072(%rsp), %rcx
    call .Ljstr_p
    movl %eax, %r15d
    movq $0, 1584(%rsp)
    movw $0, 1592(%rsp)
    movq %rbx, %rdi
    movl $TS_IGNORECASE, %esi
    leaq 1592(%rsp), %rdx
    call pm_jgb@PLT
    movq %rbx, %rdi
    movl $TS_LITERAL, %esi
    leaq 1593(%rsp), %rdx
    call pm_jgb@PLT
    movq %rbx, %rdi
    movl $TS_CONTEXT, %esi
    leaq 1584(%rsp), %rdx
    call pm_jgn@PLT
    movq %rbx, %rdi
    movl $PM_GREP_DEFAULT_LIMIT_V, %esi
    call .Lget_jlim
    movq %rax, 16(%rsp)
    movsd 1584(%rsp), %xmm0
    xorpd %xmm1, %xmm1
    ucomisd %xmm1, %xmm0
    jbe .Ltge_ctx_zero
    cvttsd2siq %xmm0, %rax
    jmp .Ltge_ctx_ok
.Ltge_ctx_zero:
    xorl %eax, %eax
.Ltge_ctx_ok:
    movzbl 1593(%rsp), %ecx
    movq %rcx, 0(%rsp)
    movq %rax, 8(%rsp)
    movq $1, 24(%rsp)
    movq %r14, 32(%rsp)
    movq %r12, %rdi
    movq %r13, %rsi
    leaq 48(%rsp), %rdx
    leaq 560(%rsp), %rcx
    xorl %r8d, %r8d
    leaq 1072(%rsp), %rax
    testl %r15d, %r15d
    cmovneq %rax, %r8
    movzbl 1592(%rsp), %r9d
    call pm_exec_grep@PLT
.Ltge_ret:
    movq %r12, %rax
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
.Ltool_bash_exec:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $40, %rsp
    movq %rdi, %r12
    movq %rdx, %rbx
    movq %rcx, %r13
    movq %r8, %r14
    movq 24(%rbp), %r15
    movq $0, 0(%rsp)
    movq $0, 8(%rsp)
    movq $0, 16(%rsp)
    movq %rbx, %rdi
    movl $TS_COMMAND, %esi
    movq %rsp, %rdx
    call pm_jgs@PLT
    testb %al, %al
    jnz .Ltbe_has_cmd
    movq %r12, %rdi
    movl $TS_MISSING_CMD, %esi
    call .Lts_err
    jmp .Ltbe_ret
.Ltbe_has_cmd:
    movq 0(%rsp), %rdi
    movq 8(%rsp), %rsi
    call strndup@PLT
    movq %rax, 24(%rsp)
    movq %rbx, %rdi
    movl $TS_TIMEOUT, %esi
    leaq 16(%rsp), %rdx
    call pm_jgn@PLT
    movq %r12, %rdi
    movq %r13, %rsi
    movq 24(%rsp), %rdx
    movsd 16(%rsp), %xmm0
    movq %r15, %rcx
    movq %r14, %r8
    call pm_exec_bash@PLT
    movq 24(%rsp), %rdi
    call free@PLT
.Ltbe_ret:
    movq %r12, %rax
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_tool_registry_init
.type pm_tool_registry_init, @function
.p2align 4
pm_tool_registry_init:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $8, %rsp
    movq %rdi, %rbx
    movl $SZ_PM_TOOL_REG, %esi
    call pm_zero@PLT
    movl $128, %edi
    movl $SZ_PM_TOOL_SLOT, %esi
    call calloc@PLT
    movq %rax, OFF_TTBL_SLOTS(%rbx)
    movq $127, OFF_TTBL_MASK(%rbx)
    leaq -8(%rbp), %rsp
    popq %rbx
    popq %rbp
    ret
.size pm_tool_registry_init, .-pm_tool_registry_init

.globl pm_tool_registry_destroy
.type pm_tool_registry_destroy, @function
.p2align 4
pm_tool_registry_destroy:
    movl $1, %esi
    movl $SZ_PM_TOOL_REG, %edx
    jmp .Lfree_mask_zero
.size pm_tool_registry_destroy, .-pm_tool_registry_destroy

.globl pm_tool_registry_add
.type pm_tool_registry_add, @function
.p2align 4
pm_tool_registry_add:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %rdi, %rbx
    leaq 16(%rbp), %r12
    movq OFF_TREG_COUNT(%rbx), %r13
    cmpq $PM_MAX_TOOLS_V, %r13
    jb .Ltra_space
    movl $-1, %eax
    jmp .Ltra_ret
.Ltra_space:
    leaq 1(%r13), %rax
    movq %rax, OFF_TREG_COUNT(%rbx)
    movq %r13, %rdi
    shlq $7, %rdi
    leaq OFF_TREG_TOOLS(%rbx,%rdi,1), %rdi
    movq %r12, %rsi
    movl $SZ_PM_TOOL_DEF, %edx
    call memcpy@PLT
    movq OFF_TDEF_NAME(%r12), %r14
    movq %r14, %rdi
    call strlen@PLT
    movq %rax, %r15
    movq %r14, %rdi
    movq %r15, %rsi
    call pm_fnv1a64@PLT
    movl $1, %ecx
    testq %rax, %rax
    cmovzq %rcx, %rax
    movq OFF_TTBL_SLOTS(%rbx), %r8
    movq OFF_TTBL_MASK(%rbx), %r9
    movq %rax, %r10
    andq %r9, %r10
.Ltra_probe:
    movq %r10, %r11
    shlq $5, %r11
    addq %r8, %r11
    cmpq $0, OFF_TSLOT_HASH(%r11)
    jz .Ltra_fill
    incq %r10
    andq %r9, %r10
    jmp .Ltra_probe
.Ltra_fill:
    movq %rax, OFF_TSLOT_HASH(%r11)
    movq %r14, OFF_TSLOT_NAME(%r11)
    movl %r15d, OFF_TSLOT_LEN(%r11)
    movl %r13d, OFF_TSLOT_IDX(%r11)
    xorl %r8d, %r8d
    cmpq $8, %r15
    ja .Ltra_inline_done
    xorl %edx, %edx
.Ltra_pack:
    cmpq %r15, %rdx
    jae .Ltra_inline_done
    movzbl (%r14,%rdx,1), %eax
    leal (,%rdx,8), %ecx
    shlq %cl, %rax
    orq %rax, %r8
    incq %rdx
    jmp .Ltra_pack
.Ltra_inline_done:
    movq %r8, OFF_TSLOT_INLINE(%r11)
    incq OFF_TTBL_COUNT(%rbx)
    movl %r13d, %eax
.Ltra_ret:
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
.size pm_tool_registry_add, .-pm_tool_registry_add

.globl pm_tool_registry_find
.type pm_tool_registry_find, @function
.p2align 4
pm_tool_registry_find:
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
    call pm_fnv1a64@PLT
    movq %rbx, %rdi
    movq %rax, %rsi
    movq %r12, %rdx
    movl %r13d, %ecx
    call pm_tool_dispatch_asm@PLT
    testl %eax, %eax
    js .Ltrf_null
    movl %eax, %eax
    cmpq OFF_TREG_COUNT(%rbx), %rax
    jae .Ltrf_null
    shlq $7, %rax
    leaq OFF_TREG_TOOLS(%rbx,%rax,1), %rax
    jmp .Ltrf_ret
.Ltrf_null:
    xorl %eax, %eax
.Ltrf_ret:
    leaq -24(%rbp), %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
.size pm_tool_registry_find, .-pm_tool_registry_find

.globl pm_register_builtin_tools
.type pm_register_builtin_tools, @function
.p2align 4
pm_register_builtin_tools:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $136, %rsp
    movq %rdi, %rbx
    call pm_str_ensure@PLT
    call pm_str_base@PLT
    leaq TS_BUILTIN_SPECS(%rax), %r12
    leaq TS_BUILTIN_MODES(%rax), %r13
    leaq .Ltools_exec_rel(%rip), %r14
    xorl %r15d, %r15d
.Lrbt_loop:
    cmpq $8, %r15
    jae .Lrbt_ret
    movq %rsp, %rdi
    movl $SZ_PM_TOOL_DEF, %esi
    call pm_zero@PLT
    movq %r12, OFF_TDEF_NAME(%rsp)
    movq %r12, OFF_TDEF_LABEL(%rsp)
    movq %r12, OFF_TDEF_DESC(%rsp)
    movq %r12, %rdi
    call pm_cstr_next@PLT
    movq %rax, %r12
    xorl %eax, %eax
    movq %rax, 128(%rsp)
.Lrbt_req:
    cmpq $2, 128(%rsp)
    jae .Lrbt_req_done
    cmpb $0, (%r12)
    jz .Lrbt_req_adv
    movq OFF_TDEF_REQ_CNT(%rsp), %rcx
    movq %r12, OFF_TDEF_REQ(%rsp,%rcx,8)
    incq %rcx
    movq %rcx, OFF_TDEF_REQ_CNT(%rsp)
.Lrbt_req_adv:
    movq %r12, %rdi
    call pm_cstr_next@PLT
    movq %rax, %r12
    incq 128(%rsp)
    jmp .Lrbt_req
.Lrbt_req_done:
    movzbl (%r13,%r15,1), %eax
    movl %eax, OFF_TDEF_MODE(%rsp)
    cmpq $2, %r15
    jne .Lrbt_no_prep
    leaq .Ltool_edit_prepare_args(%rip), %rax
    movq %rax, OFF_TDEF_PREP(%rsp)
.Lrbt_no_prep:
    cmpq $7, %r15
    je .Lrbt_sub
    movslq (%r14,%r15,4), %rax
    addq %r14, %rax
    jmp .Lrbt_setex
.Lrbt_sub:
    movq pm_exec_subagent_tool@GOTPCREL(%rip), %rax
.Lrbt_setex:
    movq %rax, OFF_TDEF_EXEC(%rsp)
    movq %rbx, %rdi
    call pm_tool_registry_add@PLT
    incq %r15
    jmp .Lrbt_loop
.Lrbt_ret:
    leaq -40(%rbp), %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
.size pm_register_builtin_tools, .-pm_register_builtin_tools

.section .rodata
.p2align 2
.Ltools_exec_rel:
    .long .Ltool_read_exec - .Ltools_exec_rel
    .long .Ltool_write_exec - .Ltools_exec_rel
    .long .Ltool_edit_exec - .Ltools_exec_rel
    .long .Ltool_ls_exec - .Ltools_exec_rel
    .long .Ltool_find_exec - .Ltools_exec_rel
    .long .Ltool_grep_exec - .Ltools_exec_rel
    .long .Ltool_bash_exec - .Ltools_exec_rel

.section .note.GNU-stack,"",@progbits

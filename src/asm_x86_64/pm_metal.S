.include "pm_asm_abi_linux_x86_64.inc"

.section .rodata
.Lm_dev_name:
    .asciz "CPU fallback (x86_64 SSE4.2)"
.p2align 4
.Lm_v20:
    .fill 16, 1, 0x20

.text

.p2align 4
.Lfill_metal_info:
    testq %rdi, %rdi
    jz .Lfmi_done
    pushq %rbx
    movq %rdi, %rbx
    xorl %esi, %esi
    movl $SZ_PM_METAL_INFO, %edx
    call memset@PLT
    leaq OFF_MINFO_NAME(%rbx), %rdi
    leaq .Lm_dev_name(%rip), %rsi
    call strcpy@PLT
    movl $1, OFF_MINFO_MAXTG(%rbx)
    popq %rbx
.Lfmi_done:
    ret

.globl pm_metal_init
.type pm_metal_init, @function
.p2align 4
pm_metal_init:
    subq $8, %rsp
    call .Lfill_metal_info
    addq $8, %rsp
    xorl %eax, %eax
    ret

.globl pm_metal_shutdown
.type pm_metal_shutdown, @function
.p2align 4
pm_metal_shutdown:
    ret

.globl pm_metal_is_available
.type pm_metal_is_available, @function
.p2align 4
pm_metal_is_available:
    xorl %eax, %eax
    ret

.globl pm_metal_get_info
.type pm_metal_get_info, @function
.p2align 4
pm_metal_get_info:
    jmp .Lfill_metal_info

.globl pm_metal_buf_create
.type pm_metal_buf_create, @function
.p2align 4
pm_metal_buf_create:
    subq $24, %rsp
    movl $1, %eax
    testq %rdi, %rdi
    cmovzq %rax, %rdi
    movq $0, (%rsp)
    movq %rdi, %rdx
    movl $64, %esi
    movq %rsp, %rdi
    call posix_memalign@PLT
    testl %eax, %eax
    jnz .Lmbc_fail
    movq (%rsp), %rax
    addq $24, %rsp
    ret
.Lmbc_fail:
    xorl %eax, %eax
    addq $24, %rsp
    ret

.globl pm_metal_buf_data
.type pm_metal_buf_data, @function
.p2align 4
pm_metal_buf_data:
    movq %rdi, %rax
    ret

.globl pm_metal_buf_destroy
.type pm_metal_buf_destroy, @function
.p2align 4
pm_metal_buf_destroy:
    jmp free@PLT

.p2align 4
.Lgrep_scan_one:
    pushq %rbp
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
    movl %r8d, (%rsp)
    movq %r9, 8(%rsp)
    movq 80(%rsp), %rbx
    movq 88(%rsp), %rbp
    movl 96(%rsp), %eax
    movl %eax, 16(%rsp)
    testq %r15, %r15
    jz .Lgso_done
    cmpq %r13, %r15
    ja .Lgso_done
    movzbl (%r14), %eax
    movzbl -1(%r14, %r15), %edx
    cmpl $0, (%rsp)
    je .Lgso_cs_p
    leal -0x41(%rax), %ecx
    cmpl $25, %ecx
    ja .Lgso_p0_ok
    orl $0x20, %eax
.Lgso_p0_ok:
    leal -0x41(%rdx), %ecx
    cmpl $25, %ecx
    ja .Lgso_pl_ok
    orl $0x20, %edx
.Lgso_pl_ok:
    orl $0x20, %eax
    movd %eax, %xmm0
    pxor %xmm7, %xmm7
    pshufb %xmm7, %xmm0
    movzbl (%r14), %eax
    leal -0x41(%rax), %ecx
    cmpl $25, %ecx
    ja .Lgso_p0_real
    orl $0x20, %eax
.Lgso_p0_real:
    jmp .Lgso_prep
.Lgso_cs_p:
    movd %eax, %xmm0
    pxor %xmm7, %xmm7
    pshufb %xmm7, %xmm0
.Lgso_prep:
    movq %r13, %r8
    subq %r15, %r8
    incq %r8
    xorl %r9d, %r9d
    movdqa .Lm_v20(%rip), %xmm6
.Lgso_vec:
    leaq 16(%r9), %r10
    cmpq %r8, %r10
    ja .Lgso_scalar
    movdqu (%r12, %r9), %xmm1
    cmpl $0, (%rsp)
    je .Lgso_vcmp
    por %xmm6, %xmm1
.Lgso_vcmp:
    pcmpeqb %xmm0, %xmm1
    pmovmskb %xmm1, %r10d
    testl %r10d, %r10d
    jz .Lgso_vnext
.Lgso_cand:
    bsfl %r10d, %r11d
    leaq (%r9, %r11), %rsi
    movzbl (%r12, %rsi), %ecx
    cmpl $0, (%rsp)
    je .Lgso_chk_first
    leal -0x41(%rcx), %edi
    cmpl $25, %edi
    ja .Lgso_chk_first
    orl $0x20, %ecx
.Lgso_chk_first:
    cmpl %eax, %ecx
    jne .Lgso_cnext
    cmpq $1, %r15
    je .Lgso_hit
    leaq -1(%r15), %rdi
    addq %rdi, %rsi
    movzbl (%r12, %rsi), %ecx
    subq %rdi, %rsi
    cmpl $0, (%rsp)
    je .Lgso_chk_last
    leal -0x41(%rcx), %edi
    cmpl $25, %edi
    ja .Lgso_chk_last
    orl $0x20, %ecx
.Lgso_chk_last:
    cmpl %edx, %ecx
    jne .Lgso_cnext
    movl $1, %edi
    leaq -1(%r15), %rcx
.Lgso_ver:
    cmpq %rcx, %rdi
    jae .Lgso_hit
    pushq %rax
    pushq %rdx
    leaq (%rsi, %rdi), %rax
    movzbl (%r12, %rax), %eax
    movzbl (%r14, %rdi), %edx
    cmpl $0, 16(%rsp)
    je .Lgso_vc
    leal -0x41(%rax), %r11d
    cmpl $25, %r11d
    ja .Lgso_va_ok
    orl $0x20, %eax
.Lgso_va_ok:
    leal -0x41(%rdx), %r11d
    cmpl $25, %r11d
    ja .Lgso_vc
    orl $0x20, %edx
.Lgso_vc:
    cmpl %edx, %eax
    popq %rdx
    popq %rax
    jne .Lgso_cnext
    incq %rdi
    jmp .Lgso_ver
.Lgso_hit:
    movq (%rbp), %rcx
    cmpq %rbx, %rcx
    jae .Lgso_cnext
    movq 8(%rsp), %rdi
    movl 16(%rsp), %r11d
    movl %r11d, (%rdi, %rcx, 8)
    movl %esi, 4(%rdi, %rcx, 8)
    incq %rcx
    movq %rcx, (%rbp)
.Lgso_cnext:
    leal -1(%r10), %r11d
    andl %r11d, %r10d
    jnz .Lgso_cand
.Lgso_vnext:
    addq $16, %r9
    jmp .Lgso_vec
.Lgso_scalar:
    cmpq %r8, %r9
    jae .Lgso_done
    movzbl (%r12, %r9), %ecx
    cmpl $0, (%rsp)
    je .Lgso_sc_f
    leal -0x41(%rcx), %edi
    cmpl $25, %edi
    ja .Lgso_sc_f
    orl $0x20, %ecx
.Lgso_sc_f:
    cmpl %eax, %ecx
    jne .Lgso_snext
    cmpq $1, %r15
    je .Lgso_shit
    leaq -1(%r15), %rdi
    leaq (%r9, %rdi), %rsi
    movzbl (%r12, %rsi), %ecx
    cmpl $0, (%rsp)
    je .Lgso_sc_l
    leal -0x41(%rcx), %edi
    cmpl $25, %edi
    ja .Lgso_sc_l
    orl $0x20, %ecx
.Lgso_sc_l:
    cmpl %edx, %ecx
    jne .Lgso_snext
    movl $1, %edi
    leaq -1(%r15), %rcx
.Lgso_sver:
    cmpq %rcx, %rdi
    jae .Lgso_shit
    pushq %rax
    pushq %rdx
    leaq (%r9, %rdi), %rax
    movzbl (%r12, %rax), %eax
    movzbl (%r14, %rdi), %edx
    cmpl $0, 16(%rsp)
    je .Lgso_svc
    leal -0x41(%rax), %r11d
    cmpl $25, %r11d
    ja .Lgso_sva_ok
    orl $0x20, %eax
.Lgso_sva_ok:
    leal -0x41(%rdx), %r11d
    cmpl $25, %r11d
    ja .Lgso_svc
    orl $0x20, %edx
.Lgso_svc:
    cmpl %edx, %eax
    popq %rdx
    popq %rax
    jne .Lgso_snext
    incq %rdi
    jmp .Lgso_sver
.Lgso_shit:
    movq (%rbp), %rcx
    cmpq %rbx, %rcx
    jae .Lgso_snext
    movq 8(%rsp), %rdi
    movl 16(%rsp), %r11d
    movl %r11d, (%rdi, %rcx, 8)
    movl %r9d, 4(%rdi, %rcx, 8)
    incq %rcx
    movq %rcx, (%rbp)
.Lgso_snext:
    incq %r9
    jmp .Lgso_scalar
.Lgso_done:
    addq $24, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_metal_grep_scan
.type pm_metal_grep_scan, @function
.p2align 4
pm_metal_grep_scan:
    subq $40, %rsp
    movq 48(%rsp), %r10
    movq 56(%rsp), %r11
    movq $0, 24(%rsp)
    testq %r11, %r11
    jnz .Lmgs_has_cnt
    leaq 24(%rsp), %r11
.Lmgs_has_cnt:
    movq $0, (%r11)
    testq %rdi, %rdi
    jz .Lmgs_ret0
    testq %rdx, %rdx
    jz .Lmgs_ret0
    testq %rcx, %rcx
    jz .Lmgs_ret0
    cmpq %rsi, %rcx
    ja .Lmgs_ret0
    movzbl %r8b, %r8d
    movq %r10, (%rsp)
    movq %r11, 8(%rsp)
    movq $0, 16(%rsp)
    call .Lgrep_scan_one
.Lmgs_ret0:
    addq $40, %rsp
    xorl %eax, %eax
    ret

.globl pm_metal_grep_resident
.type pm_metal_grep_resident, @function
.p2align 4
pm_metal_grep_resident:
    testq %rdi, %rdi
    jz .Lmgr_err
    jmp pm_metal_grep_scan
.Lmgr_err:
    movl $-1, %eax
    ret

.globl pm_metal_multi_grep_resident
.type pm_metal_multi_grep_resident, @function
.p2align 4
pm_metal_multi_grep_resident:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $56, %rsp
    movq 112(%rsp), %r10
    movq 120(%rsp), %r11
    movq 128(%rsp), %rbp
    movq $0, 24(%rsp)
    testq %rbp, %rbp
    jnz .Lmmg_has_cnt
    leaq 24(%rsp), %rbp
.Lmmg_has_cnt:
    movq $0, (%rbp)
    testq %rdi, %rdi
    jz .Lmmg_err
    testq %r8, %r8
    jz .Lmmg_ok
    cmpq $8, %r8
    ja .Lmmg_ok
    testq %rsi, %rsi
    jz .Lmmg_ok
    movq %rdi, %r12
    movq %rsi, %r13
    movq %rdx, %r14
    movq %rcx, %r15
    movq %r8, 32(%rsp)
    movzbl %r9b, %eax
    movl %eax, 40(%rsp)
    movq %r10, 48(%rsp)
    movq %r11, %rbx
    xorl %eax, %eax
    movq %rax, 16(%rsp)
.Lmmg_loop:
    movq 16(%rsp), %rax
    cmpq 32(%rsp), %rax
    jae .Lmmg_ok
    movq (%r14, %rax, 8), %rdx
    movl (%r15, %rax, 4), %ecx
    testq %rdx, %rdx
    jz .Lmmg_next
    testq %rcx, %rcx
    jz .Lmmg_next
    movq %r12, %rdi
    movq %r13, %rsi
    movl 40(%rsp), %r8d
    movq 48(%rsp), %r9
    movq %rbx, (%rsp)
    movq %rbp, 8(%rsp)
    call .Lgrep_scan_one
.Lmmg_next:
    incq 16(%rsp)
    jmp .Lmmg_loop
.Lmmg_ok:
    addq $56, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    xorl %eax, %eax
    ret
.Lmmg_err:
    addq $56, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    movl $-1, %eax
    ret

.globl pm_metal_batch_hash_score
.type pm_metal_batch_hash_score, @function
.p2align 4
pm_metal_batch_hash_score:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $40, %rsp
    movq %rdi, %r12
    movq %rsi, %r13
    movq %rdx, %r14
    movq %rcx, %r15
    movq %r8, (%rsp)
    movq %r9, 8(%rsp)
    movq 96(%rsp), %rax
    movq %rax, 16(%rsp)
    movq 104(%rsp), %rax
    movq %rax, 24(%rsp)
    xorl %ebx, %ebx
.Lbhs_doc:
    cmpq %r15, %rbx
    jae .Lbhs_done
    movl (%r13, %rbx, 4), %eax
    movl (%r14, %rbx, 4), %esi
    leaq (%r12, %rax), %rbp
    movq %rbp, %rdi
    call pm_fnv1a64
    movq 16(%rsp), %rcx
    movq %rax, (%rcx, %rbx, 8)
    xorl %r8d, %r8d
    movq 8(%rsp), %r9
    testq %r9, %r9
    jz .Lbhs_st_score
    movl (%r14, %rbx, 4), %edx
    cmpq %rdx, %r9
    ja .Lbhs_st_score
    movq (%rsp), %r10
    movzbl (%r10), %eax
    leal -0x41(%rax), %ecx
    cmpl $25, %ecx
    ja .Lbhs_q0
    orl $0x20, %eax
.Lbhs_q0:
    subq %r9, %rdx
    incq %rdx
    xorl %esi, %esi
.Lbhs_pos:
    cmpq %rdx, %rsi
    jae .Lbhs_st_score
    movzbl (%rbp, %rsi), %ecx
    leal -0x41(%rcx), %edi
    cmpl $25, %edi
    ja .Lbhs_c0
    orl $0x20, %ecx
.Lbhs_c0:
    cmpl %eax, %ecx
    jne .Lbhs_pnext
    movl $1, %edi
.Lbhs_qver:
    cmpq %r9, %rdi
    jae .Lbhs_qhit
    leaq (%rsi, %rdi), %r11
    movzbl (%rbp, %r11), %ecx
    leal -0x41(%rcx), %r11d
    cmpl $25, %r11d
    ja .Lbhs_ca
    orl $0x20, %ecx
.Lbhs_ca:
    movzbl (%r10, %rdi), %r11d
    pushq %rax
    leal -0x41(%r11), %eax
    cmpl $25, %eax
    ja .Lbhs_cb
    orl $0x20, %r11d
.Lbhs_cb:
    popq %rax
    cmpl %r11d, %ecx
    jne .Lbhs_pnext
    incq %rdi
    jmp .Lbhs_qver
.Lbhs_qhit:
    incl %r8d
.Lbhs_pnext:
    incq %rsi
    jmp .Lbhs_pos
.Lbhs_st_score:
    movq 24(%rsp), %rcx
    movl %r8d, (%rcx, %rbx, 4)
    incq %rbx
    jmp .Lbhs_doc
.Lbhs_done:
    addq $40, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    xorl %eax, %eax
    ret

.globl pm_metal_subagent_reduce
.type pm_metal_subagent_reduce, @function
.p2align 4
pm_metal_subagent_reduce:
    testq %rdx, %rdx
    jz .Lmsr_err
    pushq %rbx
    pushq %rbp
    xorl %eax, %eax
    xorl %ecx, %ecx
    xorl %r8d, %r8d
    xorl %r9d, %r9d
    xorl %r10d, %r10d
    xorl %r11d, %r11d
    xorl %ebx, %ebx
    testq %rsi, %rsi
    jz .Lmsr_store
.Lmsr_loop:
    movl (%rdi), %ebp
    cmpl $2, %ebp
    jne .Lmsr_s3
    incl %eax
    jmp .Lmsr_acc
.Lmsr_s3:
    cmpl $3, %ebp
    jne .Lmsr_s4
    incl %ecx
    jmp .Lmsr_acc
.Lmsr_s4:
    cmpl $4, %ebp
    jne .Lmsr_s1
    incl %r8d
    jmp .Lmsr_acc
.Lmsr_s1:
    cmpl $1, %ebp
    jne .Lmsr_acc
    incl %r9d
.Lmsr_acc:
    movl 4(%rdi), %ebp
    addq %rbp, %r11
    addq 8(%rdi), %r10
    movq 16(%rdi), %rbp
    cmpq %rbx, %rbp
    cmovaq %rbp, %rbx
    addq $SZ_PM_GPU_SLOT, %rdi
    decq %rsi
    jnz .Lmsr_loop
.Lmsr_store:
    movl %eax, OFF_GSUM_COMP(%rdx)
    movl %ecx, OFF_GSUM_FAIL(%rdx)
    movl %r8d, OFF_GSUM_ABORT(%rdx)
    movl %r9d, OFF_GSUM_RUN(%rdx)
    movq %r10, OFF_GSUM_TOK(%rdx)
    movq %r11, OFF_GSUM_TC(%rdx)
    movq %rbx, OFF_GSUM_MLAT(%rdx)
    popq %rbp
    popq %rbx
    xorl %eax, %eax
    ret
.Lmsr_err:
    movl $-1, %eax
    ret

.globl pm_metal_batch_route
.type pm_metal_batch_route, @function
.p2align 4
pm_metal_batch_route:
    testq %rdi, %rdi
    jz .Lmbr_err
    movq OFF_TTBL_SLOTS(%rdi), %r8
    movq OFF_TTBL_MASK(%rdi), %r9
    testq %r8, %r8
    jz .Lmbr_err
    pushq %rbx
    pushq %rbp
    pushq %r12
    xorl %ebx, %ebx
.Lmbr_loop:
    cmpq %rdx, %rbx
    jae .Lmbr_ok
    movq (%rsi, %rbx, 8), %r10
    movl $1, %r11d
    testq %r10, %r10
    cmovzq %r11, %r10
    movq %r10, %rbp
    andq %r9, %rbp
    leaq 1(%r9), %r11
    movl $-1, %eax
.Lmbr_probe:
    testq %r11, %r11
    jz .Lmbr_store
    movq %rbp, %r12
    shlq $5, %r12
    movq OFF_TSLOT_HASH(%r8, %r12), %rdi
    testq %rdi, %rdi
    jz .Lmbr_store
    cmpq %r10, %rdi
    jne .Lmbr_pnext
    movl OFF_TSLOT_IDX(%r8, %r12), %eax
    jmp .Lmbr_store
.Lmbr_pnext:
    incq %rbp
    andq %r9, %rbp
    decq %r11
    jmp .Lmbr_probe
.Lmbr_store:
    movl %eax, (%rcx, %rbx, 4)
    incq %rbx
    jmp .Lmbr_loop
.Lmbr_ok:
    popq %r12
    popq %rbp
    popq %rbx
    xorl %eax, %eax
    ret
.Lmbr_err:
    movl $-1, %eax
    ret

.section .note.GNU-stack,"",@progbits

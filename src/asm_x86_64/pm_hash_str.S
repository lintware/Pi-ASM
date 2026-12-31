.section .rodata
.p2align 4
.Lv_lo_bias:
    .fill 16, 1, 0x3f
.Lv_lo_lim:
    .fill 16, 1, 0x9a
.Lv_lo_bit:
    .fill 16, 1, 0x20

.text

.globl pm_fnv1a64
.type pm_fnv1a64, @function
.p2align 4
pm_fnv1a64:
    movabsq $0xcbf29ce484222325, %rax
    movabsq $0x00000100000001b3, %rcx
    testq %rsi, %rsi
    jz .Lfnv_done
.Lfnv_loop:
    movzbl (%rdi), %edx
    incq %rdi
    xorq %rdx, %rax
    imulq %rcx, %rax
    decq %rsi
    jnz .Lfnv_loop
.Lfnv_done:
    ret

.globl pm_wyhash64
.type pm_wyhash64, @function
.p2align 4
pm_wyhash64:
    movabsq $0xa076243f5a786365, %r8
    movabsq $0xe703037078bd642f, %r9
    movq %r8, %rax
    xorq %rsi, %rax
    cmpq $8, %rsi
    jb .Lwy_tail
.Lwy_loop8:
    movq (%rdi), %rcx
    addq $8, %rdi
    xorq %r9, %rcx
    xorq %rcx, %rax
    mulq %r8
    xorq %rdx, %rax
    subq $8, %rsi
    cmpq $8, %rsi
    jae .Lwy_loop8
.Lwy_tail:
    testq %rsi, %rsi
    jz .Lwy_fin
    xorl %r10d, %r10d
    xorl %ecx, %ecx
.Lwy_tail_byte:
    movzbl (%rdi), %r11d
    incq %rdi
    shlq %cl, %r11
    orq %r11, %r10
    addl $8, %ecx
    decq %rsi
    jnz .Lwy_tail_byte
    xorq %r10, %rax
.Lwy_fin:
    xorq %r9, %rax
    mulq %r8
    xorq %rdx, %rax
    ret

.globl pm_crc32c_hw
.type pm_crc32c_hw, @function
.p2align 4
pm_crc32c_hw:
    movl %edx, %eax
    notl %eax
    cmpq $8, %rsi
    jb .Lcrc_4
.Lcrc_8:
    crc32q (%rdi), %rax
    addq $8, %rdi
    subq $8, %rsi
    cmpq $8, %rsi
    jae .Lcrc_8
.Lcrc_4:
    cmpq $4, %rsi
    jb .Lcrc_1
    crc32l (%rdi), %eax
    addq $4, %rdi
    subq $4, %rsi
.Lcrc_1:
    testq %rsi, %rsi
    jz .Lcrc_done
.Lcrc_byte:
    crc32b (%rdi), %eax
    incq %rdi
    decq %rsi
    jnz .Lcrc_byte
.Lcrc_done:
    notl %eax
    ret

.globl pm_neon_memchr
.type pm_neon_memchr, @function
.p2align 4
pm_neon_memchr:
    testq %rsi, %rsi
    jz .Lmc_notfound
    movd %edx, %xmm0
    pxor %xmm5, %xmm5
    pshufb %xmm5, %xmm0
    cmpq $64, %rsi
    jb .Lmc_loop16_check
.Lmc_loop64:
    movdqu (%rdi), %xmm1
    movdqu 16(%rdi), %xmm2
    movdqu 32(%rdi), %xmm3
    movdqu 48(%rdi), %xmm4
    pcmpeqb %xmm0, %xmm1
    pcmpeqb %xmm0, %xmm2
    pcmpeqb %xmm0, %xmm3
    pcmpeqb %xmm0, %xmm4
    movdqa %xmm1, %xmm6
    por %xmm2, %xmm6
    movdqa %xmm3, %xmm7
    por %xmm4, %xmm7
    por %xmm7, %xmm6
    pmovmskb %xmm6, %ecx
    testl %ecx, %ecx
    jnz .Lmc_hit64
    addq $64, %rdi
    subq $64, %rsi
    cmpq $64, %rsi
    jae .Lmc_loop64
.Lmc_loop16_check:
    cmpq $16, %rsi
    jb .Lmc_scalar
.Lmc_loop16:
    movdqu (%rdi), %xmm1
    pcmpeqb %xmm0, %xmm1
    pmovmskb %xmm1, %ecx
    testl %ecx, %ecx
    jnz .Lmc_extract
    addq $16, %rdi
    subq $16, %rsi
    cmpq $16, %rsi
    jae .Lmc_loop16
.Lmc_scalar:
    testq %rsi, %rsi
    jz .Lmc_notfound
.Lmc_scalar_loop:
    movzbl (%rdi), %ecx
    cmpl %edx, %ecx
    je .Lmc_ret
    incq %rdi
    decq %rsi
    jnz .Lmc_scalar_loop
.Lmc_notfound:
    xorl %eax, %eax
    ret
.Lmc_hit64:
    pmovmskb %xmm1, %ecx
    testl %ecx, %ecx
    jnz .Lmc_extract
    addq $16, %rdi
    pmovmskb %xmm2, %ecx
    testl %ecx, %ecx
    jnz .Lmc_extract
    addq $16, %rdi
    pmovmskb %xmm3, %ecx
    testl %ecx, %ecx
    jnz .Lmc_extract
    addq $16, %rdi
    pmovmskb %xmm4, %ecx
.Lmc_extract:
    bsfl %ecx, %ecx
    leaq (%rdi, %rcx), %rax
    ret
.Lmc_ret:
    movq %rdi, %rax
    ret

.globl pm_neon_count_byte
.type pm_neon_count_byte, @function
.p2align 4
pm_neon_count_byte:
    xorl %eax, %eax
    testq %rsi, %rsi
    jz .Lcb_done
    movd %edx, %xmm0
    pxor %xmm5, %xmm5
    pshufb %xmm5, %xmm0
    cmpq $64, %rsi
    jb .Lcb_rem16
.Lcb_loop64:
    movdqu (%rdi), %xmm1
    movdqu 16(%rdi), %xmm2
    movdqu 32(%rdi), %xmm3
    movdqu 48(%rdi), %xmm4
    addq $64, %rdi
    pcmpeqb %xmm0, %xmm1
    pcmpeqb %xmm0, %xmm2
    pcmpeqb %xmm0, %xmm3
    pcmpeqb %xmm0, %xmm4
    pmovmskb %xmm1, %ecx
    pmovmskb %xmm2, %r8d
    pmovmskb %xmm3, %r9d
    pmovmskb %xmm4, %r10d
    popcntl %ecx, %ecx
    popcntl %r8d, %r8d
    popcntl %r9d, %r9d
    popcntl %r10d, %r10d
    addl %r8d, %ecx
    addl %r10d, %r9d
    addl %r9d, %ecx
    addq %rcx, %rax
    subq $64, %rsi
    cmpq $64, %rsi
    jae .Lcb_loop64
.Lcb_rem16:
    cmpq $16, %rsi
    jb .Lcb_scalar
.Lcb_loop16:
    movdqu (%rdi), %xmm1
    addq $16, %rdi
    pcmpeqb %xmm0, %xmm1
    pmovmskb %xmm1, %ecx
    popcntl %ecx, %ecx
    addq %rcx, %rax
    subq $16, %rsi
    cmpq $16, %rsi
    jae .Lcb_loop16
.Lcb_scalar:
    testq %rsi, %rsi
    jz .Lcb_done
.Lcb_scalar_loop:
    movzbl (%rdi), %ecx
    incq %rdi
    cmpl %edx, %ecx
    sete %r8b
    movzbl %r8b, %r8d
    addq %r8, %rax
    decq %rsi
    jnz .Lcb_scalar_loop
.Lcb_done:
    ret

.globl pm_neon_memeq
.type pm_neon_memeq, @function
.p2align 4
pm_neon_memeq:
    cmpq $64, %rdx
    jb .Lmeq_16
.Lmeq_64:
    movdqu (%rdi), %xmm0
    movdqu 16(%rdi), %xmm1
    movdqu 32(%rdi), %xmm2
    movdqu 48(%rdi), %xmm3
    movdqu (%rsi), %xmm4
    movdqu 16(%rsi), %xmm5
    movdqu 32(%rsi), %xmm6
    movdqu 48(%rsi), %xmm7
    addq $64, %rdi
    addq $64, %rsi
    pxor %xmm4, %xmm0
    pxor %xmm5, %xmm1
    pxor %xmm6, %xmm2
    pxor %xmm7, %xmm3
    por %xmm1, %xmm0
    por %xmm3, %xmm2
    por %xmm2, %xmm0
    ptest %xmm0, %xmm0
    jnz .Lmeq_no
    subq $64, %rdx
    cmpq $64, %rdx
    jae .Lmeq_64
.Lmeq_16:
    cmpq $16, %rdx
    jb .Lmeq_8
.Lmeq_16_loop:
    movdqu (%rdi), %xmm0
    movdqu (%rsi), %xmm1
    addq $16, %rdi
    addq $16, %rsi
    pxor %xmm1, %xmm0
    ptest %xmm0, %xmm0
    jnz .Lmeq_no
    subq $16, %rdx
    cmpq $16, %rdx
    jae .Lmeq_16_loop
.Lmeq_8:
    cmpq $8, %rdx
    jb .Lmeq_1
    movq (%rdi), %rcx
    cmpq (%rsi), %rcx
    jne .Lmeq_no
    addq $8, %rdi
    addq $8, %rsi
    subq $8, %rdx
.Lmeq_1:
    testq %rdx, %rdx
    jz .Lmeq_yes
.Lmeq_byte:
    movzbl (%rdi), %ecx
    cmpb (%rsi), %cl
    jne .Lmeq_no
    incq %rdi
    incq %rsi
    decq %rdx
    jnz .Lmeq_byte
.Lmeq_yes:
    movl $1, %eax
    ret
.Lmeq_no:
    xorl %eax, %eax
    ret

.globl pm_neon_find_substr
.type pm_neon_find_substr, @function
.p2align 4
pm_neon_find_substr:
    testq %rcx, %rcx
    jz .Lfs_zero
    cmpq %rsi, %rcx
    ja .Lfs_none
    cmpq $1, %rcx
    jne .Lfs_multi
    pushq %rbx
    movq %rdi, %rbx
    movzbl (%rdx), %edx
    call pm_neon_memchr
    testq %rax, %rax
    jz .Lfs_1_none
    subq %rbx, %rax
    popq %rbx
    ret
.Lfs_1_none:
    popq %rbx
    movq $-1, %rax
    ret
.Lfs_zero:
    xorl %eax, %eax
    ret
.Lfs_multi:
    pushq %rbx
    pushq %r12
    pushq %r13
    leaq -1(%rcx), %r8
    movzbl (%rdx), %r9d
    movzbl (%rdx, %r8), %r10d
    pxor %xmm5, %xmm5
    movd %r9d, %xmm0
    pshufb %xmm5, %xmm0
    movd %r10d, %xmm1
    pshufb %xmm5, %xmm1
    movq %rsi, %r11
    subq %rcx, %r11
    incq %r11
    xorl %eax, %eax
    leaq (%rdi, %r8), %rbx
.Lfs_vec_check:
    leaq 16(%rax), %r12
    cmpq %r11, %r12
    ja .Lfs_scalar
.Lfs_vec_loop:
    movdqu (%rdi, %rax), %xmm2
    movdqu (%rbx, %rax), %xmm3
    pcmpeqb %xmm0, %xmm2
    pcmpeqb %xmm1, %xmm3
    pand %xmm3, %xmm2
    pmovmskb %xmm2, %r12d
    testl %r12d, %r12d
    jz .Lfs_vec_next
.Lfs_cand_loop:
    bsfl %r12d, %r13d
    leaq (%rax, %r13), %rsi
    leaq (%rdi, %rsi), %rcx
    movl $1, %r13d
.Lfs_verify:
    cmpq %r8, %r13
    jae .Lfs_found_rsi
    movzbl (%rcx, %r13), %esi
    cmpb (%rdx, %r13), %sil
    jne .Lfs_cand_next
    incq %r13
    jmp .Lfs_verify
.Lfs_cand_next:
    leal -1(%r12), %r13d
    andl %r13d, %r12d
    jnz .Lfs_cand_loop
.Lfs_vec_next:
    addq $16, %rax
    leaq 16(%rax), %r12
    cmpq %r11, %r12
    jbe .Lfs_vec_loop
.Lfs_scalar:
    cmpq %r11, %rax
    jae .Lfs_none_pop
.Lfs_scalar_loop:
    movzbl (%rdi, %rax), %r12d
    cmpl %r9d, %r12d
    jne .Lfs_scalar_next
    movzbl (%rbx, %rax), %r12d
    cmpl %r10d, %r12d
    jne .Lfs_scalar_next
    leaq (%rdi, %rax), %rcx
    movl $1, %r13d
.Lfs_sverify:
    cmpq %r8, %r13
    jae .Lfs_found_rax
    movzbl (%rcx, %r13), %esi
    cmpb (%rdx, %r13), %sil
    jne .Lfs_scalar_next
    incq %r13
    jmp .Lfs_sverify
.Lfs_scalar_next:
    incq %rax
    cmpq %r11, %rax
    jb .Lfs_scalar_loop
.Lfs_none_pop:
    popq %r13
    popq %r12
    popq %rbx
.Lfs_none:
    movq $-1, %rax
    ret
.Lfs_found_rsi:
    movq %rcx, %rax
    subq %rdi, %rax
.Lfs_found_rax:
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_neon_to_lower
.type pm_neon_to_lower, @function
.p2align 4
pm_neon_to_lower:
    movdqa .Lv_lo_bias(%rip), %xmm0
    movdqa .Lv_lo_lim(%rip), %xmm1
    movdqa .Lv_lo_bit(%rip), %xmm2
    cmpq $16, %rdx
    jb .Ltl_scalar
.Ltl_vec:
    movdqu (%rsi), %xmm3
    addq $16, %rsi
    movdqa %xmm3, %xmm4
    paddb %xmm0, %xmm4
    movdqa %xmm1, %xmm5
    pcmpgtb %xmm4, %xmm5
    pand %xmm2, %xmm5
    por %xmm5, %xmm3
    movdqu %xmm3, (%rdi)
    addq $16, %rdi
    subq $16, %rdx
    cmpq $16, %rdx
    jae .Ltl_vec
.Ltl_scalar:
    testq %rdx, %rdx
    jz .Ltl_done
.Ltl_sloop:
    movzbl (%rsi), %eax
    incq %rsi
    leal -0x41(%rax), %ecx
    cmpl $25, %ecx
    ja .Ltl_store
    orl $0x20, %eax
.Ltl_store:
    movb %al, (%rdi)
    incq %rdi
    decq %rdx
    jnz .Ltl_sloop
.Ltl_done:
    ret

.section .note.GNU-stack,"",@progbits

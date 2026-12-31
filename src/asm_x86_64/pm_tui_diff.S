.text

.globl pm_neon_cell_diff
.type pm_neon_cell_diff, @function
.p2align 4
pm_neon_cell_diff:
    xorl %eax, %eax
    xorl %r9d, %r9d
    cmpq $4, %rdx
    jb .Lcd_rem
.Lcd_loop4:
    movdqu (%rdi), %xmm0
    movdqu 16(%rdi), %xmm1
    movdqu 32(%rdi), %xmm2
    movdqu 48(%rdi), %xmm3
    movdqu (%rsi), %xmm4
    movdqu 16(%rsi), %xmm5
    movdqu 32(%rsi), %xmm6
    movdqu 48(%rsi), %xmm7
    pxor %xmm4, %xmm0
    pxor %xmm5, %xmm1
    pxor %xmm6, %xmm2
    pxor %xmm7, %xmm3
    movdqa %xmm0, %xmm4
    por %xmm1, %xmm4
    movdqa %xmm2, %xmm5
    por %xmm3, %xmm5
    por %xmm5, %xmm4
    ptest %xmm4, %xmm4
    jz .Lcd_next4
    ptest %xmm0, %xmm0
    jz .Lcd_c1
    cmpq %r8, %rax
    jae .Lcd_c1
    movl %r9d, (%rcx, %rax, 4)
    incq %rax
.Lcd_c1:
    ptest %xmm1, %xmm1
    jz .Lcd_c2
    cmpq %r8, %rax
    jae .Lcd_c2
    leal 1(%r9), %r10d
    movl %r10d, (%rcx, %rax, 4)
    incq %rax
.Lcd_c2:
    ptest %xmm2, %xmm2
    jz .Lcd_c3
    cmpq %r8, %rax
    jae .Lcd_c3
    leal 2(%r9), %r10d
    movl %r10d, (%rcx, %rax, 4)
    incq %rax
.Lcd_c3:
    ptest %xmm3, %xmm3
    jz .Lcd_next4
    cmpq %r8, %rax
    jae .Lcd_next4
    leal 3(%r9), %r10d
    movl %r10d, (%rcx, %rax, 4)
    incq %rax
.Lcd_next4:
    addq $64, %rdi
    addq $64, %rsi
    addq $4, %r9
    subq $4, %rdx
    cmpq $4, %rdx
    jae .Lcd_loop4
.Lcd_rem:
    testq %rdx, %rdx
    jz .Lcd_done
.Lcd_rem_loop:
    movdqu (%rdi), %xmm0
    movdqu (%rsi), %xmm1
    addq $16, %rdi
    addq $16, %rsi
    pxor %xmm1, %xmm0
    ptest %xmm0, %xmm0
    jz .Lcd_rem_next
    cmpq %r8, %rax
    jae .Lcd_rem_next
    movl %r9d, (%rcx, %rax, 4)
    incq %rax
.Lcd_rem_next:
    incq %r9
    decq %rdx
    jnz .Lcd_rem_loop
.Lcd_done:
    ret

.globl pm_u32_to_ascii_asm
.type pm_u32_to_ascii_asm, @function
.p2align 4
pm_u32_to_ascii_asm:
    subq $24, %rsp
    testl %esi, %esi
    jnz .Lu2a_nz
    movb $0x30, (%rdi)
    addq $24, %rsp
    movl $1, %eax
    ret
.Lu2a_nz:
    movl %esi, %eax
    movl $10, %r8d
    xorl %ecx, %ecx
.Lu2a_div:
    xorl %edx, %edx
    divl %r8d
    addl $0x30, %edx
    movb %dl, (%rsp, %rcx)
    incq %rcx
    testl %eax, %eax
    jnz .Lu2a_div
    movq %rcx, %rax
    xorl %r9d, %r9d
.Lu2a_rev:
    decq %rcx
    movzbl (%rsp, %rcx), %edx
    movb %dl, (%rdi, %r9)
    incq %r9
    testq %rcx, %rcx
    jnz .Lu2a_rev
    addq $24, %rsp
    ret

.globl pm_utf8_encode
.type pm_utf8_encode, @function
.p2align 4
pm_utf8_encode:
    cmpl $0x80, %edi
    jae .Lu8_mb
    movb %dil, (%rsi)
    movl $1, %eax
    ret
.Lu8_mb:
    movl $2, %eax
    movl $0xc0, %edx
    cmpl $0x800, %edi
    jb .Lu8_emit
    movl $3, %eax
    movl $0xe0, %edx
    cmpl $0x10000, %edi
    jb .Lu8_emit
    movl $4, %eax
    movl $0xf0, %edx
.Lu8_emit:
    movq %rax, %rcx
.Lu8_loop:
    decq %rcx
    jz .Lu8_lead
    movl %edi, %r8d
    andl $0x3f, %r8d
    orl $0x80, %r8d
    movb %r8b, (%rsi, %rcx)
    shrl $6, %edi
    jmp .Lu8_loop
.Lu8_lead:
    orl %edx, %edi
    movb %dil, (%rsi)
    ret

.globl pm_utf8_decode
.type pm_utf8_decode, @function
.p2align 4
pm_utf8_decode:
    testq %rsi, %rsi
    jz .Lu8d_0
    movzbl (%rdi), %eax
    cmpl $0x80, %eax
    jb .Lu8d_1
    movl $2, %ecx
    movl $0x1f, %r8d
    movl %eax, %r9d
    andl $0xe0, %r9d
    cmpl $0xc0, %r9d
    je .Lu8d_go
    movl $3, %ecx
    movl $0x0f, %r8d
    movl %eax, %r9d
    andl $0xf0, %r9d
    cmpl $0xe0, %r9d
    je .Lu8d_go
    movl $4, %ecx
    movl $0x07, %r8d
    movl %eax, %r9d
    andl $0xf8, %r9d
    cmpl $0xf0, %r9d
    jne .Lu8d_1
.Lu8d_go:
    cmpq %rcx, %rsi
    jb .Lu8d_1
    andl %r8d, %eax
    movl $1, %r9d
.Lu8d_loop:
    movzbl (%rdi, %r9), %r10d
    andl $0x3f, %r10d
    shll $6, %eax
    orl %r10d, %eax
    incq %r9
    cmpq %rcx, %r9
    jb .Lu8d_loop
    movl %eax, (%rdx)
    movq %rcx, %rax
    ret
.Lu8d_1:
    movl %eax, (%rdx)
    movl $1, %eax
    ret
.Lu8d_0:
    xorl %eax, %eax
    ret

.section .note.GNU-stack,"",@progbits

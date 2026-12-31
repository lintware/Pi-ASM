.include "pm_asm_abi_linux_x86_64.inc"

.equ SKILL_LIMIT, 65536
.equ SKILL_OPEN, (SYS_O_RDONLY | SYS_O_NONBLOCK | SYS_O_NOFOLLOW)

.text
.globl pm_skill_prompt
.type pm_skill_prompt, @function
.p2align 4
pm_skill_prompt:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $152, %rsp
    testq %rdi, %rdi
    jz .Lsk_fail
    testq %rsi, %rsi
    jz .Lsk_fail
    movq %rsi, %r12
    movl $SKILL_OPEN, %esi
    xorl %eax, %eax
    call open@PLT
    testl %eax, %eax
    js .Lsk_fail
    movl %eax, %ebx
    movl %ebx, %edi
    movq %rsp, %rsi
    call fstat@PLT
    testl %eax, %eax
    jnz .Lsk_close
    movl OFF_STAT_MODE(%rsp), %eax
    andl $SYS_S_IFMT, %eax
    cmpl $SYS_S_IFREG, %eax
    jne .Lsk_close
    movq OFF_STAT_SIZE(%rsp), %r13
    testq %r13, %r13
    jz .Lsk_close
    cmpq $SKILL_LIMIT, %r13
    ja .Lsk_close
    movq %r12, %rdi
    call strlen@PLT
    leaq 3(%r13), %rcx
    addq %rcx, %rax
    jc .Lsk_close
    movq %rax, %rdi
    call malloc@PLT
    testq %rax, %rax
    jz .Lsk_close
    movq %rax, %r14
    xorl %r15d, %r15d
.Lsk_read:
    movl %ebx, %edi
    leaq (%r14, %r15), %rsi
    movq %r13, %rdx
    subq %r15, %rdx
    incq %rdx
    call read@PLT
    testq %rax, %rax
    js .Lsk_ioerr
    jz .Lsk_eof
    addq %rax, %r15
    cmpq %r13, %r15
    jbe .Lsk_read
.Lsk_ioerr:
    xorl %r15d, %r15d
.Lsk_eof:
    movl %ebx, %edi
    call close@PLT
    testl %eax, %eax
    jnz .Lsk_free
    cmpq %r13, %r15
    jne .Lsk_free
    movq %r14, %rdi
    xorl %esi, %esi
    movq %r13, %rdx
    call memchr@PLT
    testq %rax, %rax
    jnz .Lsk_free
    leaq (%r14, %r13), %r15
    movb $0, (%r15)
    movq %r14, %rbp
.Lsk_line:
    movq %rbp, %rdi
    movl $10, %esi
    call strchr@PLT
    movq %rax, %rcx
    testq %rax, %rax
    cmovzq %r15, %rcx
    cmpq %rbp, %rcx
    je .Lsk_other
    movq %rcx, %rdx
    subq %rbp, %rdx
    cmpb $13, -1(%rcx)
    jne .Lsk_nocr
    decq %rdx
.Lsk_nocr:
    cmpq $3, %rdx
    jne .Lsk_other
    movl (%rbp), %edx
    andl $0x00ffffff, %edx
    cmpl $0x002d2d2d, %edx
    jne .Lsk_other
    testq %rax, %rax
    jz .Lsk_free
    cmpq %r14, %rbp
    leaq 1(%rax), %rbp
    je .Lsk_line
    jmp .Lsk_trim
.Lsk_other:
    cmpq %r14, %rbp
    je .Lsk_trim
    testq %rax, %rax
    jz .Lsk_free
    leaq 1(%rax), %rbp
    jmp .Lsk_line
.Lsk_trim:
    cmpq %rbp, %r15
    jbe .Lsk_free
    cmpb $32, -1(%r15)
    ja .Lsk_copy
    decq %r15
    jmp .Lsk_trim
.Lsk_copy:
    movq %r15, %r13
    subq %rbp, %r13
    movq %r14, %rdi
    movq %rbp, %rsi
    movq %r13, %rdx
    call memmove@PLT
    leaq (%r14, %r13), %rdi
    movw $0x0a0a, (%rdi)
    addq $2, %rdi
    movq %r12, %rsi
    call strcpy@PLT
    movq %r14, %rax
    jmp .Lsk_ret
.Lsk_free:
    movq %r14, %rdi
    call free@PLT
    jmp .Lsk_fail
.Lsk_close:
    movl %ebx, %edi
    call close@PLT
.Lsk_fail:
    xorl %eax, %eax
.Lsk_ret:
    addq $152, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.section .note.GNU-stack,"",@progbits

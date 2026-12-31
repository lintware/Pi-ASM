.include "pm_asm_abi_linux_x86_64.inc"
.include "pm_common_defs.inc"

.equ EXT_LIMIT, 32
.equ EXT_SLOT, 16
.equ EXT_RTLD_NOW_LOCAL, 2

.bss
.p2align 3
.Lext_count:
    .skip 8
.Lext_commands:
    .skip EXT_LIMIT * EXT_SLOT

.section .rodata
.Lext_so:
    .asciz ".so"

.text
.globl pm_extension_load
.type pm_extension_load, @function
.p2align 4
pm_extension_load:
    pushq %rbx
    pushq %r12
    pushq %r13
    testq %rdi, %rdi
    jz .Lload_fail
    cmpb $'/', (%rdi)
    jne .Lload_fail
    movq %rdi, %rbx
    call pm_str_ensure
    movq %rbx, %rdi
    movl $'.', %esi
    call strrchr@PLT
    testq %rax, %rax
    jz .Lload_fail
    movq %rax, %rdi
    leaq .Lext_so(%rip), %rsi
    call strcmp@PLT
    testl %eax, %eax
    jnz .Lload_fail
    movq %rbx, %rdi
    movl $EXT_RTLD_NOW_LOCAL, %esi
    call dlopen@PLT
    testq %rax, %rax
    jz .Lload_fail
    movq %rax, %rbx
    movl $EXT_ENTRY, %edi
    call pm_sp
    movq %rbx, %rdi
    movq %rax, %rsi
    call dlsym@PLT
    testq %rax, %rax
    jz .Lclose
    movq %rax, %r12
    movq .Lext_count(%rip), %r13
    leaq .Lext_register(%rip), %rdi
    call *%r12
    testl %eax, %eax
    jnz .Lrollback
    cmpq %r13, .Lext_count(%rip)
    je .Lrollback
    xorl %eax, %eax
    jmp .Lload_done
.Lrollback:
    movq %r13, .Lext_count(%rip)
.Lclose:
    movq %rbx, %rdi
    call dlclose@PLT
.Lload_fail:
    movl $-1, %eax
.Lload_done:
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
.Lext_register:
    pushq %rbx
    pushq %r12
    pushq %r13
    testq %rdi, %rdi
    jz .Lreject
    testq %rsi, %rsi
    jz .Lreject
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdi, %r13
.Lvalidate:
    movzbl (%r13), %edi
    incq %r13
    testl %edi, %edi
    jz .Lvalidated
    cmpl $'_', %edi
    je .Lvalidate
    cmpl $'-', %edi
    je .Lvalidate
    call pm_is_alnum
    testl %eax, %eax
    jnz .Lvalidate
    jmp .Lreject
.Lvalidated:
    movq %r13, %rax
    subq %rbx, %rax
    cmpq $2, %rax
    jb .Lreject
    cmpq $64, %rax
    ja .Lreject
    movq %rbx, %rdi
    movl $EXT_RESERVED, %esi
    call pm_cstr_table_match
    testl %eax, %eax
    jns .Lreject
    movq %rbx, %rdi
    call .Llookup
    testq %rax, %rax
    jnz .Lreject
    movq .Lext_count(%rip), %rax
    cmpq $EXT_LIMIT, %rax
    jae .Lreject
    movq %rax, %rcx
    shlq $4, %rcx
    leaq .Lext_commands(%rip), %rdx
    movq %rbx, (%rdx, %rcx)
    movq %r12, 8(%rdx, %rcx)
    incq %rax
    movq %rax, .Lext_count(%rip)
    xorl %eax, %eax
    popq %r13
    popq %r12
    popq %rbx
    ret
.Lreject:
    movl $-1, %eax
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_extension_dispatch
.type pm_extension_dispatch, @function
.p2align 4
pm_extension_dispatch:
    testq %rdi, %rdi
    jz .Ldisp_miss
    cmpb $'/', (%rdi)
    jne .Ldisp_miss
    incq %rdi
    call .Llookup
    testq %rax, %rax
    jz .Ldisp_miss
.Largs:
    movzbl (%rdx), %ecx
    incq %rdx
    cmpl $' ', %ecx
    je .Largs
    cmpl $9, %ecx
    je .Largs
    leaq -1(%rdx), %rdi
    jmp *%rax
.Ldisp_miss:
    xorl %eax, %eax
    ret

.p2align 4
.Llookup:
    movq .Lext_count(%rip), %r8
    leaq .Lext_commands(%rip), %r9
.Lnext:
    testq %r8, %r8
    jz .Lmiss
    movq (%r9), %r10
    movq 8(%r9), %rax
    addq $EXT_SLOT, %r9
    decq %r8
    movq %rdi, %rdx
.Lmatch:
    movzbl (%r10), %ecx
    incq %r10
    movzbl (%rdx), %r11d
    testl %ecx, %ecx
    jz .Lboundary
    cmpl %r11d, %ecx
    jne .Lnext
    incq %rdx
    jmp .Lmatch
.Lboundary:
    testl %r11d, %r11d
    jz .Lfound
    cmpl $' ', %r11d
    je .Lfound
    cmpl $9, %r11d
    jne .Lnext
.Lfound:
    ret
.Lmiss:
    xorl %eax, %eax
    ret

.section .note.GNU-stack,"",@progbits

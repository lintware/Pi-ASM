.include "pm_asm_abi_linux_x86_64.inc"

.text

.globl pm_spsc_push
.type pm_spsc_push, @function
.p2align 4
pm_spsc_push:
    movq OFF_SPSC_MASK(%rdi), %rdx
    movq OFF_SPSC_SLOTS(%rdi), %rcx
    movq OFF_SPSC_HEAD(%rdi), %r8
    movq OFF_SPSC_TAIL(%rdi), %r9
    movq %r8, %r10
    subq %r9, %r10
    leaq 1(%rdx), %r11
    cmpq %r11, %r10
    jae .Lspsc_push_full
    andq %r8, %rdx
    movq %rsi, (%rcx, %rdx, 8)
    incq %r8
    movq %r8, OFF_SPSC_HEAD(%rdi)
    movl $1, %eax
    ret
.Lspsc_push_full:
    xorl %eax, %eax
    ret

.globl pm_spsc_pop
.type pm_spsc_pop, @function
.p2align 4
pm_spsc_pop:
    movq OFF_SPSC_MASK(%rdi), %rdx
    movq OFF_SPSC_SLOTS(%rdi), %rcx
    movq OFF_SPSC_TAIL(%rdi), %r8
    movq OFF_SPSC_HEAD(%rdi), %r9
    cmpq %r9, %r8
    je .Lspsc_pop_empty
    andq %r8, %rdx
    movq (%rcx, %rdx, 8), %r10
    movq %r10, (%rsi)
    incq %r8
    movq %r8, OFF_SPSC_TAIL(%rdi)
    movl $1, %eax
    ret
.Lspsc_pop_empty:
    xorl %eax, %eax
    ret

.globl pm_mpmc_push
.type pm_mpmc_push, @function
.p2align 4
pm_mpmc_push:
    movq OFF_MPMC_MASK(%rdi), %r8
    movq OFF_MPMC_SLOTS(%rdi), %r9
.Lmpmc_push_loop:
    movq OFF_MPMC_ENQ(%rdi), %rax
    movq %rax, %rcx
    andq %r8, %rcx
    shlq $4, %rcx
    leaq (%r9, %rcx), %r10
    movq (%r10), %rdx
    subq %rax, %rdx
    je .Lmpmc_push_claim
    jl .Lmpmc_push_full
    pause
    jmp .Lmpmc_push_loop
.Lmpmc_push_claim:
    leaq 1(%rax), %r11
    lock cmpxchgq %r11, OFF_MPMC_ENQ(%rdi)
    jne .Lmpmc_push_loop
    movq %rsi, 8(%r10)
    movq %r11, (%r10)
    movl $1, %eax
    ret
.Lmpmc_push_full:
    xorl %eax, %eax
    ret

.globl pm_mpmc_pop
.type pm_mpmc_pop, @function
.p2align 4
pm_mpmc_pop:
    movq OFF_MPMC_MASK(%rdi), %r8
    movq OFF_MPMC_SLOTS(%rdi), %r9
.Lmpmc_pop_loop:
    movq OFF_MPMC_DEQ(%rdi), %rax
    movq %rax, %rcx
    andq %r8, %rcx
    shlq $4, %rcx
    leaq (%r9, %rcx), %r10
    movq (%r10), %rdx
    leaq 1(%rax), %r11
    subq %r11, %rdx
    je .Lmpmc_pop_claim
    jl .Lmpmc_pop_empty
    pause
    jmp .Lmpmc_pop_loop
.Lmpmc_pop_claim:
    lock cmpxchgq %r11, OFF_MPMC_DEQ(%rdi)
    jne .Lmpmc_pop_loop
    movq 8(%r10), %rdx
    movq %rdx, (%rsi)
    leaq 1(%rax, %r8), %rcx
    movq %rcx, (%r10)
    movl $1, %eax
    ret
.Lmpmc_pop_empty:
    xorl %eax, %eax
    ret

.globl pm_ws_push
.type pm_ws_push, @function
.p2align 4
pm_ws_push:
    movq OFF_WS_MASK(%rdi), %rdx
    movq OFF_WS_BOTTOM(%rdi), %r8
    movq OFF_WS_TOP(%rdi), %r9
    movq %r8, %r10
    subq %r9, %r10
    leaq 1(%rdx), %r11
    cmpq %r11, %r10
    jge .Lws_push_full
    movq OFF_WS_SLOTS(%rdi), %rcx
    andq %r8, %rdx
    movq %rsi, (%rcx, %rdx, 8)
    incq %r8
    movq %r8, OFF_WS_BOTTOM(%rdi)
    movl $1, %eax
    ret
.Lws_push_full:
    xorl %eax, %eax
    ret

.globl pm_ws_pop
.type pm_ws_pop, @function
.p2align 4
pm_ws_pop:
    movq OFF_WS_BOTTOM(%rdi), %r8
    decq %r8
    movq %r8, OFF_WS_BOTTOM(%rdi)
    mfence
    movq OFF_WS_TOP(%rdi), %rax
    cmpq %r8, %rax
    jg .Lws_pop_empty_restore
    movq OFF_WS_MASK(%rdi), %rdx
    movq OFF_WS_SLOTS(%rdi), %rcx
    andq %r8, %rdx
    movq (%rcx, %rdx, 8), %r9
    cmpq %r8, %rax
    jl .Lws_pop_ok
    leaq 1(%rax), %r10
    lock cmpxchgq %r10, OFF_WS_TOP(%rdi)
    movq %r10, OFF_WS_BOTTOM(%rdi)
    jne .Lws_pop_fail
.Lws_pop_ok:
    movq %r9, (%rsi)
    movl $1, %eax
    ret
.Lws_pop_empty_restore:
    movq %rax, OFF_WS_BOTTOM(%rdi)
.Lws_pop_fail:
    xorl %eax, %eax
    ret

.globl pm_ws_steal
.type pm_ws_steal, @function
.p2align 4
pm_ws_steal:
    movq OFF_WS_TOP(%rdi), %rax
    mfence
    movq OFF_WS_BOTTOM(%rdi), %r8
    cmpq %r8, %rax
    jge .Lws_steal_fail
    movq OFF_WS_MASK(%rdi), %rdx
    movq OFF_WS_SLOTS(%rdi), %rcx
    andq %rax, %rdx
    movq (%rcx, %rdx, 8), %r9
    leaq 1(%rax), %r10
    lock cmpxchgq %r10, OFF_WS_TOP(%rdi)
    jne .Lws_steal_fail
    movq %r9, (%rsi)
    movl $1, %eax
    ret
.Lws_steal_fail:
    xorl %eax, %eax
    ret

.section .note.GNU-stack,"",@progbits

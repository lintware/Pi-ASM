.include "pm_asm_abi_linux_x86_64.inc"

.text

.globl pm_cntvct
.type pm_cntvct, @function
.p2align 4
pm_cntvct:
    subq $24, %rsp
    movl $SYS_CLOCK_MONOTONIC, %edi
    movq %rsp, %rsi
    call clock_gettime@PLT
    imulq $1000000000, OFF_TIMESPEC_SEC(%rsp), %rax
    addq OFF_TIMESPEC_NSEC(%rsp), %rax
    addq $24, %rsp
    ret

.globl pm_cntfrq
.type pm_cntfrq, @function
.p2align 4
pm_cntfrq:
    movl $1000000000, %eax
    ret

.globl pm_arena_alloc
.type pm_arena_alloc, @function
.p2align 4
pm_arena_alloc:
    movl $1, %eax
    testq %rdx, %rdx
    cmoveq %rax, %rdx
    leaq -1(%rdx), %rcx
    movq OFF_ARENA_OFFSET(%rdi), %r8
    addq %rcx, %r8
    notq %rcx
    andq %rcx, %r8
    leaq (%r8, %rsi), %r9
    cmpq %r8, %r9
    jb .Larena_oom
    cmpq OFF_ARENA_CAP(%rdi), %r9
    ja .Larena_oom
    movq %r9, OFF_ARENA_OFFSET(%rdi)
    cmpq OFF_ARENA_PEAK(%rdi), %r9
    jbe .Larena_peak_ok
    movq %r9, OFF_ARENA_PEAK(%rdi)
.Larena_peak_ok:
    movq OFF_ARENA_BASE(%rdi), %rax
    addq %r8, %rax
    ret
.Larena_oom:
    xorl %eax, %eax
    ret

.globl pm_arena_reset
.type pm_arena_reset, @function
.p2align 4
pm_arena_reset:
    movq $0, OFF_ARENA_OFFSET(%rdi)
    ret

.globl pm_slab_alloc
.type pm_slab_alloc, @function
.p2align 4
pm_slab_alloc:
    movabsq $0x0000ffffffffffff, %r8
    movq (%rdi), %rax
.Lslab_alloc_retry:
    movq %rax, %rcx
    andq %r8, %rcx
    testq %rcx, %rcx
    jz .Lslab_alloc_empty
    movq (%rcx), %rdx
    andq %r8, %rdx
    movq %rax, %r9
    shrq $48, %r9
    incq %r9
    shlq $48, %r9
    orq %r9, %rdx
    lock cmpxchgq %rdx, (%rdi)
    jne .Lslab_alloc_retry
    lock addq $1, OFF_SLAB_ACTIVE(%rdi)
    movq %rcx, %rax
    ret
.Lslab_alloc_empty:
    xorl %eax, %eax
    ret

.globl pm_slab_free
.type pm_slab_free, @function
.p2align 4
pm_slab_free:
    testq %rsi, %rsi
    jz .Lslab_free_done
    movabsq $0x0000ffffffffffff, %r8
    andq %r8, %rsi
    movq (%rdi), %rax
.Lslab_free_retry:
    movq %rax, %rcx
    andq %r8, %rcx
    movq %rcx, (%rsi)
    movq %rax, %rdx
    shrq $48, %rdx
    incq %rdx
    shlq $48, %rdx
    orq %rsi, %rdx
    lock cmpxchgq %rdx, (%rdi)
    jne .Lslab_free_retry
    lock subq $1, OFF_SLAB_ACTIVE(%rdi)
.Lslab_free_done:
    ret

.section .note.GNU-stack,"",@progbits

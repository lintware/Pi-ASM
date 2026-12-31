.include "pm_asm_abi_linux_x86_64.inc"

.text

.globl pm_zero
.type pm_zero, @function
.p2align 4
pm_zero:
    movq %rsi, %rdx
    xorl %esi, %esi
    jmp memset@PLT

.globl pm_zlib_unpack_once
.type pm_zlib_unpack_once, @function
.p2align 4
pm_zlib_unpack_once:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $24, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rcx, %r14
.Lzuo_spin:
    movq (%rbx), %rax
    cmpq $2, %rax
    je .Lzuo_done
    testq %rax, %rax
    jne .Lzuo_wait
    movl $1, %ecx
    lock cmpxchgq %rcx, (%rbx)
    jne .Lzuo_spin
    movq %r12, (%rsp)
    leaq 8(%rbx), %rdi
    movq %rsp, %rsi
    movq %r13, %rdx
    movq %r14, %rcx
    call uncompress@PLT
    movq $2, (%rbx)
    jmp .Lzuo_done
.Lzuo_wait:
    call sched_yield@PLT
    jmp .Lzuo_spin
.Lzuo_done:
    addq $24, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_ticks_to_ns
.type pm_ticks_to_ns, @function
.p2align 4
pm_ticks_to_ns:
    movsd .Lg_ns_per_tick(%rip), %xmm1
    xorpd %xmm0, %xmm0
    ucomisd %xmm0, %xmm1
    jne .Lttns_mul
    pushq %rbx
    movq %rdi, %rbx
    call pm_cntfrq@PLT
    movsd .Lconst_1_0(%rip), %xmm1
    testq %rax, %rax
    je .Lttns_store
    js .Lttns_freq_hi
    cvtsi2sdq %rax, %xmm2
    jmp .Lttns_div
.Lttns_freq_hi:
    movq %rax, %rdx
    shrq $1, %rax
    andl $1, %edx
    orq %rdx, %rax
    cvtsi2sdq %rax, %xmm2
    addsd %xmm2, %xmm2
.Lttns_div:
    movsd .Lconst_1e9(%rip), %xmm1
    divsd %xmm2, %xmm1
.Lttns_store:
    movsd %xmm1, .Lg_ns_per_tick(%rip)
    movq %rbx, %rdi
    popq %rbx
.Lttns_mul:
    testq %rdi, %rdi
    js .Lttns_ticks_hi
    cvtsi2sdq %rdi, %xmm0
    mulsd %xmm1, %xmm0
    ret
.Lttns_ticks_hi:
    movq %rdi, %rdx
    shrq $1, %rdi
    andl $1, %edx
    orq %rdx, %rdi
    cvtsi2sdq %rdi, %xmm0
    addsd %xmm0, %xmm0
    mulsd %xmm1, %xmm0
    ret

.globl pm_ticks_to_ms
.type pm_ticks_to_ms, @function
.p2align 4
pm_ticks_to_ms:
    subq $8, %rsp
    call pm_ticks_to_ns
    divsd .Lconst_1e6(%rip), %xmm0
    addq $8, %rsp
    ret

.globl pm_now_ms
.type pm_now_ms, @function
.p2align 4
pm_now_ms:
    subq $24, %rsp
    movq %rsp, %rdi
    xorl %esi, %esi
    call gettimeofday@PLT
    movq 8(%rsp), %rax
    cqto
    movl $1000, %ecx
    idivq %rcx
    movq (%rsp), %rcx
    imulq $1000, %rcx, %rcx
    addq %rcx, %rax
    addq $24, %rsp
    ret

.globl pm_arena_init
.type pm_arena_init, @function
.p2align 4
pm_arena_init:
    pushq %rbx
    pushq %r12
    subq $24, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq $0, (%rsp)
    movq %rsp, %rdi
    movl $PM_CACHELINE_V, %esi
    movq %r12, %rdx
    call posix_memalign@PLT
    testl %eax, %eax
    jne .Larena_init_fail
    movq (%rsp), %rcx
    movq %rcx, OFF_ARENA_BASE(%rbx)
    movq $0, OFF_ARENA_OFFSET(%rbx)
    movq %r12, OFF_ARENA_CAP(%rbx)
    movq $0, OFF_ARENA_PEAK(%rbx)
    xorl %eax, %eax
    jmp .Larena_init_ret
.Larena_init_fail:
    movl $-1, %eax
.Larena_init_ret:
    addq $24, %rsp
    popq %r12
    popq %rbx
    ret

.p2align 4
.Lfree_and_zero:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rdx, %r12
    movq (%rbx, %rsi), %rdi
    call free@PLT
    movq %rbx, %rdi
    movq %r12, %rsi
    call pm_zero
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.globl pm_arena_destroy
.type pm_arena_destroy, @function
.p2align 4
pm_arena_destroy:
    movl $OFF_ARENA_BASE, %esi
    movl $SZ_PM_ARENA, %edx
    jmp .Lfree_and_zero

.globl pm_slab_init
.type pm_slab_init, @function
.p2align 4
pm_slab_init:
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $16, %rsp
    movq %rdi, %rbx
    movl $8, %eax
    cmpq %rax, %rsi
    cmovbq %rax, %rsi
    addq $15, %rsi
    andq $-16, %rsi
    movq %rsi, %r12
    movq %rdx, %r13
    movq $0, (%rsp)
    movq %rsp, %rdi
    movl $PM_CACHELINE_V, %esi
    movq %r12, %rdx
    imulq %r13, %rdx
    call posix_memalign@PLT
    testl %eax, %eax
    jne .Lslab_init_fail
    movq (%rsp), %r8
    movabsq $0x0000ffffffffffff, %rcx
    testq %r13, %r13
    je .Lslab_init_empty
    xorl %r9d, %r9d
    movq %r8, %r10
.Lslab_init_loop:
    incq %r9
    leaq (%r10, %r12), %r11
    movq %r11, %rax
    andq %rcx, %rax
    xorl %edx, %edx
    cmpq %r13, %r9
    cmovaeq %rdx, %rax
    movq %rax, (%r10)
    movq %r11, %r10
    jb .Lslab_init_loop
    movq %r8, %rax
    andq %rcx, %rax
    jmp .Lslab_init_store
.Lslab_init_empty:
    xorl %eax, %eax
.Lslab_init_store:
    movq %r12, OFF_SLAB_STRIDE(%rbx)
    movq %r13, OFF_SLAB_CAP(%rbx)
    movq %r8, OFF_SLAB_STORAGE(%rbx)
    movq $0, OFF_SLAB_ACTIVE(%rbx)
    movq %rax, OFF_SLAB_HEAD(%rbx)
    xorl %eax, %eax
    jmp .Lslab_init_ret
.Lslab_init_fail:
    movl $-1, %eax
.Lslab_init_ret:
    addq $16, %rsp
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_slab_destroy
.type pm_slab_destroy, @function
.p2align 4
pm_slab_destroy:
    movl $OFF_SLAB_STORAGE, %esi
    movl $SZ_PM_SLAB, %edx
    jmp .Lfree_and_zero

.p2align 4
.Lalloc_pow2_aligned:
    cmpq $2, %rdi
    jb .Lpow2_null
    leaq -1(%rdi), %rax
    testq %rax, %rdi
    jne .Lpow2_null
    pushq %rbx
    subq $16, %rsp
    movq %rdi, %rbx
    imulq %rsi, %rbx
    movq $0, (%rsp)
    movq %rsp, %rdi
    movl $PM_CACHELINE_V, %esi
    movq %rbx, %rdx
    call posix_memalign@PLT
    testl %eax, %eax
    jne .Lpow2_fail
    movq (%rsp), %rdi
    movq %rbx, %rsi
    call pm_zero
    movq (%rsp), %rax
    addq $16, %rsp
    popq %rbx
    ret
.Lpow2_fail:
    xorl %eax, %eax
    addq $16, %rsp
    popq %rbx
    ret
.Lpow2_null:
    xorl %eax, %eax
    ret

.p2align 4
.Lring8_init:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rsi, %rdi
    movl $8, %esi
    call .Lalloc_pow2_aligned
    testq %rax, %rax
    je .Lr8_fail
    leaq -1(%r12), %rcx
    movq %rcx, OFF_SPSC_MASK(%rbx)
    movq %rax, OFF_SPSC_SLOTS(%rbx)
    movq $0, OFF_SPSC_HEAD(%rbx)
    movq $0, OFF_SPSC_TAIL(%rbx)
    xorl %eax, %eax
    jmp .Lr8_ret
.Lr8_fail:
    movl $-1, %eax
.Lr8_ret:
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.globl pm_spsc_init
.type pm_spsc_init, @function
.p2align 4
pm_spsc_init:
    jmp .Lring8_init

.globl pm_spsc_destroy
.type pm_spsc_destroy, @function
.p2align 4
pm_spsc_destroy:
    movl $OFF_SPSC_SLOTS, %esi
    movl $SZ_PM_SPSC, %edx
    jmp .Lfree_and_zero

.globl pm_mpmc_init
.type pm_mpmc_init, @function
.p2align 4
pm_mpmc_init:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rsi, %rdi
    movl $SZ_PM_MPMC_SLOT, %esi
    call .Lalloc_pow2_aligned
    testq %rax, %rax
    je .Lmpmc_init_fail
    xorl %ecx, %ecx
    movq %rax, %rdx
.Lmpmc_init_loop:
    movq %rcx, (%rdx)
    addq $SZ_PM_MPMC_SLOT, %rdx
    incq %rcx
    cmpq %r12, %rcx
    jb .Lmpmc_init_loop
    leaq -1(%r12), %rcx
    movq %rcx, OFF_MPMC_MASK(%rbx)
    movq %rax, OFF_MPMC_SLOTS(%rbx)
    movq $0, OFF_MPMC_ENQ(%rbx)
    movq $0, OFF_MPMC_DEQ(%rbx)
    xorl %eax, %eax
    jmp .Lmpmc_init_ret
.Lmpmc_init_fail:
    movl $-1, %eax
.Lmpmc_init_ret:
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.globl pm_mpmc_destroy
.type pm_mpmc_destroy, @function
.p2align 4
pm_mpmc_destroy:
    movl $OFF_MPMC_SLOTS, %esi
    movl $SZ_PM_MPMC, %edx
    jmp .Lfree_and_zero

.globl pm_ws_init
.type pm_ws_init, @function
.p2align 4
pm_ws_init:
    jmp .Lring8_init

.globl pm_ws_destroy
.type pm_ws_destroy, @function
.p2align 4
pm_ws_destroy:
    movl $OFF_WS_SLOTS, %esi
    movl $SZ_PM_WS, %edx
    jmp .Lfree_and_zero

.globl pm_buf_init
.type pm_buf_init, @function
.p2align 4
pm_buf_init:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movl $64, %eax
    cmpq %rax, %rsi
    cmovbq %rax, %rsi
    movq %rsi, %r12
    movq %r12, %rdi
    call malloc@PLT
    movq %rax, OFF_BUF_DATA(%rbx)
    movq $0, OFF_BUF_LEN(%rbx)
    xorl %ecx, %ecx
    testq %rax, %rax
    cmovneq %r12, %rcx
    movq %rcx, OFF_BUF_CAP(%rbx)
    je .Lbi_done
    movb $0, (%rax)
.Lbi_done:
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.globl pm_buf_free
.type pm_buf_free, @function
.p2align 4
pm_buf_free:
    movl $OFF_BUF_DATA, %esi
    movl $SZ_PM_BUF, %edx
    jmp .Lfree_and_zero

.globl pm_buf_clear
.type pm_buf_clear, @function
.p2align 4
pm_buf_clear:
    movq $0, OFF_BUF_LEN(%rdi)
    movq OFF_BUF_DATA(%rdi), %rax
    testq %rax, %rax
    je .Lbc_done
    movb $0, (%rax)
.Lbc_done:
    ret

.globl pm_buf_reserve
.type pm_buf_reserve, @function
.p2align 4
pm_buf_reserve:
    movq OFF_BUF_LEN(%rdi), %rax
    movq OFF_BUF_CAP(%rdi), %rcx
    leaq 1(%rax, %rsi), %rdx
    cmpq %rcx, %rdx
    jbe .Lbr_ok
    movl $64, %eax
    testq %rcx, %rcx
    cmovneq %rcx, %rax
.Lbr_grow:
    cmpq %rdx, %rax
    jae .Lbr_realloc
    shlq $1, %rax
    jmp .Lbr_grow
.Lbr_realloc:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rax, %r12
    movq OFF_BUF_DATA(%rbx), %rdi
    movq %r12, %rsi
    call realloc@PLT
    testq %rax, %rax
    je .Lbr_pop
    movq %rax, OFF_BUF_DATA(%rbx)
    movq %r12, OFF_BUF_CAP(%rbx)
.Lbr_pop:
    addq $8, %rsp
    popq %r12
    popq %rbx
.Lbr_ok:
    ret

.globl pm_buf_append
.type pm_buf_append, @function
.p2align 4
pm_buf_append:
    testq %rdx, %rdx
    je .Lba_ret
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %r13, %rsi
    call pm_buf_reserve
    movq OFF_BUF_DATA(%rbx), %rdi
    movq OFF_BUF_LEN(%rbx), %rax
    addq %rax, %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    call memcpy@PLT
    movq OFF_BUF_DATA(%rbx), %rax
    movq OFF_BUF_LEN(%rbx), %rcx
    addq %r13, %rcx
    movq %rcx, OFF_BUF_LEN(%rbx)
    movb $0, (%rax, %rcx)
    popq %r13
    popq %r12
    popq %rbx
.Lba_ret:
    ret

.globl pm_buf_append_cstr
.type pm_buf_append_cstr, @function
.p2align 4
pm_buf_append_cstr:
    testq %rsi, %rsi
    je .Lbac_ret
    movq %rsi, %rdx
.Lbac_len:
    cmpb $0, (%rdx)
    leaq 1(%rdx), %rdx
    jne .Lbac_len
    subq %rsi, %rdx
    decq %rdx
    jmp pm_buf_append
.Lbac_ret:
    ret

.globl pm_buf_append_char
.type pm_buf_append_char, @function
.p2align 4
pm_buf_append_char:
    movq OFF_BUF_DATA(%rdi), %rax
    movq OFF_BUF_LEN(%rdi), %rcx
    movq OFF_BUF_CAP(%rdi), %rdx
    leaq 2(%rcx), %r8
    cmpq %rdx, %r8
    ja .Lbach_slow
    movb %sil, (%rax, %rcx)
    incq %rcx
    movb $0, (%rax, %rcx)
    movq %rcx, OFF_BUF_LEN(%rdi)
    ret
.Lbach_slow:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movl %esi, %r12d
    movl $1, %esi
    call pm_buf_reserve
    movq OFF_BUF_DATA(%rbx), %rax
    movq OFF_BUF_LEN(%rbx), %rcx
    movb %r12b, (%rax, %rcx)
    incq %rcx
    movb $0, (%rax, %rcx)
    movq %rcx, OFF_BUF_LEN(%rbx)
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.globl pm_buf_append_u64
.type pm_buf_append_u64, @function
.p2align 4
pm_buf_append_u64:
    subq $40, %rsp
    leaq 32(%rsp), %r8
    movq %r8, %rcx
    movq %rsi, %rax
    movl $10, %r9d
.Lbu64_loop:
    xorl %edx, %edx
    divq %r9
    addb $0x30, %dl
    decq %rcx
    movb %dl, (%rcx)
    testq %rax, %rax
    jne .Lbu64_loop
    movq %rcx, %rsi
    movq %r8, %rdx
    subq %rcx, %rdx
    call pm_buf_append
    addq $40, %rsp
    ret

.globl pm_buf_append_i64
.type pm_buf_append_i64, @function
.p2align 4
pm_buf_append_i64:
    testq %rsi, %rsi
    js .Lbai64_neg
    jmp pm_buf_append_u64
.Lbai64_neg:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    negq %r12
    movl $0x2d, %esi
    call pm_buf_append_char
    movq %rbx, %rdi
    movq %r12, %rsi
    call pm_buf_append_u64
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.globl pm_buf_append_json_str
.type pm_buf_append_json_str, @function
.p2align 4
pm_buf_append_json_str:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    leaq (%r13, %r13, 2), %rsi
    leaq 2(%rsi, %rsi), %rsi
    call pm_buf_reserve
    movq OFF_BUF_DATA(%rbx), %rax
    movq OFF_BUF_LEN(%rbx), %rcx
    movq OFF_BUF_CAP(%rbx), %rsi
    movb $0x22, (%rax, %rcx)
    incq %rcx
    movq %rcx, OFF_BUF_LEN(%rbx)
    leaq (%rax, %rcx), %rdi
    subq %rcx, %rsi
    subq $2, %rsi
    movq %r12, %rdx
    movq %r13, %rcx
    call pm_json_escape_copy@PLT
    movq OFF_BUF_DATA(%rbx), %rdx
    movq OFF_BUF_LEN(%rbx), %rcx
    addq %rax, %rcx
    movb $0x22, (%rdx, %rcx)
    incq %rcx
    movb $0, (%rdx, %rcx)
    movq %rcx, OFF_BUF_LEN(%rbx)
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_buf_append_fmt
.type pm_buf_append_fmt, @function
.p2align 4
pm_buf_append_fmt:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $528, %rsp
    movq %rdi, 352(%rsp)
    movq %rsi, 360(%rsp)
    movq %rdx, 368(%rsp)
    movq %rcx, 376(%rsp)
    movq %r8, 384(%rsp)
    movq %r9, 392(%rsp)
    movaps %xmm0, 400(%rsp)
    movaps %xmm1, 416(%rsp)
    movaps %xmm2, 432(%rsp)
    movaps %xmm3, 448(%rsp)
    movaps %xmm4, 464(%rsp)
    movaps %xmm5, 480(%rsp)
    movaps %xmm6, 496(%rsp)
    movaps %xmm7, 512(%rsp)
    movq %rdi, %rbx
    movq %rsi, %r12
    leaq 16(%rbp), %r13
    leaq 352(%rsp), %r14
    movl $16, 320(%rsp)
    movl $48, 324(%rsp)
    movq %r13, 328(%rsp)
    movq %r14, 336(%rsp)
    movq %rsp, %rdi
    movl $320, %esi
    movq %r12, %rdx
    leaq 320(%rsp), %rcx
    call vsnprintf@PLT
    testl %eax, %eax
    jle .Lbaf_done
    cmpl $320, %eax
    jae .Lbaf_grow
    movq %rbx, %rdi
    movq %rsp, %rsi
    movslq %eax, %rdx
    call pm_buf_append
    jmp .Lbaf_done
.Lbaf_grow:
    movslq %eax, %r13
    movq %rbx, %rdi
    movq %r13, %rsi
    call pm_buf_reserve
    movq OFF_BUF_CAP(%rbx), %rax
    movq OFF_BUF_LEN(%rbx), %rcx
    subq %rcx, %rax
    cmpq %r13, %rax
    jbe .Lbaf_trunc
    movl $16, 320(%rsp)
    movl $48, 324(%rsp)
    leaq 16(%rbp), %rax
    movq %rax, 328(%rsp)
    movq %r14, 336(%rsp)
    movq OFF_BUF_DATA(%rbx), %rdi
    addq %rcx, %rdi
    leaq 1(%r13), %rsi
    movq %r12, %rdx
    leaq 320(%rsp), %rcx
    call vsnprintf@PLT
    testl %eax, %eax
    jle .Lbaf_done
    movslq %eax, %rax
    cmpq %r13, %rax
    cmovaq %r13, %rax
    addq %rax, OFF_BUF_LEN(%rbx)
    jmp .Lbaf_done
.Lbaf_trunc:
    movq %rbx, %rdi
    movq %rsp, %rsi
    movl $319, %edx
    call pm_buf_append
.Lbaf_done:
    addq $528, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_write_all
.type pm_write_all, @function
.p2align 4
pm_write_all:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $8, %rsp
    movl %edi, %ebx
    movq %rsi, %r12
    movq %rdx, %r13
    xorl %r14d, %r14d
.Lwa_loop:
    cmpq %r13, %r14
    jae .Lwa_ok
    movl %ebx, %edi
    leaq (%r12, %r14), %rsi
    movq %r13, %rdx
    subq %r14, %rdx
    call write@PLT
    testq %rax, %rax
    jg .Lwa_adv
    je .Lwa_ok
    call __errno_location@PLT
    movl (%rax), %eax
    cmpl $SYS_EINTR, %eax
    je .Lwa_loop
    jmp .Lwa_ret
.Lwa_adv:
    addq %rax, %r14
    jmp .Lwa_loop
.Lwa_ok:
    xorl %eax, %eax
.Lwa_ret:
    addq $8, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.section .rodata
.p2align 3
.Lconst_1_0:
    .double 1.0
.Lconst_1e9:
    .double 1000000000.0
.Lconst_1e6:
    .double 1000000.0

.bss
.p2align 3
.Lg_ns_per_tick:
    .skip 8

.section .note.GNU-stack,"",@progbits

.include "pm_asm_abi_linux_riscv64.inc"

.text

.globl pm_cntvct
.p2align 2
pm_cntvct:
    addi sp, sp, -32
    sd ra, 24(sp)
    li a0, SYS_CLOCK_MONOTONIC
    mv a1, sp
    call clock_gettime
    ld t0, OFF_TIMESPEC_SEC(sp)
    ld t1, OFF_TIMESPEC_NSEC(sp)
    li t2, 1000000000
    mul t0, t0, t2
    add a0, t0, t1
    ld ra, 24(sp)
    addi sp, sp, 32
    ret

.globl pm_cntfrq
.p2align 2
pm_cntfrq:
    li a0, 1000000000
    ret

.globl pm_arena_alloc
.p2align 2
pm_arena_alloc:
    bnez a2, Larena_aok
    li a2, 1
Larena_aok:
    addi t0, a2, -1
    ld t1, OFF_ARENA_OFFSET(a0)
    add t2, t1, t0
    not t0, t0
    and t2, t2, t0
    add t3, t2, a1
    ld t4, OFF_ARENA_CAP(a0)
    bltu t4, t3, Larena_oom
    sd t3, OFF_ARENA_OFFSET(a0)
    ld t5, OFF_ARENA_PEAK(a0)
    bgeu t5, t3, Larena_np
    sd t3, OFF_ARENA_PEAK(a0)
Larena_np:
    ld t6, OFF_ARENA_BASE(a0)
    add a0, t6, t2
    ret
Larena_oom:
    li a0, 0
    ret

.globl pm_arena_reset
.p2align 2
pm_arena_reset:
    sd zero, OFF_ARENA_OFFSET(a0)
    ret

.globl pm_slab_alloc
.p2align 2
pm_slab_alloc:
Lslab_alloc_retry:
    lr.d.aq t0, (a0)
    slli t1, t0, 16
    srli t1, t1, 16
    beqz t1, Lslab_alloc_empty
    ld t2, 0(t1)
    slli t2, t2, 16
    srli t2, t2, 16
    srli t3, t0, 48
    addi t3, t3, 1
    slli t3, t3, 48
    or t2, t2, t3
    sc.d.rl t4, t2, (a0)
    bnez t4, Lslab_alloc_retry
    addi t5, a0, OFF_SLAB_ACTIVE
    li t6, 1
    amoadd.d.aqrl zero, t6, (t5)
    mv a0, t1
    ret
Lslab_alloc_empty:
    li a0, 0
    ret

.globl pm_slab_free
.p2align 2
pm_slab_free:
    beqz a1, Lslab_free_done
    slli t1, a1, 16
    srli t1, t1, 16
Lslab_free_retry:
    lr.d.aq t0, (a0)
    slli t2, t0, 16
    srli t2, t2, 16
    sd t2, 0(t1)
    srli t3, t0, 48
    addi t3, t3, 1
    slli t3, t3, 48
    or t4, t1, t3
    sc.d.rl t5, t4, (a0)
    bnez t5, Lslab_free_retry
    addi t5, a0, OFF_SLAB_ACTIVE
    li t6, -1
    amoadd.d.aqrl zero, t6, (t5)
Lslab_free_done:
    ret

.section .note.GNU-stack,"",@progbits

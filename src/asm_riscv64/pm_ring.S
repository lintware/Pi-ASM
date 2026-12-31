.text

.globl pm_spsc_push
.p2align 2
pm_spsc_push:
    ld t0, 0(a0)
    ld t1, 8(a0)
    ld t2, 128(a0)
    ld t3, 256(a0)
    fence r, rw
    sub t4, t2, t3
    addi t5, t0, 1
    bgeu t4, t5, Lspsc_push_full
    and t6, t2, t0
    slli t6, t6, 3
    add t6, t1, t6
    sd a1, 0(t6)
    addi t2, t2, 1
    fence rw, w
    sd t2, 128(a0)
    li a0, 1
    ret
Lspsc_push_full:
    li a0, 0
    ret

.globl pm_spsc_pop
.p2align 2
pm_spsc_pop:
    ld t0, 0(a0)
    ld t1, 8(a0)
    ld t2, 256(a0)
    ld t3, 128(a0)
    fence r, rw
    beq t2, t3, Lspsc_pop_empty
    and t4, t2, t0
    slli t4, t4, 3
    add t4, t1, t4
    ld t5, 0(t4)
    sd t5, 0(a1)
    addi t2, t2, 1
    fence rw, w
    sd t2, 256(a0)
    li a0, 1
    ret
Lspsc_pop_empty:
    li a0, 0
    ret

.globl pm_mpmc_push
.p2align 2
pm_mpmc_push:
    ld t0, 0(a0)
    ld t1, 8(a0)
    addi t2, a0, 128
Lmpmc_push_loop:
    lr.d.aq t3, (t2)
    and t4, t3, t0
    slli t4, t4, 4
    add t4, t1, t4
    ld t5, 0(t4)
    fence r, rw
    sub t6, t5, t3
    beqz t6, Lmpmc_push_claim
    bltz t6, Lmpmc_push_full
    j Lmpmc_push_loop
Lmpmc_push_claim:
    addi a2, t3, 1
    sc.d.rl a3, a2, (t2)
    bnez a3, Lmpmc_push_loop
    sd a1, 8(t4)
    fence rw, w
    sd a2, 0(t4)
    li a0, 1
    ret
Lmpmc_push_full:
    li a0, 0
    ret

.globl pm_mpmc_pop
.p2align 2
pm_mpmc_pop:
    ld t0, 0(a0)
    ld t1, 8(a0)
    addi t2, a0, 256
Lmpmc_pop_loop:
    lr.d.aq t3, (t2)
    and t4, t3, t0
    slli t4, t4, 4
    add t4, t1, t4
    ld t5, 0(t4)
    fence r, rw
    addi a2, t3, 1
    sub t6, t5, a2
    beqz t6, Lmpmc_pop_claim
    bltz t6, Lmpmc_pop_empty
    j Lmpmc_pop_loop
Lmpmc_pop_claim:
    sc.d.rl a3, a2, (t2)
    bnez a3, Lmpmc_pop_loop
    ld a4, 8(t4)
    sd a4, 0(a1)
    add a5, t3, t0
    addi a5, a5, 1
    fence rw, w
    sd a5, 0(t4)
    li a0, 1
    ret
Lmpmc_pop_empty:
    li a0, 0
    ret

.globl pm_ws_push
.p2align 2
pm_ws_push:
    ld t0, 0(a0)
    ld t1, 128(a0)
    ld t2, 256(a0)
    fence r, rw
    sub t3, t1, t2
    addi t4, t0, 1
    bge t3, t4, Lws_push_full
    ld t5, 8(a0)
    and t6, t1, t0
    slli t6, t6, 3
    add t6, t5, t6
    sd a1, 0(t6)
    addi t1, t1, 1
    fence rw, w
    sd t1, 128(a0)
    li a0, 1
    ret
Lws_push_full:
    li a0, 0
    ret

.globl pm_ws_pop
.p2align 2
pm_ws_pop:
    addi t0, a0, 128
    addi t1, a0, 256
    ld t2, 0(t0)
    addi t2, t2, -1
    sd t2, 0(t0)
    fence rw, rw
    ld t3, 0(t1)
    fence r, rw
    blt t2, t3, Lws_pop_empty_restore
    ld t4, 0(a0)
    ld t5, 8(a0)
    and t6, t2, t4
    slli t6, t6, 3
    add t6, t5, t6
    ld a2, 0(t6)
    blt t3, t2, Lws_pop_ok
    addi a3, t3, 1
Lws_pop_cas:
    lr.d.aq a4, (t1)
    bne a4, t3, Lws_pop_cas_fail
    sc.d.rl a5, a3, (t1)
    bnez a5, Lws_pop_cas
    sd a3, 0(t0)
    j Lws_pop_ok
Lws_pop_cas_fail:
    sd a3, 0(t0)
    li a0, 0
    ret
Lws_pop_ok:
    sd a2, 0(a1)
    li a0, 1
    ret
Lws_pop_empty_restore:
    sd t3, 0(t0)
    li a0, 0
    ret

.globl pm_ws_steal
.p2align 2
pm_ws_steal:
    addi t0, a0, 256
    addi t1, a0, 128
Lws_steal_try:
    lr.d.aq t2, (t0)
    fence rw, rw
    ld t3, 0(t1)
    fence r, rw
    bge t2, t3, Lws_steal_fail
    ld t4, 0(a0)
    ld t5, 8(a0)
    and t6, t2, t4
    slli t6, t6, 3
    add t6, t5, t6
    ld a2, 0(t6)
    addi a3, t2, 1
    sc.d.rl a4, a3, (t0)
    bnez a4, Lws_steal_fail
    sd a2, 0(a1)
    li a0, 1
    ret
Lws_steal_fail:
    li a0, 0
    ret

.section .note.GNU-stack,"",@progbits

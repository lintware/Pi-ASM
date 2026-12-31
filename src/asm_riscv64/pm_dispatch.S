.text

.globl pm_tool_dispatch_asm
.p2align 2
pm_tool_dispatch_asm:
    ld a4, 0(a0)
    ld a5, 8(a0)
    beqz a4, Ltd_miss
    slli a3, a3, 32
    srli a3, a3, 32
    bnez a1, Ltd_go
    li a1, 1
Ltd_go:
    and a6, a1, a5
    slli t0, a6, 5
    add a7, a4, t0
    mv t6, a5
Ltd_probe:
    ld t1, 0(a7)
    beqz t1, Ltd_miss
    bne t1, a1, Ltd_next
    lwu t2, 16(a7)
    bne t2, a3, Ltd_next
    ld t3, 8(a7)
    mv t4, zero
Ltd_cmp:
    beq t4, a3, Ltd_hit
    add t0, t3, t4
    lbu t1, 0(t0)
    add t0, a2, t4
    lbu t5, 0(t0)
    bne t1, t5, Ltd_next
    addi t4, t4, 1
    j Ltd_cmp
Ltd_hit:
    lw a0, 20(a7)
    ret
Ltd_next:
    beqz t6, Ltd_miss
    addi t6, t6, -1
    addi a6, a6, 1
    and a6, a6, a5
    slli t0, a6, 5
    add a7, a4, t0
    j Ltd_probe
Ltd_miss:
    li a0, -1
    ret

.section .note.GNU-stack,"",@progbits

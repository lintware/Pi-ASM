.text

.globl pm_fnv1a64
.p2align 2
pm_fnv1a64:
    li t0, 0xcbf29ce484222325
    li t1, 0x100000001b3
    beqz a1, Lfnv_done
Lfnv_loop:
    lbu t2, 0(a0)
    addi a0, a0, 1
    xor t0, t0, t2
    mul t0, t0, t1
    addi a1, a1, -1
    bnez a1, Lfnv_loop
Lfnv_done:
    mv a0, t0
    ret

.globl pm_wyhash64
.p2align 2
pm_wyhash64:
    li t0, 0xa076243f5a786365
    li t1, 0xe703037078bd642f
    xor t2, t0, a1
    li t3, 8
    bltu a1, t3, Lwy_tail
Lwy_loop8:
    lbu t4, 0(a0)
    lbu t5, 1(a0)
    slli t5, t5, 8
    or t4, t4, t5
    lbu t5, 2(a0)
    slli t5, t5, 16
    or t4, t4, t5
    lbu t5, 3(a0)
    slli t5, t5, 24
    or t4, t4, t5
    lbu t5, 4(a0)
    slli t5, t5, 32
    or t4, t4, t5
    lbu t5, 5(a0)
    slli t5, t5, 40
    or t4, t4, t5
    lbu t5, 6(a0)
    slli t5, t5, 48
    or t4, t4, t5
    lbu t5, 7(a0)
    slli t5, t5, 56
    or t4, t4, t5
    addi a0, a0, 8
    xor t4, t4, t1
    xor t2, t2, t4
    mul t5, t2, t0
    mulhu t6, t2, t0
    xor t2, t5, t6
    addi a1, a1, -8
    bgeu a1, t3, Lwy_loop8
Lwy_tail:
    beqz a1, Lwy_fin
    li t4, 0
    li t5, 0
Lwy_tail_byte:
    lbu t6, 0(a0)
    addi a0, a0, 1
    sll t6, t6, t5
    or t4, t4, t6
    addi t5, t5, 8
    addi a1, a1, -1
    bnez a1, Lwy_tail_byte
    xor t2, t2, t4
Lwy_fin:
    xor t2, t2, t1
    mul t5, t2, t0
    mulhu t6, t2, t0
    xor a0, t5, t6
    ret

.globl pm_crc32c_hw
.p2align 2
pm_crc32c_hw:
    not a2, a2
    slli a2, a2, 32
    srli a2, a2, 32
    li t0, 0x82f63b78
    beqz a1, Lcrc_done
Lcrc_byte:
    lbu t1, 0(a0)
    addi a0, a0, 1
    xor a2, a2, t1
    li t2, 8
Lcrc_bit:
    andi t3, a2, 1
    srli a2, a2, 1
    neg t3, t3
    and t3, t3, t0
    xor a2, a2, t3
    addi t2, t2, -1
    bnez t2, Lcrc_bit
    addi a1, a1, -1
    bnez a1, Lcrc_byte
Lcrc_done:
    not a0, a2
    sext.w a0, a0
    ret

.globl pm_neon_memchr
.p2align 2
pm_neon_memchr:
    andi a2, a2, 0xff
    beqz a1, Lmc_notfound
Lmc_loop:
    lbu t0, 0(a0)
    beq t0, a2, Lmc_ret
    addi a0, a0, 1
    addi a1, a1, -1
    bnez a1, Lmc_loop
Lmc_notfound:
    li a0, 0
Lmc_ret:
    ret

.globl pm_neon_count_byte
.p2align 2
pm_neon_count_byte:
    andi a2, a2, 0xff
    li t0, 0
    beqz a1, Lcb_done
Lcb_loop:
    lbu t1, 0(a0)
    addi a0, a0, 1
    bne t1, a2, Lcb_next
    addi t0, t0, 1
Lcb_next:
    addi a1, a1, -1
    bnez a1, Lcb_loop
Lcb_done:
    mv a0, t0
    ret

.globl pm_neon_memeq
.p2align 2
pm_neon_memeq:
    beqz a2, Lmeq_yes
    or t0, a0, a1
    andi t0, t0, 7
    bnez t0, Lmeq_byte
    li t1, 8
    bltu a2, t1, Lmeq_byte
Lmeq_8:
    ld t2, 0(a0)
    ld t3, 0(a1)
    bne t2, t3, Lmeq_no
    addi a0, a0, 8
    addi a1, a1, 8
    addi a2, a2, -8
    bgeu a2, t1, Lmeq_8
    beqz a2, Lmeq_yes
Lmeq_byte:
    lbu t2, 0(a0)
    lbu t3, 0(a1)
    bne t2, t3, Lmeq_no
    addi a0, a0, 1
    addi a1, a1, 1
    addi a2, a2, -1
    bnez a2, Lmeq_byte
Lmeq_yes:
    li a0, 1
    ret
Lmeq_no:
    li a0, 0
    ret

.globl pm_neon_find_substr
.p2align 2
pm_neon_find_substr:
    beqz a3, Lfs_zero
    bltu a1, a3, Lfs_none
    li t0, 1
    bne a3, t0, Lfs_multi
    lbu t1, 0(a2)
    li t2, 0
Lfs_single:
    add t3, a0, t2
    lbu t4, 0(t3)
    beq t4, t1, Lfs_found_t2
    addi t2, t2, 1
    bltu t2, a1, Lfs_single
    li a0, -1
    ret
Lfs_found_t2:
    mv a0, t2
    ret
Lfs_zero:
    li a0, 0
    ret
Lfs_multi:
    addi t0, a3, -1
    lbu t1, 0(a2)
    add t2, a2, t0
    lbu t2, 0(t2)
    sub t3, a1, a3
    addi t3, t3, 1
    li t4, 0
    add t5, a0, t0
Lfs_loop:
    bgeu t4, t3, Lfs_none
    add t6, a0, t4
    lbu a4, 0(t6)
    bne a4, t1, Lfs_next
    add a5, t5, t4
    lbu a4, 0(a5)
    bne a4, t2, Lfs_next
    li a6, 1
Lfs_verify:
    bgeu a6, t0, Lfs_found
    add a5, t6, a6
    lbu a4, 0(a5)
    add a5, a2, a6
    lbu a7, 0(a5)
    bne a4, a7, Lfs_next
    addi a6, a6, 1
    j Lfs_verify
Lfs_next:
    addi t4, t4, 1
    j Lfs_loop
Lfs_found:
    mv a0, t4
    ret
Lfs_none:
    li a0, -1
    ret

.globl pm_neon_to_lower
.p2align 2
pm_neon_to_lower:
    beqz a2, Ltl_done
    li t0, 0x41
    li t1, 25
Ltl_loop:
    lbu t2, 0(a1)
    addi a1, a1, 1
    sub t3, t2, t0
    bltu t1, t3, Ltl_st
    ori t2, t2, 0x20
Ltl_st:
    sb t2, 0(a0)
    addi a0, a0, 1
    addi a2, a2, -1
    bnez a2, Ltl_loop
Ltl_done:
    ret

.section .note.GNU-stack,"",@progbits

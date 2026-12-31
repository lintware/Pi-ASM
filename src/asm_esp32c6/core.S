.section .text, "ax", @progbits

.globl pm_core_init
.p2align 2
pm_core_init:
    addi sp, sp, -16
    sw ra, 12(sp)
    call pm_crc32c_init
    la a0, g_arena
    la a1, g_arena_mem
    li a2, 65536
    call pm_arena_init
    la a0, g_agent_ring
    la a1, g_agent_ring_slots
    li a2, 16
    call pm_ring_init
    lw ra, 12(sp)
    addi sp, sp, 16
    ret

.globl pm_arena_init
.p2align 2
pm_arena_init:
    sw a1, 0(a0)
    sw zero, 4(a0)
    sw a2, 8(a0)
    sw zero, 12(a0)
    ret

.globl pm_arena_alloc
.p2align 2
pm_arena_alloc:
    bnez a2, Larena_align_ok
    li a2, 1
Larena_align_ok:
    addi t0, a2, -1
    lw t6, 0(a0)
    lw t1, 4(a0)
    add t2, t6, t1
    add t3, t2, t0
    bltu t3, t2, Larena_oom
    not t0, t0
    and t3, t3, t0
    sub t2, t3, t6
    add t4, t2, a1
    bltu t4, t2, Larena_oom
    lw t5, 8(a0)
    bgtu t4, t5, Larena_oom
    sw t4, 4(a0)
    lw t5, 12(a0)
    bleu t4, t5, Larena_nopeak
    sw t4, 12(a0)
Larena_nopeak:
    mv a0, t3
    ret
Larena_oom:
    li a0, 0
    ret

.globl pm_arena_reset
.p2align 2
pm_arena_reset:
    sw zero, 4(a0)
    ret

.globl pm_ring_init
.p2align 2
pm_ring_init:
    addi t0, a2, -1
    sw t0, 0(a0)
    sw a1, 4(a0)
    sw zero, 8(a0)
    sw zero, 12(a0)
    sw zero, 16(a0)
    sw zero, 20(a0)
    ret

.globl pm_ring_push
.p2align 2
pm_ring_push:
    lw t0, 0(a0)
    lw t1, 8(a0)
    lw t2, 12(a0)
    fence r, r
    sub t3, t1, t2
    addi t4, t0, 1
    bgeu t3, t4, Lring_full
    and t5, t1, t0
    slli t5, t5, 2
    lw t6, 4(a0)
    add t6, t6, t5
    sw a1, 0(t6)
    fence w, w
    addi t1, t1, 1
    sw t1, 8(a0)
    lw t2, 16(a0)
    addi t2, t2, 1
    sw t2, 16(a0)
    li a0, 1
    ret
Lring_full:
    li a0, 0
    ret

.globl pm_ring_pop
.p2align 2
pm_ring_pop:
    lw t0, 0(a0)
    lw t1, 12(a0)
    lw t2, 8(a0)
    fence r, r
    beq t1, t2, Lring_empty
    and t3, t1, t0
    slli t3, t3, 2
    lw t4, 4(a0)
    add t4, t4, t3
    lw t5, 0(t4)
    beqz a1, Lring_pop_ns
    sw t5, 0(a1)
Lring_pop_ns:
    fence r, w
    addi t1, t1, 1
    sw t1, 12(a0)
    lw t2, 20(a0)
    addi t2, t2, 1
    sw t2, 20(a0)
    li a0, 1
    ret
Lring_empty:
    li a0, 0
    ret

.globl pm_fnv1a64
.p2align 2
pm_fnv1a64:
    li t0, 0x84222325
    li t1, 0xcbf29ce4
    li t2, 0x1b3
Lfnv_loop:
    beqz a1, Lfnv_done
    lbu t3, 0(a0)
    xor t0, t0, t3
    mul t4, t0, t2
    mulhu t5, t0, t2
    mul t6, t1, t2
    slli t3, t0, 8
    add t1, t5, t6
    add t1, t1, t3
    mv t0, t4
    addi a0, a0, 1
    addi a1, a1, -1
    j Lfnv_loop
Lfnv_done:
    mv a0, t0
    mv a1, t1
    ret

.globl pm_crc32c_init
.p2align 2
pm_crc32c_init:
    la t0, g_crc32c_tab
    li t1, 0
    li t2, 256
    li t3, 0x82F63B78
Lcrc_i_loop:
    mv t4, t1
    li t5, 8
Lcrc_bit_loop:
    andi t6, t4, 1
    srli t4, t4, 1
    beqz t6, Lcrc_no_xor
    xor t4, t4, t3
Lcrc_no_xor:
    addi t5, t5, -1
    bnez t5, Lcrc_bit_loop
    sw t4, 0(t0)
    addi t0, t0, 4
    addi t1, t1, 1
    bltu t1, t2, Lcrc_i_loop
    ret

.globl pm_crc32c
.p2align 2
pm_crc32c:
    not t0, a2
    la t1, g_crc32c_tab
Lcrc_loop:
    beqz a1, Lcrc_done
    lbu t2, 0(a0)
    xor t2, t2, t0
    andi t2, t2, 0xFF
    slli t2, t2, 2
    add t3, t1, t2
    lw t4, 0(t3)
    srli t0, t0, 8
    xor t0, t0, t4
    addi a0, a0, 1
    addi a1, a1, -1
    j Lcrc_loop
Lcrc_done:
    not a0, t0
    ret

.globl pm_sha256_init
.p2align 2
pm_sha256_init:
    la t0, Lsha256_iv
    li t1, 8
    mv t2, a0
Lsha_init_loop:
    lw t3, 0(t0)
    sw t3, 0(t2)
    addi t0, t0, 4
    addi t2, t2, 4
    addi t1, t1, -1
    bnez t1, Lsha_init_loop
    sw zero, 32(a0)
    sw zero, 36(a0)
    sw zero, 40(a0)
    ret

.globl pm_sha256_transform
.p2align 2
pm_sha256_transform:
    addi sp, sp, -320
    sw ra, 316(sp)
    sw s0, 312(sp)
    sw s1, 308(sp)
    sw s2, 304(sp)
    sw s3, 300(sp)
    sw s4, 296(sp)
    sw s5, 292(sp)
    sw s6, 288(sp)
    sw s7, 284(sp)
    sw s8, 280(sp)
    sw s9, 276(sp)
    sw s10, 272(sp)
    sw s11, 268(sp)

    mv s8, a0
    mv t0, sp
    mv t1, a1
    li t2, 16
Lsha_load_w:
    lbu t3, 0(t1)
    lbu t4, 1(t1)
    lbu t5, 2(t1)
    lbu t6, 3(t1)
    slli t3, t3, 24
    slli t4, t4, 16
    slli t5, t5, 8
    or t3, t3, t4
    or t3, t3, t5
    or t3, t3, t6
    sw t3, 0(t0)
    addi t0, t0, 4
    addi t1, t1, 4
    addi t2, t2, -1
    bnez t2, Lsha_load_w

    addi t0, sp, 64
    li t2, 48
Lsha_exp_w:
    lw t3, -60(t0)
    srli t4, t3, 7
    slli t5, t3, 25
    or t4, t4, t5
    srli t5, t3, 18
    slli t6, t3, 14
    or t5, t5, t6
    xor t4, t4, t5
    srli t5, t3, 3
    xor t4, t4, t5

    lw t3, -8(t0)
    srli t5, t3, 17
    slli t6, t3, 15
    or t5, t5, t6
    srli t6, t3, 19
    slli a2, t3, 13
    or t6, t6, a2
    xor t5, t5, t6
    srli t6, t3, 10
    xor t5, t5, t6

    lw t3, -64(t0)
    lw t6, -28(t0)
    add t3, t3, t4
    add t3, t3, t6
    add t3, t3, t5
    sw t3, 0(t0)
    addi t0, t0, 4
    addi t2, t2, -1
    bnez t2, Lsha_exp_w

    lw s0, 0(s8)
    lw s1, 4(s8)
    lw s2, 8(s8)
    lw s3, 12(s8)
    lw s4, 16(s8)
    lw s5, 20(s8)
    lw s6, 24(s8)
    lw s7, 28(s8)

    mv s9, sp
    la s10, Lsha256_k
    li s11, 64
Lsha_round:
    srli t0, s4, 6
    slli t1, s4, 26
    or t2, t0, t1
    srli t0, s4, 11
    slli t1, s4, 21
    or t0, t0, t1
    xor t2, t2, t0
    srli t0, s4, 25
    slli t1, s4, 7
    or t0, t0, t1
    xor t2, t2, t0

    and t0, s4, s5
    not t1, s4
    and t1, t1, s6
    xor t0, t0, t1

    lw t3, 0(s10)
    lw t4, 0(s9)
    add t3, t3, t4
    add t3, t3, s7
    add t3, t3, t2
    add t3, t3, t0

    srli t0, s0, 2
    slli t1, s0, 30
    or t4, t0, t1
    srli t0, s0, 13
    slli t1, s0, 19
    or t0, t0, t1
    xor t4, t4, t0
    srli t0, s0, 22
    slli t1, s0, 10
    or t0, t0, t1
    xor t4, t4, t0

    and t0, s0, s1
    and t1, s0, s2
    xor t0, t0, t1
    and t1, s1, s2
    xor t0, t0, t1
    add t5, t4, t0

    mv s7, s6
    mv s6, s5
    mv s5, s4
    add s4, s3, t3
    mv s3, s2
    mv s2, s1
    mv s1, s0
    add s0, t3, t5

    addi s9, s9, 4
    addi s10, s10, 4
    addi s11, s11, -1
    bnez s11, Lsha_round

    lw t0, 0(s8)
    add t0, t0, s0
    sw t0, 0(s8)
    lw t0, 4(s8)
    add t0, t0, s1
    sw t0, 4(s8)
    lw t0, 8(s8)
    add t0, t0, s2
    sw t0, 8(s8)
    lw t0, 12(s8)
    add t0, t0, s3
    sw t0, 12(s8)
    lw t0, 16(s8)
    add t0, t0, s4
    sw t0, 16(s8)
    lw t0, 20(s8)
    add t0, t0, s5
    sw t0, 20(s8)
    lw t0, 24(s8)
    add t0, t0, s6
    sw t0, 24(s8)
    lw t0, 28(s8)
    add t0, t0, s7
    sw t0, 28(s8)

    lw s11, 268(sp)
    lw s10, 272(sp)
    lw s9, 276(sp)
    lw s8, 280(sp)
    lw s7, 284(sp)
    lw s6, 288(sp)
    lw s5, 292(sp)
    lw s4, 296(sp)
    lw s3, 300(sp)
    lw s2, 304(sp)
    lw s1, 308(sp)
    lw s0, 312(sp)
    lw ra, 316(sp)
    addi sp, sp, 320
    ret

.globl pm_sha256_update
.p2align 2
pm_sha256_update:
    addi sp, sp, -32
    sw ra, 28(sp)
    sw s0, 24(sp)
    sw s1, 20(sp)
    sw s2, 16(sp)
    mv s0, a0
    mv s1, a1
    mv s2, a2

    lw t0, 32(s0)
    add t1, t0, s2
    sw t1, 32(s0)
    bgeu t1, t0, Lsha_upd_nocarry
    lw t2, 36(s0)
    addi t2, t2, 1
    sw t2, 36(s0)
Lsha_upd_nocarry:
    lw t3, 40(s0)
Lsha_upd_loop:
    beqz s2, Lsha_upd_done
    bnez t3, Lsha_upd_fill
    li t4, 64
    bltu s2, t4, Lsha_upd_fill
    mv a0, s0
    mv a1, s1
    call pm_sha256_transform
    addi s1, s1, 64
    addi s2, s2, -64
    li t3, 0
    j Lsha_upd_loop
Lsha_upd_fill:
    addi t5, s0, 44
    add t5, t5, t3
    lbu t6, 0(s1)
    sb t6, 0(t5)
    addi s1, s1, 1
    addi s2, s2, -1
    addi t3, t3, 1
    li t4, 64
    bltu t3, t4, Lsha_upd_loop
    mv a0, s0
    addi a1, s0, 44
    call pm_sha256_transform
    li t3, 0
    j Lsha_upd_loop
Lsha_upd_done:
    sw t3, 40(s0)
    lw s2, 16(sp)
    lw s1, 20(sp)
    lw s0, 24(sp)
    lw ra, 28(sp)
    addi sp, sp, 32
    ret

.globl pm_sha256_final
.p2align 2
pm_sha256_final:
    addi sp, sp, -32
    sw ra, 28(sp)
    sw s0, 24(sp)
    sw s1, 20(sp)
    sw s2, 16(sp)
    sw s3, 12(sp)
    mv s0, a0
    mv s1, a1

    lw t0, 32(s0)
    lw t1, 36(s0)
    slli s2, t0, 3
    srli t2, t0, 29
    slli t1, t1, 3
    or s3, t1, t2

    lw t3, 40(s0)
    addi t4, s0, 44
    add t5, t4, t3
    li t6, 0x80
    sb t6, 0(t5)
    addi t3, t3, 1

    li t6, 56
    bleu t3, t6, Lsha_pad_zero
Lsha_pad_blk:
    li t6, 64
    bgeu t3, t6, Lsha_pad_xform
    add t5, t4, t3
    sb zero, 0(t5)
    addi t3, t3, 1
    j Lsha_pad_blk
Lsha_pad_xform:
    mv a0, s0
    addi a1, s0, 44
    call pm_sha256_transform
    li t3, 0
    addi t4, s0, 44
Lsha_pad_zero:
    li t6, 56
    bgeu t3, t6, Lsha_store_len
    add t5, t4, t3
    sb zero, 0(t5)
    addi t3, t3, 1
    j Lsha_pad_zero
Lsha_store_len:
    srli t0, s3, 24
    sb t0, 56(t4)
    srli t0, s3, 16
    sb t0, 57(t4)
    srli t0, s3, 8
    sb t0, 58(t4)
    sb s3, 59(t4)
    srli t0, s2, 24
    sb t0, 60(t4)
    srli t0, s2, 16
    sb t0, 61(t4)
    srli t0, s2, 8
    sb t0, 62(t4)
    sb s2, 63(t4)

    mv a0, s0
    addi a1, s0, 44
    call pm_sha256_transform

    mv t0, s0
    mv t1, s1
    li t2, 8
Lsha_out_loop:
    lw t3, 0(t0)
    srli t4, t3, 24
    sb t4, 0(t1)
    srli t4, t3, 16
    sb t4, 1(t1)
    srli t4, t3, 8
    sb t4, 2(t1)
    sb t3, 3(t1)
    addi t0, t0, 4
    addi t1, t1, 4
    addi t2, t2, -1
    bnez t2, Lsha_out_loop

    lw s3, 12(sp)
    lw s2, 16(sp)
    lw s1, 20(sp)
    lw s0, 24(sp)
    lw ra, 28(sp)
    addi sp, sp, 32
    ret

.globl pm_sha256
.p2align 2
pm_sha256:
    addi sp, sp, -144
    sw ra, 140(sp)
    sw s0, 136(sp)
    sw s1, 132(sp)
    sw s2, 128(sp)
    mv s0, a0
    mv s1, a1
    mv s2, a2
    mv a0, sp
    call pm_sha256_init
    mv a0, sp
    mv a1, s0
    mv a2, s1
    call pm_sha256_update
    mv a0, sp
    mv a1, s2
    call pm_sha256_final
    lw s2, 128(sp)
    lw s1, 132(sp)
    lw s0, 136(sp)
    lw ra, 140(sp)
    addi sp, sp, 144
    ret

.globl pm_strlen
.p2align 2
pm_strlen:
    mv t0, a0
Lsl_loop:
    lbu t1, 0(t0)
    beqz t1, Lsl_done
    addi t0, t0, 1
    j Lsl_loop
Lsl_done:
    sub a0, t0, a0
    ret

.globl pm_memcmp
.p2align 2
pm_memcmp:
Lmc_loop:
    beqz a2, Lmc_eq
    lbu t0, 0(a0)
    lbu t1, 0(a1)
    bne t0, t1, Lmc_diff
    addi a0, a0, 1
    addi a1, a1, 1
    addi a2, a2, -1
    j Lmc_loop
Lmc_diff:
    sub a0, t0, t1
    ret
Lmc_eq:
    li a0, 0
    ret

.globl pm_memcpy
.p2align 2
pm_memcpy:
    mv t2, a0
Lmpy_loop:
    beqz a2, Lmpy_done
    lbu t0, 0(a1)
    sb t0, 0(t2)
    addi t2, t2, 1
    addi a1, a1, 1
    addi a2, a2, -1
    j Lmpy_loop
Lmpy_done:
    ret

.globl pm_memset
.p2align 2
pm_memset:
    mv t0, a0
Lmset_loop:
    beqz a2, Lmset_done
    sb a1, 0(t0)
    addi t0, t0, 1
    addi a2, a2, -1
    j Lmset_loop
Lmset_done:
    ret

.globl pm_udiv64_32
.p2align 2
pm_udiv64_32:
    beqz a2, Ludiv_zero
    remu t0, a1, a2
    li t1, 0
    li t2, 32
Ludiv_loop:
    srli t3, a0, 31
    slli a0, a0, 1
    srli t4, t0, 31
    slli t0, t0, 1
    or t0, t0, t3
    slli t1, t1, 1
    bnez t4, Ludiv_sub
    bltu t0, a2, Ludiv_next
Ludiv_sub:
    sub t0, t0, a2
    ori t1, t1, 1
Ludiv_next:
    addi t2, t2, -1
    bnez t2, Ludiv_loop
    mv a0, t1
    mv a1, t0
    ret
Ludiv_zero:
    li a0, 0
    li a1, 0
    ret

.globl pm_buf_char
.p2align 2
pm_buf_char:
    addi t0, a2, -1
    bgeu a1, t0, Lbc_full
    add t1, a0, a1
    sb a3, 0(t1)
    addi a0, a1, 1
    ret
Lbc_full:
    mv a0, a1
    ret

.globl pm_buf_mem
.p2align 2
pm_buf_mem:
    addi t0, a2, -1
    mv t1, a1
Lbm_loop:
    beqz a4, Lbm_done
    bgeu t1, t0, Lbm_done
    lbu t2, 0(a3)
    add t3, a0, t1
    sb t2, 0(t3)
    addi a3, a3, 1
    addi t1, t1, 1
    addi a4, a4, -1
    j Lbm_loop
Lbm_done:
    mv a0, t1
    ret

.globl pm_buf_str
.p2align 2
pm_buf_str:
    addi t0, a2, -1
    mv t1, a1
Lbs_loop:
    lbu t2, 0(a3)
    beqz t2, Lbs_done
    bgeu t1, t0, Lbs_done
    add t3, a0, t1
    sb t2, 0(t3)
    addi a3, a3, 1
    addi t1, t1, 1
    j Lbs_loop
Lbs_done:
    mv a0, t1
    ret

.globl pm_buf_u32
.p2align 2
pm_buf_u32:
    addi sp, sp, -32
    sw ra, 28(sp)
    mv t0, a3
    addi t1, sp, 16
    mv t2, t1
    li t3, 10
    bnez t0, Lbu32_div
    li t4, 0x30
    addi t1, t1, -1
    sb t4, 0(t1)
    j Lbu32_emit
Lbu32_div:
    beqz t0, Lbu32_emit
    remu t4, t0, t3
    divu t0, t0, t3
    addi t4, t4, 0x30
    addi t1, t1, -1
    sb t4, 0(t1)
    j Lbu32_div
Lbu32_emit:
    mv a3, t1
    sub a4, t2, t1
    call pm_buf_mem
    lw ra, 28(sp)
    addi sp, sp, 32
    ret

.globl pm_buf_hex_byte
.p2align 2
pm_buf_hex_byte:
    addi t0, a2, -1
    mv t1, a1
    srli t2, a3, 4
    andi t2, t2, 0xF
    li t4, 10
    bltu t2, t4, Lbhb_d1
    addi t2, t2, 87
    j Lbhb_w1
Lbhb_d1:
    addi t2, t2, 48
Lbhb_w1:
    bgeu t1, t0, Lbhb_done
    add t3, a0, t1
    sb t2, 0(t3)
    addi t1, t1, 1
    andi t2, a3, 0xF
    bltu t2, t4, Lbhb_d2
    addi t2, t2, 87
    j Lbhb_w2
Lbhb_d2:
    addi t2, t2, 48
Lbhb_w2:
    bgeu t1, t0, Lbhb_done
    add t3, a0, t1
    sb t2, 0(t3)
    addi t1, t1, 1
Lbhb_done:
    mv a0, t1
    ret

.globl pm_buf_hex32
.p2align 2
pm_buf_hex32:
    addi sp, sp, -32
    sw ra, 28(sp)
    sw s0, 24(sp)
    sw s1, 20(sp)
    sw s2, 16(sp)
    sw s3, 12(sp)
    mv s0, a0
    mv s1, a1
    mv s2, a2
    mv s3, a3
    srli a3, s3, 24
    mv a0, s0
    mv a1, s1
    mv a2, s2
    call pm_buf_hex_byte
    mv s1, a0
    srli a3, s3, 16
    mv a0, s0
    mv a1, s1
    mv a2, s2
    call pm_buf_hex_byte
    mv s1, a0
    srli a3, s3, 8
    mv a0, s0
    mv a1, s1
    mv a2, s2
    call pm_buf_hex_byte
    mv s1, a0
    mv a3, s3
    mv a0, s0
    mv a1, s1
    mv a2, s2
    call pm_buf_hex_byte
    lw s3, 12(sp)
    lw s2, 16(sp)
    lw s1, 20(sp)
    lw s0, 24(sp)
    lw ra, 28(sp)
    addi sp, sp, 32
    ret

.globl pm_buf_hex_bytes
.p2align 2
pm_buf_hex_bytes:
    addi sp, sp, -32
    sw ra, 28(sp)
    sw s0, 24(sp)
    sw s1, 20(sp)
    sw s2, 16(sp)
    sw s3, 12(sp)
    sw s4, 8(sp)
    mv s0, a0
    mv s1, a1
    mv s2, a2
    mv s3, a3
    mv s4, a4
Lbhbs_loop:
    beqz s4, Lbhbs_done
    mv a0, s0
    mv a1, s1
    mv a2, s2
    lbu a3, 0(s3)
    call pm_buf_hex_byte
    mv s1, a0
    addi s3, s3, 1
    addi s4, s4, -1
    j Lbhbs_loop
Lbhbs_done:
    mv a0, s1
    lw s4, 8(sp)
    lw s3, 12(sp)
    lw s2, 16(sp)
    lw s1, 20(sp)
    lw s0, 24(sp)
    lw ra, 28(sp)
    addi sp, sp, 32
    ret

.section .rodata
.p2align 2
Lsha256_iv:
    .word 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a
    .word 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19

Lsha256_k:
    .word 0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5
    .word 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5
    .word 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3
    .word 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174
    .word 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc
    .word 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da
    .word 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7
    .word 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967
    .word 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13
    .word 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85
    .word 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3
    .word 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070
    .word 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5
    .word 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3
    .word 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208
    .word 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2

.section .bss
.p2align 4
.globl g_arena
g_arena:
    .space 16
.globl g_agent_ring
g_agent_ring:
    .space 32
.globl g_agent_ring_slots
g_agent_ring_slots:
    .space 64
.globl g_crc32c_tab
g_crc32c_tab:
    .space 1024
.p2align 4
.globl g_arena_mem
g_arena_mem:
    .space 65536

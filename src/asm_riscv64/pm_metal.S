.include "pm_asm_abi_linux_riscv64.inc"

.section .rodata
.p2align 2
Lmetal_dev_name:
    .asciz "RV64GC CPU fallback"

.bss
.p2align 3
l_metal_inited:
    .zero 8

.text

.p2align 2
l_fill_metal_info:
    beqz a0, Lfmi_done
    mv t0, ra
    call pm_pro_20m
    mv a0, s1
    li a1, SZ_PM_METAL_INFO
    call pm_zero
    li t0, 1
    sb t0, OFF_MINFO_AVAIL(s1)
    sb zero, OFF_MINFO_M4(s1)
    addi a0, s1, OFF_MINFO_NAME
    lla a1, Lmetal_dev_name
    li a2, 128
    call pm_scpy
    li t0, 1
    sw t0, OFF_MINFO_MAXTG(s1)
    sd zero, OFF_MINFO_WS(s1)
    tail pm_ep_20
Lfmi_done:
    ret

.globl pm_metal_init
.p2align 2
pm_metal_init:
    mv t0, ra
    call pm_pro_20m
    lla t0, l_metal_inited
    li t1, 1
    sd t1, 0(t0)
    mv a0, s1
    call l_fill_metal_info
    tail pm_ep_20_0

.globl pm_metal_shutdown
.p2align 2
pm_metal_shutdown:
    lla t0, l_metal_inited
    sd zero, 0(t0)
    ret

.globl pm_metal_is_available
.p2align 2
pm_metal_is_available:
    lla t0, l_metal_inited
    ld a0, 0(t0)
    snez a0, a0
    ret

.globl pm_metal_get_info
.p2align 2
pm_metal_get_info:
    tail l_fill_metal_info

.globl pm_metal_buf_create
.p2align 2
pm_metal_buf_create:
    mv t0, ra
    call pm_pro_20m
    li a0, 16
    call malloc
    beqz a0, Lmbc_fail
    mv s2, a0
    mv a0, s1
    bnez a0, Lmbc_szok
    li a0, 1
Lmbc_szok:
    call malloc
    beqz a0, Lmbc_free
    sd a0, 0(s2)
    sd s1, 8(s2)
    mv a0, s2
    tail pm_ep_20
Lmbc_free:
    mv a0, s2
    call free
Lmbc_fail:
    tail pm_ep_20_0

.globl pm_metal_buf_data
.p2align 2
pm_metal_buf_data:
    beqz a0, Lmbd_null
    ld a0, 0(a0)
    ret
Lmbd_null:
    li a0, 0
    ret

.globl pm_metal_buf_destroy
.p2align 2
pm_metal_buf_destroy:
    beqz a0, Lmbx_done
    mv t0, ra
    call pm_pro_20m
    ld a0, 0(s1)
    call free
    mv a0, s1
    call free
    tail pm_ep_20
Lmbx_done:
    ret

.p2align 2
l_ascii_lo:
    li t0, 'A'
    bltu a0, t0, Lal_ret
    li t0, 'Z'
    bltu t0, a0, Lal_ret
    ori a0, a0, 0x20
Lal_ret:
    ret

.p2align 2
l_scan_one_pat:
    mv t0, ra
    call pm_pro_28m
    mv s5, a4
    mv s6, a5
    mv s7, a6
    mv s8, a7
    ld s9, 16(s0)
    beqz s4, Lsop_done
    bltu s2, s4, Lsop_done
    sub t0, s2, s4
    addi s10, t0, 1
    li t6, 0
    lbu a0, 0(s3)
    beqz s5, Lsop_p0ok
    call l_ascii_lo
Lsop_p0ok:
    mv t5, a0
Lsop_loop:
    bgeu t6, s10, Lsop_done
    add t1, s1, t6
    lbu a0, 0(t1)
    beqz s5, Lsop_c0ok
    call l_ascii_lo
Lsop_c0ok:
    bne a0, t5, Lsop_next
    li t2, 1
Lsop_ver:
    bgeu t2, s4, Lsop_hit
    add t3, s1, t6
    add t3, t3, t2
    lbu a0, 0(t3)
    beqz s5, Lsop_caok
    call l_ascii_lo
Lsop_caok:
    mv t4, a0
    add t3, s3, t2
    lbu a0, 0(t3)
    beqz s5, Lsop_cbok
    call l_ascii_lo
Lsop_cbok:
    bne t4, a0, Lsop_next
    addi t2, t2, 1
    j Lsop_ver
Lsop_hit:
    ld t2, 0(s8)
    bgeu t2, s7, Lsop_inc
    slli t3, t2, 3
    add t3, s6, t3
    sw s9, 0(t3)
    sw t6, 4(t3)
    addi t2, t2, 1
    sd t2, 0(s8)
Lsop_inc:
Lsop_next:
    addi t6, t6, 1
    j Lsop_loop
Lsop_done:
    tail pm_ep_28_0

.globl pm_metal_grep_scan
.p2align 2
pm_metal_grep_scan:
    mv t0, ra
    call pm_pro_28m
    mv s5, a4
    mv s6, a5
    mv s7, a6
    mv s8, a7
    beqz s8, Lmgs_no_cnt
    sd zero, 0(s8)
Lmgs_no_cnt:
    beqz s1, Lmgs_ok
    beqz s3, Lmgs_ok
    beqz s4, Lmgs_ok
    beqz s8, Lmgs_ok
    addi sp, sp, -16
    sd zero, 0(sp)
    mv a0, s1
    mv a1, s2
    mv a2, s3
    mv a3, s4
    mv a4, s5
    mv a5, s6
    mv a6, s7
    mv a7, s8
    call l_scan_one_pat
Lmgs_ok:
    tail pm_ep_28_0

.globl pm_metal_grep_resident
.p2align 2
pm_metal_grep_resident:
    beqz a0, Lmgr_err
    ld a0, 0(a0)
    tail pm_metal_grep_scan
Lmgr_err:
    li a0, -1
    ret

.globl pm_metal_multi_grep_resident
.p2align 2
pm_metal_multi_grep_resident:
    mv t0, ra
    call pm_pro_28m
    mv s5, a4
    mv s6, a5
    mv s7, a6
    mv s8, a7
    ld s9, 16(s0)
    beqz s9, Lmmg_nocnt
    sd zero, 0(s9)
Lmmg_nocnt:
    beqz s1, Lmmg_err
    ld s1, 0(s1)
    beqz s1, Lmmg_err
    beqz s9, Lmmg_ok
    addi sp, sp, -16
    li s10, 0
Lmmg_loop:
    bgeu s10, s5, Lmmg_ok
    slli t0, s10, 3
    add t0, s3, t0
    ld a2, 0(t0)
    slli t1, s10, 2
    add t1, s4, t1
    lwu a3, 0(t1)
    beqz a2, Lmmg_nx
    beqz a3, Lmmg_nx
    sd s10, 0(sp)
    mv a0, s1
    mv a1, s2
    mv a4, s6
    mv a5, s7
    mv a6, s8
    mv a7, s9
    call l_scan_one_pat
Lmmg_nx:
    addi s10, s10, 1
    j Lmmg_loop
Lmmg_ok:
    tail pm_ep_28_0
Lmmg_err:
    tail pm_ep_28_m1

.globl pm_metal_batch_hash_score
.p2align 2
pm_metal_batch_hash_score:
    mv t0, ra
    call pm_pro_28m
    mv s5, a4
    mv s6, a5
    mv s7, a6
    mv s8, a7
    li s9, 0
Lmbhs_doc:
    bgeu s9, s4, Lmbhs_done
    slli t0, s9, 2
    add t1, s2, t0
    lwu t2, 0(t1)
    add t1, s3, t0
    lwu s10, 0(t1)
    add a0, s1, t2
    mv a1, s10
    call pm_fnv1a64
    slli t0, s9, 3
    add t1, s7, t0
    sd a0, 0(t1)
    li t5, 0
    beqz s6, Lmbhs_stsc
    bltu s10, s6, Lmbhs_stsc
    slli t0, s9, 2
    add t1, s2, t0
    lwu t2, 0(t1)
    add t6, s1, t2
    sub a2, s10, s6
    addi a2, a2, 1
    lbu a0, 0(s5)
    call l_ascii_lo
    mv a3, a0
    li a4, 0
Lmbhs_scan:
    bgeu a4, a2, Lmbhs_stsc
    add t0, t6, a4
    lbu a0, 0(t0)
    call l_ascii_lo
    bne a0, a3, Lmbhs_snext
    li a5, 1
Lmbhs_ver:
    bgeu a5, s6, Lmbhs_shit
    add t0, t6, a4
    add t0, t0, a5
    lbu a0, 0(t0)
    call l_ascii_lo
    mv a6, a0
    add t0, s5, a5
    lbu a0, 0(t0)
    call l_ascii_lo
    bne a6, a0, Lmbhs_snext
    addi a5, a5, 1
    j Lmbhs_ver
Lmbhs_shit:
    addi t5, t5, 1
Lmbhs_snext:
    addi a4, a4, 1
    j Lmbhs_scan
Lmbhs_stsc:
    slli t0, s9, 2
    add t1, s8, t0
    sw t5, 0(t1)
    addi s9, s9, 1
    j Lmbhs_doc
Lmbhs_done:
    tail pm_ep_28_0

.globl pm_metal_subagent_reduce
.p2align 2
pm_metal_subagent_reduce:
    beqz a2, Lmsr_err
    li t0, 0
    li t1, 0
    li t2, 0
    li t3, 0
    li t4, 0
    li t5, 0
    li t6, 0
    li a3, 0
Lmsr_loop:
    bgeu a3, a1, Lmsr_done
    lwu a4, 0(a0)
    lwu a5, 4(a0)
    ld a6, 8(a0)
    ld a7, 16(a0)
    addi a4, a4, -1
    beqz a4, Lmsr_is1
    addi a4, a4, -1
    beqz a4, Lmsr_is2
    addi a4, a4, -1
    beqz a4, Lmsr_is3
    addi a4, a4, -1
    beqz a4, Lmsr_is4
    j Lmsr_acc
Lmsr_is1:
    addi t3, t3, 1
    j Lmsr_acc
Lmsr_is2:
    addi t0, t0, 1
    j Lmsr_acc
Lmsr_is3:
    addi t1, t1, 1
    j Lmsr_acc
Lmsr_is4:
    addi t2, t2, 1
Lmsr_acc:
    add t4, t4, a6
    add t5, t5, a5
    bgeu t6, a7, Lmsr_nx
    mv t6, a7
Lmsr_nx:
    addi a0, a0, SZ_PM_GPU_SLOT
    addi a3, a3, 1
    j Lmsr_loop
Lmsr_done:
    sw t0, OFF_GSUM_COMP(a2)
    sw t1, OFF_GSUM_FAIL(a2)
    sw t2, OFF_GSUM_ABORT(a2)
    sw t3, OFF_GSUM_RUN(a2)
    sd t4, OFF_GSUM_TOK(a2)
    sd t5, OFF_GSUM_TC(a2)
    sd t6, OFF_GSUM_MLAT(a2)
    li a0, 0
    ret
Lmsr_err:
    li a0, -1
    ret

.globl pm_metal_batch_route
.p2align 2
pm_metal_batch_route:
    beqz a0, Lmbr_err
    ld t0, OFF_TTBL_SLOTS(a0)
    ld t1, OFF_TTBL_MASK(a0)
    li t2, 0
Lmbr_loop:
    bgeu t2, a2, Lmbr_done
    slli t3, t2, 3
    add t3, a1, t3
    ld t4, 0(t3)
    bnez t4, Lmbr_h1
    li t4, 1
Lmbr_h1:
    li a4, -1
    beqz t0, Lmbr_st
    and t5, t4, t1
    addi t6, t1, 1
Lmbr_probe:
    beqz t6, Lmbr_st
    slli a5, t5, 5
    add a5, t0, a5
    ld a6, OFF_TSLOT_HASH(a5)
    beqz a6, Lmbr_st
    bne a6, t4, Lmbr_pnext
    lw a4, OFF_TSLOT_IDX(a5)
    j Lmbr_st
Lmbr_pnext:
    addi t5, t5, 1
    and t5, t5, t1
    addi t6, t6, -1
    j Lmbr_probe
Lmbr_st:
    slli a5, t2, 2
    add a5, a3, a5
    sw a4, 0(a5)
    addi t2, t2, 1
    j Lmbr_loop
Lmbr_done:
    li a0, 0
    ret
Lmbr_err:
    li a0, -1
    ret

.section .note.GNU-stack,"",@progbits

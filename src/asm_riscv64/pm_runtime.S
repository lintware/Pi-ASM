.include "pm_asm_abi_linux_riscv64.inc"

.text

.globl pm_pro_28
.p2align 2
pm_pro_28:
    addi sp, sp, -96
    sd s9, 0(sp)
    sd s10, 8(sp)
    sd s7, 16(sp)
    sd s8, 24(sp)
    sd s5, 32(sp)
    sd s6, 40(sp)
    sd s3, 48(sp)
    sd s4, 56(sp)
    sd s1, 64(sp)
    sd s2, 72(sp)
    sd s0, 80(sp)
    sd t0, 88(sp)
    addi s0, sp, 80
    ret

.globl pm_pro_26
.p2align 2
pm_pro_26:
    addi sp, sp, -80
    sd s7, 0(sp)
    sd s8, 8(sp)
    sd s5, 16(sp)
    sd s6, 24(sp)
    sd s3, 32(sp)
    sd s4, 40(sp)
    sd s1, 48(sp)
    sd s2, 56(sp)
    sd s0, 64(sp)
    sd t0, 72(sp)
    addi s0, sp, 64
    ret

.globl pm_pro_24
.p2align 2
pm_pro_24:
    addi sp, sp, -64
    sd s5, 0(sp)
    sd s6, 8(sp)
    sd s3, 16(sp)
    sd s4, 24(sp)
    sd s1, 32(sp)
    sd s2, 40(sp)
    sd s0, 48(sp)
    sd t0, 56(sp)
    addi s0, sp, 48
    ret

.globl pm_pro_22
.p2align 2
pm_pro_22:
    addi sp, sp, -48
    sd s3, 0(sp)
    sd s4, 8(sp)
    sd s1, 16(sp)
    sd s2, 24(sp)
    sd s0, 32(sp)
    sd t0, 40(sp)
    addi s0, sp, 32
    ret

.globl pm_pro_20
.p2align 2
pm_pro_20:
    addi sp, sp, -32
    sd s1, 0(sp)
    sd s2, 8(sp)
    sd s0, 16(sp)
    sd t0, 24(sp)
    addi s0, sp, 16
    ret

.p2align 2
l_pro_mv4:
    mv s1, a0
    mv s2, a1
    mv s3, a2
    mv s4, a3
    jr t1

.p2align 2
l_pro_mv2:
    mv s1, a0
    mv s2, a1
    jr t1

.p2align 2
l_pro_mvs:
    mv s1, a0
    mv s2, a1
    mv s3, a2
    mv s4, a3
    mv s5, a4
    jr t1

.globl pm_pro_28m
.p2align 2
pm_pro_28m:
    mv t1, ra
    call pm_pro_28
    j l_pro_mv4

.globl pm_pro_26m
.p2align 2
pm_pro_26m:
    mv t1, ra
    call pm_pro_26
    j l_pro_mv4

.globl pm_pro_24m
.p2align 2
pm_pro_24m:
    mv t1, ra
    call pm_pro_24
    j l_pro_mv4

.globl pm_pro_22m
.p2align 2
pm_pro_22m:
    mv t1, ra
    call pm_pro_22
    j l_pro_mv4

.globl pm_pro_20m
.p2align 2
pm_pro_20m:
    mv t1, ra
    call pm_pro_20
    j l_pro_mv2

.globl pm_pro_28s
.p2align 2
pm_pro_28s:
    mv t1, ra
    call pm_pro_28
    j l_pro_mvs

.globl pm_pro_26s
.p2align 2
pm_pro_26s:
    mv t1, ra
    call pm_pro_26
    j l_pro_mvs

.globl pm_pro_24s
.p2align 2
pm_pro_24s:
    mv t1, ra
    call pm_pro_24
    j l_pro_mvs

.globl pm_ep_28_0
.p2align 2
pm_ep_28_0:
    li a0, 0
    j pm_ep_28

.globl pm_ep_28_1
.p2align 2
pm_ep_28_1:
    li a0, 1
    j pm_ep_28

.globl pm_ep_28_m1
.p2align 2
pm_ep_28_m1:
    li a0, -1
.globl pm_ep_28
pm_ep_28:
    addi sp, s0, -80
    ld s9, 0(sp)
    ld s10, 8(sp)
    addi sp, sp, 16
    j l_ep_26p

.globl pm_ep_26_0
.p2align 2
pm_ep_26_0:
    li a0, 0
    j pm_ep_26

.globl pm_ep_26_1
.p2align 2
pm_ep_26_1:
    li a0, 1
    j pm_ep_26

.globl pm_ep_26_m1
.p2align 2
pm_ep_26_m1:
    li a0, -1
.globl pm_ep_26
pm_ep_26:
    addi sp, s0, -64
l_ep_26p:
    ld s7, 0(sp)
    ld s8, 8(sp)
    addi sp, sp, 16
    j l_ep_24p

.globl pm_ep_24_0
.p2align 2
pm_ep_24_0:
    li a0, 0
    j pm_ep_24

.globl pm_ep_24_1
.p2align 2
pm_ep_24_1:
    li a0, 1
    j pm_ep_24

.globl pm_ep_24_m1
.p2align 2
pm_ep_24_m1:
    li a0, -1
.globl pm_ep_24
pm_ep_24:
    addi sp, s0, -48
l_ep_24p:
    ld s5, 0(sp)
    ld s6, 8(sp)
    addi sp, sp, 16
    j l_ep_22p

.globl pm_ep_22_0
.p2align 2
pm_ep_22_0:
    li a0, 0
    j pm_ep_22

.globl pm_ep_22_1
.p2align 2
pm_ep_22_1:
    li a0, 1
    j pm_ep_22

.globl pm_ep_22_m1
.p2align 2
pm_ep_22_m1:
    li a0, -1
.globl pm_ep_22
pm_ep_22:
    addi sp, s0, -32
l_ep_22p:
    ld s3, 0(sp)
    ld s4, 8(sp)
    addi sp, sp, 16
    j l_ep_20p

.globl pm_ep_20_0
.p2align 2
pm_ep_20_0:
    li a0, 0
    j pm_ep_20

.globl pm_ep_20_1
.p2align 2
pm_ep_20_1:
    li a0, 1
    j pm_ep_20

.globl pm_ep_20_m1
.p2align 2
pm_ep_20_m1:
    li a0, -1
.globl pm_ep_20
pm_ep_20:
    addi sp, s0, -16
l_ep_20p:
    ld s1, 0(sp)
    ld s2, 8(sp)
    ld s0, 16(sp)
    ld ra, 24(sp)
    addi sp, sp, 32
    ret

.globl pm_zero
.p2align 2
pm_zero:
    mv a2, a1
    li a1, 0
    tail memset

.globl pm_zlib_unpack_once
.p2align 2
pm_zlib_unpack_once:
    addi sp, sp, -192
    sd ra, 184(sp)
    sd a0, 0(sp)
    sd a1, 8(sp)
    sd a2, 16(sp)
    sd a3, 24(sp)
    sd a4, 32(sp)
    sd a5, 40(sp)
    sd a6, 48(sp)
    sd a7, 56(sp)
    sd t0, 64(sp)
    sd t1, 72(sp)
    sd t2, 80(sp)
    sd t3, 88(sp)
    fsd fa0, 104(sp)
    fsd fa1, 112(sp)
    fsd fa2, 120(sp)
    fsd fa3, 128(sp)
    fsd fa4, 136(sp)
    fsd fa5, 144(sp)
    fsd fa6, 152(sp)
    fsd fa7, 160(sp)
Lzuo_spin:
    ld t0, 64(sp)
    lr.d.aq t4, (t0)
    li t5, 2
    beq t4, t5, Lzuo_pop
    bnez t4, Lzuo_wait
    li t5, 1
    sc.d.rl t6, t5, (t0)
    bnez t6, Lzuo_spin
    ld t1, 72(sp)
    sd t1, 96(sp)
    addi a0, t0, 8
    addi a1, sp, 96
    ld a2, 80(sp)
    ld a3, 88(sp)
    call uncompress
    ld t0, 64(sp)
    li t5, 2
    fence rw, w
    sd t5, 0(t0)
    j Lzuo_pop
Lzuo_wait:
    call sched_yield
    j Lzuo_spin
Lzuo_pop:
    fld fa7, 160(sp)
    fld fa6, 152(sp)
    fld fa5, 144(sp)
    fld fa4, 136(sp)
    fld fa3, 128(sp)
    fld fa2, 120(sp)
    fld fa1, 112(sp)
    fld fa0, 104(sp)
    ld a7, 56(sp)
    ld a6, 48(sp)
    ld a5, 40(sp)
    ld a4, 32(sp)
    ld a3, 24(sp)
    ld a2, 16(sp)
    ld a1, 8(sp)
    ld a0, 0(sp)
    ld ra, 184(sp)
    addi sp, sp, 192
    ret

.globl pm_ticks_to_ns
.p2align 2
pm_ticks_to_ns:
    lla t0, l_g_ns_per_tick
    fld fa1, 0(t0)
    fcvt.d.w ft0, zero
    feq.d t1, fa1, ft0
    beqz t1, Lttns_mul
    addi sp, sp, -32
    sd ra, 24(sp)
    sd a0, 16(sp)
    call pm_cntfrq
    li t0, 1
    fcvt.d.lu fa1, t0
    beqz a0, Lttns_store
    fcvt.d.lu ft1, a0
    li t0, 1000000000
    fcvt.d.lu ft2, t0
    fdiv.d fa1, ft2, ft1
Lttns_store:
    lla t0, l_g_ns_per_tick
    fsd fa1, 0(t0)
    ld a0, 16(sp)
    ld ra, 24(sp)
    addi sp, sp, 32
Lttns_mul:
    fcvt.d.lu fa0, a0
    fmul.d fa0, fa0, fa1
    ret

.globl pm_ticks_to_ms
.p2align 2
pm_ticks_to_ms:
    addi sp, sp, -16
    sd ra, 8(sp)
    call pm_ticks_to_ns
    li t0, 1000000
    fcvt.d.lu fa1, t0
    fdiv.d fa0, fa0, fa1
    ld ra, 8(sp)
    addi sp, sp, 16
    ret

.globl pm_now_ms
.p2align 2
pm_now_ms:
    addi sp, sp, -32
    sd ra, 24(sp)
    mv a0, sp
    li a1, 0
    call gettimeofday
    ld a0, OFF_TIMEVAL_SEC(sp)
    ld a1, OFF_TIMEVAL_USEC(sp)
    li t0, 1000
    div a1, a1, t0
    mul a0, a0, t0
    add a0, a0, a1
    ld ra, 24(sp)
    addi sp, sp, 32
    ret

.globl pm_arena_init
.p2align 2
pm_arena_init:
    mv t0, ra
    call pm_pro_20m
    addi sp, sp, -16
    sd zero, 0(sp)
    mv a0, sp
    li a1, PM_CACHELINE_V
    mv a2, s2
    call posix_memalign
    bnez a0, Larena_init_fail
    ld t0, 0(sp)
    sd t0, OFF_ARENA_BASE(s1)
    sd zero, OFF_ARENA_OFFSET(s1)
    sd s2, OFF_ARENA_CAP(s1)
    sd zero, OFF_ARENA_PEAK(s1)
    tail pm_ep_20_0
Larena_init_fail:
    tail pm_ep_20_m1

.p2align 2
l_free_and_zero:
    mv t0, ra
    call pm_pro_20
    mv s1, a0
    mv s2, a2
    add t0, s1, a1
    ld a0, 0(t0)
    call free
    mv a0, s1
    mv a1, s2
    call pm_zero
    tail pm_ep_20

.globl pm_arena_destroy
.p2align 2
pm_arena_destroy:
    li a1, OFF_ARENA_BASE
    li a2, SZ_PM_ARENA
    j l_free_and_zero

.globl pm_slab_init
.p2align 2
pm_slab_init:
    mv t0, ra
    call pm_pro_22
    addi sp, sp, -16
    mv s1, a0
    li t0, 8
    bgeu a1, t0, Lsi_ok8
    mv a1, t0
Lsi_ok8:
    addi a1, a1, 15
    andi s2, a1, -16
    mv s3, a2
    sd zero, 0(sp)
    mv a0, sp
    li a1, PM_CACHELINE_V
    mul a2, s2, s3
    call posix_memalign
    bnez a0, Lslab_init_fail
    ld t0, 0(sp)
    beqz s3, Lslab_init_empty
    li t1, 0
    mv t2, t0
Lslab_init_loop:
    addi t1, t1, 1
    add t3, t2, s2
    slli t4, t3, 16
    srli t4, t4, 16
    bltu t1, s3, Lslab_init_cont
    li t4, 0
    sd t4, 0(t2)
    j Lslab_init_done_l
Lslab_init_cont:
    sd t4, 0(t2)
    mv t2, t3
    j Lslab_init_loop
Lslab_init_done_l:
    slli t4, t0, 16
    srli t4, t4, 16
    j Lslab_init_store
Lslab_init_empty:
    li t4, 0
Lslab_init_store:
    fence rw, w
    sd t4, OFF_SLAB_HEAD(s1)
    sd s2, OFF_SLAB_STRIDE(s1)
    sd s3, OFF_SLAB_CAP(s1)
    sd t0, OFF_SLAB_STORAGE(s1)
    fence rw, w
    sd zero, OFF_SLAB_ACTIVE(s1)
    tail pm_ep_22_0
Lslab_init_fail:
    tail pm_ep_22_m1

.globl pm_slab_destroy
.p2align 2
pm_slab_destroy:
    li a1, OFF_SLAB_STORAGE
    li a2, SZ_PM_SLAB
    j l_free_and_zero

.p2align 2
l_alloc_pow2_aligned:
    li t0, 2
    bltu a0, t0, Lpow2_null
    addi t1, a0, -1
    and t1, a0, t1
    bnez t1, Lpow2_null
    mv t0, ra
    call pm_pro_20
    addi sp, sp, -16
    mul s1, a0, a1
    sd zero, 0(sp)
    mv a0, sp
    li a1, PM_CACHELINE_V
    mv a2, s1
    call posix_memalign
    bnez a0, Lpow2_fail
    ld a0, 0(sp)
    mv a1, s1
    call pm_zero
    ld a0, 0(sp)
    tail pm_ep_20
Lpow2_fail:
    tail pm_ep_20_0
Lpow2_null:
    li a0, 0
    ret

.p2align 2
l_ring8_init:
    mv t0, ra
    call pm_pro_20m
    mv a0, a1
    li a1, 8
    call l_alloc_pow2_aligned
    beqz a0, Lr8_fail
    addi t0, s2, -1
    sd t0, OFF_SPSC_MASK(s1)
    sd a0, OFF_SPSC_SLOTS(s1)
    sd zero, OFF_SPSC_HEAD(s1)
    sd zero, OFF_SPSC_TAIL(s1)
    tail pm_ep_20_0
Lr8_fail:
    tail pm_ep_20_m1

.globl pm_spsc_init
.p2align 2
pm_spsc_init:
    j l_ring8_init

.globl pm_spsc_destroy
.p2align 2
pm_spsc_destroy:
    li a1, OFF_SPSC_SLOTS
    li a2, SZ_PM_SPSC
    j l_free_and_zero

.globl pm_mpmc_init
.p2align 2
pm_mpmc_init:
    mv t0, ra
    call pm_pro_20m
    mv a0, a1
    li a1, SZ_PM_MPMC_SLOT
    call l_alloc_pow2_aligned
    beqz a0, Lmpmc_init_fail
    li t0, 0
    mv t1, a0
Lmpmc_init_loop:
    sd t0, 0(t1)
    addi t1, t1, SZ_PM_MPMC_SLOT
    addi t0, t0, 1
    bltu t0, s2, Lmpmc_init_loop
    addi t0, s2, -1
    sd t0, OFF_MPMC_MASK(s1)
    sd a0, OFF_MPMC_SLOTS(s1)
    sd zero, OFF_MPMC_ENQ(s1)
    sd zero, OFF_MPMC_DEQ(s1)
    tail pm_ep_20_0
Lmpmc_init_fail:
    tail pm_ep_20_m1

.globl pm_mpmc_destroy
.p2align 2
pm_mpmc_destroy:
    li a1, OFF_MPMC_SLOTS
    li a2, SZ_PM_MPMC
    j l_free_and_zero

.globl pm_ws_init
.p2align 2
pm_ws_init:
    j l_ring8_init

.globl pm_ws_destroy
.p2align 2
pm_ws_destroy:
    li a1, OFF_WS_SLOTS
    li a2, SZ_PM_WS
    j l_free_and_zero

.globl pm_buf_init
.p2align 2
pm_buf_init:
    mv t0, ra
    call pm_pro_20m
    li t0, 64
    bgeu s2, t0, Lbi_capok
    mv s2, t0
Lbi_capok:
    mv a0, s2
    call malloc
    sd a0, OFF_BUF_DATA(s1)
    sd zero, OFF_BUF_LEN(s1)
    beqz a0, Lbi_null
    sd s2, OFF_BUF_CAP(s1)
    sb zero, 0(a0)
    tail pm_ep_20
Lbi_null:
    sd zero, OFF_BUF_CAP(s1)
    tail pm_ep_20

.globl pm_buf_free
.p2align 2
pm_buf_free:
    li a1, OFF_BUF_DATA
    li a2, SZ_PM_BUF
    j l_free_and_zero

.globl pm_buf_clear
.p2align 2
pm_buf_clear:
    sd zero, OFF_BUF_LEN(a0)
    ld t0, OFF_BUF_DATA(a0)
    beqz t0, Lbc_done
    sb zero, 0(t0)
Lbc_done:
    ret

.globl pm_buf_reserve
.p2align 2
pm_buf_reserve:
    ld t0, OFF_BUF_LEN(a0)
    ld t1, OFF_BUF_CAP(a0)
    add t2, t0, a1
    addi t2, t2, 1
    bleu t2, t1, Lbr_ok
    mv t3, t1
    bnez t3, Lbr_grow
    li t3, 64
Lbr_grow:
    bgeu t3, t2, Lbr_realloc
    slli t3, t3, 1
    j Lbr_grow
Lbr_realloc:
    mv t0, ra
    call pm_pro_20m
    mv s2, t3
    ld a0, OFF_BUF_DATA(s1)
    mv a1, s2
    call realloc
    beqz a0, Lbr_pop
    sd a0, OFF_BUF_DATA(s1)
    sd s2, OFF_BUF_CAP(s1)
Lbr_pop:
    tail pm_ep_20
Lbr_ok:
    ret

.globl pm_buf_append
.p2align 2
pm_buf_append:
    beqz a2, Lba_ret
    mv t0, ra
    call pm_pro_22m
    mv a1, s3
    call pm_buf_reserve
    ld t0, OFF_BUF_DATA(s1)
    ld t1, OFF_BUF_LEN(s1)
    add a0, t0, t1
    mv a1, s2
    mv a2, s3
    call memcpy
    ld t0, OFF_BUF_DATA(s1)
    ld t1, OFF_BUF_LEN(s1)
    add t1, t1, s3
    sd t1, OFF_BUF_LEN(s1)
    add t0, t0, t1
    sb zero, 0(t0)
    tail pm_ep_22
Lba_ret:
    ret

.globl pm_buf_append_cstr
.p2align 2
pm_buf_append_cstr:
    beqz a1, Lbac_ret
    mv a2, a1
Lbac_len:
    lbu t0, 0(a2)
    addi a2, a2, 1
    bnez t0, Lbac_len
    sub a2, a2, a1
    addi a2, a2, -1
    tail pm_buf_append
Lbac_ret:
    ret

.globl pm_buf_append_char
.p2align 2
pm_buf_append_char:
    ld t0, OFF_BUF_DATA(a0)
    ld t1, OFF_BUF_LEN(a0)
    ld t2, OFF_BUF_CAP(a0)
    addi t3, t1, 2
    bltu t2, t3, Lbach_slow
    add t4, t0, t1
    sb a1, 0(t4)
    sb zero, 1(t4)
    addi t1, t1, 1
    sd t1, OFF_BUF_LEN(a0)
    ret
Lbach_slow:
    mv t0, ra
    call pm_pro_20m
    li a1, 1
    call pm_buf_reserve
    ld t0, OFF_BUF_DATA(s1)
    ld t1, OFF_BUF_LEN(s1)
    add t4, t0, t1
    sb s2, 0(t4)
    sb zero, 1(t4)
    addi t1, t1, 1
    sd t1, OFF_BUF_LEN(s1)
    tail pm_ep_20

.globl pm_buf_append_u64
.p2align 2
pm_buf_append_u64:
    addi sp, sp, -48
    sd ra, 40(sp)
    addi t0, sp, 32
    mv t1, t0
    li t2, 10
Lbu64_loop:
    divu t3, a1, t2
    remu t4, a1, t2
    addi t4, t4, 0x30
    addi t1, t1, -1
    sb t4, 0(t1)
    mv a1, t3
    bnez a1, Lbu64_loop
    mv a1, t1
    sub a2, t0, t1
    call pm_buf_append
    ld ra, 40(sp)
    addi sp, sp, 48
    ret

.globl pm_buf_append_i64
.p2align 2
pm_buf_append_i64:
    bltz a1, Lbai64_neg
    tail pm_buf_append_u64
Lbai64_neg:
    mv t0, ra
    call pm_pro_20m
    neg s2, a1
    li a1, 0x2d
    call pm_buf_append_char
    mv a0, s1
    mv a1, s2
    call pm_buf_append_u64
    tail pm_ep_20

.globl pm_buf_append_json_str
.p2align 2
pm_buf_append_json_str:
    mv t0, ra
    call pm_pro_22m
    slli t0, s3, 1
    add t0, t0, s3
    slli a1, t0, 1
    addi a1, a1, 2
    call pm_buf_reserve
    ld t0, OFF_BUF_DATA(s1)
    ld t1, OFF_BUF_LEN(s1)
    ld t2, OFF_BUF_CAP(s1)
    add t3, t0, t1
    li t4, 0x22
    sb t4, 0(t3)
    addi t1, t1, 1
    sd t1, OFF_BUF_LEN(s1)
    add a0, t0, t1
    sub a1, t2, t1
    addi a1, a1, -2
    mv a2, s2
    mv a3, s3
    call pm_json_escape_copy
    ld t0, OFF_BUF_DATA(s1)
    ld t1, OFF_BUF_LEN(s1)
    add t1, t1, a0
    add t3, t0, t1
    li t4, 0x22
    sb t4, 0(t3)
    sb zero, 1(t3)
    addi t1, t1, 1
    sd t1, OFF_BUF_LEN(s1)
    tail pm_ep_22

.globl pm_buf_append_fmt
.p2align 2
pm_buf_append_fmt:
    addi sp, sp, -400
    sd a2, 352(sp)
    sd a3, 360(sp)
    sd a4, 368(sp)
    sd a5, 376(sp)
    sd a6, 384(sp)
    sd a7, 392(sp)
    sd ra, 344(sp)
    sd s1, 336(sp)
    mv s1, a0
    mv a2, a1
    mv a0, sp
    li a1, 320
    addi a3, sp, 352
    call vsnprintf
    blez a0, Lbaf_done
    li t0, 319
    mv a2, a0
    ble a2, t0, Lbaf_app
    mv a2, t0
Lbaf_app:
    mv a0, s1
    mv a1, sp
    call pm_buf_append
Lbaf_done:
    ld s1, 336(sp)
    ld ra, 344(sp)
    addi sp, sp, 400
    ret

.globl pm_write_all
.p2align 2
pm_write_all:
    mv t0, ra
    call pm_pro_22m
    li s4, 0
Lwa_loop:
    bgeu s4, s3, Lwa_ok
    mv a0, s1
    add a1, s2, s4
    sub a2, s3, s4
    call write
    bgtz a0, Lwa_adv
    beqz a0, Lwa_ok
    call __errno_location
    lw a0, 0(a0)
    li t0, SYS_EINTR
    beq a0, t0, Lwa_loop
    tail pm_ep_22
Lwa_adv:
    add s4, s4, a0
    j Lwa_loop
Lwa_ok:
    tail pm_ep_22_0

.bss
.p2align 3
l_g_ns_per_tick:
    .zero 8

.section .note.GNU-stack,"",@progbits

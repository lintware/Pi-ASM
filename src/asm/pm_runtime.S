.include "pm_asm_abi.inc"

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.globl _pm_pro_28
.p2align 2
_pm_pro_28:
    stp x27, x28, [sp, #-96]!
    stp x25, x26, [sp, #16]
    stp x23, x24, [sp, #32]
    stp x21, x22, [sp, #48]
    stp x19, x20, [sp, #64]
    stp x29, x9, [sp, #80]
    add x29, sp, #80
    ret

.globl _pm_pro_26
.p2align 2
_pm_pro_26:
    stp x25, x26, [sp, #-80]!
    stp x23, x24, [sp, #16]
    stp x21, x22, [sp, #32]
    stp x19, x20, [sp, #48]
    stp x29, x9, [sp, #64]
    add x29, sp, #64
    ret

.globl _pm_pro_24
.p2align 2
_pm_pro_24:
    stp x23, x24, [sp, #-64]!
    stp x21, x22, [sp, #16]
    stp x19, x20, [sp, #32]
    stp x29, x9, [sp, #48]
    add x29, sp, #48
    ret

.globl _pm_pro_22
.p2align 2
_pm_pro_22:
    stp x21, x22, [sp, #-48]!
    stp x19, x20, [sp, #16]
    stp x29, x9, [sp, #32]
    add x29, sp, #32
    ret

.globl _pm_pro_20
.p2align 2
_pm_pro_20:
    stp x19, x20, [sp, #-32]!
    stp x29, x9, [sp, #16]
    add x29, sp, #16
    ret

.p2align 2
l_pro_mv4:
    mov x19, x0
    mov x20, x1
    mov x21, x2
    mov x22, x3
    ret x10

.p2align 2
l_pro_mv2:
    mov x19, x0
    mov x20, x1
    ret x10

.p2align 2
l_pro_mvs:
    mov x19, x8
    mov x20, x0
    mov x21, x1
    mov x22, x2
    mov x23, x3
    ret x10

.globl _pm_pro_28m
.p2align 2
_pm_pro_28m:
    mov x10, x30
    bl _pm_pro_28
    b l_pro_mv4

.globl _pm_pro_26m
.p2align 2
_pm_pro_26m:
    mov x10, x30
    bl _pm_pro_26
    b l_pro_mv4

.globl _pm_pro_24m
.p2align 2
_pm_pro_24m:
    mov x10, x30
    bl _pm_pro_24
    b l_pro_mv4

.globl _pm_pro_22m
.p2align 2
_pm_pro_22m:
    mov x10, x30
    bl _pm_pro_22
    b l_pro_mv4

.globl _pm_pro_20m
.p2align 2
_pm_pro_20m:
    mov x10, x30
    bl _pm_pro_20
    b l_pro_mv2

.globl _pm_pro_28s
.p2align 2
_pm_pro_28s:
    mov x10, x30
    bl _pm_pro_28
    b l_pro_mvs

.globl _pm_pro_26s
.p2align 2
_pm_pro_26s:
    mov x10, x30
    bl _pm_pro_26
    b l_pro_mvs

.globl _pm_pro_24s
.p2align 2
_pm_pro_24s:
    mov x10, x30
    bl _pm_pro_24
    b l_pro_mvs

.globl _pm_ep_28
.p2align 2
_pm_ep_28:
    sub sp, x29, #80
    ldp x27, x28, [sp], #16
    b l_ep_26p

.globl _pm_ep_28_0
.p2align 2
_pm_ep_28_0:
    mov w0, #0
    b _pm_ep_28

.globl _pm_ep_28_1
.p2align 2
_pm_ep_28_1:
    mov w0, #1
    b _pm_ep_28

.globl _pm_ep_28_m1
.p2align 2
_pm_ep_28_m1:
    mov w0, #-1
    b _pm_ep_28

.globl _pm_ep_26
.p2align 2
_pm_ep_26:
    sub sp, x29, #64
    b l_ep_26p

.globl _pm_ep_26_0
.p2align 2
_pm_ep_26_0:
    mov w0, #0
    b _pm_ep_26

.globl _pm_ep_26_1
.p2align 2
_pm_ep_26_1:
    mov w0, #1
    b _pm_ep_26

.globl _pm_ep_26_m1
.p2align 2
_pm_ep_26_m1:
    mov w0, #-1
    b _pm_ep_26

.p2align 2
l_ep_26p:
    ldp x25, x26, [sp], #16
    b l_ep_24p

.globl _pm_ep_24
.p2align 2
_pm_ep_24:
    sub sp, x29, #48
    b l_ep_24p

.globl _pm_ep_24_0
.p2align 2
_pm_ep_24_0:
    mov w0, #0
    b _pm_ep_24

.globl _pm_ep_24_1
.p2align 2
_pm_ep_24_1:
    mov w0, #1
    b _pm_ep_24

.globl _pm_ep_24_m1
.p2align 2
_pm_ep_24_m1:
    mov w0, #-1
    b _pm_ep_24

.p2align 2
l_ep_24p:
    ldp x23, x24, [sp], #16
    b l_ep_22p

.globl _pm_ep_22
.p2align 2
_pm_ep_22:
    sub sp, x29, #32
    b l_ep_22p

.globl _pm_ep_22_0
.p2align 2
_pm_ep_22_0:
    mov w0, #0
    b _pm_ep_22

.globl _pm_ep_22_1
.p2align 2
_pm_ep_22_1:
    mov w0, #1
    b _pm_ep_22

.globl _pm_ep_22_m1
.p2align 2
_pm_ep_22_m1:
    mov w0, #-1
    b _pm_ep_22

.globl _pm_ep_20_0
.p2align 2
_pm_ep_20_0:
    mov w0, #0
    b _pm_ep_20

.globl _pm_ep_20_1
.p2align 2
_pm_ep_20_1:
    mov w0, #1
    b _pm_ep_20

.globl _pm_ep_20_m1
.p2align 2
_pm_ep_20_m1:
    mov w0, #-1
    b _pm_ep_20

.p2align 2
l_ep_22p:
    ldp x21, x22, [sp], #16
    b l_ep_20p

.globl _pm_ep_20
.p2align 2
_pm_ep_20:
    sub sp, x29, #16
    b l_ep_20p

.p2align 2
l_ep_20p:
    ldp x19, x20, [sp], #16
    ldp x29, x30, [sp], #16
    ret

.globl _pm_zero
.p2align 2
_pm_zero:
    mov x2, x1
    mov w1, #0
    b _memset

.globl _pm_zlib_unpack_once
.p2align 2
_pm_zlib_unpack_once:
    stp x29, x30, [sp, #-192]!
    mov x29, sp
    stp x0, x1, [sp, #16]
    stp x2, x3, [sp, #32]
    stp x4, x5, [sp, #48]
    stp x6, x7, [sp, #64]
    stp x8, x17, [sp, #80]
    stp x16, x15, [sp, #96]
    str x14, [sp, #112]
    stp d0, d1, [sp, #128]
    stp d2, d3, [sp, #144]
    stp d4, d5, [sp, #160]
    stp d6, d7, [sp, #176]
Lzuo_spin:
    ldr x17, [sp, #88]
    ldar x0, [x17]
    cmp x0, #2
    b.eq Lzuo_pop
    cbnz x0, Lzuo_wait
    mov x1, #1
    casal x0, x1, [x17]
    cbnz x0, Lzuo_spin
    ldr x9, [sp, #96]
    str x9, [sp, #120]
    add x0, x17, #8
    add x1, sp, #120
    ldr x2, [sp, #104]
    ldr x3, [sp, #112]
    bl _uncompress
    ldr x17, [sp, #88]
    mov x1, #2
    stlr x1, [x17]
    b Lzuo_pop
Lzuo_wait:
    bl _sched_yield
    b Lzuo_spin
Lzuo_pop:
    ldp d6, d7, [sp, #176]
    ldp d4, d5, [sp, #160]
    ldp d2, d3, [sp, #144]
    ldp d0, d1, [sp, #128]
    ldr x8, [sp, #80]
    ldp x6, x7, [sp, #64]
    ldp x4, x5, [sp, #48]
    ldp x2, x3, [sp, #32]
    ldp x0, x1, [sp, #16]
    ldp x29, x30, [sp], #192
    ret

.globl _pm_ticks_to_ns
.p2align 2
_pm_ticks_to_ns:
    adrp x8, l_g_ns_per_tick@PAGE
    ldr d1, [x8, l_g_ns_per_tick@PAGEOFF]
    fcmp d1, #0.0
    b.ne Lttns_mul
    stp x29, x30, [sp, #-32]!
    mov x29, sp
    str x0, [sp, #16]
    bl _pm_cntfrq
    fmov d1, #1.0
    cbz x0, Lttns_store
    ucvtf d2, x0
    movz w9, #0x3b9a, lsl #16
    movk w9, #0xca00
    ucvtf d3, w9
    fdiv d1, d3, d2
Lttns_store:
    adrp x8, l_g_ns_per_tick@PAGE
    str d1, [x8, l_g_ns_per_tick@PAGEOFF]
    ldr x0, [sp, #16]
    ldp x29, x30, [sp], #32
Lttns_mul:
    ucvtf d0, x0
    fmul d0, d0, d1
    ret

.globl _pm_ticks_to_ms
.p2align 2
_pm_ticks_to_ms:
    stp x29, x30, [sp, #-16]!
    mov x29, sp
    bl _pm_ticks_to_ns
    movz w9, #0x000f, lsl #16
    movk w9, #0x4240
    ucvtf d1, w9
    fdiv d0, d0, d1
    ldp x29, x30, [sp], #16
    ret

.globl _pm_now_ms
.p2align 2
_pm_now_ms:
    stp x29, x30, [sp, #-32]!
    mov x29, sp
    add x0, sp, #16
    mov x1, #0
    bl _gettimeofday
    ldr x0, [sp, #16]
    ldrsw x1, [sp, #24]
    mov x2, #1000
    sdiv x1, x1, x2
    madd x0, x0, x2, x1
    ldp x29, x30, [sp], #32
    ret

.globl _pm_arena_init
.p2align 2
_pm_arena_init:
    mov x9, x30
    bl _pm_pro_20m
    sub sp, sp, #16
    str xzr, [sp]
    mov x0, sp
    mov x1, #PM_CACHELINE_V
    mov x2, x20
    bl _posix_memalign
    cbnz w0, Larena_init_fail
    ldr x8, [sp]
    stp x8, xzr, [x19, #OFF_ARENA_BASE]
    stp x20, xzr, [x19, #OFF_ARENA_CAP]
    mov w0, #0
    b Larena_init_ret
Larena_init_fail:
    mov w0, #-1
Larena_init_ret:
    b _pm_ep_20

.p2align 2
l_free_and_zero:
    mov x9, x30
    bl _pm_pro_20
    mov x19, x0
    mov x20, x2
    ldr x0, [x19, x1]
    bl _free
    mov x0, x19
    mov x1, x20
    bl _pm_zero
    b _pm_ep_20

.globl _pm_arena_destroy
.p2align 2
_pm_arena_destroy:
    mov x1, #OFF_ARENA_BASE
    mov x2, #SZ_PM_ARENA
    b l_free_and_zero

.globl _pm_slab_init
.p2align 2
_pm_slab_init:
    mov x9, x30
    bl _pm_pro_22
    sub sp, sp, #16
    mov x19, x0
    mov x8, #8
    cmp x1, x8
    csel x1, x8, x1, lo
    add x1, x1, #15
    and x20, x1, #-16
    mov x21, x2
    str xzr, [sp]
    mov x0, sp
    mov x1, #PM_CACHELINE_V
    mul x2, x20, x21
    bl _posix_memalign
    cbnz w0, Lslab_init_fail
    ldr x8, [sp]
    cbz x21, Lslab_init_empty
    mov x9, #0
    mov x10, x8
Lslab_init_loop:
    add x9, x9, #1
    add x11, x10, x20
    ubfx x12, x11, #0, #48
    cmp x9, x21
    csel x12, x12, xzr, lo
    str x12, [x10]
    mov x10, x11
    b.lo Lslab_init_loop
    ubfx x12, x8, #0, #48
    b Lslab_init_store
Lslab_init_empty:
    mov x12, #0
Lslab_init_store:
    stlr x12, [x19]
    stp x20, x21, [x19, #OFF_SLAB_STRIDE]
    str x8, [x19, #OFF_SLAB_STORAGE]
    add x13, x19, #OFF_SLAB_ACTIVE
    stlr xzr, [x13]
    mov w0, #0
    b Lslab_init_ret
Lslab_init_fail:
    mov w0, #-1
Lslab_init_ret:
    b _pm_ep_22

.globl _pm_slab_destroy
.p2align 2
_pm_slab_destroy:
    mov x1, #OFF_SLAB_STORAGE
    mov x2, #SZ_PM_SLAB
    b l_free_and_zero

.p2align 2
l_alloc_pow2_aligned:
    cmp x0, #2
    b.lo Lpow2_null
    sub x8, x0, #1
    tst x0, x8
    b.ne Lpow2_null
    mov x9, x30
    bl _pm_pro_20
    sub sp, sp, #16
    mul x19, x0, x1
    str xzr, [sp]
    mov x0, sp
    mov x1, #PM_CACHELINE_V
    mov x2, x19
    bl _posix_memalign
    cbnz w0, Lpow2_fail
    ldr x0, [sp]
    mov x1, x19
    bl _pm_zero
    ldr x0, [sp]
    b Lpow2_ret
Lpow2_fail:
    mov x0, #0
Lpow2_ret:
    b _pm_ep_20
Lpow2_null:
    mov x0, #0
    ret

.p2align 2
l_ring8_init:
    mov x9, x30
    bl _pm_pro_20m
    mov x0, x1
    mov x1, #8
    bl l_alloc_pow2_aligned
    cbz x0, Lr8_fail
    sub x8, x20, #1
    stp x8, x0, [x19, #OFF_SPSC_MASK]
    str xzr, [x19, #OFF_SPSC_HEAD]
    str xzr, [x19, #OFF_SPSC_TAIL]
    mov w0, #0
    b Lr8_ret
Lr8_fail:
    mov w0, #-1
Lr8_ret:
    b _pm_ep_20

.globl _pm_spsc_init
.p2align 2
_pm_spsc_init:
    b l_ring8_init

.globl _pm_spsc_destroy
.p2align 2
_pm_spsc_destroy:
    mov x1, #OFF_SPSC_SLOTS
    mov x2, #SZ_PM_SPSC
    b l_free_and_zero

.globl _pm_mpmc_init
.p2align 2
_pm_mpmc_init:
    mov x9, x30
    bl _pm_pro_20m
    mov x0, x1
    mov x1, #SZ_PM_MPMC_SLOT
    bl l_alloc_pow2_aligned
    cbz x0, Lmpmc_init_fail
    mov x8, #0
    mov x9, x0
Lmpmc_init_loop:
    str x8, [x9], #SZ_PM_MPMC_SLOT
    add x8, x8, #1
    cmp x8, x20
    b.lo Lmpmc_init_loop
    sub x8, x20, #1
    stp x8, x0, [x19, #OFF_MPMC_MASK]
    str xzr, [x19, #OFF_MPMC_ENQ]
    str xzr, [x19, #OFF_MPMC_DEQ]
    mov w0, #0
    b Lmpmc_init_ret
Lmpmc_init_fail:
    mov w0, #-1
Lmpmc_init_ret:
    b _pm_ep_20

.globl _pm_mpmc_destroy
.p2align 2
_pm_mpmc_destroy:
    mov x1, #OFF_MPMC_SLOTS
    mov x2, #SZ_PM_MPMC
    b l_free_and_zero

.globl _pm_ws_init
.p2align 2
_pm_ws_init:
    b l_ring8_init

.globl _pm_ws_destroy
.p2align 2
_pm_ws_destroy:
    mov x1, #OFF_WS_SLOTS
    mov x2, #SZ_PM_WS
    b l_free_and_zero

.globl _pm_buf_init
.p2align 2
_pm_buf_init:
    mov x9, x30
    bl _pm_pro_20m
    mov x8, #64
    cmp x1, x8
    csel x20, x8, x1, lo
    mov x0, x20
    bl _malloc
    str x0, [x19, #OFF_BUF_DATA]
    str xzr, [x19, #OFF_BUF_LEN]
    cmp x0, #0
    csel x8, x20, xzr, ne
    str x8, [x19, #OFF_BUF_CAP]
    cbz x0, Lbi_done
    strb wzr, [x0]
Lbi_done:
    b _pm_ep_20

.globl _pm_buf_free
.p2align 2
_pm_buf_free:
    mov x1, #OFF_BUF_DATA
    mov x2, #SZ_PM_BUF
    b l_free_and_zero

.globl _pm_buf_clear
.p2align 2
_pm_buf_clear:
    str xzr, [x0, #OFF_BUF_LEN]
    ldr x8, [x0, #OFF_BUF_DATA]
    cbz x8, Lbc_done
    strb wzr, [x8]
Lbc_done:
    ret

.globl _pm_buf_reserve
.p2align 2
_pm_buf_reserve:
    ldp x8, x9, [x0, #OFF_BUF_LEN]
    add x10, x8, x1
    add x10, x10, #1
    cmp x10, x9
    b.ls Lbr_ok
    mov x11, #64
    cmp x9, #0
    csel x8, x9, x11, ne
Lbr_grow:
    cmp x8, x10
    b.hs Lbr_realloc
    lsl x8, x8, #1
    b Lbr_grow
Lbr_realloc:
    mov x9, x30
    bl _pm_pro_20m
    mov x20, x8
    ldr x0, [x19, #OFF_BUF_DATA]
    mov x1, x20
    bl _realloc
    cbz x0, Lbr_pop
    str x0, [x19, #OFF_BUF_DATA]
    str x20, [x19, #OFF_BUF_CAP]
Lbr_pop:
    b _pm_ep_20
Lbr_ok:
    ret

.globl _pm_buf_append
.p2align 2
_pm_buf_append:
    cbz x2, Lba_ret
    mov x9, x30
    bl _pm_pro_22m
    mov x1, x21
    bl _pm_buf_reserve
    ldp x8, x9, [x19, #OFF_BUF_DATA]
    add x0, x8, x9
    mov x1, x20
    mov x2, x21
    bl _memcpy
    ldp x8, x9, [x19, #OFF_BUF_DATA]
    add x9, x9, x21
    str x9, [x19, #OFF_BUF_LEN]
    strb wzr, [x8, x9]
    b _pm_ep_22
Lba_ret:
    ret

.globl _pm_buf_append_cstr
.p2align 2
_pm_buf_append_cstr:
    cbz x1, Lbac_ret
    mov x2, x1
Lbac_len:
    ldrb w8, [x2], #1
    cbnz w8, Lbac_len
    sub x2, x2, x1
    sub x2, x2, #1
    b _pm_buf_append
Lbac_ret:
    ret

.globl _pm_buf_append_char
.p2align 2
_pm_buf_append_char:
    ldp x8, x9, [x0, #OFF_BUF_DATA]
    ldr x10, [x0, #OFF_BUF_CAP]
    add x11, x9, #2
    cmp x11, x10
    b.hi Lbach_slow
    strb w1, [x8, x9]
    add x9, x9, #1
    strb wzr, [x8, x9]
    str x9, [x0, #OFF_BUF_LEN]
    ret
Lbach_slow:
    mov x9, x30
    bl _pm_pro_20m
    mov x1, #1
    bl _pm_buf_reserve
    ldp x8, x9, [x19, #OFF_BUF_DATA]
    strb w20, [x8, x9]
    add x9, x9, #1
    strb wzr, [x8, x9]
    str x9, [x19, #OFF_BUF_LEN]
    b _pm_ep_20

.globl _pm_buf_append_u64
.p2align 2
_pm_buf_append_u64:
    stp x29, x30, [sp, #-48]!
    mov x29, sp
    add x8, sp, #48
    mov x9, x8
    mov x10, #10
Lbu64_loop:
    udiv x11, x1, x10
    msub x12, x11, x10, x1
    add w12, w12, #0x30
    strb w12, [x9, #-1]!
    mov x1, x11
    cbnz x1, Lbu64_loop
    mov x1, x9
    sub x2, x8, x9
    bl _pm_buf_append
    ldp x29, x30, [sp], #48
    ret

.globl _pm_buf_append_i64
.p2align 2
_pm_buf_append_i64:
    cmp x1, #0
    b.lt Lbai64_neg
    b _pm_buf_append_u64
Lbai64_neg:
    mov x9, x30
    bl _pm_pro_20m
    neg x20, x1
    mov w1, #0x2d
    bl _pm_buf_append_char
    mov x0, x19
    mov x1, x20
    bl _pm_buf_append_u64
    b _pm_ep_20

.globl _pm_buf_append_json_str
.p2align 2
_pm_buf_append_json_str:
    mov x9, x30
    bl _pm_pro_22m
    add x8, x21, x21, lsl #1
    add x1, x8, x8
    add x1, x1, #2
    bl _pm_buf_reserve
    ldp x8, x9, [x19, #OFF_BUF_DATA]
    ldr x10, [x19, #OFF_BUF_CAP]
    mov w11, #0x22
    strb w11, [x8, x9]
    add x9, x9, #1
    str x9, [x19, #OFF_BUF_LEN]
    add x0, x8, x9
    sub x1, x10, x9
    sub x1, x1, #2
    mov x2, x20
    mov x3, x21
    bl _pm_json_escape_copy
    ldp x8, x9, [x19, #OFF_BUF_DATA]
    add x9, x9, x0
    mov w11, #0x22
    strb w11, [x8, x9]
    add x9, x9, #1
    strb wzr, [x8, x9]
    str x9, [x19, #OFF_BUF_LEN]
    b _pm_ep_22

.globl _pm_buf_append_fmt
.p2align 2
_pm_buf_append_fmt:
    mov x9, x30
    bl _pm_pro_20m
    sub sp, sp, #320
    mov x2, x1
    mov x0, sp
    mov x1, #320
    add x3, x29, #16
    bl _vsnprintf
    cmp w0, #0
    b.le Lbaf_done
    mov w8, #319
    cmp w0, #320
    csel w2, w0, w8, lo
    mov x0, x19
    mov x1, sp
    bl _pm_buf_append
Lbaf_done:
    b _pm_ep_20

.globl _pm_write_all
.p2align 2
_pm_write_all:
    mov x9, x30
    bl _pm_pro_22m
    mov x22, #0
Lwa_loop:
    cmp x22, x21
    b.hs Lwa_ok
    mov w0, w19
    add x1, x20, x22
    sub x2, x21, x22
    bl _write
    cmp x0, #0
    b.gt Lwa_adv
    b.eq Lwa_ok
    bl ___error
    ldr w0, [x0]
    cmp w0, #SYS_EINTR
    b.eq Lwa_loop
    b Lwa_ret
Lwa_adv:
    add x22, x22, x0
    b Lwa_loop
Lwa_ok:
    mov w0, #0
Lwa_ret:
    b _pm_ep_22

.zerofill __DATA,__bss,l_g_ns_per_tick,8,3

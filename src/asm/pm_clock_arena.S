.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.globl _pm_cntvct
.p2align 2
_pm_cntvct:
    isb
    mrs x0, cntvct_el0
    ret

.globl _pm_cntfrq
.p2align 2
_pm_cntfrq:
    mrs x0, cntfrq_el0
    ret

.globl _pm_arena_alloc
.p2align 4
_pm_arena_alloc:
    cmp x2, #0
    csinc x2, x2, xzr, ne
    sub x3, x2, #1
    ldr x4, [x0, #8]
    add x5, x4, x3
    bic x5, x5, x3
    add x6, x5, x1
    ldr x7, [x0, #16]
    cmp x6, x7
    b.hi Larena_oom
    str x6, [x0, #8]
    ldr x8, [x0, #24]
    cmp x6, x8
    csel x8, x6, x8, hi
    str x8, [x0, #24]
    ldr x9, [x0, #0]
    add x0, x9, x5
    ret
Larena_oom:
    mov x0, #0
    ret

.globl _pm_arena_reset
.p2align 2
_pm_arena_reset:
    str xzr, [x0, #8]
    ret

.globl _pm_slab_alloc
.p2align 2
_pm_slab_alloc:
Lslab_alloc_retry:
    ldar x1, [x0]
    ubfx x2, x1, #0, #48
    cbz x2, Lslab_alloc_empty
    ldr x3, [x2]
    ubfx x3, x3, #0, #48
    lsr x4, x1, #48
    add x4, x4, #1
    bfi x3, x4, #48, #16
    mov x5, x1
    casal x5, x3, [x0]
    cmp x5, x1
    b.ne Lslab_alloc_retry
    add x6, x0, #32
    mov x7, #1
    staddl x7, [x6]
    mov x0, x2
    ret
Lslab_alloc_empty:
    mov x0, #0
    ret

.globl _pm_slab_free
.p2align 2
_pm_slab_free:
    cbz x1, Lslab_free_done
    ubfx x2, x1, #0, #48
Lslab_free_retry:
    ldar x3, [x0]
    ubfx x4, x3, #0, #48
    str x4, [x2]
    lsr x5, x3, #48
    add x5, x5, #1
    mov x6, x2
    bfi x6, x5, #48, #16
    mov x7, x3
    casal x7, x6, [x0]
    cmp x7, x3
    b.ne Lslab_free_retry
    add x8, x0, #32
    mov x9, #-1
    staddl x9, [x8]
Lslab_free_done:
    ret

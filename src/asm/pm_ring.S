.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.globl _pm_spsc_push
.p2align 4
_pm_spsc_push:
    ldr x2, [x0, #0]
    ldr x3, [x0, #128]
    add x4, x0, #256
    ldar x5, [x4]
    sub x6, x3, x5
    add x7, x2, #1
    cmp x6, x7
    b.hs Lspsc_push_full
    ldr x8, [x0, #8]
    and x9, x3, x2
    str x1, [x8, x9, lsl #3]
    add x3, x3, #1
    add x10, x0, #128
    stlr x3, [x10]
    mov x0, #1
    ret
Lspsc_push_full:
    mov x0, #0
    ret

.globl _pm_spsc_pop
.p2align 4
_pm_spsc_pop:
    ldr x2, [x0, #0]
    ldr x3, [x0, #256]
    add x4, x0, #128
    ldar x5, [x4]
    cmp x3, x5
    b.eq Lspsc_pop_empty
    ldr x6, [x0, #8]
    and x7, x3, x2
    ldr x8, [x6, x7, lsl #3]
    str x8, [x1]
    add x3, x3, #1
    add x9, x0, #256
    stlr x3, [x9]
    mov x0, #1
    ret
Lspsc_pop_empty:
    mov x0, #0
    ret

.globl _pm_mpmc_push
.p2align 2
_pm_mpmc_push:
    ldr x2, [x0, #0]
    ldr x3, [x0, #8]
    add x4, x0, #128
Lmpmc_push_loop:
    ldar x5, [x4]
    and x6, x5, x2
    add x7, x3, x6, lsl #4
    ldar x8, [x7]
    subs x9, x8, x5
    b.eq Lmpmc_push_claim
    b.lt Lmpmc_push_full
    b Lmpmc_push_loop
Lmpmc_push_claim:
    add x10, x5, #1
    mov x11, x5
    casal x11, x10, [x4]
    cmp x11, x5
    b.ne Lmpmc_push_loop
    str x1, [x7, #8]
    stlr x10, [x7]
    mov x0, #1
    ret
Lmpmc_push_full:
    mov x0, #0
    ret

.globl _pm_mpmc_pop
.p2align 2
_pm_mpmc_pop:
    ldr x2, [x0, #0]
    ldr x3, [x0, #8]
    add x4, x0, #256
Lmpmc_pop_loop:
    ldar x5, [x4]
    and x6, x5, x2
    add x7, x3, x6, lsl #4
    ldar x8, [x7]
    add x9, x5, #1
    subs x10, x8, x9
    b.eq Lmpmc_pop_claim
    b.lt Lmpmc_pop_empty
    b Lmpmc_pop_loop
Lmpmc_pop_claim:
    mov x11, x5
    casal x11, x9, [x4]
    cmp x11, x5
    b.ne Lmpmc_pop_loop
    ldr x12, [x7, #8]
    str x12, [x1]
    add x13, x5, x2
    add x13, x13, #1
    stlr x13, [x7]
    mov x0, #1
    ret
Lmpmc_pop_empty:
    mov x0, #0
    ret

.globl _pm_ws_push
.p2align 4
_pm_ws_push:
    ldr x2, [x0, #0]
    ldr x3, [x0, #128]
    add x4, x0, #256
    ldar x5, [x4]
    sub x6, x3, x5
    add x7, x2, #1
    cmp x6, x7
    b.ge Lws_push_full
    ldr x8, [x0, #8]
    and x9, x3, x2
    str x1, [x8, x9, lsl #3]
    add x3, x3, #1
    add x10, x0, #128
    stlr x3, [x10]
    mov x0, #1
    ret
Lws_push_full:
    mov x0, #0
    ret

.globl _pm_ws_pop
.p2align 2
_pm_ws_pop:
    add x2, x0, #128
    add x3, x0, #256
    ldr x4, [x2]
    sub x4, x4, #1
    str x4, [x2]
    dmb ish
    ldar x5, [x3]
    cmp x5, x4
    b.gt Lws_pop_empty_restore
    ldr x6, [x0, #0]
    ldr x7, [x0, #8]
    and x8, x4, x6
    ldr x9, [x7, x8, lsl #3]
    cmp x5, x4
    b.lt Lws_pop_ok
    add x10, x5, #1
    mov x11, x5
    casal x11, x10, [x3]
    str x10, [x2]
    cmp x11, x5
    b.ne Lws_pop_fail
Lws_pop_ok:
    str x9, [x1]
    mov x0, #1
    ret
Lws_pop_empty_restore:
    str x5, [x2]
Lws_pop_fail:
    mov x0, #0
    ret

.globl _pm_ws_steal
.p2align 2
_pm_ws_steal:
    add x2, x0, #256
    add x3, x0, #128
    ldar x4, [x2]
    dmb ish
    ldar x5, [x3]
    cmp x4, x5
    b.ge Lws_steal_fail
    ldr x6, [x0, #0]
    ldr x7, [x0, #8]
    and x8, x4, x6
    ldr x9, [x7, x8, lsl #3]
    add x10, x4, #1
    mov x11, x4
    casal x11, x10, [x2]
    cmp x11, x4
    b.ne Lws_steal_fail
    str x9, [x1]
    mov x0, #1
    ret
Lws_steal_fail:
    mov x0, #0
    ret

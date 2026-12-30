.equ EXT_LIMIT, 32
.equ EXT_SLOT, 16
.equ EXT_RTLD_NOW_LOCAL_FIRST, 0x106

.zerofill __DATA,__bss,_ext_count,8,3
.zerofill __DATA,__bss,_ext_commands,EXT_LIMIT*EXT_SLOT,3

.text
.p2align 2
.globl _pm_extension_load
_pm_extension_load:
    stp x29, x30, [sp, #-48]!
    mov x29, sp
    stp x19, x20, [sp, #16]
    stp x21, x22, [sp, #32]
    cbz x0, Lload_fail
    ldrb w9, [x0]
    cmp w9, #'/'
    b.ne Lload_fail
    mov x19, x0
    mov w1, #'.'
    bl _strrchr
    cbz x0, Lload_fail
    adrp x1, Lsuffix@PAGE
    add x1, x1, Lsuffix@PAGEOFF
    bl _strcmp
    cbnz w0, Lload_fail
    mov x0, x19
    mov w1, #EXT_RTLD_NOW_LOCAL_FIRST
    bl _dlopen
    cbz x0, Lload_fail
    mov x19, x0
    adrp x1, Lentry@PAGE
    add x1, x1, Lentry@PAGEOFF
    bl _dlsym
    cbz x0, Lclose
    mov x9, x0
    adrp x20, _ext_count@PAGE
    add x20, x20, _ext_count@PAGEOFF
    ldr x21, [x20]
    adrp x0, _ext_register@PAGE
    add x0, x0, _ext_register@PAGEOFF
    blr x9
    cbnz w0, Lrollback
    ldr x9, [x20]
    cmp x9, x21
    b.ne Lload_done
Lrollback:
    str x21, [x20]
Lclose:
    mov x0, x19
    bl _dlclose
Lload_fail:
    mov w0, #-1
Lload_done:
    ldp x21, x22, [sp, #32]
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #48
    ret

.p2align 2
_ext_register:
    cbz x0, Lreject
    cbz x1, Lreject
    mov x8, x0
    adrp x9, Lallowed@PAGE
    add x9, x9, Lallowed@PAGEOFF
Lvalidate:
    ldrb w10, [x8], #1
    cbz w10, Lvalidated
    mov x11, x9
Lallowed_loop:
    ldrb w12, [x11], #1
    cbz w12, Lreject
    cmp w12, w10
    b.ne Lallowed_loop
    b Lvalidate
Lvalidated:
    sub x8, x8, x0
    cmp x8, #2
    b.lo Lreject
    cmp x8, #64
    b.hi Lreject
    adrp x9, Lreserved@PAGE
    add x9, x9, Lreserved@PAGEOFF
Lreserved_next:
    mov x10, x0
Lreserved_cmp:
    ldrb w11, [x9], #1
    ldrb w12, [x10], #1
    cmp w11, w12
    b.ne Lreserved_skip
    cbnz w11, Lreserved_cmp
    b Lreject
Lreserved_skip:
    cbz w11, Lreserved_end
    ldrb w11, [x9], #1
    b Lreserved_skip
Lreserved_end:
    ldrb w11, [x9]
    cbnz w11, Lreserved_next
    mov x2, x1
    mov x3, x30
    bl Llookup
    mov x30, x3
    cbnz x0, Lreject
    cmp x5, #EXT_LIMIT
    b.hs Lreject
    stp x4, x2, [x6]
    add x5, x5, #1
    str x5, [x7]
    mov w0, #0
    ret
Lreject:
    mov w0, #-1
    ret

.globl _pm_extension_dispatch
.p2align 2
_pm_extension_dispatch:
    cbz x0, Lmiss
    ldrb w9, [x0], #1
    cmp w9, #'/'
    b.ne Lmiss
    mov x3, x30
    bl Llookup
    mov x30, x3
    cbz x0, Lmiss
    mov x9, x0
Largs:
    ldrb w10, [x1], #1
    cmp w10, #' '
    b.eq Largs
    cmp w10, #9
    b.eq Largs
    sub x0, x1, #1
    br x9

Llookup:
    mov x4, x0
    adrp x7, _ext_count@PAGE
    add x7, x7, _ext_count@PAGEOFF
    ldr x5, [x7]
    adrp x6, _ext_commands@PAGE
    add x6, x6, _ext_commands@PAGEOFF
    mov x8, x5
Lnext:
    cbz x8, Lmiss
    ldp x9, x0, [x6], #EXT_SLOT
    sub x8, x8, #1
    mov x1, x4
Lmatch:
    ldrb w10, [x9], #1
    ldrb w11, [x1]
    cbz w10, Lboundary
    cmp w10, w11
    b.ne Lnext
    add x1, x1, #1
    b Lmatch
Lboundary:
    cbz w11, Lfound
    cmp w11, #' '
    b.eq Lfound
    cmp w11, #9
    b.ne Lnext
Lfound:
    ret
Lmiss:
    mov x0, #0
    ret

.section __TEXT,__cstring,cstring_literals
Lsuffix: .asciz ".dylib"
Lentry: .asciz "pm_extension_init_v1"
Lallowed: .asciz "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-"
.section __TEXT,__const
Lreserved: .asciz "quit\0exit\0clear\0help\0settings\0compact\0model\0provider\0subagents\0login\0logout\0trust-extension\0"

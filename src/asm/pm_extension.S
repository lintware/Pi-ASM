.include "pm_common_defs.inc"

.equ EXT_LIMIT, 32
.equ EXT_SLOT, 16
.equ EXT_RTLD_NOW_LOCAL_FIRST, 0x106

.zerofill __DATA,__bss,_ext_count,8,3
.zerofill __DATA,__bss,_ext_commands,EXT_LIMIT*EXT_SLOT,3

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.globl _pm_extension_load
.p2align 2
_pm_extension_load:
    mov x9, x30
    bl _pm_pro_22m
    cbz x19, Lload_fail
    ldrb w9, [x19]
    cmp w9, #'/'
    b.ne Lload_fail
    bl _pm_str_ensure
    mov x0, x19
    mov w1, #'.'
    bl _strrchr
    cbz x0, Lload_fail
    mov w1, #EXT_SUFFIX
    bl _pm_scmp
    cbnz w0, Lload_fail
    mov x0, x19
    mov w1, #EXT_RTLD_NOW_LOCAL_FIRST
    bl _dlopen
    cbz x0, Lload_fail
    mov x19, x0
    mov w0, #EXT_ENTRY
    bl _pm_sp
    mov x1, x0
    mov x0, x19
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
    b _pm_ep_22

.p2align 2
_ext_register:
    mov x9, x30
    bl _pm_pro_20m
    cbz x19, Lreject
    cbz x20, Lreject
    mov x8, x19
Lvalidate:
    ldrb w0, [x8], #1
    cbz w0, Lvalidated
    cmp w0, #'_'
    b.eq Lvalidate
    cmp w0, #'-'
    b.eq Lvalidate
    bl _pm_is_alnum
    cbnz w0, Lvalidate
    b Lreject
Lvalidated:
    sub x8, x8, x19
    cmp x8, #2
    b.lo Lreject
    cmp x8, #64
    b.hi Lreject
    mov x0, x19
    mov w1, #EXT_RESERVED
    bl _pm_cstr_table_match
    tbz w0, #31, Lreject
    mov x0, x19
    bl Llookup
    cbnz x0, Lreject
    cmp x5, #EXT_LIMIT
    b.hs Lreject
    stp x4, x20, [x6]
    add x5, x5, #1
    str x5, [x7]
    mov w0, #0
    b _pm_ep_20
Lreject:
    mov w0, #-1
    b _pm_ep_20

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

.text
.p2align 2
.globl _pm_extension_init_v1
_pm_extension_init_v1:
    mov x9, x0
    adrp x0, Lname@PAGE
    add x0, x0, Lname@PAGEOFF
    adrp x1, _probe_handler@PAGE
    add x1, x1, _probe_handler@PAGEOFF
    br x9

_probe_handler:
    stp x29, x30, [sp, #-16]!
    mov x29, sp
    adrp x1, Largs@PAGE
    add x1, x1, Largs@PAGEOFF
    bl _strcmp
    cmp w0, #0
    adrp x0, Lok@PAGE
    add x0, x0, Lok@PAGEOFF
    csel x0, x0, xzr, eq
    ldp x29, x30, [sp], #16
    ret

.section __TEXT,__cstring,cstring_literals
Lname: .asciz "probe"
Largs: .asciz "two words"
Lok: .asciz "PROBE_OK"

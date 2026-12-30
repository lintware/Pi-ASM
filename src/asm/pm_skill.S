.include "pm_asm_abi.inc"

.equ SKILL_LIMIT, 65536
.equ SKILL_OPEN, 0x104

.text
.globl _pm_skill_prompt
.p2align 2
_pm_skill_prompt:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #SIZEOF_STAT
    cbz x19, Lsk_fail
    cbz x20, Lsk_fail
    mov w1, #SKILL_OPEN
    bl _open
    tbnz w0, #31, Lsk_fail
    mov w19, w0
    mov x1, sp
    bl _fstat
    cbnz w0, Lsk_close
    ldrh w9, [sp, #OFF_STAT_MODE]
    and w9, w9, #0xf000
    cmp w9, #0x8000
    b.ne Lsk_close
    ldr x21, [sp, #OFF_STAT_SIZE]
    cbz x21, Lsk_close
    cmp x21, #SKILL_LIMIT
    b.hi Lsk_close
    mov x0, x20
    bl _strlen
    add x9, x21, #3
    adds x0, x0, x9
    b.cs Lsk_close
    bl _malloc
    cbz x0, Lsk_close
    mov x22, x0
    mov x23, #0
Lsk_read:
    mov w0, w19
    add x1, x22, x23
    sub x2, x21, x23
    add x2, x2, #1
    bl _read
    tbnz x0, #63, Lsk_ioerr
    cbz x0, Lsk_eof
    add x23, x23, x0
    cmp x23, x21
    b.ls Lsk_read
Lsk_ioerr:
    mov x23, #0
Lsk_eof:
    mov w0, w19
    bl _close
    cbnz w0, Lsk_free
    cmp x23, x21
    b.ne Lsk_free
    mov x0, x22
    mov w1, #0
    mov x2, x21
    bl _memchr
    cbnz x0, Lsk_free
    add x23, x22, x21
    strb wzr, [x23]
    mov x24, x22
Lsk_line:
    mov x0, x24
    mov w1, #10
    bl _strchr
    cmp x0, #0
    csel x9, x0, x23, ne
    cmp x9, x24
    b.eq Lsk_other
    ldurb w10, [x9, #-1]
    cmp w10, #13
    sub x9, x9, x24
    cinc x10, xzr, eq
    sub x9, x9, x10
    cmp x9, #3
    b.ne Lsk_other
    ldr w9, [x24]
    and w9, w9, #0xffffff
    mov w10, #0x2d2d
    movk w10, #0x2d, lsl #16
    cmp w9, w10
    b.ne Lsk_other
    cbz x0, Lsk_free
    cmp x24, x22
    add x24, x0, #1
    b.eq Lsk_line
    b Lsk_trim
Lsk_other:
    cmp x24, x22
    b.eq Lsk_trim
    cbz x0, Lsk_free
    add x24, x0, #1
    b Lsk_line
Lsk_trim:
    cmp x23, x24
    b.ls Lsk_free
    ldurb w9, [x23, #-1]
    cmp w9, #32
    b.hi Lsk_copy
    sub x23, x23, #1
    b Lsk_trim
Lsk_copy:
    sub x21, x23, x24
    mov x0, x22
    mov x1, x24
    mov x2, x21
    bl _memmove
    add x0, x22, x21
    mov w9, #0x0a0a
    strh w9, [x0], #2
    mov x1, x20
    bl _strcpy
    mov x0, x22
    b _pm_ep_24
Lsk_free:
    mov x0, x22
    bl _free
    b Lsk_fail
Lsk_close:
    mov w0, w19
    bl _close
Lsk_fail:
    mov x0, #0
    b _pm_ep_24

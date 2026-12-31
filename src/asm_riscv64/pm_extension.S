.include "pm_asm_abi_linux_riscv64.inc"
.include "pm_common_defs.inc"

.equ EXT_LIMIT, 32
.equ EXT_SLOT, 16

.bss
.p2align 3
ext_count:
    .zero 8
ext_commands:
    .zero EXT_LIMIT*EXT_SLOT

.section .rodata
.p2align 2
Lext_so_sfx:
    .asciz ".so"

.text

.globl pm_extension_load
.p2align 2
pm_extension_load:
    mv t0, ra
    call pm_pro_22m
    beqz s1, Lload_fail
    lbu t0, 0(s1)
    li t1, '/'
    bne t0, t1, Lload_fail
    call pm_str_ensure
    mv a0, s1
    li a1, '.'
    call strrchr
    beqz a0, Lload_fail
    mv s2, a0
    li a1, EXT_SUFFIX
    call pm_scmp
    beqz a0, Lload_sfx_ok
    mv a0, s2
    lla a1, Lext_so_sfx
    call strcmp
    bnez a0, Lload_fail
Lload_sfx_ok:
    mv a0, s1
    li a1, SYS_RTLD_NOW
    call dlopen
    beqz a0, Lload_fail
    mv s1, a0
    li a1, EXT_ENTRY
    call pm_sp1
    mv a0, s1
    call dlsym
    beqz a0, Lclose
    mv t0, a0
    lla s2, ext_count
    ld s3, 0(s2)
    lla a0, ext_register
    jalr ra, t0, 0
    bnez a0, Lrollback
    ld t0, 0(s2)
    bne t0, s3, Lload_done
Lrollback:
    sd s3, 0(s2)
Lclose:
    mv a0, s1
    call dlclose
Lload_fail:
    li a0, -1
Lload_done:
    tail pm_ep_22

.p2align 2
ext_register:
    mv t0, ra
    call pm_pro_20m
    beqz s1, Lreject
    beqz s2, Lreject
    mv t4, s1
Lvalidate:
    lbu a0, 0(t4)
    addi t4, t4, 1
    beqz a0, Lvalidated
    li t0, '_'
    beq a0, t0, Lvalidate
    li t0, '-'
    beq a0, t0, Lvalidate
    addi sp, sp, -16
    sd t4, 0(sp)
    call pm_is_alnum
    ld t4, 0(sp)
    addi sp, sp, 16
    bnez a0, Lvalidate
    j Lreject
Lvalidated:
    sub t0, t4, s1
    li t1, 2
    bltu t0, t1, Lreject
    li t1, 64
    bltu t1, t0, Lreject
    mv a0, s1
    li a1, EXT_RESERVED
    call pm_cstr_table_match
    bgez a0, Lreject
    mv a0, s1
    call Llookup
    bnez a0, Lreject
    li t0, EXT_LIMIT
    bgeu t5, t0, Lreject
    sd t4, 0(t6)
    sd s2, 8(t6)
    addi t5, t5, 1
    sd t5, 0(t3)
    tail pm_ep_20_0
Lreject:
    tail pm_ep_20_m1

.globl pm_extension_dispatch
.p2align 2
pm_extension_dispatch:
    beqz a0, Lmiss
    lbu t0, 0(a0)
    addi a0, a0, 1
    li t1, '/'
    bne t0, t1, Lmiss
    mv a3, ra
    call Llookup
    mv ra, a3
    beqz a0, Lmiss
    mv t0, a0
Largs:
    lbu t1, 0(a1)
    addi a1, a1, 1
    li t2, ' '
    beq t1, t2, Largs
    li t2, 9
    beq t1, t2, Largs
    addi a0, a1, -1
    jr t0

Llookup:
    mv t4, a0
    lla t3, ext_count
    ld t5, 0(t3)
    lla t6, ext_commands
    mv t2, t5
Lnext:
    beqz t2, Lmiss
    ld t0, 0(t6)
    ld a0, 8(t6)
    addi t6, t6, EXT_SLOT
    addi t2, t2, -1
    mv a1, t4
Lmatch:
    lbu t1, 0(t0)
    addi t0, t0, 1
    lbu a2, 0(a1)
    beqz t1, Lboundary
    bne t1, a2, Lnext
    addi a1, a1, 1
    j Lmatch
Lboundary:
    beqz a2, Lfound
    li t1, ' '
    beq a2, t1, Lfound
    li t1, 9
    bne a2, t1, Lnext
Lfound:
    ret
Lmiss:
    li a0, 0
    ret

.section .note.GNU-stack,"",@progbits

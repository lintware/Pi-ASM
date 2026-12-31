.include "pm_asm_abi_linux_riscv64.inc"

.equ SKILL_LIMIT, 65536
.equ SKILL_OPEN, (SYS_O_RDONLY | SYS_O_NONBLOCK | SYS_O_NOFOLLOW)

.text
.globl pm_skill_prompt
.p2align 2
pm_skill_prompt:
    mv t0, ra
    call pm_pro_24m
    addi sp, sp, -SIZEOF_STAT
    beqz s1, Lsk_fail
    beqz s2, Lsk_fail
    mv a0, s1
    li a1, SKILL_OPEN
    call open
    bltz a0, Lsk_fail
    mv s1, a0
    mv a1, sp
    call fstat
    bnez a0, Lsk_close
    lwu t0, OFF_STAT_MODE(sp)
    li t1, SYS_S_IFMT
    and t0, t0, t1
    li t1, SYS_S_IFREG
    bne t0, t1, Lsk_close
    ld s3, OFF_STAT_SIZE(sp)
    beqz s3, Lsk_close
    li t0, SKILL_LIMIT
    bltu t0, s3, Lsk_close
    mv a0, s2
    call strlen
    addi t0, s3, 3
    add a0, a0, t0
    bltu a0, t0, Lsk_close
    call malloc
    beqz a0, Lsk_close
    mv s4, a0
    li s5, 0
Lsk_read:
    mv a0, s1
    add a1, s4, s5
    sub a2, s3, s5
    addi a2, a2, 1
    call read
    bltz a0, Lsk_ioerr
    beqz a0, Lsk_eof
    add s5, s5, a0
    bleu s5, s3, Lsk_read
Lsk_ioerr:
    li s5, 0
Lsk_eof:
    mv a0, s1
    call close
    bnez a0, Lsk_free
    bne s5, s3, Lsk_free
    mv a0, s4
    li a1, 0
    mv a2, s3
    call memchr
    bnez a0, Lsk_free
    add s5, s4, s3
    sb zero, 0(s5)
    mv s6, s4
Lsk_line:
    mv a0, s6
    li a1, 10
    call strchr
    mv t0, a0
    bnez t0, Lsk_hasnl
    mv t0, s5
Lsk_hasnl:
    beq t0, s6, Lsk_other
    lbu t1, -1(t0)
    sub t0, t0, s6
    li t2, 13
    bne t1, t2, Lsk_nocr
    addi t0, t0, -1
Lsk_nocr:
    li t2, 3
    bne t0, t2, Lsk_other
    lbu t0, 0(s6)
    li t2, 0x2d
    bne t0, t2, Lsk_other
    lbu t0, 1(s6)
    bne t0, t2, Lsk_other
    lbu t0, 2(s6)
    bne t0, t2, Lsk_other
    beqz a0, Lsk_free
    beq s6, s4, Lsk_first_sep
    addi s6, a0, 1
    j Lsk_trim
Lsk_first_sep:
    addi s6, a0, 1
    j Lsk_line
Lsk_other:
    beq s6, s4, Lsk_trim
    beqz a0, Lsk_free
    addi s6, a0, 1
    j Lsk_line
Lsk_trim:
    bleu s5, s6, Lsk_free
    lbu t0, -1(s5)
    li t1, 32
    bltu t1, t0, Lsk_copy
    addi s5, s5, -1
    j Lsk_trim
Lsk_copy:
    sub s3, s5, s6
    mv a0, s4
    mv a1, s6
    mv a2, s3
    call memmove
    add a0, s4, s3
    li t0, 10
    sb t0, 0(a0)
    sb t0, 1(a0)
    addi a0, a0, 2
    mv a1, s2
    call strcpy
    mv a0, s4
    tail pm_ep_24
Lsk_free:
    mv a0, s4
    call free
    j Lsk_fail
Lsk_close:
    mv a0, s1
    call close
Lsk_fail:
    tail pm_ep_24_0

.section .note.GNU-stack,"",@progbits

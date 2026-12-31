#if defined(__APPLE__) && defined(__aarch64__)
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
#elif defined(__x86_64__)
.text
.p2align 4
.globl pm_extension_init_v1
pm_extension_init_v1:
    movq %rdi, %rax
    leaq .Lname(%rip), %rdi
    leaq probe_handler(%rip), %rsi
    jmp *%rax

.p2align 4
probe_handler:
    pushq %rbp
    movq %rsp, %rbp
    leaq .Largs(%rip), %rsi
    call strcmp@PLT
    testl %eax, %eax
    leaq .Lok(%rip), %rdx
    xorl %eax, %eax
    cmoveq %rdx, %rax
    popq %rbp
    ret

.section .rodata
.Lname: .asciz "probe"
.Largs: .asciz "two words"
.Lok: .asciz "PROBE_OK"
.section .note.GNU-stack,"",@progbits
#elif defined(__riscv)
.text
.p2align 2
.globl pm_extension_init_v1
pm_extension_init_v1:
    mv t0, a0
    lla a0, .Lname
    lla a1, probe_handler
    jr t0

.p2align 2
probe_handler:
    addi sp, sp, -16
    sd ra, 8(sp)
    lla a1, .Largs
    call strcmp@plt
    bnez a0, 1f
    lla a0, .Lok
    j 2f
1:
    li a0, 0
2:
    ld ra, 8(sp)
    addi sp, sp, 16
    ret

.section .rodata
.Lname: .asciz "probe"
.Largs: .asciz "two words"
.Lok: .asciz "PROBE_OK"
.section .note.GNU-stack,"",@progbits
#endif

.include "pm_asm_abi_linux_x86_64.inc"

.text
.globl pm_tool_dispatch_asm
.type pm_tool_dispatch_asm, @function
.p2align 4
pm_tool_dispatch_asm:
    movq OFF_TTBL_SLOTS(%rdi), %r8
    movq OFF_TTBL_MASK(%rdi), %r9
    testq %r8, %r8
    jz .Ltd_miss
    movl %ecx, %ecx
.Ltd_go:
    movq %rsi, %r10
    andq %r9, %r10
    movq %r10, %rax
    shlq $5, %rax
    leaq (%r8, %rax), %r11
    movl OFF_TSLOT_LEN(%r11), %eax
    cmpl $4, %ecx
    jne .Ltd_not4
    cmpl %ecx, %eax
    jne .Ltd_slow_check
    movl (%rdx), %eax
    cmpq OFF_TSLOT_INLINE(%r11), %rax
    jne .Ltd_slow_check
    movl OFF_TSLOT_IDX(%r11), %eax
    ret
.Ltd_not4:
    leal -4(%rcx), %edi
    cmpl $4, %edi
    ja .Ltd_not_5_to_8
    cmpl %ecx, %eax
    jne .Ltd_slow_check
    movl (%rdx), %eax
    movl (%rdx, %rdi), %r10d
    pushq %rcx
    leal (,%rdi,8), %ecx
    shlq %cl, %r10
    popq %rcx
    orq %r10, %rax
    cmpq OFF_TSLOT_INLINE(%r11), %rax
    jne .Ltd_slow_check
    movl OFF_TSLOT_IDX(%r11), %eax
    ret
.Ltd_not_5_to_8:
    cmpl $2, %ecx
    jne .Ltd_not_2
    cmpl %ecx, %eax
    jne .Ltd_slow_check
    movzwl (%rdx), %eax
    cmpq OFF_TSLOT_INLINE(%r11), %rax
    jne .Ltd_slow_check
    movl OFF_TSLOT_IDX(%r11), %eax
    ret
.Ltd_not_2:
    cmpl $8, %ecx
    ja .Ltd_long_entry
    testl %ecx, %ecx
    jz .Ltd_len0
    cmpl %ecx, %eax
    jne .Ltd_slow_check
    pushq %rcx
    movl %ecx, %edi
    movzbl (%rdx), %eax
    leal -1(%rdi), %ecx
    movzbl (%rdx, %rcx), %r10d
    shll $3, %ecx
    shlq %cl, %r10
    orq %r10, %rax
    movl %edi, %ecx
    shrl $1, %ecx
    movzbl (%rdx, %rcx), %r10d
    shll $3, %ecx
    shlq %cl, %r10
    orq %r10, %rax
    popq %rcx
    cmpq OFF_TSLOT_INLINE(%r11), %rax
    jne .Ltd_slow_check
    movl OFF_TSLOT_IDX(%r11), %eax
    ret
.Ltd_len0:
    testq %rsi, %rsi
    jz .Ltd_hash0
    cmpq %rsi, OFF_TSLOT_HASH(%r11)
    jne .Ltd_slow_check
    testl %eax, %eax
    jne .Ltd_slow_check
    movl OFF_TSLOT_IDX(%r11), %eax
    ret
.Ltd_hash0:
    movl $1, %esi
    jmp .Ltd_go
.Ltd_slow_check:
    testq %rsi, %rsi
    jz .Ltd_hash0
    movq OFF_TSLOT_HASH(%r11), %rax
    testq %rax, %rax
    jz .Ltd_miss
    cmpq %rsi, %rax
    jne .Ltd_probe_next
    cmpl %ecx, OFF_TSLOT_LEN(%r11)
    jne .Ltd_probe_next
    cmpq $0, OFF_TSLOT_INLINE(%r11)
    je .Ltd_cmp_long
    jmp .Ltd_probe_next
.Ltd_long_entry:
    testq %rsi, %rsi
    jz .Ltd_hash0
    movq OFF_TSLOT_HASH(%r11), %rax
    testq %rax, %rax
    jz .Ltd_miss
    cmpq %rsi, %rax
    jne .Ltd_probe_next
    cmpl %ecx, OFF_TSLOT_LEN(%r11)
    jne .Ltd_probe_next
.Ltd_cmp_long:
    movq %rsi, %r10
    andq %r9, %r10
    movq %r9, %rdi
.Ltd_cmp_long_in:
    pushq %rbx
    pushq %rbp
    movq OFF_TSLOT_NAME(%r11), %rax
    movl %ecx, %ebx
    xorl %ebp, %ebp
.Ltd_cmp8:
    cmpl $8, %ebx
    jb .Ltd_cmp1
    movq (%rax, %rbp), %r11
    cmpq (%rdx, %rbp), %r11
    jne .Ltd_cmp_fail
    addq $8, %rbp
    subl $8, %ebx
    jmp .Ltd_cmp8
.Ltd_cmp1:
    testl %ebx, %ebx
    jz .Ltd_cmp_ok
.Ltd_cmp_byte:
    movzbl (%rax, %rbp), %r11d
    cmpb (%rdx, %rbp), %r11b
    jne .Ltd_cmp_fail
    incq %rbp
    decl %ebx
    jnz .Ltd_cmp_byte
.Ltd_cmp_ok:
    popq %rbp
    popq %rbx
    movq %r10, %rax
    shlq $5, %rax
    movl OFF_TSLOT_IDX(%r8, %rax), %eax
    ret
.Ltd_cmp_fail:
    popq %rbp
    popq %rbx
    jmp .Ltd_probe_step
.Ltd_probe_next:
    movq %rsi, %r10
    andq %r9, %r10
    movq %r9, %rdi
.Ltd_probe_step:
    testq %rdi, %rdi
    jz .Ltd_miss
    decq %rdi
    incq %r10
    andq %r9, %r10
    movq %r10, %rax
    shlq $5, %rax
    leaq (%r8, %rax), %r11
    movq OFF_TSLOT_HASH(%r11), %rax
    testq %rax, %rax
    jz .Ltd_miss
    cmpq %rsi, %rax
    jne .Ltd_probe_step
    cmpl %ecx, OFF_TSLOT_LEN(%r11)
    jne .Ltd_probe_step
    jmp .Ltd_cmp_long_in
.Ltd_miss:
    movl $-1, %eax
    ret

.section .note.GNU-stack,"",@progbits

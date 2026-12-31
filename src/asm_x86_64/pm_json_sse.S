.section .rodata
.p2align 4
.Lv_quote:
    .fill 16, 1, 0x22
.Lv_bs:
    .fill 16, 1, 0x5c
.Lv_lbrace:
    .fill 16, 1, 0x7b
.Lv_rbrace:
    .fill 16, 1, 0x7d
.Lv_lbrack:
    .fill 16, 1, 0x5b
.Lv_rbrack:
    .fill 16, 1, 0x5d
.Lv_colon:
    .fill 16, 1, 0x3a
.Lv_comma:
    .fill 16, 1, 0x2c
.Lv_ctrl_max:
    .fill 16, 1, 0x1f

.text

.globl pm_neon_json_scan
.type pm_neon_json_scan, @function
.p2align 4
pm_neon_json_scan:
    xorl %eax, %eax
    xorl %r8d, %r8d
    xorl %r9d, %r9d
    xorl %r10d, %r10d
    movdqa .Lv_quote(%rip), %xmm0
    movdqa .Lv_bs(%rip), %xmm1
    movdqa .Lv_lbrace(%rip), %xmm2
    movdqa .Lv_rbrace(%rip), %xmm3
    movdqa .Lv_lbrack(%rip), %xmm4
    movdqa .Lv_rbrack(%rip), %xmm5
    movdqa .Lv_colon(%rip), %xmm6
    movdqa .Lv_comma(%rip), %xmm7
.Ljs_vec_check:
    leaq 16(%r8), %r11
    cmpq %rsi, %r11
    ja .Ljs_scalar
    testl %r9d, %r9d
    jnz .Ljs_vec_in_str
    movdqu (%rdi, %r8), %xmm8
    movdqa %xmm8, %xmm9
    pcmpeqb %xmm0, %xmm9
    movdqa %xmm8, %xmm10
    pcmpeqb %xmm2, %xmm10
    por %xmm10, %xmm9
    movdqa %xmm8, %xmm10
    pcmpeqb %xmm3, %xmm10
    por %xmm10, %xmm9
    movdqa %xmm8, %xmm10
    pcmpeqb %xmm4, %xmm10
    por %xmm10, %xmm9
    movdqa %xmm8, %xmm10
    pcmpeqb %xmm5, %xmm10
    por %xmm10, %xmm9
    movdqa %xmm8, %xmm10
    pcmpeqb %xmm6, %xmm10
    por %xmm10, %xmm9
    movdqa %xmm8, %xmm10
    pcmpeqb %xmm7, %xmm10
    por %xmm10, %xmm9
    pmovmskb %xmm9, %r11d
    testl %r11d, %r11d
    jz .Ljs_vec_skip16
    jmp .Ljs_chunk_scalar
.Ljs_vec_in_str:
    testl %r10d, %r10d
    jnz .Ljs_chunk_scalar
    movdqu (%rdi, %r8), %xmm8
    movdqa %xmm8, %xmm9
    pcmpeqb %xmm0, %xmm9
    pcmpeqb %xmm1, %xmm8
    por %xmm8, %xmm9
    pmovmskb %xmm9, %r11d
    testl %r11d, %r11d
    jz .Ljs_vec_skip16
.Ljs_chunk_scalar:
    pushq %rbx
    leaq 16(%r8), %r11
.Ljs_chunk_loop:
    cmpq %r11, %r8
    jae .Ljs_chunk_done
    movzbl (%rdi, %r8), %ebx
    testl %r9d, %r9d
    jnz .Ljs_cs_instr
    cmpl $0x22, %ebx
    je .Ljs_cs_open_str
    cmpl $0x7b, %ebx
    je .Ljs_cs_emit
    cmpl $0x7d, %ebx
    je .Ljs_cs_emit
    cmpl $0x5b, %ebx
    je .Ljs_cs_emit
    cmpl $0x5d, %ebx
    je .Ljs_cs_emit
    cmpl $0x3a, %ebx
    je .Ljs_cs_emit
    cmpl $0x2c, %ebx
    je .Ljs_cs_emit
    incq %r8
    jmp .Ljs_chunk_loop
.Ljs_cs_open_str:
    movl $1, %r9d
    xorl %r10d, %r10d
    jmp .Ljs_cs_emit
.Ljs_cs_instr:
    testl %r10d, %r10d
    jnz .Ljs_cs_clear_esc
    cmpl $0x5c, %ebx
    je .Ljs_cs_set_esc
    cmpl $0x22, %ebx
    jne .Ljs_cs_next
    xorl %r9d, %r9d
    jmp .Ljs_cs_emit
.Ljs_cs_set_esc:
    movl $1, %r10d
    incq %r8
    jmp .Ljs_chunk_loop
.Ljs_cs_clear_esc:
    xorl %r10d, %r10d
.Ljs_cs_next:
    incq %r8
    jmp .Ljs_chunk_loop
.Ljs_cs_emit:
    cmpq %rcx, %rax
    jae .Ljs_cs_next
    movl %r8d, (%rdx, %rax, 4)
    incq %rax
    incq %r8
    jmp .Ljs_chunk_loop
.Ljs_chunk_done:
    popq %rbx
    jmp .Ljs_vec_check
.Ljs_vec_skip16:
    addq $16, %r8
    jmp .Ljs_vec_check
.Ljs_scalar:
    cmpq %rsi, %r8
    jae .Ljs_done
    movzbl (%rdi, %r8), %r11d
    testl %r9d, %r9d
    jnz .Ljs_sc_instr
    cmpl $0x22, %r11d
    je .Ljs_sc_open_str
    cmpl $0x7b, %r11d
    je .Ljs_sc_emit
    cmpl $0x7d, %r11d
    je .Ljs_sc_emit
    cmpl $0x5b, %r11d
    je .Ljs_sc_emit
    cmpl $0x5d, %r11d
    je .Ljs_sc_emit
    cmpl $0x3a, %r11d
    je .Ljs_sc_emit
    cmpl $0x2c, %r11d
    je .Ljs_sc_emit
    incq %r8
    jmp .Ljs_scalar
.Ljs_sc_open_str:
    movl $1, %r9d
    xorl %r10d, %r10d
    jmp .Ljs_sc_emit
.Ljs_sc_instr:
    testl %r10d, %r10d
    jnz .Ljs_sc_clear_esc
    cmpl $0x5c, %r11d
    je .Ljs_sc_set_esc
    cmpl $0x22, %r11d
    jne .Ljs_sc_next
    xorl %r9d, %r9d
    jmp .Ljs_sc_emit
.Ljs_sc_set_esc:
    movl $1, %r10d
    incq %r8
    jmp .Ljs_scalar
.Ljs_sc_clear_esc:
    xorl %r10d, %r10d
.Ljs_sc_next:
    incq %r8
    jmp .Ljs_scalar
.Ljs_sc_emit:
    cmpq %rcx, %rax
    jae .Ljs_sc_next
    movl %r8d, (%rdx, %rax, 4)
    incq %rax
    incq %r8
    jmp .Ljs_scalar
.Ljs_done:
    ret

.globl pm_neon_sse_scan_line
.type pm_neon_sse_scan_line, @function
.p2align 4
pm_neon_sse_scan_line:
    movl $0x0a, %edx
    movl $0x0d, %ecx
    jmp .Lscan_pair

.globl pm_neon_json_str_end
.type pm_neon_json_str_end, @function
.p2align 4
pm_neon_json_str_end:
    movl $0x22, %edx
    movl $0x5c, %ecx
.Lscan_pair:
    xorl %eax, %eax
    movd %edx, %xmm0
    pxor %xmm3, %xmm3
    pshufb %xmm3, %xmm0
    movd %ecx, %xmm1
    pshufb %xmm3, %xmm1
.Lsl_vec_check:
    leaq 16(%rax), %r8
    cmpq %rsi, %r8
    ja .Lsl_scalar
    movdqu (%rdi, %rax), %xmm2
    movdqa %xmm2, %xmm4
    pcmpeqb %xmm0, %xmm4
    pcmpeqb %xmm1, %xmm2
    por %xmm2, %xmm4
    pmovmskb %xmm4, %r8d
    testl %r8d, %r8d
    jnz .Lsl_found_vec
    addq $16, %rax
    jmp .Lsl_vec_check
.Lsl_found_vec:
    bsfl %r8d, %r8d
    addq %r8, %rax
    ret
.Lsl_scalar:
    cmpq %rsi, %rax
    jae .Lsl_none
    movzbl (%rdi, %rax), %r8d
    cmpl %edx, %r8d
    je .Lsl_ret
    cmpl %ecx, %r8d
    je .Lsl_ret
    incq %rax
    jmp .Lsl_scalar
.Lsl_ret:
    ret
.Lsl_none:
    movq $-1, %rax
    ret

.globl pm_json_escape_copy
.type pm_json_escape_copy, @function
.p2align 4
pm_json_escape_copy:
    xorl %eax, %eax
    xorl %r8d, %r8d
    movdqa .Lv_ctrl_max(%rip), %xmm0
    movdqa .Lv_quote(%rip), %xmm1
    movdqa .Lv_bs(%rip), %xmm2
.Ljec_vec_check:
    movq %rcx, %r9
    subq %r8, %r9
    cmpq $16, %r9
    jb .Ljec_tail_set
    movq %rsi, %r10
    subq %rax, %r10
    cmpq $16, %r10
    jb .Ljec_tail_set
    movdqu (%rdx, %r8), %xmm3
    movdqa %xmm3, %xmm4
    pminub %xmm0, %xmm4
    pcmpeqb %xmm3, %xmm4
    movdqa %xmm3, %xmm5
    pcmpeqb %xmm1, %xmm5
    movdqa %xmm3, %xmm6
    pcmpeqb %xmm2, %xmm6
    por %xmm5, %xmm4
    por %xmm6, %xmm4
    pmovmskb %xmm4, %r9d
    testl %r9d, %r9d
    jnz .Ljec_chunk_set
    movdqu %xmm3, (%rdi, %rax)
    addq $16, %rax
    addq $16, %r8
    jmp .Ljec_vec_check
.Ljec_chunk_set:
    leaq 16(%r8), %r9
    jmp .Ljec_step_loop
.Ljec_tail_set:
    movq %rcx, %r9
.Ljec_step_loop:
    cmpq %r9, %r8
    jae .Ljec_step_end
    movzbl (%rdx, %r8), %r10d
    cmpl $0x22, %r10d
    je .Ljec_esc_quote
    cmpl $0x5c, %r10d
    je .Ljec_esc_bs
    cmpl $0x0a, %r10d
    je .Ljec_esc_nl
    cmpl $0x0d, %r10d
    je .Ljec_esc_cr
    cmpl $0x09, %r10d
    je .Ljec_esc_tab
    cmpl $0x20, %r10d
    jb .Ljec_esc_ctrl
    cmpq %rsi, %rax
    jae .Ljec_done
    movb %r10b, (%rdi, %rax)
    incq %rax
    incq %r8
    jmp .Ljec_step_loop
.Ljec_esc_quote:
    movl $0x22, %r11d
    jmp .Ljec_emit2
.Ljec_esc_bs:
    movl $0x5c, %r11d
    jmp .Ljec_emit2
.Ljec_esc_nl:
    movl $0x6e, %r11d
    jmp .Ljec_emit2
.Ljec_esc_cr:
    movl $0x72, %r11d
    jmp .Ljec_emit2
.Ljec_esc_tab:
    movl $0x74, %r11d
.Ljec_emit2:
    leaq 2(%rax), %r10
    cmpq %rsi, %r10
    ja .Ljec_done
    movb $0x5c, (%rdi, %rax)
    movb %r11b, 1(%rdi, %rax)
    addq $2, %rax
    incq %r8
    jmp .Ljec_step_loop
.Ljec_esc_ctrl:
    leaq 6(%rax), %r11
    cmpq %rsi, %r11
    ja .Ljec_done
    movl $0x3030755c, (%rdi, %rax)
    movl %r10d, %r11d
    shrl $4, %r11d
    andl $0x0f, %r11d
    cmpl $10, %r11d
    jb .Ljec_h0_dig
    addl $0x57, %r11d
    jmp .Ljec_h0_st
.Ljec_h0_dig:
    addl $0x30, %r11d
.Ljec_h0_st:
    movb %r11b, 4(%rdi, %rax)
    andl $0x0f, %r10d
    cmpl $10, %r10d
    jb .Ljec_h1_dig
    addl $0x57, %r10d
    jmp .Ljec_h1_st
.Ljec_h1_dig:
    addl $0x30, %r10d
.Ljec_h1_st:
    movb %r10b, 5(%rdi, %rax)
    addq $6, %rax
    incq %r8
    jmp .Ljec_step_loop
.Ljec_step_end:
    cmpq %rcx, %r8
    jb .Ljec_vec_check
.Ljec_done:
    ret

.section .note.GNU-stack,"",@progbits

.include "pm_asm_abi_linux_x86_64.inc"

.equ PM_JSON_NULL, 0
.equ PM_JSON_BOOL, 1
.equ PM_JSON_NUMBER, 2
.equ PM_JSON_STRING, 3
.equ PM_JSON_ARRAY, 4
.equ PM_JSON_OBJECT, 5

.text

.globl pm_json_stringify
.type pm_json_stringify, @function
.p2align 4
pm_json_stringify:
    testq %rdi, %rdi
    je .Ljs_null
    movl OFF_JVAL_TYPE(%rdi), %eax
    testl %eax, %eax
    je .Ljs_null
    cmpl $PM_JSON_BOOL, %eax
    je .Ljs_bool
    cmpl $PM_JSON_NUMBER, %eax
    je .Ljs_num
    cmpl $PM_JSON_STRING, %eax
    jne .Ljs_seq
    movq OFF_JVAL_STR(%rdi), %rax
    movq (OFF_JVAL_STR + 8)(%rdi), %rdx
    movq %rsi, %rdi
    movq %rax, %rsi
    jmp pm_buf_append_json_str@PLT
.Ljs_null:
    xorl %eax, %eax
    jmp .Ljs_lit
.Ljs_bool:
    cmpb $0, OFF_JVAL_BOOL(%rdi)
    movl $5, %eax
    movl $10, %ecx
    cmovel %ecx, %eax
.Ljs_lit:
    movq %rsi, %rdi
    leaq .Ljs_lits(%rip), %rsi
    addq %rax, %rsi
    jmp pm_buf_append_cstr@PLT
.Ljs_num:
    movsd OFF_JVAL_NUM(%rdi), %xmm0
    movapd %xmm0, %xmm1
    andpd .Labs_mask(%rip), %xmm1
    movsd .Lconst_2p53(%rip), %xmm2
    ucomisd %xmm1, %xmm2
    jbe .Ljs_snprintf
    cvttsd2siq %xmm0, %rax
    cvtsi2sdq %rax, %xmm1
    ucomisd %xmm1, %xmm0
    jne .Ljs_snprintf
    movq %rsi, %rdi
    movq %rax, %rsi
    jmp pm_buf_append_i64@PLT
.Ljs_snprintf:
    subq $8, %rsp
    movq %rsi, %rdi
    leaq .Lfmt_17g(%rip), %rsi
    movl $1, %eax
    call pm_buf_append_fmt@PLT
    addq $8, %rsp
    ret
.Ljs_seq:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $8, %rsp
    movq %rsi, %rbx
    movq OFF_JVAL_ARR_ITEMS(%rdi), %r12
    movq OFF_JVAL_ARR_COUNT(%rdi), %r13
    movl $0x5b, %r14d
    movl $0x7b, %ecx
    cmpl $PM_JSON_ARRAY, %eax
    cmovnel %ecx, %r14d
    movq %rbx, %rdi
    movl %r14d, %esi
    call pm_buf_append_char@PLT
.Ljs_seq_loop:
    testq %r13, %r13
    je .Ljs_seq_end
    testl $0x100, %r14d
    je .Ljs_seq_item
    movq %rbx, %rdi
    movl $0x2c, %esi
    call pm_buf_append_char@PLT
.Ljs_seq_item:
    orl $0x100, %r14d
    testl $0x20, %r14d
    je .Ljs_seq_arr
    movq %rbx, %rdi
    movq OFF_JKV_KEY(%r12), %rsi
    movq (OFF_JKV_KEY + 8)(%r12), %rdx
    call pm_buf_append_json_str@PLT
    movq %rbx, %rdi
    movl $0x3a, %esi
    call pm_buf_append_char@PLT
    movq OFF_JKV_VAL(%r12), %rdi
    addq $SZ_PM_JSON_KV, %r12
    jmp .Ljs_seq_val
.Ljs_seq_arr:
    movq (%r12), %rdi
    addq $8, %r12
.Ljs_seq_val:
    movq %rbx, %rsi
    call pm_json_stringify
    decq %r13
    jmp .Ljs_seq_loop
.Ljs_seq_end:
    movq %rbx, %rdi
    movzbl %r14b, %esi
    addl $2, %esi
    call pm_buf_append_char@PLT
    addq $8, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_sse_init
.type pm_sse_init, @function
.p2align 4
pm_sse_init:
    pushq %rbx
    movq %rdi, %rbx
    movq $0, OFF_SSED_HAS_EV(%rbx)
    movl $256, %esi
    call pm_buf_init@PLT
    leaq OFF_SSED_EVNAME(%rbx), %rdi
    movl $64, %esi
    call pm_buf_init@PLT
    leaq OFF_SSED_DATABUF(%rbx), %rdi
    movl $512, %esi
    call pm_buf_init@PLT
    popq %rbx
    ret

.globl pm_sse_free
.type pm_sse_free, @function
.p2align 4
pm_sse_free:
    pushq %rbx
    movq %rdi, %rbx
    call pm_buf_free@PLT
    leaq OFF_SSED_EVNAME(%rbx), %rdi
    call pm_buf_free@PLT
    leaq OFF_SSED_DATABUF(%rbx), %rdi
    call pm_buf_free@PLT
    popq %rbx
    ret

.globl pm_sse_event_free
.type pm_sse_event_free, @function
.p2align 4
pm_sse_event_free:
    pushq %rbx
    movq %rdi, %rbx
    movq OFF_SSEV_EVENT(%rbx), %rdi
    call free@PLT
    movq OFF_SSEV_DATA(%rbx), %rdi
    call free@PLT
    movq $0, OFF_SSEV_EVENT(%rbx)
    movq $0, OFF_SSEV_DATA(%rbx)
    movq $0, OFF_SSEV_LEN(%rbx)
    popq %rbx
    ret

.p2align 4
.Lsse_flush:
    cmpw $0, OFF_SSED_HAS_EV(%rdi)
    jne .Lsf_emit
    movq $0, (OFF_SSED_EVNAME + OFF_BUF_LEN)(%rdi)
    movq (OFF_SSED_EVNAME + OFF_BUF_DATA)(%rdi), %rax
    testq %rax, %rax
    je .Lsf_false
    movb $0, (%rax)
.Lsf_false:
    xorl %eax, %eax
    ret
.Lsf_emit:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    xorl %eax, %eax
    cmpb $0, OFF_SSED_HAS_EV(%rbx)
    je .Lsf_no_ev
    movq (OFF_SSED_EVNAME + OFF_BUF_DATA)(%rbx), %rdi
    movq (OFF_SSED_EVNAME + OFF_BUF_LEN)(%rbx), %rsi
    call strndup@PLT
.Lsf_no_ev:
    movq %rax, OFF_SSEV_EVENT(%r12)
    movq (OFF_SSED_DATABUF + OFF_BUF_DATA)(%rbx), %rdi
    movq (OFF_SSED_DATABUF + OFF_BUF_LEN)(%rbx), %rsi
    movq %rsi, OFF_SSEV_LEN(%r12)
    call strndup@PLT
    movq %rax, OFF_SSEV_DATA(%r12)
    movw $0, OFF_SSED_HAS_EV(%rbx)
    movq $0, (OFF_SSED_EVNAME + OFF_BUF_LEN)(%rbx)
    movq (OFF_SSED_EVNAME + OFF_BUF_DATA)(%rbx), %rax
    testq %rax, %rax
    je .Lsf_c2
    movb $0, (%rax)
.Lsf_c2:
    movq $0, (OFF_SSED_DATABUF + OFF_BUF_LEN)(%rbx)
    movq (OFF_SSED_DATABUF + OFF_BUF_DATA)(%rbx), %rax
    testq %rax, %rax
    je .Lsf_ret1
    movb $0, (%rax)
.Lsf_ret1:
    movl $1, %eax
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.p2align 4
.Lsse_process_line:
    testq %rdx, %rdx
    jne .Lspl_nonempty
    movq %rcx, %rsi
    jmp .Lsse_flush
.Lspl_nonempty:
    cmpb $0x3a, (%rsi)
    je .Lspl_false
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rsi, %rdi
    movq %rdx, %rsi
    movl $0x3a, %edx
    call pm_neon_memchr@PLT
    testq %rax, %rax
    je .Lspl_no_colon
    movq %rax, %rcx
    subq %r12, %rcx
    leaq 1(%rax), %r14
    subq %rcx, %r13
    subq $1, %r13
    je .Lspl_field
    cmpb $0x20, (%r14)
    jne .Lspl_field
    incq %r14
    decq %r13
    jmp .Lspl_field
.Lspl_no_colon:
    movq %r13, %rcx
    movq %r12, %r14
    xorl %r13d, %r13d
.Lspl_field:
    cmpq $5, %rcx
    je .Lspl_chk_event
    cmpq $4, %rcx
    jne .Lspl_done
    cmpl $0x61746164, (%r12)
    jne .Lspl_done
    cmpb $0, OFF_SSED_HAS_DATA(%rbx)
    je .Lspl_data_app
    leaq OFF_SSED_DATABUF(%rbx), %rdi
    movl $0x0a, %esi
    call pm_buf_append_char@PLT
.Lspl_data_app:
    leaq OFF_SSED_DATABUF(%rbx), %rdi
    movl $OFF_SSED_HAS_DATA, %r12d
    jmp .Lspl_app
.Lspl_chk_event:
    cmpl $0x6e657665, (%r12)
    jne .Lspl_done
    cmpb $0x74, 4(%r12)
    jne .Lspl_done
    leaq OFF_SSED_EVNAME(%rbx), %rdi
    call pm_buf_clear@PLT
    leaq OFF_SSED_EVNAME(%rbx), %rdi
    movl $OFF_SSED_HAS_EV, %r12d
.Lspl_app:
    movq %r14, %rsi
    movq %r13, %rdx
    call pm_buf_append@PLT
    movb $1, (%rbx, %r12)
.Lspl_done:
    xorl %eax, %eax
    addq $8, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret
.Lspl_false:
    xorl %eax, %eax
    ret

.globl pm_sse_push
.type pm_sse_push, @function
.p2align 4
pm_sse_push:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $56, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rcx, 24(%rsp)
    movq %r8, 32(%rsp)
    xorl %r14d, %r14d
    xorl %r15d, %r15d
    testq %r13, %r13
    je .Lsp_done
    movzbl OFF_SSED_SKIP_LF(%rbx), %eax
    movb $0, OFF_SSED_SKIP_LF(%rbx)
    testl %eax, %eax
    je .Lsp_loop
    cmpb $0x0a, (%r12)
    sete %r15b
.Lsp_loop:
    cmpq %r13, %r15
    jae .Lsp_done
    leaq (%r12, %r15), %rdi
    movq %r13, %rsi
    subq %r15, %rsi
    call pm_neon_sse_scan_line@PLT
    testq %rax, %rax
    js .Lsp_tail
    leaq (%r15, %rax), %rbp
    leaq (%r12, %r15), %rsi
    movq %rax, %rdx
    cmpq $0, OFF_BUF_LEN(%rbx)
    je .Lsp_proc
    movq %rbx, %rdi
    call pm_buf_append@PLT
    movq OFF_BUF_DATA(%rbx), %rsi
    movq OFF_BUF_LEN(%rbx), %rdx
.Lsp_proc:
    cmpq 32(%rsp), %r14
    jae .Lsp_use_drop
    leaq (%r14, %r14, 2), %rax
    movq 24(%rsp), %rcx
    leaq (%rcx, %rax, 8), %rcx
    jmp .Lsp_call_pl
.Lsp_use_drop:
    movq $0, 0(%rsp)
    movq $0, 8(%rsp)
    movq $0, 16(%rsp)
    movq %rsp, %rcx
.Lsp_call_pl:
    movq %rbx, %rdi
    call .Lsse_process_line
    testl %eax, %eax
    je .Lsp_clr
    cmpq 32(%rsp), %r14
    jae .Lsp_free_drop
    incq %r14
    jmp .Lsp_clr
.Lsp_free_drop:
    movq %rsp, %rdi
    call pm_sse_event_free
.Lsp_clr:
    cmpq $0, OFF_BUF_LEN(%rbx)
    je .Lsp_after_clr
    movq %rbx, %rdi
    call pm_buf_clear@PLT
.Lsp_after_clr:
    cmpb $0x0d, (%r12, %rbp)
    jne .Lsp_next
    leaq 1(%rbp), %rax
    cmpq %r13, %rax
    jne .Lsp_chk_lf
    movb $1, OFF_SSED_SKIP_LF(%rbx)
    jmp .Lsp_next
.Lsp_chk_lf:
    cmpb $0x0a, (%r12, %rax)
    jne .Lsp_next
    incq %rbp
.Lsp_next:
    leaq 1(%rbp), %r15
    jmp .Lsp_loop
.Lsp_tail:
    movq %rbx, %rdi
    leaq (%r12, %r15), %rsi
    movq %r13, %rdx
    subq %r15, %rdx
    call pm_buf_append@PLT
.Lsp_done:
    movq %r14, %rax
    addq $56, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_sse_end
.type pm_sse_end, @function
.p2align 4
pm_sse_end:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    xorl %r14d, %r14d
    movq OFF_BUF_DATA(%rbx), %rsi
    movq OFF_BUF_LEN(%rbx), %rdx
    testq %rdx, %rdx
    je .Lse_after_pend
    testq %r13, %r13
    je .Lse_clr_pend
    movq %rbx, %rdi
    movq %r12, %rcx
    call .Lsse_process_line
    movl %eax, %eax
    addq %rax, %r14
.Lse_clr_pend:
    movq %rbx, %rdi
    call pm_buf_clear@PLT
.Lse_after_pend:
    movb $0, OFF_SSED_SKIP_LF(%rbx)
    cmpq %r13, %r14
    jae .Lse_done
    leaq (%r14, %r14, 2), %rax
    leaq (%r12, %rax, 8), %rsi
    movq %rbx, %rdi
    call .Lsse_flush
    movl %eax, %eax
    addq %rax, %r14
.Lse_done:
    movq %r14, %rax
    addq $8, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_jsonl_init
.type pm_jsonl_init, @function
.p2align 4
pm_jsonl_init:
    movl $512, %esi
    jmp pm_buf_init@PLT

.globl pm_jsonl_free
.type pm_jsonl_free, @function
.p2align 4
pm_jsonl_free:
    jmp pm_buf_free@PLT

.p2align 4
.Ljsonl_emit:
    pushq %rbx
    movq %r8, %rbx
    testq %rsi, %rsi
    je .Lje_call
    cmpb $0x0d, -1(%rdi, %rsi)
    jne .Lje_call
    decq %rsi
.Lje_call:
    call *%rcx
    movq %rbx, %rdi
    call pm_buf_clear@PLT
    popq %rbx
    ret

.globl pm_jsonl_push
.type pm_jsonl_push, @function
.p2align 4
pm_jsonl_push:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rcx, %r14
    movq %r8, %r15
.Ljp_loop:
    testq %r13, %r13
    je .Ljp_done
    movq %r12, %rdi
    movq %r13, %rsi
    movl $0x0a, %edx
    call pm_neon_memchr@PLT
    testq %rax, %rax
    jne .Ljp_found
    movq %rbx, %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    call pm_buf_append@PLT
.Ljp_done:
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret
.Ljp_found:
    movq %rax, %rsi
    subq %r12, %rsi
    movq %r12, %rdi
    leaq 1(%rax), %r12
    subq %rsi, %r13
    decq %r13
    cmpq $0, OFF_BUF_LEN(%rbx)
    je .Ljp_emit
    movq %rsi, %rdx
    movq %rdi, %rsi
    movq %rbx, %rdi
    call pm_buf_append@PLT
    movq OFF_BUF_DATA(%rbx), %rdi
    movq OFF_BUF_LEN(%rbx), %rsi
.Ljp_emit:
    movq %r15, %rdx
    movq %r14, %rcx
    movq %rbx, %r8
    call .Ljsonl_emit
    jmp .Ljp_loop

.globl pm_jsonl_end
.type pm_jsonl_end, @function
.p2align 4
pm_jsonl_end:
    cmpq $0, OFF_BUF_LEN(%rdi)
    je .Lje_ret
    movq %rdi, %r8
    movq %rsi, %rcx
    movq OFF_BUF_DATA(%r8), %rdi
    movq OFF_BUF_LEN(%r8), %rsi
    jmp .Ljsonl_emit
.Lje_ret:
    ret

.section .rodata
.p2align 4
.Labs_mask:
    .quad 0x7fffffffffffffff
    .quad 0x7fffffffffffffff
.Lconst_2p53:
    .quad 0x4340000000000000
.Ljs_lits:
    .asciz "null"
    .asciz "true"
    .asciz "false"
.Lfmt_17g:
    .asciz "%.17g"

.section .note.GNU-stack,"",@progbits

.include "pm_asm_abi_linux_x86_64.inc"

.equ PM_JSON_NULL, 0
.equ PM_JSON_BOOL, 1
.equ PM_JSON_NUMBER, 2
.equ PM_JSON_STRING, 3
.equ PM_JSON_ARRAY, 4
.equ PM_JSON_OBJECT, 5

.equ OFF_JP_ARENA, 0
.equ OFF_JP_SRC, 8
.equ OFF_JP_LEN, 16
.equ OFF_JP_POS, 24
.equ OFF_JP_ERR, 32
.equ OFF_JP_STRM, 40
.equ SZ_JP, 48

.section .text

.p2align 4
.Ljp_err:
    leaq .Lerr_json(%rip), %rax
    movq %rax, OFF_JP_ERR(%rdi)
    xorl %eax, %eax
    ret

.p2align 4
.Ljp_skip_ws:
    movq OFF_JP_SRC(%rdi), %r8
    movq OFF_JP_LEN(%rdi), %r9
    movq OFF_JP_POS(%rdi), %r10
    movl $0x2600, %edx
.Lws_loop:
    cmpq %r9, %r10
    jae .Lws_done
    movzbl (%r8, %r10), %eax
    cmpl $0x20, %eax
    ja .Lws_done
    je .Lws_next
    btl %eax, %edx
    jnc .Lws_done
.Lws_next:
    incq %r10
    jmp .Lws_loop
.Lws_done:
    movq %r10, OFF_JP_POS(%rdi)
    ret

.p2align 4
.Ljp_alloc_val:
    movq OFF_JP_ARENA(%rdi), %r8
    movq OFF_ARENA_OFFSET(%r8), %r9
    addq $7, %r9
    andq $-8, %r9
    leaq SZ_PM_JSON_VAL(%r9), %r10
    cmpq OFF_ARENA_CAP(%r8), %r10
    ja .Lav_oom
    movq %r10, OFF_ARENA_OFFSET(%r8)
    cmpq OFF_ARENA_PEAK(%r8), %r10
    jbe .Lav_peak_ok
    movq %r10, OFF_ARENA_PEAK(%r8)
.Lav_peak_ok:
    movq OFF_ARENA_BASE(%r8), %rax
    addq %r9, %rax
    xorl %r11d, %r11d
    movq %r11, 0(%rax)
    movq %r11, 8(%rax)
    movq %r11, 16(%rax)
    movq %r11, 24(%rax)
    movl %esi, OFF_JVAL_TYPE(%rax)
    ret
.Lav_oom:
    jmp .Ljp_err

.p2align 4
.Lhex4:
    xorl %eax, %eax
    movl $4, %ecx
.Lh4_loop:
    movzbl (%rdi), %edx
    incq %rdi
    leal -0x30(%rdx), %r8d
    cmpl $9, %r8d
    jbe .Lh4_ok
    orl $0x20, %edx
    leal -0x61(%rdx), %r8d
    cmpl $5, %r8d
    ja .Lh4_bad
    addl $10, %r8d
.Lh4_ok:
    shll $4, %eax
    orl %r8d, %eax
    decl %ecx
    jnz .Lh4_loop
    ret
.Lh4_bad:
    movl $-1, %eax
    ret

.p2align 4
.Ljp_parse_string_escaped:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $24, %rsp
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq OFF_JP_SRC(%rbx), %rax
    movq OFF_JP_POS(%rbx), %r14
    addq %rax, %r14
    movq OFF_JP_LEN(%rbx), %r15
    addq %rax, %r15
    movq %r14, %rcx
.Lse_len_scan:
    cmpq %r15, %rcx
    jae .Lse_len_end
    movzbl (%rcx), %edx
    incq %rcx
    cmpl $0x22, %edx
    je .Lse_len_end
    cmpl $0x5c, %edx
    jne .Lse_len_scan
    cmpq %r15, %rcx
    jae .Lse_len_end
    incq %rcx
    jmp .Lse_len_scan
.Lse_len_end:
    movq %rcx, %rsi
    subq %r14, %rsi
    addq $4, %rsi
    movq OFF_JP_ARENA(%rbx), %rdi
    movl $1, %edx
    call pm_arena_alloc@PLT
    testq %rax, %rax
    jz .Lse_fail
    movq %rax, %r12
    movq %rax, %r13
.Lse_loop:
    cmpq %r15, %r14
    jae .Lse_eof
    movzbl (%r14), %eax
    incq %r14
    cmpl $0x22, %eax
    je .Lse_ok
    cmpl $0x5c, %eax
    je .Lse_bs
    cmpb $0, OFF_JP_STRM(%rbx)
    jnz .Lse_put
    cmpl $0x20, %eax
    jb .Lse_fail
.Lse_put:
    movb %al, (%r13)
    incq %r13
    jmp .Lse_loop
.Lse_bs:
    cmpq %r15, %r14
    jae .Lse_eof
    movzbl (%r14), %eax
    incq %r14
    leaq .Lesc_tbl(%rip), %rcx
.Lse_escan:
    movzbl (%rcx), %edx
    testl %edx, %edx
    jz .Lse_eno
    cmpl %eax, %edx
    je .Lse_ehit
    addq $2, %rcx
    jmp .Lse_escan
.Lse_ehit:
    movzbl 1(%rcx), %eax
    jmp .Lse_put
.Lse_eno:
    cmpl $0x75, %eax
    je .Lse_uni
.Lse_bs_raw:
    cmpb $0, OFF_JP_STRM(%rbx)
    jz .Lse_fail
    movb $0x5c, (%r13)
    incq %r13
    jmp .Lse_put
.Lse_uni:
    leaq 4(%r14), %rcx
    cmpq %r15, %rcx
    ja .Lse_ushrt
    movq %r14, %rdi
    call .Lhex4
    testl %eax, %eax
    js .Lse_ubad
    addq $4, %r14
    movl %eax, (%rsp)
    shrl $10, %eax
    cmpl $0x36, %eax
    jne .Lse_uenc
    leaq 6(%r14), %rcx
    cmpq %r15, %rcx
    ja .Lse_uenc
    cmpw $0x755c, (%r14)
    jne .Lse_uenc
    leaq 2(%r14), %rdi
    call .Lhex4
    movl %eax, %ecx
    shrl $10, %ecx
    cmpl $0x37, %ecx
    jne .Lse_uenc
    addq $6, %r14
    andl $0x3ff, %eax
    movl (%rsp), %edx
    andl $0x3ff, %edx
    shll $10, %edx
    orl %eax, %edx
    addl $0x10000, %edx
    movl %edx, (%rsp)
.Lse_uenc:
    movl (%rsp), %edi
    movq %r13, %rsi
    call pm_utf8_encode@PLT
    addq %rax, %r13
    jmp .Lse_loop
.Lse_ushrt:
    cmpb $0, OFF_JP_STRM(%rbx)
    jz .Lse_fail
    movq %r15, %r14
    jmp .Lse_ok
.Lse_ubad:
    movl $0x75, %eax
    jmp .Lse_bs_raw
.Lse_eof:
    cmpb $0, OFF_JP_STRM(%rbx)
    jnz .Lse_ok
.Lse_fail:
    movq %rbx, %rdi
    call .Ljp_err
    jmp .Lse_done
.Lse_ok:
    movb $0, (%r13)
    movq %r13, %rcx
    subq %r12, %rcx
    movq %r12, 0(%rbp)
    movq %rcx, 8(%rbp)
    movl $1, %eax
.Lse_done:
    subq OFF_JP_SRC(%rbx), %r14
    movq %r14, OFF_JP_POS(%rbx)
    addq $24, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ljp_parse_string_raw:
    movq OFF_JP_SRC(%rdi), %r8
    movq OFF_JP_LEN(%rdi), %r9
    movq OFF_JP_POS(%rdi), %r10
    cmpq %r9, %r10
    jae .Lsr_exp
    cmpb $0x22, (%r8, %r10)
    jne .Lsr_exp
    incq %r10
    movq %r10, %rcx
    leaq 32(%r10), %rdx
    cmpq %r9, %rdx
    cmovaq %r9, %rdx
.Lsr_fast:
    cmpq %rdx, %rcx
    jae .Lsr_use_neon
    movzbl (%r8, %rcx), %eax
    cmpl $0x22, %eax
    je .Lsr_fast_hit
    cmpl $0x5c, %eax
    je .Lsr_go_esc
    incq %rcx
    jmp .Lsr_fast
.Lsr_fast_hit:
    leaq (%r8, %r10), %rax
    movq %rcx, %r11
    subq %r10, %r11
    movq %rax, 0(%rsi)
    movq %r11, 8(%rsi)
    incq %rcx
    movq %rcx, OFF_JP_POS(%rdi)
    movl $1, %eax
    ret
.Lsr_go_esc:
    movq %r10, OFF_JP_POS(%rdi)
    jmp .Ljp_parse_string_escaped
.Lsr_use_neon:
    movq %r10, OFF_JP_POS(%rdi)
    pushq %rbx
    pushq %rbp
    pushq %r12
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq %r10, %r12
    leaq (%r8, %r12), %rdi
    movq %r9, %rsi
    subq %r12, %rsi
    call pm_neon_json_str_end@PLT
    movq OFF_JP_SRC(%rbx), %r8
    movq OFF_JP_LEN(%rbx), %r9
    testq %rax, %rax
    js .Lsr_neg
    leaq (%r12, %rax), %r10
    cmpb $0x22, (%r8, %r10)
    jne .Lsr_esc
    incq %r10
    jmp .Lsr_ok
.Lsr_neg:
    cmpb $0, OFF_JP_STRM(%rbx)
    jz .Lsr_esc
    movq %r9, %rax
    subq %r12, %rax
    movq %r9, %r10
.Lsr_ok:
    leaq (%r8, %r12), %rcx
    movq %rcx, 0(%rbp)
    movq %rax, 8(%rbp)
    movq %r10, OFF_JP_POS(%rbx)
    movl $1, %eax
    popq %r12
    popq %rbp
    popq %rbx
    ret
.Lsr_esc:
    movq %rbx, %rdi
    movq %rbp, %rsi
    call .Ljp_parse_string_escaped
    popq %r12
    popq %rbp
    popq %rbx
    ret
.Lsr_exp:
    jmp .Ljp_err

.p2align 4
.Ljp_grow_arr:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movq %rsi, %rbp
    movq %rdx, %r12
    movq %rcx, %r13
    movl $8, %r14d
    testq %r12, %r12
    jz .Lga_cap_ok
    leaq (%r12, %r12), %r14
.Lga_cap_ok:
    movq %r14, %rsi
    imulq %r13, %rsi
    movq OFF_JP_ARENA(%rbx), %rdi
    movl $8, %edx
    call pm_arena_alloc@PLT
    testq %rax, %rax
    jz .Lga_oom
    testq %r12, %r12
    jz .Lga_done
    movq %rax, %rdi
    movq %rbp, %rsi
    movq %r12, %rdx
    imulq %r13, %rdx
    call memcpy@PLT
.Lga_done:
    movq %r14, %rdx
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret
.Lga_oom:
    movq %rbx, %rdi
    call .Ljp_err
    xorl %edx, %edx
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ljp_sep:
    subq $8, %rsp
    call .Ljp_skip_ws
    movzbl OFF_JP_STRM(%rdi), %ecx
    cmpq %r9, %r10
    jae .Lsep_eof
    cmpl $0x2c, %eax
    je .Lsep_adv
    cmpl %esi, %eax
    je .Lsep_adv
    testl %ecx, %ecx
    jnz .Lsep_zero
.Lsep_err:
    call .Ljp_err
    movl $-1, %eax
    addq $8, %rsp
    ret
.Lsep_eof:
    testl %ecx, %ecx
    jz .Lsep_err
    movl $1, %eax
    addq $8, %rsp
    ret
.Lsep_adv:
    incq %r10
    movq %r10, OFF_JP_POS(%rdi)
    cmpl $0x2c, %eax
    setne %al
    movzbl %al, %eax
    addq $8, %rsp
    ret
.Lsep_zero:
    xorl %eax, %eax
    addq $8, %rsp
    ret

.p2align 4
.Ljp_parse_array:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $24, %rsp
    movq %rdi, %rbx
    leal 1(%rsi), %r15d
    movl $PM_JSON_ARRAY, %esi
    call .Ljp_alloc_val
    testq %rax, %rax
    jz .Lpa_ret
    movq %rax, %rbp
    incq OFF_JP_POS(%rbx)
    xorl %r12d, %r12d
    xorl %r13d, %r13d
    xorl %r14d, %r14d
.Lpa_loop:
    movq %rbx, %rdi
    call .Ljp_skip_ws
    cmpq %r9, %r10
    jae .Lpa_after
    cmpl $0x5d, %eax
    jne .Lpa_elem
    incq %r10
    movq %r10, OFF_JP_POS(%rbx)
    jmp .Lpa_done
.Lpa_elem:
    movq %rbx, %rdi
    movl %r15d, %esi
    call .Ljp_parse_value
    testq %rax, %rax
    jz .Lpa_after
    movq %rax, (%rsp)
    cmpq %r14, %r13
    jne .Lpa_store
    movq %rbx, %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    movl $8, %ecx
    call .Ljp_grow_arr
    testq %rax, %rax
    jz .Lpa_ret
    movq %rax, %r12
    movq %rdx, %r14
.Lpa_store:
    movq (%rsp), %rax
    movq %rax, (%r12, %r13, 8)
    incq %r13
    movq %rbx, %rdi
    movl $0x5d, %esi
    call .Ljp_sep
    testl %eax, %eax
    js .Lpa_err
    jg .Lpa_done
    jmp .Lpa_loop
.Lpa_after:
    cmpb $0, OFF_JP_STRM(%rbx)
    jnz .Lpa_done
.Lpa_err:
    movq %rbx, %rdi
    call .Ljp_err
    jmp .Lpa_ret
.Lpa_done:
    movq %r12, OFF_JVAL_ARR_ITEMS(%rbp)
    movq %r13, OFF_JVAL_ARR_COUNT(%rbp)
    movq %r14, OFF_JVAL_ARR_CAP(%rbp)
    movq %rbp, %rax
.Lpa_ret:
    addq $24, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ljp_parse_object:
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $40, %rsp
    movq %rdi, %rbx
    leal 1(%rsi), %eax
    movl %eax, 16(%rsp)
    movl $PM_JSON_OBJECT, %esi
    call .Ljp_alloc_val
    testq %rax, %rax
    jz .Lpo_ret
    movq %rax, %rbp
    movq OFF_JP_SRC(%rbx), %r15
    incq OFF_JP_POS(%rbx)
    movl $8, %r14d
    xorl %r13d, %r13d
    movq OFF_JP_ARENA(%rbx), %rdi
    movl $192, %esi
    movl $8, %edx
    call pm_arena_alloc@PLT
    testq %rax, %rax
    jz .Lpo_err
    movq %rax, %r12
.Lpo_loop:
    movq OFF_JP_LEN(%rbx), %r9
    movq OFF_JP_POS(%rbx), %r10
    cmpq %r9, %r10
    jae .Lpo_eof_err
    movzbl (%r15, %r10), %eax
    cmpl $0x20, %eax
    ja .Lpo_chk_end
    movq %rbx, %rdi
    call .Ljp_skip_ws
    cmpq %r9, %r10
    jae .Lpo_eof_err
.Lpo_chk_end:
    cmpl $0x7d, %eax
    jne .Lpo_key
    incq %r10
    movq %r10, OFF_JP_POS(%rbx)
    jmp .Lpo_done
.Lpo_key:
    movq %rbx, %rdi
    movq %rsp, %rsi
    call .Ljp_parse_string_raw
    testl %eax, %eax
    jz .Lpo_eof_err
.Lpo_colon:
    movq OFF_JP_LEN(%rbx), %r9
    movq OFF_JP_POS(%rbx), %r10
    cmpq %r9, %r10
    jae .Lpo_eof_err
    cmpb $0x3a, (%r15, %r10)
    jne .Lpo_col_slow
.Lpo_col_ok:
    incq %r10
    movq %r10, OFF_JP_POS(%rbx)
.Lpo_val:
    movq %rbx, %rdi
    movl 16(%rsp), %esi
    call .Ljp_parse_value
    testq %rax, %rax
    jz .Lpo_eof_err
    movq %rax, 24(%rsp)
    cmpq %r14, %r13
    je .Lpo_grow
.Lpo_store:
    leaq (%r13, %r13, 2), %rcx
    leaq (%r12, %rcx, 8), %rcx
    movq 0(%rsp), %rax
    movq 8(%rsp), %rdx
    movq %rax, OFF_JKV_KEY(%rcx)
    movq %rdx, (OFF_JKV_KEY + 8)(%rcx)
    movq 24(%rsp), %rax
    movq %rax, OFF_JKV_VAL(%rcx)
    incq %r13
    movq OFF_JP_LEN(%rbx), %r9
    movq OFF_JP_POS(%rbx), %r10
    cmpq %r9, %r10
    jae .Lpo_sep_slow
    movzbl (%r15, %r10), %eax
    cmpl $0x2c, %eax
    jne .Lpo_sep_chk_r
    incq %r10
    movq %r10, OFF_JP_POS(%rbx)
    jmp .Lpo_loop
.Lpo_sep_chk_r:
    cmpl $0x7d, %eax
    jne .Lpo_sep_slow
    incq %r10
    movq %r10, OFF_JP_POS(%rbx)
    jmp .Lpo_done
.Lpo_col_slow:
    movq %rbx, %rdi
    call .Ljp_skip_ws
    cmpq %r9, %r10
    jae .Lpo_eof_err
    cmpl $0x3a, %eax
    je .Lpo_col_ok
    cmpb $0, OFF_JP_STRM(%rbx)
    jnz .Lpo_val
    jmp .Lpo_err
.Lpo_grow:
    movq %rbx, %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    movl $SZ_PM_JSON_KV, %ecx
    call .Ljp_grow_arr
    testq %rax, %rax
    jz .Lpo_ret
    movq %rax, %r12
    movq %rdx, %r14
    jmp .Lpo_store
.Lpo_sep_slow:
    movq %rbx, %rdi
    movl $0x7d, %esi
    call .Ljp_sep
    testl %eax, %eax
    js .Lpo_err
    jg .Lpo_done
    jmp .Lpo_loop
.Lpo_eof_err:
    cmpb $0, OFF_JP_STRM(%rbx)
    jnz .Lpo_done
.Lpo_err:
    movq %rbx, %rdi
    call .Ljp_err
    jmp .Lpo_ret
.Lpo_done:
    movq %r12, OFF_JVAL_OBJ_ENTRIES(%rbp)
    movq %r13, OFF_JVAL_OBJ_COUNT(%rbp)
    movq %r14, OFF_JVAL_OBJ_CAP(%rbp)
    movq %rbp, %rax
.Lpo_ret:
    addq $40, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ljp_parse_number:
    movq OFF_JP_SRC(%rdi), %r8
    movq OFF_JP_LEN(%rdi), %r9
    movq OFF_JP_POS(%rdi), %r10
    cmpq %r9, %r10
    jae .Lpn_bad_fast
    movq %r10, %r11
    xorl %esi, %esi
    movzbl (%r8, %r10), %eax
    cmpl $0x2d, %eax
    jne .Lpn_fi_chk
    movl $1, %esi
    incq %r10
    cmpq %r9, %r10
    jae .Lpn_bad_fast
    movzbl (%r8, %r10), %eax
.Lpn_fi_chk:
    leal -0x30(%rax), %edx
    cmpl $9, %edx
    ja .Lpn_bad_fast
    xorl %ecx, %ecx
    xorl %eax, %eax
.Lpn_fi_loop:
    leaq (%rax, %rax, 4), %rax
    movl %edx, %edx
    leaq (%rdx, %rax, 2), %rax
    incl %ecx
    incq %r10
    cmpq %r9, %r10
    jae .Lpn_fi_done
    movzbl (%r8, %r10), %edx
    subl $0x30, %edx
    cmpl $9, %edx
    ja .Lpn_fi_end
    cmpl $15, %ecx
    jb .Lpn_fi_loop
    jmp .Lpn_slow
.Lpn_fi_end:
    addl $0x30, %edx
    cmpl $0x2e, %edx
    je .Lpn_slow
    cmpl $0x65, %edx
    je .Lpn_slow
    cmpl $0x45, %edx
    je .Lpn_slow
.Lpn_fi_done:
    movq %r10, OFF_JP_POS(%rdi)
    testl %esi, %esi
    jz .Lpn_fi_pos
    negq %rax
.Lpn_fi_pos:
    cvtsi2sdq %rax, %xmm0
    movl $PM_JSON_NUMBER, %esi
    subq $8, %rsp
    call .Ljp_alloc_val
    addq $8, %rsp
    testq %rax, %rax
    jz .Lpn_fi_null
    movsd %xmm0, OFF_JVAL_NUM(%rax)
.Lpn_fi_null:
    ret
.Lpn_bad_fast:
    jmp .Ljp_err
.Lpn_slow:
    pushq %rbx
    pushq %rbp
    pushq %r12
    subq $144, %rsp
    movq %rdi, %rbx
    movq %r11, %rbp
    movq %r11, %r10
    xorl %r12d, %r12d
    movabsq $0x0400000004007fed, %rcx
.Lpn_loop:
    cmpq %r9, %r10
    jae .Lpn_parse
    cmpq $127, %r12
    jae .Lpn_parse
    movzbl (%r8, %r10), %eax
    leal -0x2b(%rax), %edx
    cmpl $58, %edx
    ja .Lpn_parse
    btq %rdx, %rcx
    jnc .Lpn_parse
    movb %al, (%rsp, %r12)
    incq %r12
    incq %r10
    jmp .Lpn_loop
.Lpn_parse:
    movb $0, (%rsp, %r12)
    movq %rsp, %rdi
    leaq 128(%rsp), %rsi
    call strtod@PLT
    movq 128(%rsp), %rax
    subq %rsp, %rax
    testq %rax, %rax
    jz .Lpn_bad
    cmpb $0, OFF_JP_STRM(%rbx)
    jnz .Lpn_ok
    cmpq %r12, %rax
    jne .Lpn_bad
.Lpn_ok:
    addq %rbp, %rax
    movq %rax, OFF_JP_POS(%rbx)
    movq %rbx, %rdi
    movl $PM_JSON_NUMBER, %esi
    call .Ljp_alloc_val
    testq %rax, %rax
    jz .Lpn_ret
    movsd %xmm0, OFF_JVAL_NUM(%rax)
    jmp .Lpn_ret
.Lpn_bad:
    movq %rbx, %rdi
    call .Ljp_err
.Lpn_ret:
    addq $144, %rsp
    popq %r12
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ljp_parse_lit:
    leaq .Llits(%rip), %rsi
.Lml_find:
    movzbl (%rsi), %edx
    incq %rsi
    testl %edx, %edx
    jz .Lml_bad
    movzbl (%rsi), %ecx
    incq %rsi
    cmpb (%rsi), %al
    je .Lml_match
    addq %rdx, %rsi
    jmp .Lml_find
.Lml_match:
    movq %r9, %r11
    subq %r10, %r11
    cmpq %rdx, %r11
    jae .Lml_cmp
    cmpb $0, OFF_JP_STRM(%rdi)
    jz .Lml_bad
    movq %r11, %rdx
.Lml_cmp:
    leaq (%r8, %r10), %r8
    xorl %r11d, %r11d
.Lml_loop:
    movzbl (%r8, %r11), %eax
    cmpb (%rsi, %r11), %al
    jne .Lml_bad
    incq %r11
    cmpq %rdx, %r11
    jb .Lml_loop
    addq %rdx, %r10
    movq %r10, OFF_JP_POS(%rdi)
    movl %ecx, %esi
    andl $1, %esi
    pushq %rcx
    call .Ljp_alloc_val
    popq %rcx
    testq %rax, %rax
    jz .Lml_ret
    shrl $1, %ecx
    movb %cl, OFF_JVAL_BOOL(%rax)
.Lml_ret:
    ret
.Lml_bad:
    jmp .Ljp_err

.p2align 4
.Ljp_parse_value:
    cmpl $128, %esi
    jg .Lpv_err
    movq OFF_JP_SRC(%rdi), %r8
    movq OFF_JP_LEN(%rdi), %r9
    movq OFF_JP_POS(%rdi), %r10
    cmpq %r9, %r10
    jae .Lpv_err
    movzbl (%r8, %r10), %eax
    cmpl $0x20, %eax
    ja .Lpv_dispatch
    subq $8, %rsp
    call .Ljp_skip_ws
    addq $8, %rsp
    cmpq %r9, %r10
    jae .Lpv_err
.Lpv_dispatch:
    cmpl $0x22, %eax
    je .Lpv_str
    cmpl $0x7b, %eax
    je .Lpv_obj
    cmpl $0x5b, %eax
    je .Lpv_arr
    cmpl $0x2d, %eax
    je .Lpv_num
    leal -0x30(%rax), %ecx
    cmpl $9, %ecx
    jbe .Lpv_num
    jmp .Ljp_parse_lit
.Lpv_err:
    jmp .Ljp_err
.Lpv_obj:
    jmp .Ljp_parse_object
.Lpv_arr:
    jmp .Ljp_parse_array
.Lpv_num:
    jmp .Ljp_parse_number
.Lpv_str:
    pushq %rbx
    pushq %rbp
    subq $8, %rsp
    movq %rdi, %rbx
    movl $PM_JSON_STRING, %esi
    call .Ljp_alloc_val
    testq %rax, %rax
    jz .Lpv_sret
    movq %rax, %rbp
    movq %rbx, %rdi
    leaq OFF_JVAL_STR(%rbp), %rsi
    call .Ljp_parse_string_raw
    testl %eax, %eax
    movl $0, %eax
    cmovnzq %rbp, %rax
.Lpv_sret:
    addq $8, %rsp
    popq %rbp
    popq %rbx
    ret

.p2align 4
.Ljp_parse_core:
    pushq %rbx
    pushq %rbp
    subq $56, %rsp
    movq %rdi, OFF_JP_ARENA(%rsp)
    movq %rsi, OFF_JP_SRC(%rsp)
    movq %rdx, OFF_JP_LEN(%rsp)
    movq $0, OFF_JP_POS(%rsp)
    movq $0, OFF_JP_ERR(%rsp)
    movq %r8, OFF_JP_STRM(%rsp)
    movq %rcx, %rbx
    movq %rsp, %rdi
    xorl %esi, %esi
    call .Ljp_parse_value
    movq %rax, %rbp
    testq %rbp, %rbp
    jz .Ljp_done
    cmpb $0, OFF_JP_STRM(%rsp)
    jnz .Ljp_done
    movq %rsp, %rdi
    call .Ljp_skip_ws
    cmpq %r9, %r10
    je .Ljp_done
    movq %rsp, %rdi
    call .Ljp_err
    xorl %ebp, %ebp
.Ljp_done:
    testq %rbx, %rbx
    jz .Ljp_ret
    movq OFF_JP_ERR(%rsp), %rax
    movq %rax, (%rbx)
.Ljp_ret:
    movq %rbp, %rax
    addq $56, %rsp
    popq %rbp
    popq %rbx
    ret

.globl pm_json_parse
.type pm_json_parse, @function
.p2align 4
pm_json_parse:
    xorl %r8d, %r8d
    jmp .Ljp_parse_core

.globl pm_json_parse_streaming
.type pm_json_parse_streaming, @function
.p2align 4
pm_json_parse_streaming:
    xorl %ecx, %ecx
    movl $1, %r8d
    jmp .Ljp_parse_core

.globl pm_json_obj_get
.type pm_json_obj_get, @function
.p2align 4
pm_json_obj_get:
.Lpm_json_obj_get:
    testq %rdi, %rdi
    jz .Ljog_null
    testq %rsi, %rsi
    jz .Ljog_null
    cmpl $PM_JSON_OBJECT, OFF_JVAL_TYPE(%rdi)
    jne .Ljog_null
    movq OFF_JVAL_OBJ_ENTRIES(%rdi), %r8
    movq OFF_JVAL_OBJ_COUNT(%rdi), %r9
    testq %r9, %r9
    jz .Ljog_null
    xorl %ecx, %ecx
.Ljog_klen:
    cmpb $0, (%rsi, %rcx)
    jz .Ljog_scan
    incq %rcx
    jmp .Ljog_klen
.Ljog_scan:
    cmpq %rcx, 8(%r8)
    jne .Ljog_next
    movq 0(%r8), %r10
    xorl %r11d, %r11d
.Ljog_cmp:
    cmpq %rcx, %r11
    jae .Ljog_hit
    movzbl (%r10, %r11), %eax
    cmpb (%rsi, %r11), %al
    jne .Ljog_next
    incq %r11
    jmp .Ljog_cmp
.Ljog_next:
    addq $SZ_PM_JSON_KV, %r8
    decq %r9
    jnz .Ljog_scan
.Ljog_null:
    xorl %eax, %eax
    ret
.Ljog_hit:
    movq OFF_JKV_VAL(%r8), %rax
    ret

.globl pm_json_get_str
.type pm_json_get_str, @function
.p2align 4
pm_json_get_str:
    subq $8, %rsp
    call .Lpm_json_obj_get
    addq $8, %rsp
    testq %rax, %rax
    jz .Lgs_zero
    cmpl $PM_JSON_STRING, OFF_JVAL_TYPE(%rax)
    jne .Lgs_zero
    testq %rdx, %rdx
    jz .Lgs_one
    movq OFF_JVAL_STR(%rax), %rcx
    movq (OFF_JVAL_STR + 8)(%rax), %r8
    movq %rcx, 0(%rdx)
    movq %r8, 8(%rdx)
.Lgs_one:
    movl $1, %eax
    ret
.Lgs_zero:
    xorl %eax, %eax
    ret

.globl pm_json_get_num
.type pm_json_get_num, @function
.p2align 4
pm_json_get_num:
    subq $8, %rsp
    call .Lpm_json_obj_get
    addq $8, %rsp
    testq %rax, %rax
    jz .Lgn_zero
    cmpl $PM_JSON_NUMBER, OFF_JVAL_TYPE(%rax)
    jne .Lgn_zero
    testq %rdx, %rdx
    jz .Lgn_one
    movq OFF_JVAL_NUM(%rax), %rcx
    movq %rcx, 0(%rdx)
.Lgn_one:
    movl $1, %eax
    ret
.Lgn_zero:
    xorl %eax, %eax
    ret

.globl pm_json_get_bool
.type pm_json_get_bool, @function
.p2align 4
pm_json_get_bool:
    subq $8, %rsp
    call .Lpm_json_obj_get
    addq $8, %rsp
    testq %rax, %rax
    jz .Lgb_zero
    cmpl $PM_JSON_BOOL, OFF_JVAL_TYPE(%rax)
    jne .Lgb_zero
    testq %rdx, %rdx
    jz .Lgb_one
    movzbl OFF_JVAL_BOOL(%rax), %ecx
    movb %cl, 0(%rdx)
.Lgb_one:
    movl $1, %eax
    ret
.Lgb_zero:
    xorl %eax, %eax
    ret

.section .rodata
.p2align 2
.Lesc_tbl:
    .byte 0x22, 0x22, 0x5c, 0x5c, 0x2f, 0x2f, 0x62, 0x08
    .byte 0x66, 0x0c, 0x6e, 0x0a, 0x72, 0x0d, 0x74, 0x09, 0
.Llits:
    .byte 4, 3, 0x74, 0x72, 0x75, 0x65
    .byte 5, 1, 0x66, 0x61, 0x6c, 0x73, 0x65
    .byte 4, 0, 0x6e, 0x75, 0x6c, 0x6c
    .byte 0
.Lerr_json:
    .asciz "err"

.section .note.GNU-stack,"",@progbits

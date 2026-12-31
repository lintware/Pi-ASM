.include "pm_asm_abi_linux_x86_64.inc"
.include "pm_common_defs.inc"
.include "pm_common_blob_z.inc"

.text

.globl pm_str_ensure
.type pm_str_ensure, @function
.p2align 4
pm_str_ensure:
    cmpq $2, Lpm_common_bss(%rip)
    je .Lse_done
    pushq %rax
    pushq %rdi
    pushq %rsi
    pushq %rdx
    pushq %rcx
    pushq %r8
    pushq %r9
    subq $128, %rsp
    movaps %xmm0, 0(%rsp)
    movaps %xmm1, 16(%rsp)
    movaps %xmm2, 32(%rsp)
    movaps %xmm3, 48(%rsp)
    movaps %xmm4, 64(%rsp)
    movaps %xmm5, 80(%rsp)
    movaps %xmm6, 96(%rsp)
    movaps %xmm7, 112(%rsp)
    leaq Lpm_common_bss(%rip), %rdi
    movl $PM_COMMON_BLOB_RAW_LEN, %esi
    leaq Lpm_common_blob_z(%rip), %rdx
    movl $PM_COMMON_BLOB_Z_LEN, %ecx
    call pm_zlib_unpack_once@PLT
    movaps 0(%rsp), %xmm0
    movaps 16(%rsp), %xmm1
    movaps 32(%rsp), %xmm2
    movaps 48(%rsp), %xmm3
    movaps 64(%rsp), %xmm4
    movaps 80(%rsp), %xmm5
    movaps 96(%rsp), %xmm6
    movaps 112(%rsp), %xmm7
    addq $128, %rsp
    popq %r9
    popq %r8
    popq %rcx
    popq %rdx
    popq %rsi
    popq %rdi
    popq %rax
.Lse_done:
    ret

.globl pm_str_base
.type pm_str_base, @function
.p2align 4
pm_str_base:
    leaq Lpm_common_bss(%rip), %rax
    ret

.globl pm_sp
.type pm_sp, @function
.p2align 4
pm_sp:
    movl %edi, %eax
    leaq Lpm_common_bss(%rip), %rcx
    addq %rcx, %rax
    ret

.globl pm_sp1
.type pm_sp1, @function
.p2align 4
pm_sp1:
    movl %esi, %esi
    leaq Lpm_common_bss(%rip), %r11
    addq %r11, %rsi
    ret

.globl pm_senv
.type pm_senv, @function
.p2align 4
pm_senv:
    movl %edi, %edi
    leaq Lpm_common_bss(%rip), %rax
    addq %rax, %rdi
    jmp getenv@PLT

.globl pm_scmp
.type pm_scmp, @function
.p2align 4
pm_scmp:
    movl %esi, %esi
    leaq Lpm_common_bss(%rip), %rax
    addq %rax, %rsi
    jmp strcmp@PLT

.globl pm_sstrstr
.type pm_sstrstr, @function
.p2align 4
pm_sstrstr:
    movl %esi, %esi
    leaq Lpm_common_bss(%rip), %rax
    addq %rax, %rsi
    jmp strstr@PLT

.globl pm_bcs
.type pm_bcs, @function
.p2align 4
pm_bcs:
    movl %esi, %esi
    leaq Lpm_common_bss(%rip), %rax
    addq %rax, %rsi
    jmp pm_buf_append_cstr@PLT

.globl pm_bcs_cstr
.type pm_bcs_cstr, @function
.p2align 4
pm_bcs_cstr:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rdx, %r12
    call pm_bcs
    movq %rbx, %rdi
    movq %r12, %rsi
    call pm_buf_append_cstr@PLT
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.globl pm_bcs19
.type pm_bcs19, @function
.p2align 4
pm_bcs19:
    movq %rbx, %rdi
    jmp pm_bcs

.globl pm_bch19
.type pm_bch19, @function
.p2align 4
pm_bch19:
    movq %rbx, %rdi
    jmp pm_buf_append_char@PLT

.globl pm_bkv19
.type pm_bkv19, @function
.p2align 4
pm_bkv19:
    movq %rbx, %rdi
    jmp pm_bkv

.globl pm_bkvn19
.type pm_bkvn19, @function
.p2align 4
pm_bkvn19:
    movq %rbx, %rdi
    jmp pm_bkvn

.globl pm_comma19
.type pm_comma19, @function
.p2align 4
pm_comma19:
    movq %rbx, %rdi
    jmp pm_comma

.globl pm_jemit19
.type pm_jemit19, @function
.p2align 4
pm_jemit19:
    movq %rbx, %rdi
    jmp pm_jemit

.globl pm_bkvn19_c
.type pm_bkvn19_c, @function
.p2align 4
pm_bkvn19_c:
    subq $8, %rsp
    call pm_bkvn19
.Lpb19_cb:
    movl $0x7d, %esi
    call pm_bch19
    addq $8, %rsp
    ret

.globl pm_bkv19_c
.type pm_bkv19_c, @function
.p2align 4
pm_bkv19_c:
    subq $8, %rsp
    call pm_bkv19
    jmp .Lpb19_cb

.globl pm_jog
.type pm_jog, @function
.p2align 4
pm_jog:
    movl %esi, %esi
    leaq Lpm_common_bss(%rip), %rax
    addq %rax, %rsi
    jmp pm_json_obj_get@PLT

.globl pm_jgs
.type pm_jgs, @function
.p2align 4
pm_jgs:
    movl %esi, %esi
    leaq Lpm_common_bss(%rip), %rax
    addq %rax, %rsi
    jmp pm_json_get_str@PLT

.globl pm_jgn
.type pm_jgn, @function
.p2align 4
pm_jgn:
    movl %esi, %esi
    leaq Lpm_common_bss(%rip), %rax
    addq %rax, %rsi
    jmp pm_json_get_num@PLT

.globl pm_jgb
.type pm_jgb, @function
.p2align 4
pm_jgb:
    movl %esi, %esi
    leaq Lpm_common_bss(%rip), %rax
    addq %rax, %rsi
    jmp pm_json_get_bool@PLT

.globl pm_snpr_id
.type pm_snpr_id, @function
.p2align 4
pm_snpr_id:
    movl %edx, %edx
    leaq Lpm_common_bss(%rip), %r11
    addq %r11, %rdx
    jmp snprintf@PLT

.globl pm_buf_fmt_id
.type pm_buf_fmt_id, @function
.p2align 4
pm_buf_fmt_id:
    movl %esi, %esi
    leaq Lpm_common_bss(%rip), %r11
    addq %r11, %rsi
    jmp pm_buf_append_fmt@PLT

.globl pm_dprintf_id
.type pm_dprintf_id, @function
.p2align 4
pm_dprintf_id:
    movl %esi, %esi
    leaq Lpm_common_bss(%rip), %r11
    addq %r11, %rsi
    jmp dprintf@PLT

.globl pm_cstr_next
.type pm_cstr_next, @function
.p2align 4
pm_cstr_next:
    movq %rdi, %rax
.Lpcn_l:
    cmpb $0, (%rax)
    leaq 1(%rax), %rax
    jne .Lpcn_l
    ret

.globl pm_str_eq_c
.type pm_str_eq_c, @function
.p2align 4
pm_str_eq_c:
    xorl %ecx, %ecx
.Lpsec_l:
    movzbl (%rdx, %rcx), %eax
    testl %eax, %eax
    je .Lpsec_e
    cmpq %rsi, %rcx
    jae .Lpsec_n
    cmpb (%rdi, %rcx), %al
    jne .Lpsec_n
    incq %rcx
    jmp .Lpsec_l
.Lpsec_e:
    xorl %eax, %eax
    cmpq %rsi, %rcx
    sete %al
    ret
.Lpsec_n:
    xorl %eax, %eax
    ret

.globl pm_seq
.type pm_seq, @function
.p2align 4
pm_seq:
    movl %edx, %edx
    leaq Lpm_common_bss(%rip), %rax
    addq %rax, %rdx
    jmp pm_str_eq_c

.globl pm_ends_with
.type pm_ends_with, @function
.p2align 4
pm_ends_with:
    movq %rdx, %rax
.Lpew_sl:
    cmpb $0, (%rax)
    leaq 1(%rax), %rax
    jne .Lpew_sl
    subq %rdx, %rax
    decq %rax
    cmpq %rax, %rsi
    jb .Lpew_no
    subq %rax, %rsi
    addq %rsi, %rdi
    movq %rax, %rsi
    jmp pm_str_eq_c
.Lpew_no:
    xorl %eax, %eax
    ret

.globl pm_sends
.type pm_sends, @function
.p2align 4
pm_sends:
    movl %edx, %edx
    leaq Lpm_common_bss(%rip), %rax
    addq %rax, %rdx
    jmp pm_ends_with

.globl pm_starts_with
.type pm_starts_with, @function
.p2align 4
pm_starts_with:
    xorl %ecx, %ecx
.Lpsw_l:
    movzbl (%rsi, %rcx), %eax
    testl %eax, %eax
    je .Lpsw_yes
    cmpb (%rdi, %rcx), %al
    jne .Lpsw_no
    incq %rcx
    jmp .Lpsw_l
.Lpsw_yes:
    movl $1, %eax
    ret
.Lpsw_no:
    xorl %eax, %eax
    ret

.globl pm_sstarts
.type pm_sstarts, @function
.p2align 4
pm_sstarts:
    movl %esi, %esi
    leaq Lpm_common_bss(%rip), %rax
    addq %rax, %rsi
    jmp pm_starts_with

.globl pm_has_crlf
.type pm_has_crlf, @function
.p2align 4
pm_has_crlf:
    testq %rdi, %rdi
    je .Lphc_no
.Lphc_l:
    movzbl (%rdi), %eax
    incq %rdi
    testl %eax, %eax
    je .Lphc_no
    cmpl $0x0d, %eax
    je .Lphc_yes
    cmpl $0x0a, %eax
    jne .Lphc_l
.Lphc_yes:
    movl $1, %eax
    ret
.Lphc_no:
    xorl %eax, %eax
    ret

.globl pm_is_alnum
.type pm_is_alnum, @function
.p2align 4
pm_is_alnum:
    leal -0x61(%rdi), %eax
    cmpl $26, %eax
    jb .Lpia_yes
    leal -0x41(%rdi), %eax
    cmpl $26, %eax
    jb .Lpia_yes
    leal -0x30(%rdi), %ecx
    xorl %eax, %eax
    cmpl $10, %ecx
    setb %al
    ret
.Lpia_yes:
    movl $1, %eax
    ret

.globl pm_b64_val
.type pm_b64_val, @function
.p2align 4
pm_b64_val:
    leal -0x41(%rdi), %eax
    cmpl $26, %eax
    jb .Lpb64_ret
    leal -0x61(%rdi), %ecx
    cmpl $26, %ecx
    jae .Lpb64_dig
    leal 26(%rcx), %eax
    ret
.Lpb64_dig:
    leal -0x30(%rdi), %ecx
    cmpl $10, %ecx
    jae .Lpb64_sym
    leal 52(%rcx), %eax
    ret
.Lpb64_sym:
    cmpl $0x2b, %edi
    je .Lpb64_62
    cmpl $0x2d, %edi
    je .Lpb64_62
    cmpl $0x2f, %edi
    je .Lpb64_63
    cmpl $0x5f, %edi
    je .Lpb64_63
    movl $-1, %eax
    movl $-2, %ecx
    cmpl $0x3d, %edi
    cmovel %ecx, %eax
.Lpb64_ret:
    ret
.Lpb64_62:
    movl $62, %eax
    ret
.Lpb64_63:
    movl $63, %eax
    ret

.globl pm_str_table_match
.type pm_str_table_match, @function
.p2align 4
pm_str_table_match:
    movl %edx, %edx
    leaq Lpm_common_bss(%rip), %r8
    addq %r8, %rdx
    xorl %eax, %eax
.Lpstm_next:
    cmpb $0, (%rdx)
    je .Lpstm_no
    xorl %ecx, %ecx
.Lpstm_cmp:
    movzbl (%rdx, %rcx), %r9d
    cmpq %rsi, %rcx
    je .Lpstm_end
    movzbl (%rdi, %rcx), %r10d
    testl %r10d, %r10d
    je .Lpstm_end
    cmpl %r10d, %r9d
    jne .Lpstm_sk
    incq %rcx
    jmp .Lpstm_cmp
.Lpstm_end:
    testl %r9d, %r9d
    jne .Lpstm_sk
    cmpq %rsi, %rcx
    je .Lpstm_hit
    cmpb $0, (%rdi, %rcx)
    je .Lpstm_hit
.Lpstm_sk:
    cmpb $0, (%rdx)
    leaq 1(%rdx), %rdx
    jne .Lpstm_sk
    incl %eax
    jmp .Lpstm_next
.Lpstm_no:
    movl $-1, %eax
.Lpstm_hit:
    ret

.globl pm_cstr_table_match
.type pm_cstr_table_match, @function
.p2align 4
pm_cstr_table_match:
    movl %esi, %edx
    movq $-1, %rsi
    jmp pm_str_table_match

.globl pm_cstr_pfx_match
.type pm_cstr_pfx_match, @function
.p2align 4
pm_cstr_pfx_match:
    movl %esi, %r8d
    leaq Lpm_common_bss(%rip), %r9
    addq %r9, %r8
    xorl %eax, %eax
.Lpcpm_next:
    cmpb $0, (%r8)
    je .Lpcpm_no
    xorl %ecx, %ecx
.Lpcpm_cmp:
    movzbl (%r8, %rcx), %r10d
    testl %r10d, %r10d
    je .Lpcpm_hit
    cmpb (%rdi, %rcx), %r10b
    jne .Lpcpm_sk
    incq %rcx
    jmp .Lpcpm_cmp
.Lpcpm_sk:
    cmpb $0, (%r8)
    leaq 1(%r8), %r8
    jne .Lpcpm_sk
    incl %eax
    jmp .Lpcpm_next
.Lpcpm_no:
    movl $-1, %eax
    ret
.Lpcpm_hit:
    leaq (%rdi, %rcx), %rdx
    ret

.globl pm_buf_jstr_cstr
.type pm_buf_jstr_cstr, @function
.p2align 4
pm_buf_jstr_cstr:
    testq %rsi, %rsi
    jne .Lpbjc_l0
    leaq Lpm_common_bss(%rip), %rsi
    addq $CS_EMPTY, %rsi
.Lpbjc_l0:
    movq %rsi, %rdx
.Lpbjc_l1:
    cmpb $0, (%rdx)
    leaq 1(%rdx), %rdx
    jne .Lpbjc_l1
    subq %rsi, %rdx
    decq %rdx
    jmp pm_buf_append_json_str@PLT

.globl pm_bkv
.type pm_bkv, @function
.p2align 4
pm_bkv:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rdx, %r12
    call pm_bcs
    movq %rbx, %rdi
    movq %r12, %rsi
    call pm_buf_jstr_cstr
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.globl pm_buf_jstrn
.type pm_buf_jstrn, @function
.p2align 4
pm_buf_jstrn:
    testq %rsi, %rsi
    jne .Lpbjn_go
    leaq Lpm_common_bss(%rip), %rsi
    addq $CS_EMPTY, %rsi
    xorl %edx, %edx
.Lpbjn_go:
    jmp pm_buf_append_json_str@PLT

.globl pm_bkvn
.type pm_bkvn, @function
.p2align 4
pm_bkvn:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq %rdx, %r12
    movq %rcx, %r13
    call pm_bcs
    movq %rbx, %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    call pm_buf_jstrn
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_buf_set
.type pm_buf_set, @function
.p2align 4
pm_buf_set:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    call pm_buf_clear@PLT
    movq %rbx, %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    call pm_buf_append@PLT
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_buf_init_n
.type pm_buf_init_n, @function
.p2align 4
pm_buf_init_n:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movl %esi, %r12d
    movq %rdx, %r13
.Lpbin_l:
    testl %r12d, %r12d
    je .Lpbin_d
    movq %rbx, %rdi
    movq %r13, %rsi
    call pm_buf_init@PLT
    addq $SZ_PM_BUF, %rbx
    decl %r12d
    jmp .Lpbin_l
.Lpbin_d:
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_buf_free_n
.type pm_buf_free_n, @function
.p2align 4
pm_buf_free_n:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movl %esi, %r12d
.Lpbfn_l:
    testl %r12d, %r12d
    je .Lpbfn_d
    movq %rbx, %rdi
    call pm_buf_free@PLT
    addq $SZ_PM_BUF, %rbx
    decl %r12d
    jmp .Lpbfn_l
.Lpbfn_d:
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.globl pm_buf_strip_char
.type pm_buf_strip_char, @function
.p2align 4
pm_buf_strip_char:
    movq OFF_BUF_DATA(%rdi), %rdx
    movq OFF_BUF_LEN(%rdi), %rcx
.Lpbsc_l:
    testq %rcx, %rcx
    je .Lpbsc_d
    cmpb %sil, -1(%rdx, %rcx)
    jne .Lpbsc_d
    decq %rcx
    movb $0, (%rdx, %rcx)
    movq %rcx, OFF_BUF_LEN(%rdi)
    jmp .Lpbsc_l
.Lpbsc_d:
    ret

.globl pm_comma
.type pm_comma, @function
.p2align 4
pm_comma:
    movq (%rsi), %rax
    movq $1, (%rsi)
    testq %rax, %rax
    je .Lpcom_r
    movl $0x2c, %esi
    jmp pm_buf_append_char@PLT
.Lpcom_r:
    ret

.globl pm_strcpy_n
.type pm_strcpy_n, @function
.p2align 4
pm_strcpy_n:
    xorl %ecx, %ecx
.Lpscn_l:
    cmpq %rdx, %rcx
    jae .Lpscn_z
    movzbl (%rsi, %rcx), %eax
    movb %al, (%rdi, %rcx)
    testl %eax, %eax
    je .Lpscn_r
    incq %rcx
    jmp .Lpscn_l
.Lpscn_z:
    movb $0, (%rdi, %rcx)
.Lpscn_r:
    ret

.globl pm_zero_free
.type pm_zero_free, @function
.p2align 4
pm_zero_free:
    testq %rdi, %rdi
    je .Lpzf_r
    pushq %rbx
    movq %rdi, %rbx
    call pm_zero@PLT
    movq %rbx, %rdi
    call free@PLT
    popq %rbx
.Lpzf_r:
    ret

.globl pm_jgs_to_buf
.type pm_jgs_to_buf, @function
.p2align 4
pm_jgs_to_buf:
    pushq %rbx
    pushq %r12
    subq $24, %rsp
    movq %rdx, %rbx
    movl %ecx, %r12d
    movq %rsp, %rdx
    call pm_jgs
    testb %al, %al
    je .Lpjtb_no
    movq OFF_STR_PTR(%rsp), %rsi
    movq OFF_STR_LEN(%rsp), %rdx
    testb $1, %r12b
    je .Lpjtb_go
    testq %rdx, %rdx
    je .Lpjtb_no
.Lpjtb_go:
    movq %rbx, %rdi
    testb $2, %r12b
    je .Lpjtb_app
    call pm_buf_set
    jmp .Lpjtb_yes
.Lpjtb_app:
    call pm_buf_append@PLT
.Lpjtb_yes:
    movl $1, %eax
    jmp .Lpjtb_ret
.Lpjtb_no:
    xorl %eax, %eax
.Lpjtb_ret:
    addq $24, %rsp
    popq %r12
    popq %rbx
    ret

.globl pm_jgn_i64
.type pm_jgn_i64, @function
.p2align 4
pm_jgn_i64:
    subq $24, %rsp
    movq %rsp, %rdx
    call pm_jgn
    testb %al, %al
    je .Lpjni_z
    cvttsd2siq (%rsp), %rax
    addq $24, %rsp
    ret
.Lpjni_z:
    xorl %eax, %eax
    addq $24, %rsp
    ret

.globl pm_jgn_u64_tbl
.type pm_jgn_u64_tbl, @function
.p2align 4
pm_jgn_u64_tbl:
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $16, %rsp
    movq %rdi, %rbx
    movq %rdx, %r13
    movl %esi, %edi
    call pm_sp
    movq %rax, %r12
.Lpjut_l:
    cmpb $0, (%r12)
    je .Lpjut_d
    movq %rbx, %rdi
    movq %r12, %rsi
    movq %rsp, %rdx
    call pm_json_get_num@PLT
    xorl %ecx, %ecx
    testb %al, %al
    je .Lpjut_st
    movsd (%rsp), %xmm0
    xorpd %xmm1, %xmm1
    ucomisd %xmm1, %xmm0
    jbe .Lpjut_st
    movsd .Lconst_2p63(%rip), %xmm1
    ucomisd %xmm1, %xmm0
    jae .Lpjut_hi
    cvttsd2siq %xmm0, %rcx
    jmp .Lpjut_st
.Lpjut_hi:
    subsd %xmm1, %xmm0
    cvttsd2siq %xmm0, %rcx
    btcq $63, %rcx
.Lpjut_st:
    movq %rcx, (%r13)
    addq $8, %r13
    movq %r12, %rdi
    call pm_cstr_next
    movq %rax, %r12
    jmp .Lpjut_l
.Lpjut_d:
    addq $16, %rsp
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_find_last_role
.type pm_find_last_role, @function
.p2align 4
pm_find_last_role:
    movq %rsi, %rax
.Lpflr_l:
    testq %rax, %rax
    je .Lpflr_no
    decq %rax
    imulq $SZ_PM_MSG, %rax, %rcx
    cmpl %edx, OFF_MSG_ROLE(%rdi, %rcx)
    jne .Lpflr_l
    ret
.Lpflr_no:
    movq $-1, %rax
    ret

.globl pm_jemit
.type pm_jemit, @function
.p2align 4
pm_jemit:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq %rdx, %r13
    movl %esi, %edi
    call pm_sp
    movq %rax, %r12
.Lpje_l:
    movzbl (%r12), %eax
    incq %r12
    testl %eax, %eax
    je .Lpje_d
    movq %rbx, %rdi
    cmpl $1, %eax
    jne .Lpje_not1
    movzwl (%r12), %esi
    addq $2, %r12
    call pm_bcs
    jmp .Lpje_l
.Lpje_not1:
    movzbl (%r12), %ecx
    incq %r12
    cmpl $2, %eax
    jne .Lpje_slot
    movl %ecx, %esi
    call pm_buf_append_char@PLT
    jmp .Lpje_l
.Lpje_slot:
    leaq (%r13, %rcx, 8), %r8
    movq (%r8), %rsi
    cmpl $3, %eax
    jne .Lpje_c4
    call pm_buf_jstr_cstr
    jmp .Lpje_l
.Lpje_c4:
    cmpl $4, %eax
    jne .Lpje_c5
    movq 8(%r8), %rdx
    call pm_buf_jstrn
    jmp .Lpje_l
.Lpje_c5:
    cmpl $5, %eax
    jne .Lpje_c6
    call pm_buf_append_u64@PLT
    jmp .Lpje_l
.Lpje_c6:
    cmpl $6, %eax
    jne .Lpje_c7
    movq 8(%r8), %rdx
    call pm_buf_append@PLT
    jmp .Lpje_l
.Lpje_c7:
    cmpl $7, %eax
    jne .Lpje_c8
    call pm_buf_append_cstr@PLT
    jmp .Lpje_l
.Lpje_c8:
    cmpl $8, %eax
    jne .Lpje_c9
    call pm_bcs
    jmp .Lpje_l
.Lpje_c9:
    call pm_sp1
    movq %rbx, %rdi
    call pm_buf_jstr_cstr
    jmp .Lpje_l
.Lpje_d:
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_buf_strip_slash
.type pm_buf_strip_slash, @function
.p2align 4
pm_buf_strip_slash:
    movl $0x2f, %esi
    jmp pm_buf_strip_char

.globl pm_buf_zero_free
.type pm_buf_zero_free, @function
.p2align 4
pm_buf_zero_free:
    pushq %rbx
    movq %rdi, %rbx
    movq OFF_BUF_DATA(%rbx), %rdi
    movq OFF_BUF_LEN(%rbx), %rsi
    testq %rdi, %rdi
    je .Lpbzf_f
    call pm_zero@PLT
.Lpbzf_f:
    movq %rbx, %rdi
    call pm_buf_free@PLT
    popq %rbx
    ret

.globl pm_load_image_b64
.type pm_load_image_b64, @function
.p2align 4
pm_load_image_b64:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $160, %rsp
    movq %rsi, %rbx
    movq %rdx, %r12
    xorl %r15d, %r15d
    movl $(SYS_O_RDONLY | SYS_O_NONBLOCK | SYS_O_NOFOLLOW), %esi
    xorl %eax, %eax
    call open@PLT
    testl %eax, %eax
    js .Lplib_fail
    movl %eax, %r13d
    movl %r13d, %edi
    movq %rsp, %rsi
    call fstat@PLT
    testl %eax, %eax
    jne .Lplib_close
    movl OFF_STAT_MODE(%rsp), %eax
    andl $SYS_S_IFMT, %eax
    cmpl $SYS_S_IFREG, %eax
    jne .Lplib_close
    movq OFF_STAT_SIZE(%rsp), %r14
    cmpq $8, %r14
    jb .Lplib_close
    cmpq $0x300000, %r14
    ja .Lplib_close
    leaq 16(%r14, %r14, 2), %rdi
    call malloc@PLT
    movq %rax, %r15
    testq %r15, %r15
    je .Lplib_close
    movl %r13d, %edi
    movq %r15, %rsi
    leaq 1(%r14), %rdx
    call read@PLT
    cmpq %r14, %rax
    jne .Lplib_close
    movl %r13d, %edi
    call close@PLT
    movq (%r15), %rax
    movabsq $0x0a1a0a0d474e5089, %rcx
    xorl %edx, %edx
    cmpq %rcx, %rax
    je .Lplib_valid
    andl $0xffffff, %eax
    cmpl $0xffd8ff, %eax
    jne .Lplib_free
    movl $1, %edx
.Lplib_valid:
    movl %edx, (%r12)
    movl $RS_BASE64, %edi
    call pm_sp
    movq %r15, %r8
    leaq (%r15, %r14), %r9
    movl $0, (%r9)
    leaq 4(%r9), %rsi
    movq %rsi, %r10
.Lplib_enc:
    movl (%r8), %edx
    addq $3, %r8
    bswapl %edx
    movl $26, %ecx
.Lplib_4c:
    movl %edx, %r11d
    shrl %cl, %r11d
    andl $63, %r11d
    movzbl (%rax, %r11), %r11d
    movb %r11b, (%r10)
    incq %r10
    subl $6, %ecx
    cmpl $8, %ecx
    jge .Lplib_4c
    cmpq %r9, %r8
    jb .Lplib_enc
    je .Lplib_app
    movb $61, -1(%r10)
    decq %r8
    cmpq %r9, %r8
    je .Lplib_app
    movb $61, -2(%r10)
.Lplib_app:
    movq %rbx, %rdi
    movq %r10, %rdx
    subq %rsi, %rdx
    call pm_buf_append@PLT
    movq %r15, %rdi
    call free@PLT
    xorl %eax, %eax
    jmp .Lplib_ret
.Lplib_close:
    movl %r13d, %edi
    call close@PLT
.Lplib_free:
    movq %r15, %rdi
    call free@PLT
.Lplib_fail:
    movl $1, %eax
.Lplib_ret:
    addq $160, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_emit_tool_schema
.type pm_emit_tool_schema, @function
.p2align 4
pm_emit_tool_schema:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $24, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movl $RS_SC_HEAD, %esi
    call pm_bcs19
    testq %r12, %r12
    je .Lpets_close
    movq OFF_TDEF_NAME(%r12), %r15
    testq %r15, %r15
    je .Lpets_close
    movl $RS_SCHEMA_TBL, %edi
    call pm_sp
    movq %rax, %r13
.Lpets_find:
    cmpb $0, (%r13)
    je .Lpets_custom
    movq %r15, %rdi
    movq %r13, %rsi
    call strcmp@PLT
    movl %eax, %ebp
    movq %r13, %rdi
    call pm_cstr_next
    movq %rax, %r13
    testl %ebp, %ebp
    je .Lpets_props
.Lpets_skip:
    cmpb $0, (%r13)
    je .Lpets_skip1
    movq %r13, %rdi
    call pm_cstr_next
    movq %rax, %r13
    jmp .Lpets_skip
.Lpets_skip1:
    incq %r13
    jmp .Lpets_find
.Lpets_props:
    movq %r13, %r14
    xorl %ebp, %ebp
.Lpets_ploop:
    movzbl (%r13), %eax
    testl %eax, %eax
    je .Lpets_pend
    movl %eax, 4(%rsp)
    testl %ebp, %ebp
    je .Lpets_p0
    movl $0x2c, %esi
    call pm_bch19
.Lpets_p0:
    movl $1, %ebp
    movq %r13, 8(%rsp)
    movl $RS_TY_STR, 0(%rsp)
    movl $RS_RTY_TBL, %edi
    call pm_sp
    movl 4(%rsp), %edx
    xorl %ecx, %ecx
.Lpets_tchk:
    cmpb (%rax, %rcx), %dl
    je .Lpets_thit
    incq %rcx
    cmpq $4, %rcx
    jb .Lpets_tchk
    jmp .Lpets_p_emit
.Lpets_thit:
    leaq 1(%r13), %r8
    movq %r8, 8(%rsp)
    movzwl 4(%rax, %rcx, 2), %r8d
    movl %r8d, 0(%rsp)
.Lpets_p_emit:
    movq %rbx, %rdi
    movq 8(%rsp), %rsi
    call pm_buf_jstr_cstr
    movl 0(%rsp), %esi
    call pm_bcs19
    movq %r13, %rdi
    call pm_cstr_next
    movq %rax, %r13
    jmp .Lpets_ploop
.Lpets_pend:
    movl $0x7d, %esi
    call pm_bch19
    movq %r14, %r13
    xorl %ebp, %ebp
.Lpets_rloop:
    movzbl (%r13), %eax
    testl %eax, %eax
    je .Lpets_rend
    cmpl $0x2a, %eax
    jne .Lpets_rnext
    movl $RS_SC_REQ, %esi
    movl $RS_COMMA, %ecx
    testl %ebp, %ebp
    cmovnel %ecx, %esi
    movl $1, %ebp
    leaq 1(%r13), %rdx
    call pm_bkv19
.Lpets_rnext:
    movq %r13, %rdi
    call pm_cstr_next
    movq %rax, %r13
    jmp .Lpets_rloop
.Lpets_rend:
    testl %ebp, %ebp
    je .Lpets_fin
    movl $0x5d, %esi
    call pm_bch19
    jmp .Lpets_fin
.Lpets_custom:
    movq OFF_TDEF_REQ_CNT(%r12), %r14
    testq %r14, %r14
    je .Lpets_close
    movl $8, %eax
    cmpq %rax, %r14
    cmovaq %rax, %r14
    xorl %ebp, %ebp
.Lpets_cpass:
    xorl %r13d, %r13d
.Lpets_cloop:
    cmpq %r14, %r13
    jae .Lpets_cend
    testq %r13, %r13
    je .Lpets_c0
    movl $0x2c, %esi
    call pm_bch19
.Lpets_c0:
    movq OFF_TDEF_REQ(%r12, %r13, 8), %rsi
    movq %rbx, %rdi
    call pm_buf_jstr_cstr
    testl %ebp, %ebp
    jne .Lpets_cnx
    movl $RS_TY_STR, %esi
    call pm_bcs19
.Lpets_cnx:
    incq %r13
    jmp .Lpets_cloop
.Lpets_cend:
    testl %ebp, %ebp
    jne .Lpets_crend
    movl $0x7d, %esi
    call pm_bch19
    movl $RS_SC_REQ, %esi
    call pm_bcs19
    movl $1, %ebp
    jmp .Lpets_cpass
.Lpets_crend:
    movl $0x5d, %esi
    call pm_bch19
    jmp .Lpets_fin
.Lpets_close:
    movl $0x7d, %esi
    call pm_bch19
.Lpets_fin:
    movl $0x7d, %esi
    call pm_bch19
    addq $24, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_emit_tools_json
.type pm_emit_tools_json, @function
.p2align 4
pm_emit_tools_json:
    testq %rsi, %rsi
    je .Lpetj_ret
    movq OFF_PCFG_TOOLS(%rsi), %rsi
    testq %rsi, %rsi
    je .Lpetj_ret
    movq OFF_TREG_COUNT(%rsi), %rax
    testq %rax, %rax
    je .Lpetj_ret
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rax, %r14
    movl %edx, %edi
    call pm_sp
    movq %rax, %r13
    movzwl 0(%r13), %esi
    call pm_bcs19
    xorl %r15d, %r15d
.Lpetj_l:
    cmpq %r14, %r15
    jae .Lpetj_end
    testq %r15, %r15
    je .Lpetj_nc
    movl $0x2c, %esi
    call pm_bch19
.Lpetj_nc:
    movq %r15, %rbp
    shlq $7, %rbp
    leaq OFF_TREG_TOOLS(%r12, %rbp), %rbp
    movzwl 2(%r13), %esi
    movq OFF_TDEF_NAME(%rbp), %rdx
    call pm_bkv19
    movq OFF_TDEF_DESC(%rbp), %rdx
    movq OFF_TDEF_NAME(%rbp), %rax
    testq %rdx, %rdx
    cmoveq %rax, %rdx
    movzwl 4(%r13), %esi
    call pm_bkv19
    movzwl 6(%r13), %esi
    call pm_bcs19
    movq %rbx, %rdi
    movq %rbp, %rsi
    call pm_emit_tool_schema
    movzwl 8(%r13), %esi
    call pm_bcs19
    incq %r15
    jmp .Lpetj_l
.Lpetj_end:
    movzwl 10(%r13), %esi
    call pm_bcs19
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
.Lpetj_ret:
    ret

.globl pm_collect_sys
.type pm_collect_sys, @function
.p2align 4
pm_collect_sys:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rdx, %r12
    movq %rcx, %r13
    testq %rsi, %rsi
    je .Lpcs_msgs
    movq OFF_PCFG_SYS(%rsi), %rsi
    testq %rsi, %rsi
    je .Lpcs_msgs
    cmpb $0, (%rsi)
    je .Lpcs_msgs
    movq %rbx, %rdi
    call pm_buf_append_cstr@PLT
.Lpcs_msgs:
    xorl %r14d, %r14d
.Lpcs_loop:
    cmpq %r13, %r14
    jae .Lpcs_done
    imulq $SZ_PM_MSG, %r14, %rax
    leaq (%r12, %rax), %rax
    cmpl $0, OFF_MSG_ROLE(%rax)
    jne .Lpcs_nx
    movq OFF_MSG_TEXT(%rax), %r15
    movq OFF_MSG_TEXT_LEN(%rax), %rbp
    testq %r15, %r15
    je .Lpcs_nx
    testq %rbp, %rbp
    je .Lpcs_nx
    movq OFF_BUF_LEN(%rbx), %rax
    testq %rax, %rax
    je .Lpcs_app
    cmpq %rbp, %rax
    jne .Lpcs_nl
    movq OFF_BUF_DATA(%rbx), %rdi
    movq %r15, %rsi
    movq %rbp, %rdx
    call memcmp@PLT
    testl %eax, %eax
    je .Lpcs_nx
.Lpcs_nl:
    movq %rbx, %rdi
    movl $RS_NL2, %esi
    call pm_bcs
.Lpcs_app:
    movq %rbx, %rdi
    movq %r15, %rsi
    movq %rbp, %rdx
    call pm_buf_append@PLT
.Lpcs_nx:
    incq %r14
    jmp .Lpcs_loop
.Lpcs_done:
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_append_raw_json
.type pm_append_raw_json, @function
.p2align 4
pm_append_raw_json:
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $32, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    testq %r12, %r12
    je .Lparj_empty
    testq %r13, %r13
    je .Lparj_empty
    leaq 4096(, %r13, 8), %rsi
    movl $0x1000000, %eax
    cmpq %rax, %rsi
    cmovaq %rax, %rsi
    movq %rsp, %rdi
    movq %r12, %rdx
    movq %r13, %rcx
    call pm_parse_json_obj
    testq %rax, %rax
    je .Lparj_dest_empty
    movq %rax, %rdi
    movq %rbx, %rsi
    call pm_json_stringify@PLT
    movq %rsp, %rdi
    call pm_arena_destroy@PLT
    jmp .Lparj_ret
.Lparj_dest_empty:
    movq %rsp, %rdi
    call pm_arena_destroy@PLT
.Lparj_empty:
    movq %rbx, %rdi
    movl $RS_EOBJ, %esi
    call pm_bcs
.Lparj_ret:
    addq $32, %rsp
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_parse_json_obj
.type pm_parse_json_obj, @function
.p2align 4
pm_parse_json_obj:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq %rdx, %r12
    movq %rcx, %r13
    movq $0, 0(%rbx)
    movq $0, 8(%rbx)
    movq $0, 16(%rbx)
    movq $0, 24(%rbx)
    testq %rsi, %rsi
    jne .Lppjo_init
    movq %r13, %rsi
    shlq $4, %rsi
    addq $0x10000, %rsi
.Lppjo_init:
    movq %rbx, %rdi
    call pm_arena_init@PLT
    testl %eax, %eax
    jne .Lppjo_null
    movq %rbx, %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    xorl %ecx, %ecx
    call pm_json_parse@PLT
    testq %rax, %rax
    je .Lppjo_null
    cmpl $5, OFF_JVAL_TYPE(%rax)
    jne .Lppjo_null
    jmp .Lppjo_ret
.Lppjo_null:
    xorl %eax, %eax
.Lppjo_ret:
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_hex_encode
.type pm_hex_encode, @function
.p2align 4
pm_hex_encode:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movl $OS_HEX_LO, %edi
    call pm_sp
    movq %rax, %r8
    xorl %ecx, %ecx
    xorl %eax, %eax
.Lphe_l:
    cmpq %r12, %rcx
    jae .Lphe_done
    movzbl (%rbx, %rcx), %edx
    movl %edx, %r9d
    shrl $4, %r9d
    movzbl (%r8, %r9), %r9d
    movb %r9b, (%r13, %rax)
    incq %rax
    andl $15, %edx
    movzbl (%r8, %rdx), %edx
    movb %dl, (%r13, %rax)
    incq %rax
    incq %rcx
    jmp .Lphe_l
.Lphe_done:
    movb $0, (%r13, %rax)
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_extract_chatgpt_acct
.type pm_extract_chatgpt_acct, @function
.p2align 4
pm_extract_chatgpt_acct:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $104, %rsp
    testq %rdi, %rdi
    je .Lpeca_fail0
    testq %rdx, %rdx
    je .Lpeca_fail0
    testq %rcx, %rcx
    je .Lpeca_fail0
    movb $0, (%rdx)
    movq %rdx, 48(%rsp)
    movq %rcx, 56(%rsp)
    xorl %eax, %eax
.Lpeca_d1:
    cmpq %rsi, %rax
    jae .Lpeca_fail0
    cmpb $0x2e, (%rdi, %rax)
    je .Lpeca_f1
    incq %rax
    jmp .Lpeca_d1
.Lpeca_f1:
    testq %rax, %rax
    je .Lpeca_fail0
    leaq 1(%rax), %r8
    movq %r8, %r9
.Lpeca_d2:
    cmpq %rsi, %r9
    jae .Lpeca_fail0
    cmpb $0x2e, (%rdi, %r9)
    je .Lpeca_f2
    incq %r9
    jmp .Lpeca_d2
.Lpeca_f2:
    movq %r9, %r13
    subq %r8, %r13
    testq %r13, %r13
    je .Lpeca_fail0
    cmpq $0x10000, %r13
    ja .Lpeca_fail0
    leaq 1(%r9), %rax
    cmpq %rsi, %rax
    jae .Lpeca_fail0
.Lpeca_d3:
    cmpq %rsi, %rax
    jae .Lpeca_dec
    cmpb $0x2e, (%rdi, %rax)
    je .Lpeca_fail0
    incq %rax
    jmp .Lpeca_d3
.Lpeca_dec:
    leaq (%rdi, %r8), %r12
    leaq 16(%r13), %rdi
    call malloc@PLT
    movq %rax, %rbx
    testq %rbx, %rbx
    je .Lpeca_fail0
    xorl %r14d, %r14d
    xorl %r15d, %r15d
    xorl %ebp, %ebp
    movl $0, 84(%rsp)
.Lpeca_b64:
    cmpq %r13, %r14
    jae .Lpeca_b64_end
    movzbl (%r12, %r14), %edi
    call pm_b64_val
    cmpl $-2, %eax
    je .Lpeca_b64_end
    testl %eax, %eax
    js .Lpeca_free_dec
    shll $6, %ebp
    orl %eax, %ebp
    movl 84(%rsp), %ecx
    addl $6, %ecx
    cmpl $8, %ecx
    jl .Lpeca_b64_stbits
    subl $8, %ecx
    movl %ebp, %edx
    shrl %cl, %edx
    movb %dl, (%rbx, %r15)
    incq %r15
.Lpeca_b64_stbits:
    movl %ecx, 84(%rsp)
    incq %r14
    jmp .Lpeca_b64
.Lpeca_b64_end:
    movb $0, (%rbx, %r15)
    testq %r15, %r15
    je .Lpeca_free_dec
    leaq 16(%rsp), %rdi
    xorl %esi, %esi
    movq %rbx, %rdx
    movq %r15, %rcx
    call pm_parse_json_obj
    testq %rax, %rax
    je .Lpeca_free_ar
    movq %rax, %rdi
    movl $RS_JWT_CLAIM, %esi
    call pm_jog
    testq %rax, %rax
    je .Lpeca_free_ar
    cmpl $5, OFF_JVAL_TYPE(%rax)
    jne .Lpeca_free_ar
    movq %rax, %rdi
    movl $RS_JWT_ACCT, %esi
    movq %rsp, %rdx
    call pm_jgs
    testb %al, %al
    je .Lpeca_free_ar
    movq OFF_STR_PTR(%rsp), %r12
    movq OFF_STR_LEN(%rsp), %r13
    testq %r12, %r12
    je .Lpeca_free_ar
    testq %r13, %r13
    je .Lpeca_free_ar
    cmpq 56(%rsp), %r13
    jae .Lpeca_free_ar
    xorl %ecx, %ecx
.Lpeca_vchk:
    cmpq %r13, %rcx
    jae .Lpeca_vok
    movzbl (%r12, %rcx), %eax
    subl $0x20, %eax
    cmpl $0x5f, %eax
    jae .Lpeca_free_ar
    incq %rcx
    jmp .Lpeca_vchk
.Lpeca_vok:
    movq 48(%rsp), %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    call memcpy@PLT
    movq 48(%rsp), %rax
    movb $0, (%rax, %r13)
    movq %r13, 88(%rsp)
    jmp .Lpeca_cl_ar
.Lpeca_free_ar:
    movq $0, 88(%rsp)
.Lpeca_cl_ar:
    leaq 16(%rsp), %rdi
    call pm_arena_zero_destroy
    jmp .Lpeca_cl_dec
.Lpeca_free_dec:
    movq $0, 88(%rsp)
.Lpeca_cl_dec:
    movq %rbx, %rdi
    movq %r15, %rsi
    call pm_zero_free
    movq 88(%rsp), %rax
    jmp .Lpeca_ret
.Lpeca_fail0:
    xorl %eax, %eax
.Lpeca_ret:
    addq $104, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_scpy
.type pm_scpy, @function
.p2align 4
pm_scpy:
    testq %rdx, %rdx
    je .Lpscp_done
    testq %rsi, %rsi
    jne .Lpscp_go
    movb $0, (%rdi)
    ret
.Lpscp_go:
    decq %rdx
    xorl %ecx, %ecx
.Lpscp_l:
    cmpq %rdx, %rcx
    jae .Lpscp_t
    movzbl (%rsi, %rcx), %eax
    testl %eax, %eax
    je .Lpscp_t
    movb %al, (%rdi, %rcx)
    incq %rcx
    jmp .Lpscp_l
.Lpscp_t:
    movb $0, (%rdi, %rcx)
.Lpscp_done:
    ret

.globl pm_scpy_n
.type pm_scpy_n, @function
.p2align 4
pm_scpy_n:
    testq %rcx, %rcx
    je .Lpscpn_done
    testq %rsi, %rsi
    jne .Lpscpn_go
    movb $0, (%rdi)
    ret
.Lpscpn_go:
    decq %rcx
    cmpq %rcx, %rdx
    cmovaq %rcx, %rdx
    xorl %r8d, %r8d
.Lpscpn_l:
    cmpq %rdx, %r8
    jae .Lpscpn_t
    movzbl (%rsi, %r8), %eax
    movb %al, (%rdi, %r8)
    incq %r8
    jmp .Lpscpn_l
.Lpscpn_t:
    movb $0, (%rdi, %r8)
.Lpscpn_done:
    ret

.globl pm_scpy_id
.type pm_scpy_id, @function
.p2align 4
pm_scpy_id:
    movl %esi, %esi
    leaq Lpm_common_bss(%rip), %rax
    addq %rax, %rsi
    jmp pm_scpy

.globl pm_scasecmp
.type pm_scasecmp, @function
.p2align 4
pm_scasecmp:
    movl %esi, %esi
    leaq Lpm_common_bss(%rip), %rax
    addq %rax, %rsi
    jmp strcasecmp@PLT

.globl pm_buf_zero_free_n
.type pm_buf_zero_free_n, @function
.p2align 4
pm_buf_zero_free_n:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movl %esi, %r12d
.Lpbzfn_l:
    testl %r12d, %r12d
    je .Lpbzfn_d
    movq %rbx, %rdi
    call pm_buf_zero_free
    addq $SZ_PM_BUF, %rbx
    decl %r12d
    jmp .Lpbzfn_l
.Lpbzfn_d:
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.globl pm_arena_zero_destroy
.type pm_arena_zero_destroy, @function
.p2align 4
pm_arena_zero_destroy:
    pushq %rbx
    movq %rdi, %rbx
    movq OFF_ARENA_BASE(%rbx), %rdi
    movq OFF_ARENA_CAP(%rbx), %rsi
    testq %rdi, %rdi
    je .Lpazd_d
    testq %rsi, %rsi
    je .Lpazd_d
    call pm_zero@PLT
.Lpazd_d:
    movq %rbx, %rdi
    call pm_arena_destroy@PLT
    popq %rbx
    ret

.section .rodata
.p2align 3
.Lconst_2p63:
    .quad 0x43e0000000000000

.bss
.p2align 3
Lpm_common_bss:
    .skip PM_COMMON_BSS_LEN

.section .note.GNU-stack,"",@progbits

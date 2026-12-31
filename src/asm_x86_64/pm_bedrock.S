.include "pm_asm_abi_linux_x86_64.inc"
.include "pm_common_defs.inc"

.equ B_KEY_CAP, 8192

.equ F_ONDELTA, 0
.equ F_DCTX, 8
.equ F_AUTH_MODE, 16
.equ F_REG_EXP, 20
.equ F_PATH_PTR, 24
.equ F_URL_BUF, 32
.equ F_BODY_BUF, 56
.equ F_HOST_BUF, 80
.equ F_CURE_BUF, 104
.equ F_H_DATE, 128
.equ F_H_SHA, 152
.equ F_H_TOK, 176
.equ F_H_AUTH, 200
.equ F_HDRS, 224
.equ F_STATUS, 272
.equ F_MSGS, 280
.equ F_STOK_PTR, 288
.equ F_STD_URL, 296
.equ F_MAXTOK, 300
.equ F_MSG_CNT, 304
.equ F_SIG, 312
.equ F_CFG, 320
.equ F_MODEL, 328
.equ F_REGION, 512
.equ F_URL_REG, 640
.equ F_PROF, 768
.equ F_AK, 1024
.equ F_SK, 1536
.equ F_TMP, 2048
.equ F_TOTAL, 2440

.section .rodata
.p2align 4
Lsha256_iv:
    .long 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a
    .long 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19

.p2align 4
Lsha256_k:
    .long 0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5
    .long 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5
    .long 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3
    .long 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174
    .long 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc
    .long 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da
    .long 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7
    .long 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967
    .long 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13
    .long 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85
    .long 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3
    .long 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070
    .long 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5
    .long 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3
    .long 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208
    .long 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2

.section .text

.p2align 4
l_sha256_block:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $264, %rsp
    xorl %ecx, %ecx
Lsha_load:
    movl (%rsi,%rcx,4), %eax
    bswapl %eax
    movl %eax, (%rsp,%rcx,4)
    incq %rcx
    cmpq $16, %rcx
    jb Lsha_load
Lsha_exp:
    movl -60(%rsp,%rcx,4), %eax
    movl %eax, %edx
    movl %eax, %r8d
    rorl $7, %eax
    rorl $18, %edx
    shrl $3, %r8d
    xorl %edx, %eax
    xorl %r8d, %eax
    movl -8(%rsp,%rcx,4), %edx
    movl %edx, %r8d
    movl %edx, %r9d
    rorl $17, %edx
    rorl $19, %r8d
    shrl $10, %r9d
    xorl %r8d, %edx
    xorl %r9d, %edx
    addl -64(%rsp,%rcx,4), %eax
    addl -28(%rsp,%rcx,4), %eax
    addl %edx, %eax
    movl %eax, (%rsp,%rcx,4)
    incq %rcx
    cmpq $64, %rcx
    jb Lsha_exp
    movl 0(%rdi), %r8d
    movl 4(%rdi), %r9d
    movl 8(%rdi), %r10d
    movl 12(%rdi), %r11d
    movl 16(%rdi), %r12d
    movl 20(%rdi), %r13d
    movl 24(%rdi), %r14d
    movl 28(%rdi), %r15d
    leaq Lsha256_k(%rip), %rbx
    xorl %ecx, %ecx
Lsha_rnd:
    movl %r12d, %eax
    movl %r12d, %edx
    movl %r12d, %esi
    rorl $6, %eax
    rorl $11, %edx
    rorl $25, %esi
    xorl %edx, %eax
    xorl %esi, %eax
    movl %r13d, %edx
    xorl %r14d, %edx
    andl %r12d, %edx
    xorl %r14d, %edx
    addl %r15d, %eax
    addl %edx, %eax
    addl (%rbx,%rcx,4), %eax
    addl (%rsp,%rcx,4), %eax
    movl %r8d, %edx
    movl %r8d, %esi
    rorl $2, %edx
    rorl $13, %esi
    xorl %esi, %edx
    movl %r8d, %esi
    rorl $22, %esi
    xorl %esi, %edx
    movl %r9d, %esi
    orl %r10d, %esi
    andl %r8d, %esi
    movl %r9d, %r15d
    andl %r10d, %r15d
    orl %r15d, %esi
    addl %esi, %edx
    movl %r14d, %r15d
    movl %r13d, %r14d
    movl %r12d, %r13d
    movl %r11d, %r12d
    addl %eax, %r12d
    movl %r10d, %r11d
    movl %r9d, %r10d
    movl %r8d, %r9d
    movl %eax, %r8d
    addl %edx, %r8d
    incq %rcx
    cmpq $64, %rcx
    jb Lsha_rnd
    addl %r8d, 0(%rdi)
    addl %r9d, 4(%rdi)
    addl %r10d, 8(%rdi)
    addl %r11d, 12(%rdi)
    addl %r12d, 16(%rdi)
    addl %r13d, 20(%rdi)
    addl %r14d, 24(%rdi)
    addl %r15d, 28(%rdi)
    movq %rsp, %rdi
    xorl %eax, %eax
    movl $32, %ecx
    rep stosq
    addq $264, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_sha256_finish:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $72, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rcx, %r14
    movq %r8, %r15
Lshaf_blk:
    cmpq $64, %r13
    jb Lshaf_tail
    movq %rbx, %rdi
    movq %r12, %rsi
    call l_sha256_block
    addq $64, %r12
    subq $64, %r13
    jmp Lshaf_blk
Lshaf_tail:
    movq %rsp, %rdi
    xorl %eax, %eax
    movl $8, %ecx
    rep stosq
    testq %r13, %r13
    jz Lshaf_pad80
    movq %rsp, %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    call memcpy@PLT
Lshaf_pad80:
    movb $0x80, (%rsp,%r13,1)
    cmpq $56, %r13
    jb Lshaf_putlen
    movq %rbx, %rdi
    movq %rsp, %rsi
    call l_sha256_block
    movq %rsp, %rdi
    xorl %eax, %eax
    movl $8, %ecx
    rep stosq
Lshaf_putlen:
    movq %r14, %rax
    shlq $3, %rax
    bswapq %rax
    movq %rax, 56(%rsp)
    movq %rbx, %rdi
    movq %rsp, %rsi
    call l_sha256_block
    xorl %ecx, %ecx
Lshaf_out:
    movl (%rbx,%rcx,4), %eax
    bswapl %eax
    movl %eax, (%r15,%rcx,4)
    incq %rcx
    cmpq $8, %rcx
    jb Lshaf_out
    movq %rsp, %rdi
    xorl %eax, %eax
    movl $8, %ecx
    rep stosq
    addq $72, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_sha256:
    pushq %rbp
    movq %rsp, %rbp
    subq $32, %rsp
    leaq Lsha256_iv(%rip), %rax
    movq 0(%rax), %rcx
    movq %rcx, 0(%rsp)
    movq 8(%rax), %rcx
    movq %rcx, 8(%rsp)
    movq 16(%rax), %rcx
    movq %rcx, 16(%rsp)
    movq 24(%rax), %rcx
    movq %rcx, 24(%rsp)
    movq %rdx, %r8
    movq %rsi, %rcx
    movq %rsi, %rdx
    movq %rdi, %rsi
    movq %rsp, %rdi
    call l_sha256_finish
    movq $0, 0(%rsp)
    movq $0, 8(%rsp)
    movq $0, 16(%rsp)
    movq $0, 24(%rsp)
    addq $32, %rsp
    popq %rbp
    ret

.p2align 4
l_hmac_sha256:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $136, %rsp
    movq %rdi, %rbx
    movq %rsi, %r15
    movq %rdx, %r12
    movq %rcx, %r13
    movq %r8, %r14
    movq %rsp, %rdi
    xorl %eax, %eax
    movl $8, %ecx
    rep stosq
    cmpq $64, %r15
    ja Lhmac_hashk
    testq %r15, %r15
    jz Lhmac_kready
    movq %rsp, %rdi
    movq %rbx, %rsi
    movq %r15, %rdx
    call memcpy@PLT
    jmp Lhmac_kready
Lhmac_hashk:
    movq %rbx, %rdi
    movq %r15, %rsi
    movq %rsp, %rdx
    call l_sha256
Lhmac_kready:
    movabsq $0x3636363636363636, %rax
    xorl %ecx, %ecx
Lhmac_ip:
    xorq %rax, (%rsp,%rcx,8)
    incq %rcx
    cmpq $8, %rcx
    jb Lhmac_ip
    leaq Lsha256_iv(%rip), %rax
    movq 0(%rax), %rcx
    movq %rcx, 64(%rsp)
    movq 8(%rax), %rcx
    movq %rcx, 72(%rsp)
    movq 16(%rax), %rcx
    movq %rcx, 80(%rsp)
    movq 24(%rax), %rcx
    movq %rcx, 88(%rsp)
    leaq 64(%rsp), %rdi
    movq %rsp, %rsi
    call l_sha256_block
    leaq 64(%rsp), %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    leaq 64(%r13), %rcx
    leaq 96(%rsp), %r8
    call l_sha256_finish
    movabsq $0x6a6a6a6a6a6a6a6a, %rax
    xorl %ecx, %ecx
Lhmac_op:
    xorq %rax, (%rsp,%rcx,8)
    incq %rcx
    cmpq $8, %rcx
    jb Lhmac_op
    leaq Lsha256_iv(%rip), %rax
    movq 0(%rax), %rcx
    movq %rcx, 64(%rsp)
    movq 8(%rax), %rcx
    movq %rcx, 72(%rsp)
    movq 16(%rax), %rcx
    movq %rcx, 80(%rsp)
    movq 24(%rax), %rcx
    movq %rcx, 88(%rsp)
    leaq 64(%rsp), %rdi
    movq %rsp, %rsi
    call l_sha256_block
    leaq 64(%rsp), %rdi
    leaq 96(%rsp), %rsi
    movl $32, %edx
    movl $96, %ecx
    movq %r14, %r8
    call l_sha256_finish
    movq %rsp, %rdi
    xorl %eax, %eax
    movl $16, %ecx
    rep stosq
    addq $136, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_b_hex32:
    movq %rsi, %rdx
    movl $32, %esi
    jmp pm_hex_encode

.p2align 4
l_b_sha256_hex:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $40, %rsp
    movq %rdx, %rbx
    movq %rsp, %rdx
    call l_sha256
    movq %rsp, %rdi
    movq %rbx, %rsi
    call l_b_hex32
    movq $0, 0(%rsp)
    movq $0, 8(%rsp)
    movq $0, 16(%rsp)
    movq $0, 24(%rsp)
    addq $40, %rsp
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_b_hmac32:
    movq %rcx, %r8
    movq %rdx, %rcx
    movq %rsi, %rdx
    movl $32, %esi
    jmp l_hmac_sha256

.p2align 4
l_b_is_blank:
    testq %rdi, %rdi
    jz Lbib_yes
    testq %rsi, %rsi
    jz Lbib_yes
    xorl %ecx, %ecx
Lbib_l:
    cmpq %rsi, %rcx
    jae Lbib_yes
    movzbl (%rdi,%rcx,1), %eax
    cmpl $0x20, %eax
    je Lbib_nx
    subl $0x09, %eax
    cmpl $5, %eax
    jae Lbib_no
Lbib_nx:
    incq %rcx
    jmp Lbib_l
Lbib_yes:
    movl $1, %eax
    ret
Lbib_no:
    xorl %eax, %eax
    ret

.p2align 4
l_b_trim_ws:
    movq %rdi, %rax
    movq %rsi, %rdx
Lbt_l:
    cmpq %rdx, %rax
    jae Lbt_r
    movzbl (%rax), %ecx
    cmpl $0x20, %ecx
    je Lbt_li
    cmpl $0x09, %ecx
    jne Lbt_r
Lbt_li:
    incq %rax
    jmp Lbt_l
Lbt_r:
    cmpq %rax, %rdx
    jbe Lbt_d
    movzbl -1(%rdx), %ecx
    cmpl $0x20, %ecx
    je Lbt_rd
    cmpl $0x09, %ecx
    je Lbt_rd
    cmpl $0x0d, %ecx
    jne Lbt_d
Lbt_rd:
    decq %rdx
    jmp Lbt_r
Lbt_d:
    ret

.p2align 4
l_b_read_ini:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $72, %rsp
    movq %r8, 0(%rsp)
    movq %rsi, 8(%rsp)
    movq %rdx, 16(%rsp)
    movq %rcx, %rbx
    movb $0, (%rbx)
    leaq 48(%rsp), %rsi
    xorl %edx, %edx
    movl $65535, %ecx
    call pm_auth_read_file_raw
    movq %rax, %r12
    testq %r12, %r12
    jz Lbri_fail
    movq 48(%rsp), %rax
    cmpq $1, %rax
    jl Lbri_free0
    movq %r12, %r13
    leaq (%r12,%rax,1), %r14
    movl $0, 56(%rsp)
Lbri_line:
    cmpq %r14, %r13
    jae Lbri_free0
    movq %r13, %rcx
Lbri_eol:
    cmpq %r14, %rcx
    jae Lbri_have_eol
    cmpb $0x0a, (%rcx)
    je Lbri_have_eol
    incq %rcx
    jmp Lbri_eol
Lbri_have_eol:
    movq %rcx, 24(%rsp)
    movq %r13, %rdi
    movq %rcx, %rsi
    call l_b_trim_ws
    cmpq %rdx, %rax
    jae Lbri_nextline
    movq %rax, %r8
    movq %rdx, %r9
    movzbl (%r8), %ecx
    cmpl $0x23, %ecx
    je Lbri_nextline
    cmpl $0x3b, %ecx
    je Lbri_nextline
    cmpl $0x5b, %ecx
    jne Lbri_kv
    cmpb $0x5d, -1(%r9)
    jne Lbri_nextline
    leaq 1(%r8), %rdi
    leaq -1(%r9), %rsi
    call l_b_trim_ws
    movq %rax, %rdi
    movq %rdx, %rsi
    subq %rax, %rsi
    movq 8(%rsp), %rdx
    call pm_str_eq_c
    movl %eax, 56(%rsp)
    jmp Lbri_nextline
Lbri_kv:
    cmpl $0, 56(%rsp)
    je Lbri_nextline
    movq %r8, %rcx
Lbri_eq:
    cmpq %r9, %rcx
    jae Lbri_nextline
    cmpb $0x3d, (%rcx)
    je Lbri_eqf
    incq %rcx
    jmp Lbri_eq
Lbri_eqf:
    movq %rcx, 32(%rsp)
    movq %r9, 40(%rsp)
    movq %r8, %rdi
    movq %rcx, %rsi
    call l_b_trim_ws
    movq %rax, %rdi
    movq %rdx, %rsi
    subq %rax, %rsi
    movq 16(%rsp), %rdx
    call pm_str_eq_c
    testl %eax, %eax
    jz Lbri_nextline
    movq 32(%rsp), %rdi
    incq %rdi
    movq 40(%rsp), %rsi
    call l_b_trim_ws
    movq %rdx, %rcx
    subq %rax, %rcx
    cmpq 0(%rsp), %rcx
    jae Lbri_vlong
    movq %rcx, 32(%rsp)
    movq %rbx, %rdi
    movq %rax, %rsi
    movq %rcx, %rdx
    call memcpy@PLT
    movq 32(%rsp), %rcx
    movb $0, (%rbx,%rcx,1)
    movq %rbx, %rdi
    call pm_has_crlf
    movl $1, %r15d
    testl %eax, %eax
    jz Lbri_ret_zf
    movb $0, (%rbx)
    movl $-2, %r15d
    jmp Lbri_ret_zf
Lbri_vlong:
    movl $-1, %r15d
    jmp Lbri_ret_zf
Lbri_nextline:
    movq 24(%rsp), %r13
    incq %r13
    jmp Lbri_line
Lbri_free0:
    xorl %r15d, %r15d
Lbri_ret_zf:
    movq %r12, %rdi
    movq 48(%rsp), %rsi
    call pm_zero_free
    movl %r15d, %eax
    jmp Lbri_out
Lbri_fail:
    xorl %eax, %eax
Lbri_out:
    addq $72, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_b_read_ini_id:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rcx, %r13
    movq %r8, %r14
    movl %edx, %edi
    call pm_sp
    movq %rbx, %rdi
    movq %r12, %rsi
    movq %rax, %rdx
    movq %r13, %rcx
    movq %r14, %r8
    call l_b_read_ini
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_b_aws_path:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movl %esi, %ebx
    movq %rdx, %r12
    movq %rcx, %r13
    call pm_senv
    testq %rax, %rax
    jz Lbap_home
    cmpb $0, (%rax)
    je Lbap_home
    movq %rax, %r14
    movq %rax, %rdi
    call strlen@PLT
    cmpq %r13, %rax
    jae Lbap_long
    movq %r12, %rdi
    movq %r14, %rsi
    leaq 1(%rax), %rdx
    call memcpy@PLT
    movl $1, %eax
    jmp Lbap_ret
Lbap_home:
    movl $CS_HOME, %edi
    call pm_senv
    testq %rax, %rax
    jz Lbap_0
    movq %rax, %r14
    movq %rax, %rdi
    call strlen@PLT
    leaq -32(%r13), %rcx
    cmpq %rcx, %rax
    jae Lbap_long
    movq %r12, %rdi
    movq %r14, %rsi
    movq %rcx, %rdx
    call pm_strcpy_n
    movl %ebx, %edi
    call pm_sp
    movq %r12, %rdi
    movq %rax, %rsi
    movl $30, %edx
    call strncat@PLT
    movl $1, %eax
    jmp Lbap_ret
Lbap_long:
    movl $-1, %eax
    jmp Lbap_ret
Lbap_0:
    xorl %eax, %eax
Lbap_ret:
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_b_extract_arn_region:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq %rdi, %rbx
    movq %rsi, %r12
    movb $0, (%r12)
    testq %rbx, %rbx
    jz Lbar_0
    movl $CS_B_ARN_PFX, %esi
    call pm_sstarts
    testl %eax, %eax
    jz Lbar_0
    movq %rbx, %rdi
    movl $CS_B_BEDROCK_SEG, %esi
    call pm_sstrstr
    testq %rax, %rax
    jz Lbar_0
    leaq 9(%rax), %rcx
    xorl %edx, %edx
Lbar_l:
    cmpq $120, %rdx
    jae Lbar_0
    movzbl (%rcx,%rdx,1), %eax
    testl %eax, %eax
    jz Lbar_0
    cmpl $0x3a, %eax
    je Lbar_hit
    movb %al, (%r12,%rdx,1)
    incq %rdx
    jmp Lbar_l
Lbar_hit:
    testq %rdx, %rdx
    jz Lbar_0
    movb $0, (%r12,%rdx,1)
    movl $1, %eax
    jmp Lbar_ret
Lbar_0:
    movb $0, (%r12)
    xorl %eax, %eax
Lbar_ret:
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_bedrock_parse_std_host
.type pm_bedrock_parse_std_host, @function
.p2align 4
pm_bedrock_parse_std_host:
l_b_parse_std_host:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $264, %rsp
    movq %rsi, %rbx
    movb $0, (%rbx)
    testq %rdi, %rdi
    jz Lbpsh_0
    movl $RS_SCHEME, %esi
    call pm_sstrstr
    testq %rax, %rax
    jz Lbpsh_0
    leaq 3(%rax), %rcx
    movq %rcx, %rdx
Lbpsh_he:
    movzbl (%rdx), %eax
    testl %eax, %eax
    jz Lbpsh_hcopy
    cmpl $0x2f, %eax
    je Lbpsh_hcopy
    cmpl $0x3a, %eax
    je Lbpsh_hcopy
    cmpl $0x3f, %eax
    je Lbpsh_hcopy
    incq %rdx
    jmp Lbpsh_he
Lbpsh_hcopy:
    movq %rdx, %r12
    subq %rcx, %r12
    testq %r12, %r12
    jz Lbpsh_0
    cmpq $255, %r12
    jae Lbpsh_0
    movq %rsp, %rdi
    movq %rcx, %rsi
    movq %r12, %rdx
    call pm_neon_to_lower
    movb $0, (%rsp,%r12,1)
    movq %rsp, %rdi
    movl $CS_B_HOST_FIPS, %esi
    call pm_sstarts
    movl $21, %r13d
    testl %eax, %eax
    jnz Lbpsh_sfx
    movq %rsp, %rdi
    movl $CS_B_HOST_CHK, %esi
    call pm_sstarts
    testl %eax, %eax
    jz Lbpsh_0
    movl $16, %r13d
Lbpsh_sfx:
    movq %rsp, %rdi
    movq %r12, %rsi
    movl $CS_B_HOST_CN, %edx
    call pm_sends
    movl $17, %r14d
    testl %eax, %eax
    jnz Lbpsh_mid
    movq %rsp, %rdi
    movq %r12, %rsi
    movl $CS_B_HOST_SFX, %edx
    call pm_sends
    testl %eax, %eax
    jz Lbpsh_0
    movl $14, %r14d
Lbpsh_mid:
    leaq (%r13,%r14,1), %rax
    cmpq %rax, %r12
    jbe Lbpsh_0
    movq %r12, %r15
    subq %rax, %r15
    cmpq $120, %r15
    jae Lbpsh_0
    movq %rbx, %rdi
    leaq (%rsp,%r13,1), %rsi
    movq %r15, %rdx
    call memcpy@PLT
    movb $0, (%rbx,%r15,1)
    movq %rbx, %rdi
    call pm_cl_is_valid_region
    testl %eax, %eax
    jz Lbpsh_0
    movl $1, %eax
    jmp Lbpsh_ret
Lbpsh_0:
    movb $0, (%rbx)
    xorl %eax, %eax
Lbpsh_ret:
    addq $264, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_b_txt_or_empty:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    subq $8, %rsp
    movq %rdi, %rbx
    movq OFF_MSG_TEXT(%rbx), %rdi
    movq OFF_MSG_TEXT_LEN(%rbx), %rsi
    call l_b_is_blank
    testl %eax, %eax
    jz Lbte_ok
    movl $CS_B_EMPTY_TXT, %edi
    call pm_sp
    movl $7, %edx
    jmp Lbte_ret
Lbte_ok:
    movq OFF_MSG_TEXT(%rbx), %rax
    movq OFF_MSG_TEXT_LEN(%rbx), %rdx
Lbte_ret:
    addq $8, %rsp
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_b_build_body:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $184, %rsp
    movq %rdi, %rbx
    movq %rsi, 160(%rsp)
    movq %rdx, 168(%rsp)
    movq %rcx, 176(%rsp)
    movl %r8d, 152(%rsp)
    movl $0x7b, %esi
    call pm_buf_append_char
    movq %rsp, %rdi
    movl $128, %esi
    call pm_buf_init
    movq %rsp, %rdi
    movq 160(%rsp), %rsi
    movq 168(%rsp), %rdx
    movq 176(%rsp), %rcx
    call pm_collect_sys
    movq 0(%rsp), %rdi
    movq 8(%rsp), %rsi
    call l_b_is_blank
    testl %eax, %eax
    jnz Lbbb_sys_fr
    movq %rbx, %rdi
    movl $CS_B_J_SYS0, %esi
    movq 0(%rsp), %rdx
    movq 8(%rsp), %rcx
    call pm_bkvn
    movq %rbx, %rdi
    movl $CS_B_J_SYS1, %esi
    call pm_bcs
Lbbb_sys_fr:
    movq %rsp, %rdi
    call pm_buf_free
    movq 168(%rsp), %rdi
    movq 176(%rsp), %rsi
    leaq 48(%rsp), %rdx
    call pm_cl_find_img_user
    movq %rax, 56(%rsp)
    movq %rbx, %rdi
    movl $CS_B_J_MSGS0, %esi
    call pm_bcs
    movq $0, 24(%rsp)
    xorl %r12d, %r12d
Lbbb_mloop:
    cmpq 176(%rsp), %r12
    jae Lbbb_mend
    imulq $SZ_PM_MSG, %r12, %r13
    addq 168(%rsp), %r13
    movl OFF_MSG_ROLE(%r13), %eax
    cmpl $1, %eax
    je Lbbb_user
    cmpl $2, %eax
    je Lbbb_asst
    cmpl $3, %eax
    je Lbbb_tr
    incq %r12
    jmp Lbbb_mloop
Lbbb_user:
    movq %rbx, %rdi
    leaq 24(%rsp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $CS_B_J_U0, %esi
    call pm_bcs
    movq %r13, %rdi
    call l_b_txt_or_empty
    movq %rbx, %rdi
    movl $CS_B_J_TXT, %esi
    movq %rdx, %rcx
    movq %rax, %rdx
    call pm_bkvn
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    cmpq 48(%rsp), %r13
    jne Lbbb_u_close
    movq %rbx, %rdi
    movq 56(%rsp), %rsi
    movl $CS_SCR_B_IMG, %edx
    call pm_cl_emit_img
    testl %eax, %eax
    jnz Lbbb_ret
Lbbb_u_close:
    movq %rbx, %rdi
    movl $CS_G_J_ARR_END, %esi
    call pm_bcs
    incq %r12
    jmp Lbbb_mloop
Lbbb_asst:
    movq OFF_MSG_TC_CNT(%r13), %r14
    movq OFF_MSG_TEXT(%r13), %rdi
    movq OFF_MSG_TEXT_LEN(%r13), %rsi
    call l_b_is_blank
    movl %eax, %r15d
    testq %r14, %r14
    jnz Lbbb_a_go
    testl %r15d, %r15d
    jnz Lbbb_a_skip
Lbbb_a_go:
    movq %rbx, %rdi
    leaq 24(%rsp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $CS_B_J_A0, %esi
    call pm_bcs
    movq $0, 32(%rsp)
    testl %r15d, %r15d
    jnz Lbbb_a_tcs
    movq %rbx, %rdi
    leaq 32(%rsp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $CS_B_J_TXT, %esi
    movq OFF_MSG_TEXT(%r13), %rdx
    movq OFF_MSG_TEXT_LEN(%r13), %rcx
    call pm_bkvn
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
Lbbb_a_tcs:
    xorl %r15d, %r15d
Lbbb_a_tcl:
    cmpq %r14, %r15
    jae Lbbb_a_end
    movq %rbx, %rdi
    leaq 32(%rsp), %rsi
    call pm_comma
    movq %r15, %rax
    shlq $5, %rax
    addq OFF_MSG_TCS(%r13), %rax
    movq %rax, 40(%rsp)
    movq OFF_TC_ID(%rax), %rdi
    leaq 80(%rsp), %rsi
    call pm_cl_san_tcid
    leaq 80(%rsp), %rax
    movq %rax, 64(%rsp)
    movq 40(%rsp), %rcx
    movq OFF_TC_NAME(%rcx), %rax
    movq %rax, 72(%rsp)
    movq %rbx, %rdi
    movl $CS_SCR_B_TU, %esi
    leaq 64(%rsp), %rdx
    call pm_jemit
    movq 40(%rsp), %rcx
    movq %rbx, %rdi
    movq OFF_TC_ARGS(%rcx), %rsi
    movq OFF_TC_ARGS_LEN(%rcx), %rdx
    call pm_append_raw_json
    movq %rbx, %rdi
    movl $CS_G_J_CC, %esi
    call pm_bcs
    incq %r15
    jmp Lbbb_a_tcl
Lbbb_a_end:
    movq %rbx, %rdi
    movl $CS_G_J_ARR_END, %esi
    call pm_bcs
Lbbb_a_skip:
    incq %r12
    jmp Lbbb_mloop
Lbbb_tr:
    movq %rbx, %rdi
    leaq 24(%rsp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $CS_B_J_U0, %esi
    call pm_bcs
    movq $0, 32(%rsp)
Lbbb_trl:
    cmpq 176(%rsp), %r12
    jae Lbbb_tre
    imulq $SZ_PM_MSG, %r12, %r13
    addq 168(%rsp), %r13
    cmpl $3, OFF_MSG_ROLE(%r13)
    jne Lbbb_tre
    movq %rbx, %rdi
    leaq 32(%rsp), %rsi
    call pm_comma
    movq OFF_MSG_TCID(%r13), %rdi
    leaq 80(%rsp), %rsi
    call pm_cl_san_tcid
    movq %rbx, %rdi
    movl $CS_B_J_TR0, %esi
    leaq 80(%rsp), %rdx
    call pm_bkv
    movq %r13, %rdi
    call l_b_txt_or_empty
    movq %rbx, %rdi
    movl $CS_B_J_TR_C, %esi
    movq %rdx, %rcx
    movq %rax, %rdx
    call pm_bkvn
    movl $CS_B_J_TR_OK, %esi
    movl $CS_B_J_TR_ER, %eax
    cmpb $0, OFF_MSG_IS_ERR(%r13)
    cmovnel %eax, %esi
    movq %rbx, %rdi
    call pm_bcs
    incq %r12
    jmp Lbbb_trl
Lbbb_tre:
    movq %rbx, %rdi
    movl $CS_G_J_ARR_END, %esi
    call pm_bcs
    jmp Lbbb_mloop
Lbbb_mend:
    movq %rbx, %rdi
    movl $0x5d, %esi
    call pm_buf_append_char
    movq %rbx, %rdi
    movl $CS_B_J_INF, %esi
    call pm_bcs
    movq %rbx, %rdi
    movl 152(%rsp), %esi
    call pm_buf_append_u64
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    movq %rbx, %rdi
    movq 160(%rsp), %rsi
    movl $TOOL_FMT_BEDROCK, %edx
    call pm_emit_tools_json
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    xorl %eax, %eax
Lbbb_ret:
    addq $184, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_b_handle_event:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $24, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rcx, %r14
    movq 0(%r12), %rdi
    movq 8(%r12), %rsi
    movl $CS_B_V_EXCEP, %edx
    call pm_seq
    testl %eax, %eax
    jnz Lbhe_is_err
    movq 0(%r12), %rdi
    movq 8(%r12), %rsi
    movl $CS_B_V_ERROR, %edx
    call pm_seq
    testl %eax, %eax
    jz Lbhe_ev_parse
Lbhe_is_err:
    movl $1, OFF_CS_HASERR(%rbx)
    leaq OFF_CS_ERR(%rbx), %rdi
    call pm_buf_clear
    movq 32(%r12), %rsi
    movq 40(%r12), %rdx
    testq %rdx, %rdx
    jnz Lbhe_err_pfx
    movq 48(%r12), %rsi
    movq 56(%r12), %rdx
Lbhe_err_pfx:
    testq %rdx, %rdx
    jz Lbhe_err_body
    leaq OFF_CS_ERR(%rbx), %rdi
    call pm_buf_append
Lbhe_err_body:
    movq $0, 0(%rsp)
    movq $0, 8(%rsp)
    testq %r14, %r14
    jz Lbhe_err_hdr_msg
    movq %rbx, %rdi
    movq %r13, %rsi
    movq %r14, %rdx
    call pm_cl_parse_json
    testq %rax, %rax
    jz Lbhe_err_hdr_msg
    movq %rax, %r15
    cmpl $5, OFF_JVAL_TYPE(%r15)
    jne Lbhe_err_hdr_msg
    movq %r15, %rdi
    movl $CS_K_MESSAGE, %esi
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    jnz Lbhe_err_app_msg
    movq %r15, %rdi
    movl $CS_B_K_MSG_CAP, %esi
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    jnz Lbhe_err_app_msg
Lbhe_err_hdr_msg:
    movq 64(%r12), %rax
    movq 72(%r12), %rdx
    movq %rax, 0(%rsp)
    movq %rdx, 8(%rsp)
Lbhe_err_app_msg:
    movq 0(%rsp), %r13
    movq 8(%rsp), %r14
    testq %r14, %r14
    jz Lbhe_err_fb
    cmpq $0, (OFF_CS_ERR + OFF_BUF_LEN)(%rbx)
    je Lbhe_err_nocol
    leaq OFF_CS_ERR(%rbx), %rdi
    movl $CS_COLSP, %esi
    call pm_bcs
Lbhe_err_nocol:
    leaq OFF_CS_ERR(%rbx), %rdi
    movq %r13, %rsi
    movq %r14, %rdx
    call pm_buf_append
    jmp Lbhe_done
Lbhe_err_fb:
    cmpq $0, (OFF_CS_ERR + OFF_BUF_LEN)(%rbx)
    jne Lbhe_done
    leaq OFF_CS_ERR(%rbx), %rdi
    movl $CS_B_V_ERROR, %esi
    call pm_bcs
    jmp Lbhe_done
Lbhe_ev_parse:
    testq %r14, %r14
    jz Lbhe_done
    movq %rbx, %rdi
    movq %r13, %rsi
    movq %r14, %rdx
    call pm_cl_parse_json
    movq %rax, %r15
    testq %r15, %r15
    jnz Lbhe_ev_obj
    movq %rbx, %rdi
    movl $CS_ERR_BADJSON, %esi
    call pm_cl_set_err_id
    jmp Lbhe_done
Lbhe_ev_obj:
    cmpl $5, OFF_JVAL_TYPE(%r15)
    jne Lbhe_done
    movq 16(%r12), %rdi
    movq 24(%r12), %rsi
    movl $CS_B_EV_TBL, %edx
    call pm_str_table_match
    testl %eax, %eax
    jz Lbhe_cbs
    cmpl $1, %eax
    je Lbhe_cbd
    cmpl $2, %eax
    je Lbhe_mstop
    cmpl $3, %eax
    je Lbhe_meta
    jmp Lbhe_done
Lbhe_cbs:
    movq %r15, %rdi
    movl $CS_B_K_START, %esi
    call pm_jog
    testq %rax, %rax
    jz Lbhe_done
    movq %rax, %rdi
    movl $CS_B_K_TUSE, %esi
    call pm_jog
    movq %rax, %r13
    testq %r13, %r13
    jz Lbhe_done
    movq %rbx, %rdi
    movl OFF_CS_TCCNT(%rbx), %esi
    call pm_cl_slot_get
    movq %rax, %r14
    testq %r14, %r14
    jz Lbhe_done
    movq %r15, %rdi
    movl $CS_B_K_CBIDX, %esi
    call pm_jgn_i64
    movq %rax, OFF_CTC_BIDX(%r14)
    movq %r13, %rdi
    movl $CS_B_K_TUID, %esi
    leaq OFF_CTC_ID(%r14), %rdx
    xorl %ecx, %ecx
    call pm_jgs_to_buf
    movq %r13, %rdi
    movl $CS_K_NAME, %esi
    leaq OFF_CTC_NAME(%r14), %rdx
    xorl %ecx, %ecx
    call pm_jgs_to_buf
    jmp Lbhe_done
Lbhe_cbd:
    movq %r15, %rdi
    movl $CS_K_DELTA, %esi
    call pm_jog
    movq %rax, %r13
    testq %r13, %r13
    jz Lbhe_done
    movq %r13, %rdi
    movl $CS_K_TEXT, %esi
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lbhe_cbd_tu
    movq %rbx, %rdi
    movq 0(%rsp), %rsi
    movq 8(%rsp), %rdx
    call pm_cl_emit_text
    jmp Lbhe_done
Lbhe_cbd_tu:
    movq %r13, %rdi
    movl $CS_B_K_TUSE, %esi
    call pm_jog
    movq %rax, %r14
    testq %r14, %r14
    jz Lbhe_done
    movq %r15, %rdi
    movl $CS_B_K_CBIDX, %esi
    call pm_jgn_i64
    movq %rbx, %rdi
    movq %rax, %rsi
    call pm_cl_slot_find_bidx
    testq %rax, %rax
    jz Lbhe_done
    leaq OFF_CTC_ARGS(%rax), %rdx
    movq %r14, %rdi
    movl $CS_B_K_INPUT, %esi
    xorl %ecx, %ecx
    call pm_jgs_to_buf
    jmp Lbhe_done
Lbhe_mstop:
    movq %r15, %rdi
    movl $CS_B_K_SRSN, %esi
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lbhe_done
    movl $1, OFF_CS_GOTFIN(%rbx)
    movq 0(%rsp), %r13
    movq 8(%rsp), %r14
    movq %r13, %rdi
    movq %r14, %rsi
    movl $CS_B_SR_TBL, %edx
    call pm_str_table_match
    testl %eax, %eax
    js Lbhe_sr_err
    xorl %ecx, %ecx
    movl $1, %edx
    cmpl $2, %eax
    cmovel %edx, %ecx
    movl $2, %edx
    cmoval %edx, %ecx
    movl %ecx, OFF_CS_STOP(%rbx)
    jmp Lbhe_done
Lbhe_sr_err:
    movl $3, OFF_CS_STOP(%rbx)
    movq %rbx, %rdi
    movl $CS_G_ERR_STOP, %esi
    call pm_cl_set_err_id
    leaq OFF_CS_ERR(%rbx), %rdi
    movq %r13, %rsi
    movq %r14, %rdx
    call pm_buf_append
    jmp Lbhe_done
Lbhe_meta:
    movq %r15, %rdi
    movl $CS_K_USAGE, %esi
    call pm_jog
    testq %rax, %rax
    jz Lbhe_done
    movq %rax, %rdi
    movl $CS_B_USG_KEYS, %esi
    leaq OFF_CS_USAGE(%rbx), %rdx
    call pm_jgn_u64_tbl
Lbhe_done:
    addq $24, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_b_on_bytes:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $136, %rsp
    movq %rdi, %r12
    movq %rsi, %r13
    movq %rdx, %rbx
    movq OFF_CS_SIG(%rbx), %rax
    testq %rax, %rax
    jz Lbob_noab
    cmpb $0, (%rax)
    jne Lbob_ab
Lbob_noab:
    testq %r13, %r13
    jz Lbob_ok
    cmpq $0x400000, (OFF_CS_RAW + OFF_BUF_LEN)(%rbx)
    jae Lbob_app_p
    leaq OFF_CS_RAW(%rbx), %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    call pm_buf_append
Lbob_app_p:
    leaq OFF_CS_SSE(%rbx), %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    call pm_buf_append
Lbob_frame_loop:
    movq (OFF_CS_SSE + OFF_BUF_DATA)(%rbx), %r12
    movq (OFF_CS_SSE + OFF_BUF_LEN)(%rbx), %r13
    cmpq $12, %r13
    jb Lbob_ok
    movl 0(%r12), %r14d
    bswapl %r14d
    movl 4(%r12), %r15d
    bswapl %r15d
    movl 8(%r12), %eax
    bswapl %eax
    movl %eax, 96(%rsp)
    cmpl $16, %r14d
    jb Lbob_bad_pre
    cmpl $0x1000000, %r14d
    ja Lbob_bad_pre
    movl %r14d, %eax
    subl $16, %eax
    cmpl %eax, %r15d
    ja Lbob_bad_pre
    xorl %edi, %edi
    movq %r12, %rsi
    movl $8, %edx
    call crc32@PLT
    cmpl 96(%rsp), %eax
    jne Lbob_bad_pre
    movl %r14d, %eax
    cmpq %rax, %r13
    jb Lbob_ok
    movl %r14d, %edx
    subl $4, %edx
    movl (%r12,%rdx,1), %eax
    bswapl %eax
    movl %eax, 96(%rsp)
    xorl %edi, %edi
    movq %r12, %rsi
    call crc32@PLT
    cmpl 96(%rsp), %eax
    jne Lbob_crc_err
    movq %rsp, %rdi
    movl $80, %esi
    call pm_zero
    movl $CS_B_HTYPE_LEN, %edi
    call pm_sp
    movq %rax, 104(%rsp)
    leaq 12(%r12), %rcx
    movl %r15d, %eax
    leaq (%rcx,%rax,1), %rdx
    movq %rdx, 112(%rsp)
Lbob_hdrs:
    cmpq %rdx, %rcx
    jae Lbob_hdrs_done
    movzbl (%rcx), %eax
    incq %rcx
    movq %rcx, %r8
    movq %rax, %r9
    addq %rax, %rcx
    cmpq %rdx, %rcx
    jae Lbob_crc_err
    movzbl (%rcx), %eax
    incq %rcx
    cmpl $10, %eax
    jae Lbob_crc_err
    movq 104(%rsp), %r10
    movzbl (%r10,%rax,1), %r11d
    cmpl $254, %r11d
    jae Lbob_ht_len
    addq %r11, %rcx
    cmpq %rdx, %rcx
    ja Lbob_crc_err
    jmp Lbob_hdrs
Lbob_ht_len:
    leaq 2(%rcx), %rax
    cmpq %rdx, %rax
    ja Lbob_crc_err
    movzbl 0(%rcx), %eax
    shll $8, %eax
    movzbl 1(%rcx), %r10d
    orl %r10d, %eax
    addq $2, %rcx
    movq %rcx, %r10
    addq %rax, %rcx
    cmpq %rdx, %rcx
    ja Lbob_crc_err
    cmpl $254, %r11d
    jne Lbob_hdrs
    movq %r10, 80(%rsp)
    movq %rax, 88(%rsp)
    movq %rcx, 120(%rsp)
    movq %r8, %rdi
    movq %r9, %rsi
    movl $CS_B_HDR_TBL, %edx
    call pm_str_table_match
    movq 120(%rsp), %rcx
    movq 112(%rsp), %rdx
    testl %eax, %eax
    js Lbob_hdrs
    shll $4, %eax
    movq 80(%rsp), %r8
    movq 88(%rsp), %r9
    movq %r8, (%rsp,%rax,1)
    movq %r9, 8(%rsp,%rax,1)
    jmp Lbob_hdrs
Lbob_hdrs_done:
    incl OFF_CS_EVCNT(%rbx)
    movl %r15d, %eax
    leaq 12(%r12,%rax,1), %rdx
    movl %r14d, %ecx
    subl $16, %ecx
    subl %r15d, %ecx
    movq %rbx, %rdi
    movq %rsp, %rsi
    call l_b_handle_event
    movq (OFF_CS_SSE + OFF_BUF_DATA)(%rbx), %r12
    movq (OFF_CS_SSE + OFF_BUF_LEN)(%rbx), %r13
    movl %r14d, %eax
    subq %rax, %r13
    jz Lbob_zlen
    movq %r12, %rdi
    leaq (%r12,%rax,1), %rsi
    movq %r13, %rdx
    call memmove@PLT
Lbob_zlen:
    movq %r13, (OFF_CS_SSE + OFF_BUF_LEN)(%rbx)
    movq OFF_CS_SIG(%rbx), %rax
    testq %rax, %rax
    jz Lbob_frame_loop
    cmpb $0, (%rax)
    je Lbob_frame_loop
    jmp Lbob_ab
Lbob_bad_pre:
    cmpl $0, OFF_CS_EVCNT(%rbx)
    jne Lbob_crc_err
    cmpb $0x7b, (%r12)
    je Lbob_ok
Lbob_crc_err:
    movq %rbx, %rdi
    movl $CS_B_ERR_CRC, %esi
    call pm_cl_set_err_id
Lbob_ab:
    movl $1, %eax
    jmp Lbob_ret
Lbob_ok:
    xorl %eax, %eax
Lbob_ret:
    addq $136, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_b_load_creds:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movl %ecx, %edi
    call pm_sp
    movq %rax, %r14
    xorl %r15d, %r15d
Lblc_l:
    movzwl (%r14,%r15,2), %esi
    cmpq $2, %r15
    je Lblc_st
    movq %r15, %rax
    shlq $9, %rax
    leaq F_AK(%rbx,%rax,1), %rdx
    movl $512, %ecx
    jmp Lblc_go
Lblc_st:
    movq F_STOK_PTR(%rbx), %rdx
    movl $B_KEY_CAP, %ecx
Lblc_go:
    movq %r12, %rdi
    testq %r13, %r13
    jnz Lblc_ini
    call pm_cl_get_env_id
    jmp Lblc_chk
Lblc_ini:
    movq %rcx, %r8
    movq %rdx, %rcx
    movl %esi, %edx
    movq %r13, %rsi
    call l_b_read_ini_id
Lblc_chk:
    testl %eax, %eax
    js Lblc_ret
    jnz Lblc_nx
    cmpq $2, %r15
    jb Lblc_ret
Lblc_nx:
    incq %r15
    cmpq $3, %r15
    jb Lblc_l
    movl $1, %eax
Lblc_ret:
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_b_sign_sigv4:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $600, %rsp
    movq %rdi, 0(%rsp)
    movq %rsi, 8(%rsp)
    movq %rdx, 16(%rsp)
    movq %rcx, 24(%rsp)
    movq %r8, 32(%rsp)
    movq %r9, 40(%rsp)
    xorl %edi, %edi
    call time@PLT
    movq %rax, 48(%rsp)
    leaq 48(%rsp), %rdi
    leaq 56(%rsp), %rsi
    call gmtime_r@PLT
    movl $CS_B_AMZDATE_FMT, %edi
    call pm_sp
    movq %rax, %rbx
    movl 76(%rsp), %ecx
    addl $1900, %ecx
    movl 72(%rsp), %r8d
    incl %r8d
    movl 68(%rsp), %r9d
    movl 64(%rsp), %r10d
    movl 60(%rsp), %r11d
    movl 56(%rsp), %eax
    leaq 112(%rsp), %rdi
    subq $32, %rsp
    movq %r10, 0(%rsp)
    movq %r11, 8(%rsp)
    movq %rax, 16(%rsp)
    movl $24, %esi
    movq %rbx, %rdx
    xorl %eax, %eax
    call snprintf@PLT
    addq $32, %rsp
    movq 112(%rsp), %rax
    movq %rax, 136(%rsp)
    movb $0, 144(%rsp)
    movq 16(%rsp), %rdi
    movq 24(%rsp), %rsi
    leaq 152(%rsp), %rdx
    call l_b_sha256_hex
    leaq 224(%rsp), %rdi
    movl $512, %esi
    call pm_buf_init
    leaq 536(%rsp), %r12
    movq 8(%rsp), %rax
    movq %rax, 0(%r12)
    movq 0(%rsp), %rax
    movq %rax, 8(%r12)
    leaq 152(%rsp), %rax
    movq %rax, 16(%r12)
    leaq 112(%rsp), %rax
    movq %rax, 24(%r12)
    leaq 224(%rsp), %rdi
    movl $CS_SCR_B_CREQ0, %esi
    movq %r12, %rdx
    call pm_jemit
    movq 24(%rbp), %r13
    xorl %r14d, %r14d
    testq %r13, %r13
    jz Lbsig_notok1
    cmpb $0, (%r13)
    je Lbsig_notok1
    movl $1, %r14d
    leaq 224(%rsp), %rdi
    movl $CS_B_SIG_H3, %esi
    movq %r13, %rdx
    call pm_bcs_cstr
Lbsig_notok1:
    movl $CS_B_SIG_SH, %r15d
    movl $CS_B_SIG_SH_TOK, %eax
    testl %r14d, %r14d
    cmovnel %eax, %r15d
    movq %r15, 0(%r12)
    leaq 152(%rsp), %rax
    movq %rax, 8(%r12)
    leaq 224(%rsp), %rdi
    movl $CS_SCR_B_CREQ1, %esi
    movq %r12, %rdx
    call pm_jemit
    movq 224(%rsp), %rdi
    movq 232(%rsp), %rsi
    leaq 248(%rsp), %rdx
    call l_b_sha256_hex
    leaq 224(%rsp), %rdi
    call pm_buf_zero_free
    leaq 224(%rsp), %rdi
    movl $256, %esi
    call pm_buf_init
    leaq 136(%rsp), %rax
    movq %rax, 0(%r12)
    movq 32(%rsp), %rax
    movq %rax, 8(%r12)
    leaq 224(%rsp), %rdi
    movl $CS_SCR_B_SCOPE, %esi
    movq %r12, %rdx
    call pm_jemit
    leaq 320(%rsp), %rdi
    movl $2, %esi
    movl $256, %edx
    call pm_buf_init_n
    leaq 112(%rsp), %rax
    movq %rax, 0(%r12)
    movq 224(%rsp), %rax
    movq 232(%rsp), %rdx
    movq %rax, 8(%r12)
    movq %rdx, 16(%r12)
    leaq 248(%rsp), %rax
    movq %rax, 24(%r12)
    leaq 320(%rsp), %rdi
    movl $CS_SCR_B_STS, %esi
    movq %r12, %rdx
    call pm_jemit
    leaq 344(%rsp), %rdi
    movl $CS_B_SIG_AWS4, %esi
    movq 16(%rbp), %rdx
    call pm_bcs_cstr
    movq 344(%rsp), %rdi
    movq 352(%rsp), %rsi
    leaq 136(%rsp), %rdx
    movl $8, %ecx
    leaq 368(%rsp), %r8
    call l_hmac_sha256
    leaq 344(%rsp), %rdi
    call pm_buf_zero_free
    movq 32(%rsp), %rbx
    movq %rbx, %rdi
    call strlen@PLT
    leaq 368(%rsp), %rdi
    movq %rbx, %rsi
    movq %rax, %rdx
    leaq 400(%rsp), %rcx
    call l_b_hmac32
    movl $CS_B_SIG_SVC, %edi
    call pm_sp
    leaq 400(%rsp), %rdi
    movq %rax, %rsi
    movl $7, %edx
    leaq 368(%rsp), %rcx
    call l_b_hmac32
    movl $CS_B_SIG_REQ, %edi
    call pm_sp
    leaq 368(%rsp), %rdi
    movq %rax, %rsi
    movl $12, %edx
    leaq 400(%rsp), %rcx
    call l_b_hmac32
    leaq 400(%rsp), %rdi
    movq 320(%rsp), %rsi
    movq 328(%rsp), %rdx
    leaq 432(%rsp), %rcx
    call l_b_hmac32
    leaq 368(%rsp), %rdi
    movl $64, %esi
    call pm_zero
    leaq 320(%rsp), %rdi
    call pm_buf_free
    leaq 432(%rsp), %rdi
    leaq 464(%rsp), %rsi
    call l_b_hex32
    movq 32(%rbp), %rdi
    movl $CS_B_HDR_DATE, %esi
    leaq 112(%rsp), %rdx
    call pm_bcs_cstr
    movq 40(%rbp), %rdi
    movl $CS_B_HDR_SHA, %esi
    leaq 152(%rsp), %rdx
    call pm_bcs_cstr
    testl %r14d, %r14d
    jz Lbsig_auth
    movq 48(%rbp), %rdi
    movl $CS_B_HDR_TOK, %esi
    movq %r13, %rdx
    call pm_bcs_cstr
Lbsig_auth:
    movq 40(%rsp), %rax
    movq %rax, 0(%r12)
    movq 224(%rsp), %rax
    movq 232(%rsp), %rdx
    movq %rax, 8(%r12)
    movq %rdx, 16(%r12)
    movq %r15, 24(%r12)
    leaq 464(%rsp), %rax
    movq %rax, 32(%r12)
    movq 56(%rbp), %rdi
    movl $CS_SCR_B_AUTH, %esi
    movq %r12, %rdx
    call pm_jemit
    leaq 224(%rsp), %rdi
    call pm_buf_free
    addq $600, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_bedrock_stream
.type pm_bedrock_stream, @function
.p2align 4
pm_bedrock_stream:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $F_TOTAL, %rsp
    movq %rdi, %rbx
    movq %rsi, F_MSGS(%rsp)
    movq %rdx, F_MSG_CNT(%rsp)
    movq %rcx, F_SIG(%rsp)
    movq %r8, F_ONDELTA(%rsp)
    movq %r9, F_DCTX(%rsp)
    movq 16(%rbp), %rax
    movq %rax, F_CFG(%rsp)
    call pm_str_ensure
    movq %rbx, %rdi
    movq F_SIG(%rsp), %rsi
    call pm_cl_abort_if
    testl %eax, %eax
    jnz Lbs_exit
Lbs_noab0:
    movq F_CFG(%rsp), %rdi
    movl $CS_B_DEF_MOD, %esi
    call pm_cl_resolve_model
    movq %rax, F_MODEL(%rsp)
    movl %edx, F_MAXTOK(%rsp)
    movl $1, %edi
    movl $B_KEY_CAP, %esi
    call calloc@PLT
    movq %rax, %r12
    testq %r12, %r12
    jz Lbs_exit
    movl $1, %edi
    movl $B_KEY_CAP, %esi
    call calloc@PLT
    movq %rax, F_STOK_PTR(%rsp)
    testq %rax, %rax
    jz Lbs_clean_key
    movb $0, F_REGION(%rsp)
    movb $0, F_URL_REG(%rsp)
    movb $0, F_PROF(%rsp)
    movb $0, F_AK(%rsp)
    movb $0, F_SK(%rsp)
    movq $0, F_AUTH_MODE(%rsp)
    movl $0, F_STD_URL(%rsp)
    movl $CS_B_PROV, %edi
    call pm_sp
    movq %rax, %r13
    movq %r13, %rdi
    movl $CS_B_ENV_PROF, %esi
    leaq F_PROF(%rsp), %rdx
    movl $256, %ecx
    call pm_cl_get_env_id
    testl %eax, %eax
    js Lbs_cfg_err
    xorl %edi, %edi
    movq F_CFG(%rsp), %rax
    testq %rax, %rax
    jz Lbs_chk_std_url
    movq OFF_PCFG_URL(%rax), %rdi
Lbs_chk_std_url:
    leaq F_URL_REG(%rsp), %rsi
    call l_b_parse_std_host
    movl %eax, F_STD_URL(%rsp)
    movq F_MODEL(%rsp), %rdi
    leaq F_REGION(%rsp), %rsi
    call l_b_extract_arn_region
    testl %eax, %eax
    jnz Lbs_reg_exp
    movq %r13, %rdi
    movl $CS_B_ENV_REG, %esi
    leaq F_REGION(%rsp), %rdx
    movl $128, %ecx
    call pm_cl_get_env_id
    testl %eax, %eax
    jg Lbs_reg_exp
    jl Lbs_cfg_err
    movq %r13, %rdi
    movl $CS_B_ENV_DREG, %esi
    leaq F_REGION(%rsp), %rdx
    movl $128, %ecx
    call pm_cl_get_env_id
    testl %eax, %eax
    jg Lbs_reg_exp
    jl Lbs_cfg_err
    movl $CS_B_ENV_CFGFILE, %edi
    movl $CS_B_AWS_CFG, %esi
    leaq F_TMP(%rsp), %rdx
    movl $384, %ecx
    call l_b_aws_path
    testl %eax, %eax
    jl Lbs_cfg_err
    jz Lbs_reg_url
    cmpb $0, F_PROF(%rsp)
    je Lbs_cfg_defp
    leaq F_PROF(%rsp), %rdi
    movl $CS_B_DEF_PROF, %esi
    call pm_scmp
    testl %eax, %eax
    jz Lbs_cfg_defp
    leaq F_URL_BUF(%rsp), %rdi
    movl $96, %esi
    call pm_buf_init
    leaq F_URL_BUF(%rsp), %rdi
    movl $CS_B_PROF_PFX, %esi
    leaq F_PROF(%rsp), %rdx
    call pm_bcs_cstr
    leaq F_TMP(%rsp), %rdi
    movq (F_URL_BUF + OFF_BUF_DATA)(%rsp), %rsi
    movl $CS_B_INI_REG, %edx
    leaq F_REGION(%rsp), %rcx
    movl $128, %r8d
    call l_b_read_ini_id
    movl %eax, %r15d
    leaq F_URL_BUF(%rsp), %rdi
    call pm_buf_free
    testl %r15d, %r15d
    jg Lbs_reg_exp
    jl Lbs_cfg_err_r15
    jmp Lbs_reg_url
Lbs_cfg_defp:
    movl $CS_B_DEF_PROF, %edi
    call pm_sp
    leaq F_TMP(%rsp), %rdi
    movq %rax, %rsi
    movl $CS_B_INI_REG, %edx
    leaq F_REGION(%rsp), %rcx
    movl $128, %r8d
    call l_b_read_ini_id
    testl %eax, %eax
    jg Lbs_reg_exp
    jl Lbs_cfg_err
Lbs_reg_url:
    cmpb $0, F_URL_REG(%rsp)
    je Lbs_reg_def
    leaq F_URL_REG(%rsp), %rsi
    jmp Lbs_reg_cpy
Lbs_reg_def:
    movl $CS_B_DEF_REG, %edi
    call pm_sp
    movq %rax, %rsi
Lbs_reg_cpy:
    leaq F_REGION(%rsp), %rdi
    movl $127, %edx
    call pm_strcpy_n
    jmp Lbs_reg_done
Lbs_reg_exp:
    movl $1, F_REG_EXP(%rsp)
Lbs_reg_done:
    leaq F_REGION(%rsp), %rdi
    call pm_cl_is_valid_region
    testl %eax, %eax
    jnz Lbs_reg_ok
    movl $CS_ERR_BADREG, %esi
    jmp Lbs_err_id
Lbs_cfg_err_r15:
    movl %r15d, %eax
Lbs_cfg_err:
    movl %eax, %edi
    call pm_cl_err_cfg_id
    movl %eax, %esi
Lbs_err_id:
    movq %rbx, %rdi
    call pm_cl_make_err_id
    jmp Lbs_clean_key
Lbs_reg_ok:
    movl $CS_B_ENV_SKIP, %edi
    call pm_sp
    movq %r13, %rdi
    movq %rax, %rsi
    leaq F_TMP(%rsp), %rdx
    movl $16, %ecx
    call pm_auth_get_env
    testl %eax, %eax
    jz Lbs_chk_bearer
    cmpb $0x31, F_TMP(%rsp)
    jne Lbs_chk_bearer
    movl $3, F_AUTH_MODE(%rsp)
    jmp Lbs_build_url
Lbs_chk_bearer:
    movq F_CFG(%rsp), %rdi
    movl $CS_B_ENV_BEARER, %esi
    movq %r12, %rdx
    movl $B_KEY_CAP, %ecx
    call pm_cl_resolve_key
    testl %eax, %eax
    jg Lbs_use_bearer
    jl Lbs_cfg_err
    movq %r13, %rdi
    movl $CS_B_ENV_BEARER, %esi
    movq %r12, %rdx
    movl $B_KEY_CAP, %ecx
    call pm_cl_get_env_id
    testl %eax, %eax
    jl Lbs_cfg_err
    jz Lbs_chk_sigv4
Lbs_use_bearer:
    movl $1, F_AUTH_MODE(%rsp)
    jmp Lbs_build_url
Lbs_chk_sigv4:
    cmpb $0, F_PROF(%rsp)
    jne Lbs_try_prof
    movq %rsp, %rdi
    movq %r13, %rsi
    xorl %edx, %edx
    movl $CS_B_SIGV4_ENV, %ecx
    call l_b_load_creds
    testl %eax, %eax
    jl Lbs_cfg_err
    jz Lbs_try_prof
    movl $2, F_AUTH_MODE(%rsp)
    jmp Lbs_build_url
Lbs_try_prof:
    movl $CS_B_ENV_CFILE, %edi
    movl $CS_B_AWS_CREDS, %esi
    leaq F_TMP(%rsp), %rdx
    movl $384, %ecx
    call l_b_aws_path
    testl %eax, %eax
    jl Lbs_cfg_err
    jz Lbs_no_creds
    cmpb $0, F_PROF(%rsp)
    jne Lbs_prof_hasname
    movl $CS_B_DEF_PROF, %edi
    call pm_sp
    leaq F_PROF(%rsp), %rdi
    movq %rax, %rsi
    movl $255, %edx
    call pm_strcpy_n
Lbs_prof_hasname:
    movq %rsp, %rdi
    leaq F_TMP(%rsp), %rsi
    leaq F_PROF(%rsp), %rdx
    movl $CS_B_SIGV4_INI, %ecx
    call l_b_load_creds
    testl %eax, %eax
    jl Lbs_cfg_err
    jz Lbs_no_creds
    movl $2, F_AUTH_MODE(%rsp)
    jmp Lbs_build_url
Lbs_no_creds:
    movl $CS_B_ERR_CREDS, %esi
    jmp Lbs_err_id
Lbs_build_url:
    leaq F_URL_BUF(%rsp), %rdi
    movl $4, %esi
    movl $256, %edx
    call pm_buf_init_n
    xorl %r13d, %r13d
    movq F_CFG(%rsp), %rax
    testq %rax, %rax
    jz Lbs_url_def
    movq OFF_PCFG_URL(%rax), %rax
    testq %rax, %rax
    jz Lbs_url_def
    cmpb $0, (%rax)
    je Lbs_url_def
    movq %rax, %r13
    cmpl $0, F_STD_URL(%rsp)
    je Lbs_url_use_cust
    cmpl $0, F_REG_EXP(%rsp)
    je Lbs_url_use_cust
    leaq F_URL_REG(%rsp), %rdi
    leaq F_REGION(%rsp), %rsi
    call strcmp@PLT
    testl %eax, %eax
    jz Lbs_url_use_cust
Lbs_url_def:
    leaq F_URL_BUF(%rsp), %rdi
    movl $CS_B_HOST_PFX, %esi
    leaq F_REGION(%rsp), %rdx
    call pm_bcs_cstr
    leaq F_URL_BUF(%rsp), %rdi
    movl $CS_B_HOST_SFX, %esi
    call pm_bcs
    jmp Lbs_url_parse_host
Lbs_url_use_cust:
    leaq F_URL_BUF(%rsp), %rdi
    movq %r13, %rsi
    call pm_buf_append_cstr
    leaq F_URL_BUF(%rsp), %rdi
    call pm_buf_strip_slash
Lbs_url_parse_host:
    movq (F_URL_BUF + OFF_BUF_DATA)(%rsp), %rdi
    movl $RS_SCHEME, %esi
    call pm_sstrstr
    movq (F_URL_BUF + OFF_BUF_DATA)(%rsp), %rcx
    testq %rax, %rax
    jz Lbs_host_s
    leaq 3(%rax), %rcx
Lbs_host_s:
    movq %rcx, %rdx
Lbs_host_e:
    movzbl (%rdx), %eax
    testl %eax, %eax
    jz Lbs_host_copy
    cmpl $0x2f, %eax
    je Lbs_host_copy
    incq %rdx
    jmp Lbs_host_e
Lbs_host_copy:
    movq %rdx, F_PATH_PTR(%rsp)
    leaq F_HOST_BUF(%rsp), %rdi
    movq %rcx, %rsi
    subq %rcx, %rdx
    call pm_buf_append
    movq (F_HOST_BUF + OFF_BUF_DATA)(%rsp), %rdi
    movq %rdi, %rsi
    movq (F_HOST_BUF + OFF_BUF_LEN)(%rsp), %rdx
    call pm_neon_to_lower
    movq F_PATH_PTR(%rsp), %rsi
    cmpb $0, (%rsi)
    je Lbs_enc_mod
    leaq F_CURE_BUF(%rsp), %rdi
    call pm_buf_append_cstr
Lbs_enc_mod:
    leaq F_URL_BUF(%rsp), %rdi
    movl $CS_B_P_MODEL, %esi
    call pm_bcs
    leaq F_CURE_BUF(%rsp), %rdi
    movl $CS_B_P_MODEL, %esi
    call pm_bcs
    leaq F_H_DATE(%rsp), %rdi
    movl $128, %esi
    call pm_buf_init
    movq F_MODEL(%rsp), %rdi
    call strlen@PLT
    leaq F_H_DATE(%rsp), %rdi
    movq F_MODEL(%rsp), %rsi
    movq %rax, %rdx
    call pm_cl_urlencode
    leaq F_URL_BUF(%rsp), %rdi
    movq (F_H_DATE + OFF_BUF_DATA)(%rsp), %rsi
    movq (F_H_DATE + OFF_BUF_LEN)(%rsp), %rdx
    call pm_buf_append
    leaq F_CURE_BUF(%rsp), %rdi
    movq (F_H_DATE + OFF_BUF_DATA)(%rsp), %rsi
    movq (F_H_DATE + OFF_BUF_LEN)(%rsp), %rdx
    call pm_cl_urlencode
    leaq F_H_DATE(%rsp), %rdi
    call pm_buf_free
    leaq F_URL_BUF(%rsp), %rdi
    movl $CS_B_P_CSTREAM, %esi
    call pm_bcs
    leaq F_CURE_BUF(%rsp), %rdi
    movl $CS_B_P_CSTREAM, %esi
    call pm_bcs
    leaq F_BODY_BUF(%rsp), %rdi
    movq F_CFG(%rsp), %rsi
    movq F_MSGS(%rsp), %rdx
    movq F_MSG_CNT(%rsp), %rcx
    movl F_MAXTOK(%rsp), %r8d
    call l_b_build_body
    testl %eax, %eax
    jz Lbs_hdrs_init
    movq %rbx, %rdi
    movl $CS_IMAGE_ERR, %esi
    call pm_cl_make_err_id
    jmp Lbs_clean_bufs
Lbs_hdrs_init:
    movl $8, %edi
    movq F_SIG(%rsp), %rsi
    movq F_ONDELTA(%rsp), %rdx
    movq F_DCTX(%rsp), %rcx
    call pm_cl_state_new
    movq %rax, %r14
    leaq F_H_DATE(%rsp), %rdi
    movl $4, %esi
    movl $128, %edx
    call pm_buf_init_n
    leaq F_HDRS(%rsp), %r13
    movl $CS_HDR_CT, %edi
    call pm_sp
    movq %rax, (%r13)
    addq $8, %r13
    movl F_AUTH_MODE(%rsp), %eax
    cmpl $1, %eax
    jne Lbs_chk_sig_hdr
    leaq F_H_AUTH(%rsp), %rdi
    movl $CS_HDR_AUTH, %esi
    movq %r12, %rdx
    movq %r13, %rcx
    call pm_cl_hdr_kv
    movq %rax, %r13
    jmp Lbs_hdr_done
Lbs_chk_sig_hdr:
    cmpl $2, %eax
    jne Lbs_hdr_done
    leaq F_SK(%rsp), %rax
    leaq F_H_DATE(%rsp), %r10
    leaq F_H_SHA(%rsp), %r11
    subq $48, %rsp
    movq %rax, 0(%rsp)
    movq (F_STOK_PTR + 48)(%rsp), %rax
    movq %rax, 8(%rsp)
    movq %r10, 16(%rsp)
    movq %r11, 24(%rsp)
    leaq (F_H_TOK + 48)(%rsp), %rax
    movq %rax, 32(%rsp)
    leaq (F_H_AUTH + 48)(%rsp), %rax
    movq %rax, 40(%rsp)
    movq (F_HOST_BUF + 48 + OFF_BUF_DATA)(%rsp), %rdi
    movq (F_CURE_BUF + 48 + OFF_BUF_DATA)(%rsp), %rsi
    movq (F_BODY_BUF + 48 + OFF_BUF_DATA)(%rsp), %rdx
    movq (F_BODY_BUF + 48 + OFF_BUF_LEN)(%rsp), %rcx
    leaq (F_REGION + 48)(%rsp), %r8
    leaq (F_AK + 48)(%rsp), %r9
    call l_b_sign_sigv4
    addq $48, %rsp
    movq (F_H_DATE + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, (%r13)
    addq $8, %r13
    movq (F_H_SHA + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, (%r13)
    addq $8, %r13
    cmpq $0, (F_H_TOK + OFF_BUF_LEN)(%rsp)
    je Lbs_sig_add_auth
    movq (F_H_TOK + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, (%r13)
    addq $8, %r13
Lbs_sig_add_auth:
    movq (F_H_AUTH + OFF_BUF_DATA)(%rsp), %rax
    movq %rax, (%r13)
    addq $8, %r13
Lbs_hdr_done:
    movq $0, (%r13)
    leaq F_STATUS(%rsp), %r10
    leaq F_TMP(%rsp), %r11
    movq (F_URL_BUF + OFF_BUF_DATA)(%rsp), %rdi
    leaq F_HDRS(%rsp), %rsi
    leaq F_BODY_BUF(%rsp), %rdx
    movq F_SIG(%rsp), %rcx
    leaq l_b_on_bytes(%rip), %r8
    movq %r14, %r9
    subq $16, %rsp
    movq %r10, 0(%rsp)
    movq %r11, 8(%rsp)
    call pm_cl_http_post
    addq $16, %rsp
    movl %eax, %r15d
    leaq F_H_AUTH(%rsp), %rdi
    call pm_buf_zero_free
    leaq F_H_TOK(%rsp), %rdi
    call pm_buf_zero_free
    leaq F_H_DATE(%rsp), %rdi
    movl $2, %esi
    call pm_buf_free_n
    leaq F_SK(%rsp), %rdi
    movl $512, %esi
    call pm_zero
    movq %r12, %rdi
    movl $B_KEY_CAP, %esi
    call pm_zero
    movq F_STATUS(%rsp), %rdx
    leaq -200(%rdx), %rax
    cmpq $100, %rax
    jb Lbs_chk_trunc
    movq %r14, %rdi
    xorl %esi, %esi
    movq pm_cl_set_err_obj@GOTPCREL(%rip), %rcx
    xorl %r8d, %r8d
    call pm_cl_parse_raw_if
    jmp Lbs_fin
Lbs_chk_trunc:
    testl %r15d, %r15d
    jnz Lbs_fin
    cmpl $0, OFF_CS_HASERR(%r14)
    jne Lbs_fin
    cmpq $0, (OFF_CS_SSE + OFF_BUF_LEN)(%r14)
    je Lbs_fin
    movq %r14, %rdi
    movl $CS_B_ERR_TRUNC, %esi
    call pm_cl_set_err_id
Lbs_fin:
    movq %rbx, %rdi
    movq %r14, %rsi
    movl %r15d, %edx
    movq F_STATUS(%rsp), %rcx
    leaq F_TMP(%rsp), %r8
    call pm_cl_finish
    movq %r14, %rdi
    call pm_cl_state_free
Lbs_clean_bufs:
    leaq F_URL_BUF(%rsp), %rdi
    movl $4, %esi
    call pm_buf_free_n
Lbs_clean_key:
    movq F_STOK_PTR(%rsp), %rdi
    movl $B_KEY_CAP, %esi
    call pm_zero_free
    leaq F_SK(%rsp), %rdi
    movl $512, %esi
    call pm_zero
    movq %r12, %rdi
    movl $B_KEY_CAP, %esi
    call pm_zero_free
Lbs_exit:
    movq %rbx, %rax
    addq $F_TOTAL, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.section .note.GNU-stack,"",@progbits

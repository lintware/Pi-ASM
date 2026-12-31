.include "pm_asm_abi_linux_x86_64.inc"
.include "pm_common_defs.inc"

.equ SZ_GP, 264
.equ OFF_GP_NAME, 0
.equ OFF_GP_URL, 48
.equ OFF_GP_ENVK, 208
.equ OFF_GP_KIND, 256
.equ MAX_GP, 16

.equ SZ_GA, 176
.equ OFF_GA_NAME, 0
.equ OFF_GA_CMD, 48
.equ MAX_GA, 8

.section .rodata
.p2align 1
Lbi_flds:
    .hword OFF_ME_PROV, 48
    .hword OFF_ME_ID, 80
    .hword OFF_ME_URL, 160
    .hword OFF_ME_ENVK, 48
Lp2_flds:
    .hword (432 + OFF_ME_WIRE), 80
    .hword 1104, 48
    .hword (432 + OFF_ME_URL), 160
    .hword (432 + OFF_ME_ENVK), 48
    .hword 1152, 48

.section .text

.p2align 4
l_is_env_name:
    testq %rdi, %rdi
    jz Lien_no
    cmpq $2, %rsi
    jb Lien_no
    cmpq $64, %rsi
    ja Lien_no
    movzbl (%rdi), %ecx
    subl $0x41, %ecx
    cmpl $26, %ecx
    jae Lien_no
    movq $1, %rdx
Lien_l:
    cmpq %rsi, %rdx
    jae Lien_yes
    movzbl (%rdi,%rdx), %ecx
    leal -0x41(%rcx), %r8d
    cmpl $26, %r8d
    jb Lien_nx
    leal -0x30(%rcx), %r8d
    cmpl $10, %r8d
    jb Lien_nx
    cmpl $0x5f, %ecx
    jne Lien_no
Lien_nx:
    incq %rdx
    jmp Lien_l
Lien_yes:
    movl $1, %eax
    ret
Lien_no:
    xorl %eax, %eax
    ret

.p2align 4
l_read_home_file:
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $512, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    cmpb $0x2f, (%rbx)
    jne Lrhf_rel
    movq %rbx, %rdi
    jmp Lrhf_read
Lrhf_rel:
    movl $CAT_S_home, %edi
    call pm_senv
    testq %rax, %rax
    jz Lrhf_null
    cmpb $0, (%rax)
    jz Lrhf_null
    movq %rax, %r13
    movl $CAT_S_slash_fmt, %edi
    call pm_sp
    movq %rax, %rdx
    movq %rsp, %rdi
    movl $512, %esi
    movq %r13, %rcx
    movq %rbx, %r8
    xorl %eax, %eax
    call snprintf@PLT
    movq %rsp, %rdi
Lrhf_read:
    movq %r12, %rsi
    xorl %edx, %edx
    movl $0x1000000, %ecx
    call pm_auth_read_file_raw
    addq $512, %rsp
    popq %r13
    popq %r12
    popq %rbx
    ret
Lrhf_null:
    testq %r12, %r12
    jz Lrhf_z
    movq $0, (%r12)
Lrhf_z:
    xorl %eax, %eax
    addq $512, %rsp
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
l_read_home_id:
    pushq %rbx
    movq %rsi, %rbx
    call pm_sp
    movq %rax, %rdi
    movq %rbx, %rsi
    popq %rbx
    jmp l_read_home_file

.p2align 4
l_read_pi_models_file:
    pushq %rbx
    subq $512, %rsp
    movq %rdi, %rbx
    movq %rsp, %rdi
    movl $480, %esi
    call pm_auth_agent_dir
    testl %eax, %eax
    jz Lrpmf_null
    movl %eax, %eax
    leaq (%rsp,%rax), %rdi
    movl $CAT_S_pi_mods_rel, %esi
    movl $32, %edx
    call pm_scpy_id
    movq %rsp, %rdi
    movq %rbx, %rsi
    call l_read_home_file
    addq $512, %rsp
    popq %rbx
    ret
Lrpmf_null:
    xorl %eax, %eax
    addq $512, %rsp
    popq %rbx
    ret

.p2align 4
l_skip_jstr:
    incq %rdx
Lskj_l:
    cmpq %rsi, %rdx
    jae Lskj_r
    movzbl (%rdi,%rdx), %eax
    incq %rdx
    cmpl $0x5c, %eax
    jne Lskj_q
    cmpq %rsi, %rdx
    jae Lskj_r
    incq %rdx
    jmp Lskj_l
Lskj_q:
    cmpl $0x22, %eax
    jne Lskj_l
Lskj_r:
    ret

.p2align 4
l_strip_jsonc:
    pushq %rbp
    xorl %edx, %edx
Lsjc_l:
    cmpq %rsi, %rdx
    jae Lsjc_tc
    movzbl (%rdi,%rdx), %eax
    cmpl $0x22, %eax
    jne Lsjc_chk_sl
    call l_skip_jstr
    jmp Lsjc_l
Lsjc_chk_sl:
    cmpl $0x2f, %eax
    jne Lsjc_nx
    leaq 1(%rdx), %rcx
    cmpq %rsi, %rcx
    jae Lsjc_nx
    movzbl (%rdi,%rcx), %r8d
    cmpl $0x2f, %r8d
    je Lsjc_linec
    cmpl $0x2a, %r8d
    je Lsjc_blkc
Lsjc_nx:
    incq %rdx
    jmp Lsjc_l
Lsjc_linec:
    movb $0x20, %r9b
Lsjc_ll:
    cmpq %rsi, %rdx
    jae Lsjc_tc
    movzbl (%rdi,%rdx), %eax
    cmpl $0x0a, %eax
    je Lsjc_nx
    movb %r9b, (%rdi,%rdx)
    incq %rdx
    jmp Lsjc_ll
Lsjc_blkc:
    movb $0x20, %r9b
    movb %r9b, (%rdi,%rdx)
    incq %rdx
    movb %r9b, (%rdi,%rdx)
    incq %rdx
Lsjc_bl:
    cmpq %rsi, %rdx
    jae Lsjc_tc
    movzbl (%rdi,%rdx), %eax
    cmpl $0x2a, %eax
    jne Lsjc_bl_sp
    leaq 1(%rdx), %rcx
    cmpq %rsi, %rcx
    jae Lsjc_bl_sp
    movzbl (%rdi,%rcx), %r8d
    cmpl $0x2f, %r8d
    jne Lsjc_bl_sp
    movb %r9b, (%rdi,%rdx)
    movb %r9b, (%rdi,%rcx)
    addq $2, %rdx
    jmp Lsjc_l
Lsjc_bl_sp:
    cmpl $0x0a, %eax
    je Lsjc_bl_nx
    movb %r9b, (%rdi,%rdx)
Lsjc_bl_nx:
    incq %rdx
    jmp Lsjc_bl
Lsjc_tc:
    xorl %edx, %edx
Lsjc_t2:
    cmpq %rsi, %rdx
    jae Lsjc_ret
    movzbl (%rdi,%rdx), %eax
    cmpl $0x22, %eax
    jne Lsjc_t2_cm
    call l_skip_jstr
    jmp Lsjc_t2
Lsjc_t2_cm:
    cmpl $0x2c, %eax
    jne Lsjc_t2_nx
    leaq 1(%rdx), %rcx
Lsjc_t2_ws:
    cmpq %rsi, %rcx
    jae Lsjc_t2_nx
    movzbl (%rdi,%rcx), %r8d
    cmpl $0x20, %r8d
    je Lsjc_t2_w1
    cmpl $0x09, %r8d
    je Lsjc_t2_w1
    cmpl $0x0a, %r8d
    je Lsjc_t2_w1
    cmpl $0x0d, %r8d
    je Lsjc_t2_w1
    cmpl $0x7d, %r8d
    je Lsjc_t2_clr
    cmpl $0x5d, %r8d
    jne Lsjc_t2_nx
Lsjc_t2_clr:
    movb $0x20, (%rdi,%rdx)
    jmp Lsjc_t2_nx
Lsjc_t2_w1:
    incq %rcx
    jmp Lsjc_t2_ws
Lsjc_t2_nx:
    incq %rdx
    jmp Lsjc_t2
Lsjc_ret:
    popq %rbp
    ret

.p2align 4
l_json_obj_span:
    testq %rsi, %rsi
    jz Ljos_zero
    cmpb $0x7b, (%rdi)
    jne Ljos_zero
    pushq %rbp
    xorl %edx, %edx
    xorl %ecx, %ecx
Ljos_l:
    cmpq %rsi, %rdx
    jae Ljos_zero_ep
    movzbl (%rdi,%rdx), %eax
    cmpl $0x22, %eax
    jne Ljos_br
    call l_skip_jstr
    jmp Ljos_l
Ljos_br:
    cmpl $0x7b, %eax
    jne Ljos_cb
    incl %ecx
    jmp Ljos_nx
Ljos_cb:
    cmpl $0x7d, %eax
    jne Ljos_nx
    decl %ecx
    jnz Ljos_nx
    leaq 1(%rdx), %rax
    popq %rbp
    ret
Ljos_nx:
    incq %rdx
    jmp Ljos_l
Ljos_zero_ep:
    xorl %eax, %eax
    popq %rbp
    ret
Ljos_zero:
    xorl %eax, %eax
    ret

.p2align 4
l_cat_upsert:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    cmpb $0, OFF_ME_ID(%r12)
    jz Lcu_ret
    cmpb $0, OFF_ME_URL(%r12)
    jz Lcu_ret
    cmpb $0, OFF_ME_WIRE(%r12)
    jnz Lcu_chk_dup
    leaq OFF_ME_WIRE(%r12), %rdi
    leaq OFF_ME_ID(%r12), %rsi
    movl $80, %edx
    call pm_scpy
Lcu_chk_dup:
    movq OFF_CAT_ENT(%rbx), %r13
    movq OFF_CAT_CNT(%rbx), %r14
    xorl %r15d, %r15d
Lcu_dl:
    cmpq %r14, %r15
    jae Lcu_add
    imulq $SZ_PM_ME, %r15, %rbp
    addq %r13, %rbp
    leaq OFF_ME_PROV(%rbp), %rdi
    leaq OFF_ME_PROV(%r12), %rsi
    call strcmp@PLT
    testl %eax, %eax
    jnz Lcu_dnx
    leaq OFF_ME_ID(%rbp), %rdi
    leaq OFF_ME_ID(%r12), %rsi
    call strcmp@PLT
    testl %eax, %eax
    jnz Lcu_dnx
    movq %rbp, %rdi
    movq %r12, %rsi
    movl $SZ_PM_ME, %edx
    call memcpy@PLT
    jmp Lcu_ret
Lcu_dnx:
    incq %r15
    jmp Lcu_dl
Lcu_add:
    movq OFF_CAT_CAP(%rbx), %r15
    cmpq %r15, %r14
    jb Lcu_store
    testq %r15, %r15
    jnz Lcu_dbl
    movq $32, %r15
    jmp Lcu_real
Lcu_dbl:
    shlq $1, %r15
Lcu_real:
    movq %r13, %rdi
    imulq $SZ_PM_ME, %r15, %rsi
    call realloc@PLT
    testq %rax, %rax
    jz Lcu_ret
    movq %rax, %r13
    movq %r13, OFF_CAT_ENT(%rbx)
    movq %r15, OFF_CAT_CAP(%rbx)
Lcu_store:
    imulq $SZ_PM_ME, %r14, %rdi
    addq %r13, %rdi
    movq %r12, %rsi
    movl $SZ_PM_ME, %edx
    call memcpy@PLT
    incq %r14
    movq %r14, OFF_CAT_CNT(%rbx)
Lcu_ret:
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_me_init:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    movq %rdi, %rbx
    movl %esi, %r12d
    movl %edx, %r13d
    movl %ecx, %r14d
    movl %r8d, %r15d
    movq %rbx, %rdi
    movl $SZ_PM_ME, %esi
    call pm_zero
    movl %r12d, OFF_ME_KIND(%rbx)
    movl %r13d, OFF_ME_CTXW(%rbx)
    movb %r15b, OFF_ME_ASRC(%rbx)
    leaq OFF_ME_SRC(%rbx), %rdi
    movl %r14d, %esi
    movl $16, %edx
    call pm_scpy_id
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
l_next_line:
    movq (%rdx), %r8
    cmpq %rsi, %r8
    jae Lnl_eof
    leaq (%rdi,%r8), %r9
    movq %r9, (%rcx)
    movq %r9, %rax
Lnl_l:
    cmpq %rsi, %r8
    jae Lnl_done
    movzbl (%rdi,%r8), %r10d
    incq %r8
    cmpl $0x0a, %r10d
    je Lnl_done
    leaq (%rdi,%r8), %rax
    jmp Lnl_l
Lnl_done:
    movq %r8, (%rdx)
    ret
Lnl_eof:
    xorl %eax, %eax
    ret

.p2align 4
l_toml_sec_pfx:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rdx, %r12
    movl %esi, %edi
    call pm_sp
    movq %rbx, %rdi
    movq %rax, %rsi
    movq %r12, %rdx
    call strncmp@PLT
    testl %eax, %eax
    jnz Ltsp_0
    leaq (%rbx,%r12), %rdi
    call l_strip_quotes_cstr
    leaq (%rbx,%r12), %rax
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret
Ltsp_0:
    xorl %eax, %eax
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.p2align 4
l_load_builtins:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $584, %rsp
    movq %rdi, %rbx
    movl $CAT_S_BI_TBL, %edi
    call pm_sp
    movq %rax, %r12
Llb_l:
    movzbl (%r12), %esi
    testl %esi, %esi
    jz Llb_done
    movzbl 1(%r12), %r8d
    movzwl 2(%r12), %edx
    addq $4, %r12
    imull $1000, %edx, %edx
    movq %rsp, %rdi
    movl $CAT_S_src_bi, %ecx
    call l_me_init
    leaq Lbi_flds(%rip), %r13
    xorl %r14d, %r14d
Llb_fl:
    movzwl (%r13), %eax
    movzwl 2(%r13), %edx
    addq $4, %r13
    leaq (%rsp,%rax), %rdi
    movq %r12, %rsi
    call pm_scpy
    movq %r12, %rdi
    call pm_cstr_next
    movq %rax, %r12
    incl %r14d
    cmpl $4, %r14d
    jb Llb_fl
    incq %r12
    andq $-2, %r12
    movq %rbx, %rdi
    movq %rsp, %rsi
    call l_cat_upsert
    jmp Llb_l
Llb_done:
    movq %rbx, %rdi
    call l_load_pi_providers
    addq $584, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
l_cat_aenv:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rdx, %r12
    movl %esi, %edi
    call pm_sp
    movq %rbx, %rdi
    movq %rax, %rsi
    movq %r12, %rdx
    movl $128, %ecx
    addq $8, %rsp
    popq %r12
    popq %rbx
    jmp pm_auth_get_env

.p2align 4
l_load_pi_providers:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $1216, %rsp
    movq %rdi, %rbx
    call pm_auth_provider_count
    movq %rax, %r12
    xorl %r13d, %r13d
Llpp_l:
    cmpq %r12, %r13
    jae Llpp_done
    movq %r13, %rdi
    leaq 640(%rsp), %rsi
    call pm_auth_provider_get
    testl %eax, %eax
    jz Llpp_nx
    movl (640 + OFF_PM_KIND)(%rsp), %r14d
    testl %r14d, %r14d
    jz Llpp_nx
    movl (640 + OFF_PM_FLAGS)(%rsp), %r15d
    testl $(PM_PFLAG_HONESTY_V | PM_PFLAG_UNSUP_V), %r15d
    jnz Llpp_nx
    leaq 32(%rsp), %rdi
    movl %r14d, %esi
    movl (640 + OFF_PM_CTXW)(%rsp), %edx
    movl $CAT_S_src_bi, %ecx
    xorl %r8d, %r8d
    call l_me_init
    leaq (32 + OFF_ME_PROV)(%rsp), %rdi
    leaq (640 + OFF_PM_ID)(%rsp), %rsi
    movl $48, %edx
    call pm_scpy
    leaq (32 + OFF_ME_ID)(%rsp), %rdi
    leaq (640 + OFF_PM_MODEL)(%rsp), %rsi
    movl $80, %edx
    call pm_scpy
    leaq (32 + OFF_ME_ENVK)(%rsp), %rdi
    leaq (640 + OFF_PM_ENVK)(%rsp), %rsi
    movl $48, %edx
    call pm_scpy
    testl $PM_PFLAG_CF_GW_V, %r15d
    jz Llpp_chk_cfa
    movb $PM_AFLAG_CF_AIG_V, (32 + OFF_ME_PFLAGS)(%rsp)
    leaq (640 + OFF_PM_ID)(%rsp), %rdi
    movl $CAT_S_env_cfacct, %esi
    leaq 960(%rsp), %rdx
    call l_cat_aenv
    testl %eax, %eax
    jz Llpp_defurl
    leaq (640 + OFF_PM_ID)(%rsp), %rdi
    movl $CAT_S_env_cfgw, %esi
    leaq 1088(%rsp), %rdx
    call l_cat_aenv
    testl %eax, %eax
    jz Llpp_defurl
    movl $CAT_S_cfgw_fmt, %edi
    call pm_sp
    movq %rax, %rdx
    leaq (32 + OFF_ME_URL)(%rsp), %rdi
    movl $160, %esi
    leaq 960(%rsp), %rcx
    leaq 1088(%rsp), %r8
    xorl %eax, %eax
    call snprintf@PLT
    jmp Llpp_up
Llpp_chk_cfa:
    testl $PM_PFLAG_CF_ACCT_V, %r15d
    jz Llpp_chk_exu
    leaq (640 + OFF_PM_ID)(%rsp), %rdi
    movl $CAT_S_env_cfacct, %esi
    leaq 960(%rsp), %rdx
    call l_cat_aenv
    testl %eax, %eax
    jz Llpp_defurl
    movl $CAT_S_cfw_fmt, %edi
    jmp Llpp_fmt1
Llpp_chk_exu:
    testl $PM_PFLAG_EXTRA_URL_V, %r15d
    jz Llpp_defurl
    cmpl $4, %r14d
    je Llpp_azurl
    leaq (640 + OFF_PM_ID)(%rsp), %rdi
    movl $CAT_S_env_llurl, %esi
    leaq 960(%rsp), %rdx
    call l_cat_aenv
    testl %eax, %eax
    jz Llpp_defurl
    jmp Llpp_cp960
Llpp_azurl:
    leaq (640 + OFF_PM_ID)(%rsp), %rdi
    movl $CAT_S_env_azurl, %esi
    leaq 960(%rsp), %rdx
    call l_cat_aenv
    testl %eax, %eax
    jnz Llpp_cp960
    leaq (640 + OFF_PM_ID)(%rsp), %rdi
    movl $CAT_S_env_azres, %esi
    leaq 960(%rsp), %rdx
    call l_cat_aenv
    testl %eax, %eax
    jz Llpp_defurl
    movl $CAT_S_az_fmt, %edi
Llpp_fmt1:
    call pm_sp
    movq %rax, %rdx
    leaq (32 + OFF_ME_URL)(%rsp), %rdi
    movl $160, %esi
    leaq 960(%rsp), %rcx
    xorl %eax, %eax
    call snprintf@PLT
    jmp Llpp_up
Llpp_cp960:
    leaq 960(%rsp), %rsi
    jmp Llpp_cpurl
Llpp_defurl:
    leaq (640 + OFF_PM_URL)(%rsp), %rsi
Llpp_cpurl:
    leaq (32 + OFF_ME_URL)(%rsp), %rdi
    movl $160, %edx
    call pm_scpy
Llpp_up:
    movq %rbx, %rdi
    leaq 32(%rsp), %rsi
    call l_cat_upsert
Llpp_nx:
    incq %r13
    jmp Llpp_l
Llpp_done:
    addq $1216, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
l_toml_unquote:
Ltu_ws:
    cmpq %rsi, %rdi
    jae Ltu_empty
    movzbl (%rdi), %eax
    cmpl $0x20, %eax
    je Ltu_ws1
    cmpl $0x09, %eax
    jne Ltu_q
Ltu_ws1:
    incq %rdi
    jmp Ltu_ws
Ltu_q:
    cmpl $0x22, %eax
    jne Ltu_bare
    incq %rdi
    movq %rdi, %r8
Ltu_ql:
    cmpq %rsi, %r8
    jae Ltu_qend
    movzbl (%r8), %eax
    cmpl $0x22, %eax
    je Ltu_qend
    incq %r8
    jmp Ltu_ql
Ltu_qend:
    movq %rdi, %rsi
    movq %rdx, %rdi
    movq %r8, %rdx
    subq %rsi, %rdx
    jmp pm_scpy_n
Ltu_bare:
    movq %rdi, %r8
Ltu_bl:
    cmpq %rsi, %r8
    jae Ltu_bend
    movzbl (%r8), %eax
    cmpl $0x23, %eax
    je Ltu_bend
    cmpl $0x0d, %eax
    je Ltu_bend
    cmpl $0x0a, %eax
    je Ltu_bend
    incq %r8
    jmp Ltu_bl
Ltu_bend:
    cmpq %rdi, %r8
    jbe Ltu_qend
    leaq -1(%r8), %r9
    movzbl (%r9), %eax
    cmpl $0x20, %eax
    je Ltu_btr
    cmpl $0x09, %eax
    jne Ltu_qend
Ltu_btr:
    movq %r9, %r8
    jmp Ltu_bend
Ltu_empty:
    movb $0, (%rdx)
    ret

.p2align 4
l_toml_parse_kv:
Ltpk_ws:
    cmpq %rsi, %rdi
    jae Ltpk_no
    movzbl (%rdi), %eax
    cmpl $0x20, %eax
    je Ltpk_ws1
    cmpl $0x09, %eax
    jne Ltpk_go
Ltpk_ws1:
    incq %rdi
    jmp Ltpk_ws
Ltpk_go:
    cmpl $0x23, %eax
    je Ltpk_no
    cmpl $0x5b, %eax
    je Ltpk_no
    movq %rdi, %r9
Ltpk_eq:
    cmpq %rsi, %r9
    jae Ltpk_no
    movzbl (%r9), %eax
    cmpl $0x3d, %eax
    je Ltpk_hit
    incq %r9
    jmp Ltpk_eq
Ltpk_hit:
    movq %r9, %r10
Ltpk_kt:
    cmpq %rdi, %r10
    jbe Ltpk_kcp
    movzbl -1(%r10), %eax
    cmpl $0x20, %eax
    je Ltpk_kt1
    cmpl $0x09, %eax
    jne Ltpk_kcp
Ltpk_kt1:
    decq %r10
    jmp Ltpk_kt
Ltpk_kcp:
    movq %r10, %r11
    subq %rdi, %r11
    testq %r11, %r11
    jz Ltpk_no
    cmpq $47, %r11
    jbe Ltpk_c0
    movq $47, %r11
Ltpk_c0:
    xorl %r10d, %r10d
Ltpk_cl:
    cmpq %r11, %r10
    jae Ltpk_ct
    movzbl (%rdi,%r10), %eax
    movb %al, (%rdx,%r10)
    incq %r10
    jmp Ltpk_cl
Ltpk_ct:
    movb $0, (%rdx,%r10)
    leaq 1(%r9), %rdi
    movq %rcx, %rdx
    movq %r8, %rcx
    subq $8, %rsp
    call l_toml_unquote
    addq $8, %rsp
    movl $1, %eax
    ret
Ltpk_no:
    xorl %eax, %eax
    ret

.p2align 4
l_toml_sec_name:
Ltsn_ws:
    cmpq %rsi, %rdi
    jae Ltsn_no
    movzbl (%rdi), %eax
    cmpl $0x20, %eax
    je Ltsn_w1
    cmpl $0x09, %eax
    jne Ltsn_chk
Ltsn_w1:
    incq %rdi
    jmp Ltsn_ws
Ltsn_chk:
    cmpl $0x5b, %eax
    jne Ltsn_no
    incq %rdi
    cmpq %rsi, %rdi
    jae Ltsn_no
    movzbl (%rdi), %eax
    cmpl $0x5b, %eax
    je Ltsn_arr
    movq %rdi, %r8
Ltsn_cl:
    cmpq %rsi, %r8
    jae Ltsn_no
    movzbl (%r8), %eax
    cmpl $0x5d, %eax
    je Ltsn_hit
    incq %r8
    jmp Ltsn_cl
Ltsn_hit:
    movq %rdi, %rsi
    movq %rdx, %rdi
    movq %r8, %rdx
    subq %rsi, %rdx
    subq $8, %rsp
    call pm_scpy_n
    addq $8, %rsp
    movl $1, %eax
    ret
Ltsn_arr:
    movb $0, (%rdx)
    movl $2, %eax
    ret
Ltsn_no:
    xorl %eax, %eax
    ret

.p2align 4
l_strip_quotes_cstr:
    cmpb $0x22, (%rdi)
    jne Lsqc_done
    movq $1, %rcx
Lsqc_l:
    movzbl (%rdi,%rcx), %eax
    testl %eax, %eax
    jz Lsqc_t
    cmpl $0x22, %eax
    je Lsqc_t
    movb %al, -1(%rdi,%rcx)
    incq %rcx
    jmp Lsqc_l
Lsqc_t:
    movb $0, -1(%rdi,%rcx)
Lsqc_done:
    ret

.p2align 4
l_toml_kind_from_val:
    subq $8, %rsp
    movl $CAT_S_anth, %esi
    call pm_sstrstr
    movl $1, %ecx
    movl $2, %edx
    testq %rax, %rax
    cmovnel %ecx, %edx
    movl %edx, %eax
    addq $8, %rsp
    ret

.p2align 4
l_load_grok_toml:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $6856, %rsp
    movq %rsp, %rbp
    movq %rdi, %rbx
    movl $CAT_S_grok_toml, %edi
    leaq 0(%rbp), %rsi
    call l_read_home_id
    testq %rax, %rax
    jz Llgt_ret
    movq %rax, %r12
    movq 0(%rbp), %r13
    leaq 1200(%rbp), %rdi
    movl $(SZ_GP * MAX_GP + SZ_GA * MAX_GA), %esi
    call pm_zero
    leaq 1024(%rbp), %rdi
    movl $176, %esi
    call pm_zero
    movq $0, 8(%rbp)
    xorl %r14d, %r14d
    movl $-1, %r15d
    movq $0, 40(%rbp)
Llgt_p1:
    movq %r12, %rdi
    movq %r13, %rsi
    leaq 40(%rbp), %rdx
    leaq 48(%rbp), %rcx
    call l_next_line
    testq %rax, %rax
    jz Llgt_p2_init
    movq %rax, 56(%rbp)
    movq 48(%rbp), %rdi
    movq %rax, %rsi
    leaq 64(%rbp), %rdx
    movl $128, %ecx
    call l_toml_sec_name
    testl %eax, %eax
    jz Llgt_p1_kv
    xorl %r14d, %r14d
    movl $-1, %r15d
    cmpl $2, %eax
    je Llgt_p1
    leaq 64(%rbp), %rdi
    movl $CAT_S_sec_models, %esi
    call pm_scmp
    testl %eax, %eax
    jnz Llgt_p1_mp
    movl $1, %r14d
    jmp Llgt_p1
Llgt_p1_mp:
    leaq 64(%rbp), %rdi
    movl $CAT_S_sec_mprov, %esi
    movl $16, %edx
    call l_toml_sec_pfx
    testq %rax, %rax
    jz Llgt_p1_ap
    movq %rax, %rdi
    movl $0x2e, %esi
    call strchr@PLT
    testq %rax, %rax
    jnz Llgt_p1
    movl 8(%rbp), %eax
    cmpl $MAX_GP, %eax
    jae Llgt_p1
    movl %eax, %r15d
    incl %eax
    movl %eax, 8(%rbp)
    imulq $SZ_GP, %r15, %rax
    leaq 1200(%rbp,%rax), %rax
    movl $2, OFF_GP_KIND(%rax)
    leaq OFF_GP_NAME(%rax), %rdi
    leaq 80(%rbp), %rsi
    movl $48, %edx
    call pm_scpy
    movl $2, %r14d
    jmp Llgt_p1
Llgt_p1_ap:
    leaq 64(%rbp), %rdi
    movl $CAT_S_sec_aprov, %esi
    movl $14, %edx
    call l_toml_sec_pfx
    testq %rax, %rax
    jz Llgt_p1
    movl 12(%rbp), %eax
    cmpl $MAX_GA, %eax
    jae Llgt_p1
    movl %eax, %r15d
    incl %eax
    movl %eax, 12(%rbp)
    imulq $SZ_GA, %r15, %rax
    leaq (5424 + OFF_GA_NAME)(%rbp,%rax), %rdi
    leaq 78(%rbp), %rsi
    movl $48, %edx
    call pm_scpy
    movl $3, %r14d
    jmp Llgt_p1
Llgt_p1_kv:
    testl %r14d, %r14d
    jz Llgt_p1
    movq 48(%rbp), %rdi
    movq 56(%rbp), %rsi
    leaq 192(%rbp), %rdx
    leaq 240(%rbp), %rcx
    movl $192, %r8d
    call l_toml_parse_kv
    testl %eax, %eax
    jz Llgt_p1
    cmpl $1, %r14d
    jne Llgt_p1_kv2
    leaq 192(%rbp), %rdi
    movl $CAT_S_k_def, %esi
    call pm_scmp
    testl %eax, %eax
    jnz Llgt_p1
    leaq 1024(%rbp), %rdi
    leaq 240(%rbp), %rsi
    movl $80, %edx
    call pm_scpy
    jmp Llgt_p1
Llgt_p1_kv2:
    cmpl $2, %r14d
    jne Llgt_p1_kv3
    leaq 192(%rbp), %rdi
    movl $CAT_S_P1_KEYS, %esi
    call pm_cstr_table_match
    testl %eax, %eax
    jz Llgt_p1_bu
    cmpl $1, %eax
    je Llgt_p1_ek
    cmpl $2, %eax
    jne Llgt_p1
    leaq 240(%rbp), %rdi
    call l_toml_kind_from_val
    imulq $SZ_GP, %r15, %rcx
    movl %eax, (1200 + OFF_GP_KIND)(%rbp,%rcx)
    jmp Llgt_p1
Llgt_p1_bu:
    imulq $SZ_GP, %r15, %rcx
    leaq (1200 + OFF_GP_URL)(%rbp,%rcx), %rdi
    movl $160, %edx
    jmp Llgt_p1_cpv
Llgt_p1_ek:
    imulq $SZ_GP, %r15, %rcx
    leaq (1200 + OFF_GP_ENVK)(%rbp,%rcx), %rdi
    movl $48, %edx
Llgt_p1_cpv:
    leaq 240(%rbp), %rsi
    call pm_scpy
    jmp Llgt_p1
Llgt_p1_kv3:
    leaq 192(%rbp), %rdi
    movl $CAT_S_k_cmd, %esi
    call pm_scmp
    testl %eax, %eax
    jnz Llgt_p1
    imulq $SZ_GA, %r15, %rcx
    leaq (5424 + OFF_GA_CMD)(%rbp,%rcx), %rdi
    movl $128, %edx
    jmp Llgt_p1_cpv
Llgt_p2_init:
    xorl %r14d, %r14d
    xorl %r15d, %r15d
    movq $0, 40(%rbp)
    leaq 432(%rbp), %rdi
    movl $SZ_PM_ME, %esi
    call pm_zero
    movb $0, 1104(%rbp)
    movb $0, 1152(%rbp)
Llgt_p2:
    movq %r12, %rdi
    movq %r13, %rsi
    leaq 40(%rbp), %rdx
    leaq 48(%rbp), %rcx
    call l_next_line
    testq %rax, %rax
    jz Llgt_p2_eof
    movq %rax, 56(%rbp)
    movq 48(%rbp), %rdi
    movq %rax, %rsi
    leaq 64(%rbp), %rdx
    movl $128, %ecx
    call l_toml_sec_name
    testl %eax, %eax
    jz Llgt_p2_kv
    movl %eax, 16(%rbp)
    testl %r14d, %r14d
    jz Llgt_p2_newsec
    movq %rbx, %rdi
    movq %rbp, %rsi
    movl %r15d, %edx
    call l_grok_flush_cur
Llgt_p2_newsec:
    xorl %r14d, %r14d
    xorl %r15d, %r15d
    cmpl $2, 16(%rbp)
    je Llgt_p2
    leaq 64(%rbp), %rdi
    movl $CAT_S_sec_mod, %esi
    movl $6, %edx
    call l_toml_sec_pfx
    testq %rax, %rax
    jz Llgt_p2
    leaq 432(%rbp), %rdi
    xorl %esi, %esi
    movl $200000, %edx
    movl $CAT_S_src_grok, %ecx
    movl $PM_AUTH_GROK_TOML_V, %r8d
    call l_me_init
    leaq (432 + OFF_ME_ID)(%rbp), %rdi
    leaq 70(%rbp), %rsi
    movl $80, %edx
    call pm_scpy
    movb $0, 1104(%rbp)
    movb $0, 1152(%rbp)
    movl $1, %r14d
    jmp Llgt_p2
Llgt_p2_kv:
    testl %r14d, %r14d
    jz Llgt_p2
    movq 48(%rbp), %rdi
    movq 56(%rbp), %rsi
    leaq 192(%rbp), %rdx
    leaq 240(%rbp), %rcx
    movl $192, %r8d
    call l_toml_parse_kv
    testl %eax, %eax
    jz Llgt_p2
    leaq 192(%rbp), %rdi
    movl $CAT_S_P2_KEYS, %esi
    call pm_cstr_table_match
    testl %eax, %eax
    jz Llgt_p2_hid
    leal -1(%rax), %ecx
    cmpl $5, %ecx
    jb Llgt_p2_tbl
    cmpl $6, %eax
    je Llgt_p2_kctx
    cmpl $7, %eax
    jne Llgt_p2
    leaq 240(%rbp), %rdi
    call l_toml_kind_from_val
    movl %eax, (432 + OFF_ME_KIND)(%rbp)
    jmp Llgt_p2
Llgt_p2_hid:
    leaq 240(%rbp), %rdi
    movl $CAT_S_true, %esi
    call pm_scmp
    testl %eax, %eax
    jnz Llgt_p2
    movl $1, %r15d
    jmp Llgt_p2
Llgt_p2_tbl:
    leaq Lp2_flds(%rip), %r8
    movzwl (%r8,%rcx,4), %eax
    movzwl 2(%r8,%rcx,4), %edx
    leaq (%rbp,%rax), %rdi
    leaq 240(%rbp), %rsi
    call pm_scpy
    jmp Llgt_p2
Llgt_p2_kctx:
    leaq 240(%rbp), %rdi
    call atol@PLT
    testq %rax, %rax
    jz Llgt_p2
    movl %eax, (432 + OFF_ME_CTXW)(%rbp)
    jmp Llgt_p2
Llgt_p2_eof:
    testl %r14d, %r14d
    jz Llgt_free
    movq %rbx, %rdi
    movq %rbp, %rsi
    movl %r15d, %edx
    call l_grok_flush_cur
Llgt_free:
    movq %r12, %rdi
    movq %r13, %rsi
    call pm_zero_free
Llgt_ret:
    addq $6856, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_grok_flush_cur:
    testl %edx, %edx
    jnz Lgfc_ret0
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    movq %rdi, %rbx
    movq %rsi, %rbp
    cmpb $0, 1104(%rbp)
    jz Lgfc_chk_ap
    leaq (432 + OFF_ME_PROV)(%rbp), %rdi
    leaq 1104(%rbp), %rsi
    movl $48, %edx
    call pm_scpy
    movl 8(%rbp), %r12d
    xorl %r13d, %r13d
Lgfc_pl:
    cmpl %r12d, %r13d
    jae Lgfc_chk_ap
    imulq $SZ_GP, %r13, %r14
    leaq 1200(%rbp,%r14), %r14
    leaq OFF_GP_NAME(%r14), %rdi
    leaq 1104(%rbp), %rsi
    call strcmp@PLT
    testl %eax, %eax
    jnz Lgfc_pnx
    cmpb $0, (432 + OFF_ME_URL)(%rbp)
    jnz Lgfc_pe
    leaq (432 + OFF_ME_URL)(%rbp), %rdi
    leaq OFF_GP_URL(%r14), %rsi
    movl $160, %edx
    call pm_scpy
Lgfc_pe:
    cmpb $0, (432 + OFF_ME_ENVK)(%rbp)
    jnz Lgfc_pk
    leaq (432 + OFF_ME_ENVK)(%rbp), %rdi
    leaq OFF_GP_ENVK(%r14), %rsi
    movl $48, %edx
    call pm_scpy
Lgfc_pk:
    cmpl $0, (432 + OFF_ME_KIND)(%rbp)
    jnz Lgfc_chk_ap
    movl OFF_GP_KIND(%r14), %eax
    movl %eax, (432 + OFF_ME_KIND)(%rbp)
    jmp Lgfc_chk_ap
Lgfc_pnx:
    incl %r13d
    jmp Lgfc_pl
Lgfc_chk_ap:
    cmpb $0, 1152(%rbp)
    jz Lgfc_defp
    cmpb $0, (432 + OFF_ME_PROV)(%rbp)
    jnz Lgfc_ap_find
    leaq (432 + OFF_ME_PROV)(%rbp), %rdi
    leaq 1152(%rbp), %rsi
    movl $48, %edx
    call pm_scpy
Lgfc_ap_find:
    movl 12(%rbp), %r12d
    xorl %r13d, %r13d
Lgfc_al:
    cmpl %r12d, %r13d
    jae Lgfc_defp
    imulq $SZ_GA, %r13, %r14
    leaq 5424(%rbp,%r14), %r14
    leaq OFF_GA_NAME(%r14), %rdi
    leaq 1152(%rbp), %rsi
    call strcmp@PLT
    testl %eax, %eax
    jnz Lgfc_anx
    leaq (432 + OFF_ME_ACMD)(%rbp), %rdi
    leaq OFF_GA_CMD(%r14), %rsi
    movl $128, %edx
    call pm_scpy
    movb $PM_AUTH_GROK_CMD_V, (432 + OFF_ME_ASRC)(%rbp)
    jmp Lgfc_defp
Lgfc_anx:
    incl %r13d
    jmp Lgfc_al
Lgfc_defp:
    cmpl $0, (432 + OFF_ME_KIND)(%rbp)
    jnz Lgfc_defp2
    movl $2, (432 + OFF_ME_KIND)(%rbp)
Lgfc_defp2:
    cmpb $0, (432 + OFF_ME_PROV)(%rbp)
    jnz Lgfc_chkdef
    leaq (432 + OFF_ME_PROV)(%rbp), %rdi
    movl $CAT_S_src_grok, %esi
    movl $48, %edx
    call pm_scpy_id
Lgfc_chkdef:
    cmpb $0, 1024(%rbp)
    jz Lgfc_up
    leaq (432 + OFF_ME_ID)(%rbp), %rdi
    leaq 1024(%rbp), %rsi
    call strcmp@PLT
    testl %eax, %eax
    jnz Lgfc_up
    movb $1, (432 + OFF_ME_DEF)(%rbp)
Lgfc_up:
    movq %rbx, %rdi
    leaq 432(%rbp), %rsi
    call l_cat_upsert
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
Lgfc_ret0:
    ret

.p2align 4
l_has_substr_id:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movq %rsi, %r12
    movl %ecx, %r13d
    movl %edx, %edi
    call pm_sp
    movq %rbx, %rdi
    movq %r12, %rsi
    movq %rax, %rdx
    movq %r13, %rcx
    popq %r13
    popq %r12
    popq %rbx
    jmp pm_neon_find_substr

.p2align 4
l_load_opencode_cfg:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $744, %rsp
    movq %rsp, %rbp
    movq %rdi, %rbx
    movq %rsi, %rdi
    leaq 0(%rbp), %rsi
    call l_read_home_file
    testq %rax, %rax
    jz Lloc_ret
    movq %rax, %r12
    movq %r12, %rdi
    movq 0(%rbp), %rsi
    call l_strip_jsonc
    leaq 16(%rbp), %rdi
    movl $0x20000, %esi
    movq %r12, %rdx
    movq 0(%rbp), %rcx
    call pm_parse_json_obj
    testq %rax, %rax
    jz Lloc_clean
    movq %rax, %rdi
    movl $CAT_S_j_prov, %esi
    call pm_jog
    testq %rax, %rax
    jz Lloc_clean
    cmpl $5, OFF_JVAL_TYPE(%rax)
    jne Lloc_clean
    movq OFF_JVAL_OBJ_ENTRIES(%rax), %r13
    movq OFF_JVAL_OBJ_COUNT(%rax), %r14
    xorl %r15d, %r15d
Lloc_pl:
    cmpq %r14, %r15
    jae Lloc_clean
    leaq (%r15,%r15,2), %rax
    leaq (%r13,%rax,8), %rax
    movq %rax, 704(%rbp)
    movq OFF_JKV_VAL(%rax), %rdi
    testq %rdi, %rdi
    jz Lloc_pnx
    cmpl $5, OFF_JVAL_TYPE(%rdi)
    jne Lloc_pnx
    movq %rdi, 712(%rbp)
    movq $0, 48(%rbp)
    movq $0, 56(%rbp)
    movl $CAT_S_j_opts, %esi
    call pm_jog
    testq %rax, %rax
    jz Lloc_p_api
    movq %rax, %rdi
    movl $CAT_S_j_bURL, %esi
    leaq 48(%rbp), %rdx
    call pm_jgs
    testl %eax, %eax
    jnz Lloc_p_mods
Lloc_p_api:
    movq 712(%rbp), %rdi
    movl $CAT_S_j_api, %esi
    leaq 48(%rbp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lloc_pnx
Lloc_p_mods:
    movl $2, 64(%rbp)
    movq $0, 72(%rbp)
    movq $0, 80(%rbp)
    movq 712(%rbp), %rdi
    movl $CAT_S_j_npm, %esi
    leaq 72(%rbp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lloc_getm
    movq 72(%rbp), %rdi
    movq 80(%rbp), %rsi
    movl $CAT_S_anth, %edx
    movl $9, %ecx
    call l_has_substr_id
    testq %rax, %rax
    js Lloc_getm
    movl $1, 64(%rbp)
Lloc_getm:
    movq 712(%rbp), %rdi
    movl $CAT_S_j_mods, %esi
    call pm_jog
    testq %rax, %rax
    jz Lloc_pnx
    cmpl $5, OFF_JVAL_TYPE(%rax)
    jne Lloc_pnx
    movq OFF_JVAL_OBJ_ENTRIES(%rax), %rcx
    movq %rcx, 88(%rbp)
    movq OFF_JVAL_OBJ_COUNT(%rax), %rcx
    movq %rcx, 96(%rbp)
    movq $0, 104(%rbp)
Lloc_ml:
    movq 104(%rbp), %rax
    cmpq 96(%rbp), %rax
    jae Lloc_pnx
    movq 88(%rbp), %rcx
    leaq (%rax,%rax,2), %rdx
    leaq (%rcx,%rdx,8), %rax
    movq %rax, 112(%rbp)
    leaq 128(%rbp), %rdi
    movl 64(%rbp), %esi
    movl $200000, %edx
    movl $CAT_S_src_oc, %ecx
    movl $PM_AUTH_OPENCODE_V, %r8d
    call l_me_init
    movq 704(%rbp), %rax
    leaq (128 + OFF_ME_PROV)(%rbp), %rdi
    movq OFF_JKV_KEY(%rax), %rsi
    movq (OFF_JKV_KEY + 8)(%rax), %rdx
    movl $48, %ecx
    call pm_scpy_n
    movq 112(%rbp), %rax
    leaq (128 + OFF_ME_ID)(%rbp), %rdi
    movq OFF_JKV_KEY(%rax), %rsi
    movq (OFF_JKV_KEY + 8)(%rax), %rdx
    movl $80, %ecx
    call pm_scpy_n
    leaq (128 + OFF_ME_URL)(%rbp), %rdi
    movq 48(%rbp), %rsi
    movq 56(%rbp), %rdx
    movl $160, %ecx
    call pm_scpy_n
    movq %rbx, %rdi
    leaq 128(%rbp), %rsi
    call l_cat_upsert
    incq 104(%rbp)
    jmp Lloc_ml
Lloc_pnx:
    incq %r15
    jmp Lloc_pl
Lloc_clean:
    leaq 16(%rbp), %rdi
    call pm_arena_destroy
    movq %r12, %rdi
    call free@PLT
Lloc_ret:
    addq $744, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_load_opencode_slice:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $744, %rsp
    movq %rsp, %rbp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movl %r8d, 704(%rbp)
    movl %ecx, %edi
    call pm_sp
    movq %rax, %r14
    movq %rax, %rdi
    call strlen@PLT
    movq %rax, %r15
    movq %r12, %rdi
    movq %r13, %rsi
    movq %r14, %rdx
    movq %r15, %rcx
    call pm_neon_find_substr
    testq %rax, %rax
    js Llos_ret
    leaq -1(%rax,%r15), %rax
    addq %rax, %r12
    subq %rax, %r13
    movq %r12, %rdi
    movq %r13, %rsi
    call l_json_obj_span
    testq %rax, %rax
    jz Llos_ret
    movq %rax, %r13
    leaq 16(%rbp), %rdi
    movl $0x100000, %esi
    movq %r12, %rdx
    movq %r13, %rcx
    call pm_parse_json_obj
    testq %rax, %rax
    jz Llos_clean
    movq %rax, %r12
    movq $0, 48(%rbp)
    movq $0, 56(%rbp)
    movq %r12, %rdi
    movl $CAT_S_j_api, %esi
    leaq 48(%rbp), %rdx
    call pm_jgs
    movq %r12, %rdi
    movl $CAT_S_j_mods, %esi
    call pm_jog
    testq %rax, %rax
    jz Llos_clean
    cmpl $5, OFF_JVAL_TYPE(%rax)
    jne Llos_clean
    movq OFF_JVAL_OBJ_ENTRIES(%rax), %r13
    movq OFF_JVAL_OBJ_COUNT(%rax), %r14
    xorl %r15d, %r15d
Llos_ml:
    cmpq %r14, %r15
    jae Llos_clean
    leaq (%r15,%r15,2), %rax
    leaq (%r13,%rax,8), %rax
    movq OFF_JKV_VAL(%rax), %rcx
    testq %rcx, %rcx
    jz Llos_mnx
    cmpl $5, OFF_JVAL_TYPE(%rcx)
    jne Llos_mnx
    movq %rax, 64(%rbp)
    movq %rcx, 72(%rbp)
    leaq 128(%rbp), %rdi
    movl $2, %esi
    movl $200000, %edx
    movl $CAT_S_src_oc, %ecx
    movl $PM_AUTH_OPENCODE_V, %r8d
    call l_me_init
    leaq (128 + OFF_ME_PROV)(%rbp), %rdi
    movl 704(%rbp), %esi
    movl $48, %edx
    call pm_scpy_id
    movq 64(%rbp), %rax
    leaq (128 + OFF_ME_ID)(%rbp), %rdi
    movq OFF_JKV_KEY(%rax), %rsi
    movq (OFF_JKV_KEY + 8)(%rax), %rdx
    movl $80, %ecx
    call pm_scpy_n
    leaq (128 + OFF_ME_URL)(%rbp), %rdi
    movq 48(%rbp), %rsi
    movq 56(%rbp), %rdx
    movl $160, %ecx
    call pm_scpy_n
    leaq (128 + OFF_ME_ENVK)(%rbp), %rdi
    movl $CAT_S_env_oc, %esi
    movl $48, %edx
    call pm_scpy_id
    movq 72(%rbp), %rdi
    movl $CAT_S_j_prov, %esi
    call pm_jog
    testq %rax, %rax
    jz Llos_lim
    movq %rax, 80(%rbp)
    movq $0, 88(%rbp)
    movq $0, 96(%rbp)
    movq %rax, %rdi
    movl $CAT_S_j_npm, %esi
    leaq 88(%rbp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Llos_mp_api
    movq 88(%rbp), %rdi
    movq 96(%rbp), %rsi
    movl $CAT_S_goog, %edx
    movl $6, %ecx
    call l_has_substr_id
    testq %rax, %rax
    jns Llos_mnx
    movq 88(%rbp), %rdi
    movq 96(%rbp), %rsi
    movl $CAT_S_anth, %edx
    movl $9, %ecx
    call l_has_substr_id
    testq %rax, %rax
    js Llos_mp_api
    movl $1, (128 + OFF_ME_KIND)(%rbp)
Llos_mp_api:
    movq 80(%rbp), %rdi
    movq $0, 88(%rbp)
    movq $0, 96(%rbp)
    movl $CAT_S_j_api, %esi
    leaq 88(%rbp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Llos_lim
    leaq (128 + OFF_ME_URL)(%rbp), %rdi
    movq 88(%rbp), %rsi
    movq 96(%rbp), %rdx
    movl $160, %ecx
    call pm_scpy_n
Llos_lim:
    movq 72(%rbp), %rdi
    movl $CAT_S_j_lim, %esi
    call pm_jog
    testq %rax, %rax
    jz Llos_up
    movq %rax, 80(%rbp)
    movq %rax, %rdi
    movl $CAT_S_j_out, %esi
    leaq 104(%rbp), %rdx
    call pm_jgn
    testl %eax, %eax
    jz Llos_lim_ctx
    movsd 104(%rbp), %xmm0
    xorpd %xmm1, %xmm1
    ucomisd %xmm1, %xmm0
    jp Llos_lim_ctx
    je Llos_mnx
Llos_lim_ctx:
    movq 80(%rbp), %rdi
    movl $CAT_S_j_ctx, %esi
    leaq 104(%rbp), %rdx
    call pm_jgn
    testl %eax, %eax
    jz Llos_up
    cvttsd2siq 104(%rbp), %rax
    cmpq $1000, %rax
    jl Llos_up
    movl %eax, (128 + OFF_ME_CTXW)(%rbp)
Llos_up:
    movq %rbx, %rdi
    leaq 128(%rbp), %rsi
    call l_cat_upsert
Llos_mnx:
    incq %r15
    jmp Llos_ml
Llos_clean:
    leaq 16(%rbp), %rdi
    call pm_arena_destroy
Llos_ret:
    addq $744, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_load_opencode:
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $16, %rsp
    movq %rdi, %rbx
    movl $CAT_S_OC_CFGS, %edi
    call pm_sp
    movq %rax, %r12
Llo_cl:
    cmpb $0, (%r12)
    jz Llo_cache
    movq %rbx, %rdi
    movq %r12, %rsi
    call l_load_opencode_cfg
    movq %r12, %rdi
    call pm_cstr_next
    movq %rax, %r12
    jmp Llo_cl
Llo_cache:
    movl $CAT_S_oc_cache, %edi
    movq %rsp, %rsi
    call l_read_home_id
    testq %rax, %rax
    jz Llo_done
    movq %rax, %r12
    movq (%rsp), %r13
    movq %rbx, %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    movl $CAT_S_sl_oc, %ecx
    movl $CAT_S_p_oc, %r8d
    call l_load_opencode_slice
    movq %rbx, %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    movl $CAT_S_sl_ocgo, %ecx
    movl $CAT_S_p_ocgo, %r8d
    call l_load_opencode_slice
    movq %r12, %rdi
    call free@PLT
Llo_done:
    addq $16, %rsp
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
l_load_pi_models:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $744, %rsp
    movq %rsp, %rbp
    movq %rdi, %rbx
    leaq 0(%rbp), %rdi
    call l_read_pi_models_file
    testq %rax, %rax
    jz Llpm_ret
    movq %rax, %r12
    leaq 16(%rbp), %rdi
    movl $0x40000, %esi
    movq %r12, %rdx
    movq 0(%rbp), %rcx
    call pm_parse_json_obj
    testq %rax, %rax
    jz Llpm_clean
    movq %rax, %rdi
    movl $CAT_S_j_provs, %esi
    call pm_jog
    testq %rax, %rax
    jz Llpm_clean
    cmpl $5, OFF_JVAL_TYPE(%rax)
    jne Llpm_clean
    movq OFF_JVAL_OBJ_ENTRIES(%rax), %r13
    movq OFF_JVAL_OBJ_COUNT(%rax), %r14
    xorl %r15d, %r15d
Llpm_pl:
    cmpq %r14, %r15
    jae Llpm_clean
    leaq (%r15,%r15,2), %rax
    leaq (%r13,%rax,8), %rax
    movq %rax, 720(%rbp)
    movq OFF_JKV_VAL(%rax), %rdi
    testq %rdi, %rdi
    jz Llpm_pnx
    cmpl $5, OFF_JVAL_TYPE(%rdi)
    jne Llpm_pnx
    movq %rdi, 728(%rbp)
    movq $0, 48(%rbp)
    movq $0, 56(%rbp)
    movl $CAT_S_j_bUrl, %esi
    leaq 48(%rbp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Llpm_pnx
    movl $2, 64(%rbp)
    movq $0, 72(%rbp)
    movq $0, 80(%rbp)
    movq 728(%rbp), %rdi
    movl $CAT_S_j_api, %esi
    leaq 72(%rbp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Llpm_ek
    movq 72(%rbp), %rdi
    movq 80(%rbp), %rsi
    movl $CAT_S_anth, %edx
    movl $9, %ecx
    call l_has_substr_id
    testq %rax, %rax
    js Llpm_ek
    movl $1, 64(%rbp)
Llpm_ek:
    movq $0, 72(%rbp)
    movq $0, 80(%rbp)
    movq 728(%rbp), %rdi
    movl $CAT_S_j_akey, %esi
    leaq 72(%rbp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Llpm_ms
    movq 72(%rbp), %rdi
    movq 80(%rbp), %rsi
    call l_is_env_name
    testl %eax, %eax
    jnz Llpm_ms
    movq $0, 72(%rbp)
    movq $0, 80(%rbp)
Llpm_ms:
    movq 728(%rbp), %rdi
    movl $CAT_S_j_mods, %esi
    call pm_jog
    testq %rax, %rax
    jz Llpm_pnx
    cmpl $4, OFF_JVAL_TYPE(%rax)
    jne Llpm_pnx
    movq OFF_JVAL_ARR_ITEMS(%rax), %rcx
    movq %rcx, 88(%rbp)
    movq OFF_JVAL_ARR_COUNT(%rax), %rcx
    movq %rcx, 96(%rbp)
    movq $0, 104(%rbp)
Llpm_ml:
    movq 104(%rbp), %rax
    cmpq 96(%rbp), %rax
    jae Llpm_pnx
    movq 88(%rbp), %rcx
    movq (%rcx,%rax,8), %rdi
    testq %rdi, %rdi
    jz Llpm_mnx
    cmpl $5, OFF_JVAL_TYPE(%rdi)
    jne Llpm_mnx
    movq %rdi, 112(%rbp)
    movq $0, 128(%rbp)
    movq $0, 136(%rbp)
    movl $CAT_S_j_id, %esi
    leaq 128(%rbp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Llpm_mnx
    leaq 144(%rbp), %rdi
    movl 64(%rbp), %esi
    movl $200000, %edx
    movl $CAT_S_src_pi, %ecx
    movl $PM_AUTH_PI_MODELS_V, %r8d
    call l_me_init
    movq 720(%rbp), %rax
    leaq (144 + OFF_ME_PROV)(%rbp), %rdi
    movq OFF_JKV_KEY(%rax), %rsi
    movq (OFF_JKV_KEY + 8)(%rax), %rdx
    movl $48, %ecx
    call pm_scpy_n
    leaq (144 + OFF_ME_ID)(%rbp), %rdi
    movq 128(%rbp), %rsi
    movq 136(%rbp), %rdx
    movl $80, %ecx
    call pm_scpy_n
    leaq (144 + OFF_ME_URL)(%rbp), %rdi
    movq 48(%rbp), %rsi
    movq 56(%rbp), %rdx
    movl $160, %ecx
    call pm_scpy_n
    movq 72(%rbp), %rsi
    movq 80(%rbp), %rdx
    testq %rsi, %rsi
    jz Llpm_noek
    leaq (144 + OFF_ME_ENVK)(%rbp), %rdi
    movl $48, %ecx
    call pm_scpy_n
Llpm_noek:
    movq 112(%rbp), %rdi
    movl $CAT_S_j_ctxw, %esi
    leaq 120(%rbp), %rdx
    call pm_jgn
    testl %eax, %eax
    jz Llpm_up
    cvttsd2siq 120(%rbp), %rax
    cmpq $1000, %rax
    jl Llpm_up
    movl %eax, (144 + OFF_ME_CTXW)(%rbp)
Llpm_up:
    movq %rbx, %rdi
    leaq 144(%rbp), %rsi
    call l_cat_upsert
Llpm_mnx:
    incq 104(%rbp)
    jmp Llpm_ml
Llpm_pnx:
    incq %r15
    jmp Llpm_pl
Llpm_clean:
    leaq 16(%rbp), %rdi
    call pm_arena_destroy
    movq %r12, %rdi
    movq 0(%rbp), %rsi
    call pm_zero_free
Llpm_ret:
    addq $744, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_catalog_init
.p2align 4
pm_catalog_init:
    pushq %rbx
    movq %rdi, %rbx
    call pm_str_ensure
    movq %rbx, %rdi
    movl $SZ_PM_CAT, %esi
    call pm_zero
    movq %rbx, %rdi
    call l_load_builtins
    movq %rbx, %rdi
    call l_load_grok_toml
    movq %rbx, %rdi
    call l_load_opencode
    movq %rbx, %rdi
    call l_load_pi_models
    popq %rbx
    ret

.globl pm_catalog_free
.p2align 4
pm_catalog_free:
    pushq %rbx
    movq %rdi, %rbx
    movq OFF_CAT_ENT(%rbx), %rdi
    testq %rdi, %rdi
    jz Lcf_z
    call free@PLT
Lcf_z:
    movq %rbx, %rdi
    movl $SZ_PM_CAT, %esi
    call pm_zero
    popq %rbx
    ret

.globl pm_catalog_global
.p2align 4
pm_catalog_global:
    pushq %rbx
    leaq Lg_cat_init(%rip), %rbx
Lcg_chk:
    movl (%rbx), %eax
    cmpl $2, %eax
    je Lcg_ret
    testl %eax, %eax
    jnz Lcg_wait
    movl $1, %ecx
    lock cmpxchgl %ecx, (%rbx)
    jne Lcg_chk
    leaq Lg_cat(%rip), %rdi
    call pm_catalog_init
    movl $2, (%rbx)
    jmp Lcg_ret
Lcg_wait:
    call sched_yield@PLT
    jmp Lcg_chk
Lcg_ret:
    leaq Lg_cat(%rip), %rax
    popq %rbx
    ret

.globl pm_catalog_reset_global
.p2align 4
pm_catalog_reset_global:
    pushq %rbx
    leaq Lg_cat_init(%rip), %rbx
Lcrg_spin:
    movl (%rbx), %eax
    testl %eax, %eax
    jz Lcrg_done
    cmpl $1, %eax
    je Lcrg_wait
    xorl %ecx, %ecx
    lock cmpxchgl %ecx, (%rbx)
    jne Lcrg_spin
    leaq Lg_cat(%rip), %rdi
    call pm_catalog_free
    jmp Lcrg_done
Lcrg_wait:
    call sched_yield@PLT
    jmp Lcrg_spin
Lcrg_done:
    popq %rbx
    ret

.p2align 4
l_prov_matches:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    testq %r12, %r12
    jz Lpm_yes
    cmpb $0, (%r12)
    jz Lpm_yes
    leaq OFF_ME_PROV(%rbx), %rdi
    movq %r12, %rsi
    call strcasecmp@PLT
    testl %eax, %eax
    jz Lpm_yes
    leaq OFF_ME_SRC(%rbx), %rdi
    movq %r12, %rsi
    call strcasecmp@PLT
    testl %eax, %eax
    jz Lpm_yes
    movq %r12, %rdi
    movl $CAT_S_src_grok, %esi
    call pm_scasecmp
    testl %eax, %eax
    jnz Lpm_no
    leaq OFF_ME_PROV(%rbx), %rdi
    movl $CAT_S_p_xai, %esi
    call pm_scasecmp
    testl %eax, %eax
    jz Lpm_yes
Lpm_no:
    xorl %eax, %eax
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret
Lpm_yes:
    movl $1, %eax
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.globl pm_catalog_find
.p2align 4
pm_catalog_find:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $136, %rsp
    movq %rsp, %rbp
    movq %rdi, %rbx
    movq %rsi, 64(%rbp)
    movq %rdx, 72(%rbp)
    call pm_str_ensure
    testq %rbx, %rbx
    jz Lcfi_null
    movq OFF_CAT_ENT(%rbx), %r12
    movq OFF_CAT_CNT(%rbx), %r13
    testq %r13, %r13
    jz Lcfi_null
    movq 72(%rbp), %rdi
    testq %rdi, %rdi
    jz Lcfi_loop_init
    movl $0x2f, %esi
    call strchr@PLT
    testq %rax, %rax
    jz Lcfi_loop_init
    movq %rax, %rcx
    subq 72(%rbp), %rcx
    testq %rcx, %rcx
    jz Lcfi_loop_init
    cmpq $47, %rcx
    ja Lcfi_loop_init
    movq %rax, 104(%rbp)
    leaq 0(%rbp), %rdi
    movq 72(%rbp), %rsi
    movq %rcx, %rdx
    movl $48, %ecx
    call pm_scpy_n
    movq 104(%rbp), %rbx
    incq %rbx
    xorl %r14d, %r14d
Lcfi_spl:
    cmpq %r13, %r14
    jae Lcfi_loop_init
    imulq $SZ_PM_ME, %r14, %r15
    addq %r12, %r15
    leaq OFF_ME_PROV(%r15), %rdi
    leaq 0(%rbp), %rsi
    call strcasecmp@PLT
    testl %eax, %eax
    jnz Lcfi_sp_nx
    leaq OFF_ME_ID(%r15), %rdi
    movq %rbx, %rsi
    call strcasecmp@PLT
    testl %eax, %eax
    jz Lcfi_hit15
    leaq OFF_ME_WIRE(%r15), %rdi
    movq %rbx, %rsi
    call strcasecmp@PLT
    testl %eax, %eax
    jz Lcfi_hit15
Lcfi_sp_nx:
    incq %r14
    jmp Lcfi_spl
Lcfi_loop_init:
    xorl %ebx, %ebx
    movl $0, 96(%rbp)
    xorl %r14d, %r14d
Lcfi_l1:
    cmpq %r13, %r14
    jae Lcfi_chk_fb
    imulq $SZ_PM_ME, %r14, %r15
    addq %r12, %r15
    movq %r15, %rdi
    movq 64(%rbp), %rsi
    call l_prov_matches
    testl %eax, %eax
    jz Lcfi_l1_nx
    movq 72(%rbp), %rsi
    testq %rsi, %rsi
    jz Lcfi_nomod
    cmpb $0, (%rsi)
    jz Lcfi_nomod
    leaq OFF_ME_ID(%r15), %rdi
    call strcasecmp@PLT
    testl %eax, %eax
    jz Lcfi_id_hit
    leaq OFF_ME_WIRE(%r15), %rdi
    movq 72(%rbp), %rsi
    call strcasecmp@PLT
    testl %eax, %eax
    jnz Lcfi_l1_nx
    movl $1, 100(%rbp)
    jmp Lcfi_score
Lcfi_id_hit:
    movl $3, 100(%rbp)
Lcfi_score:
    leaq OFF_ME_SRC(%r15), %rdi
    movl $CAT_S_src_bi, %esi
    call pm_scmp
    movl 100(%rbp), %ecx
    testl %eax, %eax
    jz Lcfi_sc_cmp
    incl %ecx
Lcfi_sc_cmp:
    cmpl 96(%rbp), %ecx
    jbe Lcfi_l1_nx
    movl %ecx, 96(%rbp)
    movq %r15, %rbx
    jmp Lcfi_l1_nx
Lcfi_nomod:
    movq 64(%rbp), %rax
    testq %rax, %rax
    jz Lcfi_l1_nx
    cmpb $0, (%rax)
    jz Lcfi_l1_nx
    cmpb $0, OFF_ME_DEF(%r15)
    jnz Lcfi_hit15
    testq %rbx, %rbx
    jnz Lcfi_l1_nx
    movq %r15, %rbx
Lcfi_l1_nx:
    incq %r14
    jmp Lcfi_l1
Lcfi_chk_fb:
    movq %rbx, %rax
    jmp Lcfi_ret
Lcfi_hit15:
    movq %r15, %rax
    jmp Lcfi_ret
Lcfi_null:
    xorl %eax, %eax
Lcfi_ret:
    addq $136, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_catalog_apply_cfg
.p2align 4
pm_catalog_apply_cfg:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    movq %rdi, %rbx
    movq %rsi, %r12
    testq %r12, %r12
    jz Lcac_no
    call pm_str_ensure
    movq OFF_PCFG_PNAME(%r12), %r13
    movq OFF_PCFG_MODEL(%r12), %r14
    testq %r13, %r13
    jz Lcac_lookup
    movq %r13, %rdi
    movl $CAT_S_anth, %esi
    call pm_scasecmp
    testl %eax, %eax
    jnz Lcac_chk_oai
    movl $1, OFF_PCFG_KIND(%r12)
    jmp Lcac_lookup
Lcac_chk_oai:
    movq %r13, %rdi
    movl $CAT_S_oai, %esi
    call pm_scasecmp
    testl %eax, %eax
    jnz Lcac_lookup
    movl $2, OFF_PCFG_KIND(%r12)
Lcac_lookup:
    testq %r13, %r13
    jnz Lcac_do_find
    testq %r14, %r14
    jz Lcac_no
Lcac_do_find:
    movq %rbx, %rdi
    movq %r13, %rsi
    movq %r14, %rdx
    call pm_catalog_find
    movq %rax, %r15
    testq %r15, %r15
    jz Lcac_no
    cmpl $0, OFF_PCFG_KIND(%r12)
    jnz Lcac_url
    movl OFF_ME_KIND(%r15), %eax
    movl %eax, OFF_PCFG_KIND(%r12)
Lcac_url:
    cmpq $0, OFF_PCFG_URL(%r12)
    jnz Lcac_mod
    leaq OFF_ME_URL(%r15), %rax
    movq %rax, OFF_PCFG_URL(%r12)
Lcac_mod:
    leaq OFF_ME_WIRE(%r15), %rax
    movq %rax, OFF_PCFG_MODEL(%r12)
    leaq OFF_ME_PROV(%r15), %rax
    movq %rax, OFF_PCFG_PNAME(%r12)
    cmpq $0, OFF_PCFG_KEYENV(%r12)
    jnz Lcac_acmd
    cmpb $0, OFF_ME_ENVK(%r15)
    jz Lcac_acmd
    leaq OFF_ME_ENVK(%r15), %rax
    movq %rax, OFF_PCFG_KEYENV(%r12)
Lcac_acmd:
    cmpb $0, OFF_ME_ACMD(%r15)
    jz Lcac_ctx
    leaq OFF_ME_ACMD(%r15), %rax
    movq %rax, OFF_PCFG_ACMD(%r12)
Lcac_ctx:
    movl OFF_ME_CTXW(%r15), %eax
    movl %eax, OFF_PCFG_CTXW(%r12)
    movzbl OFF_ME_ASRC(%r15), %eax
    movb %al, OFF_PCFG_ASRC(%r12)
    movzbl OFF_PCFG_AFLAGS(%r12), %eax
    andl $PM_AFLAG_CLI_ENV_V, %eax
    movzbl OFF_ME_PFLAGS(%r15), %ecx
    orl %ecx, %eax
    movb %al, OFF_PCFG_AFLAGS(%r12)
    movl $1, %eax
    jmp Lcac_ret
Lcac_no:
    xorl %eax, %eax
Lcac_ret:
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
l_run_auth_cmd:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $136, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    testq %rbx, %rbx
    jz Lrac_0
    cmpb $0, (%rbx)
    jz Lrac_0
    leaq 0(%rsp), %rdi
    call pipe@PLT
    testl %eax, %eax
    jnz Lrac_0
    leaq 48(%rsp), %rdi
    call posix_spawn_file_actions_init@PLT
    leaq 48(%rsp), %rdi
    movl 0(%rsp), %esi
    call posix_spawn_file_actions_addclose@PLT
    leaq 48(%rsp), %rdi
    movl 4(%rsp), %esi
    movl $1, %edx
    call posix_spawn_file_actions_adddup2@PLT
    leaq 48(%rsp), %rdi
    movl 4(%rsp), %esi
    call posix_spawn_file_actions_addclose@PLT
    movq %rbx, 16(%rsp)
    movq $0, 24(%rsp)
    movq environ@GOTPCREL(%rip), %rax
    movq (%rax), %r9
    leaq 8(%rsp), %rdi
    movq %rbx, %rsi
    leaq 48(%rsp), %rdx
    xorl %ecx, %ecx
    leaq 16(%rsp), %r8
    call posix_spawn@PLT
    movl %eax, %ebp
    leaq 48(%rsp), %rdi
    call posix_spawn_file_actions_destroy@PLT
    movl 4(%rsp), %edi
    call close@PLT
    testl %ebp, %ebp
    jnz Lrac_cl0
    xorl %r14d, %r14d
    leaq -1(%r13), %r15
    xorl %ebp, %ebp
Lrac_rd:
    cmpq %r15, %r14
    jae Lrac_ovf_chk
    movl 0(%rsp), %edi
    leaq (%r12,%r14), %rsi
    movq %r15, %rdx
    subq %r14, %rdx
    call read@PLT
    cmpq $0, %rax
    jle Lrac_wait
    addq %rax, %r14
    jmp Lrac_rd
Lrac_ovf_chk:
    movl 0(%rsp), %edi
    leaq 32(%rsp), %rsi
    movl $1, %edx
    call read@PLT
    cmpq $0, %rax
    jle Lrac_wait
    movzbl 32(%rsp), %eax
    cmpl $0x0a, %eax
    je Lrac_ovf_chk
    cmpl $0x0d, %eax
    je Lrac_ovf_chk
    cmpl $0x20, %eax
    je Lrac_ovf_chk
    movl $1, %ebp
Lrac_wait:
    movl 0(%rsp), %edi
    call close@PLT
    movl 8(%rsp), %edi
    leaq 12(%rsp), %rsi
    xorl %edx, %edx
    call waitpid@PLT
    testl %ebp, %ebp
    jnz Lrac_ovf
Lrac_tr:
    testq %r14, %r14
    jz Lrac_term
    movzbl -1(%r12,%r14), %eax
    cmpl $0x0a, %eax
    je Lrac_tr1
    cmpl $0x0d, %eax
    je Lrac_tr1
    cmpl $0x20, %eax
    jne Lrac_term
Lrac_tr1:
    decq %r14
    jmp Lrac_tr
Lrac_term:
    movb $0, (%r12,%r14)
    movl %r14d, %eax
    jmp Lrac_ret
Lrac_ovf:
    movq %r12, %rdi
    movq %r13, %rsi
    call pm_zero
    movl $-1, %eax
    jmp Lrac_ret
Lrac_cl0:
    movl 0(%rsp), %edi
    call close@PLT
Lrac_0:
    xorl %eax, %eax
Lrac_ret:
    addq $136, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_resolve_grok_toml_key:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $424, %rsp
    movq %rsp, %rbp
    movq OFF_PCFG_PNAME(%rdi), %rax
    movq %rax, 400(%rbp)
    movq OFF_PCFG_MODEL(%rdi), %rax
    movq %rax, 408(%rbp)
    movq %rsi, %rbx
    movq %rdx, %r12
    movl $CAT_S_grok_toml, %edi
    leaq 0(%rbp), %rsi
    call l_read_home_id
    testq %rax, %rax
    jz Lrgtk_0
    movq %rax, %r13
    movq 0(%rbp), %r14
    xorl %r15d, %r15d
    movq $0, 384(%rbp)
    movb $0, (%rbx)
Lrgtk_l:
    movq %r13, %rdi
    movq %r14, %rsi
    leaq 384(%rbp), %rdx
    leaq 392(%rbp), %rcx
    call l_next_line
    testq %rax, %rax
    jz Lrgtk_done
    movq %rax, 8(%rbp)
    movq 392(%rbp), %rdi
    movq %rax, %rsi
    leaq 16(%rbp), %rdx
    movl $128, %ecx
    call l_toml_sec_name
    testl %eax, %eax
    jz Lrgtk_kv
    xorl %r15d, %r15d
    cmpl $2, %eax
    je Lrgtk_l
    cmpq $0, 400(%rbp)
    jz Lrgtk_chk_m
    leaq 16(%rbp), %rdi
    movl $CAT_S_sec_mprov, %esi
    movl $16, %edx
    call l_toml_sec_pfx
    testq %rax, %rax
    jz Lrgtk_chk_m
    movq %rax, %rdi
    movq 400(%rbp), %rsi
    call strcasecmp@PLT
    testl %eax, %eax
    jnz Lrgtk_l
    movl $1, %r15d
    jmp Lrgtk_l
Lrgtk_chk_m:
    cmpq $0, 408(%rbp)
    jz Lrgtk_l
    leaq 16(%rbp), %rdi
    movl $CAT_S_sec_mod, %esi
    movl $6, %edx
    call l_toml_sec_pfx
    testq %rax, %rax
    jz Lrgtk_l
    movq %rax, %rdi
    movq 408(%rbp), %rsi
    call strcasecmp@PLT
    testl %eax, %eax
    jnz Lrgtk_l
    movl $2, %r15d
    jmp Lrgtk_l
Lrgtk_kv:
    testl %r15d, %r15d
    jz Lrgtk_l
    movq 392(%rbp), %rdi
    movq 8(%rbp), %rsi
    leaq 144(%rbp), %rdx
    leaq 192(%rbp), %rcx
    movl $192, %r8d
    call l_toml_parse_kv
    testl %eax, %eax
    jz Lrgtk_l
    leaq 144(%rbp), %rdi
    movl $CAT_S_k_apik, %esi
    call pm_scmp
    testl %eax, %eax
    jnz Lrgtk_l
    leaq 192(%rbp), %rdi
    call strlen@PLT
    cmpq %r12, %rax
    jae Lrgtk_ovf
    movq %rbx, %rdi
    leaq 192(%rbp), %rsi
    movq %r12, %rdx
    call pm_scpy
    cmpl $2, %r15d
    je Lrgtk_done
    jmp Lrgtk_l
Lrgtk_ovf:
    movl $-1, %r15d
    jmp Lrgtk_fin
Lrgtk_done:
    xorl %r15d, %r15d
Lrgtk_fin:
    leaq 192(%rbp), %rdi
    movl $192, %esi
    call pm_zero
    movq %r13, %rdi
    movq %r14, %rsi
    call pm_zero_free
    testl %r15d, %r15d
    jz Lrgtk_len
    movq %rbx, %rdi
    movq %r12, %rsi
    call pm_zero
    movl $-1, %eax
    jmp Lrgtk_ret
Lrgtk_len:
    movq %rbx, %rdi
    call strlen@PLT
    jmp Lrgtk_ret
Lrgtk_0:
    xorl %eax, %eax
Lrgtk_ret:
    addq $424, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_try_anth_tokens:
    pushq %rbx
    movq %rdi, %rbx
    movl $CAT_S_env_atoken, %edi
    call pm_senv
    testq %rax, %rax
    jz Ltat_oa
    cmpb $0, (%rax)
    jz Ltat_oa
    orb $PM_AFLAG_BEARER_V, OFF_PCFG_AFLAGS(%rbx)
    popq %rbx
    ret
Ltat_oa:
    movl $CAT_S_env_aoauth, %edi
    call pm_senv
    testq %rax, %rax
    jz Ltat_0
    cmpb $0, (%rax)
    jnz Ltat_ret
Ltat_0:
    xorl %eax, %eax
Ltat_ret:
    popq %rbx
    ret

.globl pm_catalog_resolve_key
.p2align 4
pm_catalog_resolve_key:
    xorl %ecx, %ecx
    jmp pm_catalog_resolve_key_sig

.globl pm_catalog_resolve_key_sig
.p2align 4
pm_catalog_resolve_key_sig:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $1160, %rsp
    movq %rsp, %rbp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rcx, 112(%rbp)
    testq %r12, %r12
    jz Lrk_0
    testq %r13, %r13
    jz Lrk_0
    movb $0, (%r12)
    testq %rbx, %rbx
    jz Lrk_0
    call pm_str_ensure
    testb $PM_AFLAG_CLI_ENV_V, OFF_PCFG_AFLAGS(%rbx)
    jz Lrk_chk_authjson
    movq OFF_PCFG_KEYENV(%rbx), %rdi
    testq %rdi, %rdi
    jz Lrk_chk_authjson
    cmpb $0, (%rdi)
    jz Lrk_chk_authjson
    call getenv@PLT
    testq %rax, %rax
    jz Lrk_chk_authjson
    cmpb $0, (%rax)
    jnz Lrk_copy_ret
Lrk_chk_authjson:
    movl $CAT_S_env_only, %edi
    call pm_senv
    testq %rax, %rax
    jz Lrk_do_aj
    cmpb $0, (%rax)
    jnz Lrk_env_step
Lrk_do_aj:
    movq OFF_PCFG_PNAME(%rbx), %rax
    testq %rax, %rax
    jnz Lrk_aj_havep
    movl OFF_PCFG_KIND(%rbx), %ecx
    cmpl $1, %ecx
    je Lrk_aj_k1
    cmpl $2, %ecx
    jne Lrk_env_step
    movl $CAT_S_oai, %edi
    jmp Lrk_aj_kp
Lrk_aj_k1:
    movl $CAT_S_anth, %edi
Lrk_aj_kp:
    call pm_sp
Lrk_aj_havep:
    cmpb $0, (%rax)
    jz Lrk_env_step
    movq %rax, 104(%rbp)
    movl $1, %edi
    movl $SZ_PM_AUTH_CRED, %esi
    call calloc@PLT
    movq %rax, %r14
    testq %r14, %r14
    jz Lrk_env_step
    movq 104(%rbp), %rdi
    movq %r14, %rsi
    call pm_auth_read
    cmpl $1, %eax
    jne Lrk_aj_miss
    cmpl $2, OFF_AC_TYPE(%r14)
    je Lrk_aj_oauth
    cmpb $0, OFF_AC_KEY(%r14)
    jz Lrk_aj_empty
    leaq OFF_AC_KEY(%r14), %rdi
    movq %r14, %rsi
    movq %r12, %rdx
    movq %r13, %rcx
    call pm_auth_resolve_value
    movl %eax, %r15d
    jmp Lrk_aj_ret15
Lrk_aj_oauth:
    cmpb $0, OFF_AC_REFRESH(%r14)
    jz Lrk_aj_oa_use
    movq OFF_AC_EXPIRES(%r14), %r15
    testq %r15, %r15
    jle Lrk_aj_oa_use
    call pm_now_ms
    addq $300000, %rax
    cmpq %r15, %rax
    jl Lrk_aj_oa_use
    leaq 128(%rbp), %rdi
    movl $512, %esi
    call pm_auth_path
    cmpl $0, %eax
    jle Lrk_aj_empty
    leaq 128(%rbp), %rdi
    leaq 640(%rbp), %rsi
    movl $512, %edx
    movl $5000, %ecx
    call pm_auth_lock
    testl %eax, %eax
    jnz Lrk_aj_empty
    movq 104(%rbp), %rdi
    movq %r14, %rsi
    call pm_auth_read
    cmpl $1, %eax
    jne Lrk_aj_oa_ul_emp
    cmpl $2, OFF_AC_TYPE(%r14)
    jne Lrk_aj_oa_ul_emp
    movq OFF_AC_EXPIRES(%r14), %r15
    testq %r15, %r15
    jle Lrk_aj_oa_ul
    call pm_now_ms
    addq $300000, %rax
    cmpq %r15, %rax
    jl Lrk_aj_oa_ul
    movq 104(%rbp), %rdi
    movq %r14, %rsi
    movq 112(%rbp), %rdx
    call pm_oauth_refresh_sig
    testl %eax, %eax
    jnz Lrk_aj_oa_ul_emp
    movq 104(%rbp), %rdi
    movq %r14, %rsi
    call pm_auth_write_locked
Lrk_aj_oa_ul:
    leaq 640(%rbp), %rdi
    call pm_auth_unlock
    jmp Lrk_aj_oa_use
Lrk_aj_oa_ul_emp:
    leaq 640(%rbp), %rdi
    call pm_auth_unlock
    jmp Lrk_aj_empty
Lrk_aj_oa_use:
    leaq OFF_AC_KEY(%r14), %rdi
    call strlen@PLT
    cmpq %r13, %rax
    jae Lrk_aj_ovf
    movl %eax, %r15d
    movq %r12, %rdi
    leaq OFF_AC_KEY(%r14), %rsi
    movq %r13, %rdx
    call pm_scpy
    jmp Lrk_aj_ret15
Lrk_aj_ovf:
    movq %r12, %rdi
    movq %r13, %rsi
    call pm_zero
    movl $-1, %r15d
    jmp Lrk_aj_ret15
Lrk_aj_empty:
    xorl %r15d, %r15d
Lrk_aj_ret15:
    movq %r14, %rdi
    call pm_auth_zero_cred
    movq %r14, %rdi
    call free@PLT
    movl %r15d, %eax
    jmp Lrk_ret
Lrk_aj_miss:
    movq %r14, %rdi
    call pm_auth_zero_cred
    movq %r14, %rdi
    call free@PLT
Lrk_env_step:
    movq OFF_PCFG_KEYENV(%rbx), %rax
    testq %rax, %rax
    jz Lrk_std_env
    cmpb $0, (%rax)
    jz Lrk_std_env
    movq %rax, 104(%rbp)
    movq %rax, %rdi
    movl $CAT_S_env_anth, %esi
    call pm_scmp
    testl %eax, %eax
    jnz Lrk_env_direct
    movq %rbx, %rdi
    call l_try_anth_tokens
    testq %rax, %rax
    jnz Lrk_copy_ret
Lrk_env_direct:
    movq 104(%rbp), %rdi
    call getenv@PLT
    testq %rax, %rax
    jz Lrk_chk_eo
    cmpb $0, (%rax)
    jnz Lrk_copy_ret
    jmp Lrk_chk_eo
Lrk_std_env:
    cmpb $0, OFF_PCFG_ASRC(%rbx)
    jnz Lrk_chk_eo
    movq OFF_PCFG_PNAME(%rbx), %rax
    testq %rax, %rax
    jz Lrk_std_noname
    cmpb $0, (%rax)
    jz Lrk_std_noname
    movq %rax, 104(%rbp)
    movq %rax, %rdi
    movl $CAT_S_anth, %esi
    call pm_scasecmp
    testl %eax, %eax
    jz Lrk_std_anth
    movq 104(%rbp), %rdi
    movl $CAT_S_oai, %esi
    call pm_scasecmp
    testl %eax, %eax
    jz Lrk_std_oai
    jmp Lrk_chk_eo
Lrk_std_noname:
    movl OFF_PCFG_KIND(%rbx), %eax
    cmpl $1, %eax
    je Lrk_std_anth
    cmpl $2, %eax
    je Lrk_std_oai
    cmpl $3, %eax
    je Lrk_std_oai
    jmp Lrk_chk_eo
Lrk_std_anth:
    movq %rbx, %rdi
    call l_try_anth_tokens
    testq %rax, %rax
    jnz Lrk_copy_ret
    movl $CAT_S_env_anth, %edi
    jmp Lrk_std_get
Lrk_std_oai:
    movl $CAT_S_env_oai, %edi
Lrk_std_get:
    call pm_senv
    testq %rax, %rax
    jz Lrk_chk_eo
    cmpb $0, (%rax)
    jnz Lrk_copy_ret
Lrk_chk_eo:
    movl $CAT_S_env_only, %edi
    call pm_senv
    testq %rax, %rax
    jz Lrk_fb
    cmpb $0, (%rax)
    jnz Lrk_0
Lrk_fb:
    movzbl OFF_PCFG_ASRC(%rbx), %eax
    cmpl $PM_AUTH_GROK_CMD_V, %eax
    je Lrk_cmd
    cmpl $PM_AUTH_OPENCODE_V, %eax
    je Lrk_oc
    cmpl $PM_AUTH_GROK_TOML_V, %eax
    je Lrk_grok
    cmpl $PM_AUTH_PI_MODELS_V, %eax
    je Lrk_pi
    jmp Lrk_0
Lrk_cmd:
    movq OFF_PCFG_ACMD(%rbx), %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    call l_run_auth_cmd
    jmp Lrk_ret
Lrk_grok:
    movq %rbx, %rdi
    movq %r12, %rsi
    movq %r13, %rdx
    call l_resolve_grok_toml_key
    jmp Lrk_ret
Lrk_oc:
    movl $CAT_S_oc_auth, %edi
    leaq 0(%rbp), %rsi
    call l_read_home_id
    testq %rax, %rax
    jz Lrk_0
    movq %rax, %r14
    movq 0(%rbp), %r15
    leaq 16(%rbp), %rdi
    movl $0x20000, %esi
    movq %r14, %rdx
    movq %r15, %rcx
    call pm_parse_json_obj
    testq %rax, %rax
    jz Lrk_j_cl
    movq OFF_PCFG_PNAME(%rbx), %rsi
    testq %rsi, %rsi
    jnz Lrk_oc_g
    movq %rax, 104(%rbp)
    movl $CAT_S_p_oc, %edi
    call pm_sp
    movq %rax, %rsi
    movq 104(%rbp), %rax
Lrk_oc_g:
    movq %rax, %rdi
    call pm_json_obj_get
    testq %rax, %rax
    jz Lrk_j_cl
    movq $0, 48(%rbp)
    movq $0, 56(%rbp)
    movq %rax, %rdi
    movl $CAT_S_j_key, %esi
    leaq 48(%rbp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lrk_j_cl
    movq 48(%rbp), %rsi
    movq 56(%rbp), %rdx
    cmpq %r13, %rdx
    jae Lrk_j_ovf
    movq %r12, %rdi
    movq %r13, %rcx
    call pm_scpy_n
    jmp Lrk_j_cl
Lrk_pi:
    leaq 0(%rbp), %rdi
    call l_read_pi_models_file
    testq %rax, %rax
    jz Lrk_0
    movq %rax, %r14
    movq 0(%rbp), %r15
    leaq 16(%rbp), %rdi
    movl $0x40000, %esi
    movq %r14, %rdx
    movq %r15, %rcx
    call pm_parse_json_obj
    testq %rax, %rax
    jz Lrk_j_cl
    movq %rax, %rdi
    movl $CAT_S_j_provs, %esi
    call pm_jog
    testq %rax, %rax
    jz Lrk_j_cl
    movq OFF_PCFG_PNAME(%rbx), %rsi
    testq %rsi, %rsi
    jz Lrk_j_cl
    movq %rax, %rdi
    call pm_json_obj_get
    testq %rax, %rax
    jz Lrk_j_cl
    movq $0, 48(%rbp)
    movq $0, 56(%rbp)
    movq %rax, %rdi
    movl $CAT_S_j_akey, %esi
    leaq 48(%rbp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lrk_j_cl
    movq 48(%rbp), %rsi
    movq 56(%rbp), %rdx
    cmpq %r13, %rdx
    jae Lrk_j_ovf
    movq %r12, %rdi
    movq %r13, %rcx
    call pm_scpy_n
    movq 48(%rbp), %rdi
    movq 56(%rbp), %rsi
    call l_is_env_name
    testl %eax, %eax
    jz Lrk_j_cl
    movq %r12, %rdi
    call getenv@PLT
    testq %rax, %rax
    jz Lrk_j_cl
    cmpb $0, (%rax)
    jz Lrk_j_cl
    movq %rax, 104(%rbp)
    movq %rax, %rdi
    call strlen@PLT
    cmpq %r13, %rax
    jae Lrk_j_ovf
    movq %r12, %rdi
    movq 104(%rbp), %rsi
    movq %r13, %rdx
    call pm_scpy
Lrk_j_cl:
    movl $0, 104(%rbp)
    jmp Lrk_j_fin
Lrk_j_ovf:
    movl $-1, 104(%rbp)
Lrk_j_fin:
    leaq 16(%rbp), %rdi
    call pm_arena_destroy
    movq %r14, %rdi
    movq %r15, %rsi
    call pm_zero_free
    cmpl $0, 104(%rbp)
    jnz Lrk_ovf
    movq %r12, %rdi
    call strlen@PLT
    jmp Lrk_ret
Lrk_copy_ret:
    movq %rax, %r14
    movq %rax, %rdi
    call strlen@PLT
    cmpq %r13, %rax
    jae Lrk_ovf
    movq %r12, %rdi
    movq %r14, %rsi
    movq %r13, %rdx
    call pm_scpy
    movq %r12, %rdi
    call strlen@PLT
    jmp Lrk_ret
Lrk_ovf:
    movq %r12, %rdi
    movq %r13, %rsi
    call pm_zero
    movl $-1, %eax
    jmp Lrk_ret
Lrk_0:
    xorl %eax, %eax
Lrk_ret:
    addq $1160, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_catalog_print_models
.p2align 4
pm_catalog_print_models:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $40, %rsp
    movq %rsp, %rbp
    testq %rdi, %rdi
    jz Lcpm_done
    movl %esi, %ebx
    movq %rdi, %r12
    call pm_str_ensure
    movq OFF_CAT_CNT(%r12), %r13
    movq OFF_CAT_ENT(%r12), %r12
    xorl %r14d, %r14d
Lcpm_l:
    cmpq %r13, %r14
    jae Lcpm_done
    imulq $SZ_PM_ME, %r14, %r15
    addq %r12, %r15
    movl OFF_ME_CTXW(%r15), %eax
    cmpl $1000000, %eax
    jae Lcpm_m
    xorl %edx, %edx
    movl $1000, %ecx
    divl %ecx
    movl %eax, 32(%rbp)
    movl $CAT_S_ctx_k, %edi
    call pm_sp
    movq %rax, %rdx
    leaq 0(%rbp), %rdi
    movl $20, %esi
    movl 32(%rbp), %ecx
    xorl %eax, %eax
    call snprintf@PLT
    jmp Lcpm_print
Lcpm_m:
    xorl %edx, %edx
    movl $100000, %ecx
    divl %ecx
    xorl %edx, %edx
    movl $10, %ecx
    divl %ecx
    movl %eax, 32(%rbp)
    movl %edx, 36(%rbp)
    movl $CAT_S_ctx_m, %edi
    call pm_sp
    movq %rax, %rdx
    leaq 0(%rbp), %rdi
    movl $20, %esi
    movl 32(%rbp), %ecx
    movl 36(%rbp), %r8d
    xorl %eax, %eax
    call snprintf@PLT
Lcpm_print:
    movl $CAT_S_list_fmt, %edi
    call pm_sp
    movl %ebx, %edi
    movq %rax, %rsi
    leaq OFF_ME_PROV(%r15), %rdx
    leaq OFF_ME_ID(%r15), %rcx
    leaq 0(%rbp), %r8
    leaq OFF_ME_SRC(%r15), %r9
    xorl %eax, %eax
    call dprintf@PLT
    incq %r14
    jmp Lcpm_l
Lcpm_done:
    addq $40, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.section .bss
.p2align 3
Lg_cat:
    .zero SZ_PM_CAT
.p2align 2
Lg_cat_init:
    .zero 4

.section .note.GNU-stack,"",@progbits

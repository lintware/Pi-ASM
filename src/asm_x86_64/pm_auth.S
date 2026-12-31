.include "pm_asm_abi_linux_x86_64.inc"
.include "pm_common_defs.inc"

.equ CMD_CACHE_MAX, 4
.equ OFF_CC_USED, 0
.equ OFF_CC_OK, 4
.equ OFF_CC_CMD, 8
.equ OFF_CC_VAL, 264
.equ SZ_CC_SLOT, 8464

.equ LOCK_SLOT_MAX, 8
.equ OFF_LS_USED, 0
.equ OFF_LS_STOP, 4
.equ OFF_LS_DEV, 8
.equ OFF_LS_INO, 16
.equ OFF_LS_TH, 24
.equ OFF_LS_PATH, 32
.equ SZ_LOCK_SLOT, 1088

.equ LX_OFF_STAT_DEV, 0
.equ LX_OFF_STAT_INO, 8
.equ LX_SYS_S_IFLNK, 40960
.equ LX_SYS_WNOHANG, 1

.section .rodata
.p2align 1
Ldec_prov_tbl:
    .short OFF_PM_ID, 32
    .short OFF_PM_NAME, 40
    .short OFF_PM_MODEL, 64
    .short OFF_PM_URL, 128
    .short OFF_PM_ENVK, 40

.section .text

.p2align 4
l_rand_u32:
    pushq %rbx
    subq $16, %rsp
    movl $0, (%rsp)
    xorl %ebx, %ebx
Lru_l:
    cmpq $4, %rbx
    jae Lru_done
    leaq (%rsp,%rbx), %rdi
    movl $4, %esi
    subq %rbx, %rsi
    xorl %edx, %edx
    call getrandom@PLT
    testq %rax, %rax
    jg Lru_adv
    je Lru_done
    call __errno_location@PLT
    cmpl $SYS_EINTR, (%rax)
    je Lru_l
    jmp Lru_done
Lru_adv:
    addq %rax, %rbx
    jmp Lru_l
Lru_done:
    movl (%rsp), %eax
    addq $16, %rsp
    popq %rbx
    ret

.p2align 4
l_lock_spin_acq:
    leaq Llock_tbl_spin(%rip), %rcx
    movl $1, %edx
Llsa_try:
    xorl %eax, %eax
    lock cmpxchgl %edx, (%rcx)
    jz Llsa_ok
    pause
    jmp Llsa_try
Llsa_ok:
    ret

.p2align 4
l_lock_spin_rel:
    movl $0, Llock_tbl_spin(%rip)
    ret

.p2align 4
l_lock_renew_fn:
    pushq %rbx
    pushq %r12
    subq $152, %rsp
    movq %rdi, %rbx
    call pm_now_ms
    movq %rax, %r12
Llr_loop:
    movl OFF_LS_STOP(%rbx), %eax
    testl %eax, %eax
    jne Llr_done
    movl $2000, %edi
    call usleep@PLT
    movl OFF_LS_STOP(%rbx), %eax
    testl %eax, %eax
    jne Llr_done
    call pm_now_ms
    movq %rax, %rcx
    subq %r12, %rcx
    cmpq $5000, %rcx
    jb Llr_loop
    movq %rax, %r12
    leaq OFF_LS_PATH(%rbx), %rdi
    movq %rsp, %rsi
    call lstat@PLT
    testl %eax, %eax
    jne Llr_done
    movq LX_OFF_STAT_DEV(%rsp), %rax
    cmpq OFF_LS_DEV(%rbx), %rax
    jne Llr_done
    movq LX_OFF_STAT_INO(%rsp), %rax
    cmpq OFF_LS_INO(%rbx), %rax
    jne Llr_done
    leaq OFF_LS_PATH(%rbx), %rdi
    xorl %esi, %esi
    call utimes@PLT
    jmp Llr_loop
Llr_done:
    xorl %eax, %eax
    addq $152, %rsp
    popq %r12
    popq %rbx
    ret

.p2align 4
l_decode_prov:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %r12, %rdi
    movl $SZ_PM_PMETA, %esi
    call pm_zero
    movzbl (%rbx), %eax
    movl %eax, OFF_PM_KIND(%r12)
    movzbl 1(%rbx), %eax
    movl %eax, OFF_PM_FLAGS(%r12)
    movzwl 2(%rbx), %eax
    imull $1000, %eax, %eax
    movl %eax, OFF_PM_CTXW(%r12)
    addq $4, %rbx
    leaq Ldec_prov_tbl(%rip), %r13
    movl $5, %r14d
Ldp_l:
    movzwl (%r13), %eax
    movzwl 2(%r13), %edx
    addq $4, %r13
    leaq (%r12,%rax), %rdi
    movq %rbx, %rsi
    call pm_scpy
    movq %rbx, %rdi
    call pm_cstr_next
    movq %rax, %rbx
    decl %r14d
    jne Ldp_l
    addq $8, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_auth_provider_count
.p2align 4
pm_auth_provider_count:
    movl $PM_AUTH_PROV_COUNT, %eax
    ret

.globl pm_auth_provider_get
.p2align 4
pm_auth_provider_get:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    movq %rdi, %rbx
    movq %rsi, %r12
    testq %r12, %r12
    je Lapg_no
    cmpq $PM_AUTH_PROV_COUNT, %rbx
    jae Lapg_no
    call pm_str_ensure
    movl $AS_PROV_TBL, %edi
    call pm_sp
    movq %rax, %r13
    xorl %r14d, %r14d
Lapg_sk:
    cmpq %rbx, %r14
    jae Lapg_dec
    movzbl (%r13), %eax
    cmpl $0xff, %eax
    je Lapg_no
    addq $4, %r13
    movl $5, %r15d
Lapg_sks:
    movq %r13, %rdi
    call pm_cstr_next
    movq %rax, %r13
    decl %r15d
    jne Lapg_sks
    incq %r14
    jmp Lapg_sk
Lapg_dec:
    movzbl (%r13), %eax
    cmpl $0xff, %eax
    je Lapg_no
    movq %r13, %rdi
    movq %r12, %rsi
    call l_decode_prov
    movl $1, %eax
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret
Lapg_no:
    xorl %eax, %eax
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_auth_provider_find
.p2align 4
pm_auth_provider_find:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $328, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    testq %rbx, %rbx
    je Lapf_no
    cmpb $0, (%rbx)
    je Lapf_no
    xorl %r13d, %r13d
    movl $-1, %r14d
Lapf_l:
    cmpq $PM_AUTH_PROV_COUNT, %r13
    jae Lapf_fb
    movq %r13, %rdi
    movq %rsp, %rsi
    call pm_auth_provider_get
    testl %eax, %eax
    je Lapf_fb
    leaq OFF_PM_ID(%rsp), %rdi
    movq %rbx, %rsi
    call strcasecmp@PLT
    testl %eax, %eax
    je Lapf_hit
    testl %r14d, %r14d
    jns Lapf_nx
    leaq OFF_PM_NAME(%rsp), %rdi
    movq %rbx, %rsi
    call strcasecmp@PLT
    testl %eax, %eax
    jne Lapf_nx
    movl %r13d, %r14d
Lapf_nx:
    incq %r13
    jmp Lapf_l
Lapf_hit:
    testq %r12, %r12
    je Lapf_hret
    movq %r12, %rdi
    movq %rsp, %rsi
    movl $SZ_PM_PMETA, %edx
    call memcpy@PLT
Lapf_hret:
    movl %r13d, %eax
    addq $328, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret
Lapf_fb:
    testl %r14d, %r14d
    js Lapf_no
    testq %r12, %r12
    je Lapf_fret
    movl %r14d, %edi
    movq %r12, %rsi
    call pm_auth_provider_get
Lapf_fret:
    movl %r14d, %eax
    addq $328, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret
Lapf_no:
    movl $-1, %eax
    addq $328, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_auth_agent_dir
.p2align 4
pm_auth_agent_dir:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    testq %rbx, %rbx
    je Laad_0
    cmpq $4, %r12
    jb Laad_0
    movb $0, (%rbx)
    call pm_str_ensure
    movl $AS_AGENT_DIR_ENV, %edi
    call pm_senv
    movq %rax, %r13
    testq %r13, %r13
    je Laad_home
    movzbl (%r13), %eax
    testl %eax, %eax
    je Laad_home
    cmpl $0x7e, %eax
    jne Laad_cp_env
    movzbl 1(%r13), %eax
    testl %eax, %eax
    je Laad_tilde
    cmpl $0x2f, %eax
    jne Laad_cp_env
Laad_tilde:
    leaq 1(%r13), %r14
    jmp Laad_join_home
Laad_cp_env:
    movq %r13, %rdi
    call strlen@PLT
    movq %rax, %r15
    cmpq %r12, %r15
    jae Laad_0
    movq %rbx, %rdi
    movq %r13, %rsi
    leaq 1(%r15), %rdx
    call memcpy@PLT
    jmp Laad_trim
Laad_home:
    movl $AS_PI_AGENT_REL, %edi
    call pm_sp
    movq %rax, %r14
Laad_join_home:
    movl $AS_HOME, %edi
    call pm_senv
    testq %rax, %rax
    je Laad_0
    cmpb $0, (%rax)
    je Laad_0
    movq %rax, %r13
    movq %r13, %rdi
    call strlen@PLT
    movq %rax, %r15
    movq %r14, %rdi
    call strlen@PLT
    movq %rax, %rbp
    movq %r15, %rax
    addq %rbp, %rax
    jc Laad_0
    cmpq %r12, %rax
    jae Laad_0
    movq %rbx, %rdi
    movq %r13, %rsi
    movq %r15, %rdx
    call memcpy@PLT
    leaq (%rbx,%r15), %rdi
    movq %r14, %rsi
    leaq 1(%rbp), %rdx
    call memcpy@PLT
Laad_trim:
    movq %rbx, %rdi
    call strlen@PLT
    movq %rax, %r15
Laad_tl:
    cmpq $1, %r15
    jbe Laad_ret
    leaq -1(%r15), %rax
    cmpb $0x2f, (%rbx,%rax)
    jne Laad_ret
    movb $0, (%rbx,%rax)
    movq %rax, %r15
    jmp Laad_tl
Laad_ret:
    movl %r15d, %eax
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Laad_0:
    testq %rbx, %rbx
    je Laad_0r
    testq %r12, %r12
    je Laad_0r
    movb $0, (%rbx)
Laad_0r:
    xorl %eax, %eax
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_auth_path
.p2align 4
pm_auth_path:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    movq %rdi, %rbx
    movq %rsi, %r12
    testq %rbx, %rbx
    je Lap_0
    cmpq $16, %r12
    jb Lap_0
    movq %rbx, %rdi
    movq %r12, %rsi
    call pm_auth_agent_dir
    testl %eax, %eax
    je Lap_0
    movl %eax, %r13d
    movl $AS_AUTH_FILE, %edi
    call pm_sp
    movq %rax, %r14
    movq %r14, %rdi
    call strlen@PLT
    movq %rax, %r15
    leaq (%r13,%r15), %rax
    cmpq %r12, %rax
    jae Lap_0
    leaq (%rbx,%r13), %rdi
    movq %r14, %rsi
    leaq 1(%r15), %rdx
    call memcpy@PLT
    leal (%r13,%r15), %eax
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret
Lap_0:
    testq %rbx, %rbx
    je Lap_0r
    testq %r12, %r12
    je Lap_0r
    movb $0, (%rbx)
Lap_0r:
    xorl %eax, %eax
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
l_mkdir_p_0700:
    pushq %rbx
    pushq %r12
    subq $1032, %rsp
    movq %rdi, %rbx
    testq %rbx, %rbx
    je Lmp_ret
    cmpb $0, (%rbx)
    je Lmp_ret
    movq %rbx, %rdi
    call strlen@PLT
    cmpq $1024, %rax
    jae Lmp_ret
    movq %rsp, %rdi
    movq %rbx, %rsi
    movl $1024, %edx
    call pm_scpy
    movl $1, %r12d
Lmp_l:
    movzbl (%rsp,%r12), %eax
    testl %eax, %eax
    je Lmp_fin
    cmpl $0x2f, %eax
    jne Lmp_nx
    movb $0, (%rsp,%r12)
    movq %rsp, %rdi
    movl $0x1c0, %esi
    call mkdir@PLT
    movb $0x2f, (%rsp,%r12)
Lmp_nx:
    incq %r12
    jmp Lmp_l
Lmp_fin:
    movq %rsp, %rdi
    movl $0x1c0, %esi
    call mkdir@PLT
    testl %eax, %eax
    jne Lmp_ret
    movq %rsp, %rdi
    movl $0x1c0, %esi
    call chmod@PLT
Lmp_ret:
    addq $1032, %rsp
    popq %r12
    popq %rbx
    ret

.p2align 4
l_mkdir_parent_0700:
    pushq %rbx
    subq $1024, %rsp
    movq %rdi, %rbx
    movq %rsp, %rdi
    movq %rbx, %rsi
    movl $1024, %edx
    call pm_scpy
    movq %rsp, %rdi
    movl $0x2f, %esi
    call strrchr@PLT
    testq %rax, %rax
    je Lmpp_ret
    movb $0, (%rax)
    movq %rsp, %rdi
    call l_mkdir_p_0700
Lmpp_ret:
    addq $1024, %rsp
    popq %rbx
    ret

.globl pm_auth_lock
.p2align 4
pm_auth_lock:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $184, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movl %ecx, %r14d
    testq %rbx, %rbx
    je Lalk_fail
    testq %r12, %r12
    je Lalk_fail
    cmpq $16, %r13
    jb Lalk_fail
    call pm_str_ensure
    movq %rbx, %rdi
    call strlen@PLT
    movq %rax, %r15
    leaq 6(%r15), %rax
    cmpq %r13, %rax
    ja Lalk_fail
    cmpq $1056, %rax
    ja Lalk_fail
    movq %rbx, %rdi
    call l_mkdir_parent_0700
    movq %r12, %rdi
    movq %rbx, %rsi
    movq %r15, %rdx
    call memcpy@PLT
    movl $AS_LOCK_SFX, %edi
    call pm_sp
    leaq (%r12,%r15), %rdi
    movq %rax, %rsi
    movl $6, %edx
    call memcpy@PLT
    testl %r14d, %r14d
    jg Lalk_tmo
    movl $30000, %r14d
Lalk_tmo:
    call pm_now_ms
    movl %r14d, %ecx
    addq %rcx, %rax
    movq %rax, 160(%rsp)
Lalk_try:
    movq %r12, %rdi
    movl $0x1c0, %esi
    call mkdir@PLT
    testl %eax, %eax
    je Lalk_got
    call __errno_location@PLT
    cmpl $SYS_EEXIST, (%rax)
    jne Lalk_fail
    movq %r12, %rdi
    movq %rsp, %rsi
    call lstat@PLT
    testl %eax, %eax
    jne Lalk_wait
    movq OFF_STAT_MTIME_SEC(%rsp), %rbp
    imulq $1000, %rbp, %rbp
    call pm_now_ms
    subq %rbp, %rax
    cmpq $30000, %rax
    jle Lalk_wait
    movq %r12, %rdi
    call rmdir@PLT
    testl %eax, %eax
    je Lalk_try
Lalk_wait:
    call pm_now_ms
    cmpq 160(%rsp), %rax
    jae Lalk_fail
    movl $20000, %edi
    call usleep@PLT
    jmp Lalk_try
Lalk_got:
    movq %r12, %rdi
    movq %rsp, %rsi
    call lstat@PLT
    testl %eax, %eax
    jne Lalk_ok
    movq LX_OFF_STAT_DEV(%rsp), %rax
    movq %rax, 144(%rsp)
    movq LX_OFF_STAT_INO(%rsp), %rax
    movq %rax, 152(%rsp)
    call l_lock_spin_acq
    leaq Llock_slots(%rip), %rbp
    xorl %r15d, %r15d
Lalk_sl:
    cmpl $LOCK_SLOT_MAX, %r15d
    jae Lalk_sl_none
    imulq $SZ_LOCK_SLOT, %r15, %rax
    addq %rbp, %rax
    cmpl $0, OFF_LS_USED(%rax)
    je Lalk_sl_hit
    incl %r15d
    jmp Lalk_sl
Lalk_sl_hit:
    movq %rax, %rbp
    movl $1, OFF_LS_USED(%rbp)
    movl $0, OFF_LS_STOP(%rbp)
    movq 144(%rsp), %rax
    movq %rax, OFF_LS_DEV(%rbp)
    movq 152(%rsp), %rax
    movq %rax, OFF_LS_INO(%rbp)
    movq $0, OFF_LS_TH(%rbp)
    leaq OFF_LS_PATH(%rbp), %rdi
    movq %r12, %rsi
    movl $1056, %edx
    call pm_scpy
    call l_lock_spin_rel
    leaq OFF_LS_TH(%rbp), %rdi
    xorl %esi, %esi
    leaq l_lock_renew_fn(%rip), %rdx
    movq %rbp, %rcx
    call pthread_create@PLT
    testl %eax, %eax
    je Lalk_ok
    movq $0, OFF_LS_TH(%rbp)
    jmp Lalk_ok
Lalk_sl_none:
    call l_lock_spin_rel
Lalk_ok:
    xorl %eax, %eax
    addq $184, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lalk_fail:
    movl $-1, %eax
    addq $184, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_auth_unlock
.p2align 4
pm_auth_unlock:
    testq %rdi, %rdi
    je Lau_ret0
    cmpb $0, (%rdi)
    je Lau_ret0
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $152, %rsp
    movq %rdi, %rbx
    call l_lock_spin_acq
    leaq Llock_slots(%rip), %r12
    xorl %r13d, %r13d
    xorl %r14d, %r14d
Lau_find:
    cmpl $LOCK_SLOT_MAX, %r13d
    jae Lau_f_done
    imulq $SZ_LOCK_SLOT, %r13, %r15
    addq %r12, %r15
    cmpl $0, OFF_LS_USED(%r15)
    je Lau_fnx
    leaq OFF_LS_PATH(%r15), %rdi
    movq %rbx, %rsi
    call strcmp@PLT
    testl %eax, %eax
    jne Lau_fnx
    movq %r15, %r14
    movl $1, OFF_LS_STOP(%r14)
    jmp Lau_f_done
Lau_fnx:
    incl %r13d
    jmp Lau_find
Lau_f_done:
    call l_lock_spin_rel
    testq %r14, %r14
    je Lau_end
    movq OFF_LS_TH(%r14), %rdi
    testq %rdi, %rdi
    je Lau_chk_ino
    xorl %esi, %esi
    call pthread_join@PLT
Lau_chk_ino:
    movq OFF_LS_DEV(%r14), %r12
    movq OFF_LS_INO(%r14), %r13
    movq %rbx, %rdi
    movq %rsp, %rsi
    call lstat@PLT
    testl %eax, %eax
    jne Lau_clr
    cmpq %r12, LX_OFF_STAT_DEV(%rsp)
    jne Lau_clr
    cmpq %r13, LX_OFF_STAT_INO(%rsp)
    jne Lau_clr
    movq %rbx, %rdi
    call rmdir@PLT
Lau_clr:
    call l_lock_spin_acq
    movq %r14, %rdi
    movl $SZ_LOCK_SLOT, %esi
    call pm_zero
    call l_lock_spin_rel
Lau_end:
    addq $152, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
Lau_ret0:
    ret

.p2align 4
l_read_file_raw:
    xorl %ecx, %ecx
    jmp pm_auth_read_file_raw

.globl pm_auth_read_file_raw
.p2align 4
pm_auth_read_file_raw:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $184, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rcx, %r14
    testq %r12, %r12
    je Lrfr_nol0
    movq $0, (%r12)
Lrfr_nol0:
    testq %r13, %r13
    je Lrfr_noex
    movl $-1, (%r13)
Lrfr_noex:
    testq %r14, %r14
    jne Lrfr_open
    movl $0x400000, %r14d
Lrfr_open:
    movq %rbx, %rdi
    movl $(SYS_O_RDONLY | SYS_O_CLOEXEC), %esi
    xorl %edx, %edx
    xorl %eax, %eax
    call open@PLT
    testl %eax, %eax
    jge Lrfr_open_ok
    call __errno_location@PLT
    cmpl $SYS_ENOENT, (%rax)
    jne Lrfr_miss
    testq %r13, %r13
    je Lrfr_miss
    movl $1, (%r13)
    jmp Lrfr_miss
Lrfr_open_ok:
    movl %eax, 144(%rsp)
    movl %eax, %edi
    movq %rsp, %rsi
    call fstat@PLT
    testl %eax, %eax
    jne Lrfr_cl
    movq OFF_STAT_SIZE(%rsp), %rbp
    testq %rbp, %rbp
    jne Lrfr_sz_nz
    testq %r13, %r13
    je Lrfr_cl
    movl $1, (%r13)
    jmp Lrfr_cl
Lrfr_sz_nz:
    testq %rbp, %rbp
    jl Lrfr_cl
    cmpq %r14, %rbp
    ja Lrfr_cl
    leaq 1(%rbp), %rdi
    call malloc@PLT
    testq %rax, %rax
    je Lrfr_cl
    movq %rax, %r15
    movq $0, 160(%rsp)
Lrfr_rd:
    movq 160(%rsp), %rax
    cmpq %rbp, %rax
    jae Lrfr_eof
    movl 144(%rsp), %edi
    leaq (%r15,%rax), %rsi
    movq %rbp, %rdx
    subq %rax, %rdx
    call read@PLT
    testq %rax, %rax
    jg Lrfr_rd_add
    je Lrfr_eof
    call __errno_location@PLT
    cmpl $SYS_EINTR, (%rax)
    je Lrfr_rd
    movq %r15, %rdi
    movq %rbp, %rsi
    call pm_zero_free
    jmp Lrfr_cl
Lrfr_rd_add:
    addq %rax, 160(%rsp)
    jmp Lrfr_rd
Lrfr_eof:
    movq 160(%rsp), %rbp
    movb $0, (%r15,%rbp)
    movl 144(%rsp), %edi
    call close@PLT
    cmpq $3, %rbp
    jb Lrfr_nobom
    movzbl (%r15), %eax
    cmpl $0xef, %eax
    jne Lrfr_nobom
    movzbl 1(%r15), %eax
    cmpl $0xbb, %eax
    jne Lrfr_nobom
    movzbl 2(%r15), %eax
    cmpl $0xbf, %eax
    jne Lrfr_nobom
    subq $3, %rbp
    movq %r15, %rdi
    leaq 3(%r15), %rsi
    leaq 1(%rbp), %rdx
    call memmove@PLT
Lrfr_nobom:
    testq %r12, %r12
    je Lrfr_nol1
    movq %rbp, (%r12)
Lrfr_nol1:
    testq %r13, %r13
    je Lrfr_okret
    movl $0, (%r13)
Lrfr_okret:
    movq %r15, %rax
    addq $184, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lrfr_cl:
    movl 144(%rsp), %edi
    call close@PLT
Lrfr_miss:
    xorl %eax, %eax
    addq $184, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_is_all_ws:
    xorl %edx, %edx
Liaw_l:
    cmpq %rsi, %rdx
    jae Liaw_yes
    movzbl (%rdi,%rdx), %eax
    cmpl $0x20, %eax
    je Liaw_nx
    cmpl $0x09, %eax
    je Liaw_nx
    cmpl $0x0a, %eax
    je Liaw_nx
    cmpl $0x0d, %eax
    jne Liaw_no
Liaw_nx:
    incq %rdx
    jmp Liaw_l
Liaw_yes:
    movl $1, %eax
    ret
Liaw_no:
    xorl %eax, %eax
    ret

.p2align 4
l_jgs_cp:
    pushq %rbx
    pushq %r12
    subq $24, %rsp
    movq %rdx, %rbx
    movq %rcx, %r12
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    je Ljgc_0
    movq (%rsp), %rsi
    movq 8(%rsp), %rdx
    cmpq %r12, %rdx
    jae Ljgc_ovf
    movq %rbx, %rdi
    movq %r12, %rcx
    call pm_scpy_n
    movl $1, %eax
    addq $24, %rsp
    popq %r12
    popq %rbx
    ret
Ljgc_0:
    xorl %eax, %eax
    addq $24, %rsp
    popq %r12
    popq %rbx
    ret
Ljgc_ovf:
    movl $-1, %eax
    addq $24, %rsp
    popq %r12
    popq %rbx
    ret

.p2align 4
l_parse_cred_obj:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $56, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %r12, %rdi
    movl $SZ_PM_AUTH_CRED, %esi
    call pm_zero
    movq %rbx, %rdi
    movl $AS_K_TYPE, %esi
    movq %rsp, %rdx
    call pm_jgs
    testl %eax, %eax
    je Lpco_0
    movq (%rsp), %rdi
    movq 8(%rsp), %rsi
    movl $AS_V_API_KEY, %edx
    call pm_seq
    testl %eax, %eax
    je Lpco_chk_oa
    movl $1, OFF_AC_TYPE(%r12)
    movq %rbx, %rdi
    movl $AS_K_KEY, %esi
    leaq OFF_AC_KEY(%r12), %rdx
    movl $PM_AUTH_KEY_MAX_V, %ecx
    call l_jgs_cp
    testl %eax, %eax
    js Lpco_ovf
    movq %rbx, %rdi
    movl $AS_K_ENV, %esi
    call pm_jog
    testq %rax, %rax
    je Lpco_ok
    cmpl $5, OFF_JVAL_TYPE(%rax)
    jne Lpco_ok
    movq OFF_JVAL_OBJ_ENTRIES(%rax), %r13
    movq OFF_JVAL_OBJ_COUNT(%rax), %r14
    xorl %r15d, %r15d
    xorl %ebp, %ebp
Lpco_el:
    cmpq %r14, %r15
    jae Lpco_edone
    leaq (%r15,%r15,2), %rax
    leaq (%r13,%rax,8), %rax
    movq %rax, 16(%rsp)
    movq OFF_JKV_VAL(%rax), %rcx
    testq %rcx, %rcx
    je Lpco_enx
    cmpl $3, OFF_JVAL_TYPE(%rcx)
    jne Lpco_enx
    cmpl $PM_AUTH_MAX_ENV_V, %ebp
    jae Lpco_ovf
    cmpq $48, (OFF_JKV_KEY + 8)(%rax)
    jae Lpco_ovf
    cmpq $PM_AUTH_ENV_VAL_MAX_V, (OFF_JVAL_STR + 8)(%rcx)
    jae Lpco_ovf
    movq %rcx, 24(%rsp)
    movl %ebp, %edx
    imulq $SZ_PM_AUTH_ENV, %rdx, %rdx
    leaq OFF_AC_ENV(%r12,%rdx), %rdx
    movq %rdx, 32(%rsp)
    leaq OFF_AE_NAME(%rdx), %rdi
    movq OFF_JKV_KEY(%rax), %rsi
    movq (OFF_JKV_KEY + 8)(%rax), %rdx
    movl $48, %ecx
    call pm_scpy_n
    movq 32(%rsp), %rdi
    addq $OFF_AE_VAL, %rdi
    movq 24(%rsp), %rax
    movq OFF_JVAL_STR(%rax), %rsi
    movq (OFF_JVAL_STR + 8)(%rax), %rdx
    movl $PM_AUTH_ENV_VAL_MAX_V, %ecx
    call pm_scpy_n
    incl %ebp
Lpco_enx:
    incq %r15
    jmp Lpco_el
Lpco_edone:
    movl %ebp, OFF_AC_ENV_CNT(%r12)
    jmp Lpco_ok
Lpco_chk_oa:
    movq (%rsp), %rdi
    movq 8(%rsp), %rsi
    movl $AS_V_OAUTH, %edx
    call pm_seq
    testl %eax, %eax
    je Lpco_0
    movl $2, OFF_AC_TYPE(%r12)
    movq %rbx, %rdi
    movl $AS_K_ACCESS, %esi
    leaq OFF_AC_KEY(%r12), %rdx
    movl $PM_AUTH_KEY_MAX_V, %ecx
    call l_jgs_cp
    testl %eax, %eax
    js Lpco_ovf
    movq %rbx, %rdi
    movl $AS_K_REFRESH, %esi
    leaq OFF_AC_REFRESH(%r12), %rdx
    movl $PM_AUTH_REF_MAX_V, %ecx
    call l_jgs_cp
    testl %eax, %eax
    js Lpco_ovf
    movq %rbx, %rdi
    movl $AS_K_EXPIRES, %esi
    movq %rsp, %rdx
    call pm_jgn
    testl %eax, %eax
    je Lpco_oa_cid
    cvttsd2siq (%rsp), %rax
    movq %rax, OFF_AC_EXPIRES(%r12)
Lpco_oa_cid:
    movq %rbx, %rdi
    movl $AS_K_CLIENT_ID, %esi
    leaq OFF_AC_EXTRA_ID(%r12), %rdx
    movl $128, %ecx
    call l_jgs_cp
    testl %eax, %eax
    js Lpco_ovf
    jne Lpco_oa_sc
    movq %rbx, %rdi
    movl $AS_K_ACCT_ID, %esi
    leaq OFF_AC_EXTRA_ID(%r12), %rdx
    movl $128, %ecx
    call l_jgs_cp
    testl %eax, %eax
    js Lpco_ovf
Lpco_oa_sc:
    movq %rbx, %rdi
    movl $AS_K_SCOPE, %esi
    leaq OFF_AC_EXTRA_SC(%r12), %rdx
    movl $PM_AUTH_SCOPE_MAX_V, %ecx
    call l_jgs_cp
    testl %eax, %eax
    js Lpco_ovf
    jne Lpco_ok
    movq %rbx, %rdi
    movl $AS_K_SCOPES, %esi
    call pm_jog
    testq %rax, %rax
    je Lpco_ok
    cmpl $4, OFF_JVAL_TYPE(%rax)
    jne Lpco_ok
    movq OFF_JVAL_ARR_ITEMS(%rax), %r13
    movq OFF_JVAL_ARR_COUNT(%rax), %r14
    xorl %r15d, %r15d
    xorl %ebp, %ebp
    leaq OFF_AC_EXTRA_SC(%r12), %rax
    movq %rax, 16(%rsp)
Lpco_scl:
    cmpq %r14, %r15
    jae Lpco_sc_done
    movq (%r13,%r15,8), %rax
    testq %rax, %rax
    je Lpco_sc_nx
    cmpl $3, OFF_JVAL_TYPE(%rax)
    jne Lpco_sc_nx
    movq OFF_JVAL_STR(%rax), %rsi
    movq (OFF_JVAL_STR + 8)(%rax), %rdx
    testq %rdx, %rdx
    je Lpco_sc_nx
    testq %rbp, %rbp
    je Lpco_sc_cp
    leaq 1(%rbp), %rcx
    cmpq $PM_AUTH_SCOPE_MAX_V, %rcx
    jae Lpco_ovf
    movq 16(%rsp), %rax
    movb $0x20, (%rax,%rbp)
    movq %rcx, %rbp
Lpco_sc_cp:
    leaq (%rbp,%rdx), %rcx
    cmpq $PM_AUTH_SCOPE_MAX_V, %rcx
    jae Lpco_ovf
    movq 16(%rsp), %rdi
    addq %rbp, %rdi
    movq %rdx, 24(%rsp)
    call memcpy@PLT
    addq 24(%rsp), %rbp
Lpco_sc_nx:
    incq %r15
    jmp Lpco_scl
Lpco_sc_done:
    movq 16(%rsp), %rax
    movb $0, (%rax,%rbp)
Lpco_ok:
    movl $1, %eax
    addq $56, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lpco_ovf:
    movq %r12, %rdi
    call pm_auth_zero_cred
    movl $-1, %eax
    addq $56, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lpco_0:
    xorl %eax, %eax
    addq $56, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_auth_zero_cred
.p2align 4
pm_auth_zero_cred:
    testq %rdi, %rdi
    je Lazc_ret
    movl $SZ_PM_AUTH_CRED, %esi
    jmp pm_zero
Lazc_ret:
    ret

.globl pm_auth_read
.p2align 4
pm_auth_read:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $1080, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    testq %r12, %r12
    je Lar_m1
    movq %r12, %rdi
    call pm_auth_zero_cred
    testq %rbx, %rbx
    je Lar_0
    cmpb $0, (%rbx)
    je Lar_0
    call pm_str_ensure
    leaq 48(%rsp), %rdi
    movl $1024, %esi
    call pm_auth_path
    testl %eax, %eax
    je Lar_m1
    leaq 48(%rsp), %rdi
    leaq 0(%rsp), %rsi
    leaq 8(%rsp), %rdx
    call l_read_file_raw
    movq %rax, %r13
    movq 0(%rsp), %r14
    testq %r13, %r13
    jne Lar_got
    cmpl $1, 8(%rsp)
    je Lar_0
    jmp Lar_m1
Lar_got:
    movq %r13, %rdi
    movq %r14, %rsi
    call l_is_all_ws
    testl %eax, %eax
    jne Lar_free0
    leaq 16(%rsp), %rdi
    xorl %esi, %esi
    movq %r13, %rdx
    movq %r14, %rcx
    call pm_parse_json_obj
    movq %rax, %rbp
    movl $-2, %r15d
    testq %rbp, %rbp
    je Lar_clean
    xorl %r15d, %r15d
    movq %rbp, %rdi
    movq %rbx, %rsi
    call pm_json_obj_get
    testq %rax, %rax
    je Lar_clean
    cmpl $5, OFF_JVAL_TYPE(%rax)
    jne Lar_clean
    movq %rax, %rdi
    movq %r12, %rsi
    call l_parse_cred_obj
    movl %eax, %r15d
Lar_clean:
    leaq 16(%rsp), %rdi
    call pm_arena_zero_destroy
    movq %r13, %rdi
    movq %r14, %rsi
    call pm_zero_free
    movl %r15d, %eax
    addq $1080, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lar_free0:
    movq %r13, %rdi
    movq %r14, %rsi
    call pm_zero_free
Lar_0:
    xorl %eax, %eax
    addq $1080, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lar_m1:
    movl $-1, %eax
    addq $1080, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_emit_scopes_arr:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rbx, %rdi
    movl $AS_J_FSCOPES, %esi
    call pm_bcs
    xorl %r13d, %r13d
Lesa_skip:
    movzbl (%r12), %eax
    testl %eax, %eax
    je Lesa_end
    cmpl $0x20, %eax
    ja Lesa_tok
    incq %r12
    jmp Lesa_skip
Lesa_tok:
    movq %r12, %r14
Lesa_te:
    movzbl (%r14), %eax
    testl %eax, %eax
    je Lesa_emit
    cmpl $0x20, %eax
    jbe Lesa_emit
    incq %r14
    jmp Lesa_te
Lesa_emit:
    testl %r13d, %r13d
    je Lesa_e0
    movq %rbx, %rdi
    movl $AS_J_ARR_SEP, %esi
    call pm_bcs
Lesa_e0:
    movl $1, %r13d
    movq %rbx, %rdi
    movq %r12, %rsi
    movq %r14, %rdx
    subq %r12, %rdx
    call pm_buf_append_json_str
    movq %r14, %r12
    jmp Lesa_skip
Lesa_end:
    movq %rbx, %rdi
    movl $0x5d, %esi
    call pm_buf_append_char
    addq $8, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
l_emit_cred_json:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    cmpl $2, OFF_AC_TYPE(%r12)
    je Lecj_oa
    movq %rbx, %rdi
    movl $AS_J_AK0, %esi
    call pm_bcs
    cmpb $0, OFF_AC_KEY(%r12)
    je Lecj_ak_env
    movq %rbx, %rdi
    movl $AS_J_FKEY, %esi
    leaq OFF_AC_KEY(%r12), %rdx
    call pm_bkv
Lecj_ak_env:
    movl OFF_AC_ENV_CNT(%r12), %r14d
    testl %r14d, %r14d
    je Lecj_end
    movq %rbx, %rdi
    movl $AS_J_FENV, %esi
    call pm_bcs
    xorl %r15d, %r15d
Lecj_el:
    cmpl %r14d, %r15d
    jae Lecj_eend
    testl %r15d, %r15d
    je Lecj_en0
    movq %rbx, %rdi
    movl $AS_J_SEP, %esi
    call pm_bcs
Lecj_en0:
    imulq $SZ_PM_AUTH_ENV, %r15, %rax
    leaq OFF_AC_ENV(%r12,%rax), %rbp
    movq %rbx, %rdi
    movl $AS_J_IND6, %esi
    leaq OFF_AE_NAME(%rbp), %rdx
    call pm_bkv
    movq %rbx, %rdi
    movl $AS_J_COL, %esi
    leaq OFF_AE_VAL(%rbp), %rdx
    call pm_bkv
    incl %r15d
    jmp Lecj_el
Lecj_eend:
    movq %rbx, %rdi
    movl $AS_J_ENV_END, %esi
    call pm_bcs
    jmp Lecj_end
Lecj_oa:
    movq %rbx, %rdi
    movl $AS_J_OA0, %esi
    call pm_bcs
    movq %rbx, %rdi
    movl $AS_J_FACC, %esi
    leaq OFF_AC_KEY(%r12), %rdx
    call pm_bkv
    movq %rbx, %rdi
    movl $AS_J_FREF, %esi
    leaq OFF_AC_REFRESH(%r12), %rdx
    call pm_bkv
    movq %rbx, %rdi
    movl $AS_J_FEXP, %esi
    call pm_bcs
    movq %rbx, %rdi
    movq OFF_AC_EXPIRES(%r12), %rsi
    call pm_buf_append_i64
    cmpb $0, OFF_AC_EXTRA_ID(%r12)
    je Lecj_oa_sc
    movl $AS_J_FCID, %r14d
    testq %r13, %r13
    je Lecj_oa_cidk
    movq %r13, %rdi
    movl $AS_CODEX_ID, %esi
    call pm_scmp
    testl %eax, %eax
    jne Lecj_oa_cidk
    movl $AS_J_FAID, %r14d
Lecj_oa_cidk:
    movq %rbx, %rdi
    movl %r14d, %esi
    leaq OFF_AC_EXTRA_ID(%r12), %rdx
    call pm_bkv
Lecj_oa_sc:
    cmpb $0, OFF_AC_EXTRA_SC(%r12)
    je Lecj_end
    testq %r13, %r13
    je Lecj_oa_sc_str
    movq %r13, %rdi
    movl $AS_OPENAI_ID, %esi
    call pm_scmp
    testl %eax, %eax
    je Lecj_oa_sc_arr
    movq %r13, %rdi
    movl $AS_CHATGPT_ID, %esi
    call pm_scmp
    testl %eax, %eax
    jne Lecj_oa_sc_str
Lecj_oa_sc_arr:
    movq %rbx, %rdi
    leaq OFF_AC_EXTRA_SC(%r12), %rsi
    call l_emit_scopes_arr
    jmp Lecj_end
Lecj_oa_sc_str:
    movq %rbx, %rdi
    movl $AS_J_FSCP, %esi
    leaq OFF_AC_EXTRA_SC(%r12), %rdx
    call pm_bkv
Lecj_end:
    movq %rbx, %rdi
    movl $AS_J_OBJ_END, %esi
    call pm_bcs
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_resolve_write_target:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $1176, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rbx, %rdi
    xorl %esi, %esi
    call realpath@PLT
    testq %rax, %rax
    je Lrwt_chk_lnk
    movq %rax, %r14
    movq %r14, %rdi
    call strlen@PLT
    cmpq %r13, %rax
    jae Lrwt_rp_err
    movq %r12, %rdi
    movq %r14, %rsi
    leaq 1(%rax), %rdx
    call memcpy@PLT
    movq %r14, %rdi
    call free@PLT
    jmp Lrwt_ok
Lrwt_rp_err:
    movq %r14, %rdi
    call free@PLT
    jmp Lrwt_err
Lrwt_chk_lnk:
    movq %rbx, %rdi
    movq %rsp, %rsi
    call lstat@PLT
    testl %eax, %eax
    jne Lrwt_orig
    movl OFF_STAT_MODE(%rsp), %eax
    andl $SYS_S_IFMT, %eax
    cmpl $LX_SYS_S_IFLNK, %eax
    jne Lrwt_orig
    movq %rbx, %rdi
    leaq 144(%rsp), %rsi
    movl $1023, %edx
    call readlink@PLT
    testq %rax, %rax
    jle Lrwt_orig
    leaq 144(%rsp), %r15
    movb $0, (%r15,%rax)
    movq %rax, %r14
    cmpb $0x2f, (%r15)
    jne Lrwt_rel
    cmpq %r13, %r14
    jae Lrwt_err
    movq %r12, %rdi
    movq %r15, %rsi
    leaq 1(%r14), %rdx
    call memcpy@PLT
    jmp Lrwt_mkp
Lrwt_rel:
    movq %rbx, %rdi
    movl $0x2f, %esi
    call strrchr@PLT
    testq %rax, %rax
    je Lrwt_orig
    subq %rbx, %rax
    incq %rax
    movq %rax, %rbp
    leaq (%rbp,%r14), %rax
    cmpq %r13, %rax
    jae Lrwt_err
    movq %r12, %rdi
    movq %rbx, %rsi
    movq %rbp, %rdx
    call memcpy@PLT
    leaq (%r12,%rbp), %rdi
    movq %r15, %rsi
    leaq 1(%r14), %rdx
    call memcpy@PLT
Lrwt_mkp:
    movq %r12, %rdi
    call l_mkdir_parent_0700
    jmp Lrwt_ok
Lrwt_orig:
    movq %rbx, %rdi
    call strlen@PLT
    cmpq %r13, %rax
    jae Lrwt_err
    movq %r12, %rdi
    movq %rbx, %rsi
    leaq 1(%rax), %rdx
    call memcpy@PLT
Lrwt_ok:
    xorl %eax, %eax
    addq $1176, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lrwt_err:
    movl $-1, %eax
    addq $1176, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_auth_atomic_write
.p2align 4
pm_auth_atomic_write:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $1088, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    call pm_str_ensure
    call getpid@PLT
    movl %eax, %r14d
    call l_rand_u32
    movl %eax, %r15d
    movl $AS_TMP_FMT, %edi
    call pm_sp
    movq %rsp, %rdi
    movl $1088, %esi
    movq %rax, %rdx
    movq %rbx, %rcx
    movl %r14d, %r8d
    movl %r15d, %r9d
    xorl %eax, %eax
    call snprintf@PLT
    testl %eax, %eax
    jle Laaw_err
    cmpl $1088, %eax
    jge Laaw_err
    movq %rsp, %rdi
    movl $(SYS_O_WRONLY | SYS_O_CREAT | SYS_O_EXCL | SYS_O_CLOEXEC), %esi
    movl $0x180, %edx
    xorl %eax, %eax
    call open@PLT
    movl %eax, %r14d
    testl %r14d, %r14d
    jl Laaw_err
    movl %r14d, %edi
    movl $0x180, %esi
    call fchmod@PLT
    movl %r14d, %edi
    movq %r12, %rsi
    movq %r13, %rdx
    call pm_write_all
    movl %eax, %r15d
    movl %r14d, %edi
    call fsync@PLT
    movl %r14d, %edi
    call close@PLT
    testl %r15d, %r15d
    jne Laaw_unlk
    movq %rsp, %rdi
    movq %rbx, %rsi
    call rename@PLT
    testl %eax, %eax
    je Laaw_ok
Laaw_unlk:
    movq %rsp, %rdi
    call unlink@PLT
Laaw_err:
    movl $-1, %eax
    addq $1088, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret
Laaw_ok:
    xorl %eax, %eax
    addq $1088, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
l_auth_modify:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $3240, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movl %edx, 12(%rsp)
    testq %rbx, %rbx
    je Lam_m1
    cmpb $0, (%rbx)
    je Lam_m1
    call pm_str_ensure
    leaq 128(%rsp), %rdi
    movl $1024, %esi
    call pm_auth_path
    testl %eax, %eax
    je Lam_m1
    cmpl $0, 12(%rsp)
    je Lam_nolock
    leaq 128(%rsp), %rdi
    leaq 1152(%rsp), %rsi
    movl $1056, %edx
    movl $30000, %ecx
    call pm_auth_lock
    testl %eax, %eax
    jne Lam_m1
    jmp Lam_read
Lam_nolock:
    leaq 128(%rsp), %rdi
    call l_mkdir_parent_0700
Lam_read:
    leaq 128(%rsp), %rdi
    leaq 0(%rsp), %rsi
    leaq 8(%rsp), %rdx
    call l_read_file_raw
    movq %rax, 80(%rsp)
    movq 0(%rsp), %rcx
    movq %rcx, 88(%rsp)
    testq %rax, %rax
    jne Lam_have_f
    cmpl $1, 8(%rsp)
    je Lam_have_f
    movl $-1, 112(%rsp)
    jmp Lam_unl
Lam_have_f:
    movq $0, 16(%rsp)
    movq $0, 24(%rsp)
    movq $0, 32(%rsp)
    movq $0, 40(%rsp)
    movq $0, 96(%rsp)
    movq 80(%rsp), %rdi
    testq %rdi, %rdi
    je Lam_build
    movq 88(%rsp), %rsi
    call l_is_all_ws
    testl %eax, %eax
    jne Lam_build
    leaq 16(%rsp), %rdi
    xorl %esi, %esi
    movq 80(%rsp), %rdx
    movq 88(%rsp), %rcx
    call pm_parse_json_obj
    movq %rax, 96(%rsp)
    testq %rax, %rax
    je Lam_broken
Lam_build:
    leaq 48(%rsp), %rdi
    movl $512, %esi
    call pm_buf_init
    leaq 48(%rsp), %rdi
    movl $AS_J_OPEN, %esi
    call pm_bcs
    movl $0, 104(%rsp)
    movl $0, 108(%rsp)
    movq 96(%rsp), %rax
    testq %rax, %rax
    je Lam_emit_new
    movq OFF_JVAL_OBJ_ENTRIES(%rax), %r13
    movq OFF_JVAL_OBJ_COUNT(%rax), %r14
    xorl %r15d, %r15d
Lam_el:
    cmpq %r14, %r15
    jae Lam_emit_new
    leaq (%r15,%r15,2), %rax
    leaq (%r13,%rax,8), %rbp
    movq %rbp, 72(%rsp)
    movq OFF_JKV_KEY(%rbp), %rdi
    movq (OFF_JKV_KEY + 8)(%rbp), %rsi
    movq %rbx, %rdx
    call pm_str_eq_c
    testl %eax, %eax
    je Lam_keep
    movl $1, 108(%rsp)
    jmp Lam_enx
Lam_keep:
    cmpl $0, 104(%rsp)
    je Lam_kn0
    leaq 48(%rsp), %rdi
    movl $AS_J_SEP, %esi
    call pm_bcs
Lam_kn0:
    movq 72(%rsp), %rbp
    leaq 48(%rsp), %rdi
    movl $AS_J_IND2, %esi
    movq OFF_JKV_KEY(%rbp), %rdx
    movq (OFF_JKV_KEY + 8)(%rbp), %rcx
    call pm_bkvn
    leaq 48(%rsp), %rdi
    movl $AS_J_COL, %esi
    call pm_bcs
    movq 72(%rsp), %rbp
    movq OFF_JKV_VAL(%rbp), %rdi
    leaq 48(%rsp), %rsi
    call pm_json_stringify
    incl 104(%rsp)
Lam_enx:
    incq %r15
    jmp Lam_el
Lam_emit_new:
    testq %r12, %r12
    je Lam_chk_del
    cmpl $0, 104(%rsp)
    je Lam_nn0
    leaq 48(%rsp), %rdi
    movl $AS_J_SEP, %esi
    call pm_bcs
Lam_nn0:
    leaq 48(%rsp), %rdi
    movl $AS_J_IND2, %esi
    movq %rbx, %rdx
    call pm_bkv
    leaq 48(%rsp), %rdi
    movl $AS_J_COL, %esi
    call pm_bcs
    leaq 48(%rsp), %rdi
    movq %r12, %rsi
    movq %rbx, %rdx
    call l_emit_cred_json
    incl 104(%rsp)
    jmp Lam_close_j
Lam_chk_del:
    cmpl $0, 108(%rsp)
    jne Lam_close_j
    movl $0, 112(%rsp)
    jmp Lam_clean_buf
Lam_close_j:
    cmpl $0, 104(%rsp)
    jne Lam_cj_ne
    leaq 48(%rsp), %rdi
    call pm_buf_clear
    leaq 48(%rsp), %rdi
    movl $AS_J_EMPTY, %esi
    call pm_bcs
    jmp Lam_write
Lam_cj_ne:
    leaq 48(%rsp), %rdi
    movl $AS_J_CLOSE, %esi
    call pm_bcs
Lam_write:
    leaq 128(%rsp), %rdi
    leaq 2208(%rsp), %rsi
    movl $1024, %edx
    call l_resolve_write_target
    movl $-1, 112(%rsp)
    testl %eax, %eax
    jne Lam_clean_buf
    leaq 2208(%rsp), %rdi
    movq (48 + OFF_BUF_DATA)(%rsp), %rsi
    movq (48 + OFF_BUF_LEN)(%rsp), %rdx
    call pm_auth_atomic_write
    testl %eax, %eax
    jne Lam_clean_buf
    xorl %eax, %eax
    testq %r12, %r12
    sete %al
    movl %eax, 112(%rsp)
Lam_clean_buf:
    leaq 48(%rsp), %rdi
    call pm_buf_zero_free
    jmp Lam_clean
Lam_broken:
    movl $-2, 112(%rsp)
Lam_clean:
    leaq 16(%rsp), %rdi
    call pm_arena_zero_destroy
    movq 80(%rsp), %rdi
    movq 88(%rsp), %rsi
    call pm_zero_free
Lam_unl:
    cmpl $0, 12(%rsp)
    je Lam_ret
    leaq 1152(%rsp), %rdi
    call pm_auth_unlock
Lam_ret:
    movl 112(%rsp), %eax
    addq $3240, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lam_m1:
    movl $-1, %eax
    addq $3240, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_auth_write
.p2align 4
pm_auth_write:
    testq %rsi, %rsi
    je Law_m1
    movl $1, %edx
    jmp l_auth_modify
Law_m1:
    movl $-1, %eax
    ret

.globl pm_auth_write_unlocked
.globl pm_auth_write_locked
.p2align 4
pm_auth_write_unlocked:
pm_auth_write_locked:
    testq %rsi, %rsi
    je Law_m1
    xorl %edx, %edx
    jmp l_auth_modify

.globl pm_auth_delete
.p2align 4
pm_auth_delete:
    xorl %esi, %esi
    movl $1, %edx
    jmp l_auth_modify

.globl pm_auth_list
.p2align 4
pm_auth_list:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $1128, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    testq %r13, %r13
    je Lal_0
    call pm_str_ensure
    leaq 96(%rsp), %rdi
    movl $1024, %esi
    call pm_auth_path
    testl %eax, %eax
    je Lal_0
    leaq 96(%rsp), %rdi
    leaq 0(%rsp), %rsi
    leaq 8(%rsp), %rdx
    call l_read_file_raw
    movq %rax, 64(%rsp)
    movq 0(%rsp), %rcx
    movq %rcx, 72(%rsp)
    testq %rax, %rax
    je Lal_0
    leaq 16(%rsp), %rdi
    xorl %esi, %esi
    movq %rax, %rdx
    movq 72(%rsp), %rcx
    call pm_parse_json_obj
    xorl %r14d, %r14d
    testq %rax, %rax
    je Lal_clean
    movq OFF_JVAL_OBJ_ENTRIES(%rax), %rcx
    movq %rcx, 80(%rsp)
    movq OFF_JVAL_OBJ_COUNT(%rax), %rcx
    movq %rcx, 88(%rsp)
    xorl %r15d, %r15d
Lal_l:
    cmpq 88(%rsp), %r15
    jae Lal_clean
    cmpq %r13, %r14
    jae Lal_clean
    movq 80(%rsp), %rcx
    leaq (%r15,%r15,2), %rax
    leaq (%rcx,%rax,8), %rbp
    testq %rbx, %rbx
    je Lal_ty
    imulq $48, %r14, %rdi
    addq %rbx, %rdi
    movq OFF_JKV_KEY(%rbp), %rsi
    movq (OFF_JKV_KEY + 8)(%rbp), %rdx
    movl $48, %ecx
    call pm_scpy_n
Lal_ty:
    testq %r12, %r12
    je Lal_inc
    movb $0, (%r12,%r14)
    movq OFF_JKV_VAL(%rbp), %rdi
    testq %rdi, %rdi
    je Lal_inc
    cmpl $5, OFF_JVAL_TYPE(%rdi)
    jne Lal_inc
    movl $AS_K_TYPE, %esi
    leaq 48(%rsp), %rdx
    call pm_jgs
    testl %eax, %eax
    je Lal_inc
    movq 48(%rsp), %rcx
    movq 56(%rsp), %rdx
    xorl %eax, %eax
    cmpq $7, %rdx
    jne Lal_to
    cmpb $0x61, (%rcx)
    jne Lal_to
    movl $1, %eax
    jmp Lal_st
Lal_to:
    cmpq $5, %rdx
    jne Lal_st
    cmpb $0x6f, (%rcx)
    jne Lal_st
    movl $2, %eax
Lal_st:
    movb %al, (%r12,%r14)
Lal_inc:
    incq %r14
    incq %r15
    jmp Lal_l
Lal_clean:
    leaq 16(%rsp), %rdi
    call pm_arena_zero_destroy
    movq 64(%rsp), %rdi
    movq 72(%rsp), %rsi
    call pm_zero_free
    movq %r14, %rax
    addq $1128, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lal_0:
    xorl %eax, %eax
    addq $1128, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_auth_reset_cmd_cache
.p2align 4
pm_auth_reset_cmd_cache:
    leaq Lcmd_cache(%rip), %rdi
    movl $(SZ_CC_SLOT * CMD_CACHE_MAX), %esi
    jmp pm_zero

.p2align 4
l_poll_in:
    pushq %rbx
    pushq %r12
    subq $8, %rsp
    movl %edi, %ebx
    movq %rsi, %r12
Lpi_l:
    call pm_now_ms
    movq %r12, %rdx
    subq %rax, %rdx
    jle Lpi_to
    movl %ebx, 0(%rsp)
    movl $SYS_POLLIN, 4(%rsp)
    movq %rsp, %rdi
    movl $1, %esi
    call poll@PLT
    testl %eax, %eax
    jg Lpi_ok
    je Lpi_to
    call __errno_location@PLT
    cmpl $SYS_EINTR, (%rax)
    je Lpi_l
    movl $-1, %eax
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret
Lpi_to:
    xorl %eax, %eax
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret
Lpi_ok:
    movl $1, %eax
    addq $8, %rsp
    popq %r12
    popq %rbx
    ret

.p2align 4
l_run_bang_cmd:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $168, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    call pm_str_ensure
    leaq Lcmd_cache(%rip), %r14
    xorl %r15d, %r15d
Lrbc_cl:
    cmpl $CMD_CACHE_MAX, %r15d
    jae Lrbc_exec
    imulq $SZ_CC_SLOT, %r15, %rbp
    addq %r14, %rbp
    cmpl $0, OFF_CC_USED(%rbp)
    je Lrbc_cnx
    leaq OFF_CC_CMD(%rbp), %rdi
    movq %rbx, %rsi
    call strcmp@PLT
    testl %eax, %eax
    jne Lrbc_cnx
    cmpl $0, OFF_CC_OK(%rbp)
    je Lrbc_fail0
    leaq OFF_CC_VAL(%rbp), %rdi
    call strlen@PLT
    cmpq %r13, %rax
    jae Lrbc_ovf
    movq %r12, %rdi
    leaq OFF_CC_VAL(%rbp), %rsi
    movq %r13, %rdx
    call pm_scpy
    movq %r12, %rdi
    call strlen@PLT
    addq $168, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lrbc_cnx:
    incl %r15d
    jmp Lrbc_cl
Lrbc_exec:
    leaq 0(%rsp), %rdi
    call pipe@PLT
    testl %eax, %eax
    jne Lrbc_fail0
    movl 0(%rsp), %edi
    movl $SYS_F_SETFD, %esi
    movl $SYS_FD_CLOEXEC, %edx
    xorl %eax, %eax
    call fcntl@PLT
    movl 4(%rsp), %edi
    movl $SYS_F_SETFD, %esi
    movl $SYS_FD_CLOEXEC, %edx
    xorl %eax, %eax
    call fcntl@PLT
    leaq 16(%rsp), %rdi
    call posix_spawn_file_actions_init@PLT
    movl $AS_DEVNULL, %edi
    call pm_sp
    movq %rax, %rbp
    leaq 16(%rsp), %rdi
    xorl %esi, %esi
    movq %rbp, %rdx
    movl $SYS_O_RDONLY, %ecx
    xorl %r8d, %r8d
    call posix_spawn_file_actions_addopen@PLT
    leaq 16(%rsp), %rdi
    movl $2, %esi
    movq %rbp, %rdx
    movl $SYS_O_WRONLY, %ecx
    xorl %r8d, %r8d
    call posix_spawn_file_actions_addopen@PLT
    leaq 16(%rsp), %rdi
    movl 0(%rsp), %esi
    call posix_spawn_file_actions_addclose@PLT
    leaq 16(%rsp), %rdi
    movl 4(%rsp), %esi
    movl $1, %edx
    call posix_spawn_file_actions_adddup2@PLT
    leaq 16(%rsp), %rdi
    movl 4(%rsp), %esi
    call posix_spawn_file_actions_addclose@PLT
    movl $AS_SH_PATH, %edi
    call pm_sp
    movq %rax, %rbp
    movl $AS_SH_C, %edi
    call pm_sp
    movq %rbp, 96(%rsp)
    movq %rax, 104(%rsp)
    movq %rbx, 112(%rsp)
    movq $0, 120(%rsp)
    leaq 8(%rsp), %rdi
    movq %rbp, %rsi
    leaq 16(%rsp), %rdx
    xorl %ecx, %ecx
    leaq 96(%rsp), %r8
    movq environ@GOTPCREL(%rip), %rax
    movq (%rax), %r9
    call posix_spawn@PLT
    movl %eax, %r15d
    leaq 16(%rsp), %rdi
    call posix_spawn_file_actions_destroy@PLT
    movl 4(%rsp), %edi
    call close@PLT
    testl %r15d, %r15d
    jne Lrbc_clpipe
    call pm_now_ms
    addq $10000, %rax
    movq %rax, 136(%rsp)
    xorl %r15d, %r15d
    leaq -1(%r13), %rax
    movq %rax, 144(%rsp)
    movl $0, 152(%rsp)
Lrbc_rd:
    cmpq 144(%rsp), %r15
    jae Lrbc_rd_ovfchk
    movl 0(%rsp), %edi
    movq 136(%rsp), %rsi
    call l_poll_in
    testl %eax, %eax
    je Lrbc_to
    js Lrbc_wait
    movl 0(%rsp), %edi
    leaq (%r12,%r15), %rsi
    movq 144(%rsp), %rdx
    subq %r15, %rdx
    call read@PLT
    testq %rax, %rax
    jg Lrbc_rd_adv
    je Lrbc_wait
    call __errno_location@PLT
    cmpl $SYS_EINTR, (%rax)
    je Lrbc_rd
    jmp Lrbc_wait
Lrbc_rd_adv:
    addq %rax, %r15
    jmp Lrbc_rd
Lrbc_rd_ovfchk:
    movl 0(%rsp), %edi
    movq 136(%rsp), %rsi
    call l_poll_in
    testl %eax, %eax
    je Lrbc_to
    js Lrbc_wait
    movl 0(%rsp), %edi
    leaq 128(%rsp), %rsi
    movl $1, %edx
    call read@PLT
    testq %rax, %rax
    jg Lrbc_ovf_ch
    je Lrbc_wait
    call __errno_location@PLT
    cmpl $SYS_EINTR, (%rax)
    je Lrbc_rd_ovfchk
    jmp Lrbc_wait
Lrbc_ovf_ch:
    movzbl 128(%rsp), %eax
    cmpl $0x0a, %eax
    je Lrbc_rd_ovfchk
    cmpl $0x0d, %eax
    je Lrbc_rd_ovfchk
    cmpl $0x20, %eax
    je Lrbc_rd_ovfchk
    cmpl $0x09, %eax
    je Lrbc_rd_ovfchk
    movl $2, 152(%rsp)
    jmp Lrbc_wait
Lrbc_to:
    movl $1, 152(%rsp)
    movl 8(%rsp), %edi
    movl $SYS_SIGKILL, %esi
    call kill@PLT
Lrbc_wait:
    movl 0(%rsp), %edi
    call close@PLT
    cmpl $0, 152(%rsp)
    jne Lrbc_reap_blk
Lrbc_wloop:
    movl 8(%rsp), %edi
    leaq 12(%rsp), %rsi
    movl $LX_SYS_WNOHANG, %edx
    call waitpid@PLT
    testl %eax, %eax
    jg Lrbc_reaped
    jl Lrbc_werr
    call pm_now_ms
    cmpq 136(%rsp), %rax
    jae Lrbc_wkill
    movl $20000, %edi
    call usleep@PLT
    jmp Lrbc_wloop
Lrbc_werr:
    call __errno_location@PLT
    cmpl $SYS_EINTR, (%rax)
    je Lrbc_wloop
    jmp Lrbc_reaped
Lrbc_wkill:
    movl $1, 152(%rsp)
    movl 8(%rsp), %edi
    movl $SYS_SIGKILL, %esi
    call kill@PLT
Lrbc_reap_blk:
    movl 8(%rsp), %edi
    leaq 12(%rsp), %rsi
    xorl %edx, %edx
    call waitpid@PLT
    testl %eax, %eax
    jge Lrbc_reaped
    call __errno_location@PLT
    cmpl $SYS_EINTR, (%rax)
    je Lrbc_reap_blk
Lrbc_reaped:
    cmpl $2, 152(%rsp)
    je Lrbc_ovf
    cmpl $0, 152(%rsp)
    jne Lrbc_st_fail
    movl 12(%rsp), %eax
    testl $0x7f, %eax
    jne Lrbc_st_fail
    shrl $8, %eax
    andl $0xff, %eax
    jne Lrbc_st_fail
Lrbc_tr:
    testq %r15, %r15
    je Lrbc_st_fail
    leaq -1(%r15), %rax
    movzbl (%r12,%rax), %ecx
    cmpl $0x0a, %ecx
    je Lrbc_tr1
    cmpl $0x0d, %ecx
    je Lrbc_tr1
    cmpl $0x20, %ecx
    je Lrbc_tr1
    cmpl $0x09, %ecx
    jne Lrbc_ok_store
Lrbc_tr1:
    movq %rax, %r15
    jmp Lrbc_tr
Lrbc_ok_store:
    movb $0, (%r12,%r15)
    movl $1, 152(%rsp)
    jmp Lrbc_cache_put
Lrbc_clpipe:
    movl 0(%rsp), %edi
    call close@PLT
Lrbc_st_fail:
    movq %r12, %rdi
    movq %r13, %rsi
    call pm_zero
    xorl %r15d, %r15d
    movl $0, 152(%rsp)
Lrbc_cache_put:
    xorl %ebp, %ebp
Lrbc_cp:
    cmpl $CMD_CACHE_MAX, %ebp
    jae Lrbc_ret
    movl %ebp, %eax
    imulq $SZ_CC_SLOT, %rax, %rax
    addq %r14, %rax
    cmpl $0, OFF_CC_USED(%rax)
    jne Lrbc_cpnx
    movq %rax, %rbp
    movl $1, OFF_CC_USED(%rbp)
    movl 152(%rsp), %eax
    movl %eax, OFF_CC_OK(%rbp)
    leaq OFF_CC_CMD(%rbp), %rdi
    movq %rbx, %rsi
    movl $256, %edx
    call pm_scpy
    cmpl $0, 152(%rsp)
    je Lrbc_ret
    leaq OFF_CC_VAL(%rbp), %rdi
    movq %r12, %rsi
    movl $PM_AUTH_KEY_MAX_V, %edx
    call pm_scpy
    jmp Lrbc_ret
Lrbc_cpnx:
    incl %ebp
    jmp Lrbc_cp
Lrbc_ret:
    movl %r15d, %eax
    addq $168, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lrbc_ovf:
    movq %r12, %rdi
    movq %r13, %rsi
    call pm_zero
    movl $-1, %eax
    addq $168, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lrbc_fail0:
    movb $0, (%r12)
    xorl %eax, %eax
    addq $168, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_lookup_env_cred:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    movq %rdi, %rbx
    movq %rsi, %r12
    testq %rbx, %rbx
    je Llec_env
    movl OFF_AC_ENV_CNT(%rbx), %r13d
    xorl %r14d, %r14d
Llec_l:
    cmpl %r13d, %r14d
    jae Llec_env
    imulq $SZ_PM_AUTH_ENV, %r14, %r15
    leaq OFF_AC_ENV(%rbx,%r15), %r15
    leaq OFF_AE_NAME(%r15), %rdi
    movq %r12, %rsi
    call strcmp@PLT
    testl %eax, %eax
    jne Llec_nx
    leaq OFF_AE_VAL(%r15), %rax
    cmpb $0, (%rax)
    jne Llec_ret
Llec_nx:
    incl %r14d
    jmp Llec_l
Llec_env:
    movq %r12, %rdi
    call getenv@PLT
    testq %rax, %rax
    je Llec_ret
    cmpb $0, (%rax)
    jne Llec_ret
    xorl %eax, %eax
Llec_ret:
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.p2align 4
l_is_vstart:
    leal -0x30(%rdi), %eax
    cmpl $10, %eax
    jb Livs_n
    jmp l_is_vcont
Livs_n:
    xorl %eax, %eax
    ret

.p2align 4
l_is_vcont:
    cmpl $0x5f, %edi
    je Livc_y
    jmp pm_is_alnum
Livc_y:
    movl $1, %eax
    ret

.globl pm_auth_resolve_value
.p2align 4
pm_auth_resolve_value:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $88, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rcx, %r14
    testq %r13, %r13
    je Larv_0
    testq %r14, %r14
    je Larv_0
    movb $0, (%r13)
    testq %rbx, %rbx
    je Larv_0
    movzbl (%rbx), %eax
    testl %eax, %eax
    je Larv_0
    cmpl $0x21, %eax
    jne Larv_tpl
    leaq 1(%rbx), %rdi
    movq %r13, %rsi
    movq %r14, %rdx
    call l_run_bang_cmd
    addq $88, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Larv_tpl:
    xorl %r15d, %r15d
    leaq -1(%r14), %rax
    movq %rax, 64(%rsp)
Larv_l:
    movzbl (%rbx), %eax
    testl %eax, %eax
    je Larv_done
    movl %eax, 80(%rsp)
    cmpl $0x24, %eax
    jne Larv_emit1
    movzbl 1(%rbx), %eax
    movl %eax, 84(%rsp)
    cmpl $0x24, %eax
    je Larv_esc
    cmpl $0x21, %eax
    je Larv_esc
    cmpl $0x7b, %eax
    je Larv_brace
    movl %eax, %edi
    call l_is_vstart
    testl %eax, %eax
    je Larv_emit1
    incq %rbx
    xorl %ebp, %ebp
Larv_bn:
    movzbl (%rbx), %edi
    testl %edi, %edi
    je Larv_sub
    call l_is_vcont
    testl %eax, %eax
    je Larv_sub
    cmpq $62, %rbp
    jae Larv_bn_sk
    movzbl (%rbx), %eax
    movb %al, (%rsp,%rbp)
    incq %rbp
Larv_bn_sk:
    incq %rbx
    jmp Larv_bn
Larv_brace:
    leaq 2(%rbx), %rax
    movq %rax, 72(%rsp)
    movzbl (%rax), %edi
    call l_is_vstart
    testl %eax, %eax
    je Larv_emit1
    xorl %ebp, %ebp
Larv_br:
    movq 72(%rsp), %rax
    movzbl (%rax), %edi
    cmpl $0x7d, %edi
    je Larv_br_ok
    testl %edi, %edi
    je Larv_emit1
    call l_is_vcont
    testl %eax, %eax
    je Larv_emit1
    cmpq $62, %rbp
    jae Larv_br_nx
    movq 72(%rsp), %rax
    movzbl (%rax), %ecx
    movb %cl, (%rsp,%rbp)
    incq %rbp
Larv_br_nx:
    incq 72(%rsp)
    jmp Larv_br
Larv_br_ok:
    movq 72(%rsp), %rbx
    incq %rbx
Larv_sub:
    movb $0, (%rsp,%rbp)
    movq %r12, %rdi
    movq %rsp, %rsi
    call l_lookup_env_cred
    testq %rax, %rax
    je Larv_fail
    movq %rax, %rcx
Larv_subc:
    movzbl (%rcx), %edx
    incq %rcx
    testl %edx, %edx
    je Larv_l
    cmpq 64(%rsp), %r15
    jae Larv_ovf
    movb %dl, (%r13,%r15)
    incq %r15
    jmp Larv_subc
Larv_esc:
    cmpq 64(%rsp), %r15
    jae Larv_ovf
    movl 84(%rsp), %eax
    movb %al, (%r13,%r15)
    incq %r15
    addq $2, %rbx
    jmp Larv_l
Larv_emit1:
    cmpq 64(%rsp), %r15
    jae Larv_ovf
    movl 80(%rsp), %eax
    movb %al, (%r13,%r15)
    incq %r15
    incq %rbx
    jmp Larv_l
Larv_done:
    movb $0, (%r13,%r15)
    movl %r15d, %eax
    addq $88, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Larv_ovf:
    movq %r13, %rdi
    movq %r14, %rsi
    call pm_zero
    movl $-1, %eax
    addq $88, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Larv_fail:
    movq %r13, %rdi
    movq %r14, %rsi
    call pm_zero
Larv_0:
    xorl %eax, %eax
    addq $88, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_auth_get_env
.p2align 4
pm_auth_get_env:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $8, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, %r13
    movq %rcx, %r14
    testq %r13, %r13
    je Lage_0
    testq %r14, %r14
    je Lage_0
    movb $0, (%r13)
    testq %r12, %r12
    je Lage_0
    testq %rbx, %rbx
    je Lage_proc
    movl $1, %edi
    movl $SZ_PM_AUTH_CRED, %esi
    call calloc@PLT
    movq %rax, %r15
    testq %r15, %r15
    je Lage_proc
    movq %rbx, %rdi
    movq %r15, %rsi
    call pm_auth_read
    xorl %ebp, %ebp
    cmpl $1, %eax
    jne Lage_free
    movq %r15, %rdi
    movq %r12, %rsi
    call l_lookup_env_cred
    movq %rax, %rbp
Lage_free:
    testq %rbp, %rbp
    je Lage_free_proc
    movq %rbp, %rdi
    call strlen@PLT
    cmpq %r14, %rax
    jae Lage_free_ovf
    movq %rax, %rbx
    movq %r13, %rdi
    movq %rbp, %rsi
    leaq 1(%rbx), %rdx
    call memcpy@PLT
    jmp Lage_free_ret
Lage_free_ovf:
    movl $-1, %ebx
Lage_free_ret:
    movq %r15, %rdi
    call pm_auth_zero_cred
    movq %r15, %rdi
    call free@PLT
    movl %ebx, %eax
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lage_free_proc:
    movq %r15, %rdi
    call pm_auth_zero_cred
    movq %r15, %rdi
    call free@PLT
Lage_proc:
    movq %r12, %rdi
    call getenv@PLT
    movq %rax, %rbp
    testq %rbp, %rbp
    je Lage_0
    cmpb $0, (%rbp)
    je Lage_0
    movq %rbp, %rdi
    call strlen@PLT
    cmpq %r14, %rax
    jae Lage_ovf
    movq %rax, %rbx
    movq %r13, %rdi
    movq %rbp, %rsi
    leaq 1(%rbx), %rdx
    call memcpy@PLT
    movl %ebx, %eax
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lage_ovf:
    movl $-1, %eax
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret
Lage_0:
    xorl %eax, %eax
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.section .bss
.p2align 3
Lcmd_cache:
    .zero (SZ_CC_SLOT * CMD_CACHE_MAX)
.p2align 3
Llock_slots:
    .zero (SZ_LOCK_SLOT * LOCK_SLOT_MAX)
.p2align 3
Llock_tbl_spin:
    .zero 8

.section .note.GNU-stack,"",@progbits

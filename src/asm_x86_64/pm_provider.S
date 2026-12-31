.include "pm_asm_abi_linux_x86_64.inc"
.include "pm_common_defs.inc"

.equ OFF_CF_INIT, 0
.equ OFF_CF_SETOPT, 8
.equ OFF_CF_SLIST_APP, 16
.equ OFF_CF_PERFORM, 24
.equ OFF_CF_GETINFO, 32
.equ OFF_CF_SLIST_FREE, 40
.equ OFF_CF_CLEANUP, 48
.equ OFF_CF_STATE, 56

.section .rodata
.p2align 2
Lhs_const_opts:
    .long PM_CURLOPT_FOLLOWLOCATION, 0
    .long PM_CURLOPT_SSL_VERIFYPEER, 1
    .long PM_CURLOPT_SSL_VERIFYHOST, 2
    .long PM_CURLOPT_NOPROGRESS, 0
    .long PM_CURLOPT_CONNECTTIMEOUT, 15
    .long PM_CURLOPT_LOW_SPEED_LIMIT, 1
    .long PM_CURLOPT_LOW_SPEED_TIME, 120
    .long PM_CURLOPT_NOSIGNAL, 1

Lcurl_so_0:
    .asciz "libcurl.so.4"
Lcurl_so_1:
    .asciz "libcurl-gnutls.so.4"
Lcurl_so_2:
    .asciz "libcurl.so"
Lcurl_err_msg:
    .asciz "Failed to load libcurl.so.4"

.section .text

.p2align 4
l_rand_u32:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    subq $16, %rsp
    movl $0, -24(%rbp)
    leaq -24(%rbp), %rbx
    movl $4, %r12d
Lru32_l:
    testq %r12, %r12
    jz Lru32_done
    movq %rbx, %rdi
    movq %r12, %rsi
    xorl %edx, %edx
    call getrandom@PLT
    testq %rax, %rax
    jg Lru32_adv
    call __errno_location@PLT
    cmpl $SYS_EINTR, (%rax)
    je Lru32_l
    jmp Lru32_done
Lru32_adv:
    addq %rax, %rbx
    subq %rax, %r12
    jmp Lru32_l
Lru32_done:
    movl -24(%rbp), %eax
    addq $16, %rsp
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_jga:
    xorl %ecx, %ecx
    jmp pm_jgs_to_buf

.p2align 4
l_emit_role_txt:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    subq $8, %rsp
    movq %rdi, %rbx
    movl %edx, %r12d
    movq %rcx, %r13
    call pm_comma
    movq %rbx, %rdi
    movl %r12d, %esi
    movq OFF_MSG_TEXT(%r13), %rdx
    movq OFF_MSG_TEXT_LEN(%r13), %rcx
    call pm_bkvn
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    addq $8, %rsp
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_curl_load:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    leaq Lcurl_fns(%rip), %rbx
Lcl_spin:
    movq OFF_CF_STATE(%rbx), %rax
    cmpq $2, %rax
    je Lcl_ok
    cmpq $3, %rax
    je Lcl_fail
    testq %rax, %rax
    jnz Lcl_wait
    xorl %eax, %eax
    movl $1, %edx
    lock cmpxchgq %rdx, OFF_CF_STATE(%rbx)
    jne Lcl_spin
    leaq Lcurl_so_0(%rip), %rdi
    movl $SYS_RTLD_LAZY, %esi
    call dlopen@PLT
    testq %rax, %rax
    jnz Lcl_got
    leaq Lcurl_so_1(%rip), %rdi
    movl $SYS_RTLD_LAZY, %esi
    call dlopen@PLT
    testq %rax, %rax
    jnz Lcl_got
    leaq Lcurl_so_2(%rip), %rdi
    movl $SYS_RTLD_LAZY, %esi
    call dlopen@PLT
    testq %rax, %rax
    jz Lcl_mark_fail
Lcl_got:
    movq %rax, %r12
    movl $PS_CURL_SYMS, %edi
    call pm_sp
    movq %rax, %r13
    xorl %r14d, %r14d
Lcl_dlsym:
    movq %r12, %rdi
    movq %r13, %rsi
    call dlsym@PLT
    testq %rax, %rax
    jz Lcl_mark_fail
    movq %rax, (%rbx,%r14,8)
    movq %r13, %rdi
    call pm_cstr_next
    movq %rax, %r13
    incq %r14
    cmpq $7, %r14
    jb Lcl_dlsym
    movq $2, OFF_CF_STATE(%rbx)
Lcl_ok:
    movl $1, %eax
    jmp Lcl_ret
Lcl_wait:
    call sched_yield@PLT
    jmp Lcl_spin
Lcl_mark_fail:
    movq $3, OFF_CF_STATE(%rbx)
Lcl_fail:
    xorl %eax, %eax
Lcl_ret:
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_curl_vcall:
    movq %rdi, %r10
    movq %rsi, %rdi
    movl %edx, %esi
    movq %rcx, %rdx
    xorl %eax, %eax
    jmp *%r10

.p2align 4
l_prov_tu_id_name:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq %rsi, %rbx
    movl %edx, %esi
    call pm_cl_slot_get
    movq %rax, %r12
    testq %r12, %r12
    jz Lptuin_ret
    movq %rbx, %rdi
    movl $PS_ID, %esi
    leaq OFF_CTC_ID(%r12), %rdx
    call l_jga
    movq %rbx, %rdi
    movl $PS_NAME, %esi
    leaq OFF_CTC_NAME(%r12), %rdx
    call l_jga
Lptuin_ret:
    movq %r12, %rax
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_prov_parse_stop_key:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    subq $16, %rsp
    movq %rdi, %rbx
    movq %rsi, %rdi
    movl %edx, %esi
    leaq -32(%rbp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lpsk_ret
    movq -32(%rbp), %rdi
    movq -24(%rbp), %rsi
    movl $PS_STOP_TBL, %edx
    call pm_str_table_match
    testl %eax, %eax
    js Lpsk_ret
    movl %eax, %r12d
    movl $PS_STOP_VALS, %edi
    call pm_sp
    movzbl (%rax,%r12,1), %ecx
    movl %ecx, OFF_CS_STOP(%rbx)
Lpsk_ret:
    addq $16, %rsp
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_prov_parse_usage_key:
    testq %rsi, %rsi
    jz Lpuk_ret0
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $24, %rsp
    movq %rdi, %rbx
    movq %rsi, %rdi
    movl $PS_USAGE, %esi
    call pm_jog
    movq %rax, %r12
    testq %r12, %r12
    jz Lpuk_done
    movl $PS_USAGE_KEYS, %edi
    call pm_sp
    movq %rax, %r13
    movl $PS_USAGE_OFFS, %edi
    call pm_sp
    movq %rax, %r14
    xorl %r15d, %r15d
Lpuk_loop:
    movzbl (%r13), %eax
    testl %eax, %eax
    jz Lpuk_done
    movq %r12, %rdi
    movq %r13, %rsi
    leaq -56(%rbp), %rdx
    call pm_json_get_num
    testl %eax, %eax
    jz Lpuk_next
    movsd -56(%rbp), %xmm0
    xorpd %xmm1, %xmm1
    ucomisd %xmm1, %xmm0
    jb Lpuk_zero
    cvttsd2siq %xmm0, %rcx
    jmp Lpuk_st
Lpuk_zero:
    xorl %ecx, %ecx
Lpuk_st:
    movzbl (%r14,%r15,1), %edx
    movq %rcx, OFF_CS_USAGE(%rbx,%rdx,1)
Lpuk_next:
    movq %r13, %rdi
    call pm_cstr_next
    movq %rax, %r13
    incq %r15
    jmp Lpuk_loop
Lpuk_done:
    addq $24, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
Lpuk_ret0:
    ret

.p2align 4
l_prov_parse_oai:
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
    movl %edx, -52(%rbp)
    movq %r12, %rdi
    movl $PS_CHOICES, %esi
    call pm_jog
    testq %rax, %rax
    jz Lpo_usg
    cmpl $4, OFF_JVAL_TYPE(%rax)
    jne Lpo_usg
    movq OFF_JVAL_ARR_COUNT(%rax), %rcx
    testq %rcx, %rcx
    jz Lpo_usg
    movq OFF_JVAL_ARR_ITEMS(%rax), %rdx
    movq (%rdx), %r13
    testq %r13, %r13
    jz Lpo_usg
    movl $PS_DELTA, %esi
    movl $PS_MESSAGE, %ecx
    cmpl $0, -52(%rbp)
    cmovel %ecx, %esi
    movq %r13, %rdi
    call pm_jog
    movq %rax, %r14
    testq %r14, %r14
    jz Lpo_fin
    movq %r14, %rdi
    movl $PS_CONTENT, %esi
    leaq -80(%rbp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lpo_tcs
    movq %rbx, %rdi
    movq -80(%rbp), %rsi
    movq -72(%rbp), %rdx
    call pm_cl_emit_text
Lpo_tcs:
    movq %r14, %rdi
    movl $PS_TCALLS, %esi
    call pm_jog
    testq %rax, %rax
    jz Lpo_fin
    cmpl $4, OFF_JVAL_TYPE(%rax)
    jne Lpo_fin
    movq OFF_JVAL_ARR_ITEMS(%rax), %rcx
    movq OFF_JVAL_ARR_COUNT(%rax), %rdx
    movq %rcx, -96(%rbp)
    movq %rdx, -104(%rbp)
    xorl %r15d, %r15d
Lpo_tcloop:
    cmpq -104(%rbp), %r15
    jae Lpo_fin
    movq -96(%rbp), %rax
    movq (%rax,%r15,8), %r14
    testq %r14, %r14
    jz Lpo_tcnext
    cmpl $0, -52(%rbp)
    jz Lpo_tc_nsse
    movq %r14, %rdi
    movl $PS_INDEX, %esi
    leaq -64(%rbp), %rdx
    call pm_jgn
    xorl %esi, %esi
    testl %eax, %eax
    jz Lpo_tcslot
    movsd -64(%rbp), %xmm0
    xorpd %xmm1, %xmm1
    ucomisd %xmm1, %xmm0
    jb Lpo_tcslot
    cvttsd2siq %xmm0, %rsi
    jmp Lpo_tcslot
Lpo_tc_nsse:
    movl OFF_CS_TCCNT(%rbx), %esi
Lpo_tcslot:
    movq %rbx, %rdi
    call pm_cl_slot_get
    movq %rax, -88(%rbp)
    testq %rax, %rax
    jz Lpo_fin
    movq %r14, %rdi
    movl $PS_ID, %esi
    leaq OFF_CTC_ID(%rax), %rdx
    call l_jga
    movq %r14, %rdi
    movl $PS_FUNCTION, %esi
    call pm_jog
    movq %rax, %r14
    testq %r14, %r14
    jz Lpo_tcnext
    movq -88(%rbp), %rcx
    movq %r14, %rdi
    movl $PS_NAME, %esi
    leaq OFF_CTC_NAME(%rcx), %rdx
    call l_jga
    movq -88(%rbp), %rcx
    movq %r14, %rdi
    movl $PS_ARGS, %esi
    leaq OFF_CTC_ARGS(%rcx), %rdx
    call l_jga
Lpo_tcnext:
    incq %r15
    jmp Lpo_tcloop
Lpo_fin:
    movq %rbx, %rdi
    movq %r13, %rsi
    movl $PS_FIN_RSN, %edx
    call l_prov_parse_stop_key
Lpo_usg:
    movq %rbx, %rdi
    movq %r12, %rsi
    call l_prov_parse_usage_key
    addq $72, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_prov_handle_sse:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $40, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq OFF_SSEV_DATA(%r12), %r13
    movq OFF_SSEV_LEN(%r12), %r14
    testq %r13, %r13
    jz Lhs_done
    testq %r14, %r14
    jz Lhs_done
    incl OFF_CS_EVCNT(%rbx)
    movq %r13, %rdi
    movq %r14, %rsi
    movl $PS_DONE, %edx
    call pm_seq
    testl %eax, %eax
    jnz Lhs_done
    movq %rbx, %rdi
    movq %r13, %rsi
    movq %r14, %rdx
    call pm_cl_parse_json
    testq %rax, %rax
    jz Lhs_done
    cmpl $5, OFF_JVAL_TYPE(%rax)
    jne Lhs_done
    movq %rax, %r13
    cmpl $1, OFF_CS_KIND(%rbx)
    jne Lhs_oai
    movq %r13, %rdi
    movl $PS_TYPE, %esi
    leaq -64(%rbp), %rdx
    call pm_jgs
    testl %eax, %eax
    jnz Lhs_a_evok
    movq OFF_SSEV_EVENT(%r12), %r14
    testq %r14, %r14
    jz Lhs_done
    movq %r14, %rdi
    call strlen@PLT
    movq %rax, %r15
    jmp Lhs_a_disp
Lhs_a_evok:
    movq -64(%rbp), %r14
    movq -56(%rbp), %r15
Lhs_a_disp:
    movq %r14, %rdi
    movq %r15, %rsi
    movl $PS_ANTH_EV_TBL, %edx
    call pm_str_table_match
    testl %eax, %eax
    jz Lhs_a_ms
    cmpl $1, %eax
    je Lhs_a_cbs
    cmpl $2, %eax
    je Lhs_a_cbd
    cmpl $3, %eax
    je Lhs_a_cbstop
    cmpl $4, %eax
    je Lhs_a_md
    cmpl $5, %eax
    je Lhs_a_err
    jmp Lhs_done
Lhs_a_ms:
    movq %r13, %rdi
    movl $PS_MESSAGE, %esi
    call pm_jog
    movq %rbx, %rdi
    movq %rax, %rsi
    call l_prov_parse_usage_key
    jmp Lhs_done
Lhs_a_cbs:
    movq %r13, %rdi
    movl $PS_CBLOCK, %esi
    call pm_jog
    movq %rax, %r14
    testq %r14, %r14
    jz Lhs_a_cbstop
    movq %r14, %rdi
    movl $PS_TYPE, %esi
    leaq -64(%rbp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lhs_a_cbstop
    movq -64(%rbp), %rdi
    movq -56(%rbp), %rsi
    movl $PS_TOOL_USE, %edx
    call pm_seq
    testl %eax, %eax
    jz Lhs_a_cbstop
    movl OFF_CS_TCCNT(%rbx), %edx
    movl %edx, OFF_CS_GOTFIN(%rbx)
    movq %rbx, %rdi
    movq %r14, %rsi
    call l_prov_tu_id_name
    jmp Lhs_done
Lhs_a_cbd:
    movq %r13, %rdi
    movl $PS_DELTA, %esi
    call pm_jog
    movq %rax, %r14
    testq %r14, %r14
    jz Lhs_done
    movq %r14, %rdi
    movl $PS_TYPE, %esi
    leaq -64(%rbp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lhs_done
    movq -64(%rbp), %r15
    movq -56(%rbp), %rcx
    movq %rcx, -72(%rbp)
    movq %r15, %rdi
    movq %rcx, %rsi
    movl $PS_TXT_DELTA, %edx
    call pm_seq
    testl %eax, %eax
    jz Lhs_a_cbd_json
    movq %r14, %rdi
    movl $PS_TEXT, %esi
    leaq -64(%rbp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lhs_done
    movq %rbx, %rdi
    movq -64(%rbp), %rsi
    movq -56(%rbp), %rdx
    call pm_cl_emit_text
    jmp Lhs_done
Lhs_a_cbd_json:
    movq %r15, %rdi
    movq -72(%rbp), %rsi
    movl $PS_INJ_DELTA, %edx
    call pm_seq
    testl %eax, %eax
    jz Lhs_done
    movl OFF_CS_GOTFIN(%rbx), %esi
    testl %esi, %esi
    js Lhs_done
    movq %rbx, %rdi
    call pm_cl_slot_get
    testq %rax, %rax
    jz Lhs_done
    leaq OFF_CTC_ARGS(%rax), %rdx
    movq %r14, %rdi
    movl $PS_PART_JSON, %esi
    call l_jga
    jmp Lhs_done
Lhs_a_cbstop:
    movl $-1, OFF_CS_GOTFIN(%rbx)
    jmp Lhs_done
Lhs_a_md:
    movq %r13, %rdi
    movl $PS_DELTA, %esi
    call pm_jog
    testq %rax, %rax
    jz Lhs_a_md_usg
    movq %rbx, %rdi
    movq %rax, %rsi
    movl $PS_STOP_RSN, %edx
    call l_prov_parse_stop_key
Lhs_a_md_usg:
    movq %rbx, %rdi
    movq %r13, %rsi
    call l_prov_parse_usage_key
    jmp Lhs_done
Lhs_a_err:
    movl $1, OFF_CS_HASERR(%rbx)
    movq %r13, %rdi
    movl $PS_ERROR, %esi
    call pm_jog
    movq %rbx, %rdi
    movq %rax, %rsi
    call pm_cl_set_err_obj
    jmp Lhs_done
Lhs_oai:
    movq %r13, %rdi
    movl $PS_ERROR, %esi
    call pm_jog
    movq %rbx, %rdi
    movq %rax, %rsi
    call pm_cl_set_err_obj
    movq %rbx, %rdi
    movq %r13, %rsi
    movl $1, %edx
    call l_prov_parse_oai
Lhs_done:
    addq $40, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_prov_on_bytes:
    leaq l_prov_handle_sse(%rip), %rcx
    jmp pm_cl_sse_on_bytes

.p2align 4
l_prov_parse_non_sse:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $56, %rsp
    movq %rdi, %rbx
    movq OFF_CS_RAW(%rbx), %rsi
    movq (OFF_CS_RAW + OFF_BUF_LEN)(%rbx), %rdx
    call pm_cl_parse_json
    testq %rax, %rax
    jz Lpns_done
    cmpl $5, OFF_JVAL_TYPE(%rax)
    jne Lpns_done
    movq %rax, %r12
    movq %r12, %rdi
    movl $PS_ERROR, %esi
    call pm_jog
    movq %rbx, %rdi
    movq %rax, %rsi
    call pm_cl_set_err_obj
    testl %eax, %eax
    jnz Lpns_done
    cmpl $1, OFF_CS_KIND(%rbx)
    je Lpns_anth
    movq %rbx, %rdi
    movq %r12, %rsi
    xorl %edx, %edx
    call l_prov_parse_oai
    jmp Lpns_done
Lpns_anth:
    movq %r12, %rdi
    movl $PS_CONTENT, %esi
    call pm_jog
    testq %rax, %rax
    jz Lpns_a_sr
    cmpl $4, OFF_JVAL_TYPE(%rax)
    jne Lpns_a_sr
    movq OFF_JVAL_ARR_ITEMS(%rax), %r13
    movq OFF_JVAL_ARR_COUNT(%rax), %r14
    xorl %r15d, %r15d
Lpns_a_loop:
    cmpq %r14, %r15
    jae Lpns_a_sr
    movq (%r13,%r15,8), %rax
    testq %rax, %rax
    jz Lpns_a_next
    movq %rax, -72(%rbp)
    movq %rax, %rdi
    movl $PS_TYPE, %esi
    leaq -64(%rbp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lpns_a_next
    movq -64(%rbp), %rax
    movq -56(%rbp), %rcx
    movq %rax, -80(%rbp)
    movq %rcx, -88(%rbp)
    movq %rax, %rdi
    movq %rcx, %rsi
    movl $PS_TEXT, %edx
    call pm_seq
    testl %eax, %eax
    jz Lpns_a_tu
    movq -72(%rbp), %rdi
    movl $PS_TEXT, %esi
    leaq -64(%rbp), %rdx
    call pm_jgs
    testl %eax, %eax
    jz Lpns_a_next
    movq %rbx, %rdi
    movq -64(%rbp), %rsi
    movq -56(%rbp), %rdx
    call pm_cl_emit_text
    jmp Lpns_a_next
Lpns_a_tu:
    movq -80(%rbp), %rdi
    movq -88(%rbp), %rsi
    movl $PS_TOOL_USE, %edx
    call pm_seq
    testl %eax, %eax
    jz Lpns_a_next
    movq %rbx, %rdi
    movq -72(%rbp), %rsi
    movl OFF_CS_TCCNT(%rbx), %edx
    call l_prov_tu_id_name
    testq %rax, %rax
    jz Lpns_a_next
    movq %rax, -80(%rbp)
    movq -72(%rbp), %rdi
    movl $PS_INPUT, %esi
    call pm_jog
    testq %rax, %rax
    jz Lpns_a_next
    movq %rax, %rdi
    movq -80(%rbp), %rcx
    leaq OFF_CTC_ARGS(%rcx), %rsi
    call pm_json_stringify
Lpns_a_next:
    incq %r15
    jmp Lpns_a_loop
Lpns_a_sr:
    movq %rbx, %rdi
    movq %r12, %rsi
    movl $PS_STOP_RSN, %edx
    call l_prov_parse_stop_key
    movq %rbx, %rdi
    movq %r12, %rsi
    call l_prov_parse_usage_key
Lpns_done:
    addq $56, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_anth_norm_id:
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
    testq %rbx, %rbx
    jz Lani_def
    cmpb $0, (%rbx)
    jz Lani_def
    movq %rbx, %rdi
    call strlen@PLT
    movq %rax, %r13
    movl $47, %r14d
    cmpq $64, %r13
    cmovbeq %r13, %r14
    xorl %r15d, %r15d
Lani_loop:
    cmpq %r14, %r15
    jae Lani_after
    movzbl (%rbx,%r15,1), %eax
    cmpl $0x2d, %eax
    je Lani_ok
    cmpl $0x5f, %eax
    je Lani_ok
    movl %eax, %edi
    movl %eax, -44(%rbp)
    call pm_is_alnum
    testl %eax, %eax
    jnz Lani_restore
    movl $0x5f, %eax
    jmp Lani_ok
Lani_restore:
    movl -44(%rbp), %eax
Lani_ok:
    movb %al, (%r12,%r15,1)
    incq %r15
    jmp Lani_loop
Lani_after:
    cmpq $64, %r13
    ja Lani_hash
    movb $0, (%r12,%r14,1)
    movq %r12, %rax
    jmp Lani_ret
Lani_hash:
    movb $0x5f, 47(%r12)
    movq %rbx, %rdi
    movq %r13, %rsi
    call pm_fnv1a64
    movq %rax, %r13
    movl $CS_HEX_UP, %edi
    call pm_sp
    xorl %ecx, %ecx
Lani_hex:
    cmpq $16, %rcx
    jae Lani_hdone
    movq %r13, %rdx
    shrq $60, %rdx
    movzbl (%rax,%rdx,1), %edx
    movb %dl, 48(%r12,%rcx,1)
    shlq $4, %r13
    incq %rcx
    jmp Lani_hex
Lani_hdone:
    movb $0, 64(%r12)
    movq %r12, %rax
    jmp Lani_ret
Lani_def:
    movabsq $0x00305f756c6f6f74, %rax
    movq %rax, (%r12)
    movq %r12, %rax
Lani_ret:
    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_prov_build_body:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $200, %rsp
    movq %rdi, %rbx
    movl %esi, -44(%rbp)
    movq %rdx, -56(%rbp)
    movq %rcx, %r12
    movq %r8, %r13
    movl 16(%rbp), %eax
    movq %r9, -240(%rbp)
    movq %rax, -232(%rbp)
    movq %rbx, %rdi
    movl $PS_SCR_HDR, %esi
    leaq -240(%rbp), %rdx
    call pm_jemit
    movq %r12, %rdi
    movq %r13, %rsi
    leaq -192(%rbp), %rdx
    call pm_cl_find_img_user
    movq %rax, -184(%rbp)
    movq -192(%rbp), %rax
    movq %rax, -64(%rbp)
    cmpl $1, -44(%rbp)
    jne Lpbb_oai_hdr
    leaq -240(%rbp), %rdi
    movl $128, %esi
    call pm_buf_init
    leaq -240(%rbp), %rdi
    movq -56(%rbp), %rsi
    movq %r12, %rdx
    movq %r13, %rcx
    call pm_collect_sys
    movq -232(%rbp), %rcx
    testq %rcx, %rcx
    jz Lpbb_asys_free
    movq %rbx, %rdi
    movl $PS_J_SYSTEM, %esi
    movq -240(%rbp), %rdx
    call pm_bkvn
Lpbb_asys_free:
    leaq -240(%rbp), %rdi
    call pm_buf_free
    movq %rbx, %rdi
    movq -56(%rbp), %rsi
    movl $TOOL_FMT_ANTH, %edx
    call pm_emit_tools_json
    movq %rbx, %rdi
    movl $PS_J_MSGS, %esi
    call pm_bcs
    xorl %r14d, %r14d
    movq $0, -208(%rbp)
Lpbb_a_mloop:
    cmpq %r13, %r14
    jae Lpbb_end
    imulq $SZ_PM_MSG, %r14, %rax
    leaq (%r12,%rax,1), %r15
    movl OFF_MSG_ROLE(%r15), %eax
    cmpl $1, %eax
    je Lpbb_a_user
    cmpl $2, %eax
    je Lpbb_a_asst
    cmpl $3, %eax
    je Lpbb_a_tr
    incq %r14
    jmp Lpbb_a_mloop
Lpbb_a_user:
    cmpq -64(%rbp), %r15
    je Lpbb_image
    movq %rbx, %rdi
    leaq -208(%rbp), %rsi
    movl $PS_J_R_USER, %edx
    movq %r15, %rcx
    call l_emit_role_txt
    incq %r14
    jmp Lpbb_a_mloop
Lpbb_a_asst:
    movq OFF_MSG_TC_CNT(%r15), %rax
    testq %rax, %rax
    jnz Lpbb_a_atc
    movq %rbx, %rdi
    leaq -208(%rbp), %rsi
    movl $PS_J_R_ASST, %edx
    movq %r15, %rcx
    call l_emit_role_txt
    incq %r14
    jmp Lpbb_a_mloop
Lpbb_a_atc:
    movq %rax, -72(%rbp)
    movq %rbx, %rdi
    leaq -208(%rbp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $PS_J_R_AARR, %esi
    call pm_bcs
    movq $0, -200(%rbp)
    cmpq $0, OFF_MSG_TEXT(%r15)
    jz Lpbb_a_tcl0
    cmpq $0, OFF_MSG_TEXT_LEN(%r15)
    jz Lpbb_a_tcl0
    movq %rbx, %rdi
    leaq -200(%rbp), %rsi
    movl $PS_J_BLK_TXT, %edx
    movq %r15, %rcx
    call l_emit_role_txt
Lpbb_a_tcl0:
    movq $0, -80(%rbp)
Lpbb_a_tcl:
    movq -80(%rbp), %rax
    cmpq -72(%rbp), %rax
    jae Lpbb_a_atce
    movq %rbx, %rdi
    leaq -200(%rbp), %rsi
    call pm_comma
    movq -80(%rbp), %rax
    shlq $5, %rax
    addq OFF_MSG_TCS(%r15), %rax
    movq %rax, -88(%rbp)
    movq OFF_TC_ID(%rax), %rdi
    leaq -176(%rbp), %rsi
    call l_anth_norm_id
    movq %rbx, %rdi
    movl $PS_J_BLK_TU, %esi
    movq %rax, %rdx
    call pm_bkv
    movq -88(%rbp), %rax
    movq %rbx, %rdi
    movl $PS_J_K_NAME, %esi
    movq OFF_TC_NAME(%rax), %rdx
    call pm_bkv
    movq %rbx, %rdi
    movl $PS_J_K_INPUT, %esi
    call pm_bcs
    movq -88(%rbp), %rax
    movq %rbx, %rdi
    movq OFF_TC_ARGS(%rax), %rsi
    movq OFF_TC_ARGS_LEN(%rax), %rdx
    call pm_append_raw_json
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    incq -80(%rbp)
    jmp Lpbb_a_tcl
Lpbb_a_atce:
    movq %rbx, %rdi
    movl $PS_J_ARR_END, %esi
    call pm_bcs
    incq %r14
    jmp Lpbb_a_mloop
Lpbb_a_tr:
    movq %rbx, %rdi
    leaq -208(%rbp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $PS_J_R_UARR, %esi
    call pm_bcs
    movq $0, -200(%rbp)
Lpbb_a_trl:
    cmpq %r13, %r14
    jae Lpbb_a_tre
    imulq $SZ_PM_MSG, %r14, %rax
    leaq (%r12,%rax,1), %r15
    cmpl $3, OFF_MSG_ROLE(%r15)
    jne Lpbb_a_tre
    movq %rbx, %rdi
    leaq -200(%rbp), %rsi
    call pm_comma
    movq OFF_MSG_TCID(%r15), %rdi
    leaq -176(%rbp), %rsi
    call l_anth_norm_id
    movq %rbx, %rdi
    movl $PS_J_BLK_TR, %esi
    movq %rax, %rdx
    call pm_bkv
    movq %rbx, %rdi
    movl $PS_J_K_CONT, %esi
    movq OFF_MSG_TEXT(%r15), %rdx
    movq OFF_MSG_TEXT_LEN(%r15), %rcx
    call pm_bkvn
    movq %rbx, %rdi
    movl $PS_J_K_ISERR, %esi
    call pm_bcs
    movzbl OFF_MSG_IS_ERR(%r15), %eax
    movl $PS_TRUE, %esi
    movl $PS_FALSE, %ecx
    testl %eax, %eax
    cmovel %ecx, %esi
    movq %rbx, %rdi
    call pm_bcs
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    incq %r14
    jmp Lpbb_a_trl
Lpbb_a_tre:
    movq %rbx, %rdi
    movl $PS_J_ARR_END, %esi
    call pm_bcs
    jmp Lpbb_a_mloop
Lpbb_oai_hdr:
    movq %rbx, %rdi
    movq -56(%rbp), %rsi
    movl $TOOL_FMT_OAI_CHAT, %edx
    call pm_emit_tools_json
    movq %rbx, %rdi
    movl $PS_J_MSGS, %esi
    call pm_bcs
    xorl %r14d, %r14d
    xorl %eax, %eax
Lpbb_o_chk:
    cmpq %r13, %r14
    jae Lpbb_o_sysemit
    imulq $SZ_PM_MSG, %r14, %rcx
    leaq (%r12,%rcx,1), %r15
    cmpl $0, OFF_MSG_ROLE(%r15)
    jne Lpbb_o_chkn
    cmpq $0, OFF_MSG_TEXT_LEN(%r15)
    jz Lpbb_o_chkn
    movl $1, %eax
    jmp Lpbb_o_sysemit
Lpbb_o_chkn:
    incq %r14
    jmp Lpbb_o_chk
Lpbb_o_sysemit:
    movq $0, -208(%rbp)
    testl %eax, %eax
    jnz Lpbb_o_ml0
    movq -56(%rbp), %rax
    testq %rax, %rax
    jz Lpbb_o_ml0
    movq OFF_PCFG_SYS(%rax), %rdx
    testq %rdx, %rdx
    jz Lpbb_o_ml0
    cmpb $0, (%rdx)
    jz Lpbb_o_ml0
    movq %rbx, %rdi
    movl $PS_J_R_SYS, %esi
    call pm_bkv
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    movq $1, -208(%rbp)
Lpbb_o_ml0:
    xorl %r14d, %r14d
Lpbb_o_mloop:
    cmpq %r13, %r14
    jae Lpbb_end
    imulq $SZ_PM_MSG, %r14, %rax
    leaq (%r12,%rax,1), %r15
    movl OFF_MSG_ROLE(%r15), %eax
    testl %eax, %eax
    jz Lpbb_o_sys
    cmpl $1, %eax
    je Lpbb_o_user
    cmpl $2, %eax
    je Lpbb_o_asst
    cmpl $3, %eax
    je Lpbb_o_tool
    jmp Lpbb_o_mnext
Lpbb_o_sys:
    cmpq $0, OFF_MSG_TEXT_LEN(%r15)
    jz Lpbb_o_mnext
    movl $PS_J_R_SYS, %edx
    jmp Lpbb_o_rtxt
Lpbb_o_user:
    cmpq -64(%rbp), %r15
    je Lpbb_image
    movl $PS_J_R_USER, %edx
Lpbb_o_rtxt:
    movq %rbx, %rdi
    leaq -208(%rbp), %rsi
    movq %r15, %rcx
    call l_emit_role_txt
    jmp Lpbb_o_mnext
Lpbb_o_asst:
    movq %rbx, %rdi
    leaq -208(%rbp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $PS_J_R_ASST, %esi
    movq OFF_MSG_TEXT(%r15), %rdx
    movq OFF_MSG_TEXT_LEN(%r15), %rcx
    call pm_bkvn
    movq OFF_MSG_TC_CNT(%r15), %rax
    testq %rax, %rax
    jz Lpbb_o_aend
    movq %rax, -72(%rbp)
    movq %rbx, %rdi
    movl $PS_J_K_TCS, %esi
    call pm_bcs
    movq $0, -80(%rbp)
Lpbb_o_tcl:
    movq -80(%rbp), %rax
    cmpq -72(%rbp), %rax
    jae Lpbb_o_tce
    testq %rax, %rax
    jz Lpbb_o_tc0
    movq %rbx, %rdi
    movl $0x2c, %esi
    call pm_buf_append_char
Lpbb_o_tc0:
    movq -80(%rbp), %rax
    shlq $5, %rax
    addq OFF_MSG_TCS(%r15), %rax
    movq %rax, -88(%rbp)
    movq %rbx, %rdi
    movl $PS_J_OA_TC0, %esi
    movq OFF_TC_ID(%rax), %rdx
    call pm_bkv
    movq -88(%rbp), %rax
    movq %rbx, %rdi
    movl $PS_J_OA_TCFN, %esi
    movq OFF_TC_NAME(%rax), %rdx
    call pm_bkv
    movq -88(%rbp), %rax
    movq OFF_TC_ARGS(%rax), %rdx
    movq OFF_TC_ARGS_LEN(%rax), %rcx
    testq %rdx, %rdx
    jz Lpbb_o_argdef
    testq %rcx, %rcx
    jnz Lpbb_o_argok
Lpbb_o_argdef:
    movl $PS_EOBJ, %edi
    call pm_sp
    movq %rax, %rdx
    movl $2, %ecx
Lpbb_o_argok:
    movq %rbx, %rdi
    movl $PS_J_OA_TCARG, %esi
    call pm_bkvn
    movq %rbx, %rdi
    movl $PS_J_CC, %esi
    call pm_bcs
    incq -80(%rbp)
    jmp Lpbb_o_tcl
Lpbb_o_tce:
    movq %rbx, %rdi
    movl $0x5d, %esi
    call pm_buf_append_char
Lpbb_o_aend:
    movq %rbx, %rdi
    movl $0x7d, %esi
    call pm_buf_append_char
    jmp Lpbb_o_mnext
Lpbb_o_tool:
    movq %rbx, %rdi
    leaq -208(%rbp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $PS_J_R_TOOL, %esi
    movq OFF_MSG_TCID(%r15), %rdx
    call pm_bkv
    movq %rbx, %rdi
    movl $PS_J_K_CONT, %esi
    movq OFF_MSG_TEXT(%r15), %rdx
    movq OFF_MSG_TEXT_LEN(%r15), %rcx
    call pm_bkvn
    jmp Lpbb_o_aend
Lpbb_o_mnext:
    incq %r14
    jmp Lpbb_o_mloop
Lpbb_image:
    movq %rbx, %rdi
    leaq -208(%rbp), %rsi
    call pm_comma
    movq %rbx, %rdi
    movl $PS_J_R_UARR, %esi
    call pm_bcs
    movq %rbx, %rdi
    movl $PS_J_BLK_TXT, %esi
    movq OFF_MSG_TEXT(%r15), %rdx
    movq OFF_MSG_TEXT_LEN(%r15), %rcx
    call pm_bkvn
    movq %rbx, %rdi
    movq -184(%rbp), %rsi
    movl $PS_SCR_IMG_A, %edx
    movl $PS_SCR_IMG_O, %ecx
    cmpl $1, -44(%rbp)
    cmovnel %ecx, %edx
    call pm_cl_emit_img
    testl %eax, %eax
    jnz Lpbb_return
    cmpl $1, -44(%rbp)
    jne Lpbb_o_mnext
    incq %r14
    jmp Lpbb_a_mloop
Lpbb_end:
    movq %rbx, %rdi
    movl $PS_J_ARR_END, %esi
    call pm_bcs
    xorl %eax, %eax
Lpbb_return:
    addq $200, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_is_opencode_req:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq %rdi, %rbx
    movq %rsi, %r12
    testq %rbx, %rbx
    jz Lior_prov
    movq %rbx, %rdi
    movl $PS_OC_HOST, %esi
    call pm_sstrstr
    testq %rax, %rax
    jnz Lior_yes
Lior_prov:
    testq %r12, %r12
    jz Lior_no
    movq OFF_PCFG_PNAME(%r12), %rbx
    testq %rbx, %rbx
    jz Lior_no
    movl $PS_OC_HOST, %edi
    call pm_sp
    movq %rbx, %rdi
    movq %rax, %rsi
    movl $8, %edx
    call strncmp@PLT
    testl %eax, %eax
    jz Lior_yes
Lior_no:
    xorl %eax, %eax
    jmp Lior_ret
Lior_yes:
    movl $1, %eax
Lior_ret:
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_oc_session_hdr:
    leaq Lprov_oc_sid(%rip), %rax
    cmpq $2, (%rax)
    jne Losh_init
    addq $8, %rax
    ret
Losh_init:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    leaq Lprov_oc_sid(%rip), %rbx
Losh_spin:
    movq (%rbx), %rax
    cmpq $2, %rax
    je Losh_done
    testq %rax, %rax
    jnz Losh_wait
    xorl %eax, %eax
    movl $1, %edx
    lock cmpxchgq %rdx, (%rbx)
    jne Losh_spin
    call pm_now_ms
    movq %rax, %r12
    call l_rand_u32
    movl %eax, %r13d
    call l_rand_u32
    movl %eax, %r14d
    movl $PS_HDR_OCSID, %edi
    call pm_sp
    leaq 8(%rbx), %rdi
    movl $64, %esi
    movq %rax, %rdx
    movq %r12, %rcx
    movq %r13, %r8
    movq %r14, %r9
    xorl %eax, %eax
    call snprintf@PLT
    movq $2, (%rbx)
    jmp Losh_done
Losh_wait:
    call sched_yield@PLT
    jmp Losh_spin
Losh_done:
    leaq 8(%rbx), %rax
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_provider_detect
.p2align 4
pm_provider_detect:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq %rdi, %rbx
    call pm_str_ensure
    testq %rbx, %rbx
    jz Lpd_env
    movl OFF_PCFG_KIND(%rbx), %eax
    testl %eax, %eax
    jnz Lpd_ret
    movq OFF_PCFG_URL(%rbx), %r12
    testq %r12, %r12
    jz Lpd_model
    cmpb $0, (%r12)
    jz Lpd_model
    movq %r12, %rdi
    movl $PS_ANTH, %esi
    call pm_sstrstr
    testq %rax, %rax
    movl $1, %eax
    movl $2, %ecx
    cmovel %ecx, %eax
    jmp Lpd_ret
Lpd_model:
    movq OFF_PCFG_MODEL(%rbx), %r12
    testq %r12, %r12
    jz Lpd_env
    cmpb $0, (%r12)
    jz Lpd_env
    movl $PS_CLAUDE, %edi
    call pm_sp
    movq %r12, %rdi
    movq %rax, %rsi
    movl $6, %edx
    call strncmp@PLT
    testl %eax, %eax
    movl $1, %eax
    movl $2, %ecx
    cmovnel %ecx, %eax
    jmp Lpd_ret
Lpd_env:
    movl $PS_ENV_LIST, %edi
    call pm_sp
    movq %rax, %rbx
    xorl %r12d, %r12d
Lpd_eloop:
    cmpb $0, (%rbx)
    jz Lpd_anth
    movq %rbx, %rdi
    call getenv@PLT
    testq %rax, %rax
    jz Lpd_enext
    cmpb $0, (%rax)
    jz Lpd_enext
    movl %r12d, %eax
    andl $1, %eax
    incl %eax
    jmp Lpd_ret
Lpd_enext:
    movq %rbx, %rdi
    call pm_cstr_next
    movq %rax, %rbx
    incl %r12d
    jmp Lpd_eloop
Lpd_anth:
    movl $1, %eax
Lpd_ret:
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_hs_write_cb:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    movq %rdi, %rbx
    imulq %rdx, %rsi
    movq %rsi, %r12
    movq (%rcx), %rax
    testq %rax, %rax
    jz Lhsw_call
    movzbl (%rax), %eax
    testl %eax, %eax
    jnz Lhsw_0
Lhsw_call:
    movq 8(%rcx), %rax
    testq %rax, %rax
    jz Lhsw_ok
    movq %rbx, %rdi
    movq %r12, %rsi
    movq 16(%rcx), %rdx
    call *%rax
    testl %eax, %eax
    jnz Lhsw_0
Lhsw_ok:
    movq %r12, %rax
    jmp Lhsw_ret
Lhsw_0:
    xorl %eax, %eax
Lhsw_ret:
    popq %r12
    popq %rbx
    popq %rbp
    ret

.p2align 4
l_hs_prog_cb:
    movq (%rdi), %rax
    testq %rax, %rax
    jz Lhsp_0
    movzbl (%rax), %eax
    testl %eax, %eax
    setne %al
    movzbl %al, %eax
    ret
Lhsp_0:
    xorl %eax, %eax
    ret

.globl pm_http_stream
.p2align 4
pm_http_stream:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $88, %rsp
    movq %rdi, %rbx
    movq %rsi, %r12
    movq %rdx, -56(%rbp)
    movq %rcx, -64(%rbp)
    movq %r8, -128(%rbp)
    movq %r9, -120(%rbp)
    movq 16(%rbp), %rax
    movq %rax, -112(%rbp)
    movq 24(%rbp), %r13
    movq 32(%rbp), %r14
    movq 40(%rbp), %r15
    testq %r13, %r13
    jz Lhs_no_st0
    movq $0, (%r13)
Lhs_no_st0:
    testq %r14, %r14
    jz Lhs_no_er0
    testq %r15, %r15
    jz Lhs_no_er0
    movb $0, (%r14)
Lhs_no_er0:
    testq %rbx, %rbx
    jz Lhs_m1
    call pm_str_ensure
    movq %rbx, %rdi
    call pm_has_crlf
    testl %eax, %eax
    jz Lhs_cload
    movl $PS_ERR_HDR_CRLF, %edi
    jmp Lhs_err_ps
Lhs_cload:
    call l_curl_load
    testl %eax, %eax
    jnz Lhs_init
    testq %r14, %r14
    jz Lhs_m1
    testq %r15, %r15
    jz Lhs_m1
    movq %r14, %rdi
    leaq Lcurl_err_msg(%rip), %rsi
    leaq -1(%r15), %rdx
    call pm_strcpy_n
    jmp Lhs_m1
Lhs_init:
    leaq Lcurl_fns(%rip), %rax
    movq %rax, -72(%rbp)
    call *OFF_CF_INIT(%rax)
    movq %rax, -80(%rbp)
    testq %rax, %rax
    jnz Lhs_hdrs
    movl $PS_ERR_CINIT, %edi
    jmp Lhs_err_ps
Lhs_hdrs:
    movq $0, -88(%rbp)
    testq %r12, %r12
    jz Lhs_opts
Lhs_hl:
    movq (%r12), %rax
    addq $8, %r12
    testq %rax, %rax
    jz Lhs_opts
    movq %rax, -96(%rbp)
    movq %rax, %rdi
    call pm_has_crlf
    testl %eax, %eax
    jz Lhs_hadd
    movq -72(%rbp), %rcx
    movq -80(%rbp), %rdi
    call *OFF_CF_CLEANUP(%rcx)
    movq -88(%rbp), %rdi
    testq %rdi, %rdi
    jz Lhs_hcrlf_err
    movq -72(%rbp), %rcx
    call *OFF_CF_SLIST_FREE(%rcx)
Lhs_hcrlf_err:
    movl $PS_ERR_HDR_CRLF, %edi
    jmp Lhs_err_ps
Lhs_hadd:
    movq -72(%rbp), %rcx
    movq -88(%rbp), %rdi
    movq -96(%rbp), %rsi
    call *OFF_CF_SLIST_APP(%rcx)
    movq %rax, -88(%rbp)
    jmp Lhs_hl
Lhs_opts:
    movq -72(%rbp), %rax
    movq OFF_CF_SETOPT(%rax), %r12
    movq %r12, %rdi
    movq -80(%rbp), %rsi
    movl $PM_CURLOPT_URL, %edx
    movq %rbx, %rcx
    call l_curl_vcall
    movl $PS_UA, %edi
    call pm_sp
    movq %r12, %rdi
    movq -80(%rbp), %rsi
    movl $PM_CURLOPT_USERAGENT, %edx
    movq %rax, %rcx
    call l_curl_vcall
    leaq Lhs_const_opts(%rip), %rbx
    movq $8, -96(%rbp)
Lhs_co_l:
    movq %r12, %rdi
    movq -80(%rbp), %rsi
    movl (%rbx), %edx
    movl 4(%rbx), %ecx
    addq $8, %rbx
    call l_curl_vcall
    decq -96(%rbp)
    jnz Lhs_co_l
    movq -88(%rbp), %rcx
    testq %rcx, %rcx
    jz Lhs_body
    movq %r12, %rdi
    movq -80(%rbp), %rsi
    movl $PM_CURLOPT_HTTPHEADER, %edx
    call l_curl_vcall
Lhs_body:
    cmpq $0, -56(%rbp)
    jz Lhs_cbs
    movq %r12, %rdi
    movq -80(%rbp), %rsi
    movl $PM_CURLOPT_POST, %edx
    movl $1, %ecx
    call l_curl_vcall
    movq %r12, %rdi
    movq -80(%rbp), %rsi
    movl $PM_CURLOPT_POSTFIELDS, %edx
    movq -56(%rbp), %rcx
    call l_curl_vcall
    movq %r12, %rdi
    movq -80(%rbp), %rsi
    movl $PM_CURLOPT_POSTFIELDSIZE, %edx
    movq -64(%rbp), %rcx
    call l_curl_vcall
Lhs_cbs:
    movq %r12, %rdi
    movq -80(%rbp), %rsi
    movl $PM_CURLOPT_WRITEFUNCTION, %edx
    leaq l_hs_write_cb(%rip), %rcx
    call l_curl_vcall
    movq %r12, %rdi
    movq -80(%rbp), %rsi
    movl $PM_CURLOPT_WRITEDATA, %edx
    leaq -128(%rbp), %rcx
    call l_curl_vcall
    movq %r12, %rdi
    movq -80(%rbp), %rsi
    movl $PM_CURLOPT_XFERINFOFUNCTION, %edx
    leaq l_hs_prog_cb(%rip), %rcx
    call l_curl_vcall
    movq %r12, %rdi
    movq -80(%rbp), %rsi
    movl $PM_CURLOPT_XFERINFODATA, %edx
    leaq -128(%rbp), %rcx
    call l_curl_vcall
    movq -72(%rbp), %rcx
    movq -80(%rbp), %rdi
    call *OFF_CF_PERFORM(%rcx)
    movl %eax, %ebx
    movq $0, -96(%rbp)
    movq -72(%rbp), %rcx
    movq OFF_CF_GETINFO(%rcx), %rdi
    movq -80(%rbp), %rsi
    movl $PM_CURLINFO_RESPONSE_CODE, %edx
    leaq -96(%rbp), %rcx
    call l_curl_vcall
    testq %r13, %r13
    jz Lhs_cln
    movq -96(%rbp), %rax
    movq %rax, (%r13)
Lhs_cln:
    movq -72(%rbp), %rcx
    movq -80(%rbp), %rdi
    call *OFF_CF_CLEANUP(%rcx)
    movq -88(%rbp), %rdi
    testq %rdi, %rdi
    jz Lhs_chkrc
    movq -72(%rbp), %rcx
    call *OFF_CF_SLIST_FREE(%rcx)
Lhs_chkrc:
    testl %ebx, %ebx
    jz Lhs_ret
    testq %r14, %r14
    jz Lhs_ret
    testq %r15, %r15
    jz Lhs_ret
    movl $PS_CURL_ERR_FMT, %edi
    call pm_sp
    movq %r14, %rdi
    movq %r15, %rsi
    movq %rax, %rdx
    movl %ebx, %ecx
    xorl %eax, %eax
    call snprintf@PLT
Lhs_ret:
    movl %ebx, %eax
    jmp Lhs_ep
Lhs_err_ps:
    testq %r14, %r14
    jz Lhs_m1
    testq %r15, %r15
    jz Lhs_m1
    call pm_sp
    movq %r14, %rdi
    movq %rax, %rsi
    leaq -1(%r15), %rdx
    call pm_strcpy_n
Lhs_m1:
    movl $-1, %eax
Lhs_ep:
    addq $88, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_provider_stream
.p2align 4
pm_provider_stream:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $472, %rsp
    movq %rdi, %rbx
    movq %rsi, -48(%rbp)
    movq %rdx, -56(%rbp)
    movq %rcx, %r12
    movq %r8, -64(%rbp)
    movq %r9, -72(%rbp)
    movq 16(%rbp), %r13
    movq $0, -96(%rbp)
    call pm_str_ensure
    movq %rbx, %rdi
    movq %r12, %rsi
    call pm_cl_abort_if
    testl %eax, %eax
    jnz Lpst_exit
    movq %r13, %rdi
    call pm_provider_detect
    movl %eax, %r14d
    cmpl $3, %r14d
    jb Lpst_after_disp
    movq %rbx, %rdi
    movq -48(%rbp), %rsi
    movq -56(%rbp), %rdx
    movq %r12, %rcx
    movq -64(%rbp), %r8
    movq -72(%rbp), %r9
    subq $16, %rsp
    movq %r13, (%rsp)
    cmpl $5, %r14d
    jb Lpst_d_resp
    cmpl $7, %r14d
    jb Lpst_d_goog
    je Lpst_d_mis
    cmpl $8, %r14d
    je Lpst_d_bed
    call pm_pi_messages_stream
    addq $16, %rsp
    jmp Lpst_exit
Lpst_d_resp:
    call pm_responses_stream
    addq $16, %rsp
    jmp Lpst_exit
Lpst_d_goog:
    call pm_google_stream
    addq $16, %rsp
    jmp Lpst_exit
Lpst_d_mis:
    call pm_mistral_stream
    addq $16, %rsp
    jmp Lpst_exit
Lpst_d_bed:
    call pm_bedrock_stream
    addq $16, %rsp
    jmp Lpst_exit
Lpst_after_disp:
    movl $1, %edi
    movl $PM_AUTH_KEY_MAX_V, %esi
    call calloc@PLT
    movq %rax, -96(%rbp)
    xorl %r15d, %r15d
    testq %r13, %r13
    jz Lpst_key_std
    movq -96(%rbp), %rsi
    testq %rsi, %rsi
    jz Lpst_key_empty
    movq %r13, %rdi
    movl $PM_AUTH_KEY_MAX_V, %edx
    movq %r12, %rcx
    call pm_catalog_resolve_key_sig
    testl %eax, %eax
    js Lpst_key_ovf
    jz Lpst_key_fb
    movq -96(%rbp), %r15
    jmp Lpst_key_done
Lpst_key_ovf:
    movq %rbx, %rdi
    movl $PS_ERR_KEYLEN, %esi
    call pm_cl_make_err_id
    jmp Lpst_exit
Lpst_key_fb:
    cmpq $0, OFF_PCFG_KEYENV(%r13)
    jnz Lpst_key_empty
    cmpq $0, OFF_PCFG_PNAME(%r13)
    jnz Lpst_key_empty
    cmpb $0, OFF_PCFG_ASRC(%r13)
    jnz Lpst_key_empty
Lpst_key_std:
    movl $PS_ENV_AKEY, %edi
    movl $PS_ENV_OKEY, %ecx
    cmpl $1, %r14d
    cmovnel %ecx, %edi
    call pm_senv
    movq %rax, %r15
    testq %r15, %r15
    jz Lpst_key_empty
    cmpb $0, (%r15)
    jz Lpst_key_empty
    movq %r15, %rdi
    call strlen@PLT
    cmpq $PM_AUTH_KEY_MAX_V, %rax
    jae Lpst_key_ovf
    jmp Lpst_key_done
Lpst_key_empty:
    xorl %r15d, %r15d
Lpst_key_done:
    movq %r15, -88(%rbp)
    leaq -176(%rbp), %rdi
    movl $2, %esi
    movl $128, %edx
    call pm_buf_init_n
    movl $PS_ENV_AURL, %edx
    movl $PS_ENV_OURL, %eax
    movl $PS_DEF_AURL, %ecx
    movl $PS_DEF_OURL, %r8d
    cmpl $1, %r14d
    cmovnel %eax, %edx
    cmovnel %r8d, %ecx
    leaq -176(%rbp), %rdi
    movq %r13, %rsi
    call pm_cl_url_base
    movq (-176 + OFF_BUF_DATA)(%rbp), %rdi
    movl $PS_DEF_AURL, %esi
    movl $PS_DEF_OURL, %ecx
    cmpl $1, %r14d
    cmovnel %ecx, %esi
    call pm_scmp
    testl %eax, %eax
    sete %al
    movzbl %al, %eax
    movl %eax, -116(%rbp)
    movl $PS_P_V1MSG, %eax
    movl $PS_P_V1CHAT, %ecx
    cmpl $1, %r14d
    cmovnel %ecx, %eax
    movl %eax, -120(%rbp)
    leal 3(%rax), %edx
    movl %edx, -124(%rbp)
    movq (-176 + OFF_BUF_DATA)(%rbp), %rdi
    movq (-176 + OFF_BUF_LEN)(%rbp), %rsi
    call pm_sends
    testl %eax, %eax
    jnz Lpst_url_done
    movq (-176 + OFF_BUF_DATA)(%rbp), %rdi
    movq (-176 + OFF_BUF_LEN)(%rbp), %rsi
    xorl %eax, %eax
    cmpq $3, %rsi
    jb Lpst_chk_compat
    leaq (%rdi,%rsi,1), %rcx
    cmpb $0x2f, -3(%rcx)
    jne Lpst_chk_compat
    cmpb $0x76, -2(%rcx)
    jne Lpst_chk_compat
    movzbl -1(%rcx), %edx
    subl $0x30, %edx
    cmpl $10, %edx
    setb %al
    movzbl %al, %eax
    testl %eax, %eax
    jnz Lpst_addp
Lpst_chk_compat:
    movq (-176 + OFF_BUF_DATA)(%rbp), %rdi
    movq (-176 + OFF_BUF_LEN)(%rbp), %rsi
    movl $PS_P_COMPAT, %edx
    call pm_sends
Lpst_addp:
    movl -124(%rbp), %esi
    movl -120(%rbp), %ecx
    testl %eax, %eax
    cmovel %ecx, %esi
    leaq -176(%rbp), %rdi
    call pm_bcs
Lpst_url_done:
    movq $0, -104(%rbp)
    testq %r15, %r15
    jnz Lpst_model
    cmpl $0, -116(%rbp)
    jz Lpst_model
    movl $PS_ERR_AKEY, %esi
    movl $PS_ERR_OKEY, %ecx
    cmpl $1, %r14d
    cmovnel %ecx, %esi
    movq %rbx, %rdi
    call pm_cl_make_err_id
    jmp Lpst_clean
Lpst_model:
    movl $PS_DEF_AMOD, %esi
    movl $PS_DEF_OMOD, %ecx
    cmpl $1, %r14d
    cmovnel %ecx, %esi
    movq %r13, %rdi
    call pm_cl_resolve_model
    leaq -152(%rbp), %rdi
    movl %r14d, %esi
    movq %rax, %r9
    movl %edx, %eax
    movq %r13, %rdx
    movq -48(%rbp), %rcx
    movq -56(%rbp), %r8
    subq $16, %rsp
    movq %rax, (%rsp)
    call l_prov_build_body
    addq $16, %rsp
    testl %eax, %eax
    jz Lpst_mk_state
    movq %rbx, %rdi
    movl $PS_IMAGE_ERR, %esi
    call pm_cl_make_err_id
    jmp Lpst_clean
Lpst_mk_state:
    movl %r14d, %edi
    movq %r12, %rsi
    movq -64(%rbp), %rdx
    movq -72(%rbp), %rcx
    call pm_cl_state_new
    movq %rax, -104(%rbp)
    testq %rax, %rax
    jz Lpst_clean
    movl $-1, OFF_CS_GOTFIN(%rax)
    leaq -248(%rbp), %r15
    movl $PS_HDR_CT, %edi
    call pm_sp
    movq %rax, (%r15)
    addq $8, %r15
    cmpl $1, %r14d
    jne Lpst_hdr_oc
    movl $PS_HDR_AVER, %edi
    call pm_sp
    movq %rax, (%r15)
    addq $8, %r15
Lpst_hdr_oc:
    movq (-176 + OFF_BUF_DATA)(%rbp), %rdi
    movq %r13, %rsi
    call l_is_opencode_req
    testl %eax, %eax
    jz Lpst_hdr_key
    call l_oc_session_hdr
    movq %rax, (%r15)
    addq $8, %r15
Lpst_hdr_key:
    movq $0, -200(%rbp)
    movq $0, -192(%rbp)
    movq $0, -184(%rbp)
    movq -88(%rbp), %rax
    testq %rax, %rax
    jz Lpst_hdr_end
    leaq -200(%rbp), %rdi
    movl $128, %esi
    call pm_buf_init
    movl $PS_HDR_AKEY, %esi
    movl $PS_HDR_AUTH, %ecx
    cmpl $1, %r14d
    cmovnel %ecx, %esi
    testq %r13, %r13
    jz Lpst_hdr_kadd
    movzbl OFF_PCFG_AFLAGS(%r13), %eax
    testl $PM_AFLAG_CF_AIG_V, %eax
    jz Lpst_hdr_kbr
    movl $PS_HDR_CFAIG, %esi
    jmp Lpst_hdr_kadd
Lpst_hdr_kbr:
    testl $PM_AFLAG_BEARER_V, %eax
    jz Lpst_hdr_kadd
    movl $PS_HDR_AUTH, %esi
Lpst_hdr_kadd:
    leaq -200(%rbp), %rdi
    movq -88(%rbp), %rdx
    movq %r15, %rcx
    call pm_cl_hdr_kv
    movq %rax, %r15
Lpst_hdr_end:
    movq $0, (%r15)
    movq (-176 + OFF_BUF_DATA)(%rbp), %rdi
    leaq -248(%rbp), %rsi
    leaq -152(%rbp), %rdx
    movq %r12, %rcx
    leaq l_prov_on_bytes(%rip), %r8
    movq -104(%rbp), %r9
    subq $16, %rsp
    leaq -80(%rbp), %rax
    movq %rax, (%rsp)
    leaq -504(%rbp), %rax
    movq %rax, 8(%rsp)
    call pm_cl_http_post
    addq $16, %rsp
    movl %eax, %r14d
    leaq -200(%rbp), %rdi
    call pm_buf_zero_free
    movq -104(%rbp), %rdi
    leaq l_prov_handle_sse(%rip), %rsi
    call pm_cl_sse_end
    movq %rbx, %rdi
    movq %r12, %rsi
    call pm_cl_abort_if
    testl %eax, %eax
    jnz Lpst_clean
    movq -80(%rbp), %r15
    testl %r14d, %r14d
    jnz Lpst_do_err
    cmpq $400, %r15
    jge Lpst_do_err
    movq -104(%rbp), %rax
    cmpl $0, OFF_CS_HASERR(%rax)
    jnz Lpst_do_err
    cmpl $0, OFF_CS_EVCNT(%rax)
    jnz Lpst_fin
    movq %rax, %rdi
    call l_prov_parse_non_sse
    movq -104(%rbp), %rax
    cmpl $0, OFF_CS_HASERR(%rax)
    jz Lpst_fin
Lpst_do_err:
    leaq -200(%rbp), %rdi
    movl $256, %esi
    call pm_buf_init
    cmpq $400, %r15
    jl Lpst_err_curl_rc
    movq %r15, -112(%rbp)
    leaq -200(%rbp), %rdi
    movl $RS_SCR_HTTP_ERR, %esi
    leaq -112(%rbp), %rdx
    call pm_jemit
    jmp Lpst_err_body
Lpst_err_curl_rc:
    testl %r14d, %r14d
    jz Lpst_err_body
    leaq -200(%rbp), %rdi
    leaq -504(%rbp), %rsi
    call pm_buf_append_cstr
    movq -104(%rbp), %rax
    movq (OFF_CS_ERR + OFF_BUF_LEN)(%rax), %rcx
    orq (OFF_CS_RAW + OFF_BUF_LEN)(%rax), %rcx
    jz Lpst_err_emit
    leaq -200(%rbp), %rdi
    movl $PS_COLSP, %esi
    call pm_bcs
Lpst_err_body:
    movq -104(%rbp), %rax
    movq OFF_CS_ERR(%rax), %rsi
    movq (OFF_CS_ERR + OFF_BUF_LEN)(%rax), %rdx
    testq %rdx, %rdx
    jnz Lpst_err_app
    movq OFF_CS_RAW(%rax), %rsi
    movq (OFF_CS_RAW + OFF_BUF_LEN)(%rax), %rdx
    testq %rdx, %rdx
    jz Lpst_err_emit
    movl $240, %ecx
    cmpq $240, %rdx
    cmovaq %rcx, %rdx
Lpst_err_app:
    leaq -200(%rbp), %rdi
    call pm_buf_append
Lpst_err_emit:
    movq %rbx, %rdi
    movq (-200 + OFF_BUF_DATA)(%rbp), %rsi
    call pm_cl_make_err
    leaq -200(%rbp), %rdi
    call pm_buf_free
    jmp Lpst_clean
Lpst_fin:
    movq %rbx, %rdi
    movq -104(%rbp), %rsi
    xorl %edx, %edx
    call pm_cl_build_msg
Lpst_clean:
    leaq -176(%rbp), %rdi
    movl $2, %esi
    call pm_buf_free_n
    movq -104(%rbp), %rdi
    call pm_cl_state_free
Lpst_exit:
    movq -96(%rbp), %rdi
    movl $PM_AUTH_KEY_MAX_V, %esi
    call pm_zero_free
    movq %rbx, %rax
    addq $472, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.section .bss
.p2align 3
Lcurl_fns:
    .zero 64
.p2align 3
Lprov_oc_sid:
    .zero 72

.section .note.GNU-stack,"",@progbits

.include "pm_asm_abi.inc"

.equ S_EMPTY, 0
.equ S_CMQ, 1
.equ S_QC, 4
.equ S_OB, 7
.equ S_END2, 9
.equ S_END1, 10
.equ S_NULL, 13
.equ S_TRUE, 18
.equ S_SESS_HDR, 23
.equ S_TYPES, 53
.equ S_SESSION, 53
.equ S_MESSAGE, 61
.equ S_COMP, 69
.equ S_CEDIT, 80
.equ S_ROFFS, 93
.equ S_ROLES, 98
.equ S_TYPE, 138
.equ S_ID, 143
.equ S_PID, 146
.equ S_TS, 155
.equ S_CWD, 165
.equ S_ROLE, 169
.equ S_CONTENT, 174
.equ S_TCID, 182
.equ S_TNAME, 193
.equ S_ISERR, 202
.equ S_SUM, 210
.equ S_FKEPT, 218
.equ S_TOKB, 235
.equ S_TID, 248
.equ S_REP, 257
.equ S_LABEL, 269

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.p2align 2
l_sp1:
    adrp x9, l_s@PAGE
    add x9, x9, l_s@PAGEOFF
    add x1, x9, w1, uxtw
    ret

.p2align 2
l_buf_s:
    mov x9, x30
    bl _pm_pro_22m
    bl l_sp1
    bl _pm_buf_append_cstr
    mov x0, x19
    b _pm_ep_22

.p2align 2
l_jget:
    mov x0, x21
    adrp x9, l_s@PAGE
    add x9, x9, l_s@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_json_obj_get

.p2align 2
l_cpy39:
    cbz x1, Lc39_r
    strb wzr, [x0, #39]
    mov x2, #39
    b _strncpy
Lc39_r:
    ret

.p2align 2
l_gen_id:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #32
    bl _pm_now_ms
    lsr x3, x0, #16
    and x4, x0, #0xffff
    adrp x1, l_g_id_seq@PAGE
    add x1, x1, l_g_id_seq@PAGEOFF
    mov x2, #1
    ldaddal x2, x5, [x1]
    add x5, x5, #1
    stp x3, x4, [sp]
    str x5, [sp, #16]
    mov x0, x19
    mov x1, #40
    adrp x2, l_fmt_uuid@PAGE
    add x2, x2, l_fmt_uuid@PAGEOFF
    bl _snprintf
    b _pm_ep_22

.p2align 2
l_iso_now:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #64
    bl _pm_now_ms
    mov x1, #1000
    udiv x0, x0, x1
    str x0, [sp]
    mov x0, sp
    add x1, sp, #8
    bl _gmtime_r
    mov x3, x0
    mov x0, x19
    mov x1, #32
    adrp x2, l_fmt_iso@PAGE
    add x2, x2, l_fmt_iso@PAGEOFF
    bl _strftime
    b _pm_ep_22

.p2align 2
l_match_list:
    mov x9, x30
    bl _pm_pro_22m
    adrp x9, l_s@PAGE
    add x9, x9, l_s@PAGEOFF
    add x20, x9, w20, uxtw
    mov w21, #0
Lml_l:
    mov x0, x19
    mov x1, x20
    bl _strcmp
    cbz w0, Lml_d
Lml_n:
    ldrb w0, [x20], #1
    cbnz w0, Lml_n
    add w21, w21, #1
    cmp w21, #4
    b.lo Lml_l
Lml_d:
    mov w0, w21
    b _pm_ep_22

.p2align 2
l_session_new_entry:
    mov x9, x30
    bl _pm_pro_22m
    ldr x0, [x19, #OFF_SESS_ENTRIES]
    ldr x21, [x19, #OFF_SESS_CNT]
    ldr x3, [x19, #OFF_SESS_CAP]
    cmp x21, x3
    b.ne Lsne_h
    mov x1, #16
    cmp x3, #0
    csel x22, x1, x3, eq
    lsl x22, x22, #1
    mov x1, #SZ_PM_SESS_ENTRY
    mul x1, x22, x1
    bl _realloc
    cbz x0, Lsne_r
    str x0, [x19, #OFF_SESS_ENTRIES]
    str x22, [x19, #OFF_SESS_CAP]
Lsne_h:
    add x2, x21, #1
    str x2, [x19, #OFF_SESS_CNT]
    mov x3, #SZ_PM_SESS_ENTRY
    madd x21, x21, x3, x0
    mov x0, x21
    mov x1, #SZ_PM_SESS_ENTRY
    bl _pm_zero
    cbz w20, Lsne_r
    bl l_gen_id
    add x0, x21, #OFF_SE_PID
    add x1, x19, #OFF_SESS_LEAF
    bl l_cpy39
    add x0, x21, #OFF_SE_TYPE
    mov w1, w20
    bl l_sp1
    bl _strcpy
    add x0, x21, #OFF_SE_TS
    bl l_iso_now
    add x0, x19, #OFF_SESS_LEAF
    mov x1, x21
    bl l_cpy39
    mov x0, x21
Lsne_r:
    b _pm_ep_22

.p2align 2
l_kv_raw:
    mov x3, #-3
    b l_kv_str

.p2align 2
l_kv_cstr:
    mov x3, #-1
    b l_kv_str

.p2align 2
l_kv_str:
    mov x9, x30
    bl _pm_pro_22m
    ldp x3, x2, [x19, #OFF_BUF_DATA]
    sub x2, x2, #1
    ldrb w3, [x3, x2]
    cmp w3, #0x7b
    mov w1, #S_CMQ
    mov w4, #(S_CMQ + 1)
    csel w1, w4, w1, eq
    bl l_buf_s
    mov w1, w20
    bl l_buf_s
    mov w1, #S_QC
    bl l_buf_s
    mov x1, x21
    cmn x22, #2
    b.eq Lk_u64
    cmn x22, #3
    b.eq Lk_raw
    cbnz x21, Lk_sv
    mov x22, #0
Lk_sv:
    tbz x22, #63, Lk_js
    mov x0, x21
    bl _strlen
    mov x22, x0
    mov x0, x19
    mov x1, x21
Lk_js:
    mov x2, x22
    bl _pm_buf_append_json_str
    b Lk_r
Lk_u64:
    bl _pm_buf_append_u64
    b Lk_r
Lk_raw:
    bl l_buf_s
Lk_r:
    mov x0, x19
    b _pm_ep_22

.p2align 2
l_session_finish_json:
    mov x9, x30
    bl _pm_pro_22m
    mov w1, w21
    bl l_buf_s
    ldr w0, [x20, #OFF_SESS_FD]
    tbnz w0, #31, Lsfj_f
    ldp x1, x2, [x19, #OFF_BUF_DATA]
    bl _pm_write_all
Lsfj_f:
    mov x0, x19
    bl _pm_buf_free
    b _pm_ep_22

.p2align 2
l_persist_ret:
    ldrb w0, [x19, #OFF_SESS_PERSIST]
    cbnz w0, Lpr_go
    mov x0, x20
    b _pm_ep_22
Lpr_go:
    sub sp, sp, #32
    mov x0, sp
    mov x1, #384
    bl _pm_buf_init
    mov x0, sp
    mov w1, #S_OB
    bl l_buf_s
    mov w1, #S_TYPE
    add x2, x20, #OFF_SE_TYPE
    bl l_kv_cstr
    mov w1, #S_ID
    mov x2, x20
    bl l_kv_cstr
    mov w1, #S_PID
    ldrb w4, [x20, #OFF_SE_PID]
    cbz w4, Lpr_pn
    add x2, x20, #OFF_SE_PID
    bl l_kv_cstr
    b Lpr_ts
Lpr_pn:
    mov w2, #S_NULL
    bl l_kv_raw
Lpr_ts:
    mov w1, #S_TS
    add x2, x20, #OFF_SE_TS
    bl l_kv_cstr
    cbnz w21, Lpr_c
    add x22, x20, #OFF_SE_MSG
    mov w1, #S_MESSAGE
    mov w2, #S_OB
    bl l_kv_raw
    ldr w2, [x22, #OFF_MSG_ROLE]
    cmp w2, #4
    mov w3, #4
    csel w2, w2, w3, lo
    mov w1, #S_ROFFS
    bl l_sp1
    ldrb w2, [x1, x2]
    add x2, x1, x2
    mov w1, #S_ROLE
    bl l_kv_cstr
    mov w1, #S_CONTENT
    ldp x2, x3, [x22, #OFF_MSG_TEXT]
    bl l_kv_str
    ldr x2, [x22, #OFF_MSG_TCID]
    cbz x2, Lpr_tn
    mov w1, #S_TCID
    bl l_kv_cstr
Lpr_tn:
    ldr x2, [x22, #OFF_MSG_TNAME]
    cbz x2, Lpr_ie
    mov w1, #S_TNAME
    bl l_kv_cstr
Lpr_ie:
    ldrb w1, [x22, #OFF_MSG_IS_ERR]
    cbz w1, Lpr_mt
    mov w1, #S_ISERR
    mov w2, #S_TRUE
    bl l_kv_raw
Lpr_mt:
    mov w1, #S_TS
    ldr x2, [x22, #OFF_MSG_TS]
    mov x3, #-2
    bl l_kv_str
    b Lpr_f2
Lpr_c:
    cmp w21, #1
    b.ne Lpr_e
    mov w1, #S_SUM
    ldr x2, [x20, #OFF_SE_SUMMARY]
    bl l_kv_cstr
    mov w1, #S_FKEPT
    add x2, x20, #OFF_SE_FKEPT
    bl l_kv_cstr
    mov w1, #S_TOKB
    ldr x2, [x20, #OFF_SE_TOK_BEF]
    mov x3, #-2
    bl l_kv_str
    b Lpr_f1
Lpr_e:
    mov w1, #S_TID
    add x2, x20, #OFF_SE_TARGET
    bl l_kv_cstr
    mov w1, #S_REP
    ldrb w4, [x20, #OFF_SE_OMIT]
    cbz w4, Lpr_er
    mov w2, #S_NULL
    bl l_kv_raw
Lpr_f1:
    mov w2, #S_END1
    b Lpr_fn
Lpr_er:
    mov w2, #S_OB
    bl l_kv_raw
    mov w1, #S_CONTENT
    ldr x2, [x20, #OFF_SE_REPL]
    bl l_kv_cstr
Lpr_f2:
    mov w2, #S_END2
Lpr_fn:
    mov x1, x19
    bl l_session_finish_json
    mov x0, x20
    b _pm_ep_22

.globl _pm_session_init
.p2align 2
_pm_session_init:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #80
    and w22, w22, #1
    mov x1, #SZ_PM_SESSION
    bl _pm_zero
    mov w1, #-1
    str w1, [x0, #OFF_SESS_FD]
    bl l_gen_id
    cbz x20, Lsi_np
    add x0, x19, #OFF_SESS_CWD
    mov x1, x20
    mov x2, #511
    bl _strncpy
Lsi_np:
    strb w22, [x19, #OFF_SESS_PERSIST]
    cbz x21, Lsi_d
    add x0, x19, #OFF_SESS_PATH
    mov x1, x21
    mov x2, #511
    bl _strncpy
    cbz w22, Lsi_d
    ldrb w1, [x0]
    cbz w1, Lsi_d
    mov w1, #(SYS_O_WRONLY | SYS_O_CREAT | SYS_O_TRUNC | SYS_O_APPEND)
    mov x2, #0x1a4
    str x2, [sp]
    bl _open
    str w0, [x19, #OFF_SESS_FD]
    tbnz w0, #31, Lsi_d
    add x0, sp, #16
    bl l_iso_now
    add x0, sp, #48
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #48
    mov w1, #S_SESS_HDR
    bl l_buf_s
    mov w1, #S_ID
    mov x2, x19
    bl l_kv_cstr
    mov w1, #S_TS
    add x2, sp, #16
    bl l_kv_cstr
    mov w1, #S_CWD
    add x2, x19, #OFF_SESS_CWD
    bl l_kv_cstr
    mov x1, x19
    mov w2, #S_END1
    bl l_session_finish_json
Lsi_d:
    b _pm_ep_22

.globl _pm_session_destroy
.p2align 2
_pm_session_destroy:
    mov x9, x30
    bl _pm_pro_22m
    ldr w0, [x19, #OFF_SESS_FD]
    tbnz w0, #31, Lsd_nf
    bl _close
Lsd_nf:
    ldr x20, [x19, #OFF_SESS_CNT]
    ldr x21, [x19, #OFF_SESS_ENTRIES]
Lsd_l:
    cbz x20, Lsd_d
    ldr x0, [x21, #OFF_SE_PAYLOAD]
    bl _free
    ldrb w0, [x21, #OFF_SE_HAS_MSG]
    cbz w0, Lsd_nm
    add x0, x21, #OFF_SE_MSG
    bl _pm_msg_free
Lsd_nm:
    ldr x0, [x21, #OFF_SE_LABEL]
    bl _free
    ldr x0, [x21, #OFF_SE_SUMMARY]
    bl _free
    ldr x0, [x21, #OFF_SE_REPL]
    bl _free
    add x21, x21, #SZ_PM_SESS_ENTRY
    sub x20, x20, #1
    b Lsd_l
Lsd_d:
    ldr x0, [x19, #OFF_SESS_ENTRIES]
    bl _free
    mov x0, x19
    mov x1, #SZ_PM_SESSION
    bl _pm_zero
    mov w1, #-1
    str w1, [x0, #OFF_SESS_FD]
    b _pm_ep_22

.globl _pm_session_append_message
.p2align 2
_pm_session_append_message:
    mov x9, x30
    bl _pm_pro_22m
    mov w1, #S_MESSAGE
    bl l_session_new_entry
    cbz x0, Lsam_r
    mov x21, x0
    add x8, x21, #OFF_SE_MSG
    mov x0, x20
    bl _pm_msg_clone
    mov w0, #1
    strb w0, [x21, #OFF_SE_HAS_MSG]
    mov x20, x21
    mov w21, #0
    b l_persist_ret
Lsam_r:
    b _pm_ep_22

.globl _pm_session_append_compaction
.p2align 2
_pm_session_append_compaction:
    mov x9, x30
    bl _pm_pro_22m
    mov w1, #S_COMP
    bl l_session_new_entry
    cbz x0, Lsac_r
    str x22, [x0, #OFF_SE_TOK_BEF]
    mov x22, x0
    mov x0, x20
    cbnz x0, Lsac_d
    adrp x0, l_s@PAGE
    add x0, x0, l_s@PAGEOFF
Lsac_d:
    bl _strdup
    str x0, [x22, #OFF_SE_SUMMARY]
    add x0, x22, #OFF_SE_FKEPT
    mov x1, x21
    bl l_cpy39
    mov x20, x22
    mov w21, #1
    b l_persist_ret
Lsac_r:
    b _pm_ep_22

.globl _pm_session_append_context_edit
.p2align 2
_pm_session_append_context_edit:
    mov w3, #S_CEDIT
    b l_append_tgt

.globl _pm_session_append_label
.p2align 2
_pm_session_append_label:
    mov w3, #S_LABEL
    b l_append_tgt

.p2align 2
l_append_tgt:
    mov x9, x30
    bl _pm_pro_22m
    mov w1, w22
    bl l_session_new_entry
    cbz x0, Lat_r
    mov x1, x20
    mov x20, x0
    add x0, x20, #OFF_SE_TARGET
    bl l_cpy39
    mov x0, #0
    cbz x21, Lat_ns
    mov x0, x21
    bl _strdup
Lat_ns:
    cmp w22, #S_LABEL
    b.ne Lat_ce
    str x0, [x20, #OFF_SE_LABEL]
    mov x0, x20
Lat_r:
    b _pm_ep_22
Lat_ce:
    str x0, [x20, #OFF_SE_REPL]
    cmp x21, #0
    cset w0, eq
    strb w0, [x20, #OFF_SE_OMIT]
    mov w21, #2
    b l_persist_ret

.globl _pm_session_branch_to
.p2align 2
_pm_session_branch_to:
    cbz x1, Lsbt_c
    ldrb w2, [x1]
    cbnz w2, Lsbt_s
Lsbt_c:
    strb wzr, [x0, #OFF_SESS_LEAF]
    mov w0, #0
    ret
Lsbt_s:
    mov x9, x30
    bl _pm_pro_22m
    ldr x21, [x19, #OFF_SESS_CNT]
    ldr x22, [x19, #OFF_SESS_ENTRIES]
Lsbt_l:
    cbz x21, Lsbt_m
    mov x0, x22
    mov x1, x20
    bl _strcmp
    cbz w0, Lsbt_h
    add x22, x22, #SZ_PM_SESS_ENTRY
    sub x21, x21, #1
    b Lsbt_l
Lsbt_h:
    add x0, x19, #OFF_SESS_LEAF
    mov x1, x20
    bl l_cpy39
    mov w0, #0
    b _pm_ep_22
Lsbt_m:
    mov w0, #-1
    b _pm_ep_22

.p2align 2
l_jf40:
    mov w3, #40
    b l_jf

.p2align 2
l_jfd:
    mov w3, #0
    b l_jf

.p2align 2
l_jf:
    stp x29, x30, [sp, #-32]!
    stp x19, x20, [sp, #16]
    mov x19, x2
    mov w20, w3
    bl l_jget
    cbz x0, Ljf_r
    ldr w1, [x0, #OFF_JVAL_TYPE]
    cmp w1, #3
    b.ne Ljf_z
    ldp x0, x1, [x0, #OFF_JVAL_STR]
    cbnz w20, Ljf_cp
    cbnz x0, Ljf_dn
    adrp x0, l_s@PAGE
    add x0, x0, l_s@PAGEOFF
Ljf_dn:
    mov x20, x1
    bl _strndup
    str x0, [x19]
    mov x1, x20
    b Ljf_r
Ljf_cp:
    sub x3, x20, #1
    cmp x1, x3
    csel x20, x1, x3, lo
    mov x1, x0
    mov x0, x19
    mov x2, x20
    bl _memcpy
    strb wzr, [x0, x20]
    mov w0, #1
    b Ljf_r
Ljf_z:
    mov x0, #0
Ljf_r:
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #32
    ret

.p2align 2
l_on_session_line:
    cbz x1, Losl_e
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #64
    ldr x0, [x21, #8]
    bl _pm_arena_reset
    str xzr, [sp]
    ldr x0, [x21, #8]
    mov x1, x19
    mov x2, x20
    mov x3, sp
    bl _pm_json_parse
    mov x19, x21
    mov x21, x0
    cbz x21, Losl_d
    ldr w0, [x21, #OFF_JVAL_TYPE]
    cmp w0, #5
    b.ne Losl_d
    mov w1, #S_TYPE
    add x2, sp, #8
    mov w3, #32
    bl l_jf
    cbz w0, Losl_d
    add x0, sp, #8
    mov w1, #S_TYPES
    bl l_match_list
    mov w20, w0
    ldr x0, [x19]
    cbz w20, Losl_se
    mov w1, #0
    bl l_session_new_entry
    cbz x0, Losl_d
Losl_se:
    mov x22, x0
    mov w1, #S_ID
    mov x2, x22
    bl l_jf40
    cbnz w20, Losl_en
    mov w1, #S_CWD
    add x2, x22, #OFF_SESS_CWD
    mov w3, #512
    bl l_jf
    b Losl_d
Losl_en:
    cbz w0, Losl_pid
    ldr x0, [x19]
    add x0, x0, #OFF_SESS_LEAF
    mov x1, x22
    bl l_cpy39
Losl_pid:
    add x0, x22, #OFF_SE_TYPE
    add x1, sp, #8
    bl _strcpy
    mov w1, #S_PID
    add x2, x22, #OFF_SE_PID
    bl l_jf40
    mov w1, #S_TS
    add x2, x22, #OFF_SE_TS
    mov w3, #32
    bl l_jf
    cmp w20, #1
    b.ne Losl_co
    mov w1, #S_MESSAGE
    bl l_jget
    mov x21, x0
    cbz x21, Losl_d
    ldr w0, [x21, #OFF_JVAL_TYPE]
    cmp w0, #5
    b.ne Losl_d
    strb wzr, [sp, #40]
    mov w1, #S_ROLE
    add x2, sp, #40
    mov w3, #16
    bl l_jf
    add x0, sp, #40
    mov w1, #S_ROLES
    bl l_match_list
    str w0, [x22, #(OFF_SE_MSG + OFF_MSG_ROLE)]
    mov w1, #S_CONTENT
    add x2, x22, #(OFF_SE_MSG + OFF_MSG_TEXT)
    bl l_jfd
    cbnz x0, Losl_mc
    adrp x0, l_s@PAGE
    add x0, x0, l_s@PAGEOFF
    bl _strdup
    mov x1, #0
Losl_mc:
    stp x0, x1, [x22, #(OFF_SE_MSG + OFF_MSG_TEXT)]
    mov w1, #S_TCID
    add x2, x22, #(OFF_SE_MSG + OFF_MSG_TCID)
    bl l_jfd
    mov w1, #S_TNAME
    add x2, x22, #(OFF_SE_MSG + OFF_MSG_TNAME)
    bl l_jfd
    mov x0, x21
    mov w1, #S_ISERR
    bl l_sp1
    add x2, x22, #(OFF_SE_MSG + OFF_MSG_IS_ERR)
    bl _pm_json_get_bool
    mov w0, #1
    strb w0, [x22, #OFF_SE_HAS_MSG]
    b Losl_d
Losl_co:
    cmp w20, #2
    b.ne Losl_ce
    mov w1, #S_SUM
    add x2, x22, #OFF_SE_SUMMARY
    bl l_jfd
    mov w1, #S_FKEPT
    add x2, x22, #OFF_SE_FKEPT
    bl l_jf40
    mov w1, #S_TOKB
    bl l_jget
    cbz x0, Losl_d
    ldr w1, [x0, #OFF_JVAL_TYPE]
    cmp w1, #2
    b.ne Losl_d
    ldr d0, [x0, #OFF_JVAL_NUM]
    fcvtzu x0, d0
    str x0, [x22, #OFF_SE_TOK_BEF]
    b Losl_d
Losl_ce:
    cmp w20, #3
    b.ne Losl_d
    mov w1, #S_TID
    add x2, x22, #OFF_SE_TARGET
    bl l_jf40
    mov w1, #S_REP
    bl l_jget
    mov x21, x0
    cbz x21, Losl_om
    ldr w0, [x21, #OFF_JVAL_TYPE]
    cbnz w0, Losl_rp
Losl_om:
    mov w0, #1
    strb w0, [x22, #OFF_SE_OMIT]
    b Losl_d
Losl_rp:
    mov w1, #S_CONTENT
    add x2, x22, #OFF_SE_REPL
    bl l_jfd
Losl_d:
    b _pm_ep_22
Losl_e:
    ret

.globl _pm_session_load
.p2align 2
_pm_session_load:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #2144
    mov x0, x20
    mov w1, #SYS_O_RDONLY
    str xzr, [sp]
    bl _open
    mov w21, w0
    tbnz w0, #31, Lsl_d
    mov x0, x19
    mov x1, #0
    mov x2, x20
    mov w3, #0
    bl _pm_session_init
    add x0, sp, #16
    mov w1, #0x200000
    bl _pm_arena_init
    add x0, sp, #48
    bl _pm_jsonl_init
    add x0, sp, #16
    stp x19, x0, [sp, #80]
    adrp x22, l_on_session_line@PAGE
    add x22, x22, l_on_session_line@PAGEOFF
Lsl_r:
    mov w0, w21
    add x1, sp, #96
    mov x2, #2048
    bl _read
    cmp x0, #0
    b.le Lsl_e
    mov x2, x0
    add x0, sp, #48
    add x1, sp, #96
    mov x3, x22
    add x4, sp, #80
    bl _pm_jsonl_push
    b Lsl_r
Lsl_e:
    add x0, sp, #48
    mov x1, x22
    add x2, sp, #80
    bl _pm_jsonl_end
    mov w0, w21
    bl _close
    add x0, sp, #48
    bl _pm_jsonl_free
    add x0, sp, #16
    bl _pm_arena_destroy
    mov w0, #1
    strb w0, [x19, #OFF_SESS_PERSIST]
    mov x0, x20
    mov w1, #(SYS_O_WRONLY | SYS_O_APPEND)
    mov x2, #0x1a4
    str x2, [sp]
    bl _open
    str w0, [x19, #OFF_SESS_FD]
    mov w0, #0
Lsl_d:
    b _pm_ep_22

.globl _pm_session_project
.p2align 2
_pm_session_project:
    mov x9, x30
    bl _pm_pro_28m
    ldr x25, [x19, #OFF_SESS_CNT]
    add x0, x25, #4
    mov x1, #SZ_PM_MSG
    bl _calloc
    mov x21, x0
    mov x22, x0
    add x0, x25, #1
    lsl x0, x0, #3
    bl _malloc
    mov x23, x0
    add x24, x0, x25, lsl #3
    add x28, x19, #OFF_SESS_LEAF
    ldr x19, [x19, #OFF_SESS_ENTRIES]
    mov x1, #SZ_PM_SESS_ENTRY
    madd x26, x25, x1, x19
    mov x25, x24
Lsp_w:
    ldrb w0, [x28]
    cbz w0, Lsp_lc_i
    cmp x25, x23
    b.ls Lsp_lc_i
    mov x27, x26
Lsp_f:
    cmp x27, x19
    b.ls Lsp_lc_i
    sub x27, x27, #SZ_PM_SESS_ENTRY
    mov x0, x27
    mov x1, x28
    bl _strcmp
    cbnz w0, Lsp_f
    str x27, [x25, #-8]!
    add x28, x27, #OFF_SE_PID
    b Lsp_w
Lsp_lc_i:
    mov x26, #0
    mov x27, x25
Lsp_lc:
    cmp x27, x24
    b.hs Lsp_lc_d
    ldr x0, [x27], #8
    add x0, x0, #OFF_SE_TYPE
    mov w1, #S_COMP
    bl l_sp1
    bl _strcmp
    cbnz w0, Lsp_lc
    mov x26, x27
    b Lsp_lc
Lsp_lc_d:
    cbz x26, Lsp_em
    ldr x27, [x26, #-8]
    mov x8, x22
    ldr x0, [x27, #OFF_SE_SUMMARY]
    bl _pm_msg_user
    add x22, x22, #SZ_PM_MSG
    ldrb w0, [x27, #OFF_SE_FKEPT]
    cbz w0, Lsp_lc_e
Lsp_fk:
    cmp x25, x24
    b.hs Lsp_lc_e
    ldr x0, [x25], #8
    add x1, x27, #OFF_SE_FKEPT
    bl _strcmp
    cbnz w0, Lsp_fk
    sub x26, x25, #8
Lsp_lc_e:
    mov x25, x26
Lsp_em:
    cmp x25, x24
    b.hs Lsp_d
    ldr x19, [x25], #8
    ldrb w0, [x19, #OFF_SE_HAS_MSG]
    cbz w0, Lsp_em
    mov x28, #0
    mov x26, x25
Lsp_ed:
    cmp x26, x24
    b.hs Lsp_ed_d
    ldr x27, [x26], #8
    add x0, x27, #OFF_SE_TYPE
    mov w1, #S_CEDIT
    bl l_sp1
    bl _strcmp
    cbnz w0, Lsp_ed
    add x0, x27, #OFF_SE_TARGET
    mov x1, x19
    bl _strcmp
    cbnz w0, Lsp_ed
    ldrb w0, [x27, #OFF_SE_OMIT]
    ldr x28, [x27, #OFF_SE_REPL]
    cmp w0, #0
    mov x1, #1
    csel x28, x1, x28, ne
    b Lsp_ed
Lsp_ed_d:
    cmp x28, #1
    b.eq Lsp_em
    mov x8, x22
    add x0, x19, #OFF_SE_MSG
    bl _pm_msg_clone
    cbz x28, Lsp_inc
    ldr x0, [x22, #OFF_MSG_TEXT]
    bl _free
    mov x0, x28
    bl _strdup
    mov x19, x0
    mov x0, x28
    bl _strlen
    stp x19, x0, [x22, #OFF_MSG_TEXT]
Lsp_inc:
    add x22, x22, #SZ_PM_MSG
    b Lsp_em
Lsp_d:
    mov x0, x23
    bl _free
    str x21, [x20]
    sub x0, x22, x21
    mov x1, #SZ_PM_MSG
    udiv x0, x0, x1
    b _pm_ep_28

.globl _pm_estimate_tokens_msg
.p2align 2
_pm_estimate_tokens_msg:
    cbnz x0, Letm_g
    ret
Letm_g:
    mov x9, x30
    bl _pm_pro_22m
    ldr x20, [x19, #OFF_MSG_TEXT_LEN]
    ldr x21, [x19, #OFF_MSG_TC_CNT]
    ldr x22, [x19, #OFF_MSG_TCS]
Letm_l:
    cbz x21, Letm_d
    ldr x0, [x22, #OFF_TC_ARGS_LEN]
    add x20, x20, x0
    ldr x0, [x22, #OFF_TC_NAME]
    cbz x0, Letm_n
    bl _strlen
    add x20, x20, x0
Letm_n:
    add x22, x22, #SZ_PM_TOOL_CALL
    sub x21, x21, #1
    b Letm_l
Letm_d:
    add x0, x20, #3
    lsr x0, x0, #2
    b _pm_ep_22

.globl _pm_estimate_context_tokens
.p2align 2
_pm_estimate_context_tokens:
    mov x9, x30
    bl _pm_pro_22m
    mov x21, x20
    mov x22, #0
Lect_b:
    cbz x21, Lect_s
    sub x21, x21, #1
    mov x2, #SZ_PM_MSG
    madd x3, x21, x2, x19
    ldr w4, [x3, #OFF_MSG_ROLE]
    cmp w4, #2
    b.ne Lect_b
    ldr w4, [x3, #OFF_MSG_STOP]
    sub w4, w4, #3
    cmp w4, #2
    b.lo Lect_b
    ldr x22, [x3, #(OFF_MSG_USAGE + OFF_USG_TOT)]
    cbnz x22, Lect_t
    ldp x4, x5, [x3, #(OFF_MSG_USAGE + OFF_USG_IN)]
    ldp x6, x7, [x3, #(OFF_MSG_USAGE + OFF_USG_CR)]
    add x4, x4, x5
    add x6, x6, x7
    add x22, x4, x6
    cbz x22, Lect_b
Lect_t:
    add x21, x21, #1
Lect_s:
    cmp x21, x20
    b.hs Lect_d
    mov x2, #SZ_PM_MSG
    madd x0, x21, x2, x19
    bl _pm_estimate_tokens_msg
    add x22, x22, x0
    add x21, x21, #1
    b Lect_s
Lect_d:
    mov x0, x22
    b _pm_ep_22

.zerofill __DATA,__bss,l_g_id_seq,8,3

.section __TEXT,__const
l_s:
    .asciz ""
    .asciz ",\""
    .asciz "\":"
    .asciz "{"
    .asciz "}}\n"
    .asciz "null"
    .asciz "true"
    .asciz "{\"type\":\"session\",\"version\":3"
    .asciz "session"
    .asciz "message"
    .asciz "compaction"
    .asciz "context_edit"
    .byte 5, 12, 17, 27, 38
    .asciz "system"
    .asciz "user"
    .asciz "assistant"
    .asciz "toolResult"
    .asciz "custom"
    .asciz "type"
    .asciz "id"
    .asciz "parentId"
    .asciz "timestamp"
    .asciz "cwd"
    .asciz "role"
    .asciz "content"
    .asciz "toolCallId"
    .asciz "toolName"
    .asciz "isError"
    .asciz "summary"
    .asciz "firstKeptEntryId"
    .asciz "tokensBefore"
    .asciz "targetId"
    .asciz "replacement"
    .asciz "label"
l_fmt_uuid:
    .asciz "%08llx-%04llx-7000-8000-%012llx"
l_fmt_iso:
    .asciz "%Y-%m-%dT%H:%M:%SZ"

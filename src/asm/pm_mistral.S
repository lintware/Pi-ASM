.include "pm_asm_abi.inc"
.include "pm_common_defs.inc"

.equ M_KEY_CAP, 8192

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.p2align 2
l_mbcs19:
    mov x0, x19
    b _pm_bcs

.p2align 2
l_mbch19:
    mov x0, x19
    b _pm_buf_append_char

.p2align 2
l_mbkv19:
    mov x0, x19
    b _pm_bkv

.p2align 2
l_mbkvn19:
    mov x0, x19
    b _pm_bkvn

.p2align 2
l_mcomma19:
    mov x0, x19
    b _pm_comma

.p2align 2
l_mjemit19:
    mov x0, x19
    b _pm_jemit

.p2align 2
l_m_norm_id:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #32
    cbz x19, Lmn_hash_def
    ldrb w9, [x19]
    cbz w9, Lmn_hash_def
    mov x21, #0
    mov x22, #0
Lmn_scan:
    ldrb w23, [x19, x21]
    cbz w23, Lmn_scan_done
    mov w0, w23
    bl _pm_is_alnum
    cbz w0, Lmn_scan_next
    cmp x22, #10
    b.hs Lmn_scan_inc
    strb w23, [sp, x22]
Lmn_scan_inc:
    add x22, x22, #1
Lmn_scan_next:
    add x21, x21, #1
    b Lmn_scan
Lmn_scan_done:
    cmp x22, #9
    b.ne Lmn_hash
    mov x0, x20
    mov x1, sp
    mov x2, #9
    bl _memcpy
    strb wzr, [x20, #9]
    b _pm_ep_24
Lmn_hash_def:
    mov w0, #CS_ALNUM36
    bl _pm_sp
    mov x19, x0
    mov x21, #1
Lmn_hash:
    mov x0, x19
    mov x1, x21
    bl _pm_fnv1a64
    mov x22, x0
    mov w0, #CS_ALNUM36
    bl _pm_sp
    mov x23, x0
    mov x21, #0
    mov x10, #36
Lmn_b36:
    udiv x11, x22, x10
    msub x12, x11, x10, x22
    ldrb w13, [x23, x12]
    strb w13, [x20, x21]
    mov x22, x11
    add x21, x21, #1
    cmp x21, #9
    b.lo Lmn_b36
    strb wzr, [x20, #9]
    b _pm_ep_24

.p2align 2
l_m_build_body:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #144
    uxtw x9, w5
    stp x4, x9, [sp, #104]
    mov w1, #CS_SCR_M_HDR
    add x2, sp, #104
    bl l_mjemit19
    mov x0, x19
    mov x1, x20
    mov w2, #TOOL_FMT_MISTRAL
    bl _pm_emit_tools_json
    mov x0, x21
    mov x1, x22
    add x2, sp, #64
    bl _pm_cl_find_img_user
    str x0, [sp, #72]
    mov w1, #CS_M_J_MSGS
    bl l_mbcs19
    str xzr, [sp, #32]
    mov x25, #0
    mov x26, #0
Lmbb_schk:
    cmp x25, x22
    b.hs Lmbb_semit
    mov x9, #SZ_PM_MSG
    madd x27, x25, x9, x21
    ldr w10, [x27, #OFF_MSG_ROLE]
    cbnz w10, Lmbb_schkn
    ldr x11, [x27, #OFF_MSG_TEXT_LEN]
    cbz x11, Lmbb_schkn
    mov x26, #1
    b Lmbb_semit
Lmbb_schkn:
    add x25, x25, #1
    b Lmbb_schk
Lmbb_semit:
    cbnz x26, Lmbb_ml0
    cbz x20, Lmbb_ml0
    ldr x27, [x20, #OFF_PCFG_SYS]
    cbz x27, Lmbb_ml0
    ldrb w9, [x27]
    cbz w9, Lmbb_ml0
    add x1, sp, #32
    bl l_mcomma19
    mov w1, #CS_M_J_RSYS
    mov x2, x27
    bl l_mbkv19
    mov w1, #0x7d
    bl l_mbch19
Lmbb_ml0:
    mov x25, #0
Lmbb_mloop:
    cmp x25, x22
    b.hs Lmbb_end
    mov x9, #SZ_PM_MSG
    madd x26, x25, x9, x21
    ldr w10, [x26, #OFF_MSG_ROLE]
    cbz w10, Lmbb_sys
    cmp w10, #1
    b.eq Lmbb_user
    cmp w10, #2
    b.eq Lmbb_asst
    cmp w10, #3
    b.eq Lmbb_tool
    b Lmbb_mnext
Lmbb_sys:
    ldr x11, [x26, #OFF_MSG_TEXT_LEN]
    cbz x11, Lmbb_mnext
    add x1, sp, #32
    bl l_mcomma19
    mov w1, #CS_M_J_RSYS
    ldp x2, x3, [x26, #OFF_MSG_TEXT]
    bl l_mbkvn19
    mov w1, #0x7d
    bl l_mbch19
    b Lmbb_mnext
Lmbb_user:
    add x1, sp, #32
    bl l_mcomma19
    ldr x9, [sp, #64]
    cmp x26, x9
    b.eq Lmbb_u_img
    mov w1, #CS_M_J_RUSER
    ldp x2, x3, [x26, #OFF_MSG_TEXT]
    bl l_mbkvn19
    mov w1, #0x7d
    bl l_mbch19
    b Lmbb_mnext
Lmbb_u_img:
    mov x0, sp
    mov x1, #1024
    bl _pm_buf_init
    ldr x0, [sp, #72]
    mov x1, sp
    add x2, sp, #80
    bl _pm_load_image_b64
    cbz w0, Lmbb_u_imgok
    mov x0, sp
    bl _pm_buf_free
    mov w0, #1
    b _pm_ep_28
Lmbb_u_imgok:
    ldp x9, x10, [x26, #OFF_MSG_TEXT]
    stp x9, x10, [sp, #104]
    ldr w9, [sp, #80]
    mov w10, #CS_PNG
    mov w11, #CS_JPEG
    cmp w9, #0
    csel w10, w10, w11, eq
    str x10, [sp, #120]
    ldp x9, x10, [sp]
    stp x9, x10, [sp, #128]
    mov w1, #CS_SCR_M_UIMG
    add x2, sp, #104
    bl l_mjemit19
    mov x0, sp
    bl _pm_buf_free
    b Lmbb_mnext
Lmbb_asst:
    ldr x27, [x26, #OFF_MSG_TC_CNT]
    ldp x9, x10, [x26, #OFF_MSG_TEXT]
    cbnz x27, Lmbb_a_go
    cbz x10, Lmbb_mnext
Lmbb_a_go:
    add x1, sp, #32
    bl l_mcomma19
    mov w1, #CS_M_J_RASST
    bl l_mbcs19
    ldp x2, x3, [x26, #OFF_MSG_TEXT]
    cbz x2, Lmbb_a_tcs
    cbz x3, Lmbb_a_tcs
    mov w1, #CS_M_J_ACONT
    bl l_mbkvn19
    mov w1, #CS_M_J_ACEND
    bl l_mbcs19
Lmbb_a_tcs:
    cbz x27, Lmbb_a_end
    mov w1, #CS_M_J_ATCS
    bl l_mbcs19
    mov x28, #0
Lmbb_a_tcl:
    cmp x28, x27
    b.hs Lmbb_a_tce
    cbz x28, Lmbb_a_tc0
    mov w1, #0x2c
    bl l_mbch19
Lmbb_a_tc0:
    ldr x10, [x26, #OFF_MSG_TCS]
    add x10, x10, x28, lsl #5
    str x10, [sp, #48]
    ldr x0, [x10, #OFF_TC_ID]
    add x1, sp, #88
    bl l_m_norm_id
    mov x0, sp
    mov x1, #128
    bl _pm_buf_init
    ldr x10, [sp, #48]
    mov x0, sp
    ldp x1, x2, [x10, #OFF_TC_ARGS]
    bl _pm_append_raw_json
    add x9, sp, #88
    ldr x10, [sp, #48]
    ldr x10, [x10, #OFF_TC_NAME]
    stp x9, x10, [sp, #104]
    ldp x9, x10, [sp]
    stp x9, x10, [sp, #120]
    mov w1, #CS_SCR_M_TC
    add x2, sp, #104
    bl l_mjemit19
    mov x0, sp
    bl _pm_buf_free
    add x28, x28, #1
    b Lmbb_a_tcl
Lmbb_a_tce:
    mov w1, #0x5d
    bl l_mbch19
Lmbb_a_end:
    mov w1, #0x7d
    bl l_mbch19
    b Lmbb_mnext
Lmbb_tool:
    add x1, sp, #32
    bl l_mcomma19
    ldr x0, [x26, #OFF_MSG_TCID]
    add x1, sp, #88
    bl l_m_norm_id
    mov w1, #CS_M_J_RTOOL
    add x2, sp, #88
    bl l_mbkv19
    ldr x2, [x26, #OFF_MSG_TNAME]
    cbz x2, Lmbb_t_noname
    ldrb w9, [x2]
    cbz w9, Lmbb_t_noname
    mov w1, #CS_M_J_TNAME
    bl l_mbkv19
Lmbb_t_noname:
    mov x0, sp
    mov x1, #128
    bl _pm_buf_init
    ldrb w9, [x26, #OFF_MSG_IS_ERR]
    cbz w9, Lmbb_t_noepfx
    mov x0, sp
    mov w1, #CS_M_ERR_PFX
    bl _pm_bcs
Lmbb_t_noepfx:
    ldp x1, x2, [x26, #OFF_MSG_TEXT]
    cbz x1, Lmbb_t_empty
    cbz x2, Lmbb_t_empty
    mov x0, sp
    bl _pm_buf_append
    b Lmbb_t_emit
Lmbb_t_empty:
    mov x0, sp
    mov w1, #CS_M_NO_OUT
    bl _pm_bcs
Lmbb_t_emit:
    mov w1, #CS_M_J_TCONT
    ldp x2, x3, [sp]
    bl l_mbkvn19
    mov x0, sp
    bl _pm_buf_free
    mov w1, #CS_M_J_TEND
    bl l_mbcs19
Lmbb_mnext:
    add x25, x25, #1
    b Lmbb_mloop
Lmbb_end:
    mov w1, #CS_G_J_ARR_END
    bl l_mbcs19
    mov w0, #0
    b _pm_ep_28

.p2align 2
l_m_parse_chunk:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #128
    cbz x20, Lmpc_done
    ldr w9, [x20, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lmpc_done
    mov x0, x20
    mov w1, #CS_K_ERROR
    bl _pm_jog
    mov x1, x0
    mov x0, x19
    bl _pm_cl_set_err_obj
    cbnz w0, Lmpc_done
    mov x0, x20
    mov w1, #CS_K_DETAIL
    bl _pm_jog
    mov x1, x0
    mov x0, x19
    bl _pm_cl_set_err_obj
    cbnz w0, Lmpc_done
    mov x0, x20
    mov w1, #CS_K_USAGE
    bl _pm_jog
    cbz x0, Lmpc_choices
    mov x22, x0
    mov w1, #CS_M_USG_KEYS
    mov x2, sp
    bl _pm_jgn_u64_tbl
    ldp x23, x24, [sp, #0]
    ldr x25, [sp, #16]
    mov x26, #0
    mov x0, x22
    mov w1, #CS_K_PTD1
    bl _pm_jog
    cbnz x0, Lmpc_u_ptd
    mov x0, x22
    mov w1, #CS_K_PTD2
    bl _pm_jog
    cbz x0, Lmpc_u_nc
Lmpc_u_ptd:
    mov w1, #CS_K_CACHED_T
    mov x2, sp
    bl _pm_jgn
    cbnz w0, Lmpc_u_cset
Lmpc_u_nc:
    mov x0, x22
    mov w1, #CS_K_NCACHED_T
    mov x2, sp
    bl _pm_jgn
    cbz w0, Lmpc_u_store
Lmpc_u_cset:
    ldr d0, [sp]
    fcvtzu x26, d0
Lmpc_u_store:
    cmp x26, x23
    csel x26, x23, x26, hi
    sub x9, x23, x26
    add x10, x19, #OFF_CS_USAGE
    stp x9, x24, [x10, #OFF_USG_IN]
    stp x26, xzr, [x10, #OFF_USG_CR]
    cbnz x25, Lmpc_utot
    add x25, x9, x24
    add x25, x25, x26
Lmpc_utot:
    str x25, [x10, #OFF_USG_TOT]
Lmpc_choices:
    mov x0, x20
    mov w1, #CS_K_CHOICES
    bl _pm_jog
    cbz x0, Lmpc_done
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #4
    b.ne Lmpc_done
    ldp x10, x11, [x0, #OFF_JVAL_ARR_ITEMS]
    cbz x11, Lmpc_done
    ldr x22, [x10]
    cbz x22, Lmpc_done
    mov x0, x22
    mov w1, #CS_K_FIN_RSN
    add x2, sp, #16
    bl _pm_jgs
    cbz w0, Lmpc_delta
    mov w9, #1
    str w9, [x19, #OFF_CS_GOTFIN]
    ldp x23, x24, [sp, #16]
    mov x0, x23
    mov x1, x24
    mov w2, #CS_M_STOP_TBL
    bl _pm_str_table_match
    tbnz w0, #31, Lmpc_fin_oth
    cmp w0, #4
    b.eq Lmpc_fin_srv
    cmp w0, #2
    mov w9, #2
    csel w9, w9, w0, hs
    str w9, [x19, #OFF_CS_STOP]
    b Lmpc_delta
Lmpc_fin_srv:
    mov w9, #3
    str w9, [x19, #OFF_CS_STOP]
    mov x0, x19
    mov w1, #CS_M_ERR_SRV
    bl _pm_cl_set_err_id
    b Lmpc_delta
Lmpc_fin_oth:
    mov w9, #3
    str w9, [x19, #OFF_CS_STOP]
    mov x0, x19
    mov w1, #CS_G_ERR_STOP
    bl _pm_cl_set_err_id
    add x0, x19, #OFF_CS_ERR
    mov x1, x23
    mov x2, x24
    bl _pm_buf_append
Lmpc_delta:
    mov w1, #CS_K_DELTA
    mov w2, #CS_K_MESSAGE
    cmp w21, #0
    csel w1, w1, w2, ne
    mov x0, x22
    bl _pm_jog
    mov x23, x0
    cbz x23, Lmpc_done
    mov x0, x23
    mov w1, #CS_K_CONTENT
    bl _pm_jog
    cbz x0, Lmpc_tcs
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #3
    b.ne Lmpc_carr
    ldp x1, x2, [x0, #OFF_JVAL_STR]
    cbz x2, Lmpc_tcs
    mov x0, x19
    bl _pm_cl_emit_text
    b Lmpc_tcs
Lmpc_carr:
    cmp w9, #4
    b.ne Lmpc_tcs
    ldp x24, x25, [x0, #OFF_JVAL_ARR_ITEMS]
    mov x26, #0
Lmpc_cloop:
    cmp x26, x25
    b.hs Lmpc_tcs
    ldr x27, [x24, x26, lsl #3]
    cbz x27, Lmpc_cnext
    ldr w9, [x27, #OFF_JVAL_TYPE]
    cmp w9, #3
    b.ne Lmpc_cobj
    ldp x1, x2, [x27, #OFF_JVAL_STR]
    cbz x2, Lmpc_cnext
    mov x0, x19
    bl _pm_cl_emit_text
    b Lmpc_cnext
Lmpc_cobj:
    cmp w9, #5
    b.ne Lmpc_cnext
    mov x0, x27
    mov w1, #CS_V_K_TYPE
    add x2, sp, #16
    bl _pm_jgs
    cbz w0, Lmpc_cnext
    ldp x0, x1, [sp, #16]
    mov w2, #CS_K_TEXT
    bl _pm_seq
    cbz w0, Lmpc_cnext
    mov x0, x27
    mov w1, #CS_K_TEXT
    add x2, sp, #16
    bl _pm_jgs
    cbz w0, Lmpc_cnext
    mov x0, x19
    ldp x1, x2, [sp, #16]
    bl _pm_cl_emit_text
Lmpc_cnext:
    add x26, x26, #1
    b Lmpc_cloop
Lmpc_tcs:
    mov x0, x23
    mov w1, #CS_K_TCALLS
    bl _pm_jog
    cbz x0, Lmpc_done
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #4
    b.ne Lmpc_done
    ldp x24, x25, [x0, #OFF_JVAL_ARR_ITEMS]
    mov x26, #0
Lmpc_tcloop:
    cmp x26, x25
    b.hs Lmpc_done
    ldr x27, [x24, x26, lsl #3]
    cbz x27, Lmpc_tcnext
    str wzr, [sp, #40]
    stp xzr, xzr, [sp, #16]
    mov x0, x27
    mov w1, #CS_K_ID
    add x2, sp, #16
    bl _pm_jgs
    cbz w0, Lmpc_tc_idx
    ldp x0, x1, [sp, #16]
    cbz x1, Lmpc_tc_idx
    mov w2, #CS_M_NULL
    bl _pm_seq
    cbnz w0, Lmpc_tc_idx
    mov w9, #1
    str w9, [sp, #40]
Lmpc_tc_idx:
    cbz w21, Lmpc_tc_noidx
    mov x0, x27
    mov w1, #CS_K_INDEX
    mov x2, sp
    bl _pm_jgn
    cbz w0, Lmpc_tc_noidx
    ldr d0, [sp]
    fcvtzs x9, d0
    str x9, [sp, #32]
    mov x0, x19
    mov x1, x9
    bl _pm_cl_slot_find_bidx
    mov x28, x0
    cbnz x28, Lmpc_tc_have
    b Lmpc_tc_alloc
Lmpc_tc_noidx:
    ldr w9, [sp, #40]
    cbz w9, Lmpc_tc_new
    mov x0, x19
    ldp x1, x2, [sp, #16]
    bl _pm_cl_slot_find_id
    mov x28, x0
    cbnz x28, Lmpc_tc_have
Lmpc_tc_new:
    ldr w1, [x19, #OFF_CS_TCCNT]
    str x1, [sp, #32]
Lmpc_tc_alloc:
    ldr w1, [x19, #OFF_CS_TCCNT]
    mov x0, x19
    bl _pm_cl_slot_get
    mov x28, x0
    cbz x28, Lmpc_done
    ldr x9, [sp, #32]
    str x9, [x28, #OFF_CTC_BIDX]
Lmpc_tc_have:
    ldr x9, [x28, #(OFF_CTC_ID + OFF_BUF_LEN)]
    cbnz x9, Lmpc_tc_fn2
    ldr w9, [sp, #40]
    cbz w9, Lmpc_tc_genid
    add x0, x28, #OFF_CTC_ID
    ldp x1, x2, [sp, #16]
    bl _pm_buf_append
    b Lmpc_tc_fn2
Lmpc_tc_genid:
    ldr x9, [sp, #32]
    sub sp, sp, #16
    str x9, [sp, #0]
    add x0, sp, #(16 + 48)
    mov x1, #32
    mov w2, #CS_M_TC_SEED
    bl _pm_snpr_id
    add sp, sp, #16
    add x0, sp, #48
    add x1, sp, #80
    bl l_m_norm_id
    add x0, x28, #OFF_CTC_ID
    add x1, sp, #80
    mov x2, #9
    bl _pm_buf_append
Lmpc_tc_fn2:
    mov x0, x27
    mov w1, #CS_K_FUNC
    bl _pm_jog
    mov x27, x0
    cbz x27, Lmpc_tcnext
    mov x0, x27
    mov w1, #CS_K_NAME
    add x2, sp, #16
    bl _pm_jgs
    cbz w0, Lmpc_tc_arg
    ldr x9, [x28, #(OFF_CTC_NAME + OFF_BUF_LEN)]
    cbnz x9, Lmpc_tc_arg
    add x0, x28, #OFF_CTC_NAME
    ldp x1, x2, [sp, #16]
    bl _pm_buf_append
Lmpc_tc_arg:
    mov x0, x27
    mov w1, #CS_K_ARGUMENTS
    bl _pm_jog
    cbz x0, Lmpc_tcnext
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #3
    b.ne Lmpc_tc_argobj
    ldp x1, x2, [x0, #OFF_JVAL_STR]
    add x0, x28, #OFF_CTC_ARGS
    bl _pm_buf_append
    b Lmpc_tcnext
Lmpc_tc_argobj:
    add x1, x28, #OFF_CTC_ARGS
    bl _pm_json_stringify
Lmpc_tcnext:
    add x26, x26, #1
    b Lmpc_tcloop
Lmpc_done:
    b _pm_ep_28

.p2align 2
l_m_parse_sse_chunk:
    mov w2, #1
    b l_m_parse_chunk

.p2align 2
l_m_handle_sse:
    adrp x2, l_m_parse_sse_chunk@PAGE
    add x2, x2, l_m_parse_sse_chunk@PAGEOFF
    b _pm_cl_handle_sse_json

.p2align 2
l_m_on_bytes:
    adrp x3, l_m_handle_sse@PAGE
    add x3, x3, l_m_handle_sse@PAGEOFF
    b _pm_cl_sse_on_bytes

.globl _pm_mistral_stream
.p2align 2
_pm_mistral_stream:
    mov x9, x30
    bl _pm_pro_28
    sub sp, sp, #832
    mov x19, x8
    mov x20, x0
    mov x21, x1
    mov x22, x2
    mov x23, x5
    stp x3, x4, [sp, #0]
    bl _pm_str_ensure
    cbz x22, Lms_noab0
    ldarb w9, [x22]
    cbz w9, Lms_noab0
    mov x8, x19
    mov w0, #CS_EMPTY
    bl _pm_sp
    mov w1, #4
    bl _pm_msg_assistant
    b Lms_exit
Lms_noab0:
    mov x0, x23
    mov w1, #CS_M_DEF_MOD
    bl _pm_cl_resolve_model
    mov x25, x0
    mov w26, w1
    mov x0, #1
    mov x1, #M_KEY_CAP
    bl _calloc
    mov x27, x0
    cbz x27, Lms_exit
    add x0, sp, #32
    mov x1, #256
    bl _pm_buf_init
    mov x0, x23
    mov w1, #CS_M_ENV_KEY
    mov x2, x27
    mov x3, #M_KEY_CAP
    bl _pm_cl_resolve_key
    mov w28, w0
    cmp w28, #0
    b.ge Lms_key_ok
    bl _pm_cl_err_cfg_id
    mov w1, w0
    b Lms_err_id
Lms_key_ok:
    mov x9, #0
    cbz x23, Lms_url_def
    ldr x9, [x23, #OFF_PCFG_URL]
    cbz x9, Lms_url_def
    ldrb w10, [x9]
    cbnz w10, Lms_url_set
Lms_url_def:
    mov w0, #CS_M_DEF_URL
    bl _pm_sp
    mov x9, x0
Lms_url_set:
    add x0, sp, #32
    mov x1, x9
    bl _pm_buf_append_cstr
    add x0, sp, #32
    bl _pm_buf_strip_slash
    ldr x0, [sp, #(32 + OFF_BUF_DATA)]
    mov w1, #CS_M_DEF_URL
    bl _pm_scmp
    cbnz w0, Lms_url_path
    cbnz w28, Lms_url_path
    mov w1, #CS_M_ERR_KEY
    b Lms_err_id
Lms_url_path:
    ldp x0, x1, [sp, #32]
    mov w2, #CS_M_P_CHAT
    bl _pm_sends
    cbnz w0, Lms_build
    ldp x0, x1, [sp, #32]
    mov w2, #CS_V_P_V1
    bl _pm_sends
    mov w1, #CS_M_P_CHAT
    mov w2, #CS_M_P_V1CHAT
    cmp w0, #0
    csel w1, w1, w2, ne
    add x0, sp, #32
    bl _pm_bcs
Lms_build:
    add x0, sp, #56
    mov x1, #1024
    bl _pm_buf_init
    add x0, sp, #56
    mov x1, x23
    mov x2, x20
    mov x3, x21
    mov x4, x25
    mov w5, w26
    bl l_m_build_body
    cbz w0, Lms_do_http
    add x0, sp, #56
    bl _pm_buf_free
    mov w1, #CS_IMAGE_ERR
Lms_err_id:
    mov x0, x19
    bl _pm_cl_make_err_id
    b Lms_clean_url
Lms_do_http:
    mov w0, #7
    mov x1, x22
    ldp x2, x3, [sp, #0]
    bl _pm_cl_state_new
    mov x28, x0
    add x0, sp, #80
    mov x1, #128
    bl _pm_buf_init
    add x25, sp, #128
    mov w0, #CS_HDR_CT
    bl _pm_sp
    str x0, [x25], #8
    mov w0, #CS_HDR_ACCEPT_SSE
    bl _pm_sp
    str x0, [x25], #8
    ldrb w10, [x27]
    cbz w10, Lms_hdr_null
    add x0, sp, #80
    mov w1, #CS_HDR_AUTH
    mov x2, x27
    mov x3, x25
    bl _pm_cl_hdr_kv
    mov x25, x0
Lms_hdr_null:
    str xzr, [x25]
    ldr x0, [sp, #(32 + OFF_BUF_DATA)]
    add x1, sp, #128
    add x2, sp, #56
    mov x3, x22
    adrp x4, l_m_on_bytes@PAGE
    add x4, x4, l_m_on_bytes@PAGEOFF
    mov x5, x28
    add x6, sp, #168
    add x7, sp, #544
    bl _pm_cl_http_post
    mov w26, w0
    add x0, sp, #80
    bl _pm_buf_zero_free
    mov x0, x27
    mov x1, #M_KEY_CAP
    bl _pm_zero
    mov x0, x28
    adrp x1, l_m_handle_sse@PAGE
    add x1, x1, l_m_handle_sse@PAGEOFF
    bl _pm_cl_sse_end
    cbnz w26, Lms_fin
    ldr x9, [sp, #168]
    sub x9, x9, #200
    cmp x9, #100
    b.hs Lms_parse_raw
    ldr w9, [x28, #OFF_CS_HASERR]
    cbnz w9, Lms_fin
    ldr w9, [x28, #OFF_CS_EVCNT]
    cbnz w9, Lms_fin
Lms_parse_raw:
    ldp x20, x21, [x28, #OFF_CS_RAW]
    cbz x20, Lms_fin
    cbz x21, Lms_fin
    mov x0, x28
    mov x1, x20
    mov x2, x21
    bl _pm_cl_parse_json
    cbz x0, Lms_fin
    mov x1, x0
    mov x0, x28
    mov w2, #0
    bl l_m_parse_chunk
Lms_fin:
    mov x0, x19
    mov x1, x28
    mov w2, w26
    ldr x3, [sp, #168]
    add x4, sp, #544
    bl _pm_cl_finish
    mov x0, x28
    bl _pm_cl_state_free
    add x0, sp, #56
    bl _pm_buf_free
Lms_clean_url:
    add x0, sp, #32
    bl _pm_buf_free
    mov x0, x27
    mov x1, #M_KEY_CAP
    bl _pm_zero_free
Lms_exit:
    b _pm_ep_28

.include "pm_asm_abi.inc"
.include "pm_clouds_blob_z.inc"

.equ M_KEY_CAP, 8192

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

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
    ldrb w9, [x19, x21]
    cbz w9, Lmn_scan_done
    sub w10, w9, #0x30
    cmp w10, #10
    b.lo Lmn_is_al
    sub w10, w9, #0x41
    cmp w10, #26
    b.lo Lmn_is_al
    sub w10, w9, #0x61
    cmp w10, #26
    b.hs Lmn_scan_next
Lmn_is_al:
    cmp x22, #10
    b.hs Lmn_scan_inc
    strb w9, [sp, x22]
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
    bl _pm_cl_str
    mov x19, x0
    mov x21, #1
Lmn_hash:
    mov x0, x19
    mov x1, x21
    bl _pm_fnv1a64
    mov x22, x0
    mov w0, #CS_ALNUM36
    bl _pm_cl_str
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
    sub sp, sp, #112
    mov x23, x4
    mov w24, w5
    mov x0, x19
    mov w1, #CS_M_J_MOD
    mov x2, x23
    bl _pm_cl_bkv
    mov x0, x19
    mov w1, #CS_M_J_MAXTOK
    bl _pm_cl_bcs
    mov x0, x19
    mov w1, w24
    bl _pm_buf_append_u64
    mov x0, x19
    mov w1, #CS_M_J_STREAM
    bl _pm_cl_bcs
    cbz x20, Lmbb_msgs
    ldr x25, [x20, #OFF_PCFG_TOOLS]
    cbz x25, Lmbb_msgs
    mov w9, #OFF_TREG_COUNT
    ldr x26, [x25, x9]
    cbz x26, Lmbb_msgs
    mov x0, x19
    mov w1, #CS_M_J_TOOLS
    bl _pm_cl_bcs
    mov x27, #0
Lmbb_tloop:
    cmp x27, x26
    b.hs Lmbb_tend
    cbz x27, Lmbb_t0
    mov x0, x19
    mov w1, #0x2c
    bl _pm_buf_append_char
Lmbb_t0:
    add x28, x25, #OFF_TREG_TOOLS
    add x28, x28, x27, lsl #7
    mov x0, x19
    mov w1, #CS_M_J_T0
    ldr x2, [x28, #OFF_TDEF_NAME]
    bl _pm_cl_bkv
    ldr x2, [x28, #OFF_TDEF_DESC]
    ldr x3, [x28, #OFF_TDEF_NAME]
    cmp x2, #0
    csel x2, x2, x3, ne
    mov x0, x19
    mov w1, #CS_M_J_DESC
    bl _pm_cl_bkv
    mov x0, x19
    mov w1, #CS_M_J_PARAMS
    bl _pm_cl_bcs
    mov x0, x19
    mov x1, x28
    bl _pm_cl_emit_schema
    mov x0, x19
    mov w1, #CS_M_J_STRICT
    bl _pm_cl_bcs
    add x27, x27, #1
    b Lmbb_tloop
Lmbb_tend:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
Lmbb_msgs:
    mov x0, x21
    mov x1, x22
    add x2, sp, #64
    bl _pm_cl_find_img_user
    str x0, [sp, #72]
    mov x0, x19
    mov w1, #CS_M_J_MSGS
    bl _pm_cl_bcs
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
    mov x0, x19
    add x1, sp, #32
    bl _pm_cl_comma
    mov x0, x19
    mov w1, #CS_M_J_RSYS
    mov x2, x27
    bl _pm_cl_bkv
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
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
    mov x0, x19
    add x1, sp, #32
    bl _pm_cl_comma
    mov x0, x19
    mov w1, #CS_M_J_RSYS
    ldp x2, x3, [x26, #OFF_MSG_TEXT]
    bl _pm_cl_bkvn
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    b Lmbb_mnext
Lmbb_user:
    mov x0, x19
    add x1, sp, #32
    bl _pm_cl_comma
    ldr x9, [sp, #64]
    cmp x26, x9
    b.eq Lmbb_u_img
    mov x0, x19
    mov w1, #CS_M_J_RUSER
    ldp x2, x3, [x26, #OFF_MSG_TEXT]
    bl _pm_cl_bkvn
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    b Lmbb_mnext
Lmbb_u_img:
    mov x0, sp
    mov x1, #1024
    bl _pm_buf_init
    ldr x0, [sp, #72]
    mov x1, sp
    add x2, sp, #80
    bl _pm_cl_load_image
    cbz w0, Lmbb_u_imgok
    mov x0, sp
    bl _pm_buf_free
    mov w0, #1
    b _pm_ep_28
Lmbb_u_imgok:
    mov x0, x19
    mov w1, #CS_M_J_RUARR
    ldp x2, x3, [x26, #OFF_MSG_TEXT]
    bl _pm_cl_bkvn
    mov x0, x19
    mov w1, #CS_M_J_UIMG0
    bl _pm_cl_bcs
    ldr w9, [sp, #80]
    mov w1, #CS_PNG
    mov w2, #CS_JPEG
    cmp w9, #0
    csel w1, w1, w2, eq
    mov x0, x19
    bl _pm_cl_bcs
    mov x0, x19
    mov w1, #CS_M_J_UIMG1
    bl _pm_cl_bcs
    mov x0, x19
    ldp x1, x2, [sp]
    bl _pm_buf_append
    mov x0, x19
    mov w1, #CS_M_J_UIMG2
    bl _pm_cl_bcs
    mov x0, sp
    bl _pm_buf_free
    b Lmbb_mnext
Lmbb_asst:
    ldr x27, [x26, #OFF_MSG_TC_CNT]
    ldp x9, x10, [x26, #OFF_MSG_TEXT]
    cbnz x27, Lmbb_a_go
    cbz x10, Lmbb_mnext
Lmbb_a_go:
    mov x0, x19
    add x1, sp, #32
    bl _pm_cl_comma
    mov x0, x19
    mov w1, #CS_M_J_RASST
    bl _pm_cl_bcs
    ldp x2, x3, [x26, #OFF_MSG_TEXT]
    cbz x2, Lmbb_a_tcs
    cbz x3, Lmbb_a_tcs
    mov x0, x19
    mov w1, #CS_M_J_ACONT
    bl _pm_cl_bkvn
    mov x0, x19
    mov w1, #CS_M_J_ACEND
    bl _pm_cl_bcs
Lmbb_a_tcs:
    cbz x27, Lmbb_a_end
    mov x0, x19
    mov w1, #CS_M_J_ATCS
    bl _pm_cl_bcs
    mov x28, #0
Lmbb_a_tcl:
    cmp x28, x27
    b.hs Lmbb_a_tce
    cbz x28, Lmbb_a_tc0
    mov x0, x19
    mov w1, #0x2c
    bl _pm_buf_append_char
Lmbb_a_tc0:
    ldr x10, [x26, #OFF_MSG_TCS]
    add x10, x10, x28, lsl #5
    str x10, [sp, #48]
    ldr x0, [x10, #OFF_TC_ID]
    add x1, sp, #88
    bl l_m_norm_id
    mov x0, x19
    mov w1, #CS_M_J_TC0
    add x2, sp, #88
    bl _pm_cl_bkv
    ldr x10, [sp, #48]
    mov x0, x19
    mov w1, #CS_M_J_TCFN
    ldr x2, [x10, #OFF_TC_NAME]
    bl _pm_cl_bkv
    mov x0, sp
    mov x1, #128
    bl _pm_buf_init
    ldr x10, [sp, #48]
    mov x0, sp
    ldp x1, x2, [x10, #OFF_TC_ARGS]
    bl _pm_cl_raw_json
    mov x0, x19
    mov w1, #CS_M_J_TCARG
    ldp x2, x3, [sp]
    bl _pm_cl_bkvn
    mov x0, sp
    bl _pm_buf_free
    mov x0, x19
    mov w1, #CS_M_J_TCEND
    bl _pm_cl_bcs
    add x28, x28, #1
    b Lmbb_a_tcl
Lmbb_a_tce:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
Lmbb_a_end:
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    b Lmbb_mnext
Lmbb_tool:
    mov x0, x19
    add x1, sp, #32
    bl _pm_cl_comma
    ldr x0, [x26, #OFF_MSG_TCID]
    add x1, sp, #88
    bl l_m_norm_id
    mov x0, x19
    mov w1, #CS_M_J_RTOOL
    add x2, sp, #88
    bl _pm_cl_bkv
    ldr x2, [x26, #OFF_MSG_TNAME]
    cbz x2, Lmbb_t_noname
    ldrb w9, [x2]
    cbz w9, Lmbb_t_noname
    mov x0, x19
    mov w1, #CS_M_J_TNAME
    bl _pm_cl_bkv
Lmbb_t_noname:
    mov x0, sp
    mov x1, #128
    bl _pm_buf_init
    ldrb w9, [x26, #OFF_MSG_IS_ERR]
    cbz w9, Lmbb_t_noepfx
    mov x0, sp
    mov w1, #CS_M_ERR_PFX
    bl _pm_cl_bcs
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
    bl _pm_cl_bcs
Lmbb_t_emit:
    mov x0, x19
    mov w1, #CS_M_J_TCONT
    ldp x2, x3, [sp]
    bl _pm_cl_bkvn
    mov x0, sp
    bl _pm_buf_free
    mov x0, x19
    mov w1, #CS_M_J_TEND
    bl _pm_cl_bcs
Lmbb_mnext:
    add x25, x25, #1
    b Lmbb_mloop
Lmbb_end:
    mov x0, x19
    mov w1, #CS_G_J_ARR_END
    bl _pm_cl_bcs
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
    bl _pm_cl_jog
    mov x1, x0
    mov x0, x19
    bl _pm_cl_set_err_obj
    cbnz w0, Lmpc_done
    mov x0, x20
    mov w1, #CS_K_DETAIL
    bl _pm_cl_jog
    mov x1, x0
    mov x0, x19
    bl _pm_cl_set_err_obj
    cbnz w0, Lmpc_done
    mov x0, x20
    mov w1, #CS_K_USAGE
    bl _pm_cl_jog
    cbz x0, Lmpc_choices
    mov x22, x0
    mov x23, #0
    mov x24, #0
    mov x25, #0
    mov x26, #0
    mov x0, x22
    mov w1, #CS_K_PROMPT_T
    mov x2, sp
    bl _pm_cl_jgn
    cbz w0, Lmpc_u1
    ldr d0, [sp]
    fcvtzu x23, d0
Lmpc_u1:
    mov x0, x22
    mov w1, #CS_K_COMP_T
    mov x2, sp
    bl _pm_cl_jgn
    cbz w0, Lmpc_u2
    ldr d0, [sp]
    fcvtzu x24, d0
Lmpc_u2:
    mov x0, x22
    mov w1, #CS_K_TOTAL_T
    mov x2, sp
    bl _pm_cl_jgn
    cbz w0, Lmpc_u3
    ldr d0, [sp]
    fcvtzu x25, d0
Lmpc_u3:
    mov x0, x22
    mov w1, #CS_K_PTD1
    bl _pm_cl_jog
    cbnz x0, Lmpc_u_ptd
    mov x0, x22
    mov w1, #CS_K_PTD2
    bl _pm_cl_jog
    cbz x0, Lmpc_u_nc
Lmpc_u_ptd:
    mov w1, #CS_K_CACHED_T
    mov x2, sp
    bl _pm_cl_jgn
    cbz w0, Lmpc_u_nc
    ldr d0, [sp]
    fcvtzu x26, d0
    b Lmpc_u_store
Lmpc_u_nc:
    mov x0, x22
    mov w1, #CS_K_NCACHED_T
    mov x2, sp
    bl _pm_cl_jgn
    cbz w0, Lmpc_u_store
    ldr d0, [sp]
    fcvtzu x26, d0
Lmpc_u_store:
    cmp x26, x23
    csel x26, x23, x26, hi
    sub x9, x23, x26
    str x9, [x19, #(OFF_CS_USAGE + OFF_USG_IN)]
    str x24, [x19, #(OFF_CS_USAGE + OFF_USG_OUT)]
    str x26, [x19, #(OFF_CS_USAGE + OFF_USG_CR)]
    str xzr, [x19, #(OFF_CS_USAGE + OFF_USG_CW)]
    cbnz x25, Lmpc_utot
    add x25, x9, x24
    add x25, x25, x26
Lmpc_utot:
    str x25, [x19, #(OFF_CS_USAGE + OFF_USG_TOT)]
Lmpc_choices:
    mov x0, x20
    mov w1, #CS_K_CHOICES
    bl _pm_cl_jog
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
    bl _pm_cl_jgs
    cbz w0, Lmpc_delta
    mov w9, #1
    str w9, [x19, #OFF_CS_GOTFIN]
    ldp x23, x24, [sp, #16]
    mov x0, x23
    mov x1, x24
    mov w2, #CS_M_STOP_STOP
    bl _pm_cl_streq
    cbz w0, Lmpc_fin_tc
    str wzr, [x19, #OFF_CS_STOP]
    b Lmpc_delta
Lmpc_fin_tc:
    mov x0, x23
    mov x1, x24
    mov w2, #CS_M_STOP_TC
    bl _pm_cl_streq
    cbz w0, Lmpc_fin_len
    mov w9, #1
    str w9, [x19, #OFF_CS_STOP]
    b Lmpc_delta
Lmpc_fin_len:
    mov x0, x23
    mov x1, x24
    mov w2, #CS_M_STOP_LEN
    bl _pm_cl_streq
    cbnz w0, Lmpc_fin_len_set
    mov x0, x23
    mov x1, x24
    mov w2, #CS_M_STOP_MLEN
    bl _pm_cl_streq
    cbz w0, Lmpc_fin_err
Lmpc_fin_len_set:
    mov w9, #2
    str w9, [x19, #OFF_CS_STOP]
    b Lmpc_delta
Lmpc_fin_err:
    mov w9, #3
    str w9, [x19, #OFF_CS_STOP]
    mov w9, #1
    str w9, [x19, #OFF_CS_HASERR]
    add x0, x19, #OFF_CS_ERR
    bl _pm_buf_clear
    mov x0, x23
    mov x1, x24
    mov w2, #CS_M_STOP_ERR
    bl _pm_cl_streq
    cbz w0, Lmpc_fin_oth
    add x0, x19, #OFF_CS_ERR
    mov w1, #CS_M_ERR_SRV
    bl _pm_cl_bcs
    b Lmpc_delta
Lmpc_fin_oth:
    add x0, x19, #OFF_CS_ERR
    mov w1, #CS_G_ERR_STOP
    bl _pm_cl_bcs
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
    bl _pm_cl_jog
    mov x23, x0
    cbz x23, Lmpc_done
    mov x0, x23
    mov w1, #CS_K_CONTENT
    bl _pm_cl_jog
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
    bl _pm_cl_jgs
    cbz w0, Lmpc_cnext
    ldp x0, x1, [sp, #16]
    mov w2, #CS_K_TEXT
    bl _pm_cl_streq
    cbz w0, Lmpc_cnext
    mov x0, x27
    mov w1, #CS_K_TEXT
    add x2, sp, #16
    bl _pm_cl_jgs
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
    bl _pm_cl_jog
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
    bl _pm_cl_jgs
    cbz w0, Lmpc_tc_idx
    ldp x0, x1, [sp, #16]
    cbz x1, Lmpc_tc_idx
    mov w2, #CS_M_NULL
    bl _pm_cl_streq
    cbnz w0, Lmpc_tc_idx
    mov w9, #1
    str w9, [sp, #40]
Lmpc_tc_idx:
    cbz w21, Lmpc_tc_noidx
    mov x0, x27
    mov w1, #CS_K_INDEX
    mov x2, sp
    bl _pm_cl_jgn
    cbz w0, Lmpc_tc_noidx
    ldr d0, [sp]
    fcvtzs x9, d0
    str x9, [sp, #32]
    mov x0, x19
    mov x1, x9
    bl _pm_cl_slot_find_bidx
    mov x28, x0
    cbnz x28, Lmpc_tc_have
    ldr w1, [x19, #OFF_CS_TCCNT]
    mov x0, x19
    bl _pm_cl_slot_get
    mov x28, x0
    cbz x28, Lmpc_done
    ldr x9, [sp, #32]
    str x9, [x28, #OFF_CTC_BIDX]
    b Lmpc_tc_have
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
    mov w0, #CS_M_TC_SEED
    bl _pm_cl_str
    mov x2, x0
    add x0, sp, #(16 + 48)
    mov x1, #32
    bl _snprintf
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
    bl _pm_cl_jog
    mov x27, x0
    cbz x27, Lmpc_tcnext
    mov x0, x27
    mov w1, #CS_K_NAME
    add x2, sp, #16
    bl _pm_cl_jgs
    cbz w0, Lmpc_tc_arg
    ldr x9, [x28, #(OFF_CTC_NAME + OFF_BUF_LEN)]
    cbnz x9, Lmpc_tc_arg
    add x0, x28, #OFF_CTC_NAME
    ldp x1, x2, [sp, #16]
    bl _pm_buf_append
Lmpc_tc_arg:
    mov x0, x27
    mov w1, #CS_K_ARGUMENTS
    bl _pm_cl_jog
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
l_m_handle_sse:
    mov x9, x30
    bl _pm_pro_22m
    ldp x21, x22, [x20, #OFF_SSEV_DATA]
    cbz x21, Lmhs_d
    cbz x22, Lmhs_d
    ldr w9, [x19, #OFF_CS_EVCNT]
    add w9, w9, #1
    str w9, [x19, #OFF_CS_EVCNT]
    mov x0, x21
    mov x1, x22
    mov w2, #CS_DONE
    bl _pm_cl_streq
    cbnz w0, Lmhs_d
    mov x0, x19
    mov x1, x21
    mov x2, x22
    bl _pm_cl_parse_json
    cbnz x0, Lmhs_ok
    mov w9, #1
    str w9, [x19, #OFF_CS_HASERR]
    add x0, x19, #OFF_CS_ERR
    bl _pm_buf_clear
    add x0, x19, #OFF_CS_ERR
    mov w1, #CS_ERR_BADJSON
    bl _pm_cl_bcs
    b Lmhs_d
Lmhs_ok:
    mov x1, x0
    mov x0, x19
    mov w2, #1
    bl l_m_parse_chunk
Lmhs_d:
    b _pm_ep_22

.p2align 2
l_m_on_bytes:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #1536
    ldr x9, [x21, #OFF_CS_SIG]
    cbz x9, Lmob_noab
    ldarb w10, [x9]
    cbnz w10, Lmob_ab
Lmob_noab:
    cbz x20, Lmob_ok
    ldr x9, [x21, #(OFF_CS_RAW + OFF_BUF_LEN)]
    movz x10, #0x40, lsl #16
    cmp x9, x10
    b.hs Lmob_sse
    add x0, x21, #OFF_CS_RAW
    mov x1, x19
    mov x2, x20
    bl _pm_buf_append
Lmob_sse:
    mov x22, #0
Lmob_slice:
    cmp x22, x20
    b.hs Lmob_ok
    sub x23, x20, x22
    cmp x23, #256
    mov x9, #256
    csel x23, x23, x9, ls
    add x0, x21, #OFF_CS_SSE
    add x1, x19, x22
    mov x2, x23
    mov x3, sp
    mov x4, #64
    bl _pm_sse_push
    mov x24, x0
    mov x25, #0
Lmob_ev:
    cmp x25, x24
    b.hs Lmob_next
    add x9, x25, x25, lsl #1
    add x26, sp, x9, lsl #3
    mov x0, x21
    mov x1, x26
    bl l_m_handle_sse
    mov x0, x26
    bl _pm_sse_event_free
    add x25, x25, #1
    b Lmob_ev
Lmob_next:
    add x22, x22, x23
    b Lmob_slice
Lmob_ab:
    mov w0, #1
    b _pm_ep_26
Lmob_ok:
    mov w0, #0
    b _pm_ep_26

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
    bl _pm_cl_ensure
    cbz x22, Lms_noab0
    ldarb w9, [x22]
    cbz w9, Lms_noab0
    mov x8, x19
    mov w0, #CS_EMPTY
    bl _pm_cl_str
    mov w1, #4
    bl _pm_msg_assistant
    b Lms_exit
Lms_noab0:
    mov x25, #0
    cbz x23, Lms_mod_env
    ldr x25, [x23, #OFF_PCFG_MODEL]
    cbz x25, Lms_mod_env
    ldrb w9, [x25]
    cbnz w9, Lms_maxtok
Lms_mod_env:
    mov w0, #CS_ENV_MOD
    bl _pm_cl_str
    bl _getenv
    mov x25, x0
    cbz x25, Lms_mod_def
    ldrb w9, [x25]
    cbnz w9, Lms_maxtok
Lms_mod_def:
    mov w0, #CS_M_DEF_MOD
    bl _pm_cl_str
    mov x25, x0
Lms_maxtok:
    mov w26, #4096
    cbz x23, Lms_keyalloc
    ldr w9, [x23, #OFF_PCFG_MAXTOK]
    cbz w9, Lms_keyalloc
    mov w26, w9
Lms_keyalloc:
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
    mov w0, #CS_ERR_VAL_LONG
    mov w9, #CS_ERR_CRLF
    cmp w28, #-2
    csel w0, w9, w0, eq
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    bl _pm_cl_make_err
    b Lms_clean_url
Lms_key_ok:
    mov x9, #0
    cbz x23, Lms_url_def
    ldr x9, [x23, #OFF_PCFG_URL]
    cbz x9, Lms_url_def
    ldrb w10, [x9]
    cbnz w10, Lms_url_set
Lms_url_def:
    mov w0, #CS_M_DEF_URL
    bl _pm_cl_str
    mov x9, x0
Lms_url_set:
    add x0, sp, #32
    mov x1, x9
    bl _pm_buf_append_cstr
    add x0, sp, #32
    bl _pm_cl_strip_slash
    mov w0, #CS_M_DEF_URL
    bl _pm_cl_str
    mov x1, x0
    ldr x0, [sp, #(32 + OFF_BUF_DATA)]
    bl _strcmp
    cbnz w0, Lms_url_path
    cbnz w28, Lms_url_path
    mov w0, #CS_M_ERR_KEY
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    bl _pm_cl_make_err
    b Lms_clean_url
Lms_url_path:
    ldp x0, x1, [sp, #32]
    mov w2, #CS_M_P_CHAT
    bl _pm_cl_ends_with
    cbnz w0, Lms_build
    ldp x0, x1, [sp, #32]
    mov w2, #CS_V_P_V1
    bl _pm_cl_ends_with
    mov w1, #CS_M_P_CHAT
    mov w2, #CS_M_P_V1CHAT
    cmp w0, #0
    csel w1, w1, w2, ne
    add x0, sp, #32
    bl _pm_cl_bcs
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
    mov w0, #CS_IMAGE_ERR
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    bl _pm_cl_make_err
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
    mov w25, #0
    mov w0, #CS_HDR_CT
    bl _pm_cl_str
    add x9, sp, #128
    str x0, [x9, w25, uxtw #3]
    add w25, w25, #1
    mov w0, #CS_HDR_ACCEPT_SSE
    bl _pm_cl_str
    add x9, sp, #128
    str x0, [x9, w25, uxtw #3]
    add w25, w25, #1
    ldrb w10, [x27]
    cbz w10, Lms_hdr_null
    add x0, sp, #80
    mov w1, #CS_HDR_AUTH
    bl _pm_cl_bcs
    add x0, sp, #80
    mov x1, x27
    bl _pm_buf_append_cstr
    ldr x0, [sp, #(80 + OFF_BUF_DATA)]
    add x9, sp, #128
    str x0, [x9, w25, uxtw #3]
    add w25, w25, #1
Lms_hdr_null:
    add x9, sp, #128
    str xzr, [x9, w25, uxtw #3]
    str xzr, [sp, #168]
    strb wzr, [sp, #544]
    ldr x0, [sp, #(32 + OFF_BUF_DATA)]
    add x1, sp, #128
    ldp x2, x3, [sp, #56]
    mov x4, x22
    adrp x5, l_m_on_bytes@PAGE
    add x5, x5, l_m_on_bytes@PAGEOFF
    mov x6, x28
    add x7, sp, #168
    sub sp, sp, #16
    add x9, sp, #(16 + 544)
    mov x10, #256
    stp x9, x10, [sp, #0]
    bl _pm_http_stream
    add sp, sp, #16
    mov w26, w0
    ldp x0, x1, [sp, #80]
    cbz x0, Lms_hfr
    bl _pm_zero
Lms_hfr:
    add x0, sp, #80
    bl _pm_buf_free
    mov x0, x27
    mov x1, #M_KEY_CAP
    bl _pm_zero
    add x0, x28, #OFF_CS_SSE
    add x1, sp, #176
    mov x2, #15
    bl _pm_sse_end
    mov x20, x0
    mov x21, #0
Lms_endev:
    cmp x21, x20
    b.hs Lms_non_sse
    add x9, x21, x21, lsl #1
    add x24, sp, #176
    add x24, x24, x9, lsl #3
    mov x0, x28
    mov x1, x24
    bl l_m_handle_sse
    mov x0, x24
    bl _pm_sse_event_free
    add x21, x21, #1
    b Lms_endev
Lms_non_sse:
    cbnz w26, Lms_fin
    ldr x9, [sp, #168]
    cmp x9, #200
    b.lt Lms_parse_raw
    cmp x9, #300
    b.ge Lms_parse_raw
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
    bl _pm_zero
    mov x0, x27
    bl _free
Lms_exit:
    b _pm_ep_28

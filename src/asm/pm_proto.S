.include "pm_asm_abi.inc"
.include "pm_proto_blob_z.inc"

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.p2align 2
l_pr_ensure:
    adrp x17, Lproto_bss@PAGE
    add x17, x17, Lproto_bss@PAGEOFF
    ldar x16, [x17]
    cmp x16, #2
    b.eq Lpre_done
    mov x16, #PM_PROTO_BLOB_RAW_LEN
    adrp x15, Lpm_proto_blob_z@PAGE
    add x15, x15, Lpm_proto_blob_z@PAGEOFF
    mov x14, #PM_PROTO_BLOB_Z_LEN
    b _pm_zlib_unpack_once
Lpre_done:
    ret

.p2align 2
l_pr:
    adrp x9, Lproto_bss@PAGE
    add x9, x9, Lproto_bss@PAGEOFF
    add x0, x9, w0, uxtw
    ret

.p2align 2
l_pbcs:
    adrp x9, Lproto_bss@PAGE
    add x9, x9, Lproto_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_buf_append_cstr

.p2align 2
l_pjstr:
    mov x9, x30
    bl _pm_pro_20m
    cbnz x20, Lpjs_go
    mov w0, #PR_EMPTY
    bl l_pr
    mov x20, x0
Lpjs_go:
    mov x0, x20
    bl _strlen
    mov x2, x0
    mov x0, x19
    mov x1, x20
    bl _pm_buf_append_json_str
    b _pm_ep_20

.p2align 2
l_pjstrn:
    cbnz x1, Lpjsn_go
    adrp x1, Lproto_bss@PAGE
    add x1, x1, Lproto_bss@PAGEOFF
    add x1, x1, #PR_EMPTY
    mov x2, #0
Lpjsn_go:
    b _pm_buf_append_json_str

.p2align 2
l_pkv:
    mov x9, x30
    bl _pm_pro_22m
    mov x0, x19
    mov w1, w20
    bl l_pbcs
    mov x0, x19
    mov x1, x21
    bl l_pjstr
    b _pm_ep_22

.p2align 2
l_pkvn:
    mov x9, x30
    bl _pm_pro_22m
    mov x0, x19
    mov w1, w20
    bl l_pbcs
    mov x0, x19
    mov x1, x21
    mov x2, x22
    bl l_pjstrn
    b _pm_ep_22

.p2align 2
l_pjog:
    adrp x9, Lproto_bss@PAGE
    add x9, x9, Lproto_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_json_obj_get

.p2align 2
l_pjgs:
    adrp x9, Lproto_bss@PAGE
    add x9, x9, Lproto_bss@PAGEOFF
    add x1, x9, w1, uxtw
    b _pm_json_get_str

.p2align 2
l_pseq:
    adrp x9, Lproto_bss@PAGE
    add x9, x9, Lproto_bss@PAGEOFF
    add x2, x9, w2, uxtw
    mov x3, #0
Lpseq_l:
    ldrb w4, [x2, x3]
    cbz w4, Lpseq_e
    cmp x3, x1
    b.hs Lpseq_n
    ldrb w5, [x0, x3]
    cmp w4, w5
    b.ne Lpseq_n
    add x3, x3, #1
    b Lpseq_l
Lpseq_e:
    cmp x3, x1
    cset w0, eq
    ret
Lpseq_n:
    mov w0, #0
    ret

.p2align 2
l_pcomma:
    ldr x9, [x1]
    mov x10, #1
    str x10, [x1]
    cbz x9, Lpcm_ret
    mov w1, #0x2c
    b _pm_buf_append_char
Lpcm_ret:
    ret

.p2align 2
l_collect_sys:
    mov x9, x30
    bl _pm_pro_24m
    mov x0, x19
    mov w1, #128
    bl _pm_buf_init
    cbz x20, Lcs_ml0
    ldr x23, [x20, #OFF_PCFG_SYS]
    cbz x23, Lcs_ml0
    ldrb w9, [x23]
    cbz w9, Lcs_ml0
    mov x0, x19
    mov x1, x23
    bl _pm_buf_append_cstr
Lcs_ml0:
    mov x23, #0
Lcs_ml:
    cmp x23, x22
    b.hs Lcs_done
    mov w9, #SZ_PM_MSG
    madd x24, x23, x9, x21
    ldr w9, [x24, #OFF_MSG_ROLE]
    cbnz w9, Lcs_nx
    ldp x1, x2, [x24, #OFF_MSG_TEXT]
    cbz x1, Lcs_nx
    cbz x2, Lcs_nx
    ldr x9, [x19, #OFF_BUF_LEN]
    cbz x9, Lcs_app
    mov x0, x19
    mov w1, #PR_NL2
    bl l_pbcs
Lcs_app:
    mov x0, x19
    ldp x1, x2, [x24, #OFF_MSG_TEXT]
    bl _pm_buf_append
Lcs_nx:
    add x23, x23, #1
    b Lcs_ml
Lcs_done:
    b _pm_ep_24

.p2align 2
l_mistral_norm_id:
    mov x9, x30
    bl _pm_pro_22m
    cbz x19, Lmni_hash
    mov x0, x19
    bl _strlen
    mov x21, x0
    cmp x21, #9
    b.ne Lmni_hash
    mov x22, #0
Lmni_chk:
    cmp x22, #9
    b.hs Lmni_exact
    ldrb w9, [x19, x22]
    sub w10, w9, #0x30
    cmp w10, #10
    b.lo Lmni_okc
    sub w10, w9, #0x41
    cmp w10, #26
    b.lo Lmni_okc
    sub w10, w9, #0x61
    cmp w10, #26
    b.hs Lmni_hash
Lmni_okc:
    add x22, x22, #1
    b Lmni_chk
Lmni_exact:
    mov x0, x20
    mov x1, x19
    mov w2, #9
    bl _memcpy
    strb wzr, [x20, #9]
    b _pm_ep_22
Lmni_hash:
    cbnz x19, Lmni_h2
    mov w0, #PR_EMPTY
    bl l_pr
    mov x19, x0
    mov x21, #0
Lmni_h2:
    mov x0, x19
    mov x1, x21
    bl _pm_fnv1a64
    mov x21, x0
    mov w0, #PR_B36
    bl l_pr
    mov x22, x0
    mov x9, #36
    mov w10, #0
Lmni_fl:
    cmp w10, #9
    b.hs Lmni_ft
    udiv x11, x21, x9
    msub x12, x11, x9, x21
    ldrb w13, [x22, x12]
    strb w13, [x20, w10, uxtw]
    mov x21, x11
    add w10, w10, #1
    b Lmni_fl
Lmni_ft:
    strb wzr, [x20, #9]
    b _pm_ep_22

.p2align 2
l_build_responses:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #64
    mov x23, x4
    mov x24, x5
    mov w25, w6
    mov x0, x19
    mov w1, #PR_J_MODEL
    mov x2, x24
    bl l_pkv
    mov x0, x19
    mov w1, #PR_J_STREAM
    bl l_pbcs
    mov x0, x19
    mov w1, #PR_J_MAXOUT
    bl l_pbcs
    mov x0, x19
    mov w1, w25
    bl _pm_buf_append_u64
    cbz x21, Lbr_inp
    ldr x26, [x21, #OFF_PCFG_TOOLS]
    cbz x26, Lbr_inp
    mov w9, #OFF_TREG_COUNT
    ldr x27, [x26, x9]
    cbz x27, Lbr_inp
    mov x0, x19
    mov w1, #PR_J_TOOLS
    bl l_pbcs
    mov x28, #0
Lbr_tl:
    cmp x28, x27
    b.hs Lbr_te
    cbz x28, Lbr_t0
    mov x0, x19
    mov w1, #0x2c
    bl _pm_buf_append_char
Lbr_t0:
    add x9, x26, #OFF_TREG_TOOLS
    add x9, x9, x28, lsl #7
    str x9, [sp, #0]
    mov x0, x19
    mov w1, #PR_J_R_T0
    ldr x2, [x9, #OFF_TDEF_NAME]
    bl l_pkv
    ldr x9, [sp, #0]
    ldr x2, [x9, #OFF_TDEF_DESC]
    ldr x3, [x9, #OFF_TDEF_NAME]
    cmp x2, #0
    csel x2, x2, x3, ne
    mov x0, x19
    mov w1, #PR_J_DESC
    bl l_pkv
    mov x0, x19
    mov w1, #PR_J_PARAMS
    bl l_pbcs
    ldr x9, [sp, #0]
    mov x0, x19
    ldr x1, [x9, #OFF_TDEF_NAME]
    bl _pm_prov_emit_tool_schema
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    add x28, x28, #1
    b Lbr_tl
Lbr_te:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
Lbr_inp:
    mov x0, x19
    mov w1, #PR_J_INPUT
    bl l_pbcs
    str xzr, [sp, #8]
    add x0, sp, #16
    mov x1, x21
    mov x2, x22
    mov x3, x23
    bl l_collect_sys
    ldp x2, x3, [sp, #16]
    cbz x3, Lbr_sf
    mov x0, x19
    add x1, sp, #8
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_DEV
    ldp x2, x3, [sp, #16]
    bl l_pkvn
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
Lbr_sf:
    add x0, sp, #16
    bl _pm_buf_free
    mov x26, #0
Lbr_ml:
    cmp x26, x23
    b.hs Lbr_end
    mov w9, #SZ_PM_MSG
    madd x27, x26, x9, x22
    ldr w9, [x27, #OFF_MSG_ROLE]
    cmp w9, #1
    b.eq Lbr_u
    cmp w9, #2
    b.eq Lbr_a
    cmp w9, #3
    b.eq Lbr_tr
    b Lbr_mnx
Lbr_u:
    mov x0, x19
    add x1, sp, #8
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_USR
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl l_pkvn
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    b Lbr_mnx
Lbr_a:
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    cbz x3, Lbr_atc0
    mov x0, x19
    add x1, sp, #8
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_AMSG
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl l_pkvn
    mov x0, x19
    mov w1, #PR_J_AMSGE
    bl l_pbcs
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
Lbr_atc0:
    ldr x28, [x27, #OFF_MSG_TC_CNT]
    mov x25, #0
Lbr_atcl:
    cmp x25, x28
    b.hs Lbr_mnx
    mov x0, x19
    add x1, sp, #8
    bl l_pcomma
    ldr x9, [x27, #OFF_MSG_TCS]
    add x9, x9, x25, lsl #5
    str x9, [sp, #0]
    mov x0, x19
    mov w1, #PR_J_FC0
    ldr x2, [x9, #OFF_TC_ID]
    bl l_pkv
    ldr x9, [sp, #0]
    mov x0, x19
    mov w1, #PR_J_KNAME
    ldr x2, [x9, #OFF_TC_NAME]
    bl l_pkv
    ldr x9, [sp, #0]
    ldp x2, x3, [x9, #OFF_TC_ARGS]
    cbnz x3, Lbr_argok
    mov w0, #PR_EOBJ
    bl l_pr
    mov x2, x0
    mov x3, #2
Lbr_argok:
    mov x0, x19
    mov w1, #PR_J_KARGS
    bl l_pkvn
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    add x25, x25, #1
    b Lbr_atcl
Lbr_tr:
    mov x0, x19
    add x1, sp, #8
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_FCO0
    ldr x2, [x27, #OFF_MSG_TCID]
    bl l_pkv
    mov x0, x19
    mov w1, #PR_J_KOUT
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl l_pkvn
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
Lbr_mnx:
    add x26, x26, #1
    b Lbr_ml
Lbr_end:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    b _pm_ep_28

.p2align 2
l_build_google:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #64
    mov x23, x4
    mov w25, w6
    mov x0, x19
    mov w1, #PR_J_G_CONT
    bl l_pbcs
    str xzr, [sp, #8]
    mov x26, #0
Lbg_ml:
    cmp x26, x23
    b.hs Lbg_sys
    mov w9, #SZ_PM_MSG
    madd x27, x26, x9, x22
    ldr w9, [x27, #OFF_MSG_ROLE]
    cmp w9, #1
    b.eq Lbg_u
    cmp w9, #2
    b.eq Lbg_a
    cmp w9, #3
    b.eq Lbg_tr
    add x26, x26, #1
    b Lbg_ml
Lbg_u:
    mov x0, x19
    add x1, sp, #8
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_G_USR
    bl l_pbcs
    mov x0, x19
    mov w1, #PR_J_G_TXT
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl l_pkvn
    mov x0, x19
    mov w1, #PR_J_AMSGE
    bl l_pbcs
    add x26, x26, #1
    b Lbg_ml
Lbg_a:
    mov x0, x19
    add x1, sp, #8
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_G_MOD
    bl l_pbcs
    str xzr, [sp, #16]
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    cbz x3, Lbg_atc0
    mov x0, x19
    add x1, sp, #16
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_G_TXT
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl l_pkvn
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
Lbg_atc0:
    ldr x28, [x27, #OFF_MSG_TC_CNT]
    mov x24, #0
Lbg_atcl:
    cmp x24, x28
    b.hs Lbg_ae
    mov x0, x19
    add x1, sp, #16
    bl l_pcomma
    ldr x9, [x27, #OFF_MSG_TCS]
    add x9, x9, x24, lsl #5
    str x9, [sp, #0]
    mov x0, x19
    mov w1, #PR_J_G_FC0
    ldr x2, [x9, #OFF_TC_NAME]
    bl l_pkv
    ldr x9, [sp, #0]
    ldr x2, [x9, #OFF_TC_ID]
    cbz x2, Lbg_fcarg
    ldrb w10, [x2]
    cbz w10, Lbg_fcarg
    mov x0, x19
    mov w1, #PR_J_G_FCID
    bl l_pkv
Lbg_fcarg:
    mov x0, x19
    mov w1, #PR_J_G_FCARG
    bl l_pbcs
    ldr x9, [sp, #0]
    mov x0, x19
    ldp x1, x2, [x9, #OFF_TC_ARGS]
    bl _pm_prov_append_raw_json
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    add x24, x24, #1
    b Lbg_atcl
Lbg_ae:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    add x26, x26, #1
    b Lbg_ml
Lbg_tr:
    mov x0, x19
    add x1, sp, #8
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_G_USR
    bl l_pbcs
    str xzr, [sp, #16]
Lbg_trl:
    cmp x26, x23
    b.hs Lbg_tre
    mov w9, #SZ_PM_MSG
    madd x27, x26, x9, x22
    ldr w9, [x27, #OFF_MSG_ROLE]
    cmp w9, #3
    b.ne Lbg_tre
    mov x0, x19
    add x1, sp, #16
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_G_FR0
    ldr x2, [x27, #OFF_MSG_TNAME]
    bl l_pkv
    ldr x2, [x27, #OFF_MSG_TCID]
    cbz x2, Lbg_frr
    ldrb w9, [x2]
    cbz w9, Lbg_frr
    mov x0, x19
    mov w1, #PR_J_G_FCID
    bl l_pkv
Lbg_frr:
    ldrb w9, [x27, #OFF_MSG_IS_ERR]
    mov w1, #PR_J_G_FRRES
    mov w2, #PR_J_G_FRERR
    cmp w9, #0
    csel w1, w2, w1, ne
    mov x0, x19
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl l_pkvn
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    add x26, x26, #1
    b Lbg_trl
Lbg_tre:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    b Lbg_ml
Lbg_sys:
    add x0, sp, #24
    mov x1, x21
    mov x2, x22
    mov x3, x23
    bl l_collect_sys
    ldp x2, x3, [sp, #24]
    cbz x3, Lbg_nosys
    mov x0, x19
    mov w1, #PR_J_G_SYS
    bl l_pkvn
    mov x0, x19
    mov w1, #PR_J_G_SYSE
    bl l_pbcs
    b Lbg_sf
Lbg_nosys:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
Lbg_sf:
    add x0, sp, #24
    bl _pm_buf_free
    cbz x21, Lbg_gcfg
    ldr x26, [x21, #OFF_PCFG_TOOLS]
    cbz x26, Lbg_gcfg
    mov w9, #OFF_TREG_COUNT
    ldr x27, [x26, x9]
    cbz x27, Lbg_gcfg
    mov x0, x19
    mov w1, #PR_J_G_TOOLS
    bl l_pbcs
    mov x28, #0
Lbg_tl:
    cmp x28, x27
    b.hs Lbg_te
    cbz x28, Lbg_t0
    mov x0, x19
    mov w1, #0x2c
    bl _pm_buf_append_char
Lbg_t0:
    add x9, x26, #OFF_TREG_TOOLS
    add x9, x9, x28, lsl #7
    str x9, [sp, #0]
    mov x0, x19
    mov w1, #PR_J_G_T0
    ldr x2, [x9, #OFF_TDEF_NAME]
    bl l_pkv
    ldr x9, [sp, #0]
    ldr x2, [x9, #OFF_TDEF_DESC]
    ldr x3, [x9, #OFF_TDEF_NAME]
    cmp x2, #0
    csel x2, x2, x3, ne
    mov x0, x19
    mov w1, #PR_J_DESC
    bl l_pkv
    mov x0, x19
    mov w1, #PR_J_G_PSCH
    bl l_pbcs
    ldr x9, [sp, #0]
    mov x0, x19
    ldr x1, [x9, #OFF_TDEF_NAME]
    bl _pm_prov_emit_tool_schema
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    add x28, x28, #1
    b Lbg_tl
Lbg_te:
    mov x0, x19
    mov w1, #PR_J_G_TEND
    bl l_pbcs
Lbg_gcfg:
    mov x0, x19
    mov w1, #PR_J_G_GCFG
    bl l_pbcs
    mov x0, x19
    mov w1, w25
    bl _pm_buf_append_u64
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    b _pm_ep_28

.p2align 2
l_build_mistral:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #80
    mov x23, x4
    mov x24, x5
    mov w25, w6
    mov x0, x19
    mov w1, #PR_J_M_HEAD
    mov x2, x24
    bl l_pkv
    mov x0, x19
    mov w1, #PR_J_M_MAXT
    bl l_pbcs
    mov x0, x19
    mov w1, w25
    bl _pm_buf_append_u64
    mov x0, x19
    mov w1, #PR_J_M_STRM
    bl l_pbcs
    cbz x21, Lbm_msgs
    ldr x26, [x21, #OFF_PCFG_TOOLS]
    cbz x26, Lbm_msgs
    mov w9, #OFF_TREG_COUNT
    ldr x27, [x26, x9]
    cbz x27, Lbm_msgs
    mov x0, x19
    mov w1, #PR_J_TOOLS
    bl l_pbcs
    mov x28, #0
Lbm_tl:
    cmp x28, x27
    b.hs Lbm_te
    cbz x28, Lbm_t0
    mov x0, x19
    mov w1, #0x2c
    bl _pm_buf_append_char
Lbm_t0:
    add x9, x26, #OFF_TREG_TOOLS
    add x9, x9, x28, lsl #7
    str x9, [sp, #0]
    mov x0, x19
    mov w1, #PR_J_M_OA0
    ldr x2, [x9, #OFF_TDEF_NAME]
    bl l_pkv
    ldr x9, [sp, #0]
    ldr x2, [x9, #OFF_TDEF_DESC]
    ldr x3, [x9, #OFF_TDEF_NAME]
    cmp x2, #0
    csel x2, x2, x3, ne
    mov x0, x19
    mov w1, #PR_J_DESC
    bl l_pkv
    mov x0, x19
    mov w1, #PR_J_PARAMS
    bl l_pbcs
    ldr x9, [sp, #0]
    mov x0, x19
    ldr x1, [x9, #OFF_TDEF_NAME]
    bl _pm_prov_emit_tool_schema
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    add x28, x28, #1
    b Lbm_tl
Lbm_te:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
Lbm_msgs:
    mov x0, x19
    mov w1, #PR_J_M_MSGS
    bl l_pbcs
    str xzr, [sp, #8]
    add x0, sp, #16
    mov x1, x21
    mov x2, x22
    mov x3, x23
    bl l_collect_sys
    ldp x2, x3, [sp, #16]
    cbz x3, Lbm_sf
    mov x0, x19
    add x1, sp, #8
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_M_SYS
    ldp x2, x3, [sp, #16]
    bl l_pkvn
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
Lbm_sf:
    add x0, sp, #16
    bl _pm_buf_free
    mov x26, #0
Lbm_ml:
    cmp x26, x23
    b.hs Lbm_end
    mov w9, #SZ_PM_MSG
    madd x27, x26, x9, x22
    ldr w9, [x27, #OFF_MSG_ROLE]
    cmp w9, #1
    b.eq Lbm_u
    cmp w9, #2
    b.eq Lbm_a
    cmp w9, #3
    b.eq Lbm_tr
    b Lbm_mnx
Lbm_u:
    mov x0, x19
    add x1, sp, #8
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_USR
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl l_pkvn
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    b Lbm_mnx
Lbm_a:
    mov x0, x19
    add x1, sp, #8
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_M_ASST
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl l_pkvn
    ldr x28, [x27, #OFF_MSG_TC_CNT]
    cbz x28, Lbm_ae
    mov x0, x19
    mov w1, #PR_J_M_TCS
    bl l_pbcs
    mov x25, #0
Lbm_tcl:
    cmp x25, x28
    b.hs Lbm_tce
    cbz x25, Lbm_tc0
    mov x0, x19
    mov w1, #0x2c
    bl _pm_buf_append_char
Lbm_tc0:
    ldr x9, [x27, #OFF_MSG_TCS]
    add x9, x9, x25, lsl #5
    str x9, [sp, #0]
    ldr x0, [x9, #OFF_TC_ID]
    add x1, sp, #48
    bl l_mistral_norm_id
    mov x0, x19
    mov w1, #PR_J_M_TC0
    add x2, sp, #48
    bl l_pkv
    ldr x9, [sp, #0]
    mov x0, x19
    mov w1, #PR_J_M_TCFN
    ldr x2, [x9, #OFF_TC_NAME]
    bl l_pkv
    ldr x9, [sp, #0]
    ldp x2, x3, [x9, #OFF_TC_ARGS]
    cbnz x3, Lbm_argok
    mov w0, #PR_EOBJ
    bl l_pr
    mov x2, x0
    mov x3, #2
Lbm_argok:
    mov x0, x19
    mov w1, #PR_J_KARGS
    bl l_pkvn
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    add x25, x25, #1
    b Lbm_tcl
Lbm_tce:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
Lbm_ae:
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    b Lbm_mnx
Lbm_tr:
    mov x0, x19
    add x1, sp, #8
    bl l_pcomma
    ldr x0, [x27, #OFF_MSG_TCID]
    add x1, sp, #48
    bl l_mistral_norm_id
    mov x0, x19
    mov w1, #PR_J_M_TOOL
    add x2, sp, #48
    bl l_pkv
    ldr x2, [x27, #OFF_MSG_TNAME]
    cbz x2, Lbm_trc
    mov x0, x19
    mov w1, #PR_J_KNAME
    bl l_pkv
Lbm_trc:
    ldrb w9, [x27, #OFF_MSG_IS_ERR]
    cbz w9, Lbm_tr_ok
    add x0, sp, #16
    mov w1, #128
    bl _pm_buf_init
    add x0, sp, #16
    mov w1, #PR_M_TERR
    bl l_pbcs
    add x0, sp, #16
    ldp x1, x2, [x27, #OFF_MSG_TEXT]
    bl _pm_buf_append
    mov x0, x19
    mov w1, #PR_J_M_CONT
    ldp x2, x3, [sp, #16]
    bl l_pkvn
    add x0, sp, #16
    bl _pm_buf_free
    b Lbm_tre
Lbm_tr_ok:
    mov x0, x19
    mov w1, #PR_J_M_CONT
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl l_pkvn
Lbm_tre:
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
Lbm_mnx:
    add x26, x26, #1
    b Lbm_ml
Lbm_end:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    b _pm_ep_28

.p2align 2
l_build_bedrock:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #64
    mov x23, x4
    mov w25, w6
    mov x0, x19
    mov w1, #PR_J_B_MSGS
    bl l_pbcs
    str xzr, [sp, #8]
    mov x26, #0
Lbb_ml:
    cmp x26, x23
    b.hs Lbb_sys
    mov w9, #SZ_PM_MSG
    madd x27, x26, x9, x22
    ldr w9, [x27, #OFF_MSG_ROLE]
    cmp w9, #1
    b.eq Lbb_u
    cmp w9, #2
    b.eq Lbb_a
    cmp w9, #3
    b.eq Lbb_tr
    add x26, x26, #1
    b Lbb_ml
Lbb_u:
    mov x0, x19
    add x1, sp, #8
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_B_USR
    bl l_pbcs
    mov x0, x19
    mov w1, #PR_J_G_TXT
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl l_pkvn
    mov x0, x19
    mov w1, #PR_J_AMSGE
    bl l_pbcs
    add x26, x26, #1
    b Lbb_ml
Lbb_a:
    mov x0, x19
    add x1, sp, #8
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_B_ASST
    bl l_pbcs
    str xzr, [sp, #16]
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    cbz x3, Lbb_atc0
    mov x0, x19
    add x1, sp, #16
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_G_TXT
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl l_pkvn
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
Lbb_atc0:
    ldr x28, [x27, #OFF_MSG_TC_CNT]
    mov x24, #0
Lbb_atcl:
    cmp x24, x28
    b.hs Lbb_ae
    mov x0, x19
    add x1, sp, #16
    bl l_pcomma
    ldr x9, [x27, #OFF_MSG_TCS]
    add x9, x9, x24, lsl #5
    str x9, [sp, #0]
    mov x0, x19
    mov w1, #PR_J_B_TU0
    ldr x2, [x9, #OFF_TC_ID]
    bl l_pkv
    ldr x9, [sp, #0]
    mov x0, x19
    mov w1, #PR_J_KNAME
    ldr x2, [x9, #OFF_TC_NAME]
    bl l_pkv
    mov x0, x19
    mov w1, #PR_J_B_KINP
    bl l_pbcs
    ldr x9, [sp, #0]
    mov x0, x19
    ldp x1, x2, [x9, #OFF_TC_ARGS]
    bl _pm_prov_append_raw_json
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    add x24, x24, #1
    b Lbb_atcl
Lbb_ae:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    add x26, x26, #1
    b Lbb_ml
Lbb_tr:
    mov x0, x19
    add x1, sp, #8
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_B_USR
    bl l_pbcs
    str xzr, [sp, #16]
Lbb_trl:
    cmp x26, x23
    b.hs Lbb_tre
    mov w9, #SZ_PM_MSG
    madd x27, x26, x9, x22
    ldr w9, [x27, #OFF_MSG_ROLE]
    cmp w9, #3
    b.ne Lbb_tre
    mov x0, x19
    add x1, sp, #16
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_B_TR0
    ldr x2, [x27, #OFF_MSG_TCID]
    bl l_pkv
    mov x0, x19
    mov w1, #PR_J_B_TRCT
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl l_pkvn
    mov x0, x19
    mov w1, #PR_J_B_TRST
    bl l_pbcs
    ldrb w9, [x27, #OFF_MSG_IS_ERR]
    mov w1, #PR_J_B_OK
    mov w2, #PR_J_B_ERR
    cmp w9, #0
    csel w1, w2, w1, ne
    mov x0, x19
    bl l_pbcs
    add x26, x26, #1
    b Lbb_trl
Lbb_tre:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    b Lbb_ml
Lbb_sys:
    add x0, sp, #24
    mov x1, x21
    mov x2, x22
    mov x3, x23
    bl l_collect_sys
    ldp x2, x3, [sp, #24]
    cbz x3, Lbb_nosys
    mov x0, x19
    mov w1, #PR_J_B_SYS
    bl l_pkvn
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
    b Lbb_sf
Lbb_nosys:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
Lbb_sf:
    add x0, sp, #24
    bl _pm_buf_free
    mov x0, x19
    mov w1, #PR_J_B_ICFG
    bl l_pbcs
    mov x0, x19
    mov w1, w25
    bl _pm_buf_append_u64
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    cbz x21, Lbb_end
    ldr x26, [x21, #OFF_PCFG_TOOLS]
    cbz x26, Lbb_end
    mov w9, #OFF_TREG_COUNT
    ldr x27, [x26, x9]
    cbz x27, Lbb_end
    mov x0, x19
    mov w1, #PR_J_B_TCFG
    bl l_pbcs
    mov x28, #0
Lbb_tl:
    cmp x28, x27
    b.hs Lbb_te
    cbz x28, Lbb_t0
    mov x0, x19
    mov w1, #0x2c
    bl _pm_buf_append_char
Lbb_t0:
    add x9, x26, #OFF_TREG_TOOLS
    add x9, x9, x28, lsl #7
    str x9, [sp, #0]
    mov x0, x19
    mov w1, #PR_J_B_TS0
    ldr x2, [x9, #OFF_TDEF_NAME]
    bl l_pkv
    ldr x9, [sp, #0]
    ldr x2, [x9, #OFF_TDEF_DESC]
    ldr x3, [x9, #OFF_TDEF_NAME]
    cmp x2, #0
    csel x2, x2, x3, ne
    mov x0, x19
    mov w1, #PR_J_DESC
    bl l_pkv
    mov x0, x19
    mov w1, #PR_J_B_INSCH
    bl l_pbcs
    ldr x9, [sp, #0]
    mov x0, x19
    ldr x1, [x9, #OFF_TDEF_NAME]
    bl _pm_prov_emit_tool_schema
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    add x28, x28, #1
    b Lbb_tl
Lbb_te:
    mov x0, x19
    mov w1, #PR_J_AMSGE
    bl l_pbcs
Lbb_end:
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    b _pm_ep_28

.p2align 2
l_build_pi_messages:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #64
    mov x23, x4
    mov x24, x5
    mov w25, w6
    mov x0, x19
    mov w1, #PR_J_MODEL
    mov x2, x24
    bl l_pkv
    mov x0, x19
    mov w1, #PR_J_P_CTX
    bl l_pbcs
    add x0, sp, #24
    mov x1, x21
    mov x2, x22
    mov x3, x23
    bl l_collect_sys
    ldp x2, x3, [sp, #24]
    cbz x3, Lbp_sf
    mov x0, x19
    mov w1, #PR_J_P_SYSP
    bl l_pkvn
    mov x0, x19
    mov w1, #0x2c
    bl _pm_buf_append_char
Lbp_sf:
    add x0, sp, #24
    bl _pm_buf_free
    mov x0, x19
    mov w1, #PR_J_P_MSGS
    bl l_pbcs
    str xzr, [sp, #8]
    mov x26, #0
Lbp_ml:
    cmp x26, x23
    b.hs Lbp_me
    mov w9, #SZ_PM_MSG
    madd x27, x26, x9, x22
    ldr w9, [x27, #OFF_MSG_ROLE]
    cmp w9, #1
    b.eq Lbp_u
    cmp w9, #2
    b.eq Lbp_a
    cmp w9, #3
    b.eq Lbp_tr
    b Lbp_mnx
Lbp_u:
    mov x0, x19
    add x1, sp, #8
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_P_USR
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl l_pkvn
    mov x0, x19
    mov w1, #PR_J_AMSGE
    bl l_pbcs
    b Lbp_mnx
Lbp_a:
    mov x0, x19
    add x1, sp, #8
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_P_ASST
    bl l_pbcs
    str xzr, [sp, #16]
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    cbz x3, Lbp_atc0
    mov x0, x19
    add x1, sp, #16
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_P_TXT
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl l_pkvn
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
Lbp_atc0:
    ldr x28, [x27, #OFF_MSG_TC_CNT]
    mov x24, #0
Lbp_atcl:
    cmp x24, x28
    b.hs Lbp_ae
    mov x0, x19
    add x1, sp, #16
    bl l_pcomma
    ldr x9, [x27, #OFF_MSG_TCS]
    add x9, x9, x24, lsl #5
    str x9, [sp, #0]
    mov x0, x19
    mov w1, #PR_J_P_TC0
    ldr x2, [x9, #OFF_TC_ID]
    bl l_pkv
    ldr x9, [sp, #0]
    mov x0, x19
    mov w1, #PR_J_KNAME
    ldr x2, [x9, #OFF_TC_NAME]
    bl l_pkv
    mov x0, x19
    mov w1, #PR_J_KARGS
    bl l_pbcs
    ldr x9, [sp, #0]
    mov x0, x19
    ldp x1, x2, [x9, #OFF_TC_ARGS]
    bl _pm_prov_append_raw_json
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    add x24, x24, #1
    b Lbp_atcl
Lbp_ae:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    b Lbp_mnx
Lbp_tr:
    mov x0, x19
    add x1, sp, #8
    bl l_pcomma
    mov x0, x19
    mov w1, #PR_J_P_TR0
    ldr x2, [x27, #OFF_MSG_TCID]
    bl l_pkv
    mov x0, x19
    mov w1, #PR_J_P_TNM
    ldr x2, [x27, #OFF_MSG_TNAME]
    bl l_pkv
    mov x0, x19
    mov w1, #PR_J_P_TRCT
    ldp x2, x3, [x27, #OFF_MSG_TEXT]
    bl l_pkvn
    mov x0, x19
    mov w1, #PR_J_P_TRER
    bl l_pbcs
    ldrb w9, [x27, #OFF_MSG_IS_ERR]
    mov w1, #PR_TRUE
    mov w2, #PR_FALSE
    cmp w9, #0
    csel w1, w1, w2, ne
    mov x0, x19
    bl l_pbcs
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
Lbp_mnx:
    add x26, x26, #1
    b Lbp_ml
Lbp_me:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
    cbz x21, Lbp_opts
    ldr x26, [x21, #OFF_PCFG_TOOLS]
    cbz x26, Lbp_opts
    mov w9, #OFF_TREG_COUNT
    ldr x27, [x26, x9]
    cbz x27, Lbp_opts
    mov x0, x19
    mov w1, #PR_J_TOOLS
    bl l_pbcs
    mov x28, #0
Lbp_tl:
    cmp x28, x27
    b.hs Lbp_te
    cbz x28, Lbp_t0
    mov x0, x19
    mov w1, #0x2c
    bl _pm_buf_append_char
Lbp_t0:
    add x9, x26, #OFF_TREG_TOOLS
    add x9, x9, x28, lsl #7
    str x9, [sp, #0]
    mov x0, x19
    mov w1, #PR_J_G_T0
    ldr x2, [x9, #OFF_TDEF_NAME]
    bl l_pkv
    ldr x9, [sp, #0]
    ldr x2, [x9, #OFF_TDEF_DESC]
    ldr x3, [x9, #OFF_TDEF_NAME]
    cmp x2, #0
    csel x2, x2, x3, ne
    mov x0, x19
    mov w1, #PR_J_DESC
    bl l_pkv
    mov x0, x19
    mov w1, #PR_J_PARAMS
    bl l_pbcs
    ldr x9, [sp, #0]
    mov x0, x19
    ldr x1, [x9, #OFF_TDEF_NAME]
    bl _pm_prov_emit_tool_schema
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    add x28, x28, #1
    b Lbp_tl
Lbp_te:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
Lbp_opts:
    mov x0, x19
    mov w1, #PR_J_P_OPTS
    bl l_pbcs
    mov x0, x19
    mov w1, w25
    bl _pm_buf_append_u64
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    b _pm_ep_28

.globl _pm_proto_build_body
.p2align 2
_pm_proto_build_body:
    stp x29, x30, [sp, #-16]!
    mov x29, sp
    stp x0, x1, [sp, #-64]!
    stp x2, x3, [sp, #16]
    stp x4, x5, [sp, #32]
    str x6, [sp, #48]
    bl l_pr_ensure
    ldr x6, [sp, #48]
    ldp x4, x5, [sp, #32]
    ldp x2, x3, [sp, #16]
    ldp x0, x1, [sp], #64
    ldp x29, x30, [sp], #16
    cmp w1, #3
    ccmp w1, #4, #4, ne
    b.ne Lpb_chk5
    b l_build_responses
Lpb_chk5:
    cmp w1, #5
    ccmp w1, #6, #4, ne
    b.ne Lpb_chk7
    b l_build_google
Lpb_chk7:
    cmp w1, #7
    b.ne Lpb_chk8
    b l_build_mistral
Lpb_chk8:
    cmp w1, #8
    b.ne Lpb_chk9
    b l_build_bedrock
Lpb_chk9:
    b l_build_pi_messages

.p2align 2
l_pget_u64:
    sub sp, sp, #32
    stp x29, x30, [sp, #16]
    adrp x9, Lproto_bss@PAGE
    add x9, x9, Lproto_bss@PAGEOFF
    add x1, x9, w1, uxtw
    mov x2, sp
    bl _pm_json_get_num
    cbz w0, Lpgu_0
    ldr d0, [sp]
    fcvtzu x1, d0
    mov w0, #1
    b Lpgu_ret
Lpgu_0:
    mov w0, #0
    mov x1, #0
Lpgu_ret:
    ldp x29, x30, [sp, #16]
    add sp, sp, #32
    ret

.p2align 2
l_sse_responses:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #48
    mov x0, x20
    mov w1, #PR_K_TYPE
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsr_done
    ldp x22, x23, [sp, #0]
    mov x0, x22
    mov x1, x23
    mov w2, #PR_EV_OTD
    bl l_pseq
    cbz w0, Lsr_oia
    mov x0, x20
    mov w1, #PR_K_DELTA
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsr_done
    mov x0, x19
    ldp x1, x2, [sp, #0]
    bl _pm_prov_emit_text
    b Lsr_done
Lsr_oia:
    mov x0, x22
    mov x1, x23
    mov w2, #PR_EV_OIA
    bl l_pseq
    cbz w0, Lsr_fcad
    mov x0, x20
    mov w1, #PR_K_ITEM
    bl l_pjog
    mov x24, x0
    cbz x24, Lsr_done
    mov w1, #PR_K_TYPE
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsr_done
    ldp x0, x1, [sp, #0]
    mov w2, #PR_V_FC
    bl l_pseq
    cbz w0, Lsr_done
    ldr w25, [x19, #OFF_PS_TCCNT]
    cmp w25, #PROV_MAX_TCS
    b.hs Lsr_done
    str w25, [x19, #OFF_PS_ACTTC]
    mov x0, x19
    mov w1, w25
    bl _pm_prov_ensure_slot
    mov x25, x0
    mov x0, x24
    mov w1, #PR_K_CALLID
    add x2, sp, #0
    bl l_pjgs
    cbnz w0, Lsr_oia_id
    mov x0, x24
    mov w1, #PR_K_ID
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsr_oia_nm
Lsr_oia_id:
    add x0, x25, #OFF_PTC_ID
    ldp x1, x2, [sp, #0]
    bl _pm_buf_append
Lsr_oia_nm:
    mov x0, x24
    mov w1, #PR_K_NAME
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsr_done
    add x0, x25, #OFF_PTC_NAME
    ldp x1, x2, [sp, #0]
    bl _pm_buf_append
    b Lsr_done
Lsr_fcad:
    mov x0, x22
    mov x1, x23
    mov w2, #PR_EV_FCAD
    bl l_pseq
    cbz w0, Lsr_fcadone
    ldr w9, [x19, #OFF_PS_ACTTC]
    cmp w9, #PROV_MAX_TCS
    b.hs Lsr_done
    mov x0, x20
    mov w1, #PR_K_DELTA
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsr_done
    ldr w9, [x19, #OFF_PS_ACTTC]
    add x10, x9, x9, lsl #2
    add x0, x19, #OFF_PS_SLOTS
    add x0, x0, x10, lsl #4
    add x0, x0, #OFF_PTC_ARGS
    ldp x1, x2, [sp, #0]
    bl _pm_buf_append
    b Lsr_done
Lsr_fcadone:
    mov x0, x22
    mov x1, x23
    mov w2, #PR_EV_FCADONE
    bl l_pseq
    cbz w0, Lsr_comp
    ldr w9, [x19, #OFF_PS_ACTTC]
    cmp w9, #PROV_MAX_TCS
    b.hs Lsr_done
    add x10, x9, x9, lsl #2
    add x24, x19, #OFF_PS_SLOTS
    add x24, x24, x10, lsl #4
    ldr x11, [x24, #(OFF_PTC_ARGS + OFF_BUF_LEN)]
    cbnz x11, Lsr_done
    mov x0, x20
    mov w1, #PR_K_ARGS
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsr_done
    add x0, x24, #OFF_PTC_ARGS
    ldp x1, x2, [sp, #0]
    bl _pm_buf_append
    b Lsr_done
Lsr_comp:
    mov x0, x22
    mov x1, x23
    mov w2, #PR_EV_COMP
    bl l_pseq
    cbnz w0, Lsr_do_comp
    mov x0, x22
    mov x1, x23
    mov w2, #PR_EV_DONE
    bl l_pseq
    cbnz w0, Lsr_do_comp
    mov x0, x22
    mov x1, x23
    mov w2, #PR_EV_INC
    bl l_pseq
    cbz w0, Lsr_fail
    mov w9, #2
    str w9, [x19, #OFF_PS_STOP]
Lsr_do_comp:
    mov x0, x20
    mov w1, #PR_K_RESP
    bl l_pjog
    mov x24, x0
    cbz x24, Lsr_done
    mov w1, #PR_K_USAGE
    bl l_pjog
    mov x25, x0
    cbz x25, Lsr_done
    mov x0, x25
    mov w1, #PR_K_IN_T
    bl l_pget_u64
    cbz w0, Lsr_u2
    str x1, [x19, #(OFF_PS_USAGE + OFF_USG_IN)]
Lsr_u2:
    mov x0, x25
    mov w1, #PR_K_OUT_T
    bl l_pget_u64
    cbz w0, Lsr_u3
    str x1, [x19, #(OFF_PS_USAGE + OFF_USG_OUT)]
Lsr_u3:
    mov x0, x25
    mov w1, #PR_K_TOT_T
    bl l_pget_u64
    cbz w0, Lsr_done
    str x1, [x19, #(OFF_PS_USAGE + OFF_USG_TOT)]
    b Lsr_done
Lsr_fail:
    mov x0, x22
    mov x1, x23
    mov w2, #PR_EV_FAIL
    bl l_pseq
    cbnz w0, Lsr_seterr
    mov x0, x22
    mov x1, x23
    mov w2, #PR_EV_PM_ER
    bl l_pseq
    cbz w0, Lsr_done
Lsr_seterr:
    mov w9, #1
    str w9, [x19, #OFF_PS_HASERR]
    mov x0, x20
    mov w1, #PR_K_ERR
    bl l_pjog
    cbnz x0, Lsr_serr2
    mov x0, x20
    mov w1, #PR_K_RESP
    bl l_pjog
    cbz x0, Lsr_done
    mov w1, #PR_K_ERR
    bl l_pjog
Lsr_serr2:
    mov x1, x0
    mov x0, x19
    bl _pm_prov_set_err_obj
Lsr_done:
    b _pm_ep_26

.p2align 2
l_sse_google:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #64
    mov x0, x20
    mov w1, #PR_K_ERR
    bl l_pjog
    cbz x0, Lsg_cands
    mov x1, x0
    mov x0, x19
    bl _pm_prov_set_err_obj
    b Lsg_done
Lsg_cands:
    mov x0, x20
    mov w1, #PR_K_CANDS
    bl l_pjog
    cbz x0, Lsg_usg
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #4
    b.ne Lsg_usg
    ldp x11, x10, [x0, #OFF_JVAL_ARR_ITEMS]
    cbz x10, Lsg_usg
    ldr x22, [x11]
    cbz x22, Lsg_usg
    mov x0, x22
    mov w1, #PR_K_CONT
    bl l_pjog
    cbz x0, Lsg_fin
    mov w1, #PR_K_PARTS
    bl l_pjog
    cbz x0, Lsg_fin
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #4
    b.ne Lsg_fin
    ldp x23, x24, [x0, #OFF_JVAL_ARR_ITEMS]
    mov x25, #0
Lsg_pl:
    cmp x25, x24
    b.hs Lsg_fin
    ldr x26, [x23, x25, lsl #3]
    cbz x26, Lsg_pnx
    mov w0, #PR_K_THOUGHT
    bl l_pr
    mov x1, x0
    mov x0, x26
    add x2, sp, #16
    bl _pm_json_get_bool
    cbz w0, Lsg_ptxt
    ldrb w9, [sp, #16]
    cbnz w9, Lsg_pfc
Lsg_ptxt:
    mov x0, x26
    mov w1, #PR_K_TEXT
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsg_pfc
    mov x0, x19
    ldp x1, x2, [sp, #0]
    bl _pm_prov_emit_text
Lsg_pfc:
    mov x0, x26
    mov w1, #PR_K_FC
    bl l_pjog
    mov x27, x0
    cbz x27, Lsg_pnx
    ldr w28, [x19, #OFF_PS_TCCNT]
    cmp w28, #PROV_MAX_TCS
    b.hs Lsg_pnx
    mov x0, x19
    mov w1, w28
    bl _pm_prov_ensure_slot
    mov x28, x0
    mov x0, x27
    mov w1, #PR_K_ID
    add x2, sp, #0
    bl l_pjgs
    cbnz w0, Lsg_fcid
    mov x0, x27
    mov w1, #PR_K_NAME
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsg_fcnm
Lsg_fcid:
    add x0, x28, #OFF_PTC_ID
    ldp x1, x2, [sp, #0]
    bl _pm_buf_append
Lsg_fcnm:
    mov x0, x27
    mov w1, #PR_K_NAME
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsg_fcargs
    add x0, x28, #OFF_PTC_NAME
    ldp x1, x2, [sp, #0]
    bl _pm_buf_append
Lsg_fcargs:
    mov x0, x27
    mov w1, #PR_K_G_ARGS
    bl l_pjog
    cbz x0, Lsg_pnx
    add x1, x28, #OFF_PTC_ARGS
    bl _pm_json_stringify
Lsg_pnx:
    add x25, x25, #1
    b Lsg_pl
Lsg_fin:
    mov x0, x22
    mov w1, #PR_K_FINR
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsg_usg
    ldp x0, x1, [sp, #0]
    mov w2, #PR_V_MAXT
    bl l_pseq
    cbz w0, Lsg_usg
    mov w9, #2
    str w9, [x19, #OFF_PS_STOP]
Lsg_usg:
    mov x0, x20
    mov w1, #PR_K_UMETA
    bl l_pjog
    mov x22, x0
    cbz x22, Lsg_done
    mov x0, x22
    mov w1, #PR_K_PTOK
    bl l_pget_u64
    cbz w0, Lsg_u2
    str x1, [x19, #(OFF_PS_USAGE + OFF_USG_IN)]
Lsg_u2:
    mov x0, x22
    mov w1, #PR_K_CTOK
    bl l_pget_u64
    cbz w0, Lsg_u3
    str x1, [x19, #(OFF_PS_USAGE + OFF_USG_OUT)]
Lsg_u3:
    mov x0, x22
    mov w1, #PR_K_TTOK
    bl l_pget_u64
    cbz w0, Lsg_done
    str x1, [x19, #(OFF_PS_USAGE + OFF_USG_TOT)]
Lsg_done:
    b _pm_ep_28

.p2align 2
l_sse_mistral:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #48
    mov x0, x20
    mov w1, #PR_K_ERR
    bl l_pjog
    cbz x0, Lsm_ch
    mov x1, x0
    mov x0, x19
    bl _pm_prov_set_err_obj
    b Lsm_done
Lsm_ch:
    mov x0, x20
    mov w1, #PR_K_CHOICES
    bl l_pjog
    cbz x0, Lsm_usg
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #4
    b.ne Lsm_usg
    ldp x11, x10, [x0, #OFF_JVAL_ARR_ITEMS]
    cbz x10, Lsm_usg
    ldr x22, [x11]
    cbz x22, Lsm_usg
    mov x0, x22
    mov w1, #PR_K_DELTA
    bl l_pjog
    mov x23, x0
    cbz x23, Lsm_fin
    mov w1, #PR_K_CONT
    bl l_pjog
    cbz x0, Lsm_tcs
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #3
    b.ne Lsm_carr
    ldp x1, x2, [x0, #OFF_JVAL_STR]
    mov x0, x19
    bl _pm_prov_emit_text
    b Lsm_tcs
Lsm_carr:
    cmp w9, #4
    b.ne Lsm_tcs
    ldp x24, x25, [x0, #OFF_JVAL_ARR_ITEMS]
    mov x26, #0
Lsm_cal:
    cmp x26, x25
    b.hs Lsm_tcs
    ldr x27, [x24, x26, lsl #3]
    cbz x27, Lsm_canx
    mov x0, x27
    mov w1, #PR_K_TYPE
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsm_canx
    ldp x0, x1, [sp, #0]
    mov w2, #PR_K_TEXT
    bl l_pseq
    cbz w0, Lsm_canx
    mov x0, x27
    mov w1, #PR_K_TEXT
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsm_canx
    mov x0, x19
    ldp x1, x2, [sp, #0]
    bl _pm_prov_emit_text
Lsm_canx:
    add x26, x26, #1
    b Lsm_cal
Lsm_tcs:
    mov x0, x23
    mov w1, #PR_K_TCALLS
    bl l_pjog
    cbz x0, Lsm_fin
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #4
    b.ne Lsm_fin
    ldp x24, x25, [x0, #OFF_JVAL_ARR_ITEMS]
    mov x26, #0
Lsm_tcl:
    cmp x26, x25
    b.hs Lsm_fin
    ldr x27, [x24, x26, lsl #3]
    cbz x27, Lsm_tcnx
    mov x0, x27
    mov w1, #PR_K_INDEX
    bl l_pget_u64
    mov x1, x1
    mov x0, x19
    bl _pm_prov_ensure_slot
    mov x28, x0
    mov x0, x27
    mov w1, #PR_K_ID
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsm_tcfn
    add x0, x28, #OFF_PTC_ID
    ldp x1, x2, [sp, #0]
    bl _pm_buf_append
Lsm_tcfn:
    mov x0, x27
    mov w1, #PR_K_FUNC
    bl l_pjog
    mov x27, x0
    cbz x27, Lsm_tcnx
    mov w1, #PR_K_NAME
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsm_tcarg
    add x0, x28, #OFF_PTC_NAME
    ldp x1, x2, [sp, #0]
    bl _pm_buf_append
Lsm_tcarg:
    mov x0, x27
    mov w1, #PR_K_ARGS
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsm_tcnx
    add x0, x28, #OFF_PTC_ARGS
    ldp x1, x2, [sp, #0]
    bl _pm_buf_append
Lsm_tcnx:
    add x26, x26, #1
    b Lsm_tcl
Lsm_fin:
    mov x0, x22
    mov w1, #PR_K_FINRSN
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsm_usg
    ldp x0, x1, [sp, #0]
    mov w2, #PR_V_TOOLC
    bl l_pseq
    cbz w0, Lsm_flen
    mov w9, #1
    str w9, [x19, #OFF_PS_STOP]
    b Lsm_usg
Lsm_flen:
    ldp x0, x1, [sp, #0]
    mov w2, #PR_V_LEN
    bl l_pseq
    cbnz w0, Lsm_slen
    ldp x0, x1, [sp, #0]
    mov w2, #PR_V_MLEN
    bl l_pseq
    cbz w0, Lsm_usg
Lsm_slen:
    mov w9, #2
    str w9, [x19, #OFF_PS_STOP]
Lsm_usg:
    mov x0, x20
    mov w1, #PR_K_USAGE
    bl l_pjog
    mov x22, x0
    cbz x22, Lsm_done
    mov x0, x22
    mov w1, #PR_K_PT_T
    bl l_pget_u64
    cbz w0, Lsm_u2
    str x1, [x19, #(OFF_PS_USAGE + OFF_USG_IN)]
Lsm_u2:
    mov x0, x22
    mov w1, #PR_K_CT_T
    bl l_pget_u64
    cbz w0, Lsm_u3
    str x1, [x19, #(OFF_PS_USAGE + OFF_USG_OUT)]
Lsm_u3:
    mov x0, x22
    mov w1, #PR_K_TOT_T
    bl l_pget_u64
    cbz w0, Lsm_done
    str x1, [x19, #(OFF_PS_USAGE + OFF_USG_TOT)]
Lsm_done:
    b _pm_ep_28

.p2align 2
l_sse_pi_messages:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #32
    mov x0, x20
    mov w1, #PR_K_TYPE
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsp_done
    ldp x22, x23, [sp, #0]
    mov x0, x22
    mov x1, x23
    mov w2, #PR_EV_PM_TD
    bl l_pseq
    cbz w0, Lsp_ts
    mov x0, x20
    mov w1, #PR_K_DELTA
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsp_done
    mov x0, x19
    ldp x1, x2, [sp, #0]
    bl _pm_prov_emit_text
    b Lsp_done
Lsp_ts:
    mov x0, x22
    mov x1, x23
    mov w2, #PR_EV_PM_TS
    bl l_pseq
    cbz w0, Lsp_tcd
    ldr w24, [x19, #OFF_PS_TCCNT]
    cmp w24, #PROV_MAX_TCS
    b.hs Lsp_done
    str w24, [x19, #OFF_PS_ACTTC]
    mov x0, x19
    mov w1, w24
    bl _pm_prov_ensure_slot
    mov x25, x0
    mov x0, x20
    mov w1, #PR_K_ID
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsp_tsn
    add x0, x25, #OFF_PTC_ID
    ldp x1, x2, [sp, #0]
    bl _pm_buf_append
Lsp_tsn:
    mov x0, x20
    mov w1, #PR_K_TNAME
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsp_done
    add x0, x25, #OFF_PTC_NAME
    ldp x1, x2, [sp, #0]
    bl _pm_buf_append
    b Lsp_done
Lsp_tcd:
    mov x0, x22
    mov x1, x23
    mov w2, #PR_EV_PM_TCD
    bl l_pseq
    cbz w0, Lsp_tce
    ldr w9, [x19, #OFF_PS_ACTTC]
    cmp w9, #PROV_MAX_TCS
    b.hs Lsp_done
    mov x0, x20
    mov w1, #PR_K_DELTA
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsp_done
    ldr w9, [x19, #OFF_PS_ACTTC]
    add x10, x9, x9, lsl #2
    add x0, x19, #OFF_PS_SLOTS
    add x0, x0, x10, lsl #4
    add x0, x0, #OFF_PTC_ARGS
    ldp x1, x2, [sp, #0]
    bl _pm_buf_append
    b Lsp_done
Lsp_tce:
    mov x0, x22
    mov x1, x23
    mov w2, #PR_EV_PM_TCE
    bl l_pseq
    cbz w0, Lsp_dn
    mov x0, x20
    mov w1, #PR_K_TC
    bl l_pjog
    mov x24, x0
    cbz x24, Lsp_done
    ldr w9, [x19, #OFF_PS_ACTTC]
    cmp w9, #PROV_MAX_TCS
    b.hs Lsp_done
    add x10, x9, x9, lsl #2
    add x25, x19, #OFF_PS_SLOTS
    add x25, x25, x10, lsl #4
    ldr x11, [x25, #(OFF_PTC_ARGS + OFF_BUF_LEN)]
    cbnz x11, Lsp_done
    mov x0, x24
    mov w1, #PR_K_ARGS
    bl l_pjog
    cbz x0, Lsp_done
    add x1, x25, #OFF_PTC_ARGS
    bl _pm_json_stringify
    b Lsp_done
Lsp_dn:
    mov x0, x22
    mov x1, x23
    mov w2, #PR_EV_PM_DN
    bl l_pseq
    cbz w0, Lsp_er
    mov x0, x20
    mov w1, #PR_K_REASON
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsp_usg
    ldp x0, x1, [sp, #0]
    mov w2, #PR_V_TOOLU
    bl l_pseq
    cbz w0, Lsp_dlen
    mov w9, #1
    str w9, [x19, #OFF_PS_STOP]
    b Lsp_usg
Lsp_dlen:
    ldp x0, x1, [sp, #0]
    mov w2, #PR_V_LEN
    bl l_pseq
    cbz w0, Lsp_usg
    mov w9, #2
    str w9, [x19, #OFF_PS_STOP]
Lsp_usg:
    mov x0, x20
    mov w1, #PR_K_USAGE
    bl l_pjog
    mov x24, x0
    cbz x24, Lsp_done
    mov x0, x24
    mov w1, #PR_K_IN
    bl l_pget_u64
    cbz w0, Lsp_u2
    str x1, [x19, #(OFF_PS_USAGE + OFF_USG_IN)]
Lsp_u2:
    mov x0, x24
    mov w1, #PR_K_OUT
    bl l_pget_u64
    cbz w0, Lsp_u3
    str x1, [x19, #(OFF_PS_USAGE + OFF_USG_OUT)]
Lsp_u3:
    mov x0, x24
    mov w1, #PR_K_TOTTOK
    bl l_pget_u64
    cbz w0, Lsp_done
    str x1, [x19, #(OFF_PS_USAGE + OFF_USG_TOT)]
    b Lsp_done
Lsp_er:
    mov x0, x22
    mov x1, x23
    mov w2, #PR_EV_PM_ER
    bl l_pseq
    cbz w0, Lsp_done
    mov w9, #1
    str w9, [x19, #OFF_PS_HASERR]
    mov x0, x20
    mov w1, #PR_K_ERRMSG
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lsp_done
    add x0, x19, #OFF_PS_ERR
    bl _pm_buf_clear
    add x0, x19, #OFF_PS_ERR
    ldp x1, x2, [sp, #0]
    bl _pm_buf_append
Lsp_done:
    b _pm_ep_26

.globl _pm_proto_handle_sse
.p2align 2
_pm_proto_handle_sse:
    stp x29, x30, [sp, #-16]!
    mov x29, sp
    stp x0, x1, [sp, #-32]!
    str x2, [sp, #16]
    bl l_pr_ensure
    ldr x2, [sp, #16]
    ldp x0, x1, [sp], #32
    ldp x29, x30, [sp], #16
    ldr w9, [x0, #OFF_PS_KIND]
    cmp w9, #3
    ccmp w9, #4, #4, ne
    b.ne Lph_chk5
    b l_sse_responses
Lph_chk5:
    cmp w9, #5
    ccmp w9, #6, #4, ne
    b.ne Lph_chk7
    b l_sse_google
Lph_chk7:
    cmp w9, #7
    b.ne Lph_chk9
    b l_sse_mistral
Lph_chk9:
    b l_sse_pi_messages

.p2align 2
l_bedrock_dispatch:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #32
    mov x23, x4
    mov x24, x5
    ldr w9, [x19, #OFF_PS_SSECNT]
    add w9, w9, #1
    str w9, [x19, #OFF_PS_SSECNT]
    cbz x24, Lbd_done
    add x0, x19, #OFF_PS_ARENA
    bl _pm_arena_reset
    add x0, x19, #OFF_PS_ARENA
    mov x1, x23
    mov x2, x24
    mov x3, #0
    bl _pm_json_parse
    mov x25, x0
    cbz x25, Lbd_done
    ldr w9, [x25, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lbd_done
    cbz w22, Lbd_ev
    mov w9, #1
    str w9, [x19, #OFF_PS_HASERR]
    mov x0, x19
    mov x1, x25
    bl _pm_prov_set_err_obj
    b Lbd_done
Lbd_ev:
    mov x0, x20
    mov x1, x21
    mov w2, #PR_B_CBS
    bl l_pseq
    cbz w0, Lbd_cbd
    mov x0, x25
    mov w1, #PR_K_START
    bl l_pjog
    cbz x0, Lbd_done
    mov w1, #PR_K_TOOLUSE
    bl l_pjog
    mov x26, x0
    cbz x26, Lbd_done
    ldr w27, [x19, #OFF_PS_TCCNT]
    cmp w27, #PROV_MAX_TCS
    b.hs Lbd_done
    str w27, [x19, #OFF_PS_ACTTC]
    mov x0, x19
    mov w1, w27
    bl _pm_prov_ensure_slot
    mov x27, x0
    mov x0, x26
    mov w1, #PR_K_TUID
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lbd_cbs_n
    add x0, x27, #OFF_PTC_ID
    ldp x1, x2, [sp, #0]
    bl _pm_buf_append
Lbd_cbs_n:
    mov x0, x26
    mov w1, #PR_K_NAME
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lbd_done
    add x0, x27, #OFF_PTC_NAME
    ldp x1, x2, [sp, #0]
    bl _pm_buf_append
    b Lbd_done
Lbd_cbd:
    mov x0, x20
    mov x1, x21
    mov w2, #PR_B_CBD
    bl l_pseq
    cbz w0, Lbd_cbst
    mov x0, x25
    mov w1, #PR_K_DELTA
    bl l_pjog
    mov x26, x0
    cbz x26, Lbd_done
    mov w1, #PR_K_TEXT
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lbd_cbd_tu
    mov x0, x19
    ldp x1, x2, [sp, #0]
    bl _pm_prov_emit_text
    b Lbd_done
Lbd_cbd_tu:
    mov x0, x26
    mov w1, #PR_K_TOOLUSE
    bl l_pjog
    cbz x0, Lbd_done
    mov w1, #PR_K_INPUT
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lbd_done
    ldr w9, [x19, #OFF_PS_ACTTC]
    cmp w9, #PROV_MAX_TCS
    b.hs Lbd_done
    add x10, x9, x9, lsl #2
    add x0, x19, #OFF_PS_SLOTS
    add x0, x0, x10, lsl #4
    add x0, x0, #OFF_PTC_ARGS
    ldp x1, x2, [sp, #0]
    bl _pm_buf_append
    b Lbd_done
Lbd_cbst:
    mov x0, x20
    mov x1, x21
    mov w2, #PR_B_CBST
    bl l_pseq
    cbz w0, Lbd_ms
    mov w9, #-1
    str w9, [x19, #OFF_PS_ACTTC]
    b Lbd_done
Lbd_ms:
    mov x0, x20
    mov x1, x21
    mov w2, #PR_B_MS
    bl l_pseq
    cbz w0, Lbd_meta
    mov x0, x25
    mov w1, #PR_K_STOPRSN
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lbd_done
    ldp x0, x1, [sp, #0]
    mov w2, #PR_V_T_USE
    bl l_pseq
    cbz w0, Lbd_ms_len
    mov w9, #1
    str w9, [x19, #OFF_PS_STOP]
    b Lbd_done
Lbd_ms_len:
    ldp x0, x1, [sp, #0]
    mov w2, #PR_V_M_TOK
    bl l_pseq
    cbz w0, Lbd_done
    mov w9, #2
    str w9, [x19, #OFF_PS_STOP]
    b Lbd_done
Lbd_meta:
    mov x0, x20
    mov x1, x21
    mov w2, #PR_B_META
    bl l_pseq
    cbz w0, Lbd_done
    mov x0, x25
    mov w1, #PR_K_USAGE
    bl l_pjog
    mov x26, x0
    cbz x26, Lbd_done
    mov x0, x26
    mov w1, #PR_K_INTOK
    bl l_pget_u64
    cbz w0, Lbd_u2
    str x1, [x19, #(OFF_PS_USAGE + OFF_USG_IN)]
Lbd_u2:
    mov x0, x26
    mov w1, #PR_K_OUTTOK
    bl l_pget_u64
    cbz w0, Lbd_u3
    str x1, [x19, #(OFF_PS_USAGE + OFF_USG_OUT)]
Lbd_u3:
    mov x0, x26
    mov w1, #PR_K_TOTTOK
    bl l_pget_u64
    cbz w0, Lbd_done
    str x1, [x19, #(OFF_PS_USAGE + OFF_USG_TOT)]
Lbd_done:
    b _pm_ep_28

.globl _pm_proto_feed_bedrock
.p2align 2
_pm_proto_feed_bedrock:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #48
    bl l_pr_ensure
    add x0, x19, #(OFF_PS_SSE + OFF_SSED_PENDING)
    mov x1, x20
    mov x2, x21
    bl _pm_buf_append
Lpfb_loop:
    add x22, x19, #(OFF_PS_SSE + OFF_SSED_PENDING)
    ldp x23, x24, [x22, #OFF_BUF_DATA]
    cmp x24, #12
    b.lo Lpfb_done
    ldr w25, [x23, #0]
    rev w25, w25
    ldr w26, [x23, #4]
    rev w26, w26
    cmp w25, #16
    b.lo Lpfb_done
    uxtw x9, w25
    cmp x24, x9
    b.lo Lpfb_done
    add w10, w26, #16
    cmp w10, w25
    b.hi Lpfb_done
    stp xzr, xzr, [sp, #0]
    str wzr, [sp, #16]
    mov x27, #12
    add x28, x27, w26, uxtw
Lpfb_hl:
    cmp x27, x28
    b.hs Lpfb_disp
    ldrb w9, [x23, x27]
    add x27, x27, #1
    add x10, x27, x9
    cmp x10, x28
    b.hi Lpfb_disp
    str x27, [sp, #24]
    str x9, [sp, #32]
    mov x27, x10
    cmp x27, x28
    b.hs Lpfb_disp
    ldrb w11, [x23, x27]
    add x27, x27, #1
    cmp w11, #7
    b.eq Lpfb_hstr
    cmp w11, #6
    b.eq Lpfb_hbytes
    cmp w11, #0
    ccmp w11, #1, #4, ne
    b.eq Lpfb_hl
    cmp w11, #2
    b.eq Lpfb_sk1
    cmp w11, #3
    b.eq Lpfb_sk2
    cmp w11, #4
    b.eq Lpfb_sk4
    cmp w11, #5
    ccmp w11, #8, #4, ne
    b.eq Lpfb_sk8
    cmp w11, #9
    b.eq Lpfb_sk16
    b Lpfb_disp
Lpfb_sk1:
    add x27, x27, #1
    b Lpfb_hl
Lpfb_sk2:
    add x27, x27, #2
    b Lpfb_hl
Lpfb_sk4:
    add x27, x27, #4
    b Lpfb_hl
Lpfb_sk8:
    add x27, x27, #8
    b Lpfb_hl
Lpfb_sk16:
    add x27, x27, #16
    b Lpfb_hl
Lpfb_hbytes:
    add x9, x27, #2
    cmp x9, x28
    b.hi Lpfb_disp
    ldrb w10, [x23, x27]
    ldrb w11, [x23, x27]
    add x12, x27, #1
    ldrb w11, [x23, x12]
    orr w10, w11, w10, lsl #8
    add x27, x27, #2
    add x27, x27, w10, uxtw
    b Lpfb_hl
Lpfb_hstr:
    add x9, x27, #2
    cmp x9, x28
    b.hi Lpfb_disp
    ldrb w10, [x23, x27]
    add x12, x27, #1
    ldrb w11, [x23, x12]
    orr w10, w11, w10, lsl #8
    add x27, x27, #2
    add x13, x23, x27
    add x27, x27, w10, uxtw
    cmp x27, x28
    b.hi Lpfb_disp
    stp x13, x10, [sp, #40]
    ldr x0, [sp, #24]
    add x0, x23, x0
    ldr x1, [sp, #32]
    mov w2, #PR_B_EVTYPE
    bl l_pseq
    cbz w0, Lpfb_chk_mt
    ldp x13, x10, [sp, #40]
    stp x13, x10, [sp, #0]
    b Lpfb_hl
Lpfb_chk_mt:
    ldr x0, [sp, #24]
    add x0, x23, x0
    ldr x1, [sp, #32]
    mov w2, #PR_B_MTYPE
    bl l_pseq
    cbz w0, Lpfb_hl
    ldp x0, x1, [sp, #40]
    mov w2, #PR_B_EXC
    bl l_pseq
    cbz w0, Lpfb_hl
    mov w9, #1
    str w9, [sp, #16]
    b Lpfb_hl
Lpfb_disp:
    add x4, x23, #12
    add x4, x4, w26, uxtw
    sub w5, w25, #16
    sub w5, w5, w26
    uxtw x5, w5
    mov x0, x19
    ldp x1, x2, [sp, #0]
    ldr w3, [sp, #16]
    bl l_bedrock_dispatch
    add x22, x19, #(OFF_PS_SSE + OFF_SSED_PENDING)
    ldp x23, x24, [x22, #OFF_BUF_DATA]
    uxtw x9, w25
    sub x24, x24, x9
    cbz x24, Lpfb_clr
    mov x0, x23
    add x1, x23, x9
    mov x2, x24
    bl _memmove
Lpfb_clr:
    str x24, [x22, #OFF_BUF_LEN]
    strb wzr, [x23, x24]
    b Lpfb_loop
Lpfb_done:
    b _pm_ep_28

.p2align 2
l_bytes_to_hex:
    mov w9, #PR_HEX
    adrp x10, Lproto_bss@PAGE
    add x10, x10, Lproto_bss@PAGEOFF
    add x10, x10, w9, uxtw
    mov x3, #0
Lbth_l:
    cmp x3, x1
    b.hs Lbth_t
    ldrb w4, [x0, x3]
    lsr w5, w4, #4
    and w6, w4, #15
    ldrb w5, [x10, w5, uxtw]
    ldrb w6, [x10, w6, uxtw]
    strb w5, [x2], #1
    strb w6, [x2], #1
    add x3, x3, #1
    b Lbth_l
Lbth_t:
    strb wzr, [x2]
    ret

.p2align 2
l_sha256_hex:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #48
    mov x0, x19
    mov w1, w20
    mov x2, sp
    bl _CC_SHA256
    mov x0, sp
    mov x1, #32
    mov x2, x21
    bl l_bytes_to_hex
    b _pm_ep_22

.globl _pm_aws_sigv4_sign
.p2align 2
_pm_aws_sigv4_sign:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #720
    cbz x19, Lsv4_fail
    cbz x20, Lsv4_fail
    bl l_pr_ensure
    mov x0, x20
    mov w1, #SZ_PM_SV4O
    bl _pm_zero
    ldr x0, [x19, #OFF_SV4_BODY]
    ldr x1, [x19, #OFF_SV4_BLEN]
    cbnz x0, Lsv4_hb
    mov w0, #PR_EMPTY
    bl l_pr
    mov x1, #0
Lsv4_hb:
    add x2, x20, #OFF_SV4O_SHA
    bl l_sha256_hex
    ldr x21, [x19, #OFF_SV4_DATE]
    cbz x21, Lsv4_now
    ldrb w9, [x21]
    cbz w9, Lsv4_now
    add x0, x20, #OFF_SV4O_DATE
    mov x1, x21
    mov w2, #31
    bl _strncpy
    b Lsv4_creq
Lsv4_now:
    add x0, sp, #64
    bl _time
    add x0, sp, #64
    add x1, sp, #80
    bl _gmtime_r
    ldr w9, [sp, #(80 + 20)]
    add w9, w9, #1900
    ldr w10, [sp, #(80 + 16)]
    add w10, w10, #1
    ldr w11, [sp, #(80 + 12)]
    ldr w12, [sp, #(80 + 8)]
    ldr w13, [sp, #(80 + 4)]
    ldr w14, [sp, #(80 + 0)]
    sub sp, sp, #48
    stp x9, x10, [sp, #0]
    stp x11, x12, [sp, #16]
    stp x13, x14, [sp, #32]
    add x0, x20, #OFF_SV4O_DATE
    mov w1, #32
    adrp x2, Lsv4_dtfmt@PAGE
    add x2, x2, Lsv4_dtfmt@PAGEOFF
    bl _snprintf
    add sp, sp, #48
Lsv4_creq:
    add x0, sp, #144
    add x1, x20, #OFF_SV4O_DATE
    mov w2, #8
    bl _memcpy
    strb wzr, [sp, #152]
    add x21, sp, #160
    mov x0, x21
    mov w1, #512
    bl _pm_buf_init
    mov x0, x21
    ldr x1, [x19, #OFF_SV4_METHOD]
    bl _pm_buf_append_cstr
    mov x0, x21
    mov w1, #0x0a
    bl _pm_buf_append_char
    mov x0, x21
    ldr x1, [x19, #OFF_SV4_URI]
    bl _pm_buf_append_cstr
    mov x0, x21
    mov w1, #PR_NL2
    bl l_pbcs
    mov x0, x21
    mov w1, #PR_HDR_HOST
    bl l_pbcs
    mov x0, x21
    ldr x1, [x19, #OFF_SV4_HOST]
    bl _pm_buf_append_cstr
    mov x0, x21
    mov w1, #0x0a
    bl _pm_buf_append_char
    mov x0, x21
    mov w1, #PR_HDR_AMZS
    bl l_pbcs
    mov x0, x21
    add x1, x20, #OFF_SV4O_SHA
    bl _pm_buf_append_cstr
    mov x0, x21
    mov w1, #0x0a
    bl _pm_buf_append_char
    mov x0, x21
    mov w1, #PR_HDR_AMZD
    bl l_pbcs
    mov x0, x21
    add x1, x20, #OFF_SV4O_DATE
    bl _pm_buf_append_cstr
    mov x0, x21
    mov w1, #0x0a
    bl _pm_buf_append_char
    mov w22, #PR_SH_BASE
    ldr x23, [x19, #OFF_SV4_STOK]
    cbz x23, Lsv4_nosh
    ldrb w9, [x23]
    cbz w9, Lsv4_nosh
    mov x0, x21
    mov w1, #PR_HDR_AMZT
    bl l_pbcs
    mov x0, x21
    mov x1, x23
    bl _pm_buf_append_cstr
    mov x0, x21
    mov w1, #0x0a
    bl _pm_buf_append_char
    mov w22, #PR_SH_TOK
Lsv4_nosh:
    mov x0, x21
    mov w1, #0x0a
    bl _pm_buf_append_char
    mov x0, x21
    mov w1, w22
    bl l_pbcs
    mov x0, x21
    mov w1, #0x0a
    bl _pm_buf_append_char
    mov x0, x21
    add x1, x20, #OFF_SV4O_SHA
    bl _pm_buf_append_cstr
    ldp x0, x1, [x21, #OFF_BUF_DATA]
    add x2, sp, #192
    bl l_sha256_hex
    mov x0, x21
    bl _pm_buf_clear
    mov x0, x21
    mov w1, #PR_AWS4_ALG
    bl l_pbcs
    mov x0, x21
    mov w1, #0x0a
    bl _pm_buf_append_char
    mov x0, x21
    add x1, x20, #OFF_SV4O_DATE
    bl _pm_buf_append_cstr
    mov x0, x21
    mov w1, #0x0a
    bl _pm_buf_append_char
    mov x0, x21
    add x1, sp, #144
    bl _pm_buf_append_cstr
    mov x0, x21
    mov w1, #0x2f
    bl _pm_buf_append_char
    mov x0, x21
    ldr x1, [x19, #OFF_SV4_REGION]
    bl _pm_buf_append_cstr
    mov x0, x21
    mov w1, #0x2f
    bl _pm_buf_append_char
    mov x0, x21
    ldr x1, [x19, #OFF_SV4_SERVICE]
    bl _pm_buf_append_cstr
    mov x0, x21
    mov w1, #0x2f
    bl _pm_buf_append_char
    mov x0, x21
    mov w1, #PR_AWS4_REQ
    bl l_pbcs
    mov x0, x21
    mov w1, #0x0a
    bl _pm_buf_append_char
    mov x0, x21
    add x1, sp, #192
    bl _pm_buf_append_cstr
    add x23, sp, #272
    mov x0, x23
    mov w1, #128
    bl _pm_buf_init
    mov x0, x23
    mov w1, #PR_AWS4
    bl l_pbcs
    mov x0, x23
    ldr x1, [x19, #OFF_SV4_SKEY]
    bl _pm_buf_append_cstr
    mov w0, #2
    ldp x1, x2, [x23, #OFF_BUF_DATA]
    add x3, sp, #144
    mov x4, #8
    add x5, sp, #304
    bl _CCHmac
    ldp x0, x1, [x23, #OFF_BUF_DATA]
    cbz x0, Lsv4_kf
    bl _pm_zero
Lsv4_kf:
    mov x0, x23
    bl _pm_buf_free
    ldr x0, [x19, #OFF_SV4_REGION]
    bl _strlen
    mov x4, x0
    mov w0, #2
    add x1, sp, #304
    mov x2, #32
    ldr x3, [x19, #OFF_SV4_REGION]
    add x5, sp, #336
    bl _CCHmac
    ldr x0, [x19, #OFF_SV4_SERVICE]
    bl _strlen
    mov x4, x0
    mov w0, #2
    add x1, sp, #336
    mov x2, #32
    ldr x3, [x19, #OFF_SV4_SERVICE]
    add x5, sp, #368
    bl _CCHmac
    mov w0, #PR_AWS4_REQ
    bl l_pr
    mov x3, x0
    mov w0, #2
    add x1, sp, #368
    mov x2, #32
    mov x4, #12
    add x5, sp, #400
    bl _CCHmac
    mov w0, #2
    add x1, sp, #400
    mov x2, #32
    ldp x3, x4, [x21, #OFF_BUF_DATA]
    add x5, sp, #432
    bl _CCHmac
    add x0, sp, #432
    mov x1, #32
    add x2, sp, #464
    bl l_bytes_to_hex
    mov w0, w22
    bl l_pr
    mov x24, x0
    mov w0, #PR_AUTH_FMT
    bl l_pr
    mov x25, x0
    ldr x9, [x19, #OFF_SV4_AKEY]
    add x10, sp, #144
    ldr x11, [x19, #OFF_SV4_REGION]
    ldr x12, [x19, #OFF_SV4_SERVICE]
    add x13, sp, #464
    sub sp, sp, #48
    stp x9, x10, [sp, #0]
    stp x11, x12, [sp, #16]
    stp x24, x13, [sp, #32]
    add x0, x20, #OFF_SV4O_AUTH
    mov w1, #512
    mov x2, x25
    bl _snprintf
    add sp, sp, #48
    add x0, sp, #304
    mov w1, #160
    bl _pm_zero
    mov x0, x21
    bl _pm_buf_free
    mov w0, #0
    b _pm_ep_28
Lsv4_fail:
    mov w0, #-1
    b _pm_ep_28

.p2align 2
l_aws_ini_read:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #720
    adrp x0, Lcs_p_home@PAGE
    add x0, x0, Lcs_p_home@PAGEOFF
    bl _getenv
    cbz x0, Lair_0
    sub sp, sp, #16
    stp x0, x19, [sp, #0]
    add x0, sp, #32
    mov w1, #512
    adrp x2, Lcs_p_slfmt@PAGE
    add x2, x2, Lcs_p_slfmt@PAGEOFF
    bl _snprintf
    add sp, sp, #16
    add x0, sp, #16
    mov w1, #SYS_O_RDONLY
    sub sp, sp, #16
    str xzr, [sp]
    bl _open
    add sp, sp, #16
    cmp w0, #0
    b.lt Lair_0
    mov w24, w0
    add x1, sp, #528
    bl _fstat
    cbnz w0, Lair_cl0
    ldr x25, [sp, #(528 + OFF_STAT_SIZE)]
    cmp x25, #0
    b.le Lair_cl0
    movz x9, #0x4, lsl #16
    cmp x25, x9
    b.hi Lair_cl0
    add x0, x25, #1
    bl _malloc
    cbz x0, Lair_cl0
    mov x26, x0
    mov w0, w24
    mov x1, x26
    mov x2, x25
    bl _read
    mov x25, x0
    mov w0, w24
    bl _close
    cmp x25, #0
    b.le Lair_fr0
    strb wzr, [x26, x25]
    mov w27, #0
    mov x28, #0
    mov w24, #0
Lair_ln:
    cmp x28, x25
    b.hs Lair_done
    add x9, x26, x28
Lair_eol:
    cmp x28, x25
    b.hs Lair_proc
    ldrb w10, [x26, x28]
    add x28, x28, #1
    cmp w10, #0x0a
    b.ne Lair_eol
Lair_proc:
    add x10, x26, x28
    str x10, [sp, #0]
Lair_ws:
    cmp x9, x10
    b.hs Lair_ln
    ldrb w11, [x9]
    cmp w11, #0x20
    ccmp w11, #0x09, #4, ne
    b.ne Lair_ch
    add x9, x9, #1
    b Lair_ws
Lair_ch:
    cmp w11, #0x5b
    b.ne Lair_kv
    add x9, x9, #1
    mov x12, x9
Lair_rb:
    cmp x12, x10
    b.hs Lair_ln
    ldrb w11, [x12]
    cmp w11, #0x5d
    b.eq Lair_sck
    add x12, x12, #1
    b Lair_rb
Lair_sck:
    sub x13, x12, x9
    strb wzr, [x12]
    mov x0, x9
    mov x1, x20
    bl _strcmp
    cmp w0, #0
    cset w27, eq
    b Lair_ln
Lair_kv:
    cbz w27, Lair_ln
    cmp w11, #0x23
    b.eq Lair_ln
    cmp w11, #0x3b
    b.eq Lair_ln
    mov x12, x9
Lair_eq:
    cmp x12, x10
    b.hs Lair_ln
    ldrb w11, [x12]
    cmp w11, #0x3d
    b.eq Lair_kh
    add x12, x12, #1
    b Lair_eq
Lair_kh:
    mov x13, x12
Lair_kt:
    cmp x13, x9
    b.ls Lair_kc
    sub x14, x13, #1
    ldrb w11, [x14]
    cmp w11, #0x20
    ccmp w11, #0x09, #4, ne
    b.ne Lair_kc
    mov x13, x14
    b Lair_kt
Lair_kc:
    strb wzr, [x13]
    add x14, x12, #1
    str x14, [sp, #8]
    mov x0, x9
    mov x1, x21
    bl _strcmp
    cbnz w0, Lair_ln
    ldr x9, [sp, #8]
    ldr x10, [sp, #0]
Lair_vw:
    cmp x9, x10
    b.hs Lair_ln
    ldrb w11, [x9]
    cmp w11, #0x20
    ccmp w11, #0x09, #4, ne
    b.ne Lair_vt
    add x9, x9, #1
    b Lair_vw
Lair_vt:
    cmp x10, x9
    b.ls Lair_vc
    sub x12, x10, #1
    ldrb w11, [x12]
    cmp w11, #0x20
    ccmp w11, #0x09, #4, ne
    ccmp w11, #0x0a, #4, ne
    ccmp w11, #0x0d, #4, ne
    b.ne Lair_vc
    mov x10, x12
    b Lair_vt
Lair_vc:
    sub x12, x10, x9
    cmp x12, #255
    mov x13, #255
    csel x12, x13, x12, hi
    mov x0, x22
    mov x1, x9
    mov x2, x12
    bl _memcpy
    strb wzr, [x22, x12]
    mov w24, #1
Lair_done:
    mov x0, x26
    mov x1, x25
    bl _pm_zero
    mov x0, x26
    bl _free
    mov w0, w24
    b _pm_ep_28
Lair_fr0:
    mov x0, x26
    bl _free
    b Lair_0
Lair_cl0:
    mov w0, w24
    bl _close
Lair_0:
    mov w0, #0
    b _pm_ep_28

.globl _pm_aws_resolve_creds
.p2align 2
_pm_aws_resolve_creds:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #144
    bl l_pr_ensure
    strb wzr, [x19]
    strb wzr, [x20]
    strb wzr, [x21]
    strb wzr, [x22]
    adrp x0, Lcs_p_bedrock@PAGE
    add x0, x0, Lcs_p_bedrock@PAGEOFF
    mov w1, #PR_ENV_REG
    bl l_pr_env_p
    mov x2, x22
    mov w3, #64
    bl _pm_auth_get_env
    cbnz w0, Larc_prof
    mov w0, #PR_ENV_DREG
    bl l_pr
    bl _getenv
    cbz x0, Larc_prof
    ldrb w9, [x0]
    cbz w9, Larc_prof
    mov x1, x0
    mov x0, x22
    mov w2, #63
    bl _strncpy
Larc_prof:
    strb wzr, [sp, #0]
    adrp x0, Lcs_p_bedrock@PAGE
    add x0, x0, Lcs_p_bedrock@PAGEOFF
    mov w1, #PR_ENV_PROF
    bl l_pr_env_p
    add x2, sp, #0
    mov w3, #64
    bl _pm_auth_get_env
    cbnz w0, Larc_chk_env
    mov w0, #PR_DEFAULT
    bl l_pr
    mov x1, x0
    add x0, sp, #0
    mov w2, #63
    bl _strncpy
Larc_chk_env:
    mov w0, #PR_ENV_AKID
    bl l_pr
    bl _getenv
    mov x23, x0
    mov w0, #PR_ENV_SAK
    bl l_pr
    bl _getenv
    mov x24, x0
    cbz x23, Larc_ini
    cbz x24, Larc_ini
    ldrb w9, [x23]
    cbz w9, Larc_ini
    ldrb w9, [x24]
    cbz w9, Larc_ini
    mov x0, x19
    mov x1, x23
    mov w2, #255
    bl _strncpy
    mov x0, x20
    mov x1, x24
    mov w2, #255
    bl _strncpy
    mov w0, #PR_ENV_STOK
    bl l_pr
    bl _getenv
    cbz x0, Larc_regdef
    mov x1, x0
    mov x0, x21
    mov w2, #255
    bl _strncpy
    b Larc_regdef
Larc_ini:
    mov w0, #PR_AWS_CREDS
    bl l_pr
    mov x23, x0
    mov w0, #PR_K_AKID
    bl l_pr
    mov x2, x0
    mov x0, x23
    add x1, sp, #0
    mov x3, x19
    bl l_aws_ini_read
    cbz w0, Larc_0
    mov w0, #PR_K_SAK
    bl l_pr
    mov x2, x0
    mov x0, x23
    add x1, sp, #0
    mov x3, x20
    bl l_aws_ini_read
    cbz w0, Larc_0
    mov w0, #PR_K_STOK
    bl l_pr
    mov x2, x0
    mov x0, x23
    add x1, sp, #0
    mov x3, x21
    bl l_aws_ini_read
    ldrb w9, [x22]
    cbnz w9, Larc_regdef
    mov w0, #PR_DEFAULT
    bl l_pr
    mov x1, x0
    add x0, sp, #0
    bl _strcmp
    cbz w0, Larc_cfg_sec
    mov w0, #PR_PROF_PFX
    bl l_pr
    mov x9, x0
    add x10, sp, #0
    sub sp, sp, #16
    stp x9, x10, [sp, #0]
    add x0, sp, #80
    mov w1, #64
    adrp x2, Lcs_p_ss@PAGE
    add x2, x2, Lcs_p_ss@PAGEOFF
    bl _snprintf
    add sp, sp, #16
    add x1, sp, #64
    b Larc_cfg_rd
Larc_cfg_sec:
    add x1, sp, #0
Larc_cfg_rd:
    str x1, [sp, #128]
    mov w0, #PR_AWS_CFG
    bl l_pr
    mov x23, x0
    mov w0, #PR_K_REG
    bl l_pr
    mov x2, x0
    mov x0, x23
    ldr x1, [sp, #128]
    mov x3, x22
    bl l_aws_ini_read
Larc_regdef:
    ldrb w9, [x22]
    cbnz w9, Larc_ok
    mov w0, #PR_DEF_REG
    bl l_pr
    mov x1, x0
    mov x0, x22
    mov w2, #63
    bl _strncpy
Larc_ok:
    mov w0, #1
    b _pm_ep_26
Larc_0:
    mov w0, #0
    b _pm_ep_26

.p2align 2
l_pr_env_p:
    adrp x9, Lproto_bss@PAGE
    add x9, x9, Lproto_bss@PAGEOFF
    add x1, x9, w1, uxtw
    ret

.globl _pm_vertex_adc_token
.p2align 2
_pm_vertex_adc_token:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #1280
    bl l_pr_ensure
    strb wzr, [x19]
    adrp x0, Lcs_p_vertex@PAGE
    add x0, x0, Lcs_p_vertex@PAGEOFF
    mov w1, #PR_ENV_GAC
    bl l_pr_env_p
    add x2, sp, #64
    mov w3, #512
    bl _pm_auth_get_env
    cbnz w0, Lvat_open
    adrp x0, Lcs_p_home@PAGE
    add x0, x0, Lcs_p_home@PAGEOFF
    bl _getenv
    cbz x0, Lvat_0
    mov x21, x0
    mov w0, #PR_ADC_PATH
    bl l_pr
    sub sp, sp, #16
    stp x21, x0, [sp, #0]
    add x0, sp, #80
    mov w1, #512
    adrp x2, Lcs_p_slfmt@PAGE
    add x2, x2, Lcs_p_slfmt@PAGEOFF
    bl _snprintf
    add sp, sp, #16
Lvat_open:
    add x0, sp, #64
    mov w1, #SYS_O_RDONLY
    sub sp, sp, #16
    str xzr, [sp]
    bl _open
    add sp, sp, #16
    cmp w0, #0
    b.lt Lvat_0
    mov w21, w0
    add x1, sp, #576
    bl _fstat
    cbnz w0, Lvat_cl0
    ldr x22, [sp, #(576 + OFF_STAT_SIZE)]
    cmp x22, #0
    b.le Lvat_cl0
    movz x9, #0x4, lsl #16
    cmp x22, x9
    b.hi Lvat_cl0
    add x0, x22, #1
    bl _malloc
    cbz x0, Lvat_cl0
    mov x23, x0
    mov w0, w21
    mov x1, x23
    mov x2, x22
    bl _read
    mov x22, x0
    mov w0, w21
    bl _close
    cmp x22, #0
    b.le Lvat_fr0
    strb wzr, [x23, x22]
    add x0, sp, #720
    movz x1, #0x4, lsl #16
    bl _pm_arena_init
    add x0, sp, #720
    mov x1, x23
    mov x2, x22
    mov x3, #0
    bl _pm_json_parse
    mov x24, x0
    mov w25, #0
    cbz x24, Lvat_clean
    ldr w9, [x24, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lvat_clean
    mov x0, x24
    mov w1, #PR_K_TYPE
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lvat_clean
    ldp x0, x1, [sp, #0]
    mov w2, #PR_V_AUTHU
    bl l_pseq
    cbz w0, Lvat_clean
    mov x0, x24
    mov w1, #PR_K_CID
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lvat_clean
    mov x0, x24
    mov w1, #PR_K_CSEC
    add x2, sp, #16
    bl l_pjgs
    cbz w0, Lvat_clean
    mov x0, x24
    mov w1, #PR_K_RTOK
    add x2, sp, #32
    bl l_pjgs
    cbz w0, Lvat_clean
    add x0, sp, #768
    mov w1, #512
    bl _pm_buf_init
    add x0, sp, #768
    adrp x1, Lcs_p_rt0@PAGE
    add x1, x1, Lcs_p_rt0@PAGEOFF
    bl _pm_buf_append_cstr
    add x0, sp, #768
    ldp x1, x2, [sp, #0]
    bl _pm_buf_append
    add x0, sp, #768
    adrp x1, Lcs_p_rt1@PAGE
    add x1, x1, Lcs_p_rt1@PAGEOFF
    bl _pm_buf_append_cstr
    add x0, sp, #768
    ldp x1, x2, [sp, #16]
    bl _pm_buf_append
    add x0, sp, #768
    adrp x1, Lcs_p_rt2@PAGE
    add x1, x1, Lcs_p_rt2@PAGEOFF
    bl _pm_buf_append_cstr
    add x0, sp, #768
    ldp x1, x2, [sp, #32]
    bl _pm_buf_append
    mov w0, #PR_ENV_VTOK
    bl l_pr
    bl _getenv
    mov x26, x0
    cbnz x26, Lvat_uok
    mov w0, #PR_DEF_VTOK
    bl l_pr
    mov x26, x0
Lvat_uok:
    mov w0, #PR_HDR_FORM
    bl l_pr
    str x0, [sp, #800]
    add x0, sp, #816
    mov w1, #512
    bl _pm_buf_init
    mov x0, x26
    add x1, sp, #800
    mov w2, #1
    add x9, sp, #768
    ldp x3, x4, [x9, #OFF_BUF_DATA]
    add x5, sp, #816
    bl _pm_prov_http_post
    mov w27, w0
    add x9, sp, #768
    ldp x0, x1, [x9, #OFF_BUF_DATA]
    cbz x0, Lvat_bf1
    bl _pm_zero
Lvat_bf1:
    add x0, sp, #768
    bl _pm_buf_free
    cmp w27, #200
    b.lt Lvat_bf2
    cmp w27, #300
    b.ge Lvat_bf2
    add x0, sp, #720
    bl _pm_arena_reset
    add x0, sp, #720
    add x9, sp, #816
    ldp x1, x2, [x9, #OFF_BUF_DATA]
    mov x3, #0
    bl _pm_json_parse
    cbz x0, Lvat_bf2
    mov w1, #PR_K_ATOK
    add x2, sp, #0
    bl l_pjgs
    cbz w0, Lvat_bf2
    ldp x1, x2, [sp, #0]
    sub x3, x20, #1
    cmp x2, x3
    csel x2, x3, x2, hi
    mov x0, x19
    mov x25, x2
    bl _memcpy
    strb wzr, [x19, x25]
Lvat_bf2:
    add x9, sp, #816
    ldp x0, x1, [x9, #OFF_BUF_DATA]
    cbz x0, Lvat_bf3
    bl _pm_zero
Lvat_bf3:
    add x0, sp, #816
    bl _pm_buf_free
Lvat_clean:
    ldr x0, [sp, #(720 + OFF_ARENA_BASE)]
    ldr x1, [sp, #(720 + OFF_ARENA_CAP)]
    cbz x0, Lvat_ad
    bl _pm_zero
Lvat_ad:
    add x0, sp, #720
    bl _pm_arena_destroy
    mov x0, x23
    mov x1, x22
    bl _pm_zero
    mov x0, x23
    bl _free
    mov w0, w25
    b _pm_ep_28
Lvat_fr0:
    mov x0, x23
    bl _free
    b Lvat_0
Lvat_cl0:
    mov w0, w21
    bl _close
Lvat_0:
    mov w0, #0
    b _pm_ep_28

.section __TEXT,__const
Lsv4_dtfmt:
    .asciz "%04d%02d%02dT%02d%02d%02dZ"
Lcs_p_home:
    .asciz "HOME"
Lcs_p_slfmt:
    .asciz "%s/%s"
Lcs_p_ss:
    .asciz "%s%s"
Lcs_p_bedrock:
    .asciz "amazon-bedrock"
Lcs_p_vertex:
    .asciz "google-vertex"
Lcs_p_rt0:
    .asciz "grant_type=refresh_token&client_id="
Lcs_p_rt1:
    .asciz "&client_secret="
Lcs_p_rt2:
    .asciz "&refresh_token="

.zerofill __DATA,__bss,Lproto_bss,4096,3

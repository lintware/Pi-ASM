.include "pm_asm_abi.inc"
.include "pm_clouds_blob_z.inc"

.equ B_KEY_CAP, 8192
.equ B_HMAC_SHA256, 2

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.p2align 2
l_b_hex32:
    mov x9, x30
    bl _pm_pro_22m
    mov w0, #CS_B_HEX
    bl _pm_cl_str
    mov x21, x0
    mov x22, #0
Lbh_l:
    ldrb w9, [x19, x22]
    lsr w10, w9, #4
    and w10, w10, #15
    ldrb w10, [x21, x10]
    and w11, w9, #15
    ldrb w11, [x21, x11]
    lsl x12, x22, #1
    strb w10, [x20, x12]
    add x12, x12, #1
    strb w11, [x20, x12]
    add x22, x22, #1
    cmp x22, #32
    b.lo Lbh_l
    strb wzr, [x20, #64]
    b _pm_ep_22

.p2align 2
l_b_sha256_hex:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #48
    mov x0, x19
    mov w1, w20
    mov x2, sp
    bl _CC_SHA256
    mov x0, sp
    mov x1, x21
    bl l_b_hex32
    b _pm_ep_22

.p2align 2
l_b_is_blank:
    cbz x0, Lbib_yes
    cbz x1, Lbib_yes
    mov x9, #0
Lbib_l:
    cmp x9, x1
    b.hs Lbib_yes
    ldrb w10, [x0, x9]
    cmp w10, #0x20
    b.eq Lbib_nx
    sub w11, w10, #0x09
    cmp w11, #5
    b.hs Lbib_no
Lbib_nx:
    add x9, x9, #1
    b Lbib_l
Lbib_yes:
    mov w0, #1
    ret
Lbib_no:
    mov w0, #0
    ret

.p2align 2
l_b_read_ini:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #32
    str x4, [sp, #0]
    strb wzr, [x22]
    mov x0, x19
    mov w1, #SYS_O_RDONLY
    bl _open
    tbnz w0, #31, Lbri_fail
    mov w23, w0
    mov x0, #1
    mov x1, #65536
    bl _calloc
    mov x24, x0
    cbz x24, Lbri_cls
    mov w0, w23
    mov x1, x24
    mov x2, #65535
    bl _read
    mov x25, x0
    mov w0, w23
    bl _close
    cmp x25, #1
    b.lt Lbri_free0
    mov x26, x24
    add x27, x24, x25
    mov w28, #0
Lbri_line:
    cmp x26, x27
    b.hs Lbri_free0
    mov x9, x26
Lbri_eol:
    cmp x9, x27
    b.hs Lbri_have_eol
    ldrb w10, [x9]
    cmp w10, #0x0a
    b.eq Lbri_have_eol
    add x9, x9, #1
    b Lbri_eol
Lbri_have_eol:
    str x9, [sp, #8]
    mov x10, x26
    mov x11, x9
Lbri_ltrim:
    cmp x10, x11
    b.hs Lbri_nextline
    ldrb w12, [x10]
    cmp w12, #0x20
    b.eq Lbri_lti
    cmp w12, #0x09
    b.ne Lbri_rtrim
Lbri_lti:
    add x10, x10, #1
    b Lbri_ltrim
Lbri_rtrim:
    cmp x11, x10
    b.ls Lbri_nextline
    sub x13, x11, #1
    ldrb w12, [x13]
    cmp w12, #0x20
    b.eq Lbri_rtd
    cmp w12, #0x09
    b.eq Lbri_rtd
    cmp w12, #0x0d
    b.ne Lbri_chk
Lbri_rtd:
    mov x11, x13
    b Lbri_rtrim
Lbri_chk:
    ldrb w12, [x10]
    cmp w12, #0x23
    b.eq Lbri_nextline
    cmp w12, #0x3b
    b.eq Lbri_nextline
    cmp w12, #0x5b
    b.ne Lbri_kv
    sub x13, x11, #1
    ldrb w12, [x13]
    cmp w12, #0x5d
    b.ne Lbri_nextline
    add x10, x10, #1
    mov x11, x13
Lbri_sl:
    cmp x10, x11
    b.hs Lbri_scmp
    ldrb w12, [x10]
    cmp w12, #0x20
    b.eq Lbri_sli
    cmp w12, #0x09
    b.ne Lbri_sr
Lbri_sli:
    add x10, x10, #1
    b Lbri_sl
Lbri_sr:
    cmp x11, x10
    b.ls Lbri_scmp
    sub x13, x11, #1
    ldrb w12, [x13]
    cmp w12, #0x20
    b.eq Lbri_srd
    cmp w12, #0x09
    b.ne Lbri_scmp
Lbri_srd:
    mov x11, x13
    b Lbri_sr
Lbri_scmp:
    mov x0, x10
    sub x1, x11, x10
    mov x2, x20
    bl _pm_cl_streq_raw
    mov w28, w0
    b Lbri_nextline
Lbri_kv:
    cbz w28, Lbri_nextline
    mov x13, x10
Lbri_eq:
    cmp x13, x11
    b.hs Lbri_nextline
    ldrb w12, [x13]
    cmp w12, #0x3d
    b.eq Lbri_eqf
    add x13, x13, #1
    b Lbri_eq
Lbri_eqf:
    mov x14, x13
Lbri_kr:
    cmp x14, x10
    b.ls Lbri_kcmp
    sub x15, x14, #1
    ldrb w12, [x15]
    cmp w12, #0x20
    b.eq Lbri_krd
    cmp w12, #0x09
    b.ne Lbri_kcmp
Lbri_krd:
    mov x14, x15
    b Lbri_kr
Lbri_kcmp:
    stp x13, x11, [sp, #16]
    mov x0, x10
    sub x1, x14, x10
    mov x2, x21
    bl _pm_cl_streq_raw
    cbz w0, Lbri_nextline
    ldp x13, x11, [sp, #16]
    add x13, x13, #1
Lbri_vl:
    cmp x13, x11
    b.hs Lbri_vcopy
    ldrb w12, [x13]
    cmp w12, #0x20
    b.eq Lbri_vli
    cmp w12, #0x09
    b.ne Lbri_vcopy
Lbri_vli:
    add x13, x13, #1
    b Lbri_vl
Lbri_vcopy:
    sub x2, x11, x13
    ldr x9, [sp, #0]
    cmp x2, x9
    b.hs Lbri_vlong
    str x2, [sp, #16]
    mov x0, x22
    mov x1, x13
    bl _memcpy
    ldr x2, [sp, #16]
    strb wzr, [x22, x2]
    mov x0, x24
    mov x1, #65536
    bl _pm_zero
    mov x0, x24
    bl _free
    mov x0, x22
    bl _pm_cl_has_crlf
    cbnz w0, Lbri_vcrlf
    mov w0, #1
    b _pm_ep_28
Lbri_vlong:
    mov x0, x24
    mov x1, #65536
    bl _pm_zero
    mov x0, x24
    bl _free
    mov w0, #-1
    b _pm_ep_28
Lbri_vcrlf:
    strb wzr, [x22]
    mov w0, #-2
    b _pm_ep_28
Lbri_nextline:
    ldr x9, [sp, #8]
    add x26, x9, #1
    b Lbri_line
Lbri_free0:
    mov x0, x24
    mov x1, #65536
    bl _pm_zero
    mov x0, x24
    bl _free
    mov w0, #0
    b _pm_ep_28
Lbri_cls:
    mov w0, w23
    bl _close
Lbri_fail:
    mov w0, #0
    b _pm_ep_28

.p2align 2
l_b_aws_path:
    mov x9, x30
    bl _pm_pro_24m
    mov w0, w19
    bl _pm_cl_str
    bl _getenv
    cbz x0, Lbap_home
    ldrb w9, [x0]
    cbz w9, Lbap_home
    mov x23, x0
    bl _strlen
    cmp x0, x22
    b.hs Lbap_long
    mov x1, x23
    add x2, x0, #1
    mov x0, x21
    bl _memcpy
    mov w0, #1
    b _pm_ep_24
Lbap_home:
    mov w0, #CS_HOME
    bl _pm_cl_str
    bl _getenv
    cbz x0, Lbap_0
    mov x23, x0
    bl _strlen
    sub x9, x22, #32
    cmp x0, x9
    b.hs Lbap_long
    mov x0, x21
    mov x1, x23
    sub x2, x22, #32
    bl _strncpy
    sub x9, x22, #32
    strb wzr, [x21, x9]
    mov w0, w20
    bl _pm_cl_str
    mov x1, x0
    mov x0, x21
    mov x2, #30
    bl _strncat
    mov w0, #1
    b _pm_ep_24
Lbap_long:
    mov w0, #-1
    b _pm_ep_24
Lbap_0:
    mov w0, #0
    b _pm_ep_24

.p2align 2
l_b_extract_arn_region:
    mov x9, x30
    bl _pm_pro_22m
    strb wzr, [x20]
    cbz x19, Lbar_0
    mov w0, #CS_B_ARN_PFX
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    mov x2, #7
    bl _strncmp
    cbnz w0, Lbar_0
    mov w0, #CS_B_BEDROCK_SEG
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    bl _strstr
    cbz x0, Lbar_0
    add x9, x0, #9
    mov x10, #0
Lbar_l:
    cmp x10, #120
    b.hs Lbar_0
    ldrb w11, [x9, x10]
    cbz w11, Lbar_0
    cmp w11, #0x3a
    b.eq Lbar_hit
    strb w11, [x20, x10]
    add x10, x10, #1
    b Lbar_l
Lbar_hit:
    cbz x10, Lbar_0
    strb wzr, [x20, x10]
    mov w0, #1
    b _pm_ep_22
Lbar_0:
    strb wzr, [x20]
    mov w0, #0
    b _pm_ep_22

.globl _pm_bedrock_parse_std_host
.p2align 2
_pm_bedrock_parse_std_host:
l_b_parse_std_host:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #272
    strb wzr, [x20]
    cbz x19, Lbpsh_0
    mov x9, x19
    mov x10, x19
Lbpsh_sch:
    ldrb w11, [x10]
    cbz w11, Lbpsh_0
    cmp w11, #0x3a
    b.ne Lbpsh_schn
    ldrb w12, [x10, #1]
    cmp w12, #0x2f
    b.ne Lbpsh_schn
    ldrb w12, [x10, #2]
    cmp w12, #0x2f
    b.ne Lbpsh_schn
    add x9, x10, #3
    b Lbpsh_hs
Lbpsh_schn:
    add x10, x10, #1
    b Lbpsh_sch
Lbpsh_hs:
    mov x10, x9
Lbpsh_he:
    ldrb w11, [x10]
    cbz w11, Lbpsh_hcopy
    cmp w11, #0x2f
    b.eq Lbpsh_hcopy
    cmp w11, #0x3a
    b.eq Lbpsh_hcopy
    cmp w11, #0x3f
    b.eq Lbpsh_hcopy
    add x10, x10, #1
    b Lbpsh_he
Lbpsh_hcopy:
    sub x21, x10, x9
    cbz x21, Lbpsh_0
    cmp x21, #255
    b.hs Lbpsh_0
    mov x0, sp
    mov x1, x9
    mov x2, x21
    bl _pm_neon_to_lower
    strb wzr, [sp, x21]
    mov w0, #CS_B_HOST_FIPS
    bl _pm_cl_str
    mov x1, x0
    mov x0, sp
    mov x2, #21
    bl _strncmp
    cbnz w0, Lbpsh_chk_std
    mov x22, #21
    b Lbpsh_sfx
Lbpsh_chk_std:
    mov w0, #CS_B_HOST_CHK
    bl _pm_cl_str
    mov x1, x0
    mov x0, sp
    mov x2, #16
    bl _strncmp
    cbnz w0, Lbpsh_0
    mov x22, #16
Lbpsh_sfx:
    mov x0, sp
    mov x1, x21
    mov w2, #CS_B_HOST_CN
    bl _pm_cl_ends_with
    cbz w0, Lbpsh_sfx_com
    mov x23, #17
    b Lbpsh_mid
Lbpsh_sfx_com:
    mov x0, sp
    mov x1, x21
    mov w2, #CS_B_HOST_SFX
    bl _pm_cl_ends_with
    cbz w0, Lbpsh_0
    mov x23, #14
Lbpsh_mid:
    add x9, x22, x23
    cmp x21, x9
    b.ls Lbpsh_0
    sub x24, x21, x9
    cmp x24, #120
    b.hs Lbpsh_0
    mov x0, x20
    add x1, sp, x22
    mov x2, x24
    bl _memcpy
    strb wzr, [x20, x24]
    mov x0, x20
    bl _pm_cl_is_valid_region
    cbz w0, Lbpsh_0
    mov w0, #1
    b _pm_ep_26
Lbpsh_0:
    strb wzr, [x20]
    mov w0, #0
    b _pm_ep_26

.p2align 2
l_b_build_body:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #176
    mov w23, w4
    mov x0, x19
    mov w1, #0x7b
    bl _pm_buf_append_char
    mov x0, sp
    mov x1, #128
    bl _pm_buf_init
    mov x0, sp
    mov x1, x20
    mov x2, x21
    mov x3, x22
    bl _pm_cl_collect_sys
    ldp x0, x1, [sp]
    bl l_b_is_blank
    cbnz w0, Lbbb_sys_fr
    mov x0, x19
    mov w1, #CS_B_J_SYS0
    ldp x2, x3, [sp]
    bl _pm_cl_bkvn
    mov x0, x19
    mov w1, #CS_B_J_SYS1
    bl _pm_cl_bcs
Lbbb_sys_fr:
    mov x0, sp
    bl _pm_buf_free
    mov x0, x21
    mov x1, x22
    add x2, sp, #64
    bl _pm_cl_find_img_user
    str x0, [sp, #72]
    mov x0, x19
    mov w1, #CS_B_J_MSGS0
    bl _pm_cl_bcs
    str xzr, [sp, #32]
    mov x24, #0
Lbbb_mloop:
    cmp x24, x22
    b.hs Lbbb_mend
    mov x9, #SZ_PM_MSG
    madd x25, x24, x9, x21
    ldr w10, [x25, #OFF_MSG_ROLE]
    cmp w10, #1
    b.eq Lbbb_user
    cmp w10, #2
    b.eq Lbbb_asst
    cmp w10, #3
    b.eq Lbbb_tr
    add x24, x24, #1
    b Lbbb_mloop
Lbbb_user:
    mov x0, x19
    add x1, sp, #32
    bl _pm_cl_comma
    mov x0, x19
    mov w1, #CS_B_J_U0
    bl _pm_cl_bcs
    ldp x0, x1, [x25, #OFF_MSG_TEXT]
    bl l_b_is_blank
    cbz w0, Lbbb_u_txt
    mov w0, #CS_B_EMPTY_TXT
    bl _pm_cl_str
    mov x2, x0
    mov x3, #7
    b Lbbb_u_emit
Lbbb_u_txt:
    ldp x2, x3, [x25, #OFF_MSG_TEXT]
Lbbb_u_emit:
    mov x0, x19
    mov w1, #CS_B_J_TXT
    bl _pm_cl_bkvn
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    ldr x9, [sp, #64]
    cmp x25, x9
    b.ne Lbbb_u_close
    mov x0, sp
    mov x1, #1024
    bl _pm_buf_init
    ldr x0, [sp, #72]
    mov x1, sp
    add x2, sp, #80
    bl _pm_cl_load_image
    cbz w0, Lbbb_u_imgok
    mov x0, sp
    bl _pm_buf_free
    mov w0, #1
    b _pm_ep_28
Lbbb_u_imgok:
    mov x0, x19
    mov w1, #0x2c
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #CS_B_J_IMG0
    bl _pm_cl_bcs
    ldr w9, [sp, #80]
    mov w1, #CS_PNG
    mov w2, #CS_JPEG
    cmp w9, #0
    csel w1, w1, w2, eq
    mov x0, x19
    bl _pm_cl_bcs
    mov x0, x19
    mov w1, #CS_B_J_IMG1
    bl _pm_cl_bcs
    mov x0, x19
    ldp x1, x2, [sp]
    bl _pm_buf_append
    mov x0, x19
    mov w1, #CS_B_J_IMG2
    bl _pm_cl_bcs
    mov x0, sp
    bl _pm_buf_free
Lbbb_u_close:
    mov x0, x19
    mov w1, #CS_G_J_ARR_END
    bl _pm_cl_bcs
    add x24, x24, #1
    b Lbbb_mloop
Lbbb_asst:
    ldr x26, [x25, #OFF_MSG_TC_CNT]
    ldp x0, x1, [x25, #OFF_MSG_TEXT]
    bl l_b_is_blank
    mov w28, w0
    cbnz x26, Lbbb_a_go
    cbnz w28, Lbbb_a_skip
Lbbb_a_go:
    mov x0, x19
    add x1, sp, #32
    bl _pm_cl_comma
    mov x0, x19
    mov w1, #CS_B_J_A0
    bl _pm_cl_bcs
    str xzr, [sp, #40]
    cbnz w28, Lbbb_a_tcs
    mov x0, x19
    add x1, sp, #40
    bl _pm_cl_comma
    mov x0, x19
    mov w1, #CS_B_J_TXT
    ldp x2, x3, [x25, #OFF_MSG_TEXT]
    bl _pm_cl_bkvn
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
Lbbb_a_tcs:
    mov x27, #0
Lbbb_a_tcl:
    cmp x27, x26
    b.hs Lbbb_a_end
    mov x0, x19
    add x1, sp, #40
    bl _pm_cl_comma
    ldr x10, [x25, #OFF_MSG_TCS]
    add x10, x10, x27, lsl #5
    str x10, [sp, #48]
    ldr x0, [x10, #OFF_TC_ID]
    add x1, sp, #96
    bl _pm_cl_san_tcid
    mov x0, x19
    mov w1, #CS_B_J_TU0
    add x2, sp, #96
    bl _pm_cl_bkv
    ldr x10, [sp, #48]
    mov x0, x19
    mov w1, #CS_B_J_TU_NAME
    ldr x2, [x10, #OFF_TC_NAME]
    bl _pm_cl_bkv
    mov x0, x19
    mov w1, #CS_B_J_TU_IN
    bl _pm_cl_bcs
    ldr x10, [sp, #48]
    mov x0, x19
    ldp x1, x2, [x10, #OFF_TC_ARGS]
    bl _pm_cl_raw_json
    mov x0, x19
    mov w1, #CS_G_J_CC
    bl _pm_cl_bcs
    add x27, x27, #1
    b Lbbb_a_tcl
Lbbb_a_end:
    mov x0, x19
    mov w1, #CS_G_J_ARR_END
    bl _pm_cl_bcs
Lbbb_a_skip:
    add x24, x24, #1
    b Lbbb_mloop
Lbbb_tr:
    mov x0, x19
    add x1, sp, #32
    bl _pm_cl_comma
    mov x0, x19
    mov w1, #CS_B_J_U0
    bl _pm_cl_bcs
    str xzr, [sp, #40]
Lbbb_trl:
    cmp x24, x22
    b.hs Lbbb_tre
    mov x9, #SZ_PM_MSG
    madd x25, x24, x9, x21
    ldr w10, [x25, #OFF_MSG_ROLE]
    cmp w10, #3
    b.ne Lbbb_tre
    mov x0, x19
    add x1, sp, #40
    bl _pm_cl_comma
    ldr x0, [x25, #OFF_MSG_TCID]
    add x1, sp, #96
    bl _pm_cl_san_tcid
    mov x0, x19
    mov w1, #CS_B_J_TR0
    add x2, sp, #96
    bl _pm_cl_bkv
    ldp x0, x1, [x25, #OFF_MSG_TEXT]
    bl l_b_is_blank
    cbz w0, Lbbb_tr_txt
    mov w0, #CS_B_EMPTY_TXT
    bl _pm_cl_str
    mov x2, x0
    mov x3, #7
    b Lbbb_tr_emit
Lbbb_tr_txt:
    ldp x2, x3, [x25, #OFF_MSG_TEXT]
Lbbb_tr_emit:
    mov x0, x19
    mov w1, #CS_B_J_TR_C
    bl _pm_cl_bkvn
    ldrb w9, [x25, #OFF_MSG_IS_ERR]
    mov w1, #CS_B_J_TR_ER
    mov w2, #CS_B_J_TR_OK
    cmp w9, #0
    csel w1, w1, w2, ne
    mov x0, x19
    bl _pm_cl_bcs
    add x24, x24, #1
    b Lbbb_trl
Lbbb_tre:
    mov x0, x19
    mov w1, #CS_G_J_ARR_END
    bl _pm_cl_bcs
    b Lbbb_mloop
Lbbb_mend:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
    mov x0, x19
    mov w1, #CS_B_J_INF
    bl _pm_cl_bcs
    mov x0, x19
    mov w1, w23
    bl _pm_buf_append_u64
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    cbz x20, Lbbb_fin
    ldr x25, [x20, #OFF_PCFG_TOOLS]
    cbz x25, Lbbb_fin
    mov w9, #OFF_TREG_COUNT
    ldr x26, [x25, x9]
    cbz x26, Lbbb_fin
    mov x0, x19
    mov w1, #CS_B_J_TCFG
    bl _pm_cl_bcs
    mov x27, #0
Lbbb_tloop:
    cmp x27, x26
    b.hs Lbbb_tend
    cbz x27, Lbbb_t0
    mov x0, x19
    mov w1, #0x2c
    bl _pm_buf_append_char
Lbbb_t0:
    add x28, x25, #OFF_TREG_TOOLS
    add x28, x28, x27, lsl #7
    mov x0, x19
    mov w1, #CS_B_J_TSPEC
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
    mov w1, #CS_B_J_TS_IN
    bl _pm_cl_bcs
    mov x0, x19
    mov x1, x28
    bl _pm_cl_emit_schema
    mov x0, x19
    mov w1, #CS_B_J_TS_END
    bl _pm_cl_bcs
    add x27, x27, #1
    b Lbbb_tloop
Lbbb_tend:
    mov x0, x19
    mov w1, #CS_G_J_ARR_END
    bl _pm_cl_bcs
Lbbb_fin:
    mov x0, x19
    mov w1, #0x7d
    bl _pm_buf_append_char
    mov w0, #0
    b _pm_ep_28

.p2align 2
l_b_handle_event:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #64
    ldp x0, x1, [x20, #0]
    mov w2, #CS_B_V_EXCEP
    bl _pm_cl_streq
    cbnz w0, Lbhe_is_err
    ldp x0, x1, [x20, #0]
    mov w2, #CS_B_V_ERROR
    bl _pm_cl_streq
    cbz w0, Lbhe_ev_parse
Lbhe_is_err:
    mov w9, #1
    str w9, [x19, #OFF_CS_HASERR]
    add x0, x19, #OFF_CS_ERR
    bl _pm_buf_clear
    ldp x24, x25, [x20, #32]
    cbnz x25, Lbhe_err_pfx
    ldp x24, x25, [x20, #48]
Lbhe_err_pfx:
    cbz x25, Lbhe_err_body
    add x0, x19, #OFF_CS_ERR
    mov x1, x24
    mov x2, x25
    bl _pm_buf_append
Lbhe_err_body:
    stp xzr, xzr, [sp, #0]
    cbz x22, Lbhe_err_hdr_msg
    mov x0, x19
    mov x1, x21
    mov x2, x22
    bl _pm_cl_parse_json
    cbz x0, Lbhe_err_hdr_msg
    mov x26, x0
    ldr w9, [x26, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lbhe_err_hdr_msg
    mov x0, x26
    mov w1, #CS_K_MESSAGE
    mov x2, sp
    bl _pm_cl_jgs
    cbnz w0, Lbhe_err_app_msg
    mov x0, x26
    mov w1, #CS_B_K_MSG_CAP
    mov x2, sp
    bl _pm_cl_jgs
    cbnz w0, Lbhe_err_app_msg
Lbhe_err_hdr_msg:
    ldp x9, x10, [x20, #64]
    stp x9, x10, [sp, #0]
Lbhe_err_app_msg:
    ldp x26, x27, [sp, #0]
    cbz x27, Lbhe_err_fb
    ldr x9, [x19, #(OFF_CS_ERR + OFF_BUF_LEN)]
    cbz x9, Lbhe_err_nocol
    add x0, x19, #OFF_CS_ERR
    mov w1, #CS_COLSP
    bl _pm_cl_bcs
Lbhe_err_nocol:
    add x0, x19, #OFF_CS_ERR
    mov x1, x26
    mov x2, x27
    bl _pm_buf_append
    b Lbhe_done
Lbhe_err_fb:
    ldr x9, [x19, #(OFF_CS_ERR + OFF_BUF_LEN)]
    cbnz x9, Lbhe_done
    add x0, x19, #OFF_CS_ERR
    mov w1, #CS_B_V_ERROR
    bl _pm_cl_bcs
    b Lbhe_done
Lbhe_ev_parse:
    cbz x22, Lbhe_done
    mov x0, x19
    mov x1, x21
    mov x2, x22
    bl _pm_cl_parse_json
    mov x23, x0
    cbnz x23, Lbhe_ev_obj
    mov w9, #1
    str w9, [x19, #OFF_CS_HASERR]
    add x0, x19, #OFF_CS_ERR
    bl _pm_buf_clear
    add x0, x19, #OFF_CS_ERR
    mov w1, #CS_ERR_BADJSON
    bl _pm_cl_bcs
    b Lbhe_done
Lbhe_ev_obj:
    ldr w9, [x23, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lbhe_done
    ldp x0, x1, [x20, #16]
    mov w2, #CS_B_E_CBS
    bl _pm_cl_streq
    cbz w0, Lbhe_cbd
    mov x0, x23
    mov w1, #CS_B_K_START
    bl _pm_cl_jog
    cbz x0, Lbhe_done
    mov w1, #CS_B_K_TUSE
    bl _pm_cl_jog
    mov x24, x0
    cbz x24, Lbhe_done
    ldr w25, [x19, #OFF_CS_TCCNT]
    mov x0, x19
    mov w1, w25
    bl _pm_cl_slot_get
    mov x26, x0
    cbz x26, Lbhe_done
    mov x0, x23
    mov w1, #CS_B_K_CBIDX
    add x2, sp, #32
    bl _pm_cl_jgn
    mov x9, #0
    cbz w0, Lbhe_cbs_idx
    ldr d0, [sp, #32]
    fcvtzu x9, d0
Lbhe_cbs_idx:
    str x9, [x26, #OFF_CTC_BIDX]
    mov x0, x24
    mov w1, #CS_B_K_TUID
    add x2, sp, #32
    bl _pm_cl_jgs
    cbz w0, Lbhe_cbs_nm
    add x0, x26, #OFF_CTC_ID
    ldp x1, x2, [sp, #32]
    bl _pm_buf_append
Lbhe_cbs_nm:
    mov x0, x24
    mov w1, #CS_K_NAME
    add x2, sp, #32
    bl _pm_cl_jgs
    cbz w0, Lbhe_done
    add x0, x26, #OFF_CTC_NAME
    ldp x1, x2, [sp, #32]
    bl _pm_buf_append
    b Lbhe_done
Lbhe_cbd:
    ldp x0, x1, [x20, #16]
    mov w2, #CS_B_E_CBD
    bl _pm_cl_streq
    cbz w0, Lbhe_mstop
    mov x0, x23
    mov w1, #CS_K_DELTA
    bl _pm_cl_jog
    mov x24, x0
    cbz x24, Lbhe_done
    mov x0, x24
    mov w1, #CS_K_TEXT
    add x2, sp, #32
    bl _pm_cl_jgs
    cbz w0, Lbhe_cbd_tu
    mov x0, x19
    ldp x1, x2, [sp, #32]
    bl _pm_cl_emit_text
    b Lbhe_done
Lbhe_cbd_tu:
    mov x0, x24
    mov w1, #CS_B_K_TUSE
    bl _pm_cl_jog
    mov x25, x0
    cbz x25, Lbhe_done
    mov x0, x23
    mov w1, #CS_B_K_CBIDX
    add x2, sp, #32
    bl _pm_cl_jgn
    mov x1, #0
    cbz w0, Lbhe_cbd_f
    ldr d0, [sp, #32]
    fcvtzu x1, d0
Lbhe_cbd_f:
    mov x0, x19
    bl _pm_cl_slot_find_bidx
    mov x26, x0
    cbz x26, Lbhe_done
    mov x0, x25
    mov w1, #CS_B_K_INPUT
    add x2, sp, #32
    bl _pm_cl_jgs
    cbz w0, Lbhe_done
    add x0, x26, #OFF_CTC_ARGS
    ldp x1, x2, [sp, #32]
    bl _pm_buf_append
    b Lbhe_done
Lbhe_mstop:
    ldp x0, x1, [x20, #16]
    mov w2, #CS_B_E_MSTOP
    bl _pm_cl_streq
    cbz w0, Lbhe_meta
    mov x0, x23
    mov w1, #CS_B_K_SRSN
    add x2, sp, #32
    bl _pm_cl_jgs
    cbz w0, Lbhe_done
    mov w9, #1
    str w9, [x19, #OFF_CS_GOTFIN]
    ldp x24, x25, [sp, #32]
    mov x0, x24
    mov x1, x25
    mov w2, #CS_B_SR_END
    bl _pm_cl_streq
    cbnz w0, Lbhe_sr_stop
    mov x0, x24
    mov x1, x25
    mov w2, #CS_B_SR_SEQ
    bl _pm_cl_streq
    cbz w0, Lbhe_sr_tu
Lbhe_sr_stop:
    str wzr, [x19, #OFF_CS_STOP]
    b Lbhe_done
Lbhe_sr_tu:
    mov x0, x24
    mov x1, x25
    mov w2, #CS_B_SR_TU
    bl _pm_cl_streq
    cbz w0, Lbhe_sr_len
    mov w9, #1
    str w9, [x19, #OFF_CS_STOP]
    b Lbhe_done
Lbhe_sr_len:
    mov x0, x24
    mov x1, x25
    mov w2, #CS_B_SR_MAX
    bl _pm_cl_streq
    cbnz w0, Lbhe_sr_len_set
    mov x0, x24
    mov x1, x25
    mov w2, #CS_B_SR_CTX
    bl _pm_cl_streq
    cbz w0, Lbhe_sr_err
Lbhe_sr_len_set:
    mov w9, #2
    str w9, [x19, #OFF_CS_STOP]
    b Lbhe_done
Lbhe_sr_err:
    mov w9, #3
    str w9, [x19, #OFF_CS_STOP]
    mov w9, #1
    str w9, [x19, #OFF_CS_HASERR]
    add x0, x19, #OFF_CS_ERR
    bl _pm_buf_clear
    add x0, x19, #OFF_CS_ERR
    mov w1, #CS_G_ERR_STOP
    bl _pm_cl_bcs
    add x0, x19, #OFF_CS_ERR
    mov x1, x24
    mov x2, x25
    bl _pm_buf_append
    b Lbhe_done
Lbhe_meta:
    ldp x0, x1, [x20, #16]
    mov w2, #CS_B_E_META
    bl _pm_cl_streq
    cbz w0, Lbhe_done
    mov x0, x23
    mov w1, #CS_K_USAGE
    bl _pm_cl_jog
    mov x24, x0
    cbz x24, Lbhe_done
    mov x0, x24
    mov w1, #CS_B_K_INTOK
    add x2, sp, #32
    bl _pm_cl_jgn
    cbz w0, Lbhe_u1
    ldr d0, [sp, #32]
    fcvtzu x9, d0
    str x9, [x19, #(OFF_CS_USAGE + OFF_USG_IN)]
Lbhe_u1:
    mov x0, x24
    mov w1, #CS_B_K_OUTTOK
    add x2, sp, #32
    bl _pm_cl_jgn
    cbz w0, Lbhe_u2
    ldr d0, [sp, #32]
    fcvtzu x9, d0
    str x9, [x19, #(OFF_CS_USAGE + OFF_USG_OUT)]
Lbhe_u2:
    mov x0, x24
    mov w1, #CS_B_K_CRTOK
    add x2, sp, #32
    bl _pm_cl_jgn
    cbz w0, Lbhe_u3
    ldr d0, [sp, #32]
    fcvtzu x9, d0
    str x9, [x19, #(OFF_CS_USAGE + OFF_USG_CR)]
Lbhe_u3:
    mov x0, x24
    mov w1, #CS_B_K_CWTOK
    add x2, sp, #32
    bl _pm_cl_jgn
    cbz w0, Lbhe_u4
    ldr d0, [sp, #32]
    fcvtzu x9, d0
    str x9, [x19, #(OFF_CS_USAGE + OFF_USG_CW)]
Lbhe_u4:
    mov x0, x24
    mov w1, #CS_B_K_TOTTOK
    add x2, sp, #32
    bl _pm_cl_jgn
    cbz w0, Lbhe_done
    ldr d0, [sp, #32]
    fcvtzu x9, d0
    str x9, [x19, #(OFF_CS_USAGE + OFF_USG_TOT)]
Lbhe_done:
    b _pm_ep_28

.p2align 2
l_b_on_bytes:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #112
    ldr x9, [x21, #OFF_CS_SIG]
    cbz x9, Lbob_noab
    ldarb w10, [x9]
    cbnz w10, Lbob_ab
Lbob_noab:
    cbz x20, Lbob_ok
    ldr x9, [x21, #(OFF_CS_RAW + OFF_BUF_LEN)]
    movz x10, #0x40, lsl #16
    cmp x9, x10
    b.hs Lbob_app_p
    add x0, x21, #OFF_CS_RAW
    mov x1, x19
    mov x2, x20
    bl _pm_buf_append
Lbob_app_p:
    add x0, x21, #OFF_CS_SSE
    mov x1, x19
    mov x2, x20
    bl _pm_buf_append
Lbob_frame_loop:
    ldp x22, x23, [x21, #OFF_CS_SSE]
    cmp x23, #12
    b.lo Lbob_ok
    ldr w24, [x22, #0]
    rev w24, w24
    ldr w25, [x22, #4]
    rev w25, w25
    ldr w26, [x22, #8]
    rev w26, w26
    cmp w24, #16
    b.lo Lbob_bad_pre
    movz w9, #0x100, lsl #16
    cmp w24, w9
    b.hi Lbob_bad_pre
    sub w9, w24, #16
    cmp w25, w9
    b.hi Lbob_bad_pre
    mov x0, #0
    mov x1, x22
    mov w2, #8
    bl _crc32
    cmp w0, w26
    b.ne Lbob_bad_pre
    mov w9, w24
    cmp x23, x9
    b.lo Lbob_ok
    sub w27, w24, #4
    ldr w28, [x22, x27]
    rev w28, w28
    mov x0, #0
    mov x1, x22
    mov w2, w27
    bl _crc32
    cmp w0, w28
    b.ne Lbob_crc_err
    mov x0, sp
    mov x1, #80
    bl _pm_zero
    add x27, x22, #12
    add x28, x27, w25, uxtw
Lbob_hdrs:
    cmp x27, x28
    b.hs Lbob_hdrs_done
    ldrb w9, [x27], #1
    add x10, x27, x9
    cmp x10, x28
    b.hs Lbob_crc_err
    mov x11, x27
    mov x12, x9
    mov x27, x10
    ldrb w13, [x27], #1
    cmp w13, #0
    b.eq Lbob_hdrs
    cmp w13, #1
    b.eq Lbob_hdrs
    cmp w13, #2
    b.ne Lbob_ht3
    add x14, x27, #1
    cmp x14, x28
    b.hi Lbob_crc_err
    mov x27, x14
    b Lbob_hdrs
Lbob_ht3:
    cmp w13, #3
    b.ne Lbob_ht4
    add x14, x27, #2
    cmp x14, x28
    b.hi Lbob_crc_err
    mov x27, x14
    b Lbob_hdrs
Lbob_ht4:
    cmp w13, #4
    b.ne Lbob_ht5
    add x14, x27, #4
    cmp x14, x28
    b.hi Lbob_crc_err
    mov x27, x14
    b Lbob_hdrs
Lbob_ht5:
    cmp w13, #5
    b.eq Lbob_ht8
    cmp w13, #8
    b.ne Lbob_ht9
Lbob_ht8:
    add x14, x27, #8
    cmp x14, x28
    b.hi Lbob_crc_err
    mov x27, x14
    b Lbob_hdrs
Lbob_ht9:
    cmp w13, #9
    b.ne Lbob_ht67
    add x14, x27, #16
    cmp x14, x28
    b.hi Lbob_crc_err
    mov x27, x14
    b Lbob_hdrs
Lbob_ht67:
    cmp w13, #6
    b.eq Lbob_ht_len
    cmp w13, #7
    b.ne Lbob_crc_err
Lbob_ht_len:
    add x14, x27, #2
    cmp x14, x28
    b.hi Lbob_crc_err
    ldrb w14, [x27, #0]
    ldrb w15, [x27, #1]
    orr w14, w15, w14, lsl #8
    add x27, x27, #2
    mov x15, x27
    add x27, x27, x14
    cmp x27, x28
    b.hi Lbob_crc_err
    cmp w13, #7
    b.ne Lbob_hdrs
    stp x11, x12, [sp, #80]
    stp x15, x14, [sp, #96]
    mov x0, x11
    mov x1, x12
    mov w2, #CS_B_H_MTYPE
    bl _pm_cl_streq
    cbz w0, Lbob_chk_et
    ldp x15, x14, [sp, #96]
    stp x15, x14, [sp, #0]
    b Lbob_hdrs
Lbob_chk_et:
    ldp x0, x1, [sp, #80]
    mov w2, #CS_B_H_ETYPE
    bl _pm_cl_streq
    cbz w0, Lbob_chk_xt
    ldp x15, x14, [sp, #96]
    stp x15, x14, [sp, #16]
    b Lbob_hdrs
Lbob_chk_xt:
    ldp x0, x1, [sp, #80]
    mov w2, #CS_B_H_XTYPE
    bl _pm_cl_streq
    cbz w0, Lbob_chk_ec
    ldp x15, x14, [sp, #96]
    stp x15, x14, [sp, #32]
    b Lbob_hdrs
Lbob_chk_ec:
    ldp x0, x1, [sp, #80]
    mov w2, #CS_B_H_ECODE
    bl _pm_cl_streq
    cbz w0, Lbob_chk_em
    ldp x15, x14, [sp, #96]
    stp x15, x14, [sp, #48]
    b Lbob_hdrs
Lbob_chk_em:
    ldp x0, x1, [sp, #80]
    mov w2, #CS_B_H_EMSG
    bl _pm_cl_streq
    cbz w0, Lbob_hdrs
    ldp x15, x14, [sp, #96]
    stp x15, x14, [sp, #64]
    b Lbob_hdrs
Lbob_hdrs_done:
    ldr w9, [x21, #OFF_CS_EVCNT]
    add w9, w9, #1
    str w9, [x21, #OFF_CS_EVCNT]
    add x2, x22, #12
    add x2, x2, w25, uxtw
    sub w3, w24, #16
    sub w3, w3, w25
    mov x0, x21
    mov x1, sp
    bl l_b_handle_event
    ldp x22, x23, [x21, #OFF_CS_SSE]
    mov w9, w24
    sub x23, x23, x9
    cbz x23, Lbob_zlen
    mov x0, x22
    add x1, x22, x9
    mov x2, x23
    bl _memmove
Lbob_zlen:
    str x23, [x21, #(OFF_CS_SSE + OFF_BUF_LEN)]
    ldr x9, [x21, #OFF_CS_SIG]
    cbz x9, Lbob_frame_loop
    ldarb w10, [x9]
    cbz w10, Lbob_frame_loop
    b Lbob_ab
Lbob_bad_pre:
    ldr w9, [x21, #OFF_CS_EVCNT]
    cbnz w9, Lbob_crc_err
    ldrb w10, [x22]
    cmp w10, #0x7b
    b.eq Lbob_ok
Lbob_crc_err:
    mov w9, #1
    str w9, [x21, #OFF_CS_HASERR]
    add x0, x21, #OFF_CS_ERR
    bl _pm_buf_clear
    add x0, x21, #OFF_CS_ERR
    mov w1, #CS_B_ERR_CRC
    bl _pm_cl_bcs
    mov w0, #1
    b _pm_ep_28
Lbob_ab:
    mov w0, #1
    b _pm_ep_28
Lbob_ok:
    mov w0, #0
    b _pm_ep_28

.p2align 2
l_b_sign_sigv4:
    mov x9, x30
    bl _pm_pro_28
    sub sp, sp, #640
    str x0, [sp, #0]
    str x1, [sp, #8]
    str x2, [sp, #16]
    str x3, [sp, #24]
    str x4, [sp, #32]
    str x5, [sp, #40]
    str x6, [sp, #48]
    str x7, [sp, #56]
    ldr x9, [x29, #16]
    str x9, [sp, #64]
    ldr x9, [x29, #24]
    str x9, [sp, #72]
    ldr x9, [x29, #32]
    str x9, [sp, #80]
    ldr x9, [x29, #40]
    str x9, [sp, #88]
    mov x0, #0
    bl _time
    str x0, [sp, #96]
    add x0, sp, #96
    add x1, sp, #104
    bl _gmtime_r
    ldr w9, [sp, #(104 + 20)]
    add w9, w9, #1900
    ldr w10, [sp, #(104 + 16)]
    add w10, w10, #1
    ldr w11, [sp, #(104 + 12)]
    ldr w12, [sp, #(104 + 8)]
    ldr w13, [sp, #(104 + 4)]
    ldr w14, [sp, #(104 + 0)]
    sub sp, sp, #48
    stp x9, x10, [sp, #0]
    stp x11, x12, [sp, #16]
    stp x13, x14, [sp, #32]
    mov w0, #CS_B_AMZDATE_FMT
    bl _pm_cl_str
    mov x2, x0
    add x0, sp, #(48 + 168)
    mov x1, #24
    bl _snprintf
    add sp, sp, #48
    add x0, sp, #192
    add x1, sp, #168
    mov x2, #8
    bl _memcpy
    strb wzr, [sp, #(192 + 8)]
    ldr x0, [sp, #16]
    ldr x1, [sp, #24]
    add x2, sp, #208
    bl l_b_sha256_hex
    add x0, sp, #280
    mov x1, #512
    bl _pm_buf_init
    add x0, sp, #280
    mov w1, #CS_B_SIG_POST
    bl _pm_cl_bcs
    add x0, sp, #280
    ldr x1, [sp, #8]
    bl _pm_buf_append_cstr
    add x0, sp, #280
    mov w1, #CS_NL2
    bl _pm_cl_bcs
    add x0, sp, #280
    mov w1, #CS_B_SIG_H0
    bl _pm_cl_bcs
    add x0, sp, #280
    ldr x1, [sp, #0]
    bl _pm_buf_append_cstr
    add x0, sp, #280
    mov w1, #CS_B_SIG_H1
    bl _pm_cl_bcs
    add x0, sp, #280
    add x1, sp, #208
    bl _pm_buf_append_cstr
    add x0, sp, #280
    mov w1, #CS_B_SIG_H2
    bl _pm_cl_bcs
    add x0, sp, #280
    add x1, sp, #168
    bl _pm_buf_append_cstr
    ldr x19, [sp, #56]
    mov w20, #0
    cbz x19, Lbsig_notok1
    ldrb w9, [x19]
    cbz w9, Lbsig_notok1
    mov w20, #1
    add x0, sp, #280
    mov w1, #CS_B_SIG_H3
    bl _pm_cl_bcs
    add x0, sp, #280
    mov x1, x19
    bl _pm_buf_append_cstr
Lbsig_notok1:
    add x0, sp, #280
    mov w1, #CS_NL2
    bl _pm_cl_bcs
    mov w1, #CS_B_SIG_SH_TOK
    mov w2, #CS_B_SIG_SH
    cmp w20, #0
    csel w1, w1, w2, ne
    add x0, sp, #280
    bl _pm_cl_bcs
    add x0, sp, #280
    mov w1, #0x0a
    bl _pm_buf_append_char
    add x0, sp, #280
    add x1, sp, #208
    bl _pm_buf_append_cstr
    ldp x0, x1, [sp, #280]
    add x2, sp, #304
    bl l_b_sha256_hex
    ldp x0, x1, [sp, #280]
    cbz x0, Lbsig_cr_fr
    bl _pm_zero
Lbsig_cr_fr:
    add x0, sp, #280
    bl _pm_buf_free
    add x0, sp, #280
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #280
    add x1, sp, #192
    bl _pm_buf_append_cstr
    add x0, sp, #280
    mov w1, #0x2f
    bl _pm_buf_append_char
    add x0, sp, #280
    ldr x1, [sp, #32]
    bl _pm_buf_append_cstr
    add x0, sp, #280
    mov w1, #0x2f
    bl _pm_buf_append_char
    add x0, sp, #280
    mov w1, #CS_B_SIG_SVC
    bl _pm_cl_bcs
    add x0, sp, #280
    mov w1, #0x2f
    bl _pm_buf_append_char
    add x0, sp, #280
    mov w1, #CS_B_SIG_REQ
    bl _pm_cl_bcs
    add x0, sp, #376
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #376
    mov w1, #CS_B_SIG_ALG
    bl _pm_cl_bcs
    add x0, sp, #376
    mov w1, #0x0a
    bl _pm_buf_append_char
    add x0, sp, #376
    add x1, sp, #168
    bl _pm_buf_append_cstr
    add x0, sp, #376
    mov w1, #0x0a
    bl _pm_buf_append_char
    add x0, sp, #376
    ldp x1, x2, [sp, #280]
    bl _pm_buf_append
    add x0, sp, #376
    mov w1, #0x0a
    bl _pm_buf_append_char
    add x0, sp, #376
    add x1, sp, #304
    bl _pm_buf_append_cstr
    add x0, sp, #400
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #400
    mov w1, #CS_B_SIG_AWS4
    bl _pm_cl_bcs
    add x0, sp, #400
    ldr x1, [sp, #48]
    bl _pm_buf_append_cstr
    mov w0, #B_HMAC_SHA256
    ldp x1, x2, [sp, #400]
    add x3, sp, #192
    mov x4, #8
    add x5, sp, #432
    bl _CCHmac
    ldp x0, x1, [sp, #400]
    cbz x0, Lbsig_kfr
    bl _pm_zero
Lbsig_kfr:
    add x0, sp, #400
    bl _pm_buf_free
    ldr x21, [sp, #32]
    mov x0, x21
    bl _strlen
    mov x4, x0
    mov w0, #B_HMAC_SHA256
    add x1, sp, #432
    mov x2, #32
    mov x3, x21
    add x5, sp, #464
    bl _CCHmac
    mov w0, #CS_B_SIG_SVC
    bl _pm_cl_str
    mov x3, x0
    mov w0, #B_HMAC_SHA256
    add x1, sp, #464
    mov x2, #32
    mov x4, #7
    add x5, sp, #432
    bl _CCHmac
    mov w0, #CS_B_SIG_REQ
    bl _pm_cl_str
    mov x3, x0
    mov w0, #B_HMAC_SHA256
    add x1, sp, #432
    mov x2, #32
    mov x4, #12
    add x5, sp, #464
    bl _CCHmac
    mov w0, #B_HMAC_SHA256
    add x1, sp, #464
    mov x2, #32
    ldp x3, x4, [sp, #376]
    add x5, sp, #496
    bl _CCHmac
    add x0, sp, #432
    mov x1, #64
    bl _pm_zero
    add x0, sp, #376
    bl _pm_buf_free
    add x0, sp, #496
    add x1, sp, #528
    bl l_b_hex32
    ldr x0, [sp, #64]
    mov w1, #CS_B_HDR_DATE
    bl _pm_cl_bcs
    ldr x0, [sp, #64]
    add x1, sp, #168
    bl _pm_buf_append_cstr
    ldr x0, [sp, #72]
    mov w1, #CS_B_HDR_SHA
    bl _pm_cl_bcs
    ldr x0, [sp, #72]
    add x1, sp, #208
    bl _pm_buf_append_cstr
    cbz w20, Lbsig_auth
    ldr x0, [sp, #80]
    mov w1, #CS_B_HDR_TOK
    bl _pm_cl_bcs
    ldr x0, [sp, #80]
    mov x1, x19
    bl _pm_buf_append_cstr
Lbsig_auth:
    ldr x22, [sp, #88]
    mov x0, x22
    mov w1, #CS_B_HDR_AUTH0
    bl _pm_cl_bcs
    mov x0, x22
    ldr x1, [sp, #40]
    bl _pm_buf_append_cstr
    mov x0, x22
    mov w1, #0x2f
    bl _pm_buf_append_char
    mov x0, x22
    ldp x1, x2, [sp, #280]
    bl _pm_buf_append
    mov x0, x22
    mov w1, #CS_B_HDR_AUTH1
    bl _pm_cl_bcs
    mov w1, #CS_B_SIG_SH_TOK
    mov w2, #CS_B_SIG_SH
    cmp w20, #0
    csel w1, w1, w2, ne
    mov x0, x22
    bl _pm_cl_bcs
    mov x0, x22
    mov w1, #CS_B_HDR_AUTH2
    bl _pm_cl_bcs
    mov x0, x22
    add x1, sp, #528
    bl _pm_buf_append_cstr
    add x0, sp, #280
    bl _pm_buf_free
    b _pm_ep_28

.globl _pm_bedrock_stream
.p2align 2
_pm_bedrock_stream:
    mov x9, x30
    bl _pm_pro_28
    sub sp, sp, #2432
    mov x19, x8
    mov x20, x0
    mov x21, x1
    mov x22, x2
    mov x23, x5
    stp x3, x4, [sp, #0]
    bl _pm_cl_ensure
    cbz x22, Lbs_noab0
    ldarb w9, [x22]
    cbz w9, Lbs_noab0
    mov x8, x19
    mov w0, #CS_EMPTY
    bl _pm_cl_str
    mov w1, #4
    bl _pm_msg_assistant
    b Lbs_exit
Lbs_noab0:
    mov x24, #0
    cbz x23, Lbs_mod_env
    ldr x24, [x23, #OFF_PCFG_MODEL]
    cbz x24, Lbs_mod_env
    ldrb w9, [x24]
    cbnz w9, Lbs_maxtok
Lbs_mod_env:
    mov w0, #CS_ENV_MOD
    bl _pm_cl_str
    bl _getenv
    mov x24, x0
    cbz x24, Lbs_mod_def
    ldrb w9, [x24]
    cbnz w9, Lbs_maxtok
Lbs_mod_def:
    mov w0, #CS_B_DEF_MOD
    bl _pm_cl_str
    mov x24, x0
Lbs_maxtok:
    mov w25, #4096
    cbz x23, Lbs_alloc
    ldr w9, [x23, #OFF_PCFG_MAXTOK]
    cbz w9, Lbs_alloc
    mov w25, w9
Lbs_alloc:
    mov x0, #1
    mov x1, #B_KEY_CAP
    bl _calloc
    mov x26, x0
    cbz x26, Lbs_exit
    mov x0, #1
    mov x1, #B_KEY_CAP
    bl _calloc
    str x0, [sp, #288]
    cbz x0, Lbs_clean_key
    strb wzr, [sp, #512]
    strb wzr, [sp, #640]
    strb wzr, [sp, #768]
    strb wzr, [sp, #1024]
    strb wzr, [sp, #1536]
    str wzr, [sp, #16]
    str wzr, [sp, #20]
    str wzr, [sp, #296]
    mov w0, #CS_B_PROV
    bl _pm_cl_str
    mov x27, x0
    mov w0, #CS_B_ENV_PROF
    bl _pm_cl_str
    mov x1, x0
    mov x0, x27
    add x2, sp, #768
    mov x3, #256
    bl _pm_cl_get_env_checked
    cmp w0, #0
    b.lt Lbs_cfg_err
    mov x9, #0
    cbz x23, Lbs_chk_std_url
    ldr x9, [x23, #OFF_PCFG_URL]
Lbs_chk_std_url:
    mov x0, x9
    add x1, sp, #640
    bl l_b_parse_std_host
    str w0, [sp, #296]
    mov x0, x24
    add x1, sp, #512
    bl l_b_extract_arn_region
    cbnz w0, Lbs_reg_exp
    mov w0, #CS_B_ENV_REG
    bl _pm_cl_str
    mov x1, x0
    mov x0, x27
    add x2, sp, #512
    mov x3, #128
    bl _pm_cl_get_env_checked
    cmp w0, #0
    b.gt Lbs_reg_exp
    b.lt Lbs_cfg_err
    mov w0, #CS_B_ENV_DREG
    bl _pm_cl_str
    mov x1, x0
    mov x0, x27
    add x2, sp, #512
    mov x3, #128
    bl _pm_cl_get_env_checked
    cmp w0, #0
    b.gt Lbs_reg_exp
    b.lt Lbs_cfg_err
    mov w0, #CS_B_ENV_CFGFILE
    mov w1, #CS_B_AWS_CFG
    add x2, sp, #2048
    mov x3, #384
    bl l_b_aws_path
    cmp w0, #0
    b.lt Lbs_cfg_err
    cbz w0, Lbs_reg_url
    ldrb w9, [sp, #768]
    cbnz w9, Lbs_cfg_prof
    mov w0, #CS_B_DEF_PROF
    bl _pm_cl_str
    mov x1, x0
    b Lbs_cfg_read
Lbs_cfg_prof:
    mov w0, #CS_B_DEF_PROF
    bl _pm_cl_str
    mov x1, x0
    add x0, sp, #768
    bl _strcmp
    cbz w0, Lbs_cfg_defp
    add x0, sp, #32
    mov x1, #96
    bl _pm_buf_init
    add x0, sp, #32
    mov w1, #CS_B_PROF_PFX
    bl _pm_cl_bcs
    add x0, sp, #32
    add x1, sp, #768
    bl _pm_buf_append_cstr
    mov w0, #CS_B_INI_REG
    bl _pm_cl_str
    mov x2, x0
    add x0, sp, #2048
    ldr x1, [sp, #(32 + OFF_BUF_DATA)]
    add x3, sp, #512
    mov x4, #128
    bl l_b_read_ini
    mov w28, w0
    add x0, sp, #32
    bl _pm_buf_free
    cmp w28, #0
    b.gt Lbs_reg_exp
    b.lt Lbs_cfg_err_w28
    b Lbs_reg_url
Lbs_cfg_defp:
    mov w0, #CS_B_DEF_PROF
    bl _pm_cl_str
    mov x1, x0
Lbs_cfg_read:
    str x1, [sp, #24]
    mov w0, #CS_B_INI_REG
    bl _pm_cl_str
    mov x2, x0
    add x0, sp, #2048
    ldr x1, [sp, #24]
    add x3, sp, #512
    mov x4, #128
    bl l_b_read_ini
    cmp w0, #0
    b.gt Lbs_reg_exp
    b.lt Lbs_cfg_err
Lbs_reg_url:
    ldrb w9, [sp, #640]
    cbz w9, Lbs_reg_def
    add x0, sp, #512
    add x1, sp, #640
    mov x2, #127
    bl _strncpy
    b Lbs_reg_done
Lbs_reg_def:
    mov w0, #CS_B_DEF_REG
    bl _pm_cl_str
    mov x1, x0
    add x0, sp, #512
    mov x2, #127
    bl _strncpy
    b Lbs_reg_done
Lbs_reg_exp:
    mov w9, #1
    str w9, [sp, #20]
Lbs_reg_done:
    add x0, sp, #512
    bl _pm_cl_is_valid_region
    cbnz w0, Lbs_reg_ok
    mov w0, #CS_ERR_BADREG
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    bl _pm_cl_make_err
    b Lbs_clean_key
Lbs_cfg_err_w28:
    mov w0, w28
Lbs_cfg_err:
    mov w9, #CS_ERR_VAL_LONG
    mov w10, #CS_ERR_CRLF
    cmp w0, #-2
    csel w0, w10, w9, eq
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    bl _pm_cl_make_err
    b Lbs_clean_key
Lbs_reg_ok:
    mov w0, #CS_B_ENV_SKIP
    bl _pm_cl_str
    mov x1, x0
    mov x0, x27
    add x2, sp, #2048
    mov x3, #16
    bl _pm_auth_get_env
    cbz w0, Lbs_chk_bearer
    ldrb w9, [sp, #2048]
    cmp w9, #0x31
    b.ne Lbs_chk_bearer
    mov w9, #3
    str w9, [sp, #16]
    b Lbs_build_url
Lbs_chk_bearer:
    mov x0, x23
    mov w1, #CS_B_ENV_BEARER
    mov x2, x26
    mov x3, #B_KEY_CAP
    bl _pm_cl_resolve_key
    cmp w0, #0
    b.gt Lbs_use_bearer
    b.lt Lbs_cfg_err
    mov w0, #CS_B_ENV_BEARER
    bl _pm_cl_str
    mov x1, x0
    mov x0, x27
    mov x2, x26
    mov x3, #B_KEY_CAP
    bl _pm_cl_get_env_checked
    cmp w0, #0
    b.lt Lbs_cfg_err
    cbz w0, Lbs_chk_sigv4
Lbs_use_bearer:
    mov w9, #1
    str w9, [sp, #16]
    b Lbs_build_url
Lbs_chk_sigv4:
    ldrb w9, [sp, #768]
    cbnz w9, Lbs_try_prof
    mov w0, #CS_B_ENV_AK
    bl _pm_cl_str
    mov x1, x0
    mov x0, x27
    add x2, sp, #1024
    mov x3, #512
    bl _pm_cl_get_env_checked
    cmp w0, #0
    b.lt Lbs_cfg_err
    cbz w0, Lbs_try_prof
    mov w0, #CS_B_ENV_SK
    bl _pm_cl_str
    mov x1, x0
    mov x0, x27
    add x2, sp, #1536
    mov x3, #512
    bl _pm_cl_get_env_checked
    cmp w0, #0
    b.lt Lbs_cfg_err
    cbz w0, Lbs_try_prof
    mov w0, #CS_B_ENV_ST
    bl _pm_cl_str
    mov x1, x0
    mov x0, x27
    ldr x2, [sp, #288]
    mov x3, #B_KEY_CAP
    bl _pm_cl_get_env_checked
    cmp w0, #0
    b.lt Lbs_cfg_err
    mov w9, #2
    str w9, [sp, #16]
    b Lbs_build_url
Lbs_try_prof:
    mov w0, #CS_B_ENV_CFILE
    mov w1, #CS_B_AWS_CREDS
    add x2, sp, #2048
    mov x3, #384
    bl l_b_aws_path
    cmp w0, #0
    b.lt Lbs_cfg_err
    cbz w0, Lbs_no_creds
    ldrb w9, [sp, #768]
    cbnz w9, Lbs_prof_hasname
    mov w0, #CS_B_DEF_PROF
    bl _pm_cl_str
    mov x1, x0
    add x0, sp, #768
    mov x2, #255
    bl _strncpy
Lbs_prof_hasname:
    mov w0, #CS_B_INI_AK
    bl _pm_cl_str
    mov x2, x0
    add x0, sp, #2048
    add x1, sp, #768
    add x3, sp, #1024
    mov x4, #512
    bl l_b_read_ini
    cmp w0, #0
    b.lt Lbs_cfg_err
    cbz w0, Lbs_no_creds
    mov w0, #CS_B_INI_SK
    bl _pm_cl_str
    mov x2, x0
    add x0, sp, #2048
    add x1, sp, #768
    add x3, sp, #1536
    mov x4, #512
    bl l_b_read_ini
    cmp w0, #0
    b.lt Lbs_cfg_err
    cbz w0, Lbs_no_creds
    mov w0, #CS_B_INI_ST
    bl _pm_cl_str
    mov x2, x0
    add x0, sp, #2048
    add x1, sp, #768
    ldr x3, [sp, #288]
    mov x4, #B_KEY_CAP
    bl l_b_read_ini
    cmp w0, #0
    b.lt Lbs_cfg_err
    mov w9, #2
    str w9, [sp, #16]
    b Lbs_build_url
Lbs_no_creds:
    mov w0, #CS_B_ERR_CREDS
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    bl _pm_cl_make_err
    b Lbs_clean_key
Lbs_build_url:
    add x0, sp, #32
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #56
    mov x1, #256
    bl _pm_buf_init
    add x0, sp, #80
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #104
    mov x1, #256
    bl _pm_buf_init
    mov x27, #0
    cbz x23, Lbs_url_def
    ldr x9, [x23, #OFF_PCFG_URL]
    cbz x9, Lbs_url_def
    ldrb w10, [x9]
    cbz w10, Lbs_url_def
    mov x27, x9
    ldr w9, [sp, #296]
    cbz w9, Lbs_url_use_cust
    ldr w9, [sp, #20]
    cbz w9, Lbs_url_use_cust
    add x0, sp, #640
    add x1, sp, #512
    bl _strcmp
    cbz w0, Lbs_url_use_cust
Lbs_url_def:
    add x0, sp, #32
    mov w1, #CS_B_HOST_PFX
    bl _pm_cl_bcs
    add x0, sp, #32
    add x1, sp, #512
    bl _pm_buf_append_cstr
    add x0, sp, #32
    mov w1, #CS_B_HOST_SFX
    bl _pm_cl_bcs
    b Lbs_url_parse_host
Lbs_url_use_cust:
    add x0, sp, #32
    mov x1, x27
    bl _pm_buf_append_cstr
    add x0, sp, #32
    bl _pm_cl_strip_slash
Lbs_url_parse_host:
    ldr x9, [sp, #(32 + OFF_BUF_DATA)]
    mov x10, x9
Lbs_find_sch:
    ldrb w11, [x10]
    cbz w11, Lbs_host_s
    cmp w11, #0x3a
    b.ne Lbs_fs_n
    ldrb w12, [x10, #1]
    cmp w12, #0x2f
    b.ne Lbs_fs_n
    ldrb w12, [x10, #2]
    cmp w12, #0x2f
    b.ne Lbs_fs_n
    add x9, x10, #3
    b Lbs_host_s
Lbs_fs_n:
    add x10, x10, #1
    b Lbs_find_sch
Lbs_host_s:
    mov x10, x9
Lbs_host_e:
    ldrb w11, [x10]
    cbz w11, Lbs_host_copy
    cmp w11, #0x2f
    b.eq Lbs_host_copy
    add x10, x10, #1
    b Lbs_host_e
Lbs_host_copy:
    str x10, [sp, #24]
    add x0, sp, #80
    mov x1, x9
    sub x2, x10, x9
    bl _pm_buf_append
    ldp x0, x2, [sp, #80]
    mov x1, x0
    bl _pm_neon_to_lower
    ldr x10, [sp, #24]
    ldrb w11, [x10]
    cbz w11, Lbs_enc_mod
    add x0, sp, #104
    mov x1, x10
    bl _pm_buf_append_cstr
Lbs_enc_mod:
    add x0, sp, #32
    mov w1, #CS_B_P_MODEL
    bl _pm_cl_bcs
    add x0, sp, #104
    mov w1, #CS_B_P_MODEL
    bl _pm_cl_bcs
    add x0, sp, #128
    mov x1, #128
    bl _pm_buf_init
    mov x0, x24
    bl _strlen
    mov x2, x0
    add x0, sp, #128
    mov x1, x24
    bl _pm_cl_urlencode
    add x0, sp, #32
    ldp x1, x2, [sp, #128]
    bl _pm_buf_append
    add x0, sp, #104
    ldp x1, x2, [sp, #128]
    bl _pm_cl_urlencode
    add x0, sp, #128
    bl _pm_buf_free
    add x0, sp, #32
    mov w1, #CS_B_P_CSTREAM
    bl _pm_cl_bcs
    add x0, sp, #104
    mov w1, #CS_B_P_CSTREAM
    bl _pm_cl_bcs
    add x0, sp, #56
    mov x1, x23
    mov x2, x20
    mov x3, x21
    mov w4, w25
    bl l_b_build_body
    cbz w0, Lbs_hdrs_init
    mov w0, #CS_IMAGE_ERR
    bl _pm_cl_str
    mov x1, x0
    mov x0, x19
    bl _pm_cl_make_err
    b Lbs_clean_bufs
Lbs_hdrs_init:
    mov w0, #8
    mov x1, x22
    ldp x2, x3, [sp, #0]
    bl _pm_cl_state_new
    mov x28, x0
    add x0, sp, #128
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #152
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #176
    mov x1, #128
    bl _pm_buf_init
    add x0, sp, #200
    mov x1, #256
    bl _pm_buf_init
    mov w24, #0
    mov w0, #CS_HDR_CT
    bl _pm_cl_str
    add x9, sp, #224
    str x0, [x9, w24, uxtw #3]
    add w24, w24, #1
    ldr w9, [sp, #16]
    cmp w9, #1
    b.ne Lbs_chk_sig_hdr
    add x0, sp, #200
    mov w1, #CS_HDR_AUTH
    bl _pm_cl_bcs
    add x0, sp, #200
    mov x1, x26
    bl _pm_buf_append_cstr
    ldr x0, [sp, #(200 + OFF_BUF_DATA)]
    add x9, sp, #224
    str x0, [x9, w24, uxtw #3]
    add w24, w24, #1
    b Lbs_hdr_done
Lbs_chk_sig_hdr:
    cmp w9, #2
    b.ne Lbs_hdr_done
    ldr x0, [sp, #(80 + OFF_BUF_DATA)]
    ldr x1, [sp, #(104 + OFF_BUF_DATA)]
    ldp x2, x3, [sp, #56]
    add x4, sp, #512
    add x5, sp, #1024
    add x6, sp, #1536
    ldr x7, [sp, #288]
    sub sp, sp, #32
    add x9, sp, #(32 + 128)
    add x10, sp, #(32 + 152)
    stp x9, x10, [sp, #0]
    add x9, sp, #(32 + 176)
    add x10, sp, #(32 + 200)
    stp x9, x10, [sp, #16]
    bl l_b_sign_sigv4
    add sp, sp, #32
    ldr x0, [sp, #(128 + OFF_BUF_DATA)]
    add x9, sp, #224
    str x0, [x9, w24, uxtw #3]
    add w24, w24, #1
    ldr x0, [sp, #(152 + OFF_BUF_DATA)]
    add x9, sp, #224
    str x0, [x9, w24, uxtw #3]
    add w24, w24, #1
    ldr x9, [sp, #(176 + OFF_BUF_LEN)]
    cbz x9, Lbs_sig_add_auth
    ldr x0, [sp, #(176 + OFF_BUF_DATA)]
    add x9, sp, #224
    str x0, [x9, w24, uxtw #3]
    add w24, w24, #1
Lbs_sig_add_auth:
    ldr x0, [sp, #(200 + OFF_BUF_DATA)]
    add x9, sp, #224
    str x0, [x9, w24, uxtw #3]
    add w24, w24, #1
Lbs_hdr_done:
    add x9, sp, #224
    str xzr, [x9, w24, uxtw #3]
    str xzr, [sp, #272]
    strb wzr, [sp, #304]
    ldr x0, [sp, #(32 + OFF_BUF_DATA)]
    add x1, sp, #224
    ldp x2, x3, [sp, #56]
    mov x4, x22
    adrp x5, l_b_on_bytes@PAGE
    add x5, x5, l_b_on_bytes@PAGEOFF
    mov x6, x28
    add x7, sp, #272
    sub sp, sp, #16
    add x9, sp, #(16 + 304)
    mov x10, #208
    stp x9, x10, [sp, #0]
    bl _pm_http_stream
    add sp, sp, #16
    mov w25, w0
    ldp x0, x1, [sp, #200]
    cbz x0, Lbs_hfr1
    bl _pm_zero
Lbs_hfr1:
    ldp x0, x1, [sp, #176]
    cbz x0, Lbs_hfr2
    bl _pm_zero
Lbs_hfr2:
    add x0, sp, #128
    bl _pm_buf_free
    add x0, sp, #152
    bl _pm_buf_free
    add x0, sp, #176
    bl _pm_buf_free
    add x0, sp, #200
    bl _pm_buf_free
    add x0, sp, #1536
    mov x1, #512
    bl _pm_zero
    mov x0, x26
    mov x1, #B_KEY_CAP
    bl _pm_zero
    ldr x9, [sp, #272]
    cmp x9, #200
    b.lt Lbs_parse_err
    cmp x9, #300
    b.lt Lbs_chk_trunc
Lbs_parse_err:
    ldp x20, x21, [x28, #OFF_CS_RAW]
    cbz x20, Lbs_fin
    cbz x21, Lbs_fin
    mov x0, x28
    mov x1, x20
    mov x2, x21
    bl _pm_cl_parse_json
    cbz x0, Lbs_fin
    mov x1, x0
    mov x0, x28
    bl _pm_cl_set_err_obj
    b Lbs_fin
Lbs_chk_trunc:
    cbnz w25, Lbs_fin
    ldr w9, [x28, #OFF_CS_HASERR]
    cbnz w9, Lbs_fin
    ldr x9, [x28, #(OFF_CS_SSE + OFF_BUF_LEN)]
    cbz x9, Lbs_fin
    mov w9, #1
    str w9, [x28, #OFF_CS_HASERR]
    add x0, x28, #OFF_CS_ERR
    bl _pm_buf_clear
    add x0, x28, #OFF_CS_ERR
    mov w1, #CS_B_ERR_TRUNC
    bl _pm_cl_bcs
Lbs_fin:
    mov x0, x19
    mov x1, x28
    mov w2, w25
    ldr x3, [sp, #272]
    add x4, sp, #304
    bl _pm_cl_finish
    mov x0, x28
    bl _pm_cl_state_free
Lbs_clean_bufs:
    add x0, sp, #104
    bl _pm_buf_free
    add x0, sp, #80
    bl _pm_buf_free
    add x0, sp, #56
    bl _pm_buf_free
    add x0, sp, #32
    bl _pm_buf_free
Lbs_clean_key:
    ldr x27, [sp, #288]
    cbz x27, Lbs_clean_k2
    mov x0, x27
    mov x1, #B_KEY_CAP
    bl _pm_zero
    mov x0, x27
    bl _free
Lbs_clean_k2:
    add x0, sp, #1536
    mov x1, #512
    bl _pm_zero
    mov x0, x26
    mov x1, #B_KEY_CAP
    bl _pm_zero
    mov x0, x26
    bl _free
Lbs_exit:
    b _pm_ep_28

.include "pm_asm_abi.inc"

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

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.p2align 2
l_scpy:
    cbz x2, Lsc_done
    cbnz x1, Lsc_go
    strb wzr, [x0]
    ret
Lsc_go:
    sub x2, x2, #1
    mov x3, #0
Lsc_l:
    cmp x3, x2
    b.hs Lsc_t
    ldrb w4, [x1, x3]
    cbz w4, Lsc_t
    strb w4, [x0, x3]
    add x3, x3, #1
    b Lsc_l
Lsc_t:
    strb wzr, [x0, x3]
Lsc_done:
    ret

.p2align 2
l_scpy_n:
    cbz x3, Lscn_done
    cbnz x1, Lscn_go
    strb wzr, [x0]
    ret
Lscn_go:
    sub x3, x3, #1
    cmp x2, x3
    csel x2, x3, x2, hi
    mov x4, #0
Lscn_l:
    cmp x4, x2
    b.hs Lscn_t
    ldrb w5, [x1, x4]
    strb w5, [x0, x4]
    add x4, x4, #1
    b Lscn_l
Lscn_t:
    strb wzr, [x0, x4]
Lscn_done:
    ret

.p2align 2
l_is_env_name:
    cbz x0, Lien_no
    cbz x1, Lien_no
    cmp x1, #2
    b.lo Lien_no
    cmp x1, #64
    b.hi Lien_no
    ldrb w9, [x0]
    sub w10, w9, #0x41
    cmp w10, #26
    b.hs Lien_no
    mov x2, #1
Lien_l:
    cmp x2, x1
    b.hs Lien_yes
    ldrb w9, [x0, x2]
    sub w10, w9, #0x41
    cmp w10, #26
    b.lo Lien_nx
    sub w10, w9, #0x30
    cmp w10, #10
    b.lo Lien_nx
    cmp w9, #0x5f
    b.ne Lien_no
Lien_nx:
    add x2, x2, #1
    b Lien_l
Lien_yes:
    mov w0, #1
    ret
Lien_no:
    mov w0, #0
    ret

.p2align 2
l_read_home_file:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #704
    cbz x20, Lrhf_no_len0
    str xzr, [x20]
Lrhf_no_len0:
    ldrb w9, [x19]
    cmp w9, #0x2f
    b.ne Lrhf_rel
    add x0, sp, #16
    mov x1, x19
    mov w2, #512
    bl l_scpy
    b Lrhf_open
Lrhf_rel:
    adrp x0, Lcs_home@PAGE
    add x0, x0, Lcs_home@PAGEOFF
    bl _getenv
    cbz x0, Lrhf_null
    ldrb w9, [x0]
    cbz w9, Lrhf_null
    stp x0, x19, [sp, #0]
    add x0, sp, #16
    mov w1, #512
    adrp x2, Lcs_slash_fmt@PAGE
    add x2, x2, Lcs_slash_fmt@PAGEOFF
    bl _snprintf
Lrhf_open:
    add x0, sp, #16
    mov w1, #SYS_O_RDONLY
    str xzr, [sp]
    bl _open
    cmp w0, #0
    b.lt Lrhf_null
    mov w21, w0
    mov w0, w21
    add x1, sp, #528
    bl _fstat
    cbnz w0, Lrhf_clnull
    ldr x22, [sp, #(528 + OFF_STAT_SIZE)]
    cmp x22, #0
    b.le Lrhf_clnull
    movz x9, #0x100, lsl #16
    cmp x22, x9
    b.hi Lrhf_clnull
    add x0, x22, #1
    bl _malloc
    cbz x0, Lrhf_clnull
    mov x23, x0
    mov x24, #0
Lrhf_rd:
    cmp x24, x22
    b.hs Lrhf_eof
    mov w0, w21
    add x1, x23, x24
    sub x2, x22, x24
    bl _read
    cmp x0, #0
    b.le Lrhf_eof
    add x24, x24, x0
    b Lrhf_rd
Lrhf_eof:
    strb wzr, [x23, x24]
    mov w0, w21
    bl _close
    cbz x20, Lrhf_ok
    str x24, [x20]
Lrhf_ok:
    mov x0, x23
    b _pm_ep_24
Lrhf_clnull:
    mov w0, w21
    bl _close
Lrhf_null:
    mov x0, #0
    b _pm_ep_24

.p2align 2
l_strip_jsonc:
    mov x2, #0
    mov w3, #0
    mov w4, #0
Lsjc_l:
    cmp x2, x1
    b.hs Lsjc_tc
    ldrb w5, [x0, x2]
    cbnz w3, Lsjc_instr
    cmp w5, #0x22
    b.ne Lsjc_chk_sl
    mov w3, #1
    add x2, x2, #1
    b Lsjc_l
Lsjc_instr:
    cbnz w4, Lsjc_esc
    cmp w5, #0x5c
    b.ne Lsjc_chk_q
    mov w4, #1
    add x2, x2, #1
    b Lsjc_l
Lsjc_esc:
    mov w4, #0
    add x2, x2, #1
    b Lsjc_l
Lsjc_chk_q:
    cmp w5, #0x22
    b.ne Lsjc_in_nx
    mov w3, #0
Lsjc_in_nx:
    add x2, x2, #1
    b Lsjc_l
Lsjc_chk_sl:
    cmp w5, #0x2f
    b.ne Lsjc_nx
    add x6, x2, #1
    cmp x6, x1
    b.hs Lsjc_nx
    ldrb w7, [x0, x6]
    cmp w7, #0x2f
    b.eq Lsjc_linec
    cmp w7, #0x2a
    b.eq Lsjc_blkc
Lsjc_nx:
    add x2, x2, #1
    b Lsjc_l
Lsjc_linec:
    mov w8, #0x20
Lsjc_ll:
    cmp x2, x1
    b.hs Lsjc_tc
    ldrb w5, [x0, x2]
    cmp w5, #0x0a
    b.eq Lsjc_nx
    strb w8, [x0, x2]
    add x2, x2, #1
    b Lsjc_ll
Lsjc_blkc:
    mov w8, #0x20
    strb w8, [x0, x2]
    add x2, x2, #1
    strb w8, [x0, x2]
    add x2, x2, #1
Lsjc_bl:
    cmp x2, x1
    b.hs Lsjc_tc
    ldrb w5, [x0, x2]
    cmp w5, #0x2a
    b.ne Lsjc_bl_sp
    add x6, x2, #1
    cmp x6, x1
    b.hs Lsjc_bl_sp
    ldrb w7, [x0, x6]
    cmp w7, #0x2f
    b.ne Lsjc_bl_sp
    strb w8, [x0, x2]
    strb w8, [x0, x6]
    add x2, x2, #2
    b Lsjc_l
Lsjc_bl_sp:
    cmp w5, #0x0a
    b.eq Lsjc_bl_nx
    strb w8, [x0, x2]
Lsjc_bl_nx:
    add x2, x2, #1
    b Lsjc_bl
Lsjc_tc:
    mov x2, #0
    mov w3, #0
    mov w4, #0
Lsjc_t2:
    cmp x2, x1
    b.hs Lsjc_ret
    ldrb w5, [x0, x2]
    cbnz w3, Lsjc_t2_in
    cmp w5, #0x22
    b.ne Lsjc_t2_cm
    mov w3, #1
    add x2, x2, #1
    b Lsjc_t2
Lsjc_t2_in:
    cbnz w4, Lsjc_t2_e
    cmp w5, #0x5c
    b.ne Lsjc_t2_q
    mov w4, #1
    add x2, x2, #1
    b Lsjc_t2
Lsjc_t2_e:
    mov w4, #0
    add x2, x2, #1
    b Lsjc_t2
Lsjc_t2_q:
    cmp w5, #0x22
    b.ne Lsjc_t2_nx
    mov w3, #0
    b Lsjc_t2_nx
Lsjc_t2_cm:
    cmp w5, #0x2c
    b.ne Lsjc_t2_nx
    add x6, x2, #1
Lsjc_t2_ws:
    cmp x6, x1
    b.hs Lsjc_t2_nx
    ldrb w7, [x0, x6]
    cmp w7, #0x20
    b.eq Lsjc_t2_w1
    cmp w7, #0x09
    b.eq Lsjc_t2_w1
    cmp w7, #0x0a
    b.eq Lsjc_t2_w1
    cmp w7, #0x0d
    b.eq Lsjc_t2_w1
    cmp w7, #0x7d
    b.eq Lsjc_t2_clr
    cmp w7, #0x5d
    b.ne Lsjc_t2_nx
Lsjc_t2_clr:
    mov w8, #0x20
    strb w8, [x0, x2]
    b Lsjc_t2_nx
Lsjc_t2_w1:
    add x6, x6, #1
    b Lsjc_t2_ws
Lsjc_t2_nx:
    add x2, x2, #1
    b Lsjc_t2
Lsjc_ret:
    ret

.p2align 2
l_json_obj_span:
    cbz x1, Ljos_zero
    ldrb w2, [x0]
    cmp w2, #0x7b
    b.ne Ljos_zero
    mov x2, #0
    mov w3, #0
    mov w4, #0
    mov w5, #0
Ljos_l:
    cmp x2, x1
    b.hs Ljos_zero
    ldrb w6, [x0, x2]
    cbnz w4, Ljos_in
    cmp w6, #0x22
    b.ne Ljos_br
    mov w4, #1
    b Ljos_nx
Ljos_in:
    cbnz w5, Ljos_ec
    cmp w6, #0x5c
    b.ne Ljos_qt
    mov w5, #1
    b Ljos_nx
Ljos_ec:
    mov w5, #0
    b Ljos_nx
Ljos_qt:
    cmp w6, #0x22
    b.ne Ljos_nx
    mov w4, #0
    b Ljos_nx
Ljos_br:
    cmp w6, #0x7b
    b.ne Ljos_cb
    add w3, w3, #1
    b Ljos_nx
Ljos_cb:
    cmp w6, #0x7d
    b.ne Ljos_nx
    subs w3, w3, #1
    b.ne Ljos_nx
    add x0, x2, #1
    ret
Ljos_nx:
    add x2, x2, #1
    b Ljos_l
Ljos_zero:
    mov x0, #0
    ret

.p2align 2
l_cat_upsert:
    mov x9, x30
    bl _pm_pro_24m
    ldrb w9, [x20, #OFF_ME_ID]
    cbz w9, Lcu_ret
    ldrb w9, [x20, #OFF_ME_URL]
    cbz w9, Lcu_ret
    ldrb w9, [x20, #OFF_ME_WIRE]
    cbnz w9, Lcu_chk_dup
    add x0, x20, #OFF_ME_WIRE
    add x1, x20, #OFF_ME_ID
    mov w2, #80
    bl l_scpy
Lcu_chk_dup:
    ldr x21, [x19, #OFF_CAT_ENT]
    ldr x22, [x19, #OFF_CAT_CNT]
    mov x23, #0
Lcu_dl:
    cmp x23, x22
    b.hs Lcu_add
    mov w9, #SZ_PM_ME
    madd x24, x23, x9, x21
    add x0, x24, #OFF_ME_PROV
    add x1, x20, #OFF_ME_PROV
    bl _strcmp
    cbnz w0, Lcu_dnx
    add x0, x24, #OFF_ME_ID
    add x1, x20, #OFF_ME_ID
    bl _strcmp
    cbnz w0, Lcu_dnx
    mov x0, x24
    mov x1, x20
    mov w2, #SZ_PM_ME
    bl _memcpy
    b Lcu_ret
Lcu_dnx:
    add x23, x23, #1
    b Lcu_dl
Lcu_add:
    ldr x23, [x19, #OFF_CAT_CAP]
    cmp x22, x23
    b.lo Lcu_store
    cmp x23, #0
    mov x9, #32
    lsl x10, x23, #1
    csel x23, x9, x10, eq
    mov x0, x21
    mov w9, #SZ_PM_ME
    mul x1, x23, x9
    bl _realloc
    cbz x0, Lcu_ret
    mov x21, x0
    str x21, [x19, #OFF_CAT_ENT]
    str x23, [x19, #OFF_CAT_CAP]
Lcu_store:
    mov w9, #SZ_PM_ME
    madd x0, x22, x9, x21
    mov x1, x20
    mov w2, #SZ_PM_ME
    bl _memcpy
    add x22, x22, #1
    str x22, [x19, #OFF_CAT_CNT]
Lcu_ret:
    b _pm_ep_24

.p2align 2
l_load_builtins:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #592
    adrp x20, Lbi_tbl@PAGE
    add x20, x20, Lbi_tbl@PAGEOFF
Llb_l:
    ldrb w21, [x20], #1
    cbz w21, Llb_done
    ldrb w22, [x20], #1
    ldrh w23, [x20], #2
    mov x0, sp
    mov x1, #SZ_PM_ME
    bl _pm_zero
    str w21, [sp, #OFF_ME_KIND]
    strb w22, [sp, #OFF_ME_ASRC]
    mov w9, #1000
    mul w9, w23, w9
    str w9, [sp, #OFF_ME_CTXW]
    add x0, sp, #OFF_ME_SRC
    adrp x1, Lcs_src_bi@PAGE
    add x1, x1, Lcs_src_bi@PAGEOFF
    mov w2, #16
    bl l_scpy
    add x0, sp, #OFF_ME_PROV
    mov x1, x20
    mov w2, #48
    bl l_scpy
Llb_s1:
    ldrb w9, [x20], #1
    cbnz w9, Llb_s1
    add x0, sp, #OFF_ME_ID
    mov x1, x20
    mov w2, #80
    bl l_scpy
    add x0, sp, #OFF_ME_WIRE
    mov x1, x20
    mov w2, #80
    bl l_scpy
Llb_s2:
    ldrb w9, [x20], #1
    cbnz w9, Llb_s2
    add x0, sp, #OFF_ME_URL
    mov x1, x20
    mov w2, #160
    bl l_scpy
Llb_s3:
    ldrb w9, [x20], #1
    cbnz w9, Llb_s3
    add x0, sp, #OFF_ME_ENVK
    mov x1, x20
    mov w2, #48
    bl l_scpy
Llb_s4:
    ldrb w9, [x20], #1
    cbnz w9, Llb_s4
    add x20, x20, #1
    bic x20, x20, #1
    mov x0, x19
    mov x1, sp
    bl l_cat_upsert
    b Llb_l
Llb_done:
    mov x0, x19
    bl l_load_pi_providers
    b _pm_ep_24

.p2align 2
l_load_pi_providers:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #1216
    bl _pm_auth_provider_count
    mov x20, x0
    mov x21, #0
Llpp_l:
    cmp x21, x20
    b.hs Llpp_done
    mov x0, x21
    add x1, sp, #640
    bl _pm_auth_provider_get
    cbz w0, Llpp_nx
    ldr w22, [sp, #(640 + OFF_PM_KIND)]
    cbz w22, Llpp_nx
    ldr w23, [sp, #(640 + OFF_PM_FLAGS)]
    tst w23, #(PM_PFLAG_HONESTY_V | PM_PFLAG_UNSUP_V)
    b.ne Llpp_nx
    add x0, sp, #32
    mov w1, #SZ_PM_ME
    bl _pm_zero
    str w22, [sp, #(32 + OFF_ME_KIND)]
    ldr w9, [sp, #(640 + OFF_PM_CTXW)]
    str w9, [sp, #(32 + OFF_ME_CTXW)]
    add x0, sp, #(32 + OFF_ME_SRC)
    adrp x1, Lcs_src_bi@PAGE
    add x1, x1, Lcs_src_bi@PAGEOFF
    mov w2, #16
    bl l_scpy
    add x0, sp, #(32 + OFF_ME_PROV)
    add x1, sp, #(640 + OFF_PM_ID)
    mov w2, #48
    bl l_scpy
    add x0, sp, #(32 + OFF_ME_ID)
    add x1, sp, #(640 + OFF_PM_MODEL)
    mov w2, #80
    bl l_scpy
    add x0, sp, #(32 + OFF_ME_WIRE)
    add x1, sp, #(640 + OFF_PM_MODEL)
    mov w2, #80
    bl l_scpy
    add x0, sp, #(32 + OFF_ME_ENVK)
    add x1, sp, #(640 + OFF_PM_ENVK)
    mov w2, #48
    bl l_scpy
    tst w23, #PM_PFLAG_CF_GW_V
    b.eq Llpp_chk_cfa
    mov w9, #PM_AFLAG_CF_AIG_V
    strb w9, [sp, #(32 + OFF_ME_PFLAGS)]
    add x0, sp, #(640 + OFF_PM_ID)
    adrp x1, Lcs_env_cfacct@PAGE
    add x1, x1, Lcs_env_cfacct@PAGEOFF
    add x2, sp, #960
    mov w3, #128
    bl _pm_auth_get_env
    cbz w0, Llpp_defurl
    add x0, sp, #(640 + OFF_PM_ID)
    adrp x1, Lcs_env_cfgw@PAGE
    add x1, x1, Lcs_env_cfgw@PAGEOFF
    add x2, sp, #1088
    mov w3, #128
    bl _pm_auth_get_env
    cbz w0, Llpp_defurl
    add x9, sp, #960
    add x10, sp, #1088
    stp x9, x10, [sp, #0]
    add x0, sp, #(32 + OFF_ME_URL)
    mov w1, #160
    adrp x2, Lcs_cfgw_fmt@PAGE
    add x2, x2, Lcs_cfgw_fmt@PAGEOFF
    bl _snprintf
    b Llpp_up
Llpp_chk_cfa:
    tst w23, #PM_PFLAG_CF_ACCT_V
    b.eq Llpp_chk_exu
    add x0, sp, #(640 + OFF_PM_ID)
    adrp x1, Lcs_env_cfacct@PAGE
    add x1, x1, Lcs_env_cfacct@PAGEOFF
    add x2, sp, #960
    mov w3, #128
    bl _pm_auth_get_env
    cbz w0, Llpp_defurl
    add x9, sp, #960
    str x9, [sp, #0]
    add x0, sp, #(32 + OFF_ME_URL)
    mov w1, #160
    adrp x2, Lcs_cfw_fmt@PAGE
    add x2, x2, Lcs_cfw_fmt@PAGEOFF
    bl _snprintf
    b Llpp_up
Llpp_chk_exu:
    tst w23, #PM_PFLAG_EXTRA_URL_V
    b.eq Llpp_defurl
    cmp w22, #4
    b.eq Llpp_azurl
    add x0, sp, #(640 + OFF_PM_ID)
    adrp x1, Lcs_env_llurl@PAGE
    add x1, x1, Lcs_env_llurl@PAGEOFF
    add x2, sp, #960
    mov w3, #128
    bl _pm_auth_get_env
    cbz w0, Llpp_defurl
    add x0, sp, #(32 + OFF_ME_URL)
    add x1, sp, #960
    mov w2, #160
    bl l_scpy
    b Llpp_up
Llpp_azurl:
    add x0, sp, #(640 + OFF_PM_ID)
    adrp x1, Lcs_env_azurl@PAGE
    add x1, x1, Lcs_env_azurl@PAGEOFF
    add x2, sp, #960
    mov w3, #128
    bl _pm_auth_get_env
    cbz w0, Llpp_azres
    add x0, sp, #(32 + OFF_ME_URL)
    add x1, sp, #960
    mov w2, #160
    bl l_scpy
    b Llpp_up
Llpp_azres:
    add x0, sp, #(640 + OFF_PM_ID)
    adrp x1, Lcs_env_azres@PAGE
    add x1, x1, Lcs_env_azres@PAGEOFF
    add x2, sp, #960
    mov w3, #128
    bl _pm_auth_get_env
    cbz w0, Llpp_defurl
    add x9, sp, #960
    str x9, [sp, #0]
    add x0, sp, #(32 + OFF_ME_URL)
    mov w1, #160
    adrp x2, Lcs_az_fmt@PAGE
    add x2, x2, Lcs_az_fmt@PAGEOFF
    bl _snprintf
    b Llpp_up
Llpp_defurl:
    add x0, sp, #(32 + OFF_ME_URL)
    add x1, sp, #(640 + OFF_PM_URL)
    mov w2, #160
    bl l_scpy
Llpp_up:
    mov x0, x19
    add x1, sp, #32
    bl l_cat_upsert
Llpp_nx:
    add x21, x21, #1
    b Llpp_l
Llpp_done:
    b _pm_ep_24

.p2align 2
l_toml_unquote:
    mov x9, x0
Ltu_ws:
    cmp x9, x1
    b.hs Ltu_empty
    ldrb w10, [x9]
    cmp w10, #0x20
    b.eq Ltu_ws1
    cmp w10, #0x09
    b.ne Ltu_q
Ltu_ws1:
    add x9, x9, #1
    b Ltu_ws
Ltu_q:
    cmp w10, #0x22
    b.ne Ltu_bare
    add x9, x9, #1
    mov x11, x9
Ltu_ql:
    cmp x11, x1
    b.hs Ltu_qend
    ldrb w10, [x11]
    cmp w10, #0x22
    b.eq Ltu_qend
    add x11, x11, #1
    b Ltu_ql
Ltu_qend:
    mov x0, x2
    mov x1, x9
    sub x2, x11, x9
    b l_scpy_n
Ltu_bare:
    mov x11, x9
Ltu_bl:
    cmp x11, x1
    b.hs Ltu_bend
    ldrb w10, [x11]
    cmp w10, #0x23
    b.eq Ltu_bend
    cmp w10, #0x0d
    b.eq Ltu_bend
    cmp w10, #0x0a
    b.eq Ltu_bend
    add x11, x11, #1
    b Ltu_bl
Ltu_bend:
    cmp x11, x9
    b.ls Ltu_bcpy
    sub x12, x11, #1
    ldrb w10, [x12]
    cmp w10, #0x20
    b.eq Ltu_btr
    cmp w10, #0x09
    b.ne Ltu_bcpy
Ltu_btr:
    mov x11, x12
    b Ltu_bend
Ltu_bcpy:
    mov x0, x2
    mov x1, x9
    sub x2, x11, x9
    b l_scpy_n
Ltu_empty:
    strb wzr, [x2]
    ret

.p2align 2
l_toml_parse_kv:
    mov x9, x0
Ltpk_ws:
    cmp x9, x1
    b.hs Ltpk_no
    ldrb w10, [x9]
    cmp w10, #0x20
    b.eq Ltpk_ws1
    cmp w10, #0x09
    b.ne Ltpk_go
Ltpk_ws1:
    add x9, x9, #1
    b Ltpk_ws
Ltpk_go:
    cmp w10, #0x23
    b.eq Ltpk_no
    cmp w10, #0x5b
    b.eq Ltpk_no
    mov x11, x9
Ltpk_eq:
    cmp x11, x1
    b.hs Ltpk_no
    ldrb w10, [x11]
    cmp w10, #0x3d
    b.eq Ltpk_hit
    add x11, x11, #1
    b Ltpk_eq
Ltpk_hit:
    mov x12, x11
Ltpk_kt:
    cmp x12, x9
    b.ls Ltpk_kcp
    sub x13, x12, #1
    ldrb w10, [x13]
    cmp w10, #0x20
    b.eq Ltpk_kt1
    cmp w10, #0x09
    b.ne Ltpk_kcp
Ltpk_kt1:
    mov x12, x13
    b Ltpk_kt
Ltpk_kcp:
    sub x14, x12, x9
    cbz x14, Ltpk_no
    cmp x14, #47
    mov x15, #47
    csel x14, x15, x14, hi
    mov x15, #0
Ltpk_cl:
    cmp x15, x14
    b.hs Ltpk_ct
    ldrb w10, [x9, x15]
    strb w10, [x2, x15]
    add x15, x15, #1
    b Ltpk_cl
Ltpk_ct:
    strb wzr, [x2, x15]
    add x0, x11, #1
    mov x2, x3
    mov x3, x4
    mov x9, x30
    sub sp, sp, #16
    str x9, [sp]
    bl l_toml_unquote
    ldr x9, [sp]
    add sp, sp, #16
    mov w0, #1
    ret x9
Ltpk_no:
    mov w0, #0
    ret

.p2align 2
l_toml_sec_name:
    mov x9, x0
Ltsn_ws:
    cmp x9, x1
    b.hs Ltsn_no
    ldrb w10, [x9]
    cmp w10, #0x20
    b.eq Ltsn_w1
    cmp w10, #0x09
    b.ne Ltsn_chk
Ltsn_w1:
    add x9, x9, #1
    b Ltsn_ws
Ltsn_chk:
    cmp w10, #0x5b
    b.ne Ltsn_no
    add x9, x9, #1
    cmp x9, x1
    b.hs Ltsn_no
    ldrb w10, [x9]
    cmp w10, #0x5b
    b.eq Ltsn_arr
    mov x11, x9
Ltsn_cl:
    cmp x11, x1
    b.hs Ltsn_no
    ldrb w10, [x11]
    cmp w10, #0x5d
    b.eq Ltsn_hit
    add x11, x11, #1
    b Ltsn_cl
Ltsn_hit:
    sub x12, x11, x9
    sub x3, x3, #1
    cmp x12, x3
    csel x12, x3, x12, hi
    mov x13, #0
Ltsn_cp:
    cmp x13, x12
    b.hs Ltsn_ct
    ldrb w10, [x9, x13]
    strb w10, [x2, x13]
    add x13, x13, #1
    b Ltsn_cp
Ltsn_ct:
    strb wzr, [x2, x13]
    mov w0, #1
    ret
Ltsn_arr:
    strb wzr, [x2]
    mov w0, #2
    ret
Ltsn_no:
    mov w0, #0
    ret

.p2align 2
l_strip_quotes_cstr:
    ldrb w9, [x0]
    cmp w9, #0x22
    b.ne Lsqc_done
    mov x1, #1
Lsqc_l:
    ldrb w9, [x0, x1]
    cbz w9, Lsqc_t
    cmp w9, #0x22
    b.eq Lsqc_t
    sub x2, x1, #1
    strb w9, [x0, x2]
    add x1, x1, #1
    b Lsqc_l
Lsqc_t:
    sub x2, x1, #1
    strb wzr, [x0, x2]
Lsqc_done:
    ret

.p2align 2
l_load_grok_toml:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #2, lsl #12
    sub sp, sp, #640
    adrp x0, Lcs_grok_toml@PAGE
    add x0, x0, Lcs_grok_toml@PAGEOFF
    add x1, sp, #0
    bl l_read_home_file
    cbz x0, Llgt_ret
    mov x20, x0
    ldr x21, [sp, #0]
    mov w9, #1200
    add x22, sp, x9
    mov x0, x22
    mov w1, #(SZ_GP * MAX_GP)
    bl _pm_zero
    mov w9, #(SZ_GP * MAX_GP)
    add x23, x22, x9
    mov x0, x23
    mov w1, #(SZ_GA * MAX_GA)
    bl _pm_zero
    add x0, sp, #1024
    mov w1, #176
    bl _pm_zero
    str wzr, [sp, #8]
    str wzr, [sp, #12]
    mov w24, #0
    mov w25, #-1
    mov x26, #0
Llgt_p1:
    cmp x26, x21
    b.hs Llgt_p2_init
    add x27, x20, x26
    mov x28, x27
Llgt_p1_eol:
    cmp x26, x21
    b.hs Llgt_p1_ln
    ldrb w9, [x20, x26]
    add x26, x26, #1
    cmp w9, #0x0a
    b.eq Llgt_p1_ln
    add x28, x20, x26
    b Llgt_p1_eol
Llgt_p1_ln:
    mov x0, x27
    mov x1, x28
    add x2, sp, #64
    mov w3, #128
    bl l_toml_sec_name
    cbz w0, Llgt_p1_kv
    mov w24, #0
    mov w25, #-1
    cmp w0, #2
    b.eq Llgt_p1
    add x0, sp, #64
    adrp x1, Lcs_sec_models@PAGE
    add x1, x1, Lcs_sec_models@PAGEOFF
    bl _strcmp
    cbnz w0, Llgt_p1_mp
    mov w24, #1
    b Llgt_p1
Llgt_p1_mp:
    add x0, sp, #64
    adrp x1, Lcs_sec_mprov@PAGE
    add x1, x1, Lcs_sec_mprov@PAGEOFF
    mov w2, #16
    bl _strncmp
    cbnz w0, Llgt_p1_ap
    add x0, sp, #80
    mov w1, #0x2e
    bl _strchr
    cbnz x0, Llgt_p1
    ldr w9, [sp, #8]
    cmp w9, #MAX_GP
    b.hs Llgt_p1
    mov w25, w9
    add w9, w9, #1
    str w9, [sp, #8]
    mov w10, #SZ_GP
    madd x11, x25, x10, x22
    add x0, x11, #OFF_GP_NAME
    add x1, sp, #80
    mov w2, #48
    bl l_scpy
    mov w10, #SZ_GP
    madd x11, x25, x10, x22
    add x0, x11, #OFF_GP_NAME
    bl l_strip_quotes_cstr
    mov w10, #SZ_GP
    madd x11, x25, x10, x22
    mov w12, #2
    str w12, [x11, #OFF_GP_KIND]
    mov w24, #2
    b Llgt_p1
Llgt_p1_ap:
    add x0, sp, #64
    adrp x1, Lcs_sec_aprov@PAGE
    add x1, x1, Lcs_sec_aprov@PAGEOFF
    mov w2, #14
    bl _strncmp
    cbnz w0, Llgt_p1
    ldr w9, [sp, #12]
    cmp w9, #MAX_GA
    b.hs Llgt_p1
    mov w25, w9
    add w9, w9, #1
    str w9, [sp, #12]
    mov w10, #SZ_GA
    madd x11, x25, x10, x23
    add x0, x11, #OFF_GA_NAME
    add x1, sp, #78
    mov w2, #48
    bl l_scpy
    mov w10, #SZ_GA
    madd x11, x25, x10, x23
    add x0, x11, #OFF_GA_NAME
    bl l_strip_quotes_cstr
    mov w24, #3
    b Llgt_p1
Llgt_p1_kv:
    cbz w24, Llgt_p1
    mov x0, x27
    mov x1, x28
    add x2, sp, #192
    add x3, sp, #240
    mov w4, #192
    bl l_toml_parse_kv
    cbz w0, Llgt_p1
    cmp w24, #1
    b.ne Llgt_p1_kv2
    add x0, sp, #192
    adrp x1, Lcs_k_def@PAGE
    add x1, x1, Lcs_k_def@PAGEOFF
    bl _strcmp
    cbnz w0, Llgt_p1
    add x0, sp, #1024
    add x1, sp, #240
    mov w2, #80
    bl l_scpy
    b Llgt_p1
Llgt_p1_kv2:
    cmp w24, #2
    b.ne Llgt_p1_kv3
    mov w10, #SZ_GP
    madd x27, x25, x10, x22
    add x0, sp, #192
    adrp x1, Lcs_k_burl@PAGE
    add x1, x1, Lcs_k_burl@PAGEOFF
    bl _strcmp
    cbnz w0, Llgt_p1_ek
    add x0, x27, #OFF_GP_URL
    add x1, sp, #240
    mov w2, #160
    bl l_scpy
    b Llgt_p1
Llgt_p1_ek:
    add x0, sp, #192
    adrp x1, Lcs_k_envk@PAGE
    add x1, x1, Lcs_k_envk@PAGEOFF
    bl _strcmp
    cbnz w0, Llgt_p1_ab
    add x0, x27, #OFF_GP_ENVK
    add x1, sp, #240
    mov w2, #48
    bl l_scpy
    b Llgt_p1
Llgt_p1_ab:
    add x0, sp, #192
    adrp x1, Lcs_k_apib@PAGE
    add x1, x1, Lcs_k_apib@PAGEOFF
    bl _strcmp
    cbnz w0, Llgt_p1
    add x0, sp, #240
    adrp x1, Lcs_anth@PAGE
    add x1, x1, Lcs_anth@PAGEOFF
    bl _strstr
    mov w9, #1
    mov w10, #2
    cmp x0, #0
    csel w9, w9, w10, ne
    str w9, [x27, #OFF_GP_KIND]
    b Llgt_p1
Llgt_p1_kv3:
    add x0, sp, #192
    adrp x1, Lcs_k_cmd@PAGE
    add x1, x1, Lcs_k_cmd@PAGEOFF
    bl _strcmp
    cbnz w0, Llgt_p1
    mov w10, #SZ_GA
    madd x27, x25, x10, x23
    add x0, x27, #OFF_GA_CMD
    add x1, sp, #240
    mov w2, #128
    bl l_scpy
    b Llgt_p1
Llgt_p2_init:
    mov w24, #0
    mov w25, #0
    mov x26, #0
    add x0, sp, #432
    mov w1, #SZ_PM_ME
    bl _pm_zero
    strb wzr, [sp, #1104]
    strb wzr, [sp, #1152]
Llgt_p2:
    cmp x26, x21
    b.hs Llgt_p2_eof
    add x27, x20, x26
    mov x28, x27
Llgt_p2_eol:
    cmp x26, x21
    b.hs Llgt_p2_ln
    ldrb w9, [x20, x26]
    add x26, x26, #1
    cmp w9, #0x0a
    b.eq Llgt_p2_ln
    add x28, x20, x26
    b Llgt_p2_eol
Llgt_p2_ln:
    mov x0, x27
    mov x1, x28
    add x2, sp, #64
    mov w3, #128
    bl l_toml_sec_name
    cbz w0, Llgt_p2_kv
    str w0, [sp, #16]
    cbz w24, Llgt_p2_newsec
    bl l_grok_flush_cur
Llgt_p2_newsec:
    mov w24, #0
    mov w25, #0
    ldr w0, [sp, #16]
    cmp w0, #2
    b.eq Llgt_p2
    add x0, sp, #64
    adrp x1, Lcs_sec_mod@PAGE
    add x1, x1, Lcs_sec_mod@PAGEOFF
    mov w2, #6
    bl _strncmp
    cbnz w0, Llgt_p2
    add x0, sp, #432
    mov w1, #SZ_PM_ME
    bl _pm_zero
    add x0, sp, #(432 + OFF_ME_ID)
    add x1, sp, #70
    mov w2, #80
    bl l_scpy
    add x0, sp, #(432 + OFF_ME_ID)
    bl l_strip_quotes_cstr
    add x0, sp, #(432 + OFF_ME_SRC)
    adrp x1, Lcs_src_grok@PAGE
    add x1, x1, Lcs_src_grok@PAGEOFF
    mov w2, #16
    bl l_scpy
    movz w9, #0x0d40
    movk w9, #0x0003, lsl #16
    str w9, [sp, #(432 + OFF_ME_CTXW)]
    mov w9, #PM_AUTH_GROK_TOML_V
    strb w9, [sp, #(432 + OFF_ME_ASRC)]
    strb wzr, [sp, #1104]
    strb wzr, [sp, #1152]
    mov w24, #1
    b Llgt_p2
Llgt_p2_kv:
    cbz w24, Llgt_p2
    mov x0, x27
    mov x1, x28
    add x2, sp, #192
    add x3, sp, #240
    mov w4, #192
    bl l_toml_parse_kv
    cbz w0, Llgt_p2
    add x0, sp, #192
    adrp x1, Lcs_k_hid@PAGE
    add x1, x1, Lcs_k_hid@PAGEOFF
    bl _strcmp
    cbnz w0, Llgt_p2_km
    add x0, sp, #240
    adrp x1, Lcs_true@PAGE
    add x1, x1, Lcs_true@PAGEOFF
    bl _strcmp
    cbnz w0, Llgt_p2
    mov w25, #1
    b Llgt_p2
Llgt_p2_km:
    add x0, sp, #192
    adrp x1, Lcs_k_mod@PAGE
    add x1, x1, Lcs_k_mod@PAGEOFF
    bl _strcmp
    cbnz w0, Llgt_p2_kmp
    add x0, sp, #(432 + OFF_ME_WIRE)
    add x1, sp, #240
    mov w2, #80
    bl l_scpy
    b Llgt_p2
Llgt_p2_kmp:
    add x0, sp, #192
    adrp x1, Lcs_k_mprov@PAGE
    add x1, x1, Lcs_k_mprov@PAGEOFF
    bl _strcmp
    cbnz w0, Llgt_p2_kbu
    add x0, sp, #1104
    add x1, sp, #240
    mov w2, #48
    bl l_scpy
    b Llgt_p2
Llgt_p2_kbu:
    add x0, sp, #192
    adrp x1, Lcs_k_burl@PAGE
    add x1, x1, Lcs_k_burl@PAGEOFF
    bl _strcmp
    cbnz w0, Llgt_p2_kek
    add x0, sp, #(432 + OFF_ME_URL)
    add x1, sp, #240
    mov w2, #160
    bl l_scpy
    b Llgt_p2
Llgt_p2_kek:
    add x0, sp, #192
    adrp x1, Lcs_k_envk@PAGE
    add x1, x1, Lcs_k_envk@PAGEOFF
    bl _strcmp
    cbnz w0, Llgt_p2_kap
    add x0, sp, #(432 + OFF_ME_ENVK)
    add x1, sp, #240
    mov w2, #48
    bl l_scpy
    b Llgt_p2
Llgt_p2_kap:
    add x0, sp, #192
    adrp x1, Lcs_k_aprov@PAGE
    add x1, x1, Lcs_k_aprov@PAGEOFF
    bl _strcmp
    cbnz w0, Llgt_p2_kctx
    add x0, sp, #1152
    add x1, sp, #240
    mov w2, #48
    bl l_scpy
    b Llgt_p2
Llgt_p2_kctx:
    add x0, sp, #192
    adrp x1, Lcs_k_ctxw@PAGE
    add x1, x1, Lcs_k_ctxw@PAGEOFF
    bl _strcmp
    cbnz w0, Llgt_p2_kab
    add x0, sp, #240
    bl _atol
    cbz x0, Llgt_p2
    str w0, [sp, #(432 + OFF_ME_CTXW)]
    b Llgt_p2
Llgt_p2_kab:
    add x0, sp, #192
    adrp x1, Lcs_k_apib@PAGE
    add x1, x1, Lcs_k_apib@PAGEOFF
    bl _strcmp
    cbnz w0, Llgt_p2
    add x0, sp, #240
    adrp x1, Lcs_anth@PAGE
    add x1, x1, Lcs_anth@PAGEOFF
    bl _strstr
    mov w9, #1
    mov w10, #2
    cmp x0, #0
    csel w9, w9, w10, ne
    str w9, [sp, #(432 + OFF_ME_KIND)]
    b Llgt_p2
Llgt_p2_eof:
    cbz w24, Llgt_free
    bl l_grok_flush_cur
Llgt_free:
    mov x0, x20
    mov x1, x21
    bl _pm_zero
    mov x0, x20
    bl _free
Llgt_ret:
    b _pm_ep_28

l_grok_flush_cur:
    sub sp, sp, #32
    stp x29, x30, [sp, #0]
    stp x27, x28, [sp, #16]
    cbnz w25, Lgfc_ret
    add x27, sp, #32
    ldrb w9, [x27, #1104]
    cbz w9, Lgfc_chk_ap
    add x0, x27, #(432 + OFF_ME_PROV)
    add x1, x27, #1104
    mov w2, #48
    bl l_scpy
    ldr w28, [x27, #8]
    mov w9, #0
Lgfc_pl:
    cmp w9, w28
    b.hs Lgfc_chk_ap
    str w9, [x27, #24]
    mov w10, #SZ_GP
    madd x11, x9, x10, x22
    str x11, [x27, #32]
    add x0, x11, #OFF_GP_NAME
    add x1, x27, #1104
    bl _strcmp
    cbnz w0, Lgfc_pnx
    ldr x11, [x27, #32]
    ldrb w12, [x27, #(432 + OFF_ME_URL)]
    cbnz w12, Lgfc_pe
    add x0, x27, #(432 + OFF_ME_URL)
    add x1, x11, #OFF_GP_URL
    mov w2, #160
    bl l_scpy
Lgfc_pe:
    ldr x11, [x27, #32]
    ldrb w12, [x27, #(432 + OFF_ME_ENVK)]
    cbnz w12, Lgfc_pk
    add x0, x27, #(432 + OFF_ME_ENVK)
    add x1, x11, #OFF_GP_ENVK
    mov w2, #48
    bl l_scpy
Lgfc_pk:
    ldr w12, [x27, #(432 + OFF_ME_KIND)]
    cbnz w12, Lgfc_chk_ap
    ldr x11, [x27, #32]
    ldr w12, [x11, #OFF_GP_KIND]
    str w12, [x27, #(432 + OFF_ME_KIND)]
    b Lgfc_chk_ap
Lgfc_pnx:
    ldr w9, [x27, #24]
    add w9, w9, #1
    b Lgfc_pl
Lgfc_chk_ap:
    ldrb w9, [x27, #1152]
    cbz w9, Lgfc_defp
    ldrb w10, [x27, #(432 + OFF_ME_PROV)]
    cbnz w10, Lgfc_ap_find
    add x0, x27, #(432 + OFF_ME_PROV)
    add x1, x27, #1152
    mov w2, #48
    bl l_scpy
Lgfc_ap_find:
    ldr w28, [x27, #12]
    mov w9, #0
Lgfc_al:
    cmp w9, w28
    b.hs Lgfc_defp
    str w9, [x27, #24]
    mov w10, #SZ_GA
    madd x11, x9, x10, x23
    str x11, [x27, #32]
    add x0, x11, #OFF_GA_NAME
    add x1, x27, #1152
    bl _strcmp
    cbnz w0, Lgfc_anx
    ldr x11, [x27, #32]
    add x0, x27, #(432 + OFF_ME_ACMD)
    add x1, x11, #OFF_GA_CMD
    mov w2, #128
    bl l_scpy
    mov w12, #PM_AUTH_GROK_CMD_V
    strb w12, [x27, #(432 + OFF_ME_ASRC)]
    b Lgfc_defp
Lgfc_anx:
    ldr w9, [x27, #24]
    add w9, w9, #1
    b Lgfc_al
Lgfc_defp:
    ldr w9, [x27, #(432 + OFF_ME_KIND)]
    cbnz w9, Lgfc_defp2
    mov w9, #2
    str w9, [x27, #(432 + OFF_ME_KIND)]
Lgfc_defp2:
    ldrb w9, [x27, #(432 + OFF_ME_PROV)]
    cbnz w9, Lgfc_chkdef
    add x0, x27, #(432 + OFF_ME_PROV)
    adrp x1, Lcs_src_grok@PAGE
    add x1, x1, Lcs_src_grok@PAGEOFF
    mov w2, #48
    bl l_scpy
Lgfc_chkdef:
    ldrb w9, [x27, #1024]
    cbz w9, Lgfc_up
    add x0, x27, #(432 + OFF_ME_ID)
    add x1, x27, #1024
    bl _strcmp
    cbnz w0, Lgfc_up
    mov w9, #1
    strb w9, [x27, #(432 + OFF_ME_DEF)]
Lgfc_up:
    mov x0, x19
    add x1, x27, #432
    bl l_cat_upsert
Lgfc_ret:
    ldp x27, x28, [sp, #16]
    ldp x29, x30, [sp, #0]
    add sp, sp, #32
    ret

.p2align 2
l_load_opencode_cfg:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #720
    mov x0, x20
    add x1, sp, #0
    bl l_read_home_file
    cbz x0, Lloc_ret
    mov x20, x0
    ldr x21, [sp, #0]
    mov x0, x20
    mov x1, x21
    bl l_strip_jsonc
    add x0, sp, #16
    movz x1, #0x2, lsl #16
    bl _pm_arena_init
    add x0, sp, #16
    mov x1, x20
    mov x2, x21
    mov x3, #0
    bl _pm_json_parse
    mov x22, x0
    cbz x22, Lloc_clean
    ldr w9, [x22, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lloc_clean
    mov x0, x22
    adrp x1, Lcs_j_prov@PAGE
    add x1, x1, Lcs_j_prov@PAGEOFF
    bl _pm_json_obj_get
    mov x23, x0
    cbz x23, Lloc_clean
    ldr w9, [x23, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lloc_clean
    ldr x24, [x23, #OFF_JVAL_OBJ_ENTRIES]
    ldr x25, [x23, #OFF_JVAL_OBJ_COUNT]
    mov x26, #0
Lloc_pl:
    cmp x26, x25
    b.hs Lloc_clean
    add x9, x26, x26, lsl #1
    add x27, x24, x9, lsl #3
    ldr x28, [x27, #OFF_JKV_VAL]
    cbz x28, Lloc_pnx
    ldr w9, [x28, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lloc_pnx
    stp xzr, xzr, [sp, #48]
    mov x0, x28
    adrp x1, Lcs_j_opts@PAGE
    add x1, x1, Lcs_j_opts@PAGEOFF
    bl _pm_json_obj_get
    cbz x0, Lloc_p_api
    adrp x1, Lcs_j_bURL@PAGE
    add x1, x1, Lcs_j_bURL@PAGEOFF
    add x2, sp, #48
    bl _pm_json_get_str
    cbnz w0, Lloc_p_mods
Lloc_p_api:
    mov x0, x28
    adrp x1, Lcs_j_api@PAGE
    add x1, x1, Lcs_j_api@PAGEOFF
    add x2, sp, #48
    bl _pm_json_get_str
    cbz w0, Lloc_pnx
Lloc_p_mods:
    mov w9, #2
    str w9, [sp, #64]
    stp xzr, xzr, [sp, #72]
    mov x0, x28
    adrp x1, Lcs_j_npm@PAGE
    add x1, x1, Lcs_j_npm@PAGEOFF
    add x2, sp, #72
    bl _pm_json_get_str
    cbz w0, Lloc_getm
    ldp x0, x1, [sp, #72]
    adrp x2, Lcs_anth@PAGE
    add x2, x2, Lcs_anth@PAGEOFF
    mov w3, #9
    bl _pm_neon_find_substr
    tbnz x0, #63, Lloc_getm
    mov w9, #1
    str w9, [sp, #64]
Lloc_getm:
    mov x0, x28
    adrp x1, Lcs_j_mods@PAGE
    add x1, x1, Lcs_j_mods@PAGEOFF
    bl _pm_json_obj_get
    cbz x0, Lloc_pnx
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lloc_pnx
    ldr x9, [x0, #OFF_JVAL_OBJ_ENTRIES]
    ldr x10, [x0, #OFF_JVAL_OBJ_COUNT]
    stp x9, x10, [sp, #88]
    str xzr, [sp, #104]
Lloc_ml:
    ldp x9, x10, [sp, #88]
    ldr x11, [sp, #104]
    cmp x11, x10
    b.hs Lloc_pnx
    add x12, x11, x11, lsl #1
    add x13, x9, x12, lsl #3
    str x13, [sp, #112]
    add x0, sp, #128
    mov w1, #SZ_PM_ME
    bl _pm_zero
    add x0, sp, #(128 + OFF_ME_PROV)
    ldp x1, x2, [x27, #OFF_JKV_KEY]
    mov w3, #48
    bl l_scpy_n
    ldr x13, [sp, #112]
    add x0, sp, #(128 + OFF_ME_ID)
    ldp x1, x2, [x13, #OFF_JKV_KEY]
    mov w3, #80
    bl l_scpy_n
    ldr x13, [sp, #112]
    add x0, sp, #(128 + OFF_ME_WIRE)
    ldp x1, x2, [x13, #OFF_JKV_KEY]
    mov w3, #80
    bl l_scpy_n
    add x0, sp, #(128 + OFF_ME_URL)
    ldp x1, x2, [sp, #48]
    mov w3, #160
    bl l_scpy_n
    add x0, sp, #(128 + OFF_ME_SRC)
    adrp x1, Lcs_src_oc@PAGE
    add x1, x1, Lcs_src_oc@PAGEOFF
    mov w2, #16
    bl l_scpy
    ldr w9, [sp, #64]
    str w9, [sp, #(128 + OFF_ME_KIND)]
    movz w9, #0x0d40
    movk w9, #0x0003, lsl #16
    str w9, [sp, #(128 + OFF_ME_CTXW)]
    mov w9, #PM_AUTH_OPENCODE_V
    strb w9, [sp, #(128 + OFF_ME_ASRC)]
    mov x0, x19
    add x1, sp, #128
    bl l_cat_upsert
    ldr x11, [sp, #104]
    add x11, x11, #1
    str x11, [sp, #104]
    b Lloc_ml
Lloc_pnx:
    add x26, x26, #1
    b Lloc_pl
Lloc_clean:
    add x0, sp, #16
    bl _pm_arena_destroy
    mov x0, x20
    bl _free
Lloc_ret:
    b _pm_ep_28

.p2align 2
l_load_opencode_slice:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #720
    mov x0, x20
    mov x1, x21
    mov x2, x22
    mov x23, x4
    mov x0, x22
    bl _strlen
    mov x3, x0
    mov x0, x20
    mov x1, x21
    mov x2, x22
    bl _pm_neon_find_substr
    tbnz x0, #63, Llos_ret
    mov x24, x0
    mov x0, x22
    bl _strlen
    add x24, x24, x0
    sub x24, x24, #1
    add x20, x20, x24
    sub x21, x21, x24
    mov x0, x20
    mov x1, x21
    bl l_json_obj_span
    cbz x0, Llos_ret
    mov x21, x0
    add x0, sp, #16
    movz x1, #0x10, lsl #16
    bl _pm_arena_init
    add x0, sp, #16
    mov x1, x20
    mov x2, x21
    mov x3, #0
    bl _pm_json_parse
    mov x25, x0
    cbz x25, Llos_clean
    stp xzr, xzr, [sp, #48]
    mov x0, x25
    adrp x1, Lcs_j_api@PAGE
    add x1, x1, Lcs_j_api@PAGEOFF
    add x2, sp, #48
    bl _pm_json_get_str
    mov x0, x25
    adrp x1, Lcs_j_mods@PAGE
    add x1, x1, Lcs_j_mods@PAGEOFF
    bl _pm_json_obj_get
    cbz x0, Llos_clean
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Llos_clean
    ldr x26, [x0, #OFF_JVAL_OBJ_ENTRIES]
    ldr x27, [x0, #OFF_JVAL_OBJ_COUNT]
    mov x28, #0
Llos_ml:
    cmp x28, x27
    b.hs Llos_clean
    add x9, x28, x28, lsl #1
    add x9, x26, x9, lsl #3
    ldr x10, [x9, #OFF_JKV_VAL]
    cbz x10, Llos_mnx
    ldr w11, [x10, #OFF_JVAL_TYPE]
    cmp w11, #5
    b.ne Llos_mnx
    stp x9, x10, [sp, #64]
    add x0, sp, #128
    mov w1, #SZ_PM_ME
    bl _pm_zero
    add x0, sp, #(128 + OFF_ME_PROV)
    mov x1, x23
    mov w2, #48
    bl l_scpy
    ldr x9, [sp, #64]
    add x0, sp, #(128 + OFF_ME_ID)
    ldp x1, x2, [x9, #OFF_JKV_KEY]
    mov w3, #80
    bl l_scpy_n
    ldr x9, [sp, #64]
    add x0, sp, #(128 + OFF_ME_WIRE)
    ldp x1, x2, [x9, #OFF_JKV_KEY]
    mov w3, #80
    bl l_scpy_n
    add x0, sp, #(128 + OFF_ME_URL)
    ldp x1, x2, [sp, #48]
    mov w3, #160
    bl l_scpy_n
    add x0, sp, #(128 + OFF_ME_ENVK)
    adrp x1, Lcs_env_oc@PAGE
    add x1, x1, Lcs_env_oc@PAGEOFF
    mov w2, #48
    bl l_scpy
    add x0, sp, #(128 + OFF_ME_SRC)
    adrp x1, Lcs_src_oc@PAGE
    add x1, x1, Lcs_src_oc@PAGEOFF
    mov w2, #16
    bl l_scpy
    mov w9, #2
    str w9, [sp, #(128 + OFF_ME_KIND)]
    movz w9, #0x0d40
    movk w9, #0x0003, lsl #16
    str w9, [sp, #(128 + OFF_ME_CTXW)]
    mov w9, #PM_AUTH_OPENCODE_V
    strb w9, [sp, #(128 + OFF_ME_ASRC)]
    ldr x10, [sp, #72]
    mov x0, x10
    adrp x1, Lcs_j_prov@PAGE
    add x1, x1, Lcs_j_prov@PAGEOFF
    bl _pm_json_obj_get
    cbz x0, Llos_lim
    str x0, [sp, #80]
    stp xzr, xzr, [sp, #88]
    adrp x1, Lcs_j_npm@PAGE
    add x1, x1, Lcs_j_npm@PAGEOFF
    add x2, sp, #88
    bl _pm_json_get_str
    cbz w0, Llos_mp_api
    ldp x0, x1, [sp, #88]
    adrp x2, Lcs_goog@PAGE
    add x2, x2, Lcs_goog@PAGEOFF
    mov w3, #6
    bl _pm_neon_find_substr
    tbz x0, #63, Llos_mnx
    ldp x0, x1, [sp, #88]
    adrp x2, Lcs_anth@PAGE
    add x2, x2, Lcs_anth@PAGEOFF
    mov w3, #9
    bl _pm_neon_find_substr
    tbnz x0, #63, Llos_mp_api
    mov w9, #1
    str w9, [sp, #(128 + OFF_ME_KIND)]
Llos_mp_api:
    ldr x0, [sp, #80]
    stp xzr, xzr, [sp, #88]
    adrp x1, Lcs_j_api@PAGE
    add x1, x1, Lcs_j_api@PAGEOFF
    add x2, sp, #88
    bl _pm_json_get_str
    cbz w0, Llos_lim
    add x0, sp, #(128 + OFF_ME_URL)
    ldp x1, x2, [sp, #88]
    mov w3, #160
    bl l_scpy_n
Llos_lim:
    ldr x10, [sp, #72]
    mov x0, x10
    adrp x1, Lcs_j_lim@PAGE
    add x1, x1, Lcs_j_lim@PAGEOFF
    bl _pm_json_obj_get
    cbz x0, Llos_up
    str x0, [sp, #80]
    adrp x1, Lcs_j_out@PAGE
    add x1, x1, Lcs_j_out@PAGEOFF
    add x2, sp, #104
    bl _pm_json_get_num
    cbz w0, Llos_lim_ctx
    ldr d0, [sp, #104]
    fcmp d0, #0.0
    b.eq Llos_mnx
Llos_lim_ctx:
    ldr x0, [sp, #80]
    adrp x1, Lcs_j_ctx@PAGE
    add x1, x1, Lcs_j_ctx@PAGEOFF
    add x2, sp, #104
    bl _pm_json_get_num
    cbz w0, Llos_up
    ldr d0, [sp, #104]
    fcvtzs x9, d0
    cmp x9, #1000
    b.lt Llos_up
    str w9, [sp, #(128 + OFF_ME_CTXW)]
Llos_up:
    mov x0, x19
    add x1, sp, #128
    bl l_cat_upsert
Llos_mnx:
    add x28, x28, #1
    b Llos_ml
Llos_clean:
    add x0, sp, #16
    bl _pm_arena_destroy
Llos_ret:
    b _pm_ep_28

.p2align 2
l_load_opencode:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #32
    mov x0, x19
    adrp x1, Lcs_oc_jc@PAGE
    add x1, x1, Lcs_oc_jc@PAGEOFF
    bl l_load_opencode_cfg
    mov x0, x19
    adrp x1, Lcs_oc_j@PAGE
    add x1, x1, Lcs_oc_j@PAGEOFF
    bl l_load_opencode_cfg
    mov x0, x19
    adrp x1, Lcs_oc_hj@PAGE
    add x1, x1, Lcs_oc_hj@PAGEOFF
    bl l_load_opencode_cfg
    adrp x0, Lcs_oc_cache@PAGE
    add x0, x0, Lcs_oc_cache@PAGEOFF
    add x1, sp, #0
    bl l_read_home_file
    cbz x0, Llo_done
    mov x20, x0
    ldr x21, [sp, #0]
    mov x0, x19
    mov x1, x20
    mov x2, x21
    adrp x3, Lcs_sl_oc@PAGE
    add x3, x3, Lcs_sl_oc@PAGEOFF
    adrp x4, Lcs_p_oc@PAGE
    add x4, x4, Lcs_p_oc@PAGEOFF
    bl l_load_opencode_slice
    mov x0, x19
    mov x1, x20
    mov x2, x21
    adrp x3, Lcs_sl_ocgo@PAGE
    add x3, x3, Lcs_sl_ocgo@PAGEOFF
    adrp x4, Lcs_p_ocgo@PAGE
    add x4, x4, Lcs_p_ocgo@PAGEOFF
    bl l_load_opencode_slice
    mov x0, x20
    bl _free
Llo_done:
    b _pm_ep_22

.p2align 2
l_load_pi_models:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #1280
    add x0, sp, #768
    mov w1, #480
    bl _pm_auth_agent_dir
    cbz w0, Llpm_ret
    mov x20, x0
    add x0, sp, #768
    add x0, x0, x20
    adrp x1, Lcs_pi_mods_rel@PAGE
    add x1, x1, Lcs_pi_mods_rel@PAGEOFF
    mov w2, #32
    bl l_scpy
    add x0, sp, #768
    add x1, sp, #0
    bl l_read_home_file
    cbz x0, Llpm_ret
    mov x20, x0
    ldr x21, [sp, #0]
    add x0, sp, #16
    movz x1, #0x4, lsl #16
    bl _pm_arena_init
    add x0, sp, #16
    mov x1, x20
    mov x2, x21
    mov x3, #0
    bl _pm_json_parse
    mov x22, x0
    cbz x22, Llpm_clean
    ldr w9, [x22, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Llpm_clean
    mov x0, x22
    adrp x1, Lcs_j_provs@PAGE
    add x1, x1, Lcs_j_provs@PAGEOFF
    bl _pm_json_obj_get
    mov x23, x0
    cbz x23, Llpm_clean
    ldr w9, [x23, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Llpm_clean
    ldr x24, [x23, #OFF_JVAL_OBJ_ENTRIES]
    ldr x25, [x23, #OFF_JVAL_OBJ_COUNT]
    mov x26, #0
Llpm_pl:
    cmp x26, x25
    b.hs Llpm_clean
    add x9, x26, x26, lsl #1
    add x27, x24, x9, lsl #3
    ldr x28, [x27, #OFF_JKV_VAL]
    cbz x28, Llpm_pnx
    ldr w9, [x28, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Llpm_pnx
    stp xzr, xzr, [sp, #48]
    mov x0, x28
    adrp x1, Lcs_j_bUrl@PAGE
    add x1, x1, Lcs_j_bUrl@PAGEOFF
    add x2, sp, #48
    bl _pm_json_get_str
    cbz w0, Llpm_pnx
    mov w9, #2
    str w9, [sp, #64]
    stp xzr, xzr, [sp, #72]
    mov x0, x28
    adrp x1, Lcs_j_api@PAGE
    add x1, x1, Lcs_j_api@PAGEOFF
    add x2, sp, #72
    bl _pm_json_get_str
    cbz w0, Llpm_ek
    ldp x0, x1, [sp, #72]
    adrp x2, Lcs_anth@PAGE
    add x2, x2, Lcs_anth@PAGEOFF
    mov w3, #9
    bl _pm_neon_find_substr
    tbnz x0, #63, Llpm_ek
    mov w9, #1
    str w9, [sp, #64]
Llpm_ek:
    stp xzr, xzr, [sp, #72]
    mov x0, x28
    adrp x1, Lcs_j_akey@PAGE
    add x1, x1, Lcs_j_akey@PAGEOFF
    add x2, sp, #72
    bl _pm_json_get_str
    cbz w0, Llpm_ms
    ldp x0, x1, [sp, #72]
    bl l_is_env_name
    cbnz w0, Llpm_ms
    stp xzr, xzr, [sp, #72]
Llpm_ms:
    mov x0, x28
    adrp x1, Lcs_j_mods@PAGE
    add x1, x1, Lcs_j_mods@PAGEOFF
    bl _pm_json_obj_get
    cbz x0, Llpm_pnx
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #4
    b.ne Llpm_pnx
    ldr x9, [x0, #OFF_JVAL_ARR_ITEMS]
    ldr x10, [x0, #OFF_JVAL_ARR_COUNT]
    stp x9, x10, [sp, #88]
    str xzr, [sp, #104]
Llpm_ml:
    ldp x9, x10, [sp, #88]
    ldr x11, [sp, #104]
    cmp x11, x10
    b.hs Llpm_pnx
    ldr x12, [x9, x11, lsl #3]
    cbz x12, Llpm_mnx
    ldr w13, [x12, #OFF_JVAL_TYPE]
    cmp w13, #5
    b.ne Llpm_mnx
    str x12, [sp, #112]
    stp xzr, xzr, [sp, #128]
    mov x0, x12
    adrp x1, Lcs_j_id@PAGE
    add x1, x1, Lcs_j_id@PAGEOFF
    add x2, sp, #128
    bl _pm_json_get_str
    cbz w0, Llpm_mnx
    add x0, sp, #144
    mov w1, #SZ_PM_ME
    bl _pm_zero
    add x0, sp, #(144 + OFF_ME_PROV)
    ldp x1, x2, [x27, #OFF_JKV_KEY]
    mov w3, #48
    bl l_scpy_n
    add x0, sp, #(144 + OFF_ME_ID)
    ldp x1, x2, [sp, #128]
    mov w3, #80
    bl l_scpy_n
    add x0, sp, #(144 + OFF_ME_WIRE)
    ldp x1, x2, [sp, #128]
    mov w3, #80
    bl l_scpy_n
    add x0, sp, #(144 + OFF_ME_URL)
    ldp x1, x2, [sp, #48]
    mov w3, #160
    bl l_scpy_n
    ldp x1, x2, [sp, #72]
    cbz x1, Llpm_noek
    add x0, sp, #(144 + OFF_ME_ENVK)
    mov w3, #48
    bl l_scpy_n
Llpm_noek:
    add x0, sp, #(144 + OFF_ME_SRC)
    adrp x1, Lcs_src_pi@PAGE
    add x1, x1, Lcs_src_pi@PAGEOFF
    mov w2, #16
    bl l_scpy
    ldr w9, [sp, #64]
    str w9, [sp, #(144 + OFF_ME_KIND)]
    movz w9, #0x0d40
    movk w9, #0x0003, lsl #16
    str w9, [sp, #(144 + OFF_ME_CTXW)]
    mov w9, #PM_AUTH_PI_MODELS_V
    strb w9, [sp, #(144 + OFF_ME_ASRC)]
    ldr x0, [sp, #112]
    adrp x1, Lcs_j_ctxw@PAGE
    add x1, x1, Lcs_j_ctxw@PAGEOFF
    add x2, sp, #120
    bl _pm_json_get_num
    cbz w0, Llpm_up
    ldr d0, [sp, #120]
    fcvtzs x9, d0
    cmp x9, #1000
    b.lt Llpm_up
    str w9, [sp, #(144 + OFF_ME_CTXW)]
Llpm_up:
    mov x0, x19
    add x1, sp, #144
    bl l_cat_upsert
Llpm_mnx:
    ldr x11, [sp, #104]
    add x11, x11, #1
    str x11, [sp, #104]
    b Llpm_ml
Llpm_pnx:
    add x26, x26, #1
    b Llpm_pl
Llpm_clean:
    add x0, sp, #16
    bl _pm_arena_destroy
    mov x0, x20
    mov x1, x21
    bl _pm_zero
    mov x0, x20
    bl _free
Llpm_ret:
    b _pm_ep_28

.globl _pm_catalog_init
.p2align 2
_pm_catalog_init:
    mov x9, x30
    bl _pm_pro_20m
    mov x1, #SZ_PM_CAT
    bl _pm_zero
    mov x0, x19
    bl l_load_builtins
    mov x0, x19
    bl l_load_grok_toml
    mov x0, x19
    bl l_load_opencode
    mov x0, x19
    bl l_load_pi_models
    b _pm_ep_20

.globl _pm_catalog_free
.p2align 2
_pm_catalog_free:
    mov x9, x30
    bl _pm_pro_20m
    ldr x0, [x19, #OFF_CAT_ENT]
    cbz x0, Lcf_z
    bl _free
Lcf_z:
    mov x0, x19
    mov x1, #SZ_PM_CAT
    bl _pm_zero
    b _pm_ep_20

.globl _pm_catalog_global
.p2align 2
_pm_catalog_global:
    mov x9, x30
    bl _pm_pro_20
    adrp x19, Lg_cat_init@PAGE
    add x19, x19, Lg_cat_init@PAGEOFF
    ldr w9, [x19]
    cbnz w9, Lcg_ret
    mov w9, #1
    str w9, [x19]
    adrp x0, Lg_cat@PAGE
    add x0, x0, Lg_cat@PAGEOFF
    bl _pm_catalog_init
Lcg_ret:
    adrp x0, Lg_cat@PAGE
    add x0, x0, Lg_cat@PAGEOFF
    b _pm_ep_20

.globl _pm_catalog_reset_global
.p2align 2
_pm_catalog_reset_global:
    mov x9, x30
    bl _pm_pro_20
    adrp x19, Lg_cat_init@PAGE
    add x19, x19, Lg_cat_init@PAGEOFF
    ldr w9, [x19]
    cbz w9, Lcrg_done
    str wzr, [x19]
    adrp x0, Lg_cat@PAGE
    add x0, x0, Lg_cat@PAGEOFF
    bl _pm_catalog_free
Lcrg_done:
    b _pm_ep_20

.p2align 2
l_prov_matches:
    mov x9, x30
    bl _pm_pro_22m
    cbz x20, Lpm_yes
    ldrb w9, [x20]
    cbz w9, Lpm_yes
    add x0, x19, #OFF_ME_PROV
    mov x1, x20
    bl _strcasecmp
    cbz w0, Lpm_yes
    add x0, x19, #OFF_ME_SRC
    mov x1, x20
    bl _strcasecmp
    cbz w0, Lpm_yes
    mov x0, x20
    adrp x1, Lcs_src_grok@PAGE
    add x1, x1, Lcs_src_grok@PAGEOFF
    bl _strcasecmp
    cbnz w0, Lpm_no
    add x0, x19, #OFF_ME_PROV
    adrp x1, Lcs_p_xai@PAGE
    add x1, x1, Lcs_p_xai@PAGEOFF
    bl _strcasecmp
    cbz w0, Lpm_yes
Lpm_no:
    mov w0, #0
    b _pm_ep_22
Lpm_yes:
    mov w0, #1
    b _pm_ep_22

.globl _pm_catalog_find
.p2align 2
_pm_catalog_find:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #144
    cbz x19, Lcfi_null
    ldr x22, [x19, #OFF_CAT_ENT]
    ldr x23, [x19, #OFF_CAT_CNT]
    cbz x23, Lcfi_null
    mov x24, x20
    mov x25, x21
    cbz x25, Lcfi_loop_init
    mov x0, x25
    mov w1, #0x2f
    bl _strchr
    cbz x0, Lcfi_loop_init
    sub x9, x0, x25
    cbz x9, Lcfi_loop_init
    cmp x9, #47
    b.hi Lcfi_loop_init
    str x0, [sp, #128]
    add x0, sp, #0
    mov x1, x25
    mov x2, x9
    mov w3, #48
    bl l_scpy_n
    ldr x9, [sp, #128]
    add x26, x9, #1
    mov x27, #0
Lcfi_spl:
    cmp x27, x23
    b.hs Lcfi_loop_init
    mov w9, #SZ_PM_ME
    madd x28, x27, x9, x22
    add x0, x28, #OFF_ME_PROV
    add x1, sp, #0
    bl _strcasecmp
    cbnz w0, Lcfi_sp_nx
    add x0, x28, #OFF_ME_ID
    mov x1, x26
    bl _strcasecmp
    cbz w0, Lcfi_hit28
    add x0, x28, #OFF_ME_WIRE
    mov x1, x26
    bl _strcasecmp
    cbz w0, Lcfi_hit28
Lcfi_sp_nx:
    add x27, x27, #1
    b Lcfi_spl
Lcfi_loop_init:
    mov x26, #0
    mov w19, #0
    mov x27, #0
Lcfi_l1:
    cmp x27, x23
    b.hs Lcfi_chk_fb
    mov w9, #SZ_PM_ME
    madd x28, x27, x9, x22
    mov x0, x28
    mov x1, x24
    bl l_prov_matches
    cbz w0, Lcfi_l1_nx
    cbz x25, Lcfi_nomod
    ldrb w9, [x25]
    cbz w9, Lcfi_nomod
    add x0, x28, #OFF_ME_ID
    mov x1, x25
    bl _strcasecmp
    cbz w0, Lcfi_id_hit
    add x0, x28, #OFF_ME_WIRE
    mov x1, x25
    bl _strcasecmp
    cbnz w0, Lcfi_l1_nx
    mov w20, #1
    b Lcfi_score
Lcfi_id_hit:
    mov w20, #3
Lcfi_score:
    add x0, x28, #OFF_ME_SRC
    adrp x1, Lcs_src_bi@PAGE
    add x1, x1, Lcs_src_bi@PAGEOFF
    bl _strcmp
    cmp w0, #0
    cinc w20, w20, ne
    cmp w20, w19
    b.ls Lcfi_l1_nx
    mov w19, w20
    mov x26, x28
    b Lcfi_l1_nx
Lcfi_nomod:
    cbz x24, Lcfi_l1_nx
    ldrb w9, [x24]
    cbz w9, Lcfi_l1_nx
    ldrb w9, [x28, #OFF_ME_DEF]
    cbnz w9, Lcfi_hit28
    cbnz x26, Lcfi_l1_nx
    mov x26, x28
Lcfi_l1_nx:
    add x27, x27, #1
    b Lcfi_l1
Lcfi_chk_fb:
    mov x0, x26
    b _pm_ep_28
Lcfi_hit28:
    mov x0, x28
    b _pm_ep_28
Lcfi_null:
    mov x0, #0
    b _pm_ep_28

.globl _pm_catalog_apply_cfg
.p2align 2
_pm_catalog_apply_cfg:
    mov x9, x30
    bl _pm_pro_24m
    cbz x20, Lcac_no
    ldr x21, [x20, #OFF_PCFG_PNAME]
    ldr x22, [x20, #OFF_PCFG_MODEL]
    cbz x21, Lcac_lookup
    mov x0, x21
    adrp x1, Lcs_anth@PAGE
    add x1, x1, Lcs_anth@PAGEOFF
    bl _strcasecmp
    cbnz w0, Lcac_chk_oai
    mov w9, #1
    str w9, [x20, #OFF_PCFG_KIND]
    b Lcac_lookup
Lcac_chk_oai:
    mov x0, x21
    adrp x1, Lcs_oai@PAGE
    add x1, x1, Lcs_oai@PAGEOFF
    bl _strcasecmp
    cbnz w0, Lcac_lookup
    mov w9, #2
    str w9, [x20, #OFF_PCFG_KIND]
Lcac_lookup:
    cbnz x21, Lcac_do_find
    cbz x22, Lcac_no
Lcac_do_find:
    mov x0, x19
    mov x1, x21
    mov x2, x22
    bl _pm_catalog_find
    mov x23, x0
    cbz x23, Lcac_no
    ldr w9, [x20, #OFF_PCFG_KIND]
    cbnz w9, Lcac_url
    ldr w9, [x23, #OFF_ME_KIND]
    str w9, [x20, #OFF_PCFG_KIND]
Lcac_url:
    ldr x9, [x20, #OFF_PCFG_URL]
    cbnz x9, Lcac_mod
    add x9, x23, #OFF_ME_URL
    str x9, [x20, #OFF_PCFG_URL]
Lcac_mod:
    add x9, x23, #OFF_ME_WIRE
    str x9, [x20, #OFF_PCFG_MODEL]
    add x9, x23, #OFF_ME_PROV
    str x9, [x20, #OFF_PCFG_PNAME]
    ldr x9, [x20, #OFF_PCFG_KEYENV]
    cbnz x9, Lcac_acmd
    ldrb w10, [x23, #OFF_ME_ENVK]
    cbz w10, Lcac_acmd
    add x9, x23, #OFF_ME_ENVK
    str x9, [x20, #OFF_PCFG_KEYENV]
Lcac_acmd:
    ldrb w10, [x23, #OFF_ME_ACMD]
    cbz w10, Lcac_ctx
    add x9, x23, #OFF_ME_ACMD
    str x9, [x20, #OFF_PCFG_ACMD]
Lcac_ctx:
    ldr w9, [x23, #OFF_ME_CTXW]
    str w9, [x20, #OFF_PCFG_CTXW]
    ldrb w9, [x23, #OFF_ME_ASRC]
    strb w9, [x20, #OFF_PCFG_ASRC]
    ldrb w9, [x20, #OFF_PCFG_AFLAGS]
    and w9, w9, #PM_AFLAG_CLI_ENV_V
    ldrb w10, [x23, #OFF_ME_PFLAGS]
    orr w9, w9, w10
    strb w9, [x20, #OFF_PCFG_AFLAGS]
    mov w0, #1
    b _pm_ep_24
Lcac_no:
    mov w0, #0
    b _pm_ep_24

.p2align 2
l_run_auth_cmd:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #128
    cbz x19, Lrac_0
    ldrb w9, [x19]
    cbz w9, Lrac_0
    add x0, sp, #0
    bl _pipe
    cbnz w0, Lrac_0
    add x0, sp, #16
    bl _posix_spawn_file_actions_init
    add x0, sp, #16
    ldr w1, [sp, #0]
    bl _posix_spawn_file_actions_addclose
    add x0, sp, #16
    ldr w1, [sp, #4]
    mov w2, #1
    bl _posix_spawn_file_actions_adddup2
    add x0, sp, #16
    ldr w1, [sp, #4]
    bl _posix_spawn_file_actions_addclose
    stp x19, xzr, [sp, #32]
    adrp x9, _environ@GOTPAGE
    ldr x9, [x9, _environ@GOTPAGEOFF]
    ldr x5, [x9]
    add x0, sp, #48
    mov x1, x19
    add x2, sp, #16
    mov x3, #0
    add x4, sp, #32
    bl _posix_spawn
    mov w23, w0
    add x0, sp, #16
    bl _posix_spawn_file_actions_destroy
    ldr w0, [sp, #4]
    bl _close
    cbnz w23, Lrac_cl0
    mov x24, #0
    sub x25, x21, #1
    mov w26, #0
Lrac_rd:
    cmp x24, x25
    b.hs Lrac_ovf_chk
    ldr w0, [sp, #0]
    add x1, x20, x24
    sub x2, x25, x24
    bl _read
    cmp x0, #0
    b.le Lrac_wait
    add x24, x24, x0
    b Lrac_rd
Lrac_ovf_chk:
    ldr w0, [sp, #0]
    add x1, sp, #56
    mov x2, #1
    bl _read
    cmp x0, #0
    b.le Lrac_wait
    ldrb w10, [sp, #56]
    cmp w10, #0x0a
    b.eq Lrac_ovf_chk
    cmp w10, #0x0d
    b.eq Lrac_ovf_chk
    cmp w10, #0x20
    b.eq Lrac_ovf_chk
    mov w26, #1
Lrac_wait:
    ldr w0, [sp, #0]
    bl _close
    ldr w0, [sp, #48]
    add x1, sp, #52
    mov w2, #0
    bl _waitpid
    cbnz w26, Lrac_ovf
Lrac_tr:
    cbz x24, Lrac_term
    sub x9, x24, #1
    ldrb w10, [x20, x9]
    cmp w10, #0x0a
    b.eq Lrac_tr1
    cmp w10, #0x0d
    b.eq Lrac_tr1
    cmp w10, #0x20
    b.ne Lrac_term
Lrac_tr1:
    mov x24, x9
    b Lrac_tr
Lrac_term:
    strb wzr, [x20, x24]
    mov w0, w24
    b _pm_ep_26
Lrac_ovf:
    mov x0, x20
    mov x1, x21
    bl _pm_zero
    mov w0, #-1
    b _pm_ep_26
Lrac_cl0:
    ldr w0, [sp, #0]
    bl _close
Lrac_0:
    mov w0, #0
    b _pm_ep_26

.p2align 2
l_resolve_grok_toml_key:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #400
    adrp x0, Lcs_grok_toml@PAGE
    add x0, x0, Lcs_grok_toml@PAGEOFF
    add x1, sp, #0
    bl l_read_home_file
    cbz x0, Lrgtk_0
    mov x22, x0
    ldr x23, [sp, #0]
    ldr x24, [x19, #OFF_PCFG_PNAME]
    ldr x25, [x19, #OFF_PCFG_MODEL]
    mov w26, #0
    mov x27, #0
    strb wzr, [x20]
Lrgtk_l:
    cmp x27, x23
    b.hs Lrgtk_done
    add x28, x22, x27
    mov x9, x28
Lrgtk_eol:
    cmp x27, x23
    b.hs Lrgtk_ln
    ldrb w10, [x22, x27]
    add x27, x27, #1
    cmp w10, #0x0a
    b.eq Lrgtk_ln
    add x9, x22, x27
    b Lrgtk_eol
Lrgtk_ln:
    str x9, [sp, #8]
    mov x0, x28
    mov x1, x9
    add x2, sp, #16
    mov w3, #128
    bl l_toml_sec_name
    cbz w0, Lrgtk_kv
    mov w26, #0
    cmp w0, #2
    b.eq Lrgtk_l
    cbz x24, Lrgtk_chk_m
    add x0, sp, #16
    adrp x1, Lcs_sec_mprov@PAGE
    add x1, x1, Lcs_sec_mprov@PAGEOFF
    mov w2, #16
    bl _strncmp
    cbnz w0, Lrgtk_chk_m
    add x0, sp, #32
    bl l_strip_quotes_cstr
    add x0, sp, #32
    mov x1, x24
    bl _strcasecmp
    cbnz w0, Lrgtk_l
    mov w26, #1
    b Lrgtk_l
Lrgtk_chk_m:
    cbz x25, Lrgtk_l
    add x0, sp, #16
    adrp x1, Lcs_sec_mod@PAGE
    add x1, x1, Lcs_sec_mod@PAGEOFF
    mov w2, #6
    bl _strncmp
    cbnz w0, Lrgtk_l
    add x0, sp, #22
    bl l_strip_quotes_cstr
    add x0, sp, #22
    mov x1, x25
    bl _strcasecmp
    cbnz w0, Lrgtk_l
    mov w26, #2
    b Lrgtk_l
Lrgtk_kv:
    cbz w26, Lrgtk_l
    mov x0, x28
    ldr x1, [sp, #8]
    add x2, sp, #144
    add x3, sp, #192
    mov w4, #192
    bl l_toml_parse_kv
    cbz w0, Lrgtk_l
    add x0, sp, #144
    adrp x1, Lcs_k_apik@PAGE
    add x1, x1, Lcs_k_apik@PAGEOFF
    bl _strcmp
    cbnz w0, Lrgtk_l
    add x0, sp, #192
    bl _strlen
    cmp x0, x21
    b.hs Lrgtk_ovf
    mov x0, x20
    add x1, sp, #192
    mov x2, x21
    bl l_scpy
    cmp w26, #2
    b.eq Lrgtk_done
    b Lrgtk_l
Lrgtk_ovf:
    add x0, sp, #192
    mov w1, #192
    bl _pm_zero
    mov x0, x22
    mov x1, x23
    bl _pm_zero
    mov x0, x22
    bl _free
    mov x0, x20
    mov x1, x21
    bl _pm_zero
    mov w0, #-1
    b _pm_ep_28
Lrgtk_done:
    add x0, sp, #192
    mov w1, #192
    bl _pm_zero
    mov x0, x22
    mov x1, x23
    bl _pm_zero
    mov x0, x22
    bl _free
    mov x0, x20
    bl _strlen
    b _pm_ep_28
Lrgtk_0:
    mov w0, #0
    b _pm_ep_28

.globl _pm_catalog_resolve_key
.p2align 2
_pm_catalog_resolve_key:
    mov x3, #0
    b _pm_catalog_resolve_key_sig

.globl _pm_catalog_resolve_key_sig
.p2align 2
_pm_catalog_resolve_key_sig:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #1648
    str x22, [sp, #608]
    cbz x20, Lrk_0
    cbz x21, Lrk_0
    strb wzr, [x20]
    cbz x19, Lrk_0
    ldrb w9, [x19, #OFF_PCFG_AFLAGS]
    tst w9, #PM_AFLAG_CLI_ENV_V
    b.eq Lrk_chk_authjson
    ldr x22, [x19, #OFF_PCFG_KEYENV]
    cbz x22, Lrk_chk_authjson
    ldrb w9, [x22]
    cbz w9, Lrk_chk_authjson
    mov x0, x22
    bl _getenv
    cbz x0, Lrk_chk_authjson
    ldrb w9, [x0]
    cbnz w9, Lrk_copy_ret
Lrk_chk_authjson:
    adrp x0, Lcs_env_only@PAGE
    add x0, x0, Lcs_env_only@PAGEOFF
    bl _getenv
    cbz x0, Lrk_do_aj
    ldrb w9, [x0]
    cbnz w9, Lrk_env_step
Lrk_do_aj:
    ldr x22, [x19, #OFF_PCFG_PNAME]
    cbnz x22, Lrk_aj_havep
    ldr w9, [x19, #OFF_PCFG_KIND]
    cmp w9, #1
    b.ne Lrk_aj_k2
    adrp x22, Lcs_anth@PAGE
    add x22, x22, Lcs_anth@PAGEOFF
    b Lrk_aj_havep
Lrk_aj_k2:
    cmp w9, #2
    b.ne Lrk_env_step
    adrp x22, Lcs_oai@PAGE
    add x22, x22, Lcs_oai@PAGEOFF
Lrk_aj_havep:
    ldrb w9, [x22]
    cbz w9, Lrk_env_step
    mov x0, #1
    mov x1, #SZ_PM_AUTH_CRED
    bl _calloc
    mov x24, x0
    cbz x24, Lrk_env_step
    mov x0, x22
    mov x1, x24
    bl _pm_auth_read
    cmp w0, #1
    b.ne Lrk_aj_miss
    ldr w9, [x24, #OFF_AC_TYPE]
    cmp w9, #2
    b.eq Lrk_aj_oauth
    ldrb w9, [x24, #OFF_AC_KEY]
    cbz w9, Lrk_aj_empty
    add x0, x24, #OFF_AC_KEY
    mov x1, x24
    mov x2, x20
    mov x3, x21
    bl _pm_auth_resolve_value
    mov w25, w0
    mov x0, x24
    bl _pm_auth_zero_cred
    mov x0, x24
    bl _free
    mov w0, w25
    b _pm_ep_26
Lrk_aj_oauth:
    mov w9, #OFF_AC_REFRESH
    ldrb w9, [x24, x9]
    cbz w9, Lrk_aj_oa_use
    ldr x25, [x24, #OFF_AC_EXPIRES]
    cmp x25, #0
    b.le Lrk_aj_oa_use
    bl _pm_now_ms
    movz w9, #0x93e0
    movk w9, #0x0004, lsl #16
    add x0, x0, x9
    cmp x0, x25
    b.lt Lrk_aj_oa_use
    add x0, sp, #624
    mov w1, #512
    bl _pm_auth_path
    cmp w0, #0
    b.le Lrk_aj_empty
    add x0, sp, #624
    add x1, sp, #1136
    mov w2, #512
    mov w3, #5000
    bl _pm_auth_lock
    cbnz w0, Lrk_aj_empty
    mov x0, x22
    mov x1, x24
    bl _pm_auth_read
    cmp w0, #1
    b.ne Lrk_aj_oa_ul_emp
    ldr w9, [x24, #OFF_AC_TYPE]
    cmp w9, #2
    b.ne Lrk_aj_oa_ul_emp
    ldr x25, [x24, #OFF_AC_EXPIRES]
    cmp x25, #0
    b.le Lrk_aj_oa_ul
    bl _pm_now_ms
    movz w9, #0x93e0
    movk w9, #0x0004, lsl #16
    add x0, x0, x9
    cmp x0, x25
    b.lt Lrk_aj_oa_ul
    mov x0, x22
    mov x1, x24
    ldr x2, [sp, #608]
    bl _pm_oauth_refresh_sig
    cbnz w0, Lrk_aj_oa_ul_emp
    mov x0, x22
    mov x1, x24
    bl _pm_auth_write_locked
Lrk_aj_oa_ul:
    add x0, sp, #1136
    bl _pm_auth_unlock
    b Lrk_aj_oa_use
Lrk_aj_oa_ul_emp:
    add x0, sp, #1136
    bl _pm_auth_unlock
    b Lrk_aj_empty
Lrk_aj_oa_use:
    add x0, x24, #OFF_AC_KEY
    bl _strlen
    cmp x0, x21
    b.hs Lrk_aj_ovf
    mov x0, x20
    add x1, x24, #OFF_AC_KEY
    mov x2, x21
    bl l_scpy
    mov x0, x24
    bl _pm_auth_zero_cred
    mov x0, x24
    bl _free
    mov x0, x20
    bl _strlen
    b _pm_ep_26
Lrk_aj_ovf:
    mov x0, x24
    bl _pm_auth_zero_cred
    mov x0, x24
    bl _free
    mov x0, x20
    mov x1, x21
    bl _pm_zero
    mov w0, #-1
    b _pm_ep_26
Lrk_aj_empty:
    mov x0, x24
    bl _pm_auth_zero_cred
    mov x0, x24
    bl _free
    b Lrk_0
Lrk_aj_miss:
    mov x0, x24
    bl _pm_auth_zero_cred
    mov x0, x24
    bl _free
Lrk_env_step:
    ldr x22, [x19, #OFF_PCFG_KEYENV]
    cbz x22, Lrk_std_env
    ldrb w9, [x22]
    cbz w9, Lrk_std_env
    mov x0, x22
    adrp x1, Lcs_env_anth@PAGE
    add x1, x1, Lcs_env_anth@PAGEOFF
    bl _strcmp
    cbnz w0, Lrk_env_direct
    adrp x0, Lcs_env_atoken@PAGE
    add x0, x0, Lcs_env_atoken@PAGEOFF
    bl _getenv
    cbz x0, Lrk_anth_oa
    ldrb w9, [x0]
    cbz w9, Lrk_anth_oa
    ldrb w9, [x19, #OFF_PCFG_AFLAGS]
    orr w9, w9, #PM_AFLAG_BEARER_V
    strb w9, [x19, #OFF_PCFG_AFLAGS]
    b Lrk_copy_ret
Lrk_anth_oa:
    adrp x0, Lcs_env_aoauth@PAGE
    add x0, x0, Lcs_env_aoauth@PAGEOFF
    bl _getenv
    cbz x0, Lrk_env_direct
    ldrb w9, [x0]
    cbnz w9, Lrk_copy_ret
Lrk_env_direct:
    mov x0, x22
    bl _getenv
    cbz x0, Lrk_chk_eo
    ldrb w9, [x0]
    cbz w9, Lrk_chk_eo
    b Lrk_copy_ret
Lrk_std_env:
    ldrb w9, [x19, #OFF_PCFG_ASRC]
    cbnz w9, Lrk_chk_eo
    ldr x22, [x19, #OFF_PCFG_PNAME]
    cbz x22, Lrk_std_noname
    ldrb w9, [x22]
    cbz w9, Lrk_std_noname
    mov x0, x22
    adrp x1, Lcs_anth@PAGE
    add x1, x1, Lcs_anth@PAGEOFF
    bl _strcasecmp
    cbz w0, Lrk_std_anth
    mov x0, x22
    adrp x1, Lcs_oai@PAGE
    add x1, x1, Lcs_oai@PAGEOFF
    bl _strcasecmp
    cbz w0, Lrk_std_oai
    b Lrk_chk_eo
Lrk_std_noname:
    ldr w9, [x19, #OFF_PCFG_KIND]
    cmp w9, #1
    b.eq Lrk_std_anth
    cmp w9, #2
    ccmp w9, #3, #4, ne
    b.eq Lrk_std_oai
    b Lrk_chk_eo
Lrk_std_anth:
    adrp x0, Lcs_env_atoken@PAGE
    add x0, x0, Lcs_env_atoken@PAGEOFF
    bl _getenv
    cbz x0, Lrk_std_aoa
    ldrb w9, [x0]
    cbz w9, Lrk_std_aoa
    ldrb w9, [x19, #OFF_PCFG_AFLAGS]
    orr w9, w9, #PM_AFLAG_BEARER_V
    strb w9, [x19, #OFF_PCFG_AFLAGS]
    b Lrk_copy_ret
Lrk_std_aoa:
    adrp x0, Lcs_env_aoauth@PAGE
    add x0, x0, Lcs_env_aoauth@PAGEOFF
    bl _getenv
    cbz x0, Lrk_std_akey
    ldrb w9, [x0]
    cbnz w9, Lrk_copy_ret
Lrk_std_akey:
    adrp x0, Lcs_env_anth@PAGE
    add x0, x0, Lcs_env_anth@PAGEOFF
    b Lrk_std_get
Lrk_std_oai:
    adrp x0, Lcs_env_oai@PAGE
    add x0, x0, Lcs_env_oai@PAGEOFF
Lrk_std_get:
    bl _getenv
    cbz x0, Lrk_chk_eo
    ldrb w9, [x0]
    cbnz w9, Lrk_copy_ret
Lrk_chk_eo:
    adrp x0, Lcs_env_only@PAGE
    add x0, x0, Lcs_env_only@PAGEOFF
    bl _getenv
    cbz x0, Lrk_fb
    ldrb w9, [x0]
    cbnz w9, Lrk_0
Lrk_fb:
    ldrb w23, [x19, #OFF_PCFG_ASRC]
    cmp w23, #PM_AUTH_GROK_CMD_V
    b.eq Lrk_cmd
    cmp w23, #PM_AUTH_OPENCODE_V
    b.eq Lrk_oc
    cmp w23, #PM_AUTH_GROK_TOML_V
    b.eq Lrk_grok
    cmp w23, #PM_AUTH_PI_MODELS_V
    b.eq Lrk_pi
    b Lrk_0
Lrk_cmd:
    ldr x0, [x19, #OFF_PCFG_ACMD]
    mov x1, x20
    mov x2, x21
    bl l_run_auth_cmd
    b _pm_ep_26
Lrk_grok:
    mov x0, x19
    mov x1, x20
    mov x2, x21
    bl l_resolve_grok_toml_key
    b _pm_ep_26
Lrk_oc:
    adrp x0, Lcs_oc_auth@PAGE
    add x0, x0, Lcs_oc_auth@PAGEOFF
    add x1, sp, #0
    bl l_read_home_file
    cbz x0, Lrk_0
    mov x24, x0
    ldr x25, [sp, #0]
    add x0, sp, #16
    movz x1, #0x2, lsl #16
    bl _pm_arena_init
    add x0, sp, #16
    mov x1, x24
    mov x2, x25
    mov x3, #0
    bl _pm_json_parse
    cbz x0, Lrk_oc_cl
    ldr x1, [x19, #OFF_PCFG_PNAME]
    adrp x2, Lcs_p_oc@PAGE
    add x2, x2, Lcs_p_oc@PAGEOFF
    cmp x1, #0
    csel x1, x1, x2, ne
    bl _pm_json_obj_get
    cbz x0, Lrk_oc_cl
    stp xzr, xzr, [sp, #48]
    adrp x1, Lcs_j_key@PAGE
    add x1, x1, Lcs_j_key@PAGEOFF
    add x2, sp, #48
    bl _pm_json_get_str
    cbz w0, Lrk_oc_cl
    ldp x1, x2, [sp, #48]
    cmp x2, x21
    b.hs Lrk_oc_ovf
    mov x0, x20
    mov x3, x21
    bl l_scpy_n
Lrk_oc_cl:
    add x0, sp, #16
    bl _pm_arena_destroy
    mov x0, x24
    mov x1, x25
    bl _pm_zero
    mov x0, x24
    bl _free
    mov x0, x20
    bl _strlen
    b _pm_ep_26
Lrk_oc_ovf:
    add x0, sp, #16
    bl _pm_arena_destroy
    mov x0, x24
    mov x1, x25
    bl _pm_zero
    mov x0, x24
    bl _free
    mov x0, x20
    mov x1, x21
    bl _pm_zero
    mov w0, #-1
    b _pm_ep_26
Lrk_pi:
    add x0, sp, #112
    mov w1, #480
    bl _pm_auth_agent_dir
    cbz w0, Lrk_0
    mov x24, x0
    add x0, sp, #112
    add x0, x0, x24
    adrp x1, Lcs_pi_mods_rel@PAGE
    add x1, x1, Lcs_pi_mods_rel@PAGEOFF
    mov w2, #32
    bl l_scpy
    add x0, sp, #112
    add x1, sp, #0
    bl l_read_home_file
    cbz x0, Lrk_0
    mov x24, x0
    ldr x25, [sp, #0]
    add x0, sp, #16
    movz x1, #0x4, lsl #16
    bl _pm_arena_init
    add x0, sp, #16
    mov x1, x24
    mov x2, x25
    mov x3, #0
    bl _pm_json_parse
    cbz x0, Lrk_pi_cl
    adrp x1, Lcs_j_provs@PAGE
    add x1, x1, Lcs_j_provs@PAGEOFF
    bl _pm_json_obj_get
    cbz x0, Lrk_pi_cl
    ldr x1, [x19, #OFF_PCFG_PNAME]
    cbz x1, Lrk_pi_cl
    bl _pm_json_obj_get
    cbz x0, Lrk_pi_cl
    stp xzr, xzr, [sp, #48]
    adrp x1, Lcs_j_akey@PAGE
    add x1, x1, Lcs_j_akey@PAGEOFF
    add x2, sp, #48
    bl _pm_json_get_str
    cbz w0, Lrk_pi_cl
    ldp x1, x2, [sp, #48]
    cmp x2, x21
    b.hs Lrk_pi_ovf
    mov x0, x20
    mov x3, x21
    bl l_scpy_n
    ldp x0, x1, [sp, #48]
    bl l_is_env_name
    cbz w0, Lrk_pi_cl
    mov x0, x20
    bl _getenv
    cbz x0, Lrk_pi_cl
    ldrb w9, [x0]
    cbz w9, Lrk_pi_cl
    mov x22, x0
    bl _strlen
    cmp x0, x21
    b.hs Lrk_pi_ovf
    mov x1, x22
    mov x0, x20
    mov x2, x21
    bl l_scpy
Lrk_pi_cl:
    add x0, sp, #16
    bl _pm_arena_destroy
    mov x0, x24
    mov x1, x25
    bl _pm_zero
    mov x0, x24
    bl _free
    mov x0, x20
    bl _strlen
    b _pm_ep_26
Lrk_pi_ovf:
    add x0, sp, #16
    bl _pm_arena_destroy
    mov x0, x24
    mov x1, x25
    bl _pm_zero
    mov x0, x24
    bl _free
    mov x0, x20
    mov x1, x21
    bl _pm_zero
    mov w0, #-1
    b _pm_ep_26
Lrk_copy_ret:
    mov x24, x0
    bl _strlen
    cmp x0, x21
    b.hs Lrk_ovf
    mov x1, x24
    mov x0, x20
    mov x2, x21
    bl l_scpy
    mov x0, x20
    bl _strlen
    b _pm_ep_26
Lrk_ovf:
    mov x0, x20
    mov x1, x21
    bl _pm_zero
    mov w0, #-1
    b _pm_ep_26
Lrk_0:
    mov w0, #0
    b _pm_ep_26

.globl _pm_catalog_print_models
.p2align 2
_pm_catalog_print_models:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #64
    cbz x19, Lcpm_done
    ldr x21, [x19, #OFF_CAT_ENT]
    ldr x22, [x19, #OFF_CAT_CNT]
    mov x23, #0
Lcpm_l:
    cmp x23, x22
    b.hs Lcpm_done
    mov w9, #SZ_PM_ME
    madd x24, x23, x9, x21
    ldr w9, [x24, #OFF_ME_CTXW]
    movz w10, #0x4240
    movk w10, #0x000f, lsl #16
    cmp w9, w10
    b.hs Lcpm_m
    mov w10, #1000
    udiv w11, w9, w10
    str x11, [sp, #0]
    add x0, sp, #40
    mov w1, #20
    adrp x2, Lcs_ctx_k@PAGE
    add x2, x2, Lcs_ctx_k@PAGEOFF
    bl _snprintf
    b Lcpm_emit
Lcpm_m:
    movz w10, #0x86a0
    movk w10, #0x0001, lsl #16
    udiv w11, w9, w10
    mov w10, #10
    udiv w12, w11, w10
    msub w13, w12, w10, w11
    stp x12, x13, [sp, #0]
    add x0, sp, #40
    mov w1, #20
    adrp x2, Lcs_ctx_m@PAGE
    add x2, x2, Lcs_ctx_m@PAGEOFF
    bl _snprintf
Lcpm_emit:
    add x9, x24, #OFF_ME_PROV
    add x10, x24, #OFF_ME_ID
    add x11, sp, #40
    add x12, x24, #OFF_ME_SRC
    stp x9, x10, [sp, #0]
    stp x11, x12, [sp, #16]
    mov w0, w20
    adrp x1, Lcs_list_fmt@PAGE
    add x1, x1, Lcs_list_fmt@PAGEOFF
    bl _dprintf
    add x23, x23, #1
    b Lcpm_l
Lcpm_done:
    b _pm_ep_24

.section __TEXT,__const
.p2align 1
Lbi_tbl:
    .byte 1, 0
    .hword 200
    .asciz "anthropic"
    .asciz "claude-sonnet-4-20250514"
    .asciz "https://api.anthropic.com"
    .asciz "ANTHROPIC_API_KEY"
    .p2align 1
    .byte 2, 0
    .hword 128
    .asciz "openai"
    .asciz "gpt-4o"
    .asciz "https://api.openai.com/v1"
    .asciz "OPENAI_API_KEY"
    .p2align 1
    .byte 2, 1
    .hword 1000
    .asciz "opencode"
    .asciz "deepseek-v4.1-flash-ultra-fast"
    .asciz "https://opencode.ai/inference/openai/v1"
    .asciz "OPENCODE_API_KEY"
    .p2align 1
    .byte 2, 1
    .hword 1000
    .asciz "opencode"
    .asciz "deepseek-v4.1-flash-fast"
    .asciz "https://opencode.ai/inference/openai/v1"
    .asciz "OPENCODE_API_KEY"
    .p2align 1
    .byte 2, 1
    .hword 1000
    .asciz "opencode"
    .asciz "deepseek-v4.1-flash"
    .asciz "https://opencode.ai/inference/openai/v1"
    .asciz "OPENCODE_API_KEY"
    .p2align 1
    .byte 2, 1
    .hword 1000
    .asciz "opencode-go"
    .asciz "deepseek-v4.1-flash"
    .asciz "https://opencode.ai/inference/go/openai/v1"
    .asciz "OPENCODE_API_KEY"
    .p2align 1
    .byte 2, 1
    .hword 1000
    .asciz "opencode-go"
    .asciz "deepseek-v4.1-flash-fast"
    .asciz "https://opencode.ai/inference/go/openai/v1"
    .asciz "OPENCODE_API_KEY"
    .p2align 1
    .byte 2, 0
    .hword 500
    .asciz "xai"
    .asciz "grok-4.7"
    .asciz "https://api.x.ai/v1"
    .asciz "XAI_API_KEY"
    .p2align 1
    .byte 2, 0
    .hword 500
    .asciz "xai"
    .asciz "grok-4.7-build-fast"
    .asciz "https://api.x.ai/v1"
    .asciz "XAI_API_KEY"
    .p2align 1
    .byte 2, 0
    .hword 1000
    .asciz "deepseek"
    .asciz "deepseek-v4-flash"
    .asciz "https://api.deepseek.com/v1"
    .asciz "DEEPSEEK_API_KEY"
    .p2align 1
    .byte 2, 0
    .hword 200
    .asciz "openrouter"
    .asciz "anthropic/claude-sonnet-4"
    .asciz "https://openrouter.ai/api/v1"
    .asciz "OPENROUTER_API_KEY"
    .p2align 1
    .byte 0

Lcs_home:
    .asciz "HOME"
Lcs_slash_fmt:
    .asciz "%s/%s"
Lcs_src_bi:
    .asciz "builtin"
Lcs_src_grok:
    .asciz "grok"
Lcs_src_oc:
    .asciz "opencode"
Lcs_src_pi:
    .asciz "pi"
Lcs_p_xai:
    .asciz "xai"
Lcs_p_oc:
    .asciz "opencode"
Lcs_p_ocgo:
    .asciz "opencode-go"
Lcs_anth:
    .asciz "anthropic"
Lcs_oai:
    .asciz "openai"
Lcs_goog:
    .asciz "google"
Lcs_true:
    .asciz "true"
Lcs_grok_toml:
    .asciz ".grok/config.toml"
Lcs_oc_jc:
    .asciz ".config/opencode/opencode.jsonc"
Lcs_oc_j:
    .asciz ".config/opencode/opencode.json"
Lcs_oc_hj:
    .asciz "opencode.json"
Lcs_oc_cache:
    .asciz ".cache/opencode/models.json"
Lcs_oc_auth:
    .asciz ".local/share/opencode/auth.json"
Lcs_pi_mods:
    .asciz ".pi/agent/models.json"
Lcs_pi_mods_rel:
    .asciz "/models.json"
Lcs_env_cfacct:
    .asciz "CLOUDFLARE_ACCOUNT_ID"
Lcs_env_cfgw:
    .asciz "CLOUDFLARE_GATEWAY_ID"
Lcs_env_llurl:
    .asciz "LLAMA_BASE_URL"
Lcs_env_azurl:
    .asciz "AZURE_OPENAI_BASE_URL"
Lcs_env_azres:
    .asciz "AZURE_OPENAI_RESOURCE_NAME"
Lcs_az_fmt:
    .asciz "https://%s.openai.azure.com/openai/v1"
Lcs_cfw_fmt:
    .asciz "https://api.cloudflare.com/client/v4/accounts/%s/ai/v1"
Lcs_cfgw_fmt:
    .asciz "https://gateway.ai.cloudflare.com/v1/%s/%s/compat"
Lcs_env_atoken:
    .asciz "ANTHROPIC_AUTH_TOKEN"
Lcs_env_aoauth:
    .asciz "ANTHROPIC_OAUTH_TOKEN"
Lcs_sl_oc:
    .asciz "\"opencode\":{"
Lcs_sl_ocgo:
    .asciz "\"opencode-go\":{"
Lcs_sec_models:
    .asciz "models"
Lcs_sec_mprov:
    .asciz "model_providers."
Lcs_sec_aprov:
    .asciz "auth_provider."
Lcs_sec_mod:
    .asciz "model."
Lcs_k_def:
    .asciz "default"
Lcs_k_burl:
    .asciz "base_url"
Lcs_k_envk:
    .asciz "env_key"
Lcs_k_apib:
    .asciz "api_backend"
Lcs_k_cmd:
    .asciz "command"
Lcs_k_hid:
    .asciz "hidden"
Lcs_k_mod:
    .asciz "model"
Lcs_k_mprov:
    .asciz "model_provider"
Lcs_k_aprov:
    .asciz "auth_provider"
Lcs_k_ctxw:
    .asciz "context_window"
Lcs_k_apik:
    .asciz "api_key"
Lcs_j_prov:
    .asciz "provider"
Lcs_j_provs:
    .asciz "providers"
Lcs_j_opts:
    .asciz "options"
Lcs_j_bURL:
    .asciz "baseURL"
Lcs_j_bUrl:
    .asciz "baseUrl"
Lcs_j_api:
    .asciz "api"
Lcs_j_npm:
    .asciz "npm"
Lcs_j_mods:
    .asciz "models"
Lcs_j_lim:
    .asciz "limit"
Lcs_j_out:
    .asciz "output"
Lcs_j_ctx:
    .asciz "context"
Lcs_j_ctxw:
    .asciz "contextWindow"
Lcs_j_id:
    .asciz "id"
Lcs_j_akey:
    .asciz "apiKey"
Lcs_j_key:
    .asciz "key"
Lcs_env_oc:
    .asciz "OPENCODE_API_KEY"
Lcs_env_anth:
    .asciz "ANTHROPIC_API_KEY"
Lcs_env_oai:
    .asciz "OPENAI_API_KEY"
Lcs_env_only:
    .asciz "PM_ENV_ONLY"
Lcs_ctx_k:
    .asciz "%uk"
Lcs_ctx_m:
    .asciz "%u.%uM"
Lcs_list_fmt:
    .asciz "%-18s %-38s %5s  [%s]\n"

.zerofill __DATA,__bss,Lg_cat,24,3
.zerofill __DATA,__bss,Lg_cat_init,4,2

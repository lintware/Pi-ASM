.include "pm_asm_abi.inc"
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

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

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
    bl _pm_scpy
    b Lrhf_open
Lrhf_rel:
    mov w0, #CAT_S_home
    bl _pm_senv
    cbz x0, Lrhf_null
    ldrb w9, [x0]
    cbz w9, Lrhf_null
    stp x0, x19, [sp, #0]
    add x0, sp, #16
    mov w1, #512
    mov w2, #CAT_S_slash_fmt
    bl _pm_snpr_id
Lrhf_open:
    add x0, sp, #16
    mov w1, #SYS_O_RDONLY
    str xzr, [sp]
    bl _open
    cmp w0, #0
    b.lt Lrhf_null
    mov w21, w0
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
l_read_home_id:
    mov x9, x30
    bl _pm_pro_20m
    mov w0, w19
    bl _pm_sp
    mov x1, x20
    bl l_read_home_file
    b _pm_ep_20

.p2align 2
l_read_pi_models_file:
    mov x9, x30
    bl _pm_pro_20m
    sub sp, sp, #512
    mov x0, sp
    mov w1, #480
    bl _pm_auth_agent_dir
    cbz w0, Lrpmf_null
    add x0, sp, x0
    mov w1, #CAT_S_pi_mods_rel
    mov w2, #32
    bl _pm_scpy_id
    mov x0, sp
    mov x1, x19
    bl l_read_home_file
    b _pm_ep_20
Lrpmf_null:
    mov x0, #0
    b _pm_ep_20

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
    b Lsjc_nx
Lsjc_instr:
    cbnz w4, Lsjc_esc
    cmp w5, #0x5c
    b.ne Lsjc_chk_q
    mov w4, #1
    b Lsjc_nx
Lsjc_esc:
    mov w4, #0
    b Lsjc_nx
Lsjc_chk_q:
    cmp w5, #0x22
    b.ne Lsjc_nx
    mov w3, #0
    b Lsjc_nx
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
    b Lsjc_t2_nx
Lsjc_t2_in:
    cbnz w4, Lsjc_t2_e
    cmp w5, #0x5c
    b.ne Lsjc_t2_q
    mov w4, #1
    b Lsjc_t2_nx
Lsjc_t2_e:
    mov w4, #0
    b Lsjc_t2_nx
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
    bl _pm_scpy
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
    mov w0, #CAT_S_BI_TBL
    bl _pm_sp
    mov x20, x0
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
    mov w1, #CAT_S_src_bi
    mov w2, #16
    bl _pm_scpy_id
    add x0, sp, #OFF_ME_PROV
    mov x1, x20
    mov w2, #48
    bl _pm_scpy
    mov x0, x20
    bl _pm_cstr_next
    mov x20, x0
    add x0, sp, #OFF_ME_ID
    mov x1, x20
    mov w2, #80
    bl _pm_scpy
    add x0, sp, #OFF_ME_WIRE
    mov x1, x20
    mov w2, #80
    bl _pm_scpy
    mov x0, x20
    bl _pm_cstr_next
    mov x20, x0
    add x0, sp, #OFF_ME_URL
    mov x1, x20
    mov w2, #160
    bl _pm_scpy
    mov x0, x20
    bl _pm_cstr_next
    mov x20, x0
    add x0, sp, #OFF_ME_ENVK
    mov x1, x20
    mov w2, #48
    bl _pm_scpy
    mov x0, x20
    bl _pm_cstr_next
    add x20, x0, #1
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
l_cat_aenv:
    mov x10, x30
    bl _pm_sp1
    mov x30, x10
    mov w3, #128
    b _pm_auth_get_env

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
    mov w1, #CAT_S_src_bi
    mov w2, #16
    bl _pm_scpy_id
    add x0, sp, #(32 + OFF_ME_PROV)
    add x1, sp, #(640 + OFF_PM_ID)
    mov w2, #48
    bl _pm_scpy
    add x0, sp, #(32 + OFF_ME_ID)
    add x1, sp, #(640 + OFF_PM_MODEL)
    mov w2, #80
    bl _pm_scpy
    add x0, sp, #(32 + OFF_ME_WIRE)
    add x1, sp, #(640 + OFF_PM_MODEL)
    mov w2, #80
    bl _pm_scpy
    add x0, sp, #(32 + OFF_ME_ENVK)
    add x1, sp, #(640 + OFF_PM_ENVK)
    mov w2, #48
    bl _pm_scpy
    tst w23, #PM_PFLAG_CF_GW_V
    b.eq Llpp_chk_cfa
    mov w9, #PM_AFLAG_CF_AIG_V
    strb w9, [sp, #(32 + OFF_ME_PFLAGS)]
    add x0, sp, #(640 + OFF_PM_ID)
    mov w1, #CAT_S_env_cfacct
    add x2, sp, #960
    bl l_cat_aenv
    cbz w0, Llpp_defurl
    add x0, sp, #(640 + OFF_PM_ID)
    mov w1, #CAT_S_env_cfgw
    add x2, sp, #1088
    bl l_cat_aenv
    cbz w0, Llpp_defurl
    add x9, sp, #960
    add x10, sp, #1088
    stp x9, x10, [sp, #0]
    mov w2, #CAT_S_cfgw_fmt
    b Llpp_fmt
Llpp_chk_cfa:
    tst w23, #PM_PFLAG_CF_ACCT_V
    b.eq Llpp_chk_exu
    add x0, sp, #(640 + OFF_PM_ID)
    mov w1, #CAT_S_env_cfacct
    add x2, sp, #960
    bl l_cat_aenv
    cbz w0, Llpp_defurl
    add x9, sp, #960
    str x9, [sp, #0]
    mov w2, #CAT_S_cfw_fmt
    b Llpp_fmt
Llpp_chk_exu:
    tst w23, #PM_PFLAG_EXTRA_URL_V
    b.eq Llpp_defurl
    cmp w22, #4
    b.eq Llpp_azurl
    add x0, sp, #(640 + OFF_PM_ID)
    mov w1, #CAT_S_env_llurl
    add x2, sp, #960
    bl l_cat_aenv
    cbz w0, Llpp_defurl
    b Llpp_cp960
Llpp_azurl:
    add x0, sp, #(640 + OFF_PM_ID)
    mov w1, #CAT_S_env_azurl
    add x2, sp, #960
    bl l_cat_aenv
    cbnz w0, Llpp_cp960
    add x0, sp, #(640 + OFF_PM_ID)
    mov w1, #CAT_S_env_azres
    add x2, sp, #960
    bl l_cat_aenv
    cbz w0, Llpp_defurl
    add x9, sp, #960
    str x9, [sp, #0]
    mov w2, #CAT_S_az_fmt
Llpp_fmt:
    add x0, sp, #(32 + OFF_ME_URL)
    mov w1, #160
    bl _pm_snpr_id
    b Llpp_up
Llpp_cp960:
    add x1, sp, #960
    b Llpp_cpurl
Llpp_defurl:
    add x1, sp, #(640 + OFF_PM_URL)
Llpp_cpurl:
    add x0, sp, #(32 + OFF_ME_URL)
    mov w2, #160
    bl _pm_scpy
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
    b _pm_scpy_n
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
    b.ls Ltu_qend
    sub x12, x11, #1
    ldrb w10, [x12]
    cmp w10, #0x20
    b.eq Ltu_btr
    cmp w10, #0x09
    b.ne Ltu_qend
Ltu_btr:
    mov x11, x12
    b Ltu_bend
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
    sub sp, sp, #16
    str x30, [sp]
    bl l_toml_unquote
    ldr x30, [sp]
    add sp, sp, #16
    mov w0, #1
    ret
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
    mov x0, x2
    mov x1, x9
    sub x2, x11, x9
    sub sp, sp, #16
    str x30, [sp]
    bl _pm_scpy_n
    ldr x30, [sp]
    add sp, sp, #16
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
l_toml_kind_from_val:
    mov x9, x30
    bl _pm_pro_20
    mov w1, #CAT_S_anth
    bl _pm_sstrstr
    mov w9, #1
    mov w10, #2
    cmp x0, #0
    csel w0, w9, w10, ne
    b _pm_ep_20

.p2align 2
l_load_grok_toml:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #2, lsl #12
    sub sp, sp, #640
    mov w0, #CAT_S_grok_toml
    add x1, sp, #0
    bl l_read_home_id
    cbz x0, Llgt_ret
    mov x20, x0
    ldr x21, [sp, #0]
    mov w9, #1200
    add x22, sp, x9
    mov x0, x22
    mov w1, #(SZ_GP * MAX_GP + SZ_GA * MAX_GA)
    bl _pm_zero
    mov w9, #(SZ_GP * MAX_GP)
    add x23, x22, x9
    add x0, sp, #1024
    mov w1, #176
    bl _pm_zero
    str xzr, [sp, #8]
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
    mov w1, #CAT_S_sec_models
    bl _pm_scmp
    cbnz w0, Llgt_p1_mp
    mov w24, #1
    b Llgt_p1
Llgt_p1_mp:
    add x0, sp, #64
    mov w1, #CAT_S_sec_mprov
    bl _pm_sp1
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
    madd x27, x25, x10, x22
    add x0, x27, #OFF_GP_NAME
    add x1, sp, #80
    mov w2, #48
    bl _pm_scpy
    add x0, x27, #OFF_GP_NAME
    bl l_strip_quotes_cstr
    mov w12, #2
    str w12, [x27, #OFF_GP_KIND]
    mov w24, #2
    b Llgt_p1
Llgt_p1_ap:
    add x0, sp, #64
    mov w1, #CAT_S_sec_aprov
    bl _pm_sp1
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
    madd x27, x25, x10, x23
    add x0, x27, #OFF_GA_NAME
    add x1, sp, #78
    mov w2, #48
    bl _pm_scpy
    add x0, x27, #OFF_GA_NAME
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
    mov w1, #CAT_S_k_def
    bl _pm_scmp
    cbnz w0, Llgt_p1
    add x0, sp, #1024
    add x1, sp, #240
    mov w2, #80
    bl _pm_scpy
    b Llgt_p1
Llgt_p1_kv2:
    cmp w24, #2
    b.ne Llgt_p1_kv3
    mov w10, #SZ_GP
    madd x27, x25, x10, x22
    add x0, sp, #192
    mov w1, #CAT_S_P1_KEYS
    bl _pm_cstr_table_match
    cbz w0, Llgt_p1_bu
    cmp w0, #1
    b.eq Llgt_p1_ek
    cmp w0, #2
    b.ne Llgt_p1
    add x0, sp, #240
    bl l_toml_kind_from_val
    str w0, [x27, #OFF_GP_KIND]
    b Llgt_p1
Llgt_p1_bu:
    add x0, x27, #OFF_GP_URL
    mov w2, #160
    b Llgt_p1_cpv
Llgt_p1_ek:
    add x0, x27, #OFF_GP_ENVK
    mov w2, #48
Llgt_p1_cpv:
    add x1, sp, #240
    bl _pm_scpy
    b Llgt_p1
Llgt_p1_kv3:
    add x0, sp, #192
    mov w1, #CAT_S_k_cmd
    bl _pm_scmp
    cbnz w0, Llgt_p1
    mov w10, #SZ_GA
    madd x27, x25, x10, x23
    add x0, x27, #OFF_GA_CMD
    mov w2, #128
    b Llgt_p1_cpv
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
    mov w1, #CAT_S_sec_mod
    bl _pm_sp1
    mov w2, #6
    bl _strncmp
    cbnz w0, Llgt_p2
    add x0, sp, #432
    mov w1, #SZ_PM_ME
    bl _pm_zero
    add x0, sp, #(432 + OFF_ME_ID)
    add x1, sp, #70
    mov w2, #80
    bl _pm_scpy
    add x0, sp, #(432 + OFF_ME_ID)
    bl l_strip_quotes_cstr
    add x0, sp, #(432 + OFF_ME_SRC)
    mov w1, #CAT_S_src_grok
    mov w2, #16
    bl _pm_scpy_id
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
    mov w1, #CAT_S_P2_KEYS
    bl _pm_cstr_table_match
    cbz w0, Llgt_p2_hid
    cmp w0, #1
    b.eq Llgt_p2_km
    cmp w0, #2
    b.eq Llgt_p2_kmp
    cmp w0, #3
    b.eq Llgt_p2_kbu
    cmp w0, #4
    b.eq Llgt_p2_kek
    cmp w0, #5
    b.eq Llgt_p2_kap
    cmp w0, #6
    b.eq Llgt_p2_kctx
    cmp w0, #7
    b.ne Llgt_p2
    add x0, sp, #240
    bl l_toml_kind_from_val
    str w0, [sp, #(432 + OFF_ME_KIND)]
    b Llgt_p2
Llgt_p2_hid:
    add x0, sp, #240
    mov w1, #CAT_S_true
    bl _pm_scmp
    cbnz w0, Llgt_p2
    mov w25, #1
    b Llgt_p2
Llgt_p2_km:
    add x0, sp, #(432 + OFF_ME_WIRE)
    mov w2, #80
    b Llgt_p2_cpv
Llgt_p2_kmp:
    add x0, sp, #1104
    mov w2, #48
    b Llgt_p2_cpv
Llgt_p2_kbu:
    add x0, sp, #(432 + OFF_ME_URL)
    mov w2, #160
    b Llgt_p2_cpv
Llgt_p2_kek:
    add x0, sp, #(432 + OFF_ME_ENVK)
    mov w2, #48
    b Llgt_p2_cpv
Llgt_p2_kap:
    add x0, sp, #1152
    mov w2, #48
Llgt_p2_cpv:
    add x1, sp, #240
    bl _pm_scpy
    b Llgt_p2
Llgt_p2_kctx:
    add x0, sp, #240
    bl _atol
    cbz x0, Llgt_p2
    str w0, [sp, #(432 + OFF_ME_CTXW)]
    b Llgt_p2
Llgt_p2_eof:
    cbz w24, Llgt_free
    bl l_grok_flush_cur
Llgt_free:
    mov x0, x20
    mov x1, x21
    bl _pm_zero_free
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
    bl _pm_scpy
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
    bl _pm_scpy
Lgfc_pe:
    ldr x11, [x27, #32]
    ldrb w12, [x27, #(432 + OFF_ME_ENVK)]
    cbnz w12, Lgfc_pk
    add x0, x27, #(432 + OFF_ME_ENVK)
    add x1, x11, #OFF_GP_ENVK
    mov w2, #48
    bl _pm_scpy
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
    bl _pm_scpy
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
    bl _pm_scpy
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
    mov w1, #CAT_S_src_grok
    mov w2, #48
    bl _pm_scpy_id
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
l_has_substr_id:
    mov x9, x30
    bl _pm_pro_22m
    mov w0, w21
    bl _pm_sp
    mov x2, x0
    mov x0, x19
    mov x1, x20
    mov w3, w22
    bl _pm_neon_find_substr
    b _pm_ep_22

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
    mov w1, #CAT_S_j_prov
    bl _pm_jog
    mov x23, x0
    cbz x23, Lloc_clean
    ldr w9, [x23, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lloc_clean
    ldp x24, x25, [x23, #OFF_JVAL_OBJ_ENTRIES]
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
    mov w1, #CAT_S_j_opts
    bl _pm_jog
    cbz x0, Lloc_p_api
    mov w1, #CAT_S_j_bURL
    add x2, sp, #48
    bl _pm_jgs
    cbnz w0, Lloc_p_mods
Lloc_p_api:
    mov x0, x28
    mov w1, #CAT_S_j_api
    add x2, sp, #48
    bl _pm_jgs
    cbz w0, Lloc_pnx
Lloc_p_mods:
    mov w9, #2
    str w9, [sp, #64]
    stp xzr, xzr, [sp, #72]
    mov x0, x28
    mov w1, #CAT_S_j_npm
    add x2, sp, #72
    bl _pm_jgs
    cbz w0, Lloc_getm
    ldp x0, x1, [sp, #72]
    mov w2, #CAT_S_anth
    mov w3, #9
    bl l_has_substr_id
    tbnz x0, #63, Lloc_getm
    mov w9, #1
    str w9, [sp, #64]
Lloc_getm:
    mov x0, x28
    mov w1, #CAT_S_j_mods
    bl _pm_jog
    cbz x0, Lloc_pnx
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lloc_pnx
    ldp x9, x10, [x0, #OFF_JVAL_OBJ_ENTRIES]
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
    bl _pm_scpy_n
    ldr x13, [sp, #112]
    add x0, sp, #(128 + OFF_ME_ID)
    ldp x1, x2, [x13, #OFF_JKV_KEY]
    mov w3, #80
    bl _pm_scpy_n
    ldr x13, [sp, #112]
    add x0, sp, #(128 + OFF_ME_WIRE)
    ldp x1, x2, [x13, #OFF_JKV_KEY]
    mov w3, #80
    bl _pm_scpy_n
    add x0, sp, #(128 + OFF_ME_URL)
    ldp x1, x2, [sp, #48]
    mov w3, #160
    bl _pm_scpy_n
    add x0, sp, #(128 + OFF_ME_SRC)
    mov w1, #CAT_S_src_oc
    mov w2, #16
    bl _pm_scpy_id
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
    mov w23, w4
    mov w0, w22
    bl _pm_sp
    mov x22, x0
    bl _strlen
    mov x24, x0
    mov x0, x20
    mov x1, x21
    mov x2, x22
    mov x3, x24
    bl _pm_neon_find_substr
    tbnz x0, #63, Llos_ret
    add x24, x0, x24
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
    mov w1, #CAT_S_j_api
    add x2, sp, #48
    bl _pm_jgs
    mov x0, x25
    mov w1, #CAT_S_j_mods
    bl _pm_jog
    cbz x0, Llos_clean
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Llos_clean
    ldp x26, x27, [x0, #OFF_JVAL_OBJ_ENTRIES]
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
    mov w1, w23
    mov w2, #48
    bl _pm_scpy_id
    ldr x9, [sp, #64]
    add x0, sp, #(128 + OFF_ME_ID)
    ldp x1, x2, [x9, #OFF_JKV_KEY]
    mov w3, #80
    bl _pm_scpy_n
    ldr x9, [sp, #64]
    add x0, sp, #(128 + OFF_ME_WIRE)
    ldp x1, x2, [x9, #OFF_JKV_KEY]
    mov w3, #80
    bl _pm_scpy_n
    add x0, sp, #(128 + OFF_ME_URL)
    ldp x1, x2, [sp, #48]
    mov w3, #160
    bl _pm_scpy_n
    add x0, sp, #(128 + OFF_ME_ENVK)
    mov w1, #CAT_S_env_oc
    mov w2, #48
    bl _pm_scpy_id
    add x0, sp, #(128 + OFF_ME_SRC)
    mov w1, #CAT_S_src_oc
    mov w2, #16
    bl _pm_scpy_id
    mov w9, #2
    str w9, [sp, #(128 + OFF_ME_KIND)]
    movz w9, #0x0d40
    movk w9, #0x0003, lsl #16
    str w9, [sp, #(128 + OFF_ME_CTXW)]
    mov w9, #PM_AUTH_OPENCODE_V
    strb w9, [sp, #(128 + OFF_ME_ASRC)]
    ldr x0, [sp, #72]
    mov w1, #CAT_S_j_prov
    bl _pm_jog
    cbz x0, Llos_lim
    str x0, [sp, #80]
    stp xzr, xzr, [sp, #88]
    mov w1, #CAT_S_j_npm
    add x2, sp, #88
    bl _pm_jgs
    cbz w0, Llos_mp_api
    ldp x0, x1, [sp, #88]
    mov w2, #CAT_S_goog
    mov w3, #6
    bl l_has_substr_id
    tbz x0, #63, Llos_mnx
    ldp x0, x1, [sp, #88]
    mov w2, #CAT_S_anth
    mov w3, #9
    bl l_has_substr_id
    tbnz x0, #63, Llos_mp_api
    mov w9, #1
    str w9, [sp, #(128 + OFF_ME_KIND)]
Llos_mp_api:
    ldr x0, [sp, #80]
    stp xzr, xzr, [sp, #88]
    mov w1, #CAT_S_j_api
    add x2, sp, #88
    bl _pm_jgs
    cbz w0, Llos_lim
    add x0, sp, #(128 + OFF_ME_URL)
    ldp x1, x2, [sp, #88]
    mov w3, #160
    bl _pm_scpy_n
Llos_lim:
    ldr x0, [sp, #72]
    mov w1, #CAT_S_j_lim
    bl _pm_jog
    cbz x0, Llos_up
    str x0, [sp, #80]
    mov w1, #CAT_S_j_out
    add x2, sp, #104
    bl _pm_jgn
    cbz w0, Llos_lim_ctx
    ldr d0, [sp, #104]
    fcmp d0, #0.0
    b.eq Llos_mnx
Llos_lim_ctx:
    ldr x0, [sp, #80]
    mov w1, #CAT_S_j_ctx
    add x2, sp, #104
    bl _pm_jgn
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
    mov w0, #CAT_S_OC_CFGS
    bl _pm_sp
    mov x20, x0
Llo_cl:
    ldrb w9, [x20]
    cbz w9, Llo_cache
    mov x0, x19
    mov x1, x20
    bl l_load_opencode_cfg
    mov x0, x20
    bl _pm_cstr_next
    mov x20, x0
    b Llo_cl
Llo_cache:
    mov w0, #CAT_S_oc_cache
    add x1, sp, #0
    bl l_read_home_id
    cbz x0, Llo_done
    mov x20, x0
    ldr x21, [sp, #0]
    mov x0, x19
    mov x1, x20
    mov x2, x21
    mov w3, #CAT_S_sl_oc
    mov w4, #CAT_S_p_oc
    bl l_load_opencode_slice
    mov x0, x19
    mov x1, x20
    mov x2, x21
    mov w3, #CAT_S_sl_ocgo
    mov w4, #CAT_S_p_ocgo
    bl l_load_opencode_slice
    mov x0, x20
    bl _free
Llo_done:
    b _pm_ep_22

.p2align 2
l_load_pi_models:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #768
    add x0, sp, #0
    bl l_read_pi_models_file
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
    mov w1, #CAT_S_j_provs
    bl _pm_jog
    mov x23, x0
    cbz x23, Llpm_clean
    ldr w9, [x23, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Llpm_clean
    ldp x24, x25, [x23, #OFF_JVAL_OBJ_ENTRIES]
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
    mov w1, #CAT_S_j_bUrl
    add x2, sp, #48
    bl _pm_jgs
    cbz w0, Llpm_pnx
    mov w9, #2
    str w9, [sp, #64]
    stp xzr, xzr, [sp, #72]
    mov x0, x28
    mov w1, #CAT_S_j_api
    add x2, sp, #72
    bl _pm_jgs
    cbz w0, Llpm_ek
    ldp x0, x1, [sp, #72]
    mov w2, #CAT_S_anth
    mov w3, #9
    bl l_has_substr_id
    tbnz x0, #63, Llpm_ek
    mov w9, #1
    str w9, [sp, #64]
Llpm_ek:
    stp xzr, xzr, [sp, #72]
    mov x0, x28
    mov w1, #CAT_S_j_akey
    add x2, sp, #72
    bl _pm_jgs
    cbz w0, Llpm_ms
    ldp x0, x1, [sp, #72]
    bl l_is_env_name
    cbnz w0, Llpm_ms
    stp xzr, xzr, [sp, #72]
Llpm_ms:
    mov x0, x28
    mov w1, #CAT_S_j_mods
    bl _pm_jog
    cbz x0, Llpm_pnx
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #4
    b.ne Llpm_pnx
    ldp x9, x10, [x0, #OFF_JVAL_ARR_ITEMS]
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
    mov w1, #CAT_S_j_id
    add x2, sp, #128
    bl _pm_jgs
    cbz w0, Llpm_mnx
    add x0, sp, #144
    mov w1, #SZ_PM_ME
    bl _pm_zero
    add x0, sp, #(144 + OFF_ME_PROV)
    ldp x1, x2, [x27, #OFF_JKV_KEY]
    mov w3, #48
    bl _pm_scpy_n
    add x0, sp, #(144 + OFF_ME_ID)
    ldp x1, x2, [sp, #128]
    mov w3, #80
    bl _pm_scpy_n
    add x0, sp, #(144 + OFF_ME_WIRE)
    ldp x1, x2, [sp, #128]
    mov w3, #80
    bl _pm_scpy_n
    add x0, sp, #(144 + OFF_ME_URL)
    ldp x1, x2, [sp, #48]
    mov w3, #160
    bl _pm_scpy_n
    ldp x1, x2, [sp, #72]
    cbz x1, Llpm_noek
    add x0, sp, #(144 + OFF_ME_ENVK)
    mov w3, #48
    bl _pm_scpy_n
Llpm_noek:
    add x0, sp, #(144 + OFF_ME_SRC)
    mov w1, #CAT_S_src_pi
    mov w2, #16
    bl _pm_scpy_id
    ldr w9, [sp, #64]
    str w9, [sp, #(144 + OFF_ME_KIND)]
    movz w9, #0x0d40
    movk w9, #0x0003, lsl #16
    str w9, [sp, #(144 + OFF_ME_CTXW)]
    mov w9, #PM_AUTH_PI_MODELS_V
    strb w9, [sp, #(144 + OFF_ME_ASRC)]
    ldr x0, [sp, #112]
    mov w1, #CAT_S_j_ctxw
    add x2, sp, #120
    bl _pm_jgn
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
    bl _pm_zero_free
Llpm_ret:
    b _pm_ep_28

.globl _pm_catalog_init
.p2align 2
_pm_catalog_init:
    mov x9, x30
    bl _pm_pro_20m
    bl _pm_str_ensure
    mov x0, x19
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
    mov w1, #CAT_S_src_grok
    bl _pm_scasecmp
    cbnz w0, Lpm_no
    add x0, x19, #OFF_ME_PROV
    mov w1, #CAT_S_p_xai
    bl _pm_scasecmp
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
    bl _pm_str_ensure
    cbz x19, Lcfi_null
    ldp x22, x23, [x19, #OFF_CAT_ENT]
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
    bl _pm_scpy_n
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
    mov w1, #CAT_S_src_bi
    bl _pm_scmp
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
    bl _pm_str_ensure
    ldr x21, [x20, #OFF_PCFG_PNAME]
    ldr x22, [x20, #OFF_PCFG_MODEL]
    cbz x21, Lcac_lookup
    mov x0, x21
    mov w1, #CAT_S_anth
    bl _pm_scasecmp
    cbnz w0, Lcac_chk_oai
    mov w9, #1
    str w9, [x20, #OFF_PCFG_KIND]
    b Lcac_lookup
Lcac_chk_oai:
    mov x0, x21
    mov w1, #CAT_S_oai
    bl _pm_scasecmp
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
    mov w0, #CAT_S_grok_toml
    add x1, sp, #0
    bl l_read_home_id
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
    mov w1, #CAT_S_sec_mprov
    bl _pm_sp1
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
    mov w1, #CAT_S_sec_mod
    bl _pm_sp1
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
    mov w1, #CAT_S_k_apik
    bl _pm_scmp
    cbnz w0, Lrgtk_l
    add x0, sp, #192
    bl _strlen
    cmp x0, x21
    b.hs Lrgtk_ovf
    mov x0, x20
    add x1, sp, #192
    mov x2, x21
    bl _pm_scpy
    cmp w26, #2
    b.eq Lrgtk_done
    b Lrgtk_l
Lrgtk_ovf:
    mov w26, #-1
    b Lrgtk_fin
Lrgtk_done:
    mov w26, #0
Lrgtk_fin:
    add x0, sp, #192
    mov w1, #192
    bl _pm_zero
    mov x0, x22
    mov x1, x23
    bl _pm_zero_free
    cbz w26, Lrgtk_len
    mov x0, x20
    mov x1, x21
    bl _pm_zero
    mov w0, #-1
    b _pm_ep_28
Lrgtk_len:
    mov x0, x20
    bl _strlen
    b _pm_ep_28
Lrgtk_0:
    mov w0, #0
    b _pm_ep_28

.p2align 2
l_try_anth_tokens:
    mov x9, x30
    bl _pm_pro_20m
    mov w0, #CAT_S_env_atoken
    bl _pm_senv
    cbz x0, Ltat_oa
    ldrb w9, [x0]
    cbz w9, Ltat_oa
    ldrb w9, [x19, #OFF_PCFG_AFLAGS]
    orr w9, w9, #PM_AFLAG_BEARER_V
    strb w9, [x19, #OFF_PCFG_AFLAGS]
    b _pm_ep_20
Ltat_oa:
    mov w0, #CAT_S_env_aoauth
    bl _pm_senv
    cbz x0, Ltat_0
    ldrb w9, [x0]
    cbnz w9, Ltat_ret
Ltat_0:
    mov x0, #0
Ltat_ret:
    b _pm_ep_20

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
    sub sp, sp, #1152
    str x22, [sp, #112]
    cbz x20, Lrk_0
    cbz x21, Lrk_0
    strb wzr, [x20]
    cbz x19, Lrk_0
    bl _pm_str_ensure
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
    mov w0, #CAT_S_env_only
    bl _pm_senv
    cbz x0, Lrk_do_aj
    ldrb w9, [x0]
    cbnz w9, Lrk_env_step
Lrk_do_aj:
    ldr x22, [x19, #OFF_PCFG_PNAME]
    cbnz x22, Lrk_aj_havep
    ldr w9, [x19, #OFF_PCFG_KIND]
    cmp w9, #1
    b.eq Lrk_aj_k1
    cmp w9, #2
    b.ne Lrk_env_step
    mov w0, #CAT_S_oai
    b Lrk_aj_kp
Lrk_aj_k1:
    mov w0, #CAT_S_anth
Lrk_aj_kp:
    bl _pm_sp
    mov x22, x0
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
    b Lrk_aj_ret25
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
    add x0, sp, #128
    mov w1, #512
    bl _pm_auth_path
    cmp w0, #0
    b.le Lrk_aj_empty
    add x0, sp, #128
    add x1, sp, #640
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
    ldr x2, [sp, #112]
    bl _pm_oauth_refresh_sig
    cbnz w0, Lrk_aj_oa_ul_emp
    mov x0, x22
    mov x1, x24
    bl _pm_auth_write_locked
Lrk_aj_oa_ul:
    add x0, sp, #640
    bl _pm_auth_unlock
    b Lrk_aj_oa_use
Lrk_aj_oa_ul_emp:
    add x0, sp, #640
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
    bl _pm_scpy
    mov x0, x20
    bl _strlen
    mov w25, w0
    b Lrk_aj_ret25
Lrk_aj_ovf:
    mov x0, x20
    mov x1, x21
    bl _pm_zero
    mov w25, #-1
    b Lrk_aj_ret25
Lrk_aj_empty:
    mov w25, #0
Lrk_aj_ret25:
    mov x0, x24
    bl _pm_auth_zero_cred
    mov x0, x24
    bl _free
    mov w0, w25
    b _pm_ep_26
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
    mov w1, #CAT_S_env_anth
    bl _pm_scmp
    cbnz w0, Lrk_env_direct
    mov x0, x19
    bl l_try_anth_tokens
    cbnz x0, Lrk_copy_ret
Lrk_env_direct:
    mov x0, x22
    bl _getenv
    cbz x0, Lrk_chk_eo
    ldrb w9, [x0]
    cbnz w9, Lrk_copy_ret
    b Lrk_chk_eo
Lrk_std_env:
    ldrb w9, [x19, #OFF_PCFG_ASRC]
    cbnz w9, Lrk_chk_eo
    ldr x22, [x19, #OFF_PCFG_PNAME]
    cbz x22, Lrk_std_noname
    ldrb w9, [x22]
    cbz w9, Lrk_std_noname
    mov x0, x22
    mov w1, #CAT_S_anth
    bl _pm_scasecmp
    cbz w0, Lrk_std_anth
    mov x0, x22
    mov w1, #CAT_S_oai
    bl _pm_scasecmp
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
    mov x0, x19
    bl l_try_anth_tokens
    cbnz x0, Lrk_copy_ret
    mov w0, #CAT_S_env_anth
    b Lrk_std_get
Lrk_std_oai:
    mov w0, #CAT_S_env_oai
Lrk_std_get:
    bl _pm_senv
    cbz x0, Lrk_chk_eo
    ldrb w9, [x0]
    cbnz w9, Lrk_copy_ret
Lrk_chk_eo:
    mov w0, #CAT_S_env_only
    bl _pm_senv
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
    mov w0, #CAT_S_oc_auth
    add x1, sp, #0
    bl l_read_home_id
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
    cbz x0, Lrk_j_cl
    ldr x1, [x19, #OFF_PCFG_PNAME]
    cbnz x1, Lrk_oc_g
    mov x22, x0
    mov w0, #CAT_S_p_oc
    bl _pm_sp
    mov x1, x0
    mov x0, x22
Lrk_oc_g:
    bl _pm_json_obj_get
    cbz x0, Lrk_j_cl
    stp xzr, xzr, [sp, #48]
    mov w1, #CAT_S_j_key
    add x2, sp, #48
    bl _pm_jgs
    cbz w0, Lrk_j_cl
    ldp x1, x2, [sp, #48]
    cmp x2, x21
    b.hs Lrk_j_ovf
    mov x0, x20
    mov x3, x21
    bl _pm_scpy_n
    b Lrk_j_cl
Lrk_pi:
    add x0, sp, #0
    bl l_read_pi_models_file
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
    cbz x0, Lrk_j_cl
    mov w1, #CAT_S_j_provs
    bl _pm_jog
    cbz x0, Lrk_j_cl
    ldr x1, [x19, #OFF_PCFG_PNAME]
    cbz x1, Lrk_j_cl
    bl _pm_json_obj_get
    cbz x0, Lrk_j_cl
    stp xzr, xzr, [sp, #48]
    mov w1, #CAT_S_j_akey
    add x2, sp, #48
    bl _pm_jgs
    cbz w0, Lrk_j_cl
    ldp x1, x2, [sp, #48]
    cmp x2, x21
    b.hs Lrk_j_ovf
    mov x0, x20
    mov x3, x21
    bl _pm_scpy_n
    ldp x0, x1, [sp, #48]
    bl l_is_env_name
    cbz w0, Lrk_j_cl
    mov x0, x20
    bl _getenv
    cbz x0, Lrk_j_cl
    ldrb w9, [x0]
    cbz w9, Lrk_j_cl
    mov x22, x0
    bl _strlen
    cmp x0, x21
    b.hs Lrk_j_ovf
    mov x1, x22
    mov x0, x20
    mov x2, x21
    bl _pm_scpy
Lrk_j_cl:
    mov w22, #0
    b Lrk_j_fin
Lrk_j_ovf:
    mov w22, #-1
Lrk_j_fin:
    add x0, sp, #16
    bl _pm_arena_destroy
    mov x0, x24
    mov x1, x25
    bl _pm_zero_free
    cbnz w22, Lrk_ovf
    mov x0, x20
    bl _strlen
    b _pm_ep_26
Lrk_copy_ret:
    mov x24, x0
    bl _strlen
    cmp x0, x21
    b.hs Lrk_ovf
    mov x1, x24
    mov x0, x20
    mov x2, x21
    bl _pm_scpy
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
    bl _pm_str_ensure
    ldp x21, x22, [x19, #OFF_CAT_ENT]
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
    mov w2, #CAT_S_ctx_k
    b Lcpm_fmt
Lcpm_m:
    movz w10, #0x86a0
    movk w10, #0x0001, lsl #16
    udiv w11, w9, w10
    mov w10, #10
    udiv w12, w11, w10
    msub w13, w12, w10, w11
    stp x12, x13, [sp, #0]
    mov w2, #CAT_S_ctx_m
Lcpm_fmt:
    add x0, sp, #40
    mov w1, #20
    bl _pm_snpr_id
    add x9, x24, #OFF_ME_PROV
    add x10, x24, #OFF_ME_ID
    add x11, sp, #40
    add x12, x24, #OFF_ME_SRC
    stp x9, x10, [sp, #0]
    stp x11, x12, [sp, #16]
    mov w0, w20
    mov w1, #CAT_S_list_fmt
    bl _pm_dprintf_id
    add x23, x23, #1
    b Lcpm_l
Lcpm_done:
    b _pm_ep_24

.zerofill __DATA,__bss,Lg_cat,SZ_PM_CAT,3
.zerofill __DATA,__bss,Lg_cat_init,4,2

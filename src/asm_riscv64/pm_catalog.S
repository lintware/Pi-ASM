.include "pm_asm_abi_linux_riscv64.inc"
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

.text

.p2align 2
l_is_env_name:
    beqz a0, Lien_no
    beqz a1, Lien_no
    li t0, 2
    bltu a1, t0, Lien_no
    li t0, 64
    bltu t0, a1, Lien_no
    lbu t0, 0(a0)
    addi t1, t0, -0x41
    li t2, 26
    bgeu t1, t2, Lien_no
    li a2, 1
Lien_l:
    bgeu a2, a1, Lien_yes
    add t3, a0, a2
    lbu t0, 0(t3)
    addi t1, t0, -0x41
    li t2, 26
    bltu t1, t2, Lien_nx
    addi t1, t0, -0x30
    li t2, 10
    bltu t1, t2, Lien_nx
    li t2, 0x5f
    bne t0, t2, Lien_no
Lien_nx:
    addi a2, a2, 1
    j Lien_l
Lien_yes:
    li a0, 1
    ret
Lien_no:
    li a0, 0
    ret

.p2align 2
l_read_home_file:
    mv t0, ra
    call pm_pro_20m
    addi sp, sp, -528
    lbu t0, 0(s1)
    li t1, 0x2f
    bne t0, t1, Lrhf_rel
    mv a0, s1
    j Lrhf_read
Lrhf_rel:
    li a0, CAT_S_home
    call pm_senv
    beqz a0, Lrhf_null
    lbu t0, 0(a0)
    beqz t0, Lrhf_null
    mv a3, a0
    mv a4, s1
    addi a0, sp, 16
    li a1, 512
    li a2, CAT_S_slash_fmt
    call pm_snpr_id
    addi a0, sp, 16
Lrhf_read:
    mv a1, s2
    li a2, 0
    li a3, 0x1000000
    call pm_auth_read_file_raw
    tail pm_ep_20
Lrhf_null:
    beqz s2, Lrhf_z
    sd zero, 0(s2)
Lrhf_z:
    tail pm_ep_20_0

.p2align 2
l_read_home_id:
    mv t0, ra
    call pm_pro_20m
    mv a0, s1
    call pm_sp
    mv a1, s2
    call l_read_home_file
    tail pm_ep_20

.p2align 2
l_read_pi_models_file:
    mv t0, ra
    call pm_pro_20m
    addi sp, sp, -512
    mv a0, sp
    li a1, 480
    call pm_auth_agent_dir
    sext.w a0, a0
    beqz a0, Lrpmf_null
    add a0, sp, a0
    li a1, CAT_S_pi_mods_rel
    li a2, 32
    call pm_scpy_id
    mv a0, sp
    mv a1, s1
    call l_read_home_file
    tail pm_ep_20
Lrpmf_null:
    tail pm_ep_20_0

.p2align 2
l_skip_jstr:
    addi a2, a2, 1
Lskj_l:
    bgeu a2, a1, Lskj_r
    add t1, a0, a2
    lbu t0, 0(t1)
    addi a2, a2, 1
    li t2, 0x5c
    bne t0, t2, Lskj_q
    bgeu a2, a1, Lskj_r
    addi a2, a2, 1
    j Lskj_l
Lskj_q:
    li t2, 0x22
    bne t0, t2, Lskj_l
Lskj_r:
    ret

.p2align 2
l_strip_jsonc:
    mv t0, ra
    call pm_pro_20
    li a2, 0
Lsjc_l:
    bgeu a2, a1, Lsjc_tc
    add t3, a0, a2
    lbu t0, 0(t3)
    li t4, 0x22
    bne t0, t4, Lsjc_chk_sl
    call l_skip_jstr
    j Lsjc_l
Lsjc_chk_sl:
    li t4, 0x2f
    bne t0, t4, Lsjc_nx
    addi t5, a2, 1
    bgeu t5, a1, Lsjc_nx
    add t1, a0, t5
    lbu t6, 0(t1)
    li t4, 0x2f
    beq t6, t4, Lsjc_linec
    li t4, 0x2a
    beq t6, t4, Lsjc_blkc
Lsjc_nx:
    addi a2, a2, 1
    j Lsjc_l
Lsjc_linec:
    li a4, 0x20
Lsjc_ll:
    bgeu a2, a1, Lsjc_tc
    add t3, a0, a2
    lbu t0, 0(t3)
    li t4, 0x0a
    beq t0, t4, Lsjc_nx
    sb a4, 0(t3)
    addi a2, a2, 1
    j Lsjc_ll
Lsjc_blkc:
    li a4, 0x20
    add t3, a0, a2
    sb a4, 0(t3)
    addi a2, a2, 1
    add t3, a0, a2
    sb a4, 0(t3)
    addi a2, a2, 1
Lsjc_bl:
    bgeu a2, a1, Lsjc_tc
    add t3, a0, a2
    lbu t0, 0(t3)
    li t4, 0x2a
    bne t0, t4, Lsjc_bl_sp
    addi t5, a2, 1
    bgeu t5, a1, Lsjc_bl_sp
    add t1, a0, t5
    lbu t6, 0(t1)
    li t4, 0x2f
    bne t6, t4, Lsjc_bl_sp
    sb a4, 0(t3)
    sb a4, 0(t1)
    addi a2, a2, 2
    j Lsjc_l
Lsjc_bl_sp:
    li t4, 0x0a
    beq t0, t4, Lsjc_bl_nx
    sb a4, 0(t3)
Lsjc_bl_nx:
    addi a2, a2, 1
    j Lsjc_bl
Lsjc_tc:
    li a2, 0
Lsjc_t2:
    bgeu a2, a1, Lsjc_ret
    add t3, a0, a2
    lbu t0, 0(t3)
    li t4, 0x22
    bne t0, t4, Lsjc_t2_cm
    call l_skip_jstr
    j Lsjc_t2
Lsjc_t2_cm:
    li t4, 0x2c
    bne t0, t4, Lsjc_t2_nx
    addi t5, a2, 1
Lsjc_t2_ws:
    bgeu t5, a1, Lsjc_t2_nx
    add t1, a0, t5
    lbu t6, 0(t1)
    li t4, 0x20
    beq t6, t4, Lsjc_t2_w1
    li t4, 0x09
    beq t6, t4, Lsjc_t2_w1
    li t4, 0x0a
    beq t6, t4, Lsjc_t2_w1
    li t4, 0x0d
    beq t6, t4, Lsjc_t2_w1
    li t4, 0x7d
    beq t6, t4, Lsjc_t2_clr
    li t4, 0x5d
    bne t6, t4, Lsjc_t2_nx
Lsjc_t2_clr:
    li a4, 0x20
    sb a4, 0(t3)
    j Lsjc_t2_nx
Lsjc_t2_w1:
    addi t5, t5, 1
    j Lsjc_t2_ws
Lsjc_t2_nx:
    addi a2, a2, 1
    j Lsjc_t2
Lsjc_ret:
    tail pm_ep_20

.p2align 2
l_json_obj_span:
    beqz a1, Ljos_zero
    lbu t0, 0(a0)
    li t1, 0x7b
    bne t0, t1, Ljos_zero
    mv t0, ra
    call pm_pro_20
    li a2, 0
    li a3, 0
Ljos_l:
    bgeu a2, a1, Ljos_zero_ep
    add t3, a0, a2
    lbu t0, 0(t3)
    li t1, 0x22
    bne t0, t1, Ljos_br
    call l_skip_jstr
    j Ljos_l
Ljos_br:
    li t1, 0x7b
    bne t0, t1, Ljos_cb
    addiw a3, a3, 1
    j Ljos_nx
Ljos_cb:
    li t1, 0x7d
    bne t0, t1, Ljos_nx
    addiw a3, a3, -1
    bnez a3, Ljos_nx
    addi a0, a2, 1
    tail pm_ep_20
Ljos_nx:
    addi a2, a2, 1
    j Ljos_l
Ljos_zero_ep:
    tail pm_ep_20_0
Ljos_zero:
    li a0, 0
    ret

.p2align 2
l_cat_upsert:
    mv t0, ra
    call pm_pro_24m
    lbu t0, OFF_ME_ID(s2)
    beqz t0, Lcu_ret
    lbu t0, OFF_ME_URL(s2)
    beqz t0, Lcu_ret
    lbu t0, OFF_ME_WIRE(s2)
    bnez t0, Lcu_chk_dup
    addi a0, s2, OFF_ME_WIRE
    addi a1, s2, OFF_ME_ID
    li a2, 80
    call pm_scpy
Lcu_chk_dup:
    ld s3, OFF_CAT_ENT(s1)
    ld s4, OFF_CAT_CNT(s1)
    li s5, 0
Lcu_dl:
    bgeu s5, s4, Lcu_add
    li t0, SZ_PM_ME
    mul t0, s5, t0
    add s6, s3, t0
    addi a0, s6, OFF_ME_PROV
    addi a1, s2, OFF_ME_PROV
    call strcmp
    bnez a0, Lcu_dnx
    addi a0, s6, OFF_ME_ID
    addi a1, s2, OFF_ME_ID
    call strcmp
    bnez a0, Lcu_dnx
    mv a0, s6
    mv a1, s2
    li a2, SZ_PM_ME
    call memcpy
    j Lcu_ret
Lcu_dnx:
    addi s5, s5, 1
    j Lcu_dl
Lcu_add:
    ld s5, OFF_CAT_CAP(s1)
    bltu s4, s5, Lcu_store
    bnez s5, Lcu_dbl
    li s5, 32
    j Lcu_grow
Lcu_dbl:
    slli s5, s5, 1
Lcu_grow:
    mv a0, s3
    li t0, SZ_PM_ME
    mul a1, s5, t0
    call realloc
    beqz a0, Lcu_ret
    mv s3, a0
    sd s3, OFF_CAT_ENT(s1)
    sd s5, OFF_CAT_CAP(s1)
Lcu_store:
    li t0, SZ_PM_ME
    mul t0, s4, t0
    add a0, s3, t0
    mv a1, s2
    li a2, SZ_PM_ME
    call memcpy
    addi s4, s4, 1
    sd s4, OFF_CAT_CNT(s1)
Lcu_ret:
    tail pm_ep_24

.p2align 2
l_me_init:
    mv t0, ra
    call pm_pro_24m
    mv s5, a4
    mv a0, s1
    li a1, SZ_PM_ME
    call pm_zero
    sw s2, OFF_ME_KIND(s1)
    sw s3, OFF_ME_CTXW(s1)
    sb s5, OFF_ME_ASRC(s1)
    addi a0, s1, OFF_ME_SRC
    mv a1, s4
    li a2, 16
    call pm_scpy_id
    tail pm_ep_24

.p2align 2
l_next_line:
    ld t0, 0(a2)
    bgeu t0, a1, Lnl_eof
    add t1, a0, t0
    sd t1, 0(a3)
    mv t2, t1
Lnl_l:
    bgeu t0, a1, Lnl_done
    add t3, a0, t0
    lbu t4, 0(t3)
    addi t0, t0, 1
    li t5, 0x0a
    beq t4, t5, Lnl_done
    add t2, a0, t0
    j Lnl_l
Lnl_done:
    sd t0, 0(a2)
    mv a0, t2
    ret
Lnl_eof:
    li a0, 0
    ret

.p2align 2
l_toml_sec_pfx:
    mv t0, ra
    call pm_pro_22m
    call pm_sp1
    mv a2, s3
    call strncmp
    bnez a0, Ltsp_0
    add a0, s1, s3
    call l_strip_quotes_cstr
    add a0, s1, s3
    tail pm_ep_22
Ltsp_0:
    tail pm_ep_22_0

.p2align 2
l_load_builtins:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -592
    li a0, CAT_S_BI_TBL
    call pm_sp
    mv s2, a0
Llb_l:
    lbu s3, 0(s2)
    addi s2, s2, 1
    beqz s3, Llb_done
    lbu s4, 0(s2)
    addi s2, s2, 1
    lhu s5, 0(s2)
    addi s2, s2, 2
    mv a0, sp
    mv a1, s3
    li t0, 1000
    mulw a2, s5, t0
    li a3, CAT_S_src_bi
    mv a4, s4
    call l_me_init
    lla s6, Lbi_flds
    li s7, 0
Llb_fl:
    lhu t0, 0(s6)
    lhu a2, 2(s6)
    addi s6, s6, 4
    add a0, sp, t0
    mv a1, s2
    call pm_scpy
    mv a0, s2
    call pm_cstr_next
    mv s2, a0
    addi s7, s7, 1
    li t0, 4
    bltu s7, t0, Llb_fl
    addi s2, s2, 1
    andi s2, s2, -2
    mv a0, s1
    mv a1, sp
    call l_cat_upsert
    j Llb_l
Llb_done:
    mv a0, s1
    call l_load_pi_providers
    tail pm_ep_26

.p2align 2
l_cat_aenv:
    mv t1, ra
    call pm_sp1
    mv ra, t1
    li a3, 128
    tail pm_auth_get_env

.p2align 2
l_load_pi_providers:
    mv t0, ra
    call pm_pro_24m
    addi sp, sp, -1216
    call pm_auth_provider_count
    mv s2, a0
    li s3, 0
Llpp_l:
    bgeu s3, s2, Llpp_done
    mv a0, s3
    addi a1, sp, 640
    call pm_auth_provider_get
    beqz a0, Llpp_nx
    lwu s4, (640 + OFF_PM_KIND)(sp)
    beqz s4, Llpp_nx
    lwu s5, (640 + OFF_PM_FLAGS)(sp)
    andi t0, s5, (PM_PFLAG_HONESTY_V | PM_PFLAG_UNSUP_V)
    bnez t0, Llpp_nx
    addi a0, sp, 32
    mv a1, s4
    lwu a2, (640 + OFF_PM_CTXW)(sp)
    li a3, CAT_S_src_bi
    li a4, 0
    call l_me_init
    addi a0, sp, (32 + OFF_ME_PROV)
    addi a1, sp, (640 + OFF_PM_ID)
    li a2, 48
    call pm_scpy
    addi a0, sp, (32 + OFF_ME_ID)
    addi a1, sp, (640 + OFF_PM_MODEL)
    li a2, 80
    call pm_scpy
    addi a0, sp, (32 + OFF_ME_ENVK)
    addi a1, sp, (640 + OFF_PM_ENVK)
    li a2, 48
    call pm_scpy
    andi t0, s5, PM_PFLAG_CF_GW_V
    beqz t0, Llpp_chk_cfa
    li t0, PM_AFLAG_CF_AIG_V
    sb t0, (32 + OFF_ME_PFLAGS)(sp)
    addi a0, sp, (640 + OFF_PM_ID)
    li a1, CAT_S_env_cfacct
    addi a2, sp, 960
    call l_cat_aenv
    beqz a0, Llpp_defurl
    addi a0, sp, (640 + OFF_PM_ID)
    li a1, CAT_S_env_cfgw
    addi a2, sp, 1088
    call l_cat_aenv
    beqz a0, Llpp_defurl
    addi a3, sp, 960
    addi a4, sp, 1088
    li a2, CAT_S_cfgw_fmt
    j Llpp_fmt
Llpp_chk_cfa:
    andi t0, s5, PM_PFLAG_CF_ACCT_V
    beqz t0, Llpp_chk_exu
    addi a0, sp, (640 + OFF_PM_ID)
    li a1, CAT_S_env_cfacct
    addi a2, sp, 960
    call l_cat_aenv
    beqz a0, Llpp_defurl
    addi a3, sp, 960
    li a2, CAT_S_cfw_fmt
    j Llpp_fmt
Llpp_chk_exu:
    andi t0, s5, PM_PFLAG_EXTRA_URL_V
    beqz t0, Llpp_defurl
    li t0, 4
    beq s4, t0, Llpp_azurl
    addi a0, sp, (640 + OFF_PM_ID)
    li a1, CAT_S_env_llurl
    addi a2, sp, 960
    call l_cat_aenv
    beqz a0, Llpp_defurl
    j Llpp_cp960
Llpp_azurl:
    addi a0, sp, (640 + OFF_PM_ID)
    li a1, CAT_S_env_azurl
    addi a2, sp, 960
    call l_cat_aenv
    bnez a0, Llpp_cp960
    addi a0, sp, (640 + OFF_PM_ID)
    li a1, CAT_S_env_azres
    addi a2, sp, 960
    call l_cat_aenv
    beqz a0, Llpp_defurl
    addi a3, sp, 960
    li a2, CAT_S_az_fmt
Llpp_fmt:
    addi a0, sp, (32 + OFF_ME_URL)
    li a1, 160
    call pm_snpr_id
    j Llpp_up
Llpp_cp960:
    addi a1, sp, 960
    j Llpp_cpurl
Llpp_defurl:
    addi a1, sp, (640 + OFF_PM_URL)
Llpp_cpurl:
    addi a0, sp, (32 + OFF_ME_URL)
    li a2, 160
    call pm_scpy
Llpp_up:
    mv a0, s1
    addi a1, sp, 32
    call l_cat_upsert
Llpp_nx:
    addi s3, s3, 1
    j Llpp_l
Llpp_done:
    tail pm_ep_24

.p2align 2
l_toml_unquote:
    mv t0, a0
Ltu_ws:
    bgeu t0, a1, Ltu_empty
    lbu t1, 0(t0)
    li t2, 0x20
    beq t1, t2, Ltu_ws1
    li t2, 0x09
    bne t1, t2, Ltu_q
Ltu_ws1:
    addi t0, t0, 1
    j Ltu_ws
Ltu_q:
    li t2, 0x22
    bne t1, t2, Ltu_bare
    addi t0, t0, 1
    mv t3, t0
Ltu_ql:
    bgeu t3, a1, Ltu_qend
    lbu t1, 0(t3)
    li t2, 0x22
    beq t1, t2, Ltu_qend
    addi t3, t3, 1
    j Ltu_ql
Ltu_qend:
    mv a0, a2
    mv a1, t0
    sub a2, t3, t0
    tail pm_scpy_n
Ltu_bare:
    mv t3, t0
Ltu_bl:
    bgeu t3, a1, Ltu_bend
    lbu t1, 0(t3)
    li t2, 0x23
    beq t1, t2, Ltu_bend
    li t2, 0x0d
    beq t1, t2, Ltu_bend
    li t2, 0x0a
    beq t1, t2, Ltu_bend
    addi t3, t3, 1
    j Ltu_bl
Ltu_bend:
    bleu t3, t0, Ltu_qend
    addi t4, t3, -1
    lbu t1, 0(t4)
    li t2, 0x20
    beq t1, t2, Ltu_btr
    li t2, 0x09
    bne t1, t2, Ltu_qend
Ltu_btr:
    mv t3, t4
    j Ltu_bend
Ltu_empty:
    sb zero, 0(a2)
    ret

.p2align 2
l_toml_parse_kv:
    mv t0, a0
Ltpk_ws:
    bgeu t0, a1, Ltpk_no
    lbu t1, 0(t0)
    li t2, 0x20
    beq t1, t2, Ltpk_ws1
    li t2, 0x09
    bne t1, t2, Ltpk_go
Ltpk_ws1:
    addi t0, t0, 1
    j Ltpk_ws
Ltpk_go:
    li t2, 0x23
    beq t1, t2, Ltpk_no
    li t2, 0x5b
    beq t1, t2, Ltpk_no
    mv t3, t0
Ltpk_eq:
    bgeu t3, a1, Ltpk_no
    lbu t1, 0(t3)
    li t2, 0x3d
    beq t1, t2, Ltpk_hit
    addi t3, t3, 1
    j Ltpk_eq
Ltpk_hit:
    mv t4, t3
Ltpk_kt:
    bleu t4, t0, Ltpk_kcp
    addi t5, t4, -1
    lbu t1, 0(t5)
    li t2, 0x20
    beq t1, t2, Ltpk_kt1
    li t2, 0x09
    bne t1, t2, Ltpk_kcp
Ltpk_kt1:
    mv t4, t5
    j Ltpk_kt
Ltpk_kcp:
    sub t5, t4, t0
    beqz t5, Ltpk_no
    li t6, 47
    bleu t5, t6, Ltpk_klen_ok
    mv t5, t6
Ltpk_klen_ok:
    li t6, 0
Ltpk_cl:
    bgeu t6, t5, Ltpk_ct
    add t2, t0, t6
    lbu t1, 0(t2)
    add t2, a2, t6
    sb t1, 0(t2)
    addi t6, t6, 1
    j Ltpk_cl
Ltpk_ct:
    add t2, a2, t6
    sb zero, 0(t2)
    addi a0, t3, 1
    mv a2, a3
    mv a3, a4
    addi sp, sp, -16
    sd ra, 0(sp)
    call l_toml_unquote
    ld ra, 0(sp)
    addi sp, sp, 16
    li a0, 1
    ret
Ltpk_no:
    li a0, 0
    ret

.p2align 2
l_toml_sec_name:
    mv t0, a0
Ltsn_ws:
    bgeu t0, a1, Ltsn_no
    lbu t1, 0(t0)
    li t2, 0x20
    beq t1, t2, Ltsn_w1
    li t2, 0x09
    bne t1, t2, Ltsn_chk
Ltsn_w1:
    addi t0, t0, 1
    j Ltsn_ws
Ltsn_chk:
    li t2, 0x5b
    bne t1, t2, Ltsn_no
    addi t0, t0, 1
    bgeu t0, a1, Ltsn_no
    lbu t1, 0(t0)
    li t2, 0x5b
    beq t1, t2, Ltsn_arr
    mv t3, t0
Ltsn_cl:
    bgeu t3, a1, Ltsn_no
    lbu t1, 0(t3)
    li t2, 0x5d
    beq t1, t2, Ltsn_hit
    addi t3, t3, 1
    j Ltsn_cl
Ltsn_hit:
    mv a0, a2
    mv a1, t0
    sub a2, t3, t0
    addi sp, sp, -16
    sd ra, 0(sp)
    call pm_scpy_n
    ld ra, 0(sp)
    addi sp, sp, 16
    li a0, 1
    ret
Ltsn_arr:
    sb zero, 0(a2)
    li a0, 2
    ret
Ltsn_no:
    li a0, 0
    ret

.p2align 2
l_strip_quotes_cstr:
    lbu t0, 0(a0)
    li t1, 0x22
    bne t0, t1, Lsqc_done
    li t2, 1
Lsqc_l:
    add t3, a0, t2
    lbu t0, 0(t3)
    beqz t0, Lsqc_t
    li t1, 0x22
    beq t0, t1, Lsqc_t
    sb t0, -1(t3)
    addi t2, t2, 1
    j Lsqc_l
Lsqc_t:
    add t3, a0, t2
    sb zero, -1(t3)
Lsqc_done:
    ret

.p2align 2
l_toml_kind_from_val:
    mv t0, ra
    call pm_pro_20
    li a1, CAT_S_anth
    call pm_sstrstr
    bnez a0, Ltkfv_1
    li a0, 2
    tail pm_ep_20
Ltkfv_1:
    li a0, 1
    tail pm_ep_20

.p2align 2
l_load_grok_toml:
    mv t0, ra
    call pm_pro_28m
    li t0, 8832
    sub sp, sp, t0
    li a0, CAT_S_grok_toml
    mv a1, sp
    call l_read_home_id
    beqz a0, Llgt_ret
    mv s2, a0
    ld s3, 0(sp)
    addi s4, sp, 1200
    mv a0, s4
    li a1, (SZ_GP * MAX_GP + SZ_GA * MAX_GA)
    call pm_zero
    li t0, (SZ_GP * MAX_GP)
    add s5, s4, t0
    addi a0, sp, 1024
    li a1, 176
    call pm_zero
    sd zero, 8(sp)
    li s6, 0
    li s7, -1
    sd zero, 40(sp)
Llgt_p1:
    mv a0, s2
    mv a1, s3
    addi a2, sp, 40
    addi a3, sp, 48
    call l_next_line
    beqz a0, Llgt_p2_init
    mv s10, a0
    ld s9, 48(sp)
    mv a0, s9
    mv a1, s10
    addi a2, sp, 64
    li a3, 128
    call l_toml_sec_name
    beqz a0, Llgt_p1_kv
    li s6, 0
    li s7, -1
    li t0, 2
    beq a0, t0, Llgt_p1
    addi a0, sp, 64
    li a1, CAT_S_sec_models
    call pm_scmp
    bnez a0, Llgt_p1_mp
    li s6, 1
    j Llgt_p1
Llgt_p1_mp:
    addi a0, sp, 64
    li a1, CAT_S_sec_mprov
    li a2, 16
    call l_toml_sec_pfx
    beqz a0, Llgt_p1_ap
    li a1, 0x2e
    call strchr
    bnez a0, Llgt_p1
    lwu t0, 8(sp)
    li t1, MAX_GP
    bgeu t0, t1, Llgt_p1
    mv s7, t0
    addi t0, t0, 1
    sw t0, 8(sp)
    li t1, SZ_GP
    mul t1, s7, t1
    add s9, s4, t1
    addi a0, s9, OFF_GP_NAME
    addi a1, sp, 80
    li a2, 48
    call pm_scpy
    li t0, 2
    sw t0, OFF_GP_KIND(s9)
    li s6, 2
    j Llgt_p1
Llgt_p1_ap:
    addi a0, sp, 64
    li a1, CAT_S_sec_aprov
    li a2, 14
    call l_toml_sec_pfx
    beqz a0, Llgt_p1
    lwu t0, 12(sp)
    li t1, MAX_GA
    bgeu t0, t1, Llgt_p1
    mv s7, t0
    addi t0, t0, 1
    sw t0, 12(sp)
    li t1, SZ_GA
    mul t1, s7, t1
    add s9, s5, t1
    addi a0, s9, OFF_GA_NAME
    addi a1, sp, 78
    li a2, 48
    call pm_scpy
    li s6, 3
    j Llgt_p1
Llgt_p1_kv:
    beqz s6, Llgt_p1
    mv a0, s9
    mv a1, s10
    addi a2, sp, 192
    addi a3, sp, 240
    li a4, 192
    call l_toml_parse_kv
    beqz a0, Llgt_p1
    li t0, 1
    bne s6, t0, Llgt_p1_kv2
    addi a0, sp, 192
    li a1, CAT_S_k_def
    call pm_scmp
    bnez a0, Llgt_p1
    addi a0, sp, 1024
    addi a1, sp, 240
    li a2, 80
    call pm_scpy
    j Llgt_p1
Llgt_p1_kv2:
    li t0, 2
    bne s6, t0, Llgt_p1_kv3
    li t1, SZ_GP
    mul t1, s7, t1
    add s9, s4, t1
    addi a0, sp, 192
    li a1, CAT_S_P1_KEYS
    call pm_cstr_table_match
    beqz a0, Llgt_p1_bu
    li t0, 1
    beq a0, t0, Llgt_p1_ek
    li t0, 2
    bne a0, t0, Llgt_p1
    addi a0, sp, 240
    call l_toml_kind_from_val
    sw a0, OFF_GP_KIND(s9)
    j Llgt_p1
Llgt_p1_bu:
    addi a0, s9, OFF_GP_URL
    li a2, 160
    j Llgt_p1_cpv
Llgt_p1_ek:
    addi a0, s9, OFF_GP_ENVK
    li a2, 48
Llgt_p1_cpv:
    addi a1, sp, 240
    call pm_scpy
    j Llgt_p1
Llgt_p1_kv3:
    addi a0, sp, 192
    li a1, CAT_S_k_cmd
    call pm_scmp
    bnez a0, Llgt_p1
    li t1, SZ_GA
    mul t1, s7, t1
    add s9, s5, t1
    addi a0, s9, OFF_GA_CMD
    li a2, 128
    j Llgt_p1_cpv
Llgt_p2_init:
    li s6, 0
    li s7, 0
    sd zero, 40(sp)
    addi a0, sp, 432
    li a1, SZ_PM_ME
    call pm_zero
    sb zero, 1104(sp)
    sb zero, 1152(sp)
Llgt_p2:
    mv a0, s2
    mv a1, s3
    addi a2, sp, 40
    addi a3, sp, 48
    call l_next_line
    beqz a0, Llgt_p2_eof
    mv s10, a0
    ld s9, 48(sp)
    mv a0, s9
    mv a1, s10
    addi a2, sp, 64
    li a3, 128
    call l_toml_sec_name
    beqz a0, Llgt_p2_kv
    sw a0, 16(sp)
    beqz s6, Llgt_p2_newsec
    call l_grok_flush_cur
Llgt_p2_newsec:
    li s6, 0
    li s7, 0
    lw a0, 16(sp)
    li t0, 2
    beq a0, t0, Llgt_p2
    addi a0, sp, 64
    li a1, CAT_S_sec_mod
    li a2, 6
    call l_toml_sec_pfx
    beqz a0, Llgt_p2
    addi a0, sp, 432
    li a1, 0
    li a2, 200000
    li a3, CAT_S_src_grok
    li a4, PM_AUTH_GROK_TOML_V
    call l_me_init
    addi a0, sp, (432 + OFF_ME_ID)
    addi a1, sp, 70
    li a2, 80
    call pm_scpy
    sb zero, 1104(sp)
    sb zero, 1152(sp)
    li s6, 1
    j Llgt_p2
Llgt_p2_kv:
    beqz s6, Llgt_p2
    mv a0, s9
    mv a1, s10
    addi a2, sp, 192
    addi a3, sp, 240
    li a4, 192
    call l_toml_parse_kv
    beqz a0, Llgt_p2
    addi a0, sp, 192
    li a1, CAT_S_P2_KEYS
    call pm_cstr_table_match
    bltz a0, Llgt_p2
    beqz a0, Llgt_p2_hid
    addi t0, a0, -1
    li t1, 5
    bltu t0, t1, Llgt_p2_tbl
    li t1, 6
    beq a0, t1, Llgt_p2_kctx
    li t1, 7
    bne a0, t1, Llgt_p2
    addi a0, sp, 240
    call l_toml_kind_from_val
    sw a0, (432 + OFF_ME_KIND)(sp)
    j Llgt_p2
Llgt_p2_hid:
    addi a0, sp, 240
    li a1, CAT_S_true
    call pm_scmp
    bnez a0, Llgt_p2
    li s7, 1
    j Llgt_p2
Llgt_p2_tbl:
    lla t1, Lp2_flds
    slli t0, t0, 2
    add t1, t1, t0
    lhu t2, 0(t1)
    lhu a2, 2(t1)
    add a0, sp, t2
    addi a1, sp, 240
    call pm_scpy
    j Llgt_p2
Llgt_p2_kctx:
    addi a0, sp, 240
    call atol
    beqz a0, Llgt_p2
    sw a0, (432 + OFF_ME_CTXW)(sp)
    j Llgt_p2
Llgt_p2_eof:
    beqz s6, Llgt_free
    call l_grok_flush_cur
Llgt_free:
    mv a0, s2
    mv a1, s3
    call pm_zero_free
Llgt_ret:
    tail pm_ep_28

.p2align 2
l_grok_flush_cur:
    addi sp, sp, -32
    sd s0, 0(sp)
    sd ra, 8(sp)
    sd s9, 16(sp)
    sd s10, 24(sp)
    bnez s7, Lgfc_ret
    addi s9, sp, 32
    lbu t0, 1104(s9)
    beqz t0, Lgfc_chk_ap
    addi a0, s9, (432 + OFF_ME_PROV)
    addi a1, s9, 1104
    li a2, 48
    call pm_scpy
    lwu s10, 8(s9)
    li t0, 0
Lgfc_pl:
    bgeu t0, s10, Lgfc_chk_ap
    sw t0, 24(s9)
    li t1, SZ_GP
    mul t2, t0, t1
    add t2, t2, s4
    sd t2, 32(s9)
    addi a0, t2, OFF_GP_NAME
    addi a1, s9, 1104
    call strcmp
    bnez a0, Lgfc_pnx
    ld t2, 32(s9)
    lbu t3, (432 + OFF_ME_URL)(s9)
    bnez t3, Lgfc_pe
    addi a0, s9, (432 + OFF_ME_URL)
    addi a1, t2, OFF_GP_URL
    li a2, 160
    call pm_scpy
Lgfc_pe:
    ld t2, 32(s9)
    lbu t3, (432 + OFF_ME_ENVK)(s9)
    bnez t3, Lgfc_pk
    addi a0, s9, (432 + OFF_ME_ENVK)
    addi a1, t2, OFF_GP_ENVK
    li a2, 48
    call pm_scpy
Lgfc_pk:
    lw t3, (432 + OFF_ME_KIND)(s9)
    bnez t3, Lgfc_chk_ap
    ld t2, 32(s9)
    lw t3, OFF_GP_KIND(t2)
    sw t3, (432 + OFF_ME_KIND)(s9)
    j Lgfc_chk_ap
Lgfc_pnx:
    lwu t0, 24(s9)
    addi t0, t0, 1
    j Lgfc_pl
Lgfc_chk_ap:
    lbu t0, 1152(s9)
    beqz t0, Lgfc_defp
    lbu t1, (432 + OFF_ME_PROV)(s9)
    bnez t1, Lgfc_ap_find
    addi a0, s9, (432 + OFF_ME_PROV)
    addi a1, s9, 1152
    li a2, 48
    call pm_scpy
Lgfc_ap_find:
    lwu s10, 12(s9)
    li t0, 0
Lgfc_al:
    bgeu t0, s10, Lgfc_defp
    sw t0, 24(s9)
    li t1, SZ_GA
    mul t2, t0, t1
    add t2, t2, s5
    sd t2, 32(s9)
    addi a0, t2, OFF_GA_NAME
    addi a1, s9, 1152
    call strcmp
    bnez a0, Lgfc_anx
    ld t2, 32(s9)
    addi a0, s9, (432 + OFF_ME_ACMD)
    addi a1, t2, OFF_GA_CMD
    li a2, 128
    call pm_scpy
    li t3, PM_AUTH_GROK_CMD_V
    sb t3, (432 + OFF_ME_ASRC)(s9)
    j Lgfc_defp
Lgfc_anx:
    lwu t0, 24(s9)
    addi t0, t0, 1
    j Lgfc_al
Lgfc_defp:
    lw t0, (432 + OFF_ME_KIND)(s9)
    bnez t0, Lgfc_defp2
    li t0, 2
    sw t0, (432 + OFF_ME_KIND)(s9)
Lgfc_defp2:
    lbu t0, (432 + OFF_ME_PROV)(s9)
    bnez t0, Lgfc_chkdef
    addi a0, s9, (432 + OFF_ME_PROV)
    li a1, CAT_S_src_grok
    li a2, 48
    call pm_scpy_id
Lgfc_chkdef:
    lbu t0, 1024(s9)
    beqz t0, Lgfc_up
    addi a0, s9, (432 + OFF_ME_ID)
    addi a1, s9, 1024
    call strcmp
    bnez a0, Lgfc_up
    li t0, 1
    sb t0, (432 + OFF_ME_DEF)(s9)
Lgfc_up:
    mv a0, s1
    addi a1, s9, 432
    call l_cat_upsert
Lgfc_ret:
    ld s9, 16(sp)
    ld s10, 24(sp)
    ld s0, 0(sp)
    ld ra, 8(sp)
    addi sp, sp, 32
    ret

.p2align 2
l_has_substr_id:
    mv t0, ra
    call pm_pro_22m
    mv a0, s3
    call pm_sp
    mv a2, a0
    mv a0, s1
    mv a1, s2
    mv a3, s4
    call pm_neon_find_substr
    tail pm_ep_22

.p2align 2
l_load_opencode_cfg:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -720
    mv a0, s2
    mv a1, sp
    call l_read_home_file
    beqz a0, Lloc_ret
    mv s2, a0
    ld s3, 0(sp)
    mv a0, s2
    mv a1, s3
    call l_strip_jsonc
    addi a0, sp, 16
    li a1, 0x20000
    mv a2, s2
    mv a3, s3
    call pm_parse_json_obj
    mv s4, a0
    beqz s4, Lloc_clean
    mv a0, s4
    li a1, CAT_S_j_prov
    call pm_jog
    mv s5, a0
    beqz s5, Lloc_clean
    lw t0, OFF_JVAL_TYPE(s5)
    li t1, 5
    bne t0, t1, Lloc_clean
    ld s6, OFF_JVAL_OBJ_ENTRIES(s5)
    ld s7, OFF_JVAL_OBJ_COUNT(s5)
    li s8, 0
Lloc_pl:
    bgeu s8, s7, Lloc_clean
    slli t0, s8, 1
    add t0, t0, s8
    slli t0, t0, 3
    add s9, s6, t0
    ld s10, OFF_JKV_VAL(s9)
    beqz s10, Lloc_pnx
    lw t0, OFF_JVAL_TYPE(s10)
    li t1, 5
    bne t0, t1, Lloc_pnx
    sd zero, 48(sp)
    sd zero, 56(sp)
    mv a0, s10
    li a1, CAT_S_j_opts
    call pm_jog
    beqz a0, Lloc_p_api
    li a1, CAT_S_j_bURL
    addi a2, sp, 48
    call pm_jgs
    bnez a0, Lloc_p_mods
Lloc_p_api:
    mv a0, s10
    li a1, CAT_S_j_api
    addi a2, sp, 48
    call pm_jgs
    beqz a0, Lloc_pnx
Lloc_p_mods:
    li t0, 2
    sw t0, 64(sp)
    sd zero, 72(sp)
    sd zero, 80(sp)
    mv a0, s10
    li a1, CAT_S_j_npm
    addi a2, sp, 72
    call pm_jgs
    beqz a0, Lloc_getm
    ld a0, 72(sp)
    ld a1, 80(sp)
    li a2, CAT_S_anth
    li a3, 9
    call l_has_substr_id
    bltz a0, Lloc_getm
    li t0, 1
    sw t0, 64(sp)
Lloc_getm:
    mv a0, s10
    li a1, CAT_S_j_mods
    call pm_jog
    beqz a0, Lloc_pnx
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 5
    bne t0, t1, Lloc_pnx
    ld t0, OFF_JVAL_OBJ_ENTRIES(a0)
    ld t1, OFF_JVAL_OBJ_COUNT(a0)
    sd t0, 88(sp)
    sd t1, 96(sp)
    sd zero, 104(sp)
Lloc_ml:
    ld t0, 88(sp)
    ld t1, 96(sp)
    ld t2, 104(sp)
    bgeu t2, t1, Lloc_pnx
    slli t3, t2, 1
    add t3, t3, t2
    slli t3, t3, 3
    add t3, t0, t3
    sd t3, 112(sp)
    addi a0, sp, 128
    lwu a1, 64(sp)
    li a2, 200000
    li a3, CAT_S_src_oc
    li a4, PM_AUTH_OPENCODE_V
    call l_me_init
    addi a0, sp, (128 + OFF_ME_PROV)
    ld a1, OFF_JKV_KEY(s9)
    ld a2, (OFF_JKV_KEY + 8)(s9)
    li a3, 48
    call pm_scpy_n
    ld t3, 112(sp)
    addi a0, sp, (128 + OFF_ME_ID)
    ld a1, OFF_JKV_KEY(t3)
    ld a2, (OFF_JKV_KEY + 8)(t3)
    li a3, 80
    call pm_scpy_n
    addi a0, sp, (128 + OFF_ME_URL)
    ld a1, 48(sp)
    ld a2, 56(sp)
    li a3, 160
    call pm_scpy_n
    mv a0, s1
    addi a1, sp, 128
    call l_cat_upsert
    ld t2, 104(sp)
    addi t2, t2, 1
    sd t2, 104(sp)
    j Lloc_ml
Lloc_pnx:
    addi s8, s8, 1
    j Lloc_pl
Lloc_clean:
    addi a0, sp, 16
    call pm_arena_destroy
    mv a0, s2
    call free
Lloc_ret:
    tail pm_ep_28

.p2align 2
l_load_opencode_slice:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -720
    mv s5, a4
    mv a0, s4
    call pm_sp
    mv s4, a0
    call strlen
    mv s6, a0
    mv a0, s2
    mv a1, s3
    mv a2, s4
    mv a3, s6
    call pm_neon_find_substr
    bltz a0, Llos_ret
    add s6, a0, s6
    addi s6, s6, -1
    add s2, s2, s6
    sub s3, s3, s6
    mv a0, s2
    mv a1, s3
    call l_json_obj_span
    beqz a0, Llos_ret
    mv s3, a0
    addi a0, sp, 16
    li a1, 0x100000
    mv a2, s2
    mv a3, s3
    call pm_parse_json_obj
    mv s7, a0
    beqz s7, Llos_clean
    sd zero, 48(sp)
    sd zero, 56(sp)
    mv a0, s7
    li a1, CAT_S_j_api
    addi a2, sp, 48
    call pm_jgs
    mv a0, s7
    li a1, CAT_S_j_mods
    call pm_jog
    beqz a0, Llos_clean
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 5
    bne t0, t1, Llos_clean
    ld s8, OFF_JVAL_OBJ_ENTRIES(a0)
    ld s9, OFF_JVAL_OBJ_COUNT(a0)
    li s10, 0
Llos_ml:
    bgeu s10, s9, Llos_clean
    slli t0, s10, 1
    add t0, t0, s10
    slli t0, t0, 3
    add t0, s8, t0
    ld t1, OFF_JKV_VAL(t0)
    beqz t1, Llos_mnx
    lw t2, OFF_JVAL_TYPE(t1)
    li t3, 5
    bne t2, t3, Llos_mnx
    sd t0, 64(sp)
    sd t1, 72(sp)
    addi a0, sp, 128
    li a1, 2
    li a2, 200000
    li a3, CAT_S_src_oc
    li a4, PM_AUTH_OPENCODE_V
    call l_me_init
    addi a0, sp, (128 + OFF_ME_PROV)
    mv a1, s5
    li a2, 48
    call pm_scpy_id
    ld t0, 64(sp)
    addi a0, sp, (128 + OFF_ME_ID)
    ld a1, OFF_JKV_KEY(t0)
    ld a2, (OFF_JKV_KEY + 8)(t0)
    li a3, 80
    call pm_scpy_n
    addi a0, sp, (128 + OFF_ME_URL)
    ld a1, 48(sp)
    ld a2, 56(sp)
    li a3, 160
    call pm_scpy_n
    addi a0, sp, (128 + OFF_ME_ENVK)
    li a1, CAT_S_env_oc
    li a2, 48
    call pm_scpy_id
    ld a0, 72(sp)
    li a1, CAT_S_j_prov
    call pm_jog
    beqz a0, Llos_lim
    sd a0, 80(sp)
    sd zero, 88(sp)
    sd zero, 96(sp)
    li a1, CAT_S_j_npm
    addi a2, sp, 88
    call pm_jgs
    beqz a0, Llos_mp_api
    ld a0, 88(sp)
    ld a1, 96(sp)
    li a2, CAT_S_goog
    li a3, 6
    call l_has_substr_id
    bgez a0, Llos_mnx
    ld a0, 88(sp)
    ld a1, 96(sp)
    li a2, CAT_S_anth
    li a3, 9
    call l_has_substr_id
    bltz a0, Llos_mp_api
    li t0, 1
    sw t0, (128 + OFF_ME_KIND)(sp)
Llos_mp_api:
    ld a0, 80(sp)
    sd zero, 88(sp)
    sd zero, 96(sp)
    li a1, CAT_S_j_api
    addi a2, sp, 88
    call pm_jgs
    beqz a0, Llos_lim
    addi a0, sp, (128 + OFF_ME_URL)
    ld a1, 88(sp)
    ld a2, 96(sp)
    li a3, 160
    call pm_scpy_n
Llos_lim:
    ld a0, 72(sp)
    li a1, CAT_S_j_lim
    call pm_jog
    beqz a0, Llos_up
    sd a0, 80(sp)
    li a1, CAT_S_j_out
    addi a2, sp, 104
    call pm_jgn
    beqz a0, Llos_lim_ctx
    fld fa0, 104(sp)
    fcvt.d.w ft0, zero
    feq.d t0, fa0, ft0
    bnez t0, Llos_mnx
Llos_lim_ctx:
    ld a0, 80(sp)
    li a1, CAT_S_j_ctx
    addi a2, sp, 104
    call pm_jgn
    beqz a0, Llos_up
    fld fa0, 104(sp)
    fcvt.l.d t0, fa0, rtz
    li t1, 1000
    blt t0, t1, Llos_up
    sw t0, (128 + OFF_ME_CTXW)(sp)
Llos_up:
    mv a0, s1
    addi a1, sp, 128
    call l_cat_upsert
Llos_mnx:
    addi s10, s10, 1
    j Llos_ml
Llos_clean:
    addi a0, sp, 16
    call pm_arena_destroy
Llos_ret:
    tail pm_ep_28

.p2align 2
l_load_opencode:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -32
    li a0, CAT_S_OC_CFGS
    call pm_sp
    mv s2, a0
Llo_cl:
    lbu t0, 0(s2)
    beqz t0, Llo_cache
    mv a0, s1
    mv a1, s2
    call l_load_opencode_cfg
    mv a0, s2
    call pm_cstr_next
    mv s2, a0
    j Llo_cl
Llo_cache:
    li a0, CAT_S_oc_cache
    mv a1, sp
    call l_read_home_id
    beqz a0, Llo_done
    mv s2, a0
    ld s3, 0(sp)
    mv a0, s1
    mv a1, s2
    mv a2, s3
    li a3, CAT_S_sl_oc
    li a4, CAT_S_p_oc
    call l_load_opencode_slice
    mv a0, s1
    mv a1, s2
    mv a2, s3
    li a3, CAT_S_sl_ocgo
    li a4, CAT_S_p_ocgo
    call l_load_opencode_slice
    mv a0, s2
    call free
Llo_done:
    tail pm_ep_22

.p2align 2
l_load_pi_models:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -768
    mv a0, sp
    call l_read_pi_models_file
    beqz a0, Llpm_ret
    mv s2, a0
    ld s3, 0(sp)
    addi a0, sp, 16
    li a1, 0x40000
    mv a2, s2
    mv a3, s3
    call pm_parse_json_obj
    mv s4, a0
    beqz s4, Llpm_clean
    mv a0, s4
    li a1, CAT_S_j_provs
    call pm_jog
    mv s5, a0
    beqz s5, Llpm_clean
    lw t0, OFF_JVAL_TYPE(s5)
    li t1, 5
    bne t0, t1, Llpm_clean
    ld s6, OFF_JVAL_OBJ_ENTRIES(s5)
    ld s7, OFF_JVAL_OBJ_COUNT(s5)
    li s8, 0
Llpm_pl:
    bgeu s8, s7, Llpm_clean
    slli t0, s8, 1
    add t0, t0, s8
    slli t0, t0, 3
    add s9, s6, t0
    ld s10, OFF_JKV_VAL(s9)
    beqz s10, Llpm_pnx
    lw t0, OFF_JVAL_TYPE(s10)
    li t1, 5
    bne t0, t1, Llpm_pnx
    sd zero, 48(sp)
    sd zero, 56(sp)
    mv a0, s10
    li a1, CAT_S_j_bUrl
    addi a2, sp, 48
    call pm_jgs
    beqz a0, Llpm_pnx
    li t0, 2
    sw t0, 64(sp)
    sd zero, 72(sp)
    sd zero, 80(sp)
    mv a0, s10
    li a1, CAT_S_j_api
    addi a2, sp, 72
    call pm_jgs
    beqz a0, Llpm_ek
    ld a0, 72(sp)
    ld a1, 80(sp)
    li a2, CAT_S_anth
    li a3, 9
    call l_has_substr_id
    bltz a0, Llpm_ek
    li t0, 1
    sw t0, 64(sp)
Llpm_ek:
    sd zero, 72(sp)
    sd zero, 80(sp)
    mv a0, s10
    li a1, CAT_S_j_akey
    addi a2, sp, 72
    call pm_jgs
    beqz a0, Llpm_ms
    ld a0, 72(sp)
    ld a1, 80(sp)
    call l_is_env_name
    bnez a0, Llpm_ms
    sd zero, 72(sp)
    sd zero, 80(sp)
Llpm_ms:
    mv a0, s10
    li a1, CAT_S_j_mods
    call pm_jog
    beqz a0, Llpm_pnx
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 4
    bne t0, t1, Llpm_pnx
    ld t0, OFF_JVAL_ARR_ITEMS(a0)
    ld t1, OFF_JVAL_ARR_COUNT(a0)
    sd t0, 88(sp)
    sd t1, 96(sp)
    sd zero, 104(sp)
Llpm_ml:
    ld t0, 88(sp)
    ld t1, 96(sp)
    ld t2, 104(sp)
    bgeu t2, t1, Llpm_pnx
    slli t3, t2, 3
    add t3, t0, t3
    ld t3, 0(t3)
    beqz t3, Llpm_mnx
    lw t4, OFF_JVAL_TYPE(t3)
    li t5, 5
    bne t4, t5, Llpm_mnx
    sd t3, 112(sp)
    sd zero, 128(sp)
    sd zero, 136(sp)
    mv a0, t3
    li a1, CAT_S_j_id
    addi a2, sp, 128
    call pm_jgs
    beqz a0, Llpm_mnx
    addi a0, sp, 144
    lwu a1, 64(sp)
    li a2, 200000
    li a3, CAT_S_src_pi
    li a4, PM_AUTH_PI_MODELS_V
    call l_me_init
    addi a0, sp, (144 + OFF_ME_PROV)
    ld a1, OFF_JKV_KEY(s9)
    ld a2, (OFF_JKV_KEY + 8)(s9)
    li a3, 48
    call pm_scpy_n
    addi a0, sp, (144 + OFF_ME_ID)
    ld a1, 128(sp)
    ld a2, 136(sp)
    li a3, 80
    call pm_scpy_n
    addi a0, sp, (144 + OFF_ME_URL)
    ld a1, 48(sp)
    ld a2, 56(sp)
    li a3, 160
    call pm_scpy_n
    ld a1, 72(sp)
    ld a2, 80(sp)
    beqz a1, Llpm_noek
    addi a0, sp, (144 + OFF_ME_ENVK)
    li a3, 48
    call pm_scpy_n
Llpm_noek:
    ld a0, 112(sp)
    li a1, CAT_S_j_ctxw
    addi a2, sp, 120
    call pm_jgn
    beqz a0, Llpm_up
    fld fa0, 120(sp)
    fcvt.l.d t0, fa0, rtz
    li t1, 1000
    blt t0, t1, Llpm_up
    sw t0, (144 + OFF_ME_CTXW)(sp)
Llpm_up:
    mv a0, s1
    addi a1, sp, 144
    call l_cat_upsert
Llpm_mnx:
    ld t2, 104(sp)
    addi t2, t2, 1
    sd t2, 104(sp)
    j Llpm_ml
Llpm_pnx:
    addi s8, s8, 1
    j Llpm_pl
Llpm_clean:
    addi a0, sp, 16
    call pm_arena_destroy
    mv a0, s2
    mv a1, s3
    call pm_zero_free
Llpm_ret:
    tail pm_ep_28

.globl pm_catalog_init
.p2align 2
pm_catalog_init:
    mv t0, ra
    call pm_pro_20m
    call pm_str_ensure
    mv a0, s1
    li a1, SZ_PM_CAT
    call pm_zero
    mv a0, s1
    call l_load_builtins
    mv a0, s1
    call l_load_grok_toml
    mv a0, s1
    call l_load_opencode
    mv a0, s1
    call l_load_pi_models
    tail pm_ep_20

.globl pm_catalog_free
.p2align 2
pm_catalog_free:
    mv t0, ra
    call pm_pro_20m
    ld a0, OFF_CAT_ENT(s1)
    beqz a0, Lcf_z
    call free
Lcf_z:
    mv a0, s1
    li a1, SZ_PM_CAT
    call pm_zero
    tail pm_ep_20

.globl pm_catalog_global
.p2align 2
pm_catalog_global:
    mv t0, ra
    call pm_pro_20
    lla s1, Lg_cat_init
    lw t0, 0(s1)
    bnez t0, Lcg_ret
    li t0, 1
    sw t0, 0(s1)
    lla a0, Lg_cat
    call pm_catalog_init
Lcg_ret:
    lla a0, Lg_cat
    tail pm_ep_20

.globl pm_catalog_reset_global
.p2align 2
pm_catalog_reset_global:
    mv t0, ra
    call pm_pro_20
    lla s1, Lg_cat_init
    lw t0, 0(s1)
    beqz t0, Lcrg_done
    sw zero, 0(s1)
    lla a0, Lg_cat
    call pm_catalog_free
Lcrg_done:
    tail pm_ep_20

.p2align 2
l_prov_matches:
    mv t0, ra
    call pm_pro_22m
    beqz s2, Lpm_yes
    lbu t0, 0(s2)
    beqz t0, Lpm_yes
    addi a0, s1, OFF_ME_PROV
    mv a1, s2
    call strcasecmp
    beqz a0, Lpm_yes
    addi a0, s1, OFF_ME_SRC
    mv a1, s2
    call strcasecmp
    beqz a0, Lpm_yes
    mv a0, s2
    li a1, CAT_S_src_grok
    call pm_scasecmp
    bnez a0, Lpm_no
    addi a0, s1, OFF_ME_PROV
    li a1, CAT_S_p_xai
    call pm_scasecmp
    beqz a0, Lpm_yes
Lpm_no:
    tail pm_ep_22_0
Lpm_yes:
    tail pm_ep_22_1

.globl pm_catalog_find
.p2align 2
pm_catalog_find:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -144
    call pm_str_ensure
    beqz s1, Lcfi_null
    ld s4, OFF_CAT_ENT(s1)
    ld s5, OFF_CAT_CNT(s1)
    beqz s5, Lcfi_null
    mv s6, s2
    mv s7, s3
    beqz s7, Lcfi_loop_init
    mv a0, s7
    li a1, 0x2f
    call strchr
    beqz a0, Lcfi_loop_init
    sub t0, a0, s7
    beqz t0, Lcfi_loop_init
    li t1, 47
    bltu t1, t0, Lcfi_loop_init
    sd a0, 128(sp)
    mv a0, sp
    mv a1, s7
    mv a2, t0
    li a3, 48
    call pm_scpy_n
    ld t0, 128(sp)
    addi s8, t0, 1
    li s9, 0
Lcfi_spl:
    bgeu s9, s5, Lcfi_loop_init
    li t0, SZ_PM_ME
    mul t0, s9, t0
    add s10, s4, t0
    addi a0, s10, OFF_ME_PROV
    mv a1, sp
    call strcasecmp
    bnez a0, Lcfi_sp_nx
    addi a0, s10, OFF_ME_ID
    mv a1, s8
    call strcasecmp
    beqz a0, Lcfi_hit28
    addi a0, s10, OFF_ME_WIRE
    mv a1, s8
    call strcasecmp
    beqz a0, Lcfi_hit28
Lcfi_sp_nx:
    addi s9, s9, 1
    j Lcfi_spl
Lcfi_loop_init:
    li s8, 0
    li s1, 0
    li s9, 0
Lcfi_l1:
    bgeu s9, s5, Lcfi_chk_fb
    li t0, SZ_PM_ME
    mul t0, s9, t0
    add s10, s4, t0
    mv a0, s10
    mv a1, s6
    call l_prov_matches
    beqz a0, Lcfi_l1_nx
    beqz s7, Lcfi_nomod
    lbu t0, 0(s7)
    beqz t0, Lcfi_nomod
    addi a0, s10, OFF_ME_ID
    mv a1, s7
    call strcasecmp
    beqz a0, Lcfi_id_hit
    addi a0, s10, OFF_ME_WIRE
    mv a1, s7
    call strcasecmp
    bnez a0, Lcfi_l1_nx
    li s2, 1
    j Lcfi_score
Lcfi_id_hit:
    li s2, 3
Lcfi_score:
    addi a0, s10, OFF_ME_SRC
    li a1, CAT_S_src_bi
    call pm_scmp
    beqz a0, Lcfi_sc_cmp
    addi s2, s2, 1
Lcfi_sc_cmp:
    bleu s2, s1, Lcfi_l1_nx
    mv s1, s2
    mv s8, s10
    j Lcfi_l1_nx
Lcfi_nomod:
    beqz s6, Lcfi_l1_nx
    lbu t0, 0(s6)
    beqz t0, Lcfi_l1_nx
    lbu t0, OFF_ME_DEF(s10)
    bnez t0, Lcfi_hit28
    bnez s8, Lcfi_l1_nx
    mv s8, s10
Lcfi_l1_nx:
    addi s9, s9, 1
    j Lcfi_l1
Lcfi_chk_fb:
    mv a0, s8
    tail pm_ep_28
Lcfi_hit28:
    mv a0, s10
    tail pm_ep_28
Lcfi_null:
    tail pm_ep_28_0

.globl pm_catalog_apply_cfg
.p2align 2
pm_catalog_apply_cfg:
    mv t0, ra
    call pm_pro_24m
    beqz s2, Lcac_no
    call pm_str_ensure
    ld s3, OFF_PCFG_PNAME(s2)
    ld s4, OFF_PCFG_MODEL(s2)
    beqz s3, Lcac_lookup
    mv a0, s3
    li a1, CAT_S_anth
    call pm_scasecmp
    bnez a0, Lcac_chk_oai
    li t0, 1
    sw t0, OFF_PCFG_KIND(s2)
    j Lcac_lookup
Lcac_chk_oai:
    mv a0, s3
    li a1, CAT_S_oai
    call pm_scasecmp
    bnez a0, Lcac_lookup
    li t0, 2
    sw t0, OFF_PCFG_KIND(s2)
Lcac_lookup:
    bnez s3, Lcac_do_find
    beqz s4, Lcac_no
Lcac_do_find:
    mv a0, s1
    mv a1, s3
    mv a2, s4
    call pm_catalog_find
    mv s5, a0
    beqz s5, Lcac_no
    lw t0, OFF_PCFG_KIND(s2)
    bnez t0, Lcac_url
    lw t0, OFF_ME_KIND(s5)
    sw t0, OFF_PCFG_KIND(s2)
Lcac_url:
    ld t0, OFF_PCFG_URL(s2)
    bnez t0, Lcac_mod
    addi t0, s5, OFF_ME_URL
    sd t0, OFF_PCFG_URL(s2)
Lcac_mod:
    addi t0, s5, OFF_ME_WIRE
    sd t0, OFF_PCFG_MODEL(s2)
    addi t0, s5, OFF_ME_PROV
    sd t0, OFF_PCFG_PNAME(s2)
    ld t0, OFF_PCFG_KEYENV(s2)
    bnez t0, Lcac_acmd
    lbu t1, OFF_ME_ENVK(s5)
    beqz t1, Lcac_acmd
    addi t0, s5, OFF_ME_ENVK
    sd t0, OFF_PCFG_KEYENV(s2)
Lcac_acmd:
    lbu t1, OFF_ME_ACMD(s5)
    beqz t1, Lcac_ctx
    addi t0, s5, OFF_ME_ACMD
    sd t0, OFF_PCFG_ACMD(s2)
Lcac_ctx:
    lw t0, OFF_ME_CTXW(s5)
    sw t0, OFF_PCFG_CTXW(s2)
    lbu t0, OFF_ME_ASRC(s5)
    sb t0, OFF_PCFG_ASRC(s2)
    lbu t0, OFF_PCFG_AFLAGS(s2)
    andi t0, t0, PM_AFLAG_CLI_ENV_V
    lbu t1, OFF_ME_PFLAGS(s5)
    or t0, t0, t1
    sb t0, OFF_PCFG_AFLAGS(s2)
    tail pm_ep_24_1
Lcac_no:
    tail pm_ep_24_0

.p2align 2
l_run_auth_cmd:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -144
    beqz s1, Lrac_0
    lbu t0, 0(s1)
    beqz t0, Lrac_0
    mv a0, sp
    call pipe
    bnez a0, Lrac_0
    addi a0, sp, 48
    call posix_spawn_file_actions_init
    addi a0, sp, 48
    lw a1, 0(sp)
    call posix_spawn_file_actions_addclose
    addi a0, sp, 48
    lw a1, 4(sp)
    li a2, 1
    call posix_spawn_file_actions_adddup2
    addi a0, sp, 48
    lw a1, 4(sp)
    call posix_spawn_file_actions_addclose
    sd s1, 16(sp)
    sd zero, 24(sp)
    la t0, environ
    ld a5, 0(t0)
    addi a0, sp, 8
    mv a1, s1
    addi a2, sp, 48
    li a3, 0
    addi a4, sp, 16
    call posix_spawn
    sext.w s5, a0
    addi a0, sp, 48
    call posix_spawn_file_actions_destroy
    lw a0, 4(sp)
    call close
    bnez s5, Lrac_cl0
    li s6, 0
    addi s7, s3, -1
    li s8, 0
Lrac_rd:
    bgeu s6, s7, Lrac_ovf_chk
    lw a0, 0(sp)
    add a1, s2, s6
    sub a2, s7, s6
    call read
    blez a0, Lrac_wait
    add s6, s6, a0
    j Lrac_rd
Lrac_ovf_chk:
    lw a0, 0(sp)
    addi a1, sp, 32
    li a2, 1
    call read
    blez a0, Lrac_wait
    lbu t0, 32(sp)
    li t1, 0x0a
    beq t0, t1, Lrac_ovf_chk
    li t1, 0x0d
    beq t0, t1, Lrac_ovf_chk
    li t1, 0x20
    beq t0, t1, Lrac_ovf_chk
    li s8, 1
Lrac_wait:
    lw a0, 0(sp)
    call close
    lw a0, 8(sp)
    addi a1, sp, 12
    li a2, 0
    call waitpid
    bnez s8, Lrac_ovf
Lrac_tr:
    beqz s6, Lrac_term
    addi t0, s6, -1
    add t1, s2, t0
    lbu t2, 0(t1)
    li t3, 0x0a
    beq t2, t3, Lrac_tr1
    li t3, 0x0d
    beq t2, t3, Lrac_tr1
    li t3, 0x20
    bne t2, t3, Lrac_term
Lrac_tr1:
    mv s6, t0
    j Lrac_tr
Lrac_term:
    add t1, s2, s6
    sb zero, 0(t1)
    sext.w a0, s6
    tail pm_ep_26
Lrac_ovf:
    mv a0, s2
    mv a1, s3
    call pm_zero
    tail pm_ep_26_m1
Lrac_cl0:
    lw a0, 0(sp)
    call close
Lrac_0:
    tail pm_ep_26_0

.p2align 2
l_resolve_grok_toml_key:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -400
    li a0, CAT_S_grok_toml
    mv a1, sp
    call l_read_home_id
    beqz a0, Lrgtk_0
    mv s4, a0
    ld s5, 0(sp)
    ld s6, OFF_PCFG_PNAME(s1)
    ld s7, OFF_PCFG_MODEL(s1)
    li s8, 0
    sd zero, 384(sp)
    sb zero, 0(s2)
Lrgtk_l:
    mv a0, s4
    mv a1, s5
    addi a2, sp, 384
    addi a3, sp, 392
    call l_next_line
    beqz a0, Lrgtk_done
    sd a0, 8(sp)
    ld s10, 392(sp)
    mv a1, a0
    mv a0, s10
    addi a2, sp, 16
    li a3, 128
    call l_toml_sec_name
    beqz a0, Lrgtk_kv
    li s8, 0
    li t0, 2
    beq a0, t0, Lrgtk_l
    beqz s6, Lrgtk_chk_m
    addi a0, sp, 16
    li a1, CAT_S_sec_mprov
    li a2, 16
    call l_toml_sec_pfx
    beqz a0, Lrgtk_chk_m
    mv a1, s6
    call strcasecmp
    bnez a0, Lrgtk_l
    li s8, 1
    j Lrgtk_l
Lrgtk_chk_m:
    beqz s7, Lrgtk_l
    addi a0, sp, 16
    li a1, CAT_S_sec_mod
    li a2, 6
    call l_toml_sec_pfx
    beqz a0, Lrgtk_l
    mv a1, s7
    call strcasecmp
    bnez a0, Lrgtk_l
    li s8, 2
    j Lrgtk_l
Lrgtk_kv:
    beqz s8, Lrgtk_l
    mv a0, s10
    ld a1, 8(sp)
    addi a2, sp, 144
    addi a3, sp, 192
    li a4, 192
    call l_toml_parse_kv
    beqz a0, Lrgtk_l
    addi a0, sp, 144
    li a1, CAT_S_k_apik
    call pm_scmp
    bnez a0, Lrgtk_l
    addi a0, sp, 192
    call strlen
    bgeu a0, s3, Lrgtk_ovf
    mv a0, s2
    addi a1, sp, 192
    mv a2, s3
    call pm_scpy
    li t0, 2
    beq s8, t0, Lrgtk_done
    j Lrgtk_l
Lrgtk_ovf:
    li s8, -1
    j Lrgtk_fin
Lrgtk_done:
    li s8, 0
Lrgtk_fin:
    addi a0, sp, 192
    li a1, 192
    call pm_zero
    mv a0, s4
    mv a1, s5
    call pm_zero_free
    beqz s8, Lrgtk_len
    mv a0, s2
    mv a1, s3
    call pm_zero
    tail pm_ep_28_m1
Lrgtk_len:
    mv a0, s2
    call strlen
    tail pm_ep_28
Lrgtk_0:
    tail pm_ep_28_0

.p2align 2
l_try_anth_tokens:
    mv t0, ra
    call pm_pro_20m
    li a0, CAT_S_env_atoken
    call pm_senv
    beqz a0, Ltat_oa
    lbu t0, 0(a0)
    beqz t0, Ltat_oa
    lbu t0, OFF_PCFG_AFLAGS(s1)
    ori t0, t0, PM_AFLAG_BEARER_V
    sb t0, OFF_PCFG_AFLAGS(s1)
    tail pm_ep_20
Ltat_oa:
    li a0, CAT_S_env_aoauth
    call pm_senv
    beqz a0, Ltat_0
    lbu t0, 0(a0)
    bnez t0, Ltat_ret
Ltat_0:
    li a0, 0
Ltat_ret:
    tail pm_ep_20

.globl pm_catalog_resolve_key
.p2align 2
pm_catalog_resolve_key:
    li a3, 0
    j pm_catalog_resolve_key_sig

.globl pm_catalog_resolve_key_sig
.p2align 2
pm_catalog_resolve_key_sig:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -1152
    sd s4, 112(sp)
    beqz s2, Lrk_0
    beqz s3, Lrk_0
    sb zero, 0(s2)
    beqz s1, Lrk_0
    call pm_str_ensure
    lbu t0, OFF_PCFG_AFLAGS(s1)
    andi t0, t0, PM_AFLAG_CLI_ENV_V
    beqz t0, Lrk_chk_authjson
    ld s4, OFF_PCFG_KEYENV(s1)
    beqz s4, Lrk_chk_authjson
    lbu t0, 0(s4)
    beqz t0, Lrk_chk_authjson
    mv a0, s4
    call getenv
    beqz a0, Lrk_chk_authjson
    lbu t0, 0(a0)
    bnez t0, Lrk_copy_ret
Lrk_chk_authjson:
    li a0, CAT_S_env_only
    call pm_senv
    beqz a0, Lrk_do_aj
    lbu t0, 0(a0)
    bnez t0, Lrk_env_step
Lrk_do_aj:
    ld s4, OFF_PCFG_PNAME(s1)
    bnez s4, Lrk_aj_havep
    lw t0, OFF_PCFG_KIND(s1)
    li t1, 1
    beq t0, t1, Lrk_aj_k1
    li t1, 2
    bne t0, t1, Lrk_env_step
    li a0, CAT_S_oai
    j Lrk_aj_kp
Lrk_aj_k1:
    li a0, CAT_S_anth
Lrk_aj_kp:
    call pm_sp
    mv s4, a0
Lrk_aj_havep:
    lbu t0, 0(s4)
    beqz t0, Lrk_env_step
    li a0, 1
    li a1, SZ_PM_AUTH_CRED
    call calloc
    mv s6, a0
    beqz s6, Lrk_env_step
    mv a0, s4
    mv a1, s6
    call pm_auth_read
    sext.w a0, a0
    li t0, 1
    bne a0, t0, Lrk_aj_miss
    lw t0, OFF_AC_TYPE(s6)
    li t1, 2
    beq t0, t1, Lrk_aj_oauth
    lbu t0, OFF_AC_KEY(s6)
    beqz t0, Lrk_aj_empty
    addi a0, s6, OFF_AC_KEY
    mv a1, s6
    mv a2, s2
    mv a3, s3
    call pm_auth_resolve_value
    sext.w s7, a0
    j Lrk_aj_ret25
Lrk_aj_oauth:
    li t0, OFF_AC_REFRESH
    add t0, s6, t0
    lbu t0, 0(t0)
    beqz t0, Lrk_aj_oa_use
    ld s7, OFF_AC_EXPIRES(s6)
    blez s7, Lrk_aj_oa_use
    call pm_now_ms
    li t0, 300000
    add a0, a0, t0
    blt a0, s7, Lrk_aj_oa_use
    addi a0, sp, 128
    li a1, 512
    call pm_auth_path
    sext.w a0, a0
    blez a0, Lrk_aj_empty
    addi a0, sp, 128
    addi a1, sp, 640
    li a2, 512
    li a3, 5000
    call pm_auth_lock
    sext.w a0, a0
    bnez a0, Lrk_aj_empty
    mv a0, s4
    mv a1, s6
    call pm_auth_read
    sext.w a0, a0
    li t0, 1
    bne a0, t0, Lrk_aj_oa_ul_emp
    lw t0, OFF_AC_TYPE(s6)
    li t1, 2
    bne t0, t1, Lrk_aj_oa_ul_emp
    ld s7, OFF_AC_EXPIRES(s6)
    blez s7, Lrk_aj_oa_ul
    call pm_now_ms
    li t0, 300000
    add a0, a0, t0
    blt a0, s7, Lrk_aj_oa_ul
    mv a0, s4
    mv a1, s6
    ld a2, 112(sp)
    call pm_oauth_refresh_sig
    sext.w a0, a0
    bnez a0, Lrk_aj_oa_ul_emp
    mv a0, s4
    mv a1, s6
    call pm_auth_write_locked
Lrk_aj_oa_ul:
    addi a0, sp, 640
    call pm_auth_unlock
    j Lrk_aj_oa_use
Lrk_aj_oa_ul_emp:
    addi a0, sp, 640
    call pm_auth_unlock
    j Lrk_aj_empty
Lrk_aj_oa_use:
    addi a0, s6, OFF_AC_KEY
    call strlen
    bgeu a0, s3, Lrk_aj_ovf
    sext.w s7, a0
    mv a0, s2
    addi a1, s6, OFF_AC_KEY
    mv a2, s3
    call pm_scpy
    j Lrk_aj_ret25
Lrk_aj_ovf:
    mv a0, s2
    mv a1, s3
    call pm_zero
    li s7, -1
    j Lrk_aj_ret25
Lrk_aj_empty:
    li s7, 0
Lrk_aj_ret25:
    mv a0, s6
    call pm_auth_zero_cred
    mv a0, s6
    call free
    mv a0, s7
    tail pm_ep_26
Lrk_aj_miss:
    mv a0, s6
    call pm_auth_zero_cred
    mv a0, s6
    call free
Lrk_env_step:
    ld s4, OFF_PCFG_KEYENV(s1)
    beqz s4, Lrk_std_env
    lbu t0, 0(s4)
    beqz t0, Lrk_std_env
    mv a0, s4
    li a1, CAT_S_env_anth
    call pm_scmp
    bnez a0, Lrk_env_direct
    mv a0, s1
    call l_try_anth_tokens
    bnez a0, Lrk_copy_ret
Lrk_env_direct:
    mv a0, s4
    call getenv
    beqz a0, Lrk_chk_eo
    lbu t0, 0(a0)
    bnez t0, Lrk_copy_ret
    j Lrk_chk_eo
Lrk_std_env:
    lbu t0, OFF_PCFG_ASRC(s1)
    bnez t0, Lrk_chk_eo
    ld s4, OFF_PCFG_PNAME(s1)
    beqz s4, Lrk_std_noname
    lbu t0, 0(s4)
    beqz t0, Lrk_std_noname
    mv a0, s4
    li a1, CAT_S_anth
    call pm_scasecmp
    beqz a0, Lrk_std_anth
    mv a0, s4
    li a1, CAT_S_oai
    call pm_scasecmp
    beqz a0, Lrk_std_oai
    j Lrk_chk_eo
Lrk_std_noname:
    lw t0, OFF_PCFG_KIND(s1)
    li t1, 1
    beq t0, t1, Lrk_std_anth
    li t1, 2
    beq t0, t1, Lrk_std_oai
    li t1, 3
    beq t0, t1, Lrk_std_oai
    j Lrk_chk_eo
Lrk_std_anth:
    mv a0, s1
    call l_try_anth_tokens
    bnez a0, Lrk_copy_ret
    li a0, CAT_S_env_anth
    j Lrk_std_get
Lrk_std_oai:
    li a0, CAT_S_env_oai
Lrk_std_get:
    call pm_senv
    beqz a0, Lrk_chk_eo
    lbu t0, 0(a0)
    bnez t0, Lrk_copy_ret
Lrk_chk_eo:
    li a0, CAT_S_env_only
    call pm_senv
    beqz a0, Lrk_fb
    lbu t0, 0(a0)
    bnez t0, Lrk_0
Lrk_fb:
    lbu s5, OFF_PCFG_ASRC(s1)
    li t0, PM_AUTH_GROK_CMD_V
    beq s5, t0, Lrk_cmd
    li t0, PM_AUTH_OPENCODE_V
    beq s5, t0, Lrk_oc
    li t0, PM_AUTH_GROK_TOML_V
    beq s5, t0, Lrk_grok
    li t0, PM_AUTH_PI_MODELS_V
    beq s5, t0, Lrk_pi
    j Lrk_0
Lrk_cmd:
    ld a0, OFF_PCFG_ACMD(s1)
    mv a1, s2
    mv a2, s3
    call l_run_auth_cmd
    tail pm_ep_26
Lrk_grok:
    mv a0, s1
    mv a1, s2
    mv a2, s3
    call l_resolve_grok_toml_key
    tail pm_ep_26
Lrk_oc:
    li a0, CAT_S_oc_auth
    mv a1, sp
    call l_read_home_id
    beqz a0, Lrk_0
    mv s6, a0
    ld s7, 0(sp)
    addi a0, sp, 16
    li a1, 0x20000
    mv a2, s6
    mv a3, s7
    call pm_parse_json_obj
    beqz a0, Lrk_j_cl
    ld a1, OFF_PCFG_PNAME(s1)
    bnez a1, Lrk_oc_g
    mv s4, a0
    li a0, CAT_S_p_oc
    call pm_sp
    mv a1, a0
    mv a0, s4
Lrk_oc_g:
    call pm_json_obj_get
    beqz a0, Lrk_j_cl
    sd zero, 48(sp)
    sd zero, 56(sp)
    li a1, CAT_S_j_key
    addi a2, sp, 48
    call pm_jgs
    beqz a0, Lrk_j_cl
    ld a1, 48(sp)
    ld a2, 56(sp)
    bgeu a2, s3, Lrk_j_ovf
    mv a0, s2
    mv a3, s3
    call pm_scpy_n
    j Lrk_j_cl
Lrk_pi:
    mv a0, sp
    call l_read_pi_models_file
    beqz a0, Lrk_0
    mv s6, a0
    ld s7, 0(sp)
    addi a0, sp, 16
    li a1, 0x40000
    mv a2, s6
    mv a3, s7
    call pm_parse_json_obj
    beqz a0, Lrk_j_cl
    li a1, CAT_S_j_provs
    call pm_jog
    beqz a0, Lrk_j_cl
    ld a1, OFF_PCFG_PNAME(s1)
    beqz a1, Lrk_j_cl
    call pm_json_obj_get
    beqz a0, Lrk_j_cl
    sd zero, 48(sp)
    sd zero, 56(sp)
    li a1, CAT_S_j_akey
    addi a2, sp, 48
    call pm_jgs
    beqz a0, Lrk_j_cl
    ld a1, 48(sp)
    ld a2, 56(sp)
    bgeu a2, s3, Lrk_j_ovf
    mv a0, s2
    mv a3, s3
    call pm_scpy_n
    ld a0, 48(sp)
    ld a1, 56(sp)
    call l_is_env_name
    beqz a0, Lrk_j_cl
    mv a0, s2
    call getenv
    beqz a0, Lrk_j_cl
    lbu t0, 0(a0)
    beqz t0, Lrk_j_cl
    mv s4, a0
    call strlen
    bgeu a0, s3, Lrk_j_ovf
    mv a1, s4
    mv a0, s2
    mv a2, s3
    call pm_scpy
Lrk_j_cl:
    li s4, 0
    j Lrk_j_fin
Lrk_j_ovf:
    li s4, -1
Lrk_j_fin:
    addi a0, sp, 16
    call pm_arena_destroy
    mv a0, s6
    mv a1, s7
    call pm_zero_free
    bnez s4, Lrk_ovf
    mv a0, s2
    call strlen
    tail pm_ep_26
Lrk_copy_ret:
    mv s6, a0
    call strlen
    bgeu a0, s3, Lrk_ovf
    mv a1, s6
    mv a0, s2
    mv a2, s3
    call pm_scpy
    mv a0, s2
    call strlen
    tail pm_ep_26
Lrk_ovf:
    mv a0, s2
    mv a1, s3
    call pm_zero
    tail pm_ep_26_m1
Lrk_0:
    tail pm_ep_26_0

.globl pm_catalog_print_models
.p2align 2
pm_catalog_print_models:
    mv t0, ra
    call pm_pro_24m
    addi sp, sp, -64
    beqz s1, Lcpm_done
    call pm_str_ensure
    ld s3, OFF_CAT_ENT(s1)
    ld s4, OFF_CAT_CNT(s1)
    li s5, 0
Lcpm_l:
    bgeu s5, s4, Lcpm_done
    li t0, SZ_PM_ME
    mul t0, s5, t0
    add s6, s3, t0
    lwu t0, OFF_ME_CTXW(s6)
    li t1, 1000000
    bgeu t0, t1, Lcpm_m
    li t1, 1000
    divu a3, t0, t1
    li a2, CAT_S_ctx_k
    j Lcpm_fmt
Lcpm_m:
    li t1, 100000
    divu t2, t0, t1
    li t1, 10
    divu a3, t2, t1
    remu a4, t2, t1
    li a2, CAT_S_ctx_m
Lcpm_fmt:
    addi a0, sp, 40
    li a1, 20
    call pm_snpr_id
    mv a0, s2
    li a1, CAT_S_list_fmt
    addi a2, s6, OFF_ME_PROV
    addi a3, s6, OFF_ME_ID
    addi a4, sp, 40
    addi a5, s6, OFF_ME_SRC
    call pm_dprintf_id
    addi s5, s5, 1
    j Lcpm_l
Lcpm_done:
    tail pm_ep_24

.bss
.p2align 3
Lg_cat:
    .zero SZ_PM_CAT
.p2align 2
Lg_cat_init:
    .zero 4

.section .note.GNU-stack,"",@progbits

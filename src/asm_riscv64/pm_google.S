.include "pm_asm_abi_linux_riscv64.inc"
.include "pm_common_defs.inc"

.equ CL_KEY_CAP, 8192
.equ CL_INIT_SCAP, 32
.equ CL_TSIG_CAP, 64

.text

.globl pm_cl_is_valid_region
.p2align 2
pm_cl_is_valid_region:
    beqz a0, Lcvr_no
    lbu t0, 0(a0)
    beqz t0, Lcvr_no
    li t1, 0
Lcvr_l:
    add t2, a0, t1
    lbu t0, 0(t2)
    beqz t0, Lcvr_yes
    addi t2, t0, -0x61
    li t3, 26
    bltu t2, t3, Lcvr_nx
    addi t2, t0, -0x30
    li t3, 10
    bltu t2, t3, Lcvr_nx
    li t3, 0x2d
    bne t0, t3, Lcvr_no
Lcvr_nx:
    addi t1, t1, 1
    j Lcvr_l
Lcvr_yes:
    li a0, 1
    ret
Lcvr_no:
    li a0, 0
    ret

.globl pm_cl_san_tcid
.p2align 2
pm_cl_san_tcid:
    beqz a0, Lcst_empty
    mv t0, ra
    call pm_pro_22m
    li s3, 0
Lcst_l:
    li t0, 64
    bgeu s3, t0, Lcst_end
    add t0, s1, s3
    lbu s4, 0(t0)
    beqz s4, Lcst_end
    li t0, 0x5f
    beq s4, t0, Lcst_ok
    li t0, 0x2d
    beq s4, t0, Lcst_ok
    mv a0, s4
    call pm_is_alnum
    bnez a0, Lcst_ok
    li s4, 0x5f
Lcst_ok:
    add t0, s2, s3
    sb s4, 0(t0)
    addi s3, s3, 1
    j Lcst_l
Lcst_end:
    add t0, s2, s3
    sb zero, 0(t0)
    tail pm_ep_22
Lcst_empty:
    sb zero, 0(a1)
    ret

.globl pm_cl_parse_json
.p2align 2
pm_cl_parse_json:
    mv t0, ra
    call pm_pro_24m
    beqz s2, Lcpj_null
    beqz s3, Lcpj_null
    slli s4, s3, 3
    li t0, 4096
    add s4, s4, t0
    ld t0, (OFF_CS_ARENA + OFF_ARENA_CAP)(s1)
    bleu s4, t0, Lcpj_go
    addi a0, s1, OFF_CS_ARENA
    call pm_arena_destroy
    addi a0, s1, OFF_CS_ARENA
    mv a1, s4
    call pm_arena_init
    sext.w a0, a0
    bnez a0, Lcpj_null
Lcpj_go:
    addi a0, s1, OFF_CS_ARENA
    call pm_arena_reset
    addi a0, s1, OFF_CS_ARENA
    mv a1, s2
    mv a2, s3
    li a3, 0
    call pm_json_parse
    tail pm_ep_24
Lcpj_null:
    tail pm_ep_24_0

.globl pm_cl_find_img_user
.p2align 2
pm_cl_find_img_user:
    mv t0, ra
    call pm_pro_22m
    sd zero, 0(s3)
    li a0, CS_IMAGE_ENV
    call pm_senv
    beqz a0, Lcfiu_none
    lbu t0, 0(a0)
    beqz t0, Lcfiu_none
    mv s4, a0
    mv a0, s1
    mv a1, s2
    li a2, 1
    call pm_find_last_role
    bltz a0, Lcfiu_ret
    li t0, SZ_PM_MSG
    mul t1, a0, t0
    add t1, s1, t1
    sd t1, 0(s3)
Lcfiu_ret:
    mv a0, s4
    tail pm_ep_22
Lcfiu_none:
    tail pm_ep_22_0

.globl pm_cl_urlencode
.p2align 2
pm_cl_urlencode:
    mv t0, ra
    call pm_pro_24m
    addi sp, sp, -16
    li a0, CS_HEX_UP
    call pm_sp
    mv s5, a0
    li s4, 0
Lcue_l:
    bgeu s4, s3, Lcue_d
    add t0, s2, s4
    lbu s6, 0(t0)
    mv a0, s6
    call pm_is_alnum
    bnez a0, Lcue_lit
    li t0, 0x2d
    beq s6, t0, Lcue_lit
    li t0, 0x2e
    beq s6, t0, Lcue_lit
    li t0, 0x5f
    beq s6, t0, Lcue_lit
    li t0, 0x7e
    beq s6, t0, Lcue_lit
    li t0, 0x25
    sb t0, 0(sp)
    srli t1, s6, 4
    andi t1, t1, 15
    add t1, s5, t1
    lbu t1, 0(t1)
    sb t1, 1(sp)
    andi t1, s6, 15
    add t1, s5, t1
    lbu t1, 0(t1)
    sb t1, 2(sp)
    mv a0, s1
    mv a1, sp
    li a2, 3
    call pm_buf_append
    j Lcue_n
Lcue_lit:
    mv a0, s1
    mv a1, s6
    call pm_buf_append_char
Lcue_n:
    addi s4, s4, 1
    j Lcue_l
Lcue_d:
    tail pm_ep_24

.globl pm_cl_state_new
.p2align 2
pm_cl_state_new:
    mv t0, ra
    call pm_pro_24m
    li a0, 1
    li a1, SZ_CLOUD_STATE
    call calloc
    mv s5, a0
    beqz s5, Lcsn_ret
    sw s1, OFF_CS_KIND(s5)
    sd s2, OFF_CS_SIG(s5)
    sd s3, OFF_CS_ONDELTA(s5)
    sd s4, OFF_CS_DCTX(s5)
    li a0, CL_INIT_SCAP
    li a1, SZ_CTC
    call calloc
    sd a0, OFF_CS_SLOTS(s5)
    li t0, 0
    beqz a0, Lcsn_scap
    li t0, CL_INIT_SCAP
Lcsn_scap:
    sw t0, OFF_CS_SCAP(s5)
    addi a0, s5, OFF_CS_SSE
    call pm_sse_init
    addi a0, s5, OFF_CS_ARENA
    li a1, 0x40000
    call pm_arena_init
    addi a0, s5, OFF_CS_TEXT
    li a1, 3
    li a2, 512
    call pm_buf_init_n
Lcsn_ret:
    mv a0, s5
    tail pm_ep_24

.globl pm_cl_state_free
.p2align 2
pm_cl_state_free:
    beqz a0, Lcsf_ret
    mv t0, ra
    call pm_pro_24m
    ld s4, OFF_CS_SLOTS(s1)
    beqz s4, Lcsf_bufs
    lwu s5, OFF_CS_TCCNT(s1)
    li s2, 0
Lcsf_sl:
    bgeu s2, s5, Lcsf_sfree
    li t0, SZ_CTC
    mul t0, s2, t0
    add s3, s4, t0
    ld t1, OFF_CTC_ACT(s3)
    beqz t1, Lcsf_sn
    addi a0, s3, OFF_CTC_ID
    li a1, 3
    call pm_buf_free_n
Lcsf_sn:
    addi s2, s2, 1
    j Lcsf_sl
Lcsf_sfree:
    mv a0, s4
    call free
Lcsf_bufs:
    addi a0, s1, OFF_CS_SSE
    call pm_sse_free
    addi a0, s1, OFF_CS_ARENA
    call pm_arena_destroy
    addi a0, s1, OFF_CS_TEXT
    li a1, 3
    call pm_buf_free_n
    mv a0, s1
    call free
    tail pm_ep_24
Lcsf_ret:
    ret

.globl pm_cl_slot_get
.p2align 2
pm_cl_slot_get:
    mv t0, ra
    call pm_pro_24m
    slli s2, s2, 32
    srli s2, s2, 32
    li t0, CLOUD_MAX_TCS
    bgeu s2, t0, Lcsg_oom
    lwu s3, OFF_CS_SCAP(s1)
    bltu s2, s3, Lcsg_have
    mv s4, s3
    bnez s4, Lcsg_grow_l
    li s4, CL_INIT_SCAP
Lcsg_grow_l:
    bltu s2, s4, Lcsg_grow_alloc
    slli s4, s4, 1
    li t0, CLOUD_MAX_TCS
    bleu s4, t0, Lcsg_grow_l
    mv s4, t0
    j Lcsg_grow_l
Lcsg_grow_alloc:
    mv a0, s4
    li a1, SZ_CTC
    call calloc
    mv s5, a0
    beqz s5, Lcsg_oom
    ld s6, OFF_CS_SLOTS(s1)
    beqz s6, Lcsg_grow_st
    li t0, SZ_CTC
    mul a2, s3, t0
    mv a0, s5
    mv a1, s6
    call memcpy
    mv a0, s6
    call free
Lcsg_grow_st:
    sd s5, OFF_CS_SLOTS(s1)
    sw s4, OFF_CS_SCAP(s1)
Lcsg_have:
    ld t0, OFF_CS_SLOTS(s1)
    beqz t0, Lcsg_oom
    li t1, SZ_CTC
    mul t1, s2, t1
    add t0, t0, t1
    ld t2, OFF_CTC_ACT(t0)
    mv t3, s2
    mv s2, t0
    bnez t2, Lcsg_done
    li t2, 1
    sd t2, OFF_CTC_ACT(s2)
    li t2, -1
    sd t2, OFF_CTC_BIDX(s2)
    addi t2, t3, 1
    lwu t3, OFF_CS_TCCNT(s1)
    bgeu t3, t2, Lcsg_cntok
    mv t3, t2
Lcsg_cntok:
    sw t3, OFF_CS_TCCNT(s1)
    addi a0, s2, OFF_CTC_ID
    li a1, 3
    li a2, 128
    call pm_buf_init_n
Lcsg_done:
    mv a0, s2
    tail pm_ep_24
Lcsg_oom:
    li t0, 1
    sw t0, OFF_CS_HASERR(s1)
    tail pm_ep_24_0

.globl pm_cl_slot_find_bidx
.p2align 2
pm_cl_slot_find_bidx:
    ld t2, OFF_CS_SLOTS(a0)
    beqz t2, Lcsfb_no
    lwu t0, OFF_CS_TCCNT(a0)
    li t1, 0
    li t3, SZ_CTC
Lcsfb_l:
    bgeu t1, t0, Lcsfb_no
    mul t4, t1, t3
    add t4, t2, t4
    ld t5, OFF_CTC_ACT(t4)
    beqz t5, Lcsfb_n
    ld t5, OFF_CTC_BIDX(t4)
    beq t5, a1, Lcsfb_hit
Lcsfb_n:
    addi t1, t1, 1
    j Lcsfb_l
Lcsfb_hit:
    mv a0, t4
    ret
Lcsfb_no:
    li a0, 0
    ret

.globl pm_cl_slot_find_id
.p2align 2
pm_cl_slot_find_id:
    mv t0, ra
    call pm_pro_26m
    beqz s2, Lcsfi_no
    beqz s3, Lcsfi_no
    ld s4, OFF_CS_SLOTS(s1)
    beqz s4, Lcsfi_no
    lwu s5, OFF_CS_TCCNT(s1)
    li s6, 0
Lcsfi_l:
    bgeu s6, s5, Lcsfi_no
    li t0, SZ_CTC
    mul t0, s6, t0
    add s7, s4, t0
    ld t1, OFF_CTC_ACT(s7)
    beqz t1, Lcsfi_n
    ld a0, OFF_CTC_ID(s7)
    ld t1, (OFF_CTC_ID + 8)(s7)
    bne t1, s3, Lcsfi_n
    mv a1, s2
    mv a2, s3
    call memcmp
    sext.w a0, a0
    beqz a0, Lcsfi_hit
Lcsfi_n:
    addi s6, s6, 1
    j Lcsfi_l
Lcsfi_hit:
    mv a0, s7
    tail pm_ep_26
Lcsfi_no:
    tail pm_ep_26_0

.globl pm_cl_emit_text
.p2align 2
pm_cl_emit_text:
    beqz a1, Lcet_ret
    beqz a2, Lcet_ret
    mv t0, ra
    call pm_pro_22m
    addi a0, s1, OFF_CS_TEXT
    call pm_buf_append
    ld t0, OFF_CS_ONDELTA(s1)
    beqz t0, Lcet_done
    mv a0, s2
    mv a1, s3
    ld a2, OFF_CS_DCTX(s1)
    jalr t0
Lcet_done:
    tail pm_ep_22
Lcet_ret:
    ret

.globl pm_cl_set_err_id
.p2align 2
pm_cl_set_err_id:
    mv t0, ra
    call pm_pro_20m
    li t0, 1
    sw t0, OFF_CS_HASERR(s1)
    addi a0, s1, OFF_CS_ERR
    call pm_buf_clear
    addi a0, s1, OFF_CS_ERR
    mv a1, s2
    call pm_bcs
    tail pm_ep_20

.globl pm_cl_set_err_obj
.p2align 2
pm_cl_set_err_obj:
    beqz a1, Lcseo_no
    lw t0, OFF_JVAL_TYPE(a1)
    li t1, 5
    beq t0, t1, Lcseo_obj
    li t1, 3
    bne t0, t1, Lcseo_no
    mv t0, ra
    call pm_pro_20m
    li t0, 1
    sw t0, OFF_CS_HASERR(s1)
    addi a0, s1, OFF_CS_ERR
    ld a1, OFF_JVAL_STR(s2)
    ld a2, (OFF_JVAL_STR + 8)(s2)
    call pm_buf_set
    tail pm_ep_20_1
Lcseo_obj:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -16
    li t0, 1
    sw t0, OFF_CS_HASERR(s1)
    li a0, CS_ERR_OBJ_KEYS
    call pm_sp
    mv s3, a0
Lcseo_kl:
    lbu t0, 0(s3)
    beqz t0, Lcseo_yes
    mv a0, s2
    mv a1, s3
    mv a2, sp
    call pm_json_get_str
    bnez a0, Lcseo_set
    mv a0, s3
    call pm_cstr_next
    mv s3, a0
    j Lcseo_kl
Lcseo_set:
    addi a0, s1, OFF_CS_ERR
    ld a1, 0(sp)
    ld a2, 8(sp)
    call pm_buf_set
Lcseo_yes:
    tail pm_ep_22_1
Lcseo_no:
    li a0, 0
    ret

.globl pm_cl_make_err
.p2align 2
pm_cl_make_err:
    mv t0, ra
    call pm_pro_20m
    li a0, CS_EMPTY
    call pm_sp
    mv a1, a0
    mv a0, s1
    li a2, 3
    call pm_msg_assistant
    mv a0, s2
    call strdup
    sd a0, OFF_MSG_ERRMSG(s1)
    tail pm_ep_20

.globl pm_cl_make_err_id
.p2align 2
pm_cl_make_err_id:
    mv t1, ra
    call pm_sp1
    mv ra, t1
    tail pm_cl_make_err

.globl pm_cl_err_cfg_id
.p2align 2
pm_cl_err_cfg_id:
    sext.w a0, a0
    li t0, -2
    beq a0, t0, Lceci_crlf
    li a0, CS_ERR_VAL_LONG
    ret
Lceci_crlf:
    li a0, CS_ERR_CRLF
    ret

.globl pm_cl_resolve_model
.p2align 2
pm_cl_resolve_model:
    mv t0, ra
    call pm_pro_22m
    li s4, 4096
    li s3, 0
    beqz s1, Lcrm_env
    lwu t0, OFF_PCFG_MAXTOK(s1)
    beqz t0, Lcrm_mod
    mv s4, t0
Lcrm_mod:
    ld s3, OFF_PCFG_MODEL(s1)
    beqz s3, Lcrm_env
    lbu t0, 0(s3)
    bnez t0, Lcrm_done
Lcrm_env:
    li a0, CS_ENV_MOD
    call pm_senv
    mv s3, a0
    beqz s3, Lcrm_def
    lbu t0, 0(s3)
    bnez t0, Lcrm_done
Lcrm_def:
    mv a0, s2
    call pm_sp
    mv s3, a0
Lcrm_done:
    mv a0, s3
    mv a1, s4
    tail pm_ep_22

.globl pm_cl_hdr_kv
.p2align 2
pm_cl_hdr_kv:
    mv t0, ra
    call pm_pro_22m
    call pm_bcs_cstr
    ld t0, OFF_BUF_DATA(s1)
    sd t0, 0(s4)
    addi a0, s4, 8
    tail pm_ep_22

.globl pm_cl_abort_if
.p2align 2
pm_cl_abort_if:
    beqz a1, Lcai_no
    lbu t0, 0(a1)
    fence r, rw
    beqz t0, Lcai_no
    mv t0, ra
    call pm_pro_20m
    li a0, CS_EMPTY
    call pm_sp
    mv a1, a0
    mv a0, s1
    li a2, 4
    call pm_msg_assistant
    tail pm_ep_20_1
Lcai_no:
    li a0, 0
    ret

.globl pm_cl_emit_img
.p2align 2
pm_cl_emit_img:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -64
    mv a0, sp
    li a1, 1024
    call pm_buf_init
    mv a0, s2
    mv a1, sp
    addi a2, sp, 24
    call pm_load_image_b64
    sext.w a0, a0
    bnez a0, Lcei_fail
    lw t0, 24(sp)
    li t1, CS_PNG
    beqz t0, Lcei_mime
    li t1, CS_JPEG
Lcei_mime:
    sd t1, 32(sp)
    ld t0, 0(sp)
    ld t1, 8(sp)
    sd t0, 40(sp)
    sd t1, 48(sp)
    mv a0, s1
    mv a1, s3
    addi a2, sp, 32
    call pm_jemit
    li s4, 0
    j Lcei_end
Lcei_fail:
    li s4, 1
Lcei_end:
    mv a0, sp
    call pm_buf_free
    mv a0, s4
    tail pm_ep_22

.globl pm_cl_url_base
.p2align 2
pm_cl_url_base:
    mv t0, ra
    call pm_pro_22m
    li t0, 0
    beqz s2, Lcub_env
    ld t0, OFF_PCFG_URL(s2)
    beqz t0, Lcub_env
    lbu t1, 0(t0)
    bnez t1, Lcub_app
Lcub_env:
    sext.w t1, s3
    beqz t1, Lcub_def
    mv a0, s3
    call pm_senv
    mv t0, a0
    beqz t0, Lcub_def
    lbu t1, 0(t0)
    bnez t1, Lcub_app
Lcub_def:
    mv a0, s4
    call pm_sp
    mv t0, a0
Lcub_app:
    mv a0, s1
    mv a1, t0
    call pm_buf_append_cstr
    mv a0, s1
    call pm_buf_strip_slash
    tail pm_ep_22

.globl pm_cl_http_post
.p2align 2
pm_cl_http_post:
    mv t0, ra
    call pm_pro_20
    sd zero, 0(a6)
    sb zero, 0(a7)
    addi sp, sp, -16
    sd a7, 0(sp)
    li t0, 256
    sd t0, 8(sp)
    mv a7, a6
    mv a6, a5
    mv a5, a4
    mv a4, a3
    ld a3, 8(a2)
    ld a2, 0(a2)
    call pm_http_stream
    tail pm_ep_20

.globl pm_cl_handle_sse_json
.p2align 2
pm_cl_handle_sse_json:
    mv t0, ra
    call pm_pro_24m
    ld s4, OFF_SSEV_DATA(s2)
    ld s5, (OFF_SSEV_DATA + 8)(s2)
    beqz s4, Lchsj_d
    beqz s5, Lchsj_d
    lw t0, OFF_CS_EVCNT(s1)
    addiw t0, t0, 1
    sw t0, OFF_CS_EVCNT(s1)
    mv a0, s4
    mv a1, s5
    li a2, CS_DONE
    call pm_seq
    bnez a0, Lchsj_d
    mv a0, s1
    mv a1, s4
    mv a2, s5
    call pm_cl_parse_json
    bnez a0, Lchsj_ok
    mv a0, s1
    li a1, CS_ERR_BADJSON
    call pm_cl_set_err_id
    j Lchsj_d
Lchsj_ok:
    mv a1, a0
    mv a0, s1
    jalr s3
Lchsj_d:
    tail pm_ep_24

.globl pm_cl_sse_drain
.p2align 2
pm_cl_sse_drain:
    mv t0, ra
    call pm_pro_24m
    li s5, 0
Lcsd_l:
    bgeu s5, s3, Lcsd_d
    slli t0, s5, 1
    add t0, s5, t0
    slli t0, t0, 3
    add s6, s2, t0
    mv a0, s1
    mv a1, s6
    jalr s4
    mv a0, s6
    call pm_sse_event_free
    addi s5, s5, 1
    j Lcsd_l
Lcsd_d:
    tail pm_ep_24

.globl pm_cl_sse_on_bytes
.p2align 2
pm_cl_sse_on_bytes:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -1536
    ld t0, OFF_CS_SIG(s3)
    beqz t0, Lcsob_noab
    lbu t1, 0(t0)
    fence r, rw
    bnez t1, Lcsob_ab
Lcsob_noab:
    beqz s2, Lcsob_ok
    ld t0, (OFF_CS_RAW + OFF_BUF_LEN)(s3)
    li t1, 0x400000
    bgeu t0, t1, Lcsob_sse
    addi a0, s3, OFF_CS_RAW
    mv a1, s1
    mv a2, s2
    call pm_buf_append
Lcsob_sse:
    li s5, 0
Lcsob_slice:
    bgeu s5, s2, Lcsob_chkab
    sub s6, s2, s5
    li t0, 256
    bleu s6, t0, Lcsob_s1
    mv s6, t0
Lcsob_s1:
    addi a0, s3, OFF_CS_SSE
    add a1, s1, s5
    mv a2, s6
    mv a3, sp
    li a4, 64
    call pm_sse_push
    mv a2, a0
    mv a0, s3
    mv a1, sp
    mv a3, s4
    call pm_cl_sse_drain
    add s5, s5, s6
    j Lcsob_slice
Lcsob_chkab:
    ld t0, OFF_CS_SIG(s3)
    beqz t0, Lcsob_ok
    lbu t1, 0(t0)
    fence r, rw
    beqz t1, Lcsob_ok
Lcsob_ab:
    tail pm_ep_26_1
Lcsob_ok:
    tail pm_ep_26_0

.globl pm_cl_sse_end
.p2align 2
pm_cl_sse_end:
    mv t0, ra
    call pm_pro_20m
    addi sp, sp, -368
    addi a0, s1, OFF_CS_SSE
    mv a1, sp
    li a2, 15
    call pm_sse_end
    mv a2, a0
    mv a0, s1
    mv a1, sp
    mv a3, s2
    call pm_cl_sse_drain
    tail pm_ep_20

.globl pm_cl_emit_http_err
.p2align 2
pm_cl_emit_http_err:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -48
    sext.w s3, s3
    mv s5, a4
    mv a0, sp
    li a1, 256
    call pm_buf_init
    beqz s4, Lceh_tr
    addi t0, s4, -200
    li t1, 100
    bltu t0, t1, Lceh_tr
    sd s4, 32(sp)
    mv a0, sp
    li a1, RS_SCR_HTTP_ERR
    addi a2, sp, 32
    call pm_jemit
    j Lceh_body
Lceh_tr:
    beqz s3, Lceh_body
    beqz s5, Lceh_tr_def
    lbu t0, 0(s5)
    beqz t0, Lceh_tr_def
    mv a0, sp
    mv a1, s5
    call pm_buf_append_cstr
    ld t0, (OFF_CS_ERR + OFF_BUF_LEN)(s2)
    beqz t0, Lceh_emit
    mv a0, sp
    li a1, CS_COLSP
    call pm_bcs
    j Lceh_body
Lceh_tr_def:
    mv a0, sp
    li a1, RS_ERR_HTTP
    call pm_bcs
    j Lceh_emit
Lceh_body:
    ld a1, OFF_CS_ERR(s2)
    ld a2, (OFF_CS_ERR + 8)(s2)
    bnez a2, Lceh_app
    ld a1, OFF_CS_RAW(s2)
    ld a2, (OFF_CS_RAW + 8)(s2)
    beqz a2, Lceh_emit
    li t0, 240
    bleu a2, t0, Lceh_app
    mv a2, t0
Lceh_app:
    mv a0, sp
    call pm_buf_append
Lceh_emit:
    mv a0, s1
    ld a1, OFF_BUF_DATA(sp)
    call pm_cl_make_err
    mv a0, sp
    call pm_buf_free
    tail pm_ep_28

.globl pm_cl_finish
.p2align 2
pm_cl_finish:
    mv t0, ra
    call pm_pro_28m
    sext.w s3, s3
    mv s5, a4
    mv a0, s1
    ld a1, OFF_CS_SIG(s2)
    call pm_cl_abort_if
    bnez a0, Lcf_ret
Lcf_noab:
    bnez s3, Lcf_err
    addi t0, s4, -200
    li t1, 100
    bgeu t0, t1, Lcf_err
    lw t0, OFF_CS_HASERR(s2)
    bnez t0, Lcf_err
    lw t0, OFF_CS_GOTFIN(s2)
    bnez t0, Lcf_ok
    ld t0, (OFF_CS_ERR + OFF_BUF_LEN)(s2)
    bnez t0, Lcf_err
    addi a0, s2, OFF_CS_ERR
    li a1, CS_ERR_NOTERM
    call pm_bcs
Lcf_err:
    mv a0, s1
    mv a1, s2
    mv a2, s3
    mv a3, s4
    mv a4, s5
    call pm_cl_emit_http_err
    tail pm_ep_28
Lcf_ok:
    mv a0, s1
    mv a1, s2
    li a2, 0
    call pm_cl_build_msg
Lcf_ret:
    tail pm_ep_28

.globl pm_cl_build_msg
.p2align 2
pm_cl_build_msg:
    mv t0, ra
    call pm_pro_28m
    sext.w s5, s3
    lwu s6, OFF_CS_TCCNT(s2)
    li a0, CS_EMPTY
    call pm_sp
    mv s7, a0
    li a0, CS_EOBJ
    call pm_sp
    mv s8, a0
    ld a1, (OFF_CS_TEXT + OFF_BUF_DATA)(s2)
    bnez a1, Lcbm_txtok
    mv a1, s7
Lcbm_txtok:
    mv a0, s1
    lw a2, OFF_CS_STOP(s2)
    call pm_msg_assistant
    ld s9, OFF_CS_SLOTS(s2)
    beqz s9, Lcbm_usg
    li s3, 0
    li s10, 0
Lcbm_tc:
    bgeu s3, s6, Lcbm_tc_stop
    li t0, SZ_CTC
    mul t0, s3, t0
    add s4, s9, t0
    ld t1, OFF_CTC_ACT(s4)
    beqz t1, Lcbm_tcn
    beqz s5, Lcbm_tc_add
    lw t1, 4(s4)
    beqz t1, Lcbm_tcn
Lcbm_tc_add:
    li s10, 1
    ld a1, OFF_CTC_ID(s4)
    ld t0, (OFF_CTC_ID + 8)(s4)
    bnez t0, Lcbm_idok
    mv a1, s7
Lcbm_idok:
    ld a2, OFF_CTC_NAME(s4)
    ld t0, (OFF_CTC_NAME + 8)(s4)
    bnez t0, Lcbm_nmok
    mv a2, s7
Lcbm_nmok:
    ld a3, OFF_CTC_ARGS(s4)
    ld t0, (OFF_CTC_ARGS + 8)(s4)
    bnez t0, Lcbm_arok
    mv a3, s8
Lcbm_arok:
    mv a0, s1
    call pm_msg_add_tool_call
Lcbm_tcn:
    addi s3, s3, 1
    j Lcbm_tc
Lcbm_tc_stop:
    beqz s10, Lcbm_usg
    lw t0, OFF_MSG_STOP(s1)
    bnez t0, Lcbm_usg
    sw s10, OFF_MSG_STOP(s1)
Lcbm_usg:
    ld t0, (OFF_CS_USAGE + OFF_USG_IN)(s2)
    ld t1, (OFF_CS_USAGE + OFF_USG_OUT)(s2)
    ld t2, (OFF_CS_USAGE + OFF_USG_CR)(s2)
    ld t3, (OFF_CS_USAGE + OFF_USG_CW)(s2)
    ld t4, (OFF_CS_USAGE + OFF_USG_TOT)(s2)
    bnez t4, Lcbm_usg_st
    add t4, t0, t1
    add t4, t4, t2
    add t4, t4, t3
Lcbm_usg_st:
    sd t0, (OFF_MSG_USAGE + OFF_USG_IN)(s1)
    sd t1, (OFF_MSG_USAGE + OFF_USG_OUT)(s1)
    sd t2, (OFF_MSG_USAGE + OFF_USG_CR)(s1)
    sd t3, (OFF_MSG_USAGE + OFF_USG_CW)(s1)
    sd t4, (OFF_MSG_USAGE + OFF_USG_TOT)(s1)
    tail pm_ep_28

.globl pm_cl_parse_raw_if
.p2align 2
pm_cl_parse_raw_if:
    mv t0, ra
    call pm_pro_24m
    sext.w s2, s2
    bnez s2, Lcpri_d
    addi t0, s3, -200
    li t1, 100
    bgeu t0, t1, Lcpri_go
    sext.w t0, a4
    beqz t0, Lcpri_d
    lw t0, OFF_CS_HASERR(s1)
    bnez t0, Lcpri_d
    lw t0, OFF_CS_EVCNT(s1)
    bnez t0, Lcpri_d
Lcpri_go:
    ld a1, OFF_CS_RAW(s1)
    ld a2, (OFF_CS_RAW + 8)(s1)
    beqz a1, Lcpri_d
    beqz a2, Lcpri_d
    mv a0, s1
    call pm_cl_parse_json
    beqz a0, Lcpri_d
    mv a1, a0
    mv a0, s1
    jalr s4
Lcpri_d:
    tail pm_ep_24

.globl pm_cl_check_err_fields
.p2align 2
pm_cl_check_err_fields:
    beqz a1, Lccef_no
    lw t0, OFF_JVAL_TYPE(a1)
    li t1, 5
    bne t0, t1, Lccef_no
    mv t0, ra
    call pm_pro_20m
    mv a0, s2
    li a1, CS_K_ERROR
    call pm_jog
    mv a1, a0
    mv a0, s1
    call pm_cl_set_err_obj
    bnez a0, Lccef_yes
    mv a0, s2
    li a1, CS_K_DETAIL
    call pm_jog
    mv a1, a0
    mv a0, s1
    call pm_cl_set_err_obj
    bnez a0, Lccef_yes
    tail pm_ep_20_0
Lccef_yes:
    tail pm_ep_20_1
Lccef_no:
    li a0, 1
    ret

.globl pm_cl_get_env_id
.p2align 2
pm_cl_get_env_id:
    mv t1, ra
    call pm_sp1
    mv ra, t1
    tail pm_cl_get_env_checked

.globl pm_cl_get_env_checked
.p2align 2
pm_cl_get_env_checked:
    mv t0, ra
    call pm_pro_24m
    beqz s3, Lcgec_0
    beqz s4, Lcgec_0
    sb zero, 0(s3)
    call pm_auth_get_env
    slli s5, a0, 32
    srli s5, s5, 32
    beqz s5, Lcgec_0
    addi t0, s4, -1
    bgeu s5, t0, Lcgec_long
    mv a0, s3
    call pm_has_crlf
    bnez a0, Lcgec_crlf
    sext.w a0, s5
    tail pm_ep_24
Lcgec_long:
    li a0, -1
    j Lcgec_clr
Lcgec_crlf:
    li a0, -2
Lcgec_clr:
    sb zero, 0(s3)
    tail pm_ep_24
Lcgec_0:
    tail pm_ep_24_0

.globl pm_cl_resolve_key
.p2align 2
pm_cl_resolve_key:
    mv t0, ra
    call pm_pro_26m
    beqz s3, Lcrk_0
    beqz s4, Lcrk_0
    sb zero, 0(s3)
    beqz s1, Lcrk_chk_def_env
    ld s5, OFF_PCFG_KEYENV(s1)
    beqz s5, Lcrk_chk_def_env
    lbu t0, 0(s5)
    beqz t0, Lcrk_chk_def_env
    mv a0, s5
    call getenv
    j Lcrk_chk_len
Lcrk_chk_def_env:
    sext.w t0, s2
    beqz t0, Lcrk_cat
    mv a0, s2
    call pm_senv
Lcrk_chk_len:
    beqz a0, Lcrk_cat
    call strlen
    bgeu a0, s4, Lcrk_too_long
Lcrk_cat:
    beqz s1, Lcrk_def
    mv a0, s1
    mv a1, s3
    mv a2, s4
    call pm_catalog_resolve_key
    slli s6, a0, 32
    srli s6, s6, 32
    beqz s6, Lcrk_fb
    addi t0, s4, -1
    bgeu s6, t0, Lcrk_too_long
    mv a0, s3
    call pm_has_crlf
    bnez a0, Lcrk_crlf
    sext.w a0, s6
    j Lcrk_ret
Lcrk_fb:
    ld s5, OFF_PCFG_KEYENV(s1)
    beqz s5, Lcrk_def
    lbu t0, 0(s5)
    beqz t0, Lcrk_def
    mv a0, s5
    call getenv
    j Lcrk_copy_chk
Lcrk_def:
    sext.w t0, s2
    beqz t0, Lcrk_0
    mv a0, s2
    call pm_senv
Lcrk_copy_chk:
    beqz a0, Lcrk_0
    mv s5, a0
    lbu t0, 0(s5)
    beqz t0, Lcrk_0
    call strlen
    bgeu a0, s4, Lcrk_too_long
    mv s7, a0
    mv a0, s5
    call pm_has_crlf
    bnez a0, Lcrk_crlf
    mv a1, s5
    addi a2, s7, 1
    mv a0, s3
    call memcpy
    sext.w a0, s7
    j Lcrk_ret
Lcrk_too_long:
    li a0, -1
    j Lcrk_clr
Lcrk_crlf:
    li a0, -2
Lcrk_clr:
    sb zero, 0(s3)
    j Lcrk_ret
Lcrk_0:
    li a0, 0
Lcrk_ret:
    tail pm_ep_26

.p2align 2
l_g_valid_b64_sig:
    beqz a0, Lgvbs_no
    beqz a1, Lgvbs_no
    andi t0, a1, 3
    bnez t0, Lgvbs_no
    mv t0, ra
    call pm_pro_22m
    li s3, 0
Lgvbs_l:
    bgeu s3, s2, Lgvbs_yes
    add t0, s1, s3
    lbu s4, 0(t0)
    mv a0, s4
    call pm_is_alnum
    bnez a0, Lgvbs_nx
    li t0, 0x2b
    beq s4, t0, Lgvbs_nx
    li t0, 0x2f
    beq s4, t0, Lgvbs_nx
    li t0, 0x3d
    bne s4, t0, Lgvbs_no2
Lgvbs_nx:
    addi s3, s3, 1
    j Lgvbs_l
Lgvbs_yes:
    tail pm_ep_22_1
Lgvbs_no2:
    tail pm_ep_22_0
Lgvbs_no:
    li a0, 0
    ret

.p2align 2
l_g_tsig_lock:
    lla t0, Lg_tsig_lock
    li t1, 1
Lgtl_spin:
    amoswap.w.aq t2, t1, (t0)
    bnez t2, Lgtl_spin
    ret

.p2align 2
l_g_tsig_unlock:
    lla t0, Lg_tsig_lock
    amoswap.w.rl zero, zero, (t0)
    ret

.p2align 2
l_g_tsig_find:
    mv t0, ra
    call pm_pro_24m
    lla s2, Lg_tsig_ring
    li s3, 0
Lgtf_l:
    li t0, CL_TSIG_CAP
    bgeu s3, t0, Lgtf_no
    slli t0, s3, 4
    add s4, s2, t0
    ld a0, 0(s4)
    beqz a0, Lgtf_nx
    mv a1, s1
    call strcmp
    sext.w a0, a0
    beqz a0, Lgtf_hit
Lgtf_nx:
    addi s3, s3, 1
    j Lgtf_l
Lgtf_hit:
    mv a0, s4
    tail pm_ep_24
Lgtf_no:
    tail pm_ep_24_0

.p2align 2
l_g_tsig_put:
    mv t0, ra
    call pm_pro_26m
    beqz s1, Lgtp_ret
    beqz s2, Lgtp_ret
    mv a0, s3
    mv a1, s4
    call l_g_valid_b64_sig
    beqz a0, Lgtp_ret
    mv a0, s1
    mv a1, s2
    call strndup
    mv s5, a0
    beqz s5, Lgtp_ret
    mv a0, s3
    mv a1, s4
    call strndup
    mv s6, a0
    beqz s6, Lgtp_f1
    call l_g_tsig_lock
    mv a0, s5
    call l_g_tsig_find
    beqz a0, Lgtp_ins
    mv s7, a0
    ld a0, 8(s7)
    call free
    sd s6, 8(s7)
    call l_g_tsig_unlock
    j Lgtp_f1
Lgtp_ins:
    lla s7, Lg_tsig_ring
    lla s8, Lg_tsig_idx
    lwu t0, 0(s8)
    andi t1, t0, (CL_TSIG_CAP - 1)
    addiw t0, t0, 1
    sw t0, 0(s8)
    slli t1, t1, 4
    add s7, s7, t1
    ld a0, 0(s7)
    call free
    ld a0, 8(s7)
    call free
    sd s5, 0(s7)
    sd s6, 8(s7)
    call l_g_tsig_unlock
    j Lgtp_ret
Lgtp_f1:
    mv a0, s5
    call free
Lgtp_ret:
    tail pm_ep_26

.p2align 2
l_g_tsig_get:
    mv t0, ra
    call pm_pro_22m
    beqz s1, Lgtg_no
    lbu t0, 0(s1)
    beqz t0, Lgtg_no
    call l_g_tsig_lock
    mv a0, s1
    call l_g_tsig_find
    li s3, 0
    beqz a0, Lgtg_ul
    ld a1, 8(a0)
    beqz a1, Lgtg_ul
    mv a0, s2
    call pm_buf_append_cstr
    li s3, 1
Lgtg_ul:
    call l_g_tsig_unlock
    mv a0, s3
    tail pm_ep_22
Lgtg_no:
    tail pm_ep_22_0

.p2align 2
l_g_req_tcid:
    beqz a0, Lgrt_no
    mv t0, ra
    call pm_pro_20
    li a1, CS_G_TCID_PFX
    call pm_cstr_pfx_match
    sext.w a0, a0
    bltz a0, Lgrt_no2
    li t0, 2
    bltu a0, t0, Lgrt_yes
    lbu t0, 0(a1)
    addi t0, t0, -0x30
    li t1, 10
    bgeu t0, t1, Lgrt_no2
    li t1, 3
    bgeu t0, t1, Lgrt_yes
    lbu t0, 1(a1)
    addi t0, t0, -0x30
    li t1, 10
    bltu t0, t1, Lgrt_yes
Lgrt_no2:
    tail pm_ep_20_0
Lgrt_yes:
    tail pm_ep_20_1
Lgrt_no:
    li a0, 0
    ret

.p2align 2
l_g_is_placeholder_key:
    beqz a0, Lgpk_yes
    lbu t0, 0(a0)
    beqz t0, Lgpk_yes
    mv t0, ra
    call pm_pro_20m
    li a1, CS_V_MARKER
    call pm_scmp
    sext.w a0, a0
    beqz a0, Lgpk_yes2
    lbu t0, 0(s1)
    li t1, 0x3c
    bne t0, t1, Lgpk_no2
    mv a0, s1
    call strlen
    li t1, 2
    bltu a0, t1, Lgpk_no2
    addi a0, a0, -1
    add t0, s1, a0
    lbu t0, 0(t0)
    li t1, 0x3e
    beq t0, t1, Lgpk_yes2
Lgpk_no2:
    tail pm_ep_20_0
Lgpk_yes2:
    tail pm_ep_20_1
Lgpk_yes:
    li a0, 1
    ret

.p2align 2
l_g_has_api_ver:
    mv t0, ra
    call pm_pro_20m
    li a1, CS_V_P_V1
    call pm_sstrstr
    bnez a0, Lghv_yes
    mv a0, s1
    li a1, CS_V_P_V1B
    call pm_sstrstr
    snez a0, a0
    tail pm_ep_20
Lghv_yes:
    tail pm_ep_20_1

.p2align 2
l_g_opt_tcid:
    sext.w t0, a1
    beqz t0, Lgot_r
    beqz a2, Lgot_r
    lbu t0, 0(a2)
    beqz t0, Lgot_r
    mv t0, ra
    call pm_pro_20m
    addi sp, sp, -80
    mv a0, a2
    mv a1, sp
    call pm_cl_san_tcid
    li a1, CS_G_J_PFC_ID
    mv a2, sp
    call pm_bkv19
    tail pm_ep_20
Lgot_r:
    ret

.p2align 2
l_g_build_body:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -192
    mv s5, a4
    slli s6, a5, 32
    srli s6, s6, 32
    mv a0, s5
    call l_g_req_tcid
    sw a0, 96(sp)
    li a1, 0x7b
    call pm_bch19
    mv a0, sp
    li a1, 128
    call pm_buf_init
    mv a0, sp
    mv a1, s2
    mv a2, s3
    mv a3, s4
    call pm_collect_sys
    ld a2, 0(sp)
    ld a3, 8(sp)
    beqz a3, Lgbb_sys_fr
    li a1, CS_G_J_SYS
    call pm_bkvn19
    li a1, CS_G_J_SYS_END
    call pm_bcs19
Lgbb_sys_fr:
    mv a0, sp
    call pm_buf_free
    mv a0, s3
    mv a1, s4
    addi a2, sp, 64
    call pm_cl_find_img_user
    sd a0, 72(sp)
    li a1, CS_G_J_CONT0
    call pm_bcs19
    sd zero, 32(sp)
    li s7, 0
Lgbb_mloop:
    bgeu s7, s4, Lgbb_mend
    li t0, SZ_PM_MSG
    mul t0, s7, t0
    add s8, s3, t0
    lw t1, OFF_MSG_ROLE(s8)
    li t2, 1
    beq t1, t2, Lgbb_user
    li t2, 2
    beq t1, t2, Lgbb_asst
    li t2, 3
    beq t1, t2, Lgbb_tr
    addi s7, s7, 1
    j Lgbb_mloop
Lgbb_user:
    addi a1, sp, 32
    call pm_comma19
    li a1, CS_G_J_U0
    call pm_bcs19
    li a1, CS_G_J_PTXT
    ld a2, OFF_MSG_TEXT(s8)
    ld a3, (OFF_MSG_TEXT + 8)(s8)
    call pm_bkvn19_c
    ld t0, 64(sp)
    bne s8, t0, Lgbb_u_close
    mv a0, s1
    ld a1, 72(sp)
    li a2, CS_SCR_G_IMG
    call pm_cl_emit_img
    sext.w a0, a0
    beqz a0, Lgbb_u_close
    tail pm_ep_28
Lgbb_u_close:
    li a1, CS_G_J_ARR_END
    call pm_bcs19
    addi s7, s7, 1
    j Lgbb_mloop
Lgbb_asst:
    ld s9, OFF_MSG_TC_CNT(s8)
    ld t0, OFF_MSG_TEXT(s8)
    ld t1, (OFF_MSG_TEXT + 8)(s8)
    bnez s9, Lgbb_a_go
    beqz t1, Lgbb_a_skip
Lgbb_a_go:
    addi a1, sp, 32
    call pm_comma19
    li a1, CS_G_J_M0
    call pm_bcs19
    sd zero, 40(sp)
    ld a2, OFF_MSG_TEXT(s8)
    ld a3, (OFF_MSG_TEXT + 8)(s8)
    beqz a2, Lgbb_a_tcs
    beqz a3, Lgbb_a_tcs
    addi a1, sp, 40
    call pm_comma19
    li a1, CS_G_J_PTXT
    ld a2, OFF_MSG_TEXT(s8)
    ld a3, (OFF_MSG_TEXT + 8)(s8)
    call pm_bkvn19_c
Lgbb_a_tcs:
    li s10, 0
Lgbb_a_tcl:
    bgeu s10, s9, Lgbb_a_end
    addi a1, sp, 40
    call pm_comma19
    ld t0, OFF_MSG_TCS(s8)
    slli t1, s10, 5
    add t0, t0, t1
    sd t0, 48(sp)
    li a1, CS_G_J_PFC0
    ld a2, OFF_TC_NAME(t0)
    call pm_bkv19
    li a1, CS_G_J_PFC_ARGS
    call pm_bcs19
    ld t0, 48(sp)
    mv a0, s1
    ld a1, OFF_TC_ARGS(t0)
    ld a2, (OFF_TC_ARGS + 8)(t0)
    call pm_append_raw_json
    ld t0, 48(sp)
    mv a0, s1
    lw a1, 96(sp)
    ld a2, OFF_TC_ID(t0)
    call l_g_opt_tcid
    li a1, 0x7d
    call pm_bch19
    ld t0, 48(sp)
    ld t1, OFF_TC_ID(t0)
    beqz t1, Lgbb_a_notg
    mv a0, sp
    li a1, 128
    call pm_buf_init
    ld t0, 48(sp)
    ld a0, OFF_TC_ID(t0)
    mv a1, sp
    call l_g_tsig_get
    bnez a0, Lgbb_a_emittg
    ld t0, 48(sp)
    ld a0, OFF_TC_ID(t0)
    addi a1, sp, 112
    call pm_cl_san_tcid
    addi a0, sp, 112
    mv a1, sp
    call l_g_tsig_get
    beqz a0, Lgbb_a_frtg
Lgbb_a_emittg:
    li a1, CS_G_J_TSIG
    ld a2, 0(sp)
    ld a3, 8(sp)
    call pm_bkvn19
Lgbb_a_frtg:
    mv a0, sp
    call pm_buf_free
Lgbb_a_notg:
    li a1, 0x7d
    call pm_bch19
    addi s10, s10, 1
    j Lgbb_a_tcl
Lgbb_a_end:
    li a1, CS_G_J_ARR_END
    call pm_bcs19
Lgbb_a_skip:
    addi s7, s7, 1
    j Lgbb_mloop
Lgbb_tr:
    addi a1, sp, 32
    call pm_comma19
    li a1, CS_G_J_U0
    call pm_bcs19
    sd zero, 40(sp)
Lgbb_trl:
    bgeu s7, s4, Lgbb_tre
    li t0, SZ_PM_MSG
    mul t0, s7, t0
    add s8, s3, t0
    lw t1, OFF_MSG_ROLE(s8)
    li t2, 3
    bne t1, t2, Lgbb_tre
    addi a1, sp, 40
    call pm_comma19
    li a1, CS_G_J_PFR0
    ld a2, OFF_MSG_TNAME(s8)
    call pm_bkv19
    lbu t0, OFF_MSG_IS_ERR(s8)
    li a1, CS_G_J_PFR_OUT
    beqz t0, Lgbb_tr_o
    li a1, CS_G_J_PFR_ERR
Lgbb_tr_o:
    ld a2, OFF_MSG_TEXT(s8)
    ld a3, (OFF_MSG_TEXT + 8)(s8)
    call pm_bkvn19
    li a1, 0x7d
    call pm_bch19
    mv a0, s1
    lw a1, 96(sp)
    ld a2, OFF_MSG_TCID(s8)
    call l_g_opt_tcid
    li a1, CS_G_J_CC
    call pm_bcs19
    addi s7, s7, 1
    j Lgbb_trl
Lgbb_tre:
    li a1, CS_G_J_ARR_END
    call pm_bcs19
    j Lgbb_mloop
Lgbb_mend:
    li a1, 0x5d
    call pm_bch19
    mv a0, s1
    mv a1, s2
    li a2, TOOL_FMT_GOOGLE
    call pm_emit_tools_json
    sd s6, 104(sp)
    li a1, CS_SCR_G_GEN
    addi a2, sp, 104
    call pm_jemit19
    tail pm_ep_28_0

.p2align 2
l_g_handle_obj:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -240
    call pm_cl_check_err_fields
    bnez a0, Lgho_done
    mv a0, s2
    li a1, CS_K_PFEED
    call pm_jog
    beqz a0, Lgho_cands
    li a1, CS_K_BRSN
    addi a2, sp, 16
    call pm_jgs
    beqz a0, Lgho_cands
    ld t0, 24(sp)
    beqz t0, Lgho_cands
    li t0, 3
    sw t0, OFF_CS_STOP(s1)
    mv a0, s1
    li a1, CS_G_ERR_BLK
    call pm_cl_set_err_id
    addi a0, s1, OFF_CS_ERR
    ld a1, 16(sp)
    ld a2, 24(sp)
    call pm_buf_append
    j Lgho_done
Lgho_cands:
    mv a0, s2
    li a1, CS_K_CANDS
    call pm_jog
    beqz a0, Lgho_usg
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 4
    bne t0, t1, Lgho_usg
    ld t0, OFF_JVAL_ARR_ITEMS(a0)
    ld t1, (OFF_JVAL_ARR_ITEMS + 8)(a0)
    beqz t1, Lgho_usg
    ld s3, 0(t0)
    beqz s3, Lgho_usg
    mv a0, s3
    li a1, CS_K_CONTENT
    call pm_jog
    beqz a0, Lgho_fin
    li a1, CS_K_PARTS
    call pm_jog
    beqz a0, Lgho_fin
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 4
    bne t0, t1, Lgho_fin
    ld s4, OFF_JVAL_ARR_ITEMS(a0)
    ld s5, (OFF_JVAL_ARR_ITEMS + 8)(a0)
    li s6, 0
Lgho_ploop:
    bgeu s6, s5, Lgho_fin
    slli t0, s6, 3
    add t0, s4, t0
    ld s7, 0(t0)
    beqz s7, Lgho_pnext
    sb zero, 0(sp)
    mv a0, s7
    li a1, CS_K_THOUGHT
    mv a2, sp
    call pm_jgb
    beqz a0, Lgho_txt
    lbu t0, 0(sp)
    bnez t0, Lgho_fc
Lgho_txt:
    mv a0, s7
    li a1, CS_K_TEXT
    addi a2, sp, 16
    call pm_jgs
    beqz a0, Lgho_fc
    mv a0, s1
    ld a1, 16(sp)
    ld a2, 24(sp)
    call pm_cl_emit_text
Lgho_fc:
    mv a0, s7
    li a1, CS_K_FCALL
    call pm_jog
    beqz a0, Lgho_pnext
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 5
    bne t0, t1, Lgho_pnext
    mv s8, a0
    lwu s9, OFF_CS_TCCNT(s1)
    mv a0, s8
    li a1, CS_K_NAME
    addi a2, sp, 16
    call pm_jgs
    bnez a0, Lgho_fc_hasn
    li a0, CS_EMPTY
    call pm_sp
    sd a0, 16(sp)
    sd zero, 24(sp)
Lgho_fc_hasn:
    mv a0, s8
    li a1, CS_K_ID
    addi a2, sp, 32
    call pm_jgs
    beqz a0, Lgho_fc_genid
    ld a1, 32(sp)
    ld a2, 40(sp)
    beqz a2, Lgho_fc_genid
    mv a0, s1
    call pm_cl_slot_find_id
    beqz a0, Lgho_fc_slot
Lgho_fc_genid:
    lla t0, Lg_tc_seq
    li t1, 1
    amoadd.w.aqrl t1, t1, (t0)
    addiw s10, t1, 1
    slli s10, s10, 32
    srli s10, s10, 32
    call pm_now_ms
    sd a0, 208(sp)
    ld t0, 16(sp)
    ld t1, 24(sp)
    li t2, 32
    bleu t1, t2, Lgho_fc_nlen
    mv t1, t2
Lgho_fc_nlen:
    sd t1, 216(sp)
    addi a0, sp, 128
    mv a1, t0
    mv a2, t1
    call memcpy
    ld t1, 216(sp)
    addi t0, sp, 128
    add t2, t0, t1
    sb zero, 0(t2)
    addi a0, sp, 48
    li a1, 80
    li a2, CS_G_TCID_FMT
    addi a3, sp, 128
    ld a4, 208(sp)
    mv a5, s10
    call pm_snpr_id
    addi a0, sp, 48
    call strlen
    addi t0, sp, 48
    sd t0, 32(sp)
    sd a0, 40(sp)
Lgho_fc_slot:
    mv a0, s1
    mv a1, s9
    call pm_cl_slot_get
    mv s10, a0
    beqz s10, Lgho_done
    addi a0, s10, OFF_CTC_ID
    ld a1, 32(sp)
    ld a2, 40(sp)
    call pm_buf_append
    addi a0, s10, OFF_CTC_NAME
    ld a1, 16(sp)
    ld a2, 24(sp)
    call pm_buf_append
    mv a0, s7
    li a1, CS_K_TSIG
    addi a2, sp, 192
    call pm_jgs
    beqz a0, Lgho_fc_args
    ld a0, 32(sp)
    ld a1, 40(sp)
    ld a2, 192(sp)
    ld a3, 200(sp)
    call l_g_tsig_put
Lgho_fc_args:
    mv a0, s8
    li a1, CS_K_ARGS
    call pm_jog
    beqz a0, Lgho_pnext
    addi a1, s10, OFF_CTC_ARGS
    call pm_json_stringify
Lgho_pnext:
    addi s6, s6, 1
    j Lgho_ploop
Lgho_fin:
    mv a0, s3
    li a1, CS_K_FINRSN
    addi a2, sp, 16
    call pm_jgs
    beqz a0, Lgho_usg
    li t0, 1
    sw t0, OFF_CS_GOTFIN(s1)
    ld s4, 16(sp)
    ld s5, 24(sp)
    mv a0, s4
    mv a1, s5
    li a2, CS_G_STOP_TBL
    call pm_str_table_match
    sext.w a0, a0
    beqz a0, Lgho_fin_set
    li t0, 1
    li t1, 2
    beq a0, t0, Lgho_fin_st
    li t0, 3
    sw t0, OFF_CS_STOP(s1)
    mv a0, s1
    li a1, CS_G_ERR_STOP
    call pm_cl_set_err_id
    addi a0, s1, OFF_CS_ERR
    mv a1, s4
    mv a2, s5
    call pm_buf_append
    j Lgho_usg
Lgho_fin_set:
    li t1, 0
Lgho_fin_st:
    sw t1, OFF_CS_STOP(s1)
Lgho_usg:
    mv a0, s2
    li a1, CS_K_USGMETA
    call pm_jog
    beqz a0, Lgho_done
    li a1, CS_G_USG_KEYS
    mv a2, sp
    call pm_jgn_u64_tbl
    ld s4, 0(sp)
    ld s5, 8(sp)
    ld s6, 16(sp)
    ld s7, 24(sp)
    ld s8, 32(sp)
    li t0, 0
    bltu s4, s7, Lgho_u_in0
    sub t0, s4, s7
Lgho_u_in0:
    add t1, s5, s6
    addi t2, s1, OFF_CS_USAGE
    sd t0, OFF_USG_IN(t2)
    sd t1, OFF_USG_OUT(t2)
    sd s7, OFF_USG_CR(t2)
    sd zero, OFF_USG_CW(t2)
    bnez s8, Lgho_utot
    add s8, t0, t1
    add s8, s8, s7
Lgho_utot:
    sd s8, OFF_USG_TOT(t2)
Lgho_done:
    tail pm_ep_28

.p2align 2
l_g_handle_val:
    beqz a1, Lghv_ret
    mv t0, ra
    call pm_pro_24m
    lw t0, OFF_JVAL_TYPE(s2)
    li t1, 5
    bne t0, t1, Lghv_arr
    call l_g_handle_obj
    tail pm_ep_24
Lghv_arr:
    li t1, 4
    bne t0, t1, Lghv_end
    ld s3, OFF_JVAL_ARR_ITEMS(s2)
    ld s4, (OFF_JVAL_ARR_ITEMS + 8)(s2)
    li s5, 0
Lghv_al:
    bgeu s5, s4, Lghv_end
    mv a0, s1
    slli t0, s5, 3
    add t0, s3, t0
    ld a1, 0(t0)
    call l_g_handle_obj
    addi s5, s5, 1
    j Lghv_al
Lghv_end:
    tail pm_ep_24
Lghv_ret:
    ret

.p2align 2
l_g_handle_sse:
    lla a2, l_g_handle_val
    tail pm_cl_handle_sse_json

.p2align 2
l_g_on_bytes:
    lla a3, l_g_handle_sse
    tail pm_cl_sse_on_bytes

.p2align 2
l_raw_collect_cb:
    mv t0, ra
    call pm_pro_22m
    beqz s2, Lrcc_ok
    ld t0, OFF_BUF_LEN(s3)
    li t1, 0x40000
    bgeu t0, t1, Lrcc_ok
    mv a0, s3
    mv a1, s1
    mv a2, s2
    call pm_buf_append
Lrcc_ok:
    tail pm_ep_22_0

.p2align 2
l_g_token_uri_allowed:
    mv t0, ra
    call pm_pro_22m
    beqz s1, Lgtua_no
    li a1, CS_V_HTTPS
    call pm_sstarts
    bnez a0, Lgtua_yes
    beqz s2, Lgtua_no
    mv a0, s2
    li a1, CS_V_HTTP_LB
    call pm_sstarts
    beqz a0, Lgtua_no
    mv a0, s1
    li a1, CS_V_HTTP_LB
    call pm_sstarts
    beqz a0, Lgtua_no
    addi t0, s1, 17
    li t1, 0
Lgtua_dig:
    add t2, t0, t1
    lbu t2, 0(t2)
    addi t3, t2, -0x30
    li t4, 10
    bgeu t3, t4, Lgtua_dend
    addi t1, t1, 1
    li t4, 6
    bgeu t1, t4, Lgtua_no
    j Lgtua_dig
Lgtua_dend:
    beqz t1, Lgtua_no
    beqz t2, Lgtua_yes
    li t4, 0x2f
    bne t2, t4, Lgtua_no
Lgtua_yes:
    tail pm_ep_22_1
Lgtua_no:
    tail pm_ep_22_0

.p2align 2
l_g_vertex_adc_token:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -1104
    sd a4, 0(sp)
    sd a5, 8(sp)
    sd a6, 16(sp)
    sd a7, 24(sp)
    sb zero, 0(s2)
    sb zero, 0(s4)
    li a0, CS_V_PROV
    call pm_sp
    li a1, CS_V_ENV_CREDS
    addi a2, sp, 320
    li a3, 512
    call pm_cl_get_env_id
    sext.w a0, a0
    bgtz a0, Lvat_open
    beqz a0, Lvat_home
    call pm_cl_err_cfg_id
    j Lvat_set_err
Lvat_home:
    li a0, CS_HOME
    call pm_senv
    beqz a0, Lvat_noadc
    mv s7, a0
    call strlen
    li t0, 440
    bgeu a0, t0, Lvat_vlong
    addi a0, sp, 320
    mv a1, s7
    li a2, 440
    call pm_strcpy_n
    li a1, CS_V_ADC_REL
    call pm_sp1
    addi a0, sp, 320
    li a2, 70
    call strncat
Lvat_open:
    addi a0, sp, 320
    addi a1, sp, 232
    li a2, 0
    li a3, 65535
    call pm_auth_read_file_raw
    mv s7, a0
    beqz s7, Lvat_noadc
    ld s8, 232(sp)
    li t0, 2
    blt s8, t0, Lvat_fbuf_noadc
    addi a0, sp, 32
    li a1, 0x40000
    mv a2, s7
    mv a3, s8
    call pm_parse_json_obj
    mv s9, a0
    beqz s9, Lvat_fa_noadc
    mv a0, s9
    li a1, CS_V_K_TYPE
    addi a2, sp, 64
    call pm_jgs
    beqz a0, Lvat_fa_noadc
    ld a0, 64(sp)
    ld a1, 72(sp)
    li a2, CS_V_CREDS_TYPES
    call pm_str_table_match
    sext.w a0, a0
    beqz a0, Lvat_sa_err
    li t0, 1
    bne a0, t0, Lvat_fa_noadc
    mv a0, s9
    li a1, CS_V_K_QPROJ
    addi a2, sp, 64
    call pm_jgs
    beqz a0, Lvat_noqp
    ld a1, 64(sp)
    ld a2, 72(sp)
    ld t0, 0(sp)
    bgeu a2, t0, Lvat_qp_long
    mv a0, s4
    call memcpy
    ld a2, 72(sp)
    add t0, s4, a2
    sb zero, 0(t0)
    mv a0, s4
    call pm_has_crlf
    bnez a0, Lvat_qp_crlf
Lvat_noqp:
    li a0, CS_V_ADC_FIELDS
    call pm_sp
    mv s5, a0
    li s6, 0
Lvat_jloop:
    slli t0, s6, 2
    add t0, s5, t0
    lhu a1, 0(t0)
    mv a0, s9
    addi a2, sp, 64
    slli t1, s6, 4
    add a2, a2, t1
    call pm_jgs
    beqz a0, Lvat_fa_noadc
    addi s6, s6, 1
    li t0, 3
    bltu s6, t0, Lvat_jloop
    addi a0, sp, 112
    li a1, 256
    call pm_buf_init
    mv a0, s9
    li a1, CS_V_K_TURI
    addi a2, sp, 136
    call pm_jgs
    beqz a0, Lvat_defuri
    ld a1, 136(sp)
    ld a2, 144(sp)
    beqz a2, Lvat_defuri
    addi a0, sp, 112
    call pm_buf_append
    ld a0, (112 + OFF_BUF_DATA)(sp)
    ld a1, 24(sp)
    call l_g_token_uri_allowed
    bnez a0, Lvat_mkform
    addi a0, sp, 112
    call pm_buf_free
    li s10, CS_V_ERR_HTTPS
    j Lvat_fa_custom
Lvat_defuri:
    addi a0, sp, 112
    li a1, CS_V_TOK_URL
    call pm_bcs
Lvat_mkform:
    addi a0, sp, 160
    li a1, 2
    li a2, 512
    call pm_buf_init_n
    li s6, 0
Lvat_floop:
    slli t0, s6, 2
    add t0, s5, t0
    lhu a1, 2(t0)
    addi a0, sp, 160
    call pm_bcs
    addi t0, sp, 64
    slli t1, s6, 4
    add t0, t0, t1
    addi a0, sp, 160
    ld a1, 0(t0)
    ld a2, 8(t0)
    call pm_cl_urlencode
    addi s6, s6, 1
    li t0, 3
    bltu s6, t0, Lvat_floop
    addi a0, sp, 32
    call pm_arena_destroy
    mv a0, s7
    mv a1, s8
    call pm_zero_free
    li a0, CS_HDR_FORM
    call pm_sp
    sd a0, 208(sp)
    sd zero, 216(sp)
    ld a0, (112 + OFF_BUF_DATA)(sp)
    addi a1, sp, 208
    addi a2, sp, 160
    mv a3, s1
    lla a4, l_raw_collect_cb
    addi a5, sp, 184
    addi a6, sp, 224
    addi a7, sp, 832
    call pm_cl_http_post
    sext.w s8, a0
    addi a0, sp, 160
    call pm_buf_zero_free
    addi a0, sp, 112
    call pm_buf_free
    bnez s8, Lvat_tok_fail
    ld t0, 224(sp)
    addi t0, t0, -200
    li t1, 100
    bgeu t0, t1, Lvat_tok_fail
    addi a0, sp, 32
    li a1, 0x40000
    ld a2, 184(sp)
    ld a3, 192(sp)
    call pm_parse_json_obj
    mv s9, a0
    beqz s9, Lvat_tok_fa_fail
    mv a0, s9
    li a1, CS_V_K_ATOK
    addi a2, sp, 64
    call pm_jgs
    beqz a0, Lvat_tok_fa_fail
    ld s10, 64(sp)
    ld s6, 72(sp)
    beqz s6, Lvat_tok_fa_fail
    bgeu s6, s3, Lvat_tok_long
    mv a0, s2
    mv a1, s10
    mv a2, s6
    call memcpy
    add t0, s2, s6
    sb zero, 0(t0)
    mv a0, s2
    call pm_has_crlf
    bnez a0, Lvat_tok_crlf
    addi a0, sp, 32
    call pm_arena_destroy
    addi a0, sp, 184
    call pm_buf_zero_free
    tail pm_ep_28_0
Lvat_tok_crlf:
    sb zero, 0(s2)
    li s10, CS_ERR_CRLF
    j Lvat_tok_fa_err
Lvat_tok_long:
    li s10, CS_V_ERR_TLONG
    j Lvat_tok_fa_err
Lvat_tok_fa_fail:
    li s10, CS_V_ERR_TOK
Lvat_tok_fa_err:
    addi a0, sp, 32
    call pm_arena_destroy
    j Lvat_tok_err2
Lvat_tok_fail:
    li s10, CS_V_ERR_TOK
Lvat_tok_err2:
    addi a0, sp, 184
    call pm_buf_zero_free
    mv a0, s10
    j Lvat_set_err
Lvat_qp_long:
    li s10, CS_ERR_VAL_LONG
    j Lvat_fa_custom
Lvat_qp_crlf:
    sb zero, 0(s4)
    li s10, CS_ERR_CRLF
    j Lvat_fa_custom
Lvat_sa_err:
    li s10, CS_V_ERR_SA
Lvat_fa_custom:
    addi a0, sp, 32
    call pm_arena_destroy
    mv a0, s7
    mv a1, s8
    call pm_zero_free
    mv a0, s10
    j Lvat_set_err
Lvat_fa_noadc:
    addi a0, sp, 32
    call pm_arena_destroy
Lvat_fbuf_noadc:
    mv a0, s7
    mv a1, s8
    call pm_zero_free
    j Lvat_noadc
Lvat_noadc:
    li a0, CS_V_ERR_ADC
    j Lvat_set_err
Lvat_vlong:
    li a0, CS_ERR_VAL_LONG
Lvat_set_err:
    call pm_sp
    mv a1, a0
    ld a0, 8(sp)
    ld a2, 16(sp)
    addi a2, a2, -1
    call pm_strcpy_n
    tail pm_ep_28_1

.p2align 2
l_g_append_vpath:
    mv t0, ra
    call pm_pro_22m
    lbu t0, 0(s2)
    beqz t0, Lgav_pub
    lbu t0, 0(s3)
    beqz t0, Lgav_pub
    li a1, CS_V_P_PROJS
    call pm_bcs19
    mv a0, s2
    call strlen
    mv a2, a0
    mv a0, s1
    mv a1, s2
    call pm_cl_urlencode
    mv a0, s1
    li a1, CS_V_P_LOCS
    mv a2, s3
    call pm_bcs_cstr
Lgav_pub:
    mv a0, s1
    li a1, CS_V_P_PUBG
    mv a2, s4
    call pm_bcs_cstr
    li a1, CS_G_P_STREAM
    call pm_bcs19
    tail pm_ep_22

.globl pm_google_stream
.p2align 2
pm_google_stream:
    mv t0, ra
    call pm_pro_28s
    addi sp, sp, -1280
    sd s5, 0(sp)
    sd a5, 8(sp)
    mv s5, a6
    call pm_str_ensure
    mv a0, s1
    mv a1, s4
    call pm_cl_abort_if
    bnez a0, Lgs_exit
Lgs_noab0:
    li s6, 5
    beqz s5, Lgs_model
    lw t0, OFF_PCFG_KIND(s5)
    li t1, 6
    bne t0, t1, Lgs_model
    mv s6, t0
Lgs_model:
    mv a0, s5
    li a1, CS_G_DEF_MOD
    call pm_cl_resolve_model
    mv s7, a0
    mv s8, a1
    li a0, 1
    li a1, CL_KEY_CAP
    call calloc
    mv s9, a0
    beqz s9, Lgs_exit
    sd zero, 16(sp)
    sb zero, 800(sp)
    addi a0, sp, 32
    li a1, 256
    call pm_buf_init
    li t0, 6
    beq s6, t0, Lgs_vertex_auth
    mv a0, s5
    li a1, CS_G_ENV_KEY
    mv a2, s9
    li a3, CL_KEY_CAP
    call pm_cl_resolve_key
    sext.w s10, a0
    bgez s10, Lgs_g_key_ok
    li a1, CS_V_ERR_TLONG
    li t0, -2
    bne s10, t0, Lgs_err_id
    li a1, CS_ERR_CRLF
    j Lgs_err_id
Lgs_g_key_ok:
    addi a0, sp, 32
    mv a1, s5
    li a2, 0
    li a3, CS_G_DEF_URL
    call pm_cl_url_base
    ld a0, (32 + OFF_BUF_DATA)(sp)
    li a1, CS_G_DEF_URL
    call pm_scmp
    sext.w a0, a0
    bnez a0, Lgs_g_url_build
    bnez s10, Lgs_g_url_build
    li a1, CS_G_ERR_KEY
    j Lgs_err_id
Lgs_g_url_build:
    ld a0, (32 + OFF_BUF_DATA)(sp)
    li a1, CS_G_P_SC_CHK
    call pm_sstrstr
    bnez a0, Lgs_build_body
    mv a0, s7
    li a1, CS_G_P_MODELS_PFX
    call pm_sstarts
    beqz a0, Lgs_g_add_modseg
    addi a0, sp, 32
    li a1, 0x2f
    call pm_buf_append_char
    j Lgs_g_add_modname
Lgs_g_add_modseg:
    addi a0, sp, 32
    li a1, CS_G_P_MODELS
    call pm_bcs
Lgs_g_add_modname:
    addi a0, sp, 32
    mv a1, s7
    call pm_buf_append_cstr
    addi a0, sp, 32
    li a1, CS_G_P_STREAM
    call pm_bcs
    j Lgs_build_body
Lgs_vertex_auth:
    sb zero, 928(sp)
    sb zero, 1056(sp)
    li a0, CS_V_PROV
    call pm_sp
    mv s10, a0
    li a1, CS_V_ENV_PROJ
    addi a2, sp, 928
    li a3, 128
    call pm_cl_get_env_id
    sext.w a0, a0
    bgtz a0, Lgs_v_gotproj
    bltz a0, Lgs_v_env_err
    mv a0, s10
    li a1, CS_V_ENV_GPROJ
    addi a2, sp, 928
    li a3, 128
    call pm_cl_get_env_id
    sext.w a0, a0
    bltz a0, Lgs_v_env_err
Lgs_v_gotproj:
    mv a0, s10
    li a1, CS_V_ENV_LOC
    addi a2, sp, 1056
    li a3, 128
    call pm_cl_get_env_id
    sext.w a0, a0
    bltz a0, Lgs_v_env_err
    lbu t0, 1056(sp)
    beqz t0, Lgs_v_key_step
    addi a0, sp, 1056
    call pm_cl_is_valid_region
    bnez a0, Lgs_v_key_step
    li a1, CS_ERR_BADLOC
    j Lgs_err_id
Lgs_v_env_err:
    call pm_cl_err_cfg_id
    mv a1, a0
    j Lgs_err_id
Lgs_v_key_step:
    mv a0, s5
    li a1, CS_V_ENV_KEY
    mv a2, s9
    li a3, CL_KEY_CAP
    call pm_cl_resolve_key
    sext.w a0, a0
    bgtz a0, Lgs_v_chk_ph
    bltz a0, Lgs_v_env_err
    mv a0, s10
    li a1, CS_V_ENV_KEY
    mv a2, s9
    li a3, CL_KEY_CAP
    call pm_cl_get_env_id
    sext.w a0, a0
    bltz a0, Lgs_v_env_err
Lgs_v_chk_ph:
    mv a0, s9
    call l_g_is_placeholder_key
    beqz a0, Lgs_v_url
    sb zero, 0(s9)
    li t0, 1
    sw t0, 16(sp)
    li a7, 0
    beqz s5, Lgs_v_adc_call
    ld a7, OFF_PCFG_URL(s5)
Lgs_v_adc_call:
    mv a0, s4
    mv a1, s9
    li a2, CL_KEY_CAP
    addi a3, sp, 800
    li a4, 128
    addi a5, sp, 544
    li a6, 256
    call l_g_vertex_adc_token
    sext.w a0, a0
    beqz a0, Lgs_v_url
    mv a0, s1
    addi a1, sp, 544
    call pm_cl_make_err
    j Lgs_clean_url
Lgs_v_url:
    li s10, 0
    beqz s5, Lgs_v_url_def
    ld t0, OFF_PCFG_URL(s5)
    beqz t0, Lgs_v_url_def
    lbu t1, 0(t0)
    beqz t1, Lgs_v_url_def
    mv s10, t0
    mv a0, s10
    li a1, CS_V_LOC_TPL
    call pm_sstrstr
    beqz a0, Lgs_v_url_cust
Lgs_v_url_def:
    lbu t0, 928(sp)
    beqz t0, Lgs_v_nopl
    lbu t0, 1056(sp)
    beqz t0, Lgs_v_nopl
    addi a0, sp, 1056
    li a1, CS_V_GLOBAL
    call pm_scmp
    sext.w a0, a0
    beqz a0, Lgs_v_glb_host
    addi a0, sp, 32
    li a1, CS_V_HTTPS
    addi a2, sp, 1056
    call pm_bcs_cstr
    addi a0, sp, 32
    li a1, CS_V_HOST_SFX
    call pm_bcs
    j Lgs_v_pl_path
Lgs_v_nopl:
    lw t0, 16(sp)
    beqz t0, Lgs_v_nopl_go
    li a1, CS_V_ERR_PL
    j Lgs_err_id
Lgs_v_nopl_go:
    sb zero, 928(sp)
Lgs_v_glb_host:
    addi a0, sp, 32
    li a1, CS_V_HTTPS
    call pm_bcs
    addi a0, sp, 32
    li a1, CS_V_HOST_GLB
    call pm_bcs
Lgs_v_pl_path:
    addi a0, sp, 32
    li a1, CS_V_P_V1
    call pm_bcs
    j Lgs_v_tail
Lgs_v_url_cust:
    addi a0, sp, 32
    mv a1, s10
    call pm_buf_append_cstr
    addi a0, sp, 32
    call pm_buf_strip_slash
    ld a0, (32 + OFF_BUF_DATA)(sp)
    li a1, CS_G_P_SC_CHK
    call pm_sstrstr
    bnez a0, Lgs_build_body
    ld a0, (32 + OFF_BUF_DATA)(sp)
    call l_g_has_api_ver
    bnez a0, Lgs_v_tail
    addi a0, sp, 32
    li a1, CS_V_P_V1
    call pm_bcs
Lgs_v_tail:
    addi a0, sp, 32
    addi a1, sp, 928
    addi a2, sp, 1056
    mv a3, s7
    call l_g_append_vpath
Lgs_build_body:
    addi a0, sp, 56
    li a1, 1024
    call pm_buf_init
    addi a0, sp, 56
    mv a1, s5
    mv a2, s2
    mv a3, s3
    mv a4, s7
    mv a5, s8
    call l_g_build_body
    sext.w a0, a0
    beqz a0, Lgs_do_http
    addi a0, sp, 56
    call pm_buf_free
    li a1, CS_IMAGE_ERR
Lgs_err_id:
    mv a0, s1
    call pm_cl_make_err_id
    j Lgs_clean_url
Lgs_do_http:
    mv a0, s6
    mv a1, s4
    ld a2, 0(sp)
    ld a3, 8(sp)
    call pm_cl_state_new
    mv s10, a0
    addi a0, sp, 80
    li a1, 2
    li a2, 128
    call pm_buf_init_n
    addi s7, sp, 128
    li a0, CS_HDR_CT
    call pm_sp
    sd a0, 0(s7)
    addi s7, s7, 8
    lbu t0, 0(s9)
    beqz t0, Lgs_hdr_qp
    lw t0, 16(sp)
    li a1, CS_HDR_GKEY
    beqz t0, Lgs_hdr_k
    li a1, CS_HDR_AUTH
Lgs_hdr_k:
    addi a0, sp, 80
    mv a2, s9
    mv a3, s7
    call pm_cl_hdr_kv
    mv s7, a0
Lgs_hdr_qp:
    lbu t0, 800(sp)
    beqz t0, Lgs_hdr_null
    addi a0, sp, 104
    li a1, CS_HDR_GPROJ
    addi a2, sp, 800
    mv a3, s7
    call pm_cl_hdr_kv
    mv s7, a0
Lgs_hdr_null:
    sd zero, 0(s7)
    ld a0, (32 + OFF_BUF_DATA)(sp)
    addi a1, sp, 128
    addi a2, sp, 56
    mv a3, s4
    lla a4, l_g_on_bytes
    mv a5, s10
    addi a6, sp, 168
    addi a7, sp, 544
    call pm_cl_http_post
    sext.w s8, a0
    addi a0, sp, 80
    call pm_buf_zero_free
    addi a0, sp, 104
    call pm_buf_free
    mv a0, s9
    li a1, CL_KEY_CAP
    call pm_zero
    mv a0, s10
    lla a1, l_g_handle_sse
    call pm_cl_sse_end
    mv a0, s10
    mv a1, s8
    ld a2, 168(sp)
    lla a3, l_g_handle_val
    li a4, 1
    call pm_cl_parse_raw_if
Lgs_fin:
    mv a0, s1
    mv a1, s10
    mv a2, s8
    ld a3, 168(sp)
    addi a4, sp, 544
    call pm_cl_finish
    mv a0, s10
    call pm_cl_state_free
    addi a0, sp, 56
    call pm_buf_free
Lgs_clean_url:
    addi a0, sp, 32
    call pm_buf_free
    mv a0, s9
    li a1, CL_KEY_CAP
    call pm_zero_free
Lgs_exit:
    tail pm_ep_28

.bss
.p2align 3
Lg_tc_seq:
    .zero 8
Lg_tsig_lock:
    .zero 8
Lg_tsig_idx:
    .zero 8
Lg_tsig_ring:
    .zero 1024

.section .note.GNU-stack,"",@progbits

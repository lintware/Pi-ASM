.include "pm_asm_abi_linux_riscv64.inc"

.equ PM_JSON_NULL, 0
.equ PM_JSON_BOOL, 1
.equ PM_JSON_NUMBER, 2
.equ PM_JSON_STRING, 3
.equ PM_JSON_ARRAY, 4
.equ PM_JSON_OBJECT, 5

.equ OFF_JP_ARENA, 0
.equ OFF_JP_SRC, 8
.equ OFF_JP_LEN, 16
.equ OFF_JP_POS, 24
.equ OFF_JP_ERR, 32
.equ OFF_JP_STRM, 40
.equ SZ_JP, 48

.text

.p2align 2
l_jp_err:
    lla t0, l_err_json
    sd t0, OFF_JP_ERR(a0)
    li a0, 0
    ret

.p2align 2
l_jp_skip_ws:
    ld t0, OFF_JP_SRC(a0)
    ld t1, OFF_JP_LEN(a0)
    ld t2, OFF_JP_POS(a0)
    li t4, 0x2600
Lws_loop:
    bgeu t2, t1, Lws_done
    add t5, t0, t2
    lbu t3, 0(t5)
    li t5, 0x20
    bltu t5, t3, Lws_done
    beq t3, t5, Lws_next
    srlw t5, t4, t3
    andi t5, t5, 1
    beqz t5, Lws_done
Lws_next:
    addi t2, t2, 1
    j Lws_loop
Lws_done:
    sd t2, OFF_JP_POS(a0)
    ret

.p2align 4
l_jp_alloc_val:
    ld t0, OFF_JP_ARENA(a0)
    ld t1, OFF_ARENA_OFFSET(t0)
    addi t1, t1, 7
    andi t1, t1, -8
    addi t2, t1, SZ_PM_JSON_VAL
    ld t3, OFF_ARENA_CAP(t0)
    bltu t3, t2, Lav_oom
    sd t2, OFF_ARENA_OFFSET(t0)
    ld t4, OFF_ARENA_PEAK(t0)
    bgeu t4, t2, Lav_np
    sd t2, OFF_ARENA_PEAK(t0)
Lav_np:
    ld t5, OFF_ARENA_BASE(t0)
    add t0, t5, t1
    sd zero, 0(t0)
    sd zero, 8(t0)
    sd zero, 16(t0)
    sd zero, 24(t0)
    sw a1, OFF_JVAL_TYPE(t0)
    mv a0, t0
    ret
Lav_oom:
    j l_jp_err

.p2align 2
l_hex4:
    li a1, 0
    li a2, 4
Lh4_loop:
    lbu a3, 0(a0)
    addi a0, a0, 1
    addi a4, a3, -0x30
    li t0, 9
    bleu a4, t0, Lh4_ok
    ori a3, a3, 0x20
    addi a4, a3, -0x61
    li t0, 5
    bltu t0, a4, Lh4_bad
    addi a4, a4, 10
Lh4_ok:
    slli a1, a1, 4
    or a1, a1, a4
    addi a2, a2, -1
    bnez a2, Lh4_loop
    mv a0, a1
    ret
Lh4_bad:
    li a0, -1
    ret

.p2align 2
l_jp_parse_string_escaped:
    mv t0, ra
    call pm_pro_28m
    ld s5, OFF_JP_SRC(s1)
    ld s7, OFF_JP_LEN(s1)
    ld s6, OFF_JP_POS(s1)
    lbu s8, OFF_JP_STRM(s1)
    add s6, s5, s6
    add s7, s5, s7
    mv t0, s6
Lse_len_scan:
    bgeu t0, s7, Lse_len_end
    lbu t1, 0(t0)
    addi t0, t0, 1
    li t2, 0x22
    beq t1, t2, Lse_len_end
    li t2, 0x5c
    bne t1, t2, Lse_len_scan
    bgeu t0, s7, Lse_len_end
    addi t0, t0, 1
    j Lse_len_scan
Lse_len_end:
    sub a1, t0, s6
    addi a1, a1, 4
    ld a0, OFF_JP_ARENA(s1)
    li a2, 1
    call pm_arena_alloc
    beqz a0, Lse_fail
    mv s3, a0
    mv s4, a0
Lse_loop:
    bgeu s6, s7, Lse_eof
    lbu t0, 0(s6)
    addi s6, s6, 1
    li t1, 0x22
    beq t0, t1, Lse_ok
    li t1, 0x5c
    beq t0, t1, Lse_bs
    bnez s8, Lse_put
    li t1, 0x20
    bltu t0, t1, Lse_fail
Lse_put:
    sb t0, 0(s4)
    addi s4, s4, 1
    j Lse_loop
Lse_bs:
    bgeu s6, s7, Lse_eof
    lbu t0, 0(s6)
    addi s6, s6, 1
    lla t1, l_esc_tbl
Lse_escan:
    lbu t2, 0(t1)
    beqz t2, Lse_eno
    beq t2, t0, Lse_ehit
    addi t1, t1, 2
    j Lse_escan
Lse_ehit:
    lbu t0, 1(t1)
    j Lse_put
Lse_eno:
    li t1, 0x75
    beq t0, t1, Lse_uni
Lse_bs_raw:
    beqz s8, Lse_fail
    li t1, 0x5c
    sb t1, 0(s4)
    addi s4, s4, 1
    j Lse_put
Lse_uni:
    addi t1, s6, 4
    bltu s7, t1, Lse_ushrt
    mv a0, s6
    call l_hex4
    bltz a0, Lse_ubad
    addi s6, s6, 4
    mv s9, a0
    srliw t1, s9, 10
    li t2, 0x36
    bne t1, t2, Lse_uenc
    addi t1, s6, 6
    bltu s7, t1, Lse_uenc
    lbu t1, 0(s6)
    li t2, 0x5c
    bne t1, t2, Lse_uenc
    lbu t1, 1(s6)
    li t2, 0x75
    bne t1, t2, Lse_uenc
    addi a0, s6, 2
    call l_hex4
    srliw t1, a0, 10
    li t2, 0x37
    bne t1, t2, Lse_uenc
    addi s6, s6, 6
    andi t0, a0, 0x3ff
    andi t1, s9, 0x3ff
    slli t1, t1, 10
    or t0, t0, t1
    li t1, 0x10000
    add s9, t0, t1
Lse_uenc:
    mv a0, s9
    mv a1, s4
    call pm_utf8_encode
    add s4, s4, a0
    j Lse_loop
Lse_ushrt:
    beqz s8, Lse_fail
    mv s6, s7
    j Lse_ok
Lse_ubad:
    li t0, 0x75
    j Lse_bs_raw
Lse_eof:
    bnez s8, Lse_ok
Lse_fail:
    mv a0, s1
    call l_jp_err
    j Lse_done
Lse_ok:
    sb zero, 0(s4)
    sub s4, s4, s3
    sd s3, 0(s2)
    sd s4, 8(s2)
    li a0, 1
Lse_done:
    sub t0, s6, s5
    sd t0, OFF_JP_POS(s1)
    tail pm_ep_28

.p2align 4
l_jp_parse_string_raw:
    ld t0, OFF_JP_SRC(a0)
    ld t1, OFF_JP_LEN(a0)
    ld t2, OFF_JP_POS(a0)
    bgeu t2, t1, Lsr_exp
    add t4, t0, t2
    lbu t3, 0(t4)
    li t5, 0x22
    bne t3, t5, Lsr_exp
    addi t2, t2, 1
    mv t4, t2
    addi t5, t2, 32
    bleu t5, t1, Lsr_fast
    mv t5, t1
Lsr_fast:
    bgeu t4, t5, Lsr_use_neon
    add t6, t0, t4
    lbu t3, 0(t6)
    li t6, 0x22
    beq t3, t6, Lsr_fast_hit
    li t6, 0x5c
    beq t3, t6, Lsr_go_esc
    addi t4, t4, 1
    j Lsr_fast
Lsr_fast_hit:
    add t5, t0, t2
    sub t6, t4, t2
    sd t5, 0(a1)
    sd t6, 8(a1)
    addi t4, t4, 1
    sd t4, OFF_JP_POS(a0)
    li a0, 1
    ret
Lsr_go_esc:
    sd t2, OFF_JP_POS(a0)
    j l_jp_parse_string_escaped
Lsr_use_neon:
    sd t2, OFF_JP_POS(a0)
    mv t0, ra
    call pm_pro_22m
    ld t0, OFF_JP_SRC(s1)
    ld t1, OFF_JP_LEN(s1)
    ld s3, OFF_JP_POS(s1)
    add a0, t0, s3
    sub a1, t1, s3
    call pm_neon_json_str_end
    ld t0, OFF_JP_SRC(s1)
    ld t1, OFF_JP_LEN(s1)
    bltz a0, Lsr_neg
    add t2, s3, a0
    add t3, t0, t2
    lbu t3, 0(t3)
    li t4, 0x22
    bne t3, t4, Lsr_esc
    addi t2, t2, 1
    j Lsr_ok
Lsr_neg:
    lbu t3, OFF_JP_STRM(s1)
    beqz t3, Lsr_esc
    sub a0, t1, s3
    mv t2, t1
Lsr_ok:
    add t3, t0, s3
    sd t3, 0(s2)
    sd a0, 8(s2)
    sd t2, OFF_JP_POS(s1)
    tail pm_ep_22_1
Lsr_esc:
    mv a0, s1
    mv a1, s2
    call l_jp_parse_string_escaped
    tail pm_ep_22
Lsr_exp:
    j l_jp_err

.p2align 2
l_jp_grow_arr:
    mv t0, ra
    call pm_pro_24m
    li s5, 8
    beqz s3, Lga_cap
    slli s5, s3, 1
Lga_cap:
    mul a1, s5, s4
    ld a0, OFF_JP_ARENA(s1)
    li a2, 8
    call pm_arena_alloc
    beqz a0, Lga_oom
    beqz s3, Lga_done
    mv a1, s2
    mul a2, s3, s4
    call memcpy
Lga_done:
    mv a1, s5
    tail pm_ep_24
Lga_oom:
    mv a0, s1
    call l_jp_err
    tail pm_ep_24

.p2align 2
l_jp_sep:
    mv t6, ra
    call l_jp_skip_ws
    lbu a2, OFF_JP_STRM(a0)
    bgeu t2, t1, Lsep_eof
    li t4, 0x2c
    beq t3, t4, Lsep_adv
    beq t3, a1, Lsep_adv
    bnez a2, Lsep_zero
Lsep_err:
    call l_jp_err
    li a0, -1
    jr t6
Lsep_eof:
    beqz a2, Lsep_err
    li a0, 1
    jr t6
Lsep_adv:
    addi t2, t2, 1
    sd t2, OFF_JP_POS(a0)
    li t4, 0x2c
    sub a0, t3, t4
    snez a0, a0
    jr t6
Lsep_zero:
    li a0, 0
    jr t6

.p2align 2
l_jp_parse_array:
    mv t0, ra
    call pm_pro_26m
    li a1, PM_JSON_ARRAY
    call l_jp_alloc_val
    beqz a0, Lpa_ret
    mv s3, a0
    ld t0, OFF_JP_POS(s1)
    addi t0, t0, 1
    sd t0, OFF_JP_POS(s1)
    li s4, 0
    li s5, 0
    li s6, 0
Lpa_loop:
    mv a0, s1
    call l_jp_skip_ws
    bgeu t2, t1, Lpa_after
    li t4, 0x5d
    bne t3, t4, Lpa_elem
    addi t2, t2, 1
    sd t2, OFF_JP_POS(s1)
    j Lpa_done
Lpa_elem:
    mv a0, s1
    addiw a1, s2, 1
    call l_jp_parse_value
    beqz a0, Lpa_after
    mv s7, a0
    bne s5, s6, Lpa_store
    mv a0, s1
    mv a1, s4
    mv a2, s5
    li a3, 8
    call l_jp_grow_arr
    beqz a0, Lpa_ret
    mv s4, a0
    mv s6, a1
Lpa_store:
    slli t0, s5, 3
    add t0, s4, t0
    sd s7, 0(t0)
    addi s5, s5, 1
    mv a0, s1
    li a1, 0x5d
    call l_jp_sep
    bltz a0, Lpa_err
    bgtz a0, Lpa_done
    j Lpa_loop
Lpa_after:
    lbu t0, OFF_JP_STRM(s1)
    bnez t0, Lpa_done
Lpa_err:
    mv a0, s1
    call l_jp_err
    tail pm_ep_26
Lpa_done:
    sd s4, OFF_JVAL_ARR_ITEMS(s3)
    sd s5, OFF_JVAL_ARR_COUNT(s3)
    sd s6, OFF_JVAL_ARR_CAP(s3)
    mv a0, s3
Lpa_ret:
    tail pm_ep_26

.p2align 2
l_jp_parse_object:
    mv t0, ra
    call pm_pro_26m
    addi sp, sp, -16
    li a1, PM_JSON_OBJECT
    call l_jp_alloc_val
    beqz a0, Lpo_ret
    mv s3, a0
    ld s8, OFF_JP_SRC(s1)
    ld t2, OFF_JP_POS(s1)
    addi t2, t2, 1
    sd t2, OFF_JP_POS(s1)
    li s7, 8
    li s5, 0
    ld a0, OFF_JP_ARENA(s1)
    li a1, 192
    li a2, 8
    call pm_arena_alloc
    beqz a0, Lpo_err
    mv s4, a0
Lpo_loop:
    ld t1, OFF_JP_LEN(s1)
    ld t2, OFF_JP_POS(s1)
    bgeu t2, t1, Lpo_eof_err
    add t4, s8, t2
    lbu t3, 0(t4)
    li t4, 0x20
    bltu t4, t3, Lpo_chk_end
    mv a0, s1
    call l_jp_skip_ws
    bgeu t2, t1, Lpo_eof_err
Lpo_chk_end:
    li t4, 0x7d
    bne t3, t4, Lpo_key
    addi t2, t2, 1
    sd t2, OFF_JP_POS(s1)
    j Lpo_done
Lpo_key:
    mv a0, s1
    mv a1, sp
    call l_jp_parse_string_raw
    beqz a0, Lpo_eof_err
Lpo_colon:
    ld t1, OFF_JP_LEN(s1)
    ld t2, OFF_JP_POS(s1)
    bgeu t2, t1, Lpo_eof_err
    add t4, s8, t2
    lbu t3, 0(t4)
    li t4, 0x3a
    bne t3, t4, Lpo_col_slow
Lpo_col_ok:
    addi t2, t2, 1
    sd t2, OFF_JP_POS(s1)
Lpo_val:
    mv a0, s1
    addiw a1, s2, 1
    call l_jp_parse_value
    beqz a0, Lpo_eof_err
    mv s6, a0
    beq s5, s7, Lpo_grow
Lpo_store:
    slli t0, s5, 1
    add t0, t0, s5
    slli t0, t0, 3
    add t0, s4, t0
    ld t1, 0(sp)
    ld t2, 8(sp)
    sd t1, OFF_JKV_KEY(t0)
    sd t2, (OFF_JKV_KEY + 8)(t0)
    sd s6, OFF_JKV_VAL(t0)
    addi s5, s5, 1
    ld t1, OFF_JP_LEN(s1)
    ld t2, OFF_JP_POS(s1)
    bgeu t2, t1, Lpo_sep_slow
    add t4, s8, t2
    lbu t3, 0(t4)
    li t4, 0x2c
    bne t3, t4, Lpo_sep_chk_r
    addi t2, t2, 1
    sd t2, OFF_JP_POS(s1)
    j Lpo_loop
Lpo_sep_chk_r:
    li t4, 0x7d
    bne t3, t4, Lpo_sep_slow
    addi t2, t2, 1
    sd t2, OFF_JP_POS(s1)
    j Lpo_done
Lpo_col_slow:
    mv a0, s1
    call l_jp_skip_ws
    bgeu t2, t1, Lpo_eof_err
    li t4, 0x3a
    beq t3, t4, Lpo_col_ok
    lbu t3, OFF_JP_STRM(s1)
    bnez t3, Lpo_val
    j Lpo_err
Lpo_grow:
    mv a0, s1
    mv a1, s4
    mv a2, s5
    li a3, SZ_PM_JSON_KV
    call l_jp_grow_arr
    beqz a0, Lpo_ret
    mv s4, a0
    mv s7, a1
    j Lpo_store
Lpo_sep_slow:
    mv a0, s1
    li a1, 0x7d
    call l_jp_sep
    bltz a0, Lpo_err
    bgtz a0, Lpo_done
    j Lpo_loop
Lpo_eof_err:
    lbu t0, OFF_JP_STRM(s1)
    bnez t0, Lpo_done
Lpo_err:
    mv a0, s1
    call l_jp_err
    j Lpo_ret
Lpo_done:
    sd s4, OFF_JVAL_OBJ_ENTRIES(s3)
    sd s5, OFF_JVAL_OBJ_COUNT(s3)
    sd s7, OFF_JVAL_OBJ_CAP(s3)
    mv a0, s3
Lpo_ret:
    tail pm_ep_26

.p2align 4
l_jp_parse_number:
    ld t0, OFF_JP_SRC(a0)
    ld t1, OFF_JP_LEN(a0)
    ld t2, OFF_JP_POS(a0)
    bgeu t2, t1, Lpn_bad_fast
    mv a2, t2
    li a3, 0
    add t4, t0, t2
    lbu t3, 0(t4)
    li t5, 0x2d
    bne t3, t5, Lpn_fi_chk
    li a3, 1
    addi t2, t2, 1
    bgeu t2, t1, Lpn_bad_fast
    add t4, t0, t2
    lbu t3, 0(t4)
Lpn_fi_chk:
    addi t4, t3, -0x30
    li t5, 9
    bltu t5, t4, Lpn_bad_fast
    li a4, 0
    li a5, 0
    li a6, 10
Lpn_fi_loop:
    mul a4, a4, a6
    add a4, a4, t4
    addi a5, a5, 1
    addi t2, t2, 1
    bgeu t2, t1, Lpn_fi_done
    add t4, t0, t2
    lbu t3, 0(t4)
    addi t4, t3, -0x30
    li t5, 9
    bltu t5, t4, Lpn_fi_end
    li t5, 15
    bltu a5, t5, Lpn_fi_loop
    j Lpn_slow
Lpn_fi_end:
    li t5, 0x2e
    beq t3, t5, Lpn_slow
    li t5, 0x65
    beq t3, t5, Lpn_slow
    li t5, 0x45
    beq t3, t5, Lpn_slow
Lpn_fi_done:
    sd t2, OFF_JP_POS(a0)
    beqz a3, Lpn_fi_pos
    neg a4, a4
Lpn_fi_pos:
    fcvt.d.l fa0, a4
    li a1, PM_JSON_NUMBER
    mv t6, ra
    call l_jp_alloc_val
    mv ra, t6
    beqz a0, Lpn_fi_null
    fsd fa0, OFF_JVAL_NUM(a0)
Lpn_fi_null:
    ret
Lpn_bad_fast:
    j l_jp_err
Lpn_slow:
    mv t0, ra
    call pm_pro_22
    addi sp, sp, -144
    mv s1, a0
    mv s2, a2
    ld t0, OFF_JP_SRC(s1)
    ld t1, OFF_JP_LEN(s1)
    mv t2, s2
    li s3, 0
    li t4, 0x0400000004007fed
Lpn_loop:
    bgeu t2, t1, Lpn_parse
    li t5, 127
    bgeu s3, t5, Lpn_parse
    add t5, t0, t2
    lbu t3, 0(t5)
    addi t5, t3, -0x2b
    li t6, 58
    bltu t6, t5, Lpn_parse
    srl t6, t4, t5
    andi t6, t6, 1
    beqz t6, Lpn_parse
    add t5, sp, s3
    sb t3, 0(t5)
    addi s3, s3, 1
    addi t2, t2, 1
    j Lpn_loop
Lpn_parse:
    add t5, sp, s3
    sb zero, 0(t5)
    mv a0, sp
    addi a1, sp, 128
    call strtod
    ld t0, 128(sp)
    sub t0, t0, sp
    beqz t0, Lpn_bad
    lbu t1, OFF_JP_STRM(s1)
    bnez t1, Lpn_ok
    bne t0, s3, Lpn_bad
Lpn_ok:
    add t0, s2, t0
    sd t0, OFF_JP_POS(s1)
    mv a0, s1
    li a1, PM_JSON_NUMBER
    call l_jp_alloc_val
    beqz a0, Lpn_ret
    fsd fa0, OFF_JVAL_NUM(a0)
    tail pm_ep_22
Lpn_bad:
    mv a0, s1
    call l_jp_err
Lpn_ret:
    tail pm_ep_22

.p2align 2
l_jp_parse_lit:
    lla a1, l_lits
Lml_find:
    lbu a2, 0(a1)
    beqz a2, Lml_bad
    lbu a3, 1(a1)
    lbu t4, 2(a1)
    addi a1, a1, 2
    beq t4, t3, Lml_match
    add a1, a1, a2
    j Lml_find
Lml_match:
    sub t4, t1, t2
    bgeu t4, a2, Lml_cmp
    lbu t5, OFF_JP_STRM(a0)
    beqz t5, Lml_bad
    mv a2, t4
Lml_cmp:
    add t0, t0, t2
    li t4, 0
Lml_loop:
    add t5, t0, t4
    lbu t5, 0(t5)
    add t6, a1, t4
    lbu t6, 0(t6)
    bne t5, t6, Lml_bad
    addi t4, t4, 1
    bltu t4, a2, Lml_loop
    add t2, t2, a2
    sd t2, OFF_JP_POS(a0)
    andi a1, a3, 1
    mv t6, ra
    call l_jp_alloc_val
    mv ra, t6
    beqz a0, Lml_ret
    srli a3, a3, 1
    sb a3, OFF_JVAL_BOOL(a0)
Lml_ret:
    ret
Lml_bad:
    j l_jp_err

.p2align 2
l_jp_parse_value:
    li t4, 128
    bgt a1, t4, Lpv_err
    ld t0, OFF_JP_SRC(a0)
    ld t1, OFF_JP_LEN(a0)
    ld t2, OFF_JP_POS(a0)
    bgeu t2, t1, Lpv_err
    add t4, t0, t2
    lbu t3, 0(t4)
    li t4, 0x20
    bltu t4, t3, Lpv_dispatch
    mv t6, ra
    call l_jp_skip_ws
    mv ra, t6
    bgeu t2, t1, Lpv_err
Lpv_dispatch:
    li t4, 0x22
    beq t3, t4, Lpv_str
    li t4, 0x7b
    beq t3, t4, Lpv_obj
    li t4, 0x5b
    beq t3, t4, Lpv_arr
    li t4, 0x2d
    beq t3, t4, Lpv_num
    addi t4, t3, -0x30
    li t5, 9
    bleu t4, t5, Lpv_num
    j l_jp_parse_lit
Lpv_err:
    j l_jp_err
Lpv_obj:
    j l_jp_parse_object
Lpv_arr:
    j l_jp_parse_array
Lpv_num:
    j l_jp_parse_number
Lpv_str:
    addi sp, sp, -16
    sd ra, 8(sp)
    sd s1, 0(sp)
    mv a2, a0
    li a1, PM_JSON_STRING
    call l_jp_alloc_val
    beqz a0, Lpv_sret
    mv s1, a0
    mv a0, a2
    addi a1, s1, OFF_JVAL_STR
    call l_jp_parse_string_raw
    beqz a0, Lpv_sret
    mv a0, s1
Lpv_sret:
    ld s1, 0(sp)
    ld ra, 8(sp)
    addi sp, sp, 16
    ret

.p2align 2
l_jp_parse_core:
    mv t0, ra
    call pm_pro_20
    addi sp, sp, -48
    sd a0, OFF_JP_ARENA(sp)
    sd a1, OFF_JP_SRC(sp)
    sd a2, OFF_JP_LEN(sp)
    sd zero, OFF_JP_POS(sp)
    sd zero, OFF_JP_ERR(sp)
    sd a4, OFF_JP_STRM(sp)
    mv s1, a3
    mv a0, sp
    li a1, 0
    call l_jp_parse_value
    mv s2, a0
    beqz s2, Ljp_done
    lbu t0, OFF_JP_STRM(sp)
    bnez t0, Ljp_done
    mv a0, sp
    call l_jp_skip_ws
    beq t2, t1, Ljp_done
    mv a0, sp
    call l_jp_err
    li s2, 0
Ljp_done:
    beqz s1, Ljp_ret
    ld t0, OFF_JP_ERR(sp)
    sd t0, 0(s1)
Ljp_ret:
    mv a0, s2
    tail pm_ep_20

.globl pm_json_parse
.p2align 2
pm_json_parse:
    li a4, 0
    j l_jp_parse_core

.globl pm_json_parse_streaming
.p2align 2
pm_json_parse_streaming:
    li a3, 0
    li a4, 1
    j l_jp_parse_core

.globl pm_json_obj_get
.p2align 4
pm_json_obj_get:
    beqz a0, Ljog_null
    beqz a1, Ljog_null
    lwu t0, OFF_JVAL_TYPE(a0)
    li t1, PM_JSON_OBJECT
    bne t0, t1, Ljog_null
    ld a4, OFF_JVAL_OBJ_ENTRIES(a0)
    ld a5, OFF_JVAL_OBJ_COUNT(a0)
    beqz a5, Ljog_null
    li a6, 0
Ljog_klen:
    add t0, a1, a6
    lbu a7, 0(t0)
    beqz a7, Ljog_scan
    addi a6, a6, 1
    j Ljog_klen
Ljog_scan:
    ld t0, 8(a4)
    bne t0, a6, Ljog_next
    ld t1, 0(a4)
    li t2, 0
Ljog_cmp:
    bgeu t2, a6, Ljog_hit
    add t3, t1, t2
    lbu t3, 0(t3)
    add t4, a1, t2
    lbu t4, 0(t4)
    bne t3, t4, Ljog_next
    addi t2, t2, 1
    j Ljog_cmp
Ljog_next:
    addi a4, a4, SZ_PM_JSON_KV
    addi a5, a5, -1
    bnez a5, Ljog_scan
Ljog_null:
    li a0, 0
    ret
Ljog_hit:
    ld a0, OFF_JKV_VAL(a4)
    ret

.p2align 2
l_json_get_typed:
    mv t6, ra
    call pm_json_obj_get
    beqz a0, Ljgt_ret
    lwu t0, OFF_JVAL_TYPE(a0)
    beq t0, a3, Ljgt_ret
    li a0, 0
Ljgt_ret:
    jr t6

.globl pm_json_get_str
.p2align 2
pm_json_get_str:
    mv t5, ra
    li a3, PM_JSON_STRING
    call l_json_get_typed
    beqz a0, Lgs_ret
    beqz a2, Lgs_one
    ld t0, OFF_JVAL_STR(a0)
    ld t1, (OFF_JVAL_STR + 8)(a0)
    sd t0, 0(a2)
    sd t1, 8(a2)
Lgs_one:
    li a0, 1
Lgs_ret:
    jr t5

.globl pm_json_get_num
.p2align 2
pm_json_get_num:
    mv t5, ra
    li a3, PM_JSON_NUMBER
    call l_json_get_typed
    beqz a0, Lgn_ret
    beqz a2, Lgn_one
    ld t0, OFF_JVAL_NUM(a0)
    sd t0, 0(a2)
Lgn_one:
    li a0, 1
Lgn_ret:
    jr t5

.globl pm_json_get_bool
.p2align 2
pm_json_get_bool:
    mv t5, ra
    li a3, PM_JSON_BOOL
    call l_json_get_typed
    beqz a0, Lgb_ret
    beqz a2, Lgb_one
    lbu t0, OFF_JVAL_BOOL(a0)
    sb t0, 0(a2)
Lgb_one:
    li a0, 1
Lgb_ret:
    jr t5

.section .rodata
.p2align 2
l_esc_tbl:
    .byte 0x22, 0x22, 0x5c, 0x5c, 0x2f, 0x2f, 0x62, 0x08
    .byte 0x66, 0x0c, 0x6e, 0x0a, 0x72, 0x0d, 0x74, 0x09, 0
l_lits:
    .byte 4, 3, 0x74, 0x72, 0x75, 0x65
    .byte 5, 1, 0x66, 0x61, 0x6c, 0x73, 0x65
    .byte 4, 0, 0x6e, 0x75, 0x6c, 0x6c
    .byte 0
l_err_json:
    .asciz "err"

.section .note.GNU-stack,"",@progbits

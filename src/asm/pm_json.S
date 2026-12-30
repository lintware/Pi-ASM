.include "pm_asm_abi.inc"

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

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.p2align 2
l_jp_err:
    adrp x8, l_err_json@PAGE
    add x8, x8, l_err_json@PAGEOFF
    str x8, [x0, #OFF_JP_ERR]
    mov x0, #0
    ret

.p2align 2
l_jp_skip_ws:
    ldr x8, [x0, #OFF_JP_SRC]
    ldp x9, x10, [x0, #OFF_JP_LEN]
    mov w12, #0x2600
Lws_loop:
    cmp x10, x9
    b.hs Lws_done
    ldrb w11, [x8, x10]
    cmp w11, #0x20
    b.hi Lws_done
    b.eq Lws_next
    lsr w13, w12, w11
    tbz w13, #0, Lws_done
Lws_next:
    add x10, x10, #1
    b Lws_loop
Lws_done:
    str x10, [x0, #OFF_JP_POS]
    ret

.p2align 4
l_jp_alloc_val:
    ldr x8, [x0, #OFF_JP_ARENA]
    ldr x9, [x8, #OFF_ARENA_OFFSET]
    add x9, x9, #7
    bic x9, x9, #7
    add x10, x9, #SZ_PM_JSON_VAL
    ldr x11, [x8, #OFF_ARENA_CAP]
    cmp x10, x11
    b.hi Lav_oom
    str x10, [x8, #OFF_ARENA_OFFSET]
    ldr x12, [x8, #OFF_ARENA_PEAK]
    cmp x10, x12
    csel x12, x10, x12, hi
    str x12, [x8, #OFF_ARENA_PEAK]
    ldr x13, [x8, #OFF_ARENA_BASE]
    add x8, x13, x9
    stp xzr, xzr, [x8]
    stp xzr, xzr, [x8, #16]
    str w1, [x8, #OFF_JVAL_TYPE]
    mov x0, x8
    ret
Lav_oom:
    b l_jp_err

.p2align 2
l_hex4:
    mov w1, #0
    mov x2, #4
Lh4_loop:
    ldrb w3, [x0], #1
    sub w4, w3, #0x30
    cmp w4, #9
    b.ls Lh4_ok
    orr w3, w3, #0x20
    sub w4, w3, #0x61
    cmp w4, #5
    b.hi Lh4_bad
    add w4, w4, #10
Lh4_ok:
    orr w1, w4, w1, lsl #4
    subs x2, x2, #1
    b.ne Lh4_loop
    mov w0, w1
    ret
Lh4_bad:
    mov w0, #-1
    ret

.p2align 2
l_jp_parse_string_escaped:
    mov x9, x30
    bl _pm_pro_28
    mov x19, x0
    mov x20, x1
    ldr x23, [x19, #OFF_JP_SRC]
    ldp x25, x24, [x19, #OFF_JP_LEN]
    ldrb w26, [x19, #OFF_JP_STRM]
    add x24, x23, x24
    add x25, x23, x25
    mov x9, x24
Lse_len_scan:
    cmp x9, x25
    b.hs Lse_len_end
    ldrb w10, [x9], #1
    cmp w10, #0x22
    b.eq Lse_len_end
    cmp w10, #0x5c
    b.ne Lse_len_scan
    cmp x9, x25
    b.hs Lse_len_end
    add x9, x9, #1
    b Lse_len_scan
Lse_len_end:
    sub x1, x9, x24
    add x1, x1, #4
    ldr x0, [x19, #OFF_JP_ARENA]
    mov x2, #1
    bl _pm_arena_alloc
    cbz x0, Lse_fail
    mov x21, x0
    mov x22, x0
Lse_loop:
    cmp x24, x25
    b.hs Lse_eof
    ldrb w8, [x24], #1
    cmp w8, #0x22
    b.eq Lse_ok
    cmp w8, #0x5c
    b.eq Lse_bs
    cbnz w26, Lse_put
    cmp w8, #0x20
    b.lo Lse_fail
Lse_put:
    strb w8, [x22], #1
    b Lse_loop
Lse_bs:
    cmp x24, x25
    b.hs Lse_eof
    ldrb w8, [x24], #1
    adrp x9, l_esc_tbl@PAGE
    add x9, x9, l_esc_tbl@PAGEOFF
Lse_escan:
    ldrb w10, [x9], #2
    cbz w10, Lse_eno
    cmp w10, w8
    b.ne Lse_escan
    ldurb w8, [x9, #-1]
    b Lse_put
Lse_eno:
    cmp w8, #0x75
    b.eq Lse_uni
Lse_bs_raw:
    cbz w26, Lse_fail
    mov w9, #0x5c
    strb w9, [x22], #1
    b Lse_put
Lse_uni:
    add x9, x24, #4
    cmp x9, x25
    b.hi Lse_ushrt
    mov x0, x24
    bl l_hex4
    tbnz w0, #31, Lse_ubad
    add x24, x24, #4
    mov w27, w0
    lsr w9, w27, #10
    cmp w9, #0x36
    b.ne Lse_uenc
    add x9, x24, #6
    cmp x9, x25
    b.hi Lse_uenc
    ldrh w11, [x24]
    mov w9, #0x755c
    cmp w11, w9
    b.ne Lse_uenc
    add x0, x24, #2
    bl l_hex4
    lsr w9, w0, #10
    cmp w9, #0x37
    b.ne Lse_uenc
    add x24, x24, #6
    and w10, w0, #0x3ff
    bfi w10, w27, #10, #10
    add w27, w10, #0x10, lsl #12
Lse_uenc:
    mov w0, w27
    mov x1, x22
    bl _pm_utf8_encode
    add x22, x22, x0
    b Lse_loop
Lse_ushrt:
    cbz w26, Lse_fail
    mov x24, x25
    b Lse_ok
Lse_ubad:
    mov w8, #0x75
    b Lse_bs_raw
Lse_eof:
    cbnz w26, Lse_ok
Lse_fail:
    mov x0, x19
    bl l_jp_err
    b Lse_done
Lse_ok:
    strb wzr, [x22]
    sub x22, x22, x21
    stp x21, x22, [x20]
    mov w0, #1
Lse_done:
    sub x8, x24, x23
    str x8, [x19, #OFF_JP_POS]
    b _pm_ep_28

.p2align 4
l_jp_parse_string_raw:
    ldr x8, [x0, #OFF_JP_SRC]
    ldp x9, x10, [x0, #OFF_JP_LEN]
    cmp x10, x9
    b.hs Lsr_exp
    ldrb w11, [x8, x10]
    cmp w11, #0x22
    b.ne Lsr_exp
    add x10, x10, #1
    mov x12, x10
    add x14, x10, #32
    cmp x14, x9
    csel x14, x9, x14, hi
Lsr_fast:
    cmp x12, x14
    b.hs Lsr_use_neon
    ldrb w13, [x8, x12]
    cmp w13, #0x22
    b.eq Lsr_fast_hit
    cmp w13, #0x5c
    b.eq Lsr_go_esc
    add x12, x12, #1
    b Lsr_fast
Lsr_fast_hit:
    add x15, x8, x10
    sub x16, x12, x10
    stp x15, x16, [x1]
    add x12, x12, #1
    str x12, [x0, #OFF_JP_POS]
    mov w0, #1
    ret
Lsr_go_esc:
    str x10, [x0, #OFF_JP_POS]
    b l_jp_parse_string_escaped
Lsr_use_neon:
    str x10, [x0, #OFF_JP_POS]
    mov x11, x9
    mov x9, x30
    bl _pm_pro_22
    mov x19, x0
    mov x20, x1
    mov x21, x10
    add x0, x8, x10
    sub x1, x11, x10
    bl _pm_neon_json_str_end
    ldr x8, [x19, #OFF_JP_SRC]
    ldr x9, [x19, #OFF_JP_LEN]
    tbnz x0, #63, Lsr_neg
    add x10, x21, x0
    ldrb w11, [x8, x10]
    cmp w11, #0x22
    b.ne Lsr_esc
    add x10, x10, #1
    b Lsr_ok
Lsr_neg:
    ldrb w11, [x19, #OFF_JP_STRM]
    cbz w11, Lsr_esc
    sub x0, x9, x21
    mov x10, x9
Lsr_ok:
    add x12, x8, x21
    stp x12, x0, [x20]
    str x10, [x19, #OFF_JP_POS]
    mov w0, #1
    b _pm_ep_22
Lsr_esc:
    mov x0, x19
    mov x1, x20
    bl l_jp_parse_string_escaped
    b _pm_ep_22
Lsr_exp:
    b l_jp_err

.p2align 2
l_jp_grow_arr:
    mov x9, x30
    bl _pm_pro_24
    mov x19, x0
    mov x20, x1
    mov x21, x2
    mov x22, x3
    mov x8, #8
    lsl x9, x21, #1
    cmp x21, #0
    csel x23, x8, x9, eq
    mul x1, x23, x22
    ldr x0, [x19, #OFF_JP_ARENA]
    mov x2, #8
    bl _pm_arena_alloc
    cbz x0, Lga_oom
    cbz x21, Lga_done
    mov x1, x20
    mul x2, x21, x22
    bl _memcpy
Lga_done:
    mov x1, x23
    b _pm_ep_24
Lga_oom:
    mov x0, x19
    bl l_jp_err
    b _pm_ep_24

.p2align 2
l_jp_sep:
    mov x14, x30
    bl l_jp_skip_ws
    ldrb w2, [x0, #OFF_JP_STRM]
    cmp x10, x9
    b.hs Lsep_eof
    cmp w11, #0x2c
    b.eq Lsep_adv
    cmp w11, w1
    b.eq Lsep_adv
    cbnz w2, Lsep_zero
Lsep_err:
    bl l_jp_err
    mov w0, #-1
    ret x14
Lsep_eof:
    cbz w2, Lsep_err
    mov w0, #1
    ret x14
Lsep_adv:
    add x10, x10, #1
    str x10, [x0, #OFF_JP_POS]
    cmp w11, #0x2c
    cset w0, ne
    ret x14
Lsep_zero:
    mov w0, #0
    ret x14

.p2align 2
l_jp_parse_array:
    mov x9, x30
    bl _pm_pro_26
    mov x19, x0
    mov w20, w1
    mov w1, #PM_JSON_ARRAY
    bl l_jp_alloc_val
    cbz x0, Lpa_ret
    mov x21, x0
    ldr x8, [x19, #OFF_JP_POS]
    add x8, x8, #1
    str x8, [x19, #OFF_JP_POS]
    mov x22, #0
    mov x23, #0
    mov x24, #0
Lpa_loop:
    mov x0, x19
    bl l_jp_skip_ws
    cmp x10, x9
    b.hs Lpa_after
    cmp w11, #0x5d
    b.ne Lpa_elem
    add x10, x10, #1
    str x10, [x19, #OFF_JP_POS]
    b Lpa_done
Lpa_elem:
    mov x0, x19
    add w1, w20, #1
    bl l_jp_parse_value
    cbz x0, Lpa_after
    mov x25, x0
    cmp x23, x24
    b.ne Lpa_store
    mov x0, x19
    mov x1, x22
    mov x2, x23
    mov x3, #8
    bl l_jp_grow_arr
    cbz x0, Lpa_ret
    mov x22, x0
    mov x24, x1
Lpa_store:
    str x25, [x22, x23, lsl #3]
    add x23, x23, #1
    mov x0, x19
    mov w1, #0x5d
    bl l_jp_sep
    cmp w0, #0
    b.lt Lpa_err
    b.gt Lpa_done
    b Lpa_loop
Lpa_after:
    ldrb w8, [x19, #OFF_JP_STRM]
    cbnz w8, Lpa_done
Lpa_err:
    mov x0, x19
    bl l_jp_err
    b _pm_ep_26
Lpa_done:
    stp x22, x23, [x21, #OFF_JVAL_ARR_ITEMS]
    str x24, [x21, #OFF_JVAL_ARR_CAP]
    mov x0, x21
Lpa_ret:
    b _pm_ep_26

.p2align 2
l_jp_parse_object:
    sub sp, sp, #96
    stp x19, x20, [sp, #16]
    stp x21, x22, [sp, #32]
    stp x23, x24, [sp, #48]
    stp x25, x26, [sp, #64]
    stp x29, x30, [sp, #80]
    mov x19, x0
    mov w20, w1
    mov w1, #PM_JSON_OBJECT
    bl l_jp_alloc_val
    cbz x0, Lpo_ret
    mov x21, x0
    ldr x26, [x19, #OFF_JP_SRC]
    ldr x10, [x19, #OFF_JP_POS]
    add x10, x10, #1
    str x10, [x19, #OFF_JP_POS]
    mov x25, #8
    mov x23, #0
    ldr x0, [x19, #OFF_JP_ARENA]
    mov x1, #192
    mov x2, #8
    bl _pm_arena_alloc
    cbz x0, Lpo_err
    mov x22, x0
Lpo_loop:
    ldp x9, x10, [x19, #OFF_JP_LEN]
    cmp x10, x9
    b.hs Lpo_eof_err
    ldrb w11, [x26, x10]
    cmp w11, #0x20
    b.hi Lpo_chk_end
    mov x0, x19
    bl l_jp_skip_ws
    cmp x10, x9
    b.hs Lpo_eof_err
Lpo_chk_end:
    cmp w11, #0x7d
    b.ne Lpo_key
    add x10, x10, #1
    str x10, [x19, #OFF_JP_POS]
    b Lpo_done
Lpo_key:
    mov x0, x19
    mov x1, sp
    bl l_jp_parse_string_raw
    cbz w0, Lpo_eof_err
Lpo_colon:
    ldp x9, x10, [x19, #OFF_JP_LEN]
    cmp x10, x9
    b.hs Lpo_eof_err
    ldrb w11, [x26, x10]
    cmp w11, #0x3a
    b.ne Lpo_col_slow
Lpo_col_ok:
    add x10, x10, #1
    str x10, [x19, #OFF_JP_POS]
Lpo_val:
    mov x0, x19
    add w1, w20, #1
    bl l_jp_parse_value
    cbz x0, Lpo_eof_err
    mov x24, x0
    cmp x23, x25
    b.eq Lpo_grow
Lpo_store:
    add x8, x23, x23, lsl #1
    add x8, x22, x8, lsl #3
    ldp x9, x10, [sp]
    stp x9, x10, [x8, #OFF_JKV_KEY]
    str x24, [x8, #OFF_JKV_VAL]
    add x23, x23, #1
    ldp x9, x10, [x19, #OFF_JP_LEN]
    cmp x10, x9
    b.hs Lpo_sep_slow
    ldrb w11, [x26, x10]
    cmp w11, #0x2c
    b.ne Lpo_sep_chk_r
    add x10, x10, #1
    str x10, [x19, #OFF_JP_POS]
    b Lpo_loop
Lpo_sep_chk_r:
    cmp w11, #0x7d
    b.ne Lpo_sep_slow
    add x10, x10, #1
    str x10, [x19, #OFF_JP_POS]
    b Lpo_done
Lpo_col_slow:
    mov x0, x19
    bl l_jp_skip_ws
    cmp x10, x9
    b.hs Lpo_eof_err
    cmp w11, #0x3a
    b.eq Lpo_col_ok
    ldrb w11, [x19, #OFF_JP_STRM]
    cbnz w11, Lpo_val
    b Lpo_err
Lpo_grow:
    mov x0, x19
    mov x1, x22
    mov x2, x23
    mov x3, #SZ_PM_JSON_KV
    bl l_jp_grow_arr
    cbz x0, Lpo_ret
    mov x22, x0
    mov x25, x1
    b Lpo_store
Lpo_sep_slow:
    mov x0, x19
    mov w1, #0x7d
    bl l_jp_sep
    cmp w0, #0
    b.lt Lpo_err
    b.gt Lpo_done
    b Lpo_loop
Lpo_eof_err:
    ldrb w8, [x19, #OFF_JP_STRM]
    cbnz w8, Lpo_done
Lpo_err:
    mov x0, x19
    bl l_jp_err
    b Lpo_ret
Lpo_done:
    stp x22, x23, [x21, #OFF_JVAL_OBJ_ENTRIES]
    str x25, [x21, #OFF_JVAL_OBJ_CAP]
    mov x0, x21
Lpo_ret:
    ldp x19, x20, [sp, #16]
    ldp x21, x22, [sp, #32]
    ldp x23, x24, [sp, #48]
    ldp x25, x26, [sp, #64]
    ldp x29, x30, [sp, #80]
    add sp, sp, #96
    ret

.p2align 4
l_jp_parse_number:
    ldr x8, [x0, #OFF_JP_SRC]
    ldp x9, x10, [x0, #OFF_JP_LEN]
    cmp x10, x9
    b.hs Lpn_bad_fast
    mov x13, x10
    mov w14, #0
    ldrb w11, [x8, x10]
    cmp w11, #0x2d
    b.ne Lpn_fi_chk
    mov w14, #1
    add x10, x10, #1
    cmp x10, x9
    b.hs Lpn_bad_fast
    ldrb w11, [x8, x10]
Lpn_fi_chk:
    sub w12, w11, #0x30
    cmp w12, #9
    b.hi Lpn_bad_fast
    mov x15, #0
    mov w16, #0
    mov x17, #10
Lpn_fi_loop:
    madd x15, x15, x17, x12
    add w16, w16, #1
    add x10, x10, #1
    cmp x10, x9
    b.hs Lpn_fi_done
    ldrb w11, [x8, x10]
    sub w12, w11, #0x30
    cmp w12, #9
    b.hi Lpn_fi_end
    cmp w16, #15
    b.lo Lpn_fi_loop
    b Lpn_slow
Lpn_fi_end:
    cmp w11, #0x2e
    b.eq Lpn_slow
    cmp w11, #0x65
    b.eq Lpn_slow
    cmp w11, #0x45
    b.eq Lpn_slow
Lpn_fi_done:
    str x10, [x0, #OFF_JP_POS]
    cbz w14, Lpn_fi_pos
    neg x15, x15
Lpn_fi_pos:
    scvtf d0, x15
    mov w1, #PM_JSON_NUMBER
    mov x14, x30
    bl l_jp_alloc_val
    mov x30, x14
    cbz x0, Lpn_fi_null
    str d0, [x0, #OFF_JVAL_NUM]
Lpn_fi_null:
    ret
Lpn_bad_fast:
    b l_jp_err
Lpn_slow:
    mov x11, x9
    mov x9, x30
    bl _pm_pro_22
    sub sp, sp, #144
    mov x19, x0
    mov x20, x13
    mov x10, x13
    mov x21, #0
    mov x14, #0x7fed
    movk x14, #0x0400, lsl #16
    movk x14, #0x0400, lsl #48
Lpn_loop:
    cmp x10, x11
    b.hs Lpn_parse
    cmp x21, #127
    b.hs Lpn_parse
    ldrb w12, [x8, x10]
    sub w13, w12, #0x2b
    cmp w13, #58
    b.hi Lpn_parse
    lsr x15, x14, x13
    tbz x15, #0, Lpn_parse
    strb w12, [sp, x21]
    add x21, x21, #1
    add x10, x10, #1
    b Lpn_loop
Lpn_parse:
    strb wzr, [sp, x21]
    mov x0, sp
    add x1, sp, #128
    bl _strtod
    ldr x8, [sp, #128]
    mov x9, sp
    sub x8, x8, x9
    cbz x8, Lpn_bad
    ldrb w9, [x19, #OFF_JP_STRM]
    cbnz w9, Lpn_ok
    cmp x8, x21
    b.ne Lpn_bad
Lpn_ok:
    add x8, x20, x8
    str x8, [x19, #OFF_JP_POS]
    mov x0, x19
    mov w1, #PM_JSON_NUMBER
    bl l_jp_alloc_val
    cbz x0, Lpn_ret
    str d0, [x0, #OFF_JVAL_NUM]
    b _pm_ep_22
Lpn_bad:
    mov x0, x19
    bl l_jp_err
Lpn_ret:
    b _pm_ep_22

.p2align 2
l_jp_parse_lit:
    adrp x1, l_lits@PAGE
    add x1, x1, l_lits@PAGEOFF
Lml_find:
    ldrb w2, [x1], #1
    cbz w2, Lml_bad
    ldrb w3, [x1], #1
    ldrb w12, [x1]
    cmp w12, w11
    b.eq Lml_match
    add x1, x1, x2
    b Lml_find
Lml_match:
    sub x11, x9, x10
    cmp x11, x2
    b.hs Lml_cmp
    ldrb w12, [x0, #OFF_JP_STRM]
    cbz w12, Lml_bad
    mov x2, x11
Lml_cmp:
    add x8, x8, x10
    mov x12, #0
Lml_loop:
    ldrb w13, [x8, x12]
    ldrb w14, [x1, x12]
    cmp w13, w14
    b.ne Lml_bad
    add x12, x12, #1
    cmp x12, x2
    b.lo Lml_loop
    add x10, x10, x2
    str x10, [x0, #OFF_JP_POS]
    and w1, w3, #1
    mov x14, x30
    bl l_jp_alloc_val
    mov x30, x14
    cbz x0, Lml_ret
    lsr w3, w3, #1
    strb w3, [x0, #OFF_JVAL_BOOL]
Lml_ret:
    ret
Lml_bad:
    b l_jp_err

.p2align 2
l_jp_parse_value:
    cmp w1, #128
    b.gt Lpv_err
    ldr x8, [x0, #OFF_JP_SRC]
    ldp x9, x10, [x0, #OFF_JP_LEN]
    cmp x10, x9
    b.hs Lpv_err
    ldrb w11, [x8, x10]
    cmp w11, #0x20
    b.hi Lpv_dispatch
    mov x14, x30
    bl l_jp_skip_ws
    mov x30, x14
    cmp x10, x9
    b.hs Lpv_err
Lpv_dispatch:
    cmp w11, #0x22
    b.eq Lpv_str
    cmp w11, #0x7b
    b.eq Lpv_obj
    cmp w11, #0x5b
    b.eq Lpv_arr
    cmp w11, #0x2d
    b.eq Lpv_num
    sub w12, w11, #0x30
    cmp w12, #9
    b.ls Lpv_num
    b l_jp_parse_lit
Lpv_err:
    b l_jp_err
Lpv_obj:
    b l_jp_parse_object
Lpv_arr:
    b l_jp_parse_array
Lpv_num:
    b l_jp_parse_number
Lpv_str:
    stp x29, x30, [sp, #-32]!
    str x19, [sp, #16]
    mov x2, x0
    mov w1, #PM_JSON_STRING
    bl l_jp_alloc_val
    cbz x0, Lpv_sret
    mov x19, x0
    mov x0, x2
    add x1, x19, #OFF_JVAL_STR
    bl l_jp_parse_string_raw
    cmp w0, #0
    csel x0, x19, xzr, ne
Lpv_sret:
    ldr x19, [sp, #16]
    ldp x29, x30, [sp], #32
    ret

.p2align 2
l_jp_parse_core:
    sub sp, sp, #80
    stp x19, x20, [sp, #48]
    stp x29, x30, [sp, #64]
    stp x0, x1, [sp, #OFF_JP_ARENA]
    stp x2, xzr, [sp, #OFF_JP_LEN]
    stp xzr, x4, [sp, #OFF_JP_ERR]
    mov x19, x3
    mov x0, sp
    mov w1, #0
    bl l_jp_parse_value
    mov x20, x0
    cbz x20, Ljp_done
    ldrb w8, [sp, #OFF_JP_STRM]
    cbnz w8, Ljp_done
    mov x0, sp
    bl l_jp_skip_ws
    cmp x10, x9
    b.eq Ljp_done
    mov x0, sp
    bl l_jp_err
    mov x20, #0
Ljp_done:
    cbz x19, Ljp_ret
    ldr x8, [sp, #OFF_JP_ERR]
    str x8, [x19]
Ljp_ret:
    mov x0, x20
    ldp x19, x20, [sp, #48]
    ldp x29, x30, [sp, #64]
    add sp, sp, #80
    ret

.globl _pm_json_parse
.p2align 2
_pm_json_parse:
    mov w4, #0
    b l_jp_parse_core

.globl _pm_json_parse_streaming
.p2align 2
_pm_json_parse_streaming:
    mov x3, #0
    mov w4, #1
    b l_jp_parse_core

.globl _pm_json_obj_get
.p2align 4
_pm_json_obj_get:
    cbz x0, Ljog_null
    cbz x1, Ljog_null
    ldr w8, [x0, #OFF_JVAL_TYPE]
    cmp w8, #PM_JSON_OBJECT
    b.ne Ljog_null
    ldp x4, x5, [x0, #OFF_JVAL_OBJ_ENTRIES]
    cbz x5, Ljog_null
    mov x6, #0
Ljog_klen:
    ldrb w7, [x1, x6]
    cbz w7, Ljog_scan
    add x6, x6, #1
    b Ljog_klen
Ljog_scan:
    ldr x8, [x4, #8]
    cmp x8, x6
    b.ne Ljog_next
    ldr x9, [x4, #0]
    mov x10, #0
Ljog_cmp:
    cmp x10, x6
    b.hs Ljog_hit
    ldrb w11, [x9, x10]
    ldrb w12, [x1, x10]
    cmp w11, w12
    b.ne Ljog_next
    add x10, x10, #1
    b Ljog_cmp
Ljog_next:
    add x4, x4, #SZ_PM_JSON_KV
    subs x5, x5, #1
    b.ne Ljog_scan
Ljog_null:
    mov x0, #0
    ret
Ljog_hit:
    ldr x0, [x4, #OFF_JKV_VAL]
    ret

.p2align 2
l_json_get_typed:
    mov x15, x30
    bl _pm_json_obj_get
    cbz x0, Ljgt_ret
    ldr w8, [x0, #OFF_JVAL_TYPE]
    cmp w8, w3
    csel x0, x0, xzr, eq
Ljgt_ret:
    mov x30, x15
    ret

.globl _pm_json_get_str
.p2align 2
_pm_json_get_str:
    mov x14, x30
    mov w3, #PM_JSON_STRING
    bl l_json_get_typed
    cbz x0, Lgs_ret
    cbz x2, Lgs_one
    ldp x8, x9, [x0, #OFF_JVAL_STR]
    stp x8, x9, [x2]
Lgs_one:
    mov w0, #1
Lgs_ret:
    mov x30, x14
    ret

.globl _pm_json_get_num
.p2align 2
_pm_json_get_num:
    mov x14, x30
    mov w3, #PM_JSON_NUMBER
    bl l_json_get_typed
    cbz x0, Lgn_ret
    cbz x2, Lgn_one
    ldr x8, [x0, #OFF_JVAL_NUM]
    str x8, [x2]
Lgn_one:
    mov w0, #1
Lgn_ret:
    mov x30, x14
    ret

.globl _pm_json_get_bool
.p2align 2
_pm_json_get_bool:
    mov x14, x30
    mov w3, #PM_JSON_BOOL
    bl l_json_get_typed
    cbz x0, Lgb_ret
    cbz x2, Lgb_one
    ldrb w8, [x0, #OFF_JVAL_BOOL]
    strb w8, [x2]
Lgb_one:
    mov w0, #1
Lgb_ret:
    mov x30, x14
    ret

.section __TEXT,__const
.p2align 2
l_esc_tbl:
    .byte 0x22, 0x22, 0x5c, 0x5c, 0x2f, 0x2f, 0x62, 0x08
    .byte 0x66, 0x0c, 0x6e, 0x0a, 0x72, 0x0d, 0x74, 0x09, 0
l_lits:
    .byte 4, 3, 0x74, 0x72, 0x75, 0x65
    .byte 5, 1, 0x66, 0x61, 0x6c, 0x73, 0x65
    .byte 4, 0, 0x6e, 0x75, 0x6c, 0x6c
    .byte 0

.section __TEXT,__cstring,cstring_literals
l_err_json:
    .asciz "err"

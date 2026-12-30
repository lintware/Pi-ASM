.include "pm_asm_abi.inc"

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.p2align 2
l_tpro:
    mov x11, x30
    bl _pm_pro_28m
    sub sp, sp, #48
    adrp x28, l_tui_ro@PAGE
    add x28, x28, l_tui_ro@PAGEOFF
    ret x11

.p2align 2
l_emit_rgb:
    movz w9, #0xff00, lsl #16
    cmp w2, w9
    b.ne Lergb_true
    adrp x9, l_tui_ro@PAGE
    add x9, x9, l_tui_ro@PAGEOFF
    add x10, x9, #76
    add x11, x9, #81
    cmp w1, #0
    csel x1, x11, x10, ne
    mov w2, #5
    b _pm_buf_append
Lergb_true:
    mov x9, x30
    bl l_tpro
    ldur x9, [x28, #86]
    str x9, [sp]
    cbz w20, Lergb_fg
    mov w9, #0x34
    strb w9, [sp, #2]
Lergb_fg:
    add x22, sp, #7
    mov w23, #16
Lergb_l:
    lsr w1, w21, w23
    and w1, w1, #0xff
    mov x0, x22
    bl _pm_u32_to_ascii_asm
    add x22, x22, x0
    cmp w23, #0
    mov w9, #0x3b
    mov w10, #0x6d
    csel w9, w10, w9, eq
    strb w9, [x22], #1
    subs w23, w23, #8
    b.ge Lergb_l
    mov x0, x19
    mov x1, sp
    sub x2, x22, x1
    bl _pm_buf_append
    b _pm_ep_28

.globl _pm_tui_screen_init
.p2align 2
_pm_tui_screen_init:
    mov x9, x30
    bl l_tpro
    mov x1, #SZ_PM_TUI_SCR
    bl _pm_zero
    cmp w20, #10
    mov w9, #80
    csel w20, w9, w20, lo
    cmp w21, #5
    mov w9, #24
    csel w21, w9, w21, lo
    stp w20, w21, [x19, #OFF_SCR_COLS]
    umull x22, w20, w21
    mov w9, #36
    mul x0, x22, x9
    bl _malloc
    cbz x0, Ltsi_fail
    str x0, [x19, #OFF_SCR_FRONT]
    add x9, x0, x22, lsl #4
    str x9, [x19, #OFF_SCR_BACK]
    add x9, x0, x22, lsl #5
    str x9, [x19, #OFF_SCR_DIRTY]
    add x0, x19, #OFF_SCR_OUTBUF
    lsl x1, x22, #3
    bl _pm_buf_init
    ldr x0, [x19, #OFF_SCR_FRONT]
    mov w1, #0xff
    lsl x2, x22, #4
    bl _memset
    mov x0, x19
    ldr w1, [x28, #28]
    bl _pm_tui_clear
    mov w9, #1
    strb w9, [x19, #OFF_SCR_FIRST]
    mov w0, #0
    b _pm_ep_28
Ltsi_fail:
    mov w0, #-1
    b _pm_ep_28

.globl _pm_tui_screen_resize
.p2align 2
_pm_tui_screen_resize:
    ldp w9, w10, [x0, #OFF_SCR_COLS]
    cmp w1, w9
    ccmp w2, w10, #0, eq
    b.eq Ltsr_done
    mov x9, x30
    bl _pm_pro_22m
    bl _pm_tui_screen_destroy
    mov x0, x19
    mov w1, w20
    mov w2, w21
    bl _pm_tui_screen_init
    b _pm_ep_22
Ltsr_done:
    ret

.globl _pm_tui_screen_destroy
.p2align 2
_pm_tui_screen_destroy:
    mov x9, x30
    bl _pm_pro_20m
    ldr x0, [x19, #OFF_SCR_FRONT]
    bl _free
    add x0, x19, #OFF_SCR_OUTBUF
    bl _pm_buf_free
    mov x0, x19
    mov x1, #SZ_PM_TUI_SCR
    bl _pm_zero
    b _pm_ep_20

.globl _pm_tui_clear
.p2align 2
_pm_tui_clear:
    ldp w2, w3, [x0, #OFF_SCR_COLS]
    umull x2, w2, w3
    cbz x2, Ltc_done
    ldr x5, [x0, #OFF_SCR_BACK]
    movz x3, #0x0020
    movk x3, #0xe0e1, lsl #32
    movk x3, #0x00de, lsl #48
    mov w4, w1
    movk x4, #0x0001, lsl #48
Ltc_loop:
    stp x3, x4, [x5], #16
    subs x2, x2, #1
    b.ne Ltc_loop
Ltc_done:
    ret

.globl _pm_tui_fill_row
.p2align 2
_pm_tui_fill_row:
    ldp w3, w4, [x0, #OFF_SCR_COLS]
    cmp w1, w4
    b.hs Ltfr_done
    cbz w3, Ltfr_done
    umull x5, w1, w3
    ldr x6, [x0, #OFF_SCR_BACK]
    add x6, x6, x5, lsl #4
    movz x7, #0x0020
    movk x7, #0xe0e1, lsl #32
    movk x7, #0x00de, lsl #48
    mov w8, w2
    movk x8, #0x0001, lsl #48
Ltfr_l:
    stp x7, x8, [x6], #16
    subs w3, w3, #1
    b.ne Ltfr_l
Ltfr_done:
    ret

.globl _pm_tui_draw_hline
.p2align 2
_pm_tui_draw_hline:
    ldp w4, w5, [x0, #OFF_SCR_COLS]
    cmp w1, w5
    b.hs Lthl_done
    cbz w4, Lthl_done
    umull x6, w1, w4
    ldr x7, [x0, #OFF_SCR_BACK]
    add x7, x7, x6, lsl #4
    movz x8, #0x2500
    bfi x8, x2, #32, #32
    mov w9, w3
    movk x9, #0x0001, lsl #48
Lthl_l:
    stp x8, x9, [x7], #16
    subs w4, w4, #1
    b.ne Lthl_l
Lthl_done:
    ret

.globl _pm_tui_put_cell
.p2align 2
_pm_tui_put_cell:
    ldp w7, w8, [x0, #OFF_SCR_COLS]
    cmp w1, w7
    b.hs Ltpc_done
    cmp w2, w8
    b.hs Ltpc_done
    mov w1, w1
    umaddl x9, w2, w7, x1
    ldr x10, [x0, #OFF_SCR_BACK]
    add x10, x10, x9, lsl #4
    stp w3, w4, [x10, #OFF_CELL_CH]
    str w5, [x10, #OFF_CELL_BG]
    and w6, w6, #0xffff
    orr w6, w6, #0x10000
    str w6, [x10, #OFF_CELL_ATTRS]
Ltpc_done:
    ret

.globl _pm_tui_draw_text
.p2align 2
_pm_tui_draw_text:
    cbz x4, Ltdt_ret0
    ldp w10, w11, [x0, #OFF_SCR_COLS]
    cmp w2, w11
    b.hs Ltdt_ret0
    cmp w1, w10
    b.hs Ltdt_ret0
    ldrh w12, [sp]
    adds w3, w1, w3
    csinv w3, w3, wzr, cc
    cmp w3, w10
    csel w3, w10, w3, hi
    mov x9, x30
    bl l_tpro
    mov x23, x4
    mov x24, x5
    mov w25, w6
    mov w26, w7
    mov w27, w12
    mov x28, #0
Ltdt_loop:
    cmp x28, x24
    b.hs Ltdt_done
    cmp w20, w22
    b.hs Ltdt_done
    str wzr, [sp]
    add x0, x23, x28
    sub x1, x24, x28
    mov x2, sp
    bl _pm_utf8_decode
    cbz x0, Ltdt_done
    ldr w3, [sp]
    cmp w3, #0x0a
    b.eq Ltdt_done
    cmp w3, #0x0d
    b.eq Ltdt_done
    add x28, x28, x0
    cmp w3, #0x09
    mov w9, #0x20
    csel w3, w9, w3, eq
    mov x0, x19
    mov w1, w20
    mov w2, w21
    mov w4, w25
    mov w5, w26
    mov w6, w27
    bl _pm_tui_put_cell
    add w20, w20, #1
    b Ltdt_loop
Ltdt_done:
    b _pm_ep_28
Ltdt_ret0:
    ret

.globl _pm_tui_draw_box
.p2align 2
_pm_tui_draw_box:
    cmp w3, #2
    b.lo Ltdb_ret0
    cmp w4, #2
    b.lo Ltdb_ret0
    mov x9, x30
    bl l_tpro
    mov w23, w4
    mov w24, w5
    mov w25, w6
    mov x26, x7
    mov x0, x19
    mov w5, w25
    add x15, x28, #48
    ldr w14, [x28, #40]
    mov w11, #0
Ltdb_rloop:
    cmp w11, w23
    b.hs Ltdb_title
    add w2, w21, w11
    ldr w10, [x19, #OFF_SCR_ROWS]
    cmp w2, w10
    b.hs Ltdb_title
    add w9, w11, #1
    cmp w9, w23
    mov w12, #6
    mov w10, #3
    csel w12, w12, w10, eq
    cmp w11, #0
    csel w12, wzr, w12, eq
    mov w1, w20
    mov w13, #0
Ltdb_cloop:
    ldr w10, [x19, #OFF_SCR_COLS]
    cmp w1, w10
    b.hs Ltdb_rnext
    add w9, w13, #1
    cmp w9, w22
    mov w10, #2
    csinc w9, w10, wzr, eq
    cmp w13, #0
    csel w9, wzr, w9, eq
    add w9, w12, w9
    ldrh w3, [x15, x9, lsl #1]
    cmp w3, #0x20
    csel w4, w14, w24, eq
    mov w6, #0
    bl _pm_tui_put_cell
    add w1, w1, #1
    add w13, w13, #1
    cmp w13, w22
    b.lo Ltdb_cloop
Ltdb_rnext:
    add w11, w11, #1
    b Ltdb_rloop
Ltdb_title:
    cbz x26, Ltdb_done
    ldrb w9, [x26]
    cbz w9, Ltdb_done
    cmp w22, #4
    b.ls Ltdb_done
    mov x0, x26
    bl _strlen
    mov x5, x0
    mov w3, w0
    cmp w22, #6
    b.ls Ltdb_t1
    sub w9, w22, #6
    cmp x5, x9
    csel w3, w9, w3, hi
Ltdb_t1:
    mov x0, x19
    add w1, w20, #2
    mov w2, w21
    mov x4, x26
    ldr w6, [x28, #8]
    mov w7, w25
    mov w9, #1
    strh w9, [sp]
    bl _pm_tui_draw_text
Ltdb_done:
    b _pm_ep_28
Ltdb_ret0:
    ret

.globl _pm_tui_draw_markdown_line
.p2align 2
_pm_tui_draw_markdown_line:
    cbz x4, Ltdm_ret0
    ldp w9, w10, [x0, #OFF_SCR_COLS]
    cmp w2, w10
    b.hs Ltdm_ret0
    cmp w1, w9
    b.hs Ltdm_ret0
    tst w6, #0xff
    b.ne Ltdm_cb
    cmp x5, #3
    b.lo Ltdm_hdr
    ldrh w11, [x4]
    mov w12, #0x6060
    cmp w11, w12
    b.ne Ltdm_hdr
    ldrb w11, [x4, #2]
    cmp w11, #0x60
    b.ne Ltdm_hdr
    sub sp, sp, #32
    stp x29, x30, [sp, #16]
    adrp x11, l_tui_ro@PAGE
    add x11, x11, l_tui_ro@PAGEOFF
    ldr w6, [x11, #120]
    strh wzr, [sp]
    bl _pm_tui_draw_text
    ldp x29, x30, [sp, #16]
    add sp, sp, #32
    ret
Ltdm_cb:
    sub sp, sp, #32
    stp x29, x30, [sp, #16]
    adrp x11, l_tui_ro@PAGE
    add x11, x11, l_tui_ro@PAGEOFF
    ldr w6, [x11, #16]
    strh wzr, [sp]
    bl _pm_tui_draw_text
    ldp x29, x30, [sp, #16]
    add sp, sp, #32
    ret
Ltdm_hdr:
    cmp x5, #2
    b.lo Ltdm_inl
    ldrb w11, [x4]
    cmp w11, #0x23
    b.ne Ltdm_inl
    sub sp, sp, #32
    stp x29, x30, [sp, #16]
    adrp x11, l_tui_ro@PAGE
    add x11, x11, l_tui_ro@PAGEOFF
    ldr w6, [x11, #24]
    mov w12, #1
    strh w12, [sp]
    bl _pm_tui_draw_text
    ldp x29, x30, [sp, #16]
    add sp, sp, #32
    ret
Ltdm_inl:
    adds w3, w1, w3
    csinv w3, w3, wzr, cc
    cmp w3, w9
    csel w3, w9, w3, hi
    mov x9, x30
    bl l_tpro
    mov x23, x4
    mov x24, x5
    mov w25, w7
    mov x26, #0
    mov w27, #0
    cmp x24, #2
    b.lo Ltdm_loop
    ldrb w9, [x23]
    cmp w9, #0x2d
    b.eq Ltdm_chk_sp
    cmp w9, #0x2a
    b.ne Ltdm_loop
Ltdm_chk_sp:
    ldrb w9, [x23, #1]
    cmp w9, #0x20
    b.ne Ltdm_loop
    mov x0, x19
    mov w1, w20
    mov w2, w21
    mov w3, #0x2022
    ldr w4, [x28, #12]
    mov w5, w25
    mov w6, #0
    bl _pm_tui_put_cell
    add w20, w20, #1
    add x26, x26, #1
Ltdm_loop:
    cmp x26, x24
    b.hs Ltdm_done
    cmp w20, w22
    b.hs Ltdm_done
    tbnz w27, #1, Ltdm_bt
    add x9, x26, #1
    cmp x9, x24
    b.hs Ltdm_bt
    ldrh w10, [x23, x26]
    mov w11, #0x2a2a
    cmp w10, w11
    b.ne Ltdm_bt
    eor w27, w27, #1
    add x26, x26, #2
    b Ltdm_loop
Ltdm_bt:
    ldrb w10, [x23, x26]
    cmp w10, #0x60
    b.ne Ltdm_dec
    eor w27, w27, #2
    add x26, x26, #1
    b Ltdm_loop
Ltdm_dec:
    str wzr, [sp]
    add x0, x23, x26
    sub x1, x24, x26
    mov x2, sp
    bl _pm_utf8_decode
    cbz x0, Ltdm_done
    add x26, x26, x0
    ldr w3, [sp]
    mov w5, w25
    ldr w4, [x28, #40]
    tbz w27, #1, Ltdm_put
    ldr w4, [x28, #12]
Ltdm_put:
    mov x0, x19
    mov w1, w20
    mov w2, w21
    and w6, w27, #1
    bl _pm_tui_put_cell
    add w20, w20, #1
    b Ltdm_loop
Ltdm_done:
    b _pm_ep_28
Ltdm_ret0:
    ret

.globl _pm_tui_draw_subagent_grid
.p2align 2
_pm_tui_draw_subagent_grid:
    mov x9, x30
    bl l_tpro
    mov w23, w4
    mov x24, x5
    mov x25, x6
    mov x0, x19
    mov w1, w20
    mov w2, w21
    mov w3, w22
    mov w4, w23
    ldr w5, [x28, #36]
    ldr w6, [x28, #32]
    add x7, x28, #124
    bl _pm_tui_draw_box
    cmp w22, #6
    b.lo Ltsg_done
    cmp w23, #4
    b.lo Ltsg_done
    sub w9, w22, #4
    mov w10, #3
    udiv w26, w9, w10
    cmp w26, #0
    csinc w26, w26, wzr, ne
    sub w27, w23, #3
    mov x13, #0
    mov x0, x19
    add x14, x28, #8
    add x15, x28, #66
    ldr w5, [x28, #32]
Ltsg_loop:
    cmp x13, x25
    b.hs Ltsg_done
    mov w9, w26
    udiv x10, x13, x9
    msub x11, x10, x9, x13
    cmp w10, w27
    b.hs Ltsg_done
    ldrb w12, [x24, x13]
    cmp w12, #5
    csel w12, wzr, w12, hs
    add w1, w11, w11, lsl #1
    add w1, w1, w20
    add w1, w1, #2
    add w2, w10, w21
    add w2, w2, #2
    mov w3, #0x5b
    ldr w4, [x28, #36]
    mov w6, #0
    bl _pm_tui_put_cell
    add w1, w1, #1
    ldrb w3, [x15, x12]
    ldr w4, [x14, x12, lsl #2]
    mov w6, #1
    bl _pm_tui_put_cell
    add w1, w1, #1
    mov w3, #0x5d
    ldr w4, [x28, #36]
    mov w6, #0
    bl _pm_tui_put_cell
    add x13, x13, #1
    b Ltsg_loop
Ltsg_done:
    b _pm_ep_28

.globl _pm_tui_diff_and_emit
.p2align 2
_pm_tui_diff_and_emit:
    mov x9, x30
    bl l_tpro
    add x20, x19, #OFF_SCR_OUTBUF
    ldp w9, w10, [x19, #OFF_SCR_COLS]
    umull x22, w9, w10
    bl _pm_cntvct
    str x0, [sp, #40]
    ldr x0, [x19, #OFF_SCR_FRONT]
    ldr x1, [x19, #OFF_SCR_BACK]
    mov x2, x22
    ldr x3, [x19, #OFF_SCR_DIRTY]
    mov x4, x22
    bl _pm_neon_cell_diff
    mov x21, x0
    bl _pm_cntvct
    ldr x9, [sp, #40]
    sub x0, x0, x9
    str x0, [x19, #OFF_SCR_DTICKS]
    str x21, [x19, #OFF_SCR_DCELLS]
    mov x0, x20
    bl _pm_buf_clear
    cbnz x21, Ltde_emit
    ldrb w9, [x19, #OFF_SCR_FIRST]
    cbnz w9, Ltde_emit
    stp xzr, xzr, [x19, #OFF_SCR_ETICKS]
    ldr x9, [x19, #OFF_SCR_FRAMES]
    add x9, x9, #1
    str x9, [x19, #OFF_SCR_FRAMES]
    mov x0, #0
    b _pm_ep_28
Ltde_emit:
    bl _pm_cntvct
    str x0, [sp, #40]
    ldrb w9, [x19, #OFF_SCR_FIRST]
    strb wzr, [x19, #OFF_SCR_FIRST]
    mov w2, #8
    mov w10, #11
    cmp w9, #0
    csel w2, w10, w2, ne
    mov x0, x20
    add x1, x28, #94
    bl _pm_buf_append
    mov w23, #0xfeffffff
    mov w24, w23
    mov w25, #-1
    mov w26, #-1
    mov w27, #0xffff
    mov x22, #0
Ltde_loop:
    cmp x22, x21
    b.hs Ltde_fin
    ldr x9, [x19, #OFF_SCR_DIRTY]
    ldr w10, [x9, x22, lsl #2]
    ldr w11, [x19, #OFF_SCR_COLS]
    udiv w12, w10, w11
    msub w13, w12, w11, w10
    ldr x14, [x19, #OFF_SCR_BACK]
    add x14, x14, x10, lsl #4
    ldp x0, x1, [x14]
    ldr x15, [x19, #OFF_SCR_FRONT]
    add x15, x15, x10, lsl #4
    stp x0, x1, [x15]
    stp x0, x1, [sp]
    cmp w12, w26
    ccmp w13, w25, #0, eq
    b.eq Ltde_attr
    mov w26, w12
    mov w25, w13
    mov w9, #0x5b1b
    strh w9, [sp, #16]
    add x0, sp, #18
    add w1, w26, #1
    bl _pm_u32_to_ascii_asm
    add x9, sp, #18
    add x9, x9, x0
    mov w10, #0x3b
    strb w10, [x9], #1
    str x9, [sp, #32]
    mov x0, x9
    add w1, w25, #1
    bl _pm_u32_to_ascii_asm
    ldr x9, [sp, #32]
    add x9, x9, x0
    mov w10, #0x48
    strb w10, [x9], #1
    mov x0, x20
    add x1, sp, #16
    sub x2, x9, x1
    bl _pm_buf_append
Ltde_attr:
    ldrh w9, [sp, #OFF_CELL_ATTRS]
    cmp w9, w27
    b.eq Ltde_fg
    mov w27, w9
    add x1, sp, #16
    mov w10, #0x5b1b
    strh w10, [x1], #2
    mov w10, #0x30
    strb w10, [x1], #1
    add x11, x28, #71
    mov w12, #0
Ltde_aloop:
    lsr w13, w27, w12
    tbz w13, #0, Ltde_anx
    mov w14, #0x3b
    strb w14, [x1], #1
    ldrb w14, [x11, x12]
    strb w14, [x1], #1
Ltde_anx:
    add w12, w12, #1
    cmp w12, #5
    b.lo Ltde_aloop
    mov w10, #0x6d
    strb w10, [x1], #1
    mov x0, x20
    add x10, sp, #16
    sub x2, x1, x10
    mov x1, x10
    bl _pm_buf_append
    mov w23, #0xfeffffff
    mov w24, w23
Ltde_fg:
    ldr w2, [sp, #OFF_CELL_FG]
    cmp w2, w23
    b.eq Ltde_bg
    mov w23, w2
    mov x0, x20
    mov w1, #0
    bl l_emit_rgb
Ltde_bg:
    ldr w2, [sp, #OFF_CELL_BG]
    cmp w2, w24
    b.eq Ltde_ch
    mov w24, w2
    mov x0, x20
    mov w1, #1
    bl l_emit_rgb
Ltde_ch:
    ldr w0, [sp, #OFF_CELL_CH]
    cmp w0, #0
    mov w9, #0x20
    csel w0, w9, w0, eq
    add x1, sp, #16
    bl _pm_utf8_encode
    mov x2, x0
    mov x0, x20
    add x1, sp, #16
    bl _pm_buf_append
    add w25, w25, #1
    add x22, x22, #1
    b Ltde_loop
Ltde_fin:
    mov x0, x20
    add x1, x28, #105
    mov w2, #12
    bl _pm_buf_append
    bl _pm_cntvct
    ldr x9, [sp, #40]
    sub x0, x0, x9
    str x0, [x19, #OFF_SCR_ETICKS]
    ldr x0, [x20, #OFF_BUF_LEN]
    str x0, [x19, #OFF_SCR_BYTES]
    ldr x9, [x19, #OFF_SCR_FRAMES]
    add x9, x9, #1
    str x9, [x19, #OFF_SCR_FRAMES]
    b _pm_ep_28

.section __TEXT,__const
.p2align 3
l_tui_ro:
    .double 1000.0
    .word 0x007e888e, 0x00a798d7, 0x0068b78d, 0x00ea7f81, 0x00cd9a22
    .word 0x0017181a, 0x001e2023, 0x0030333a, 0x00dee0e1, 0x009da5a9
    .hword 0x250c, 0x2500, 0x2510, 0x2502, 0x0020, 0x2502, 0x2514, 0x2500, 0x2518
    .byte 0x2e, 0x2a, 0x2b, 0x21, 0x78
    .byte 0x31, 0x32, 0x33, 0x34, 0x37
    .ascii "\033[39m\033[49m"
    .asciz "\033[38;2;"
    .ascii "\033[?2026h\033[H"
    .ascii "\033[0m\033[?2026l"
    .byte 0, 0, 0
    .word 0x00768186
    .asciz "SUBAGENTS"

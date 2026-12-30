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
l_on_sigwinch:
    adrp x9, Lg_winch@PAGE
    add x9, x9, Lg_winch@PAGEOFF
    mov w10, #1
    str w10, [x9]
    ret

.p2align 2
l_box22:
    mov x0, x22
    b l_draw_box_c

.p2align 2
l_draw_box_c:
    adrp x9, l_tui_ro@PAGE
    add x9, x9, l_tui_ro@PAGEOFF
    add x7, x9, x6
    add x9, x9, #8
    ubfx w6, w5, #4, #4
    and w5, w5, #15
    ldr w5, [x9, x5, lsl #2]
    ldr w6, [x9, x6, lsl #2]
    b _pm_tui_draw_box

.p2align 2
l_draw_text_c:
    cmp x5, #0
    b.le Ldtc_r
    sub sp, sp, #32
    stp x29, x30, [sp, #16]
    adrp x9, l_tui_ro@PAGE
    add x9, x9, l_tui_ro@PAGEOFF
    add x9, x9, #8
    ubfx w10, w6, #8, #4
    ubfx w7, w6, #4, #4
    and w6, w6, #15
    ldr w6, [x9, x6, lsl #2]
    ldr w7, [x9, x7, lsl #2]
    strh w10, [sp]
    bl _pm_tui_draw_text
    ldp x29, x30, [sp, #16]
    add sp, sp, #32
Ldtc_r:
    ret

.p2align 2
l_tui_fmt_draw:
    mov x9, x30
    bl _pm_pro_24
    sub sp, sp, #160
    mov w19, w1
    mov w20, w2
    mov w21, w3
    mov w23, w4
    stp x5, x6, [sp, #0]
    str x7, [sp, #16]
    add x2, x28, w0, uxtw
    add x0, sp, #32
    mov w1, #128
    bl _snprintf
    sxtw x5, w0
    mov x0, x22
    mov w1, w19
    mov w2, w20
    mov w3, w21
    add x4, sp, #32
    mov w6, w23
    bl l_draw_text_c
    b _pm_ep_24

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
    movk x3, #0xf3f5, lsl #32
    movk x3, #0x00f2, lsl #48
    mov w4, w1
    movk x4, #0x0001, lsl #48
Ltc_loop:
    stp x3, x4, [x5], #16
    subs x2, x2, #1
    b.ne Ltc_loop
Ltc_done:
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
    ldrh w11, [sp]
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
    mov w27, w11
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
Ltdm_cb:
    mov w6, #0x051
    b l_draw_text_c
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
    ldr w6, [x11, #40]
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
    ldr w4, [x28, #44]
    ldr w9, [x28, #40]
    tst w27, #1
    csel w4, w9, w4, ne
    tbz w27, #1, Ltdm_put
    ldr w4, [x28, #12]
    ldr w5, [x28, #28]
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
    mov w5, #0x67
    mov w6, #117
    bl l_draw_box_c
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

.globl _pm_tui_run_interactive
.p2align 2
_pm_tui_run_interactive:
    adrp x2, _pm_default_mock_stream@GOTPAGE
    ldr x2, [x2, _pm_default_mock_stream@GOTPAGEOFF]
    mov x3, #0
    mov x4, #0
    b _pm_tui_run_interactive_cfg

.globl _pm_tui_run_interactive_cfg
.p2align 2
_pm_tui_run_interactive_cfg:
    mov x9, x30
    bl l_tpro
    sub sp, sp, #1056
    and w25, w20, #0xff
    mov x23, x4
    mov w0, #1
    bl _isatty
    cbz w0, Ltri_notty
    mov w0, #0
    add x1, sp, #32
    bl _tcgetattr
    cbnz w0, Ltri_notty
    add x0, sp, #112
    add x1, sp, #32
    mov w2, #SIZEOF_TERMIOS
    bl _memcpy
    ldr x9, [sp, #(112 + OFF_TERMIOS_LFLAG)]
    mov w10, #0x588
    bic x9, x9, x10
    str x9, [sp, #(112 + OFF_TERMIOS_LFLAG)]
    ldr x9, [sp, #(112 + OFF_TERMIOS_IFLAG)]
    bic x9, x9, #0x300
    str x9, [sp, #(112 + OFF_TERMIOS_IFLAG)]
    strh wzr, [sp, #(112 + OFF_TERMIOS_CC + SYS_VMIN)]
    mov w0, #0
    mov w1, #SYS_TCSAFLUSH
    add x2, sp, #112
    bl _tcsetattr
    mov w0, #SYS_SIGWINCH
    adrp x1, l_on_sigwinch@PAGE
    add x1, x1, l_on_sigwinch@PAGEOFF
    bl _signal
    add x0, sp, #192
    mov w1, #100
    mov w2, #30
    bl _pm_tui_screen_init
    bl l_on_sigwinch
    add x0, sp, #304
    mov x1, #752
    bl _pm_zero
    add x0, sp, #304
    bl _pm_metal_init
    cbnz x21, Ltri_hasfn
    adrp x21, _pm_default_mock_stream@GOTPAGE
    ldr x21, [x21, _pm_default_mock_stream@GOTPAGEOFF]
Ltri_hasfn:
    mov w0, #1
    mov w1, #SZ_PM_AGENT
    bl _calloc
    mov x20, x0
    str x19, [sp, #(448 + OFF_ACFG_CWD)]
    str x21, [sp, #(448 + OFF_ACFG_STREAM)]
    str x22, [sp, #(448 + OFF_ACFG_SCTX)]
    adrp x26, _pm_provider_stream@GOTPAGE
    ldr x26, [x26, _pm_provider_stream@GOTPAGEOFF]
    cmp x21, x26
    b.ne Ltri_aginit
    cbz x22, Ltri_aginit
    add x0, sp, #576
    mov x1, x22
    mov w2, #SZ_PM_PROV_CFG
    bl _memcpy
    add x9, x20, #OFF_AG_TOOLS
    str x9, [sp, #(576 + OFF_PCFG_TOOLS)]
    add x22, sp, #576
    str x22, [sp, #(448 + OFF_ACFG_SCTX)]
Ltri_aginit:
    mov x0, x20
    add x1, sp, #448
    bl _pm_agent_init
    add x0, x20, #OFF_AG_TOOLS
    bl _pm_register_builtin_tools
    mov x24, x21
    cbz x23, Ltri_mkpool
    ldr x21, [x23, #OFF_STCTX_POOL]
    cbnz x21, Ltri_bind
Ltri_mkpool:
    mov x0, #0
    bl _pm_subagent_pool_create
    mov x21, x0
    mov w9, #1
    str w9, [sp, #1020]
    cbnz x23, Ltri_bind
    add x23, sp, #640
    str x21, [x23, #OFF_STCTX_POOL]
    stp x24, x22, [x23, #OFF_STCTX_SFN]
    cmp x24, x26
    csel x9, x22, xzr, eq
    str x9, [x23, #OFF_STCTX_PCFG]
Ltri_bind:
    mov x0, x20
    mov x1, x23
    bl _pm_agent_bind_subagent_tool
    add x22, sp, #192
    mov x23, #0
    mov x9, #32
    cmp w25, #0
    csel x24, x9, xzr, ne
    mov w0, #1
    add x1, x28, #154
    mov w2, #18
    bl _pm_write_all
Ltri_loop:
    cbz x24, Ltri_winch
    mov x0, x21
    mov x1, x19
    add x2, x28, #152
    mov x3, x24
    adrp x4, _pm_default_mock_stream@GOTPAGE
    ldr x4, [x4, _pm_default_mock_stream@GOTPAGEOFF]
    add x5, sp, #1008
    bl _pm_subagent_run_demo
    str w0, [sp, #1016]
    mov x24, #0
Ltri_winch:
    adrp x9, Lg_winch@PAGE
    add x9, x9, Lg_winch@PAGEOFF
    ldr w10, [x9]
    cbz w10, Ltri_draw
    str wzr, [x9]
    add x10, sp, #992
    str x10, [sp]
    mov w0, #1
    movz w1, #0x7468
    movk w1, #0x4008, lsl #16
    bl _ioctl
    cbnz w0, Ltri_draw
    ldrh w1, [sp, #(992 + OFF_WINSIZE_COL)]
    ldrh w2, [sp, #(992 + OFF_WINSIZE_ROW)]
    cbz w1, Ltri_draw
    cbz w2, Ltri_draw
    mov x0, x22
    bl _pm_tui_screen_resize
Ltri_draw:
    mov x0, x22
    ldr w1, [x28, #28]
    bl _pm_tui_clear
    ldp w25, w26, [x22, #OFF_SCR_COLS]
    sub w27, w26, #5
    cmp w26, #6
    mov w10, #2
    csel w27, w27, w10, hi
    cmp w25, #90
    mov w10, #28
    csel w10, w10, wzr, hs
    sub w11, w25, w10
    sub w11, w11, #1
    cmp w10, #0
    csel w11, w11, w25, ne
    str w10, [sp, #1024]
    str w11, [sp, #1028]
    ldr x0, [x22, #OFF_SCR_DTICKS]
    bl _pm_ticks_to_ns
    ldr d1, [x28]
    fdiv d0, d0, d1
    ldrb w9, [sp, #(304 + OFF_MINFO_AVAIL)]
    add x5, sp, #(304 + OFF_MINFO_NAME)
    add x11, x28, #147
    cmp w9, #0
    csel x5, x5, x11, ne
    fmov x6, d0
    ldr x7, [x22, #OFF_SCR_FRAMES]
    mov w0, #186
    mov w1, #0
    mov w2, #0
    mov w3, w25
    mov w4, #0x161
    bl l_tui_fmt_draw
    mov w1, #0
    mov w2, #1
    ldr w3, [sp, #1028]
    mov w4, w27
    mov w5, #0x67
    mov w6, #127
    bl l_box22
    sub w10, w27, #2
    cmp w27, #2
    csel w10, w10, wzr, hi
    ldr x11, [x20, #OFF_AG_MSG_CNT]
    sub x12, x11, x10
    cmp x11, x10
    csel x12, x12, xzr, hi
    str x12, [sp, #1040]
    str w10, [sp, #1036]
    str wzr, [sp, #1032]
Ltri_mloop:
    ldr w9, [sp, #1032]
    ldr w10, [sp, #1036]
    cmp w9, w10
    b.hs Ltri_sbox
    ldr x11, [sp, #1040]
    add x10, x11, x9
    ldr x11, [x20, #OFF_AG_MSG_CNT]
    cmp x10, x11
    b.hs Ltri_sbox
    ldr x12, [x20, #OFF_AG_MSGS]
    mov w13, #SZ_PM_MSG
    madd x14, x10, x13, x12
    ldr w15, [x14, #OFF_MSG_ROLE]
    cmp w15, #1
    mov w6, #0x068
    mov w15, #0x062
    csel w6, w6, w15, eq
    ldr w15, [sp, #1028]
    sub w3, w15, #4
    cmp w15, #4
    csel w3, w3, wzr, hi
    mov x0, x22
    mov w1, #2
    add w2, w9, #2
    ldp x4, x5, [x14, #OFF_MSG_TEXT]
    bl l_draw_text_c
    ldr w9, [sp, #1032]
    add w9, w9, #1
    str w9, [sp, #1032]
    b Ltri_mloop
Ltri_sbox:
    ldr w9, [sp, #1024]
    cbz w9, Ltri_pbox
    ldr w1, [sp, #1028]
    add w1, w1, #1
    mov w2, #1
    mov w3, w9
    mov w4, w27
    mov w5, #0x67
    mov w6, #117
    bl l_box22
    ldr w5, [sp, #1016]
    ldr x6, [sp, #1008]
    ldr w9, [sp, #1024]
    ldr w10, [sp, #1028]
    mov w0, #210
    add w1, w10, #3
    mov w2, #3
    sub w3, w9, #4
    mov w4, #0x162
    bl l_tui_fmt_draw
Ltri_pbox:
    mov w1, #0
    add w2, w27, #1
    mov w3, w25
    mov w4, #3
    mov w5, #0x61
    mov w6, #138
    bl l_box22
    mov x0, x22
    mov w1, #2
    add w2, w27, #2
    mov w3, #2
    add x4, x28, #145
    mov w5, #2
    mov w6, #0x161
    bl l_draw_text_c
    cmp w25, #6
    b.ls Ltri_foot
    mov x0, x22
    mov w1, #4
    add w2, w27, #2
    sub w3, w25, #6
    add x4, sp, #672
    mov x5, x23
    mov w6, #0x068
    bl l_draw_text_c
Ltri_foot:
    ldp x5, x6, [x22, #OFF_SCR_DCELLS]
    mov w0, #223
    mov w1, #0
    sub w2, w26, #1
    mov w3, w25
    mov w4, #0x050
    bl l_tui_fmt_draw
    mov x0, x22
    bl _pm_tui_diff_and_emit
    cbz x0, Ltri_poll
    mov x2, x0
    mov w0, #1
    ldr x1, [x22, #(OFF_SCR_OUTBUF + OFF_BUF_DATA)]
    bl _pm_write_all
Ltri_poll:
    mov w9, #SYS_POLLIN
    str wzr, [sp, #1000]
    str w9, [sp, #1004]
    add x0, sp, #1000
    mov w1, #1
    mov w2, #50
    bl _poll
    cmp w0, #0
    b.le Ltri_loop
    mov w0, #0
    add x1, sp, #928
    mov w2, #64
    bl _read
    cmp x0, #0
    b.le Ltri_cleanup
    mov x25, x0
    mov x26, #0
Ltri_inloop:
    cmp x26, x25
    b.ge Ltri_loop
    add x9, sp, #928
    ldrb w27, [x9, x26]
    cmp w27, #3
    b.eq Ltri_cleanup
    cmp w27, #27
    b.eq Ltri_cleanup
    cmp w27, #127
    b.eq Ltri_bs
    cmp w27, #8
    b.eq Ltri_bs
    cmp w27, #13
    b.eq Ltri_enter
    cmp w27, #10
    b.eq Ltri_enter
    sub w9, w27, #32
    cmp w9, #95
    b.hs Ltri_innext
    cmp x23, #255
    b.hs Ltri_innext
    add x11, sp, #672
    strb w27, [x11, x23]
    add x23, x23, #1
    b Ltri_innext
Ltri_bs:
    cbz x23, Ltri_innext
    sub x23, x23, #1
    b Ltri_innext
Ltri_enter:
    add x11, sp, #672
    strb wzr, [x11, x23]
    mov x0, x11
    add x1, x28, #244
    bl _strcmp
    cbz w0, Ltri_cleanup
    add x0, sp, #672
    add x1, x28, #250
    mov w2, #11
    bl _strncmp
    cbnz w0, Ltri_e_prompt
    add x0, sp, #683
    bl _atol
    cmp x0, #1
    mov w9, #1
    csel x0, x9, x0, lt
    cmp x0, #2048
    mov w9, #2048
    csel x24, x9, x0, gt
    b Ltri_e_clr
Ltri_e_prompt:
    cbz x23, Ltri_e_clr
    mov x0, x20
    add x1, sp, #672
    bl _pm_agent_prompt_text
Ltri_e_clr:
    mov x23, #0
Ltri_innext:
    add x26, x26, #1
    b Ltri_inloop
Ltri_cleanup:
    mov w0, #1
    add x1, x28, #172
    mov w2, #14
    bl _pm_write_all
    mov w0, #0
    mov w1, #SYS_TCSAFLUSH
    add x2, sp, #32
    bl _tcsetattr
    mov x0, x20
    bl _pm_agent_destroy
    mov x0, x20
    bl _free
    ldr w9, [sp, #1020]
    cbz w9, Ltri_des_scr
    mov x0, x21
    bl _pm_subagent_pool_destroy
Ltri_des_scr:
    mov x0, x22
    bl _pm_tui_screen_destroy
    mov w0, #0
    b Ltri_ret
Ltri_notty:
    mov w0, #1
Ltri_ret:
    b _pm_ep_28

.section __TEXT,__const
.p2align 3
l_tui_ro:
    .double 1000.0
    .word 0x008b9099, 0x00ff8a3d, 0x0022c55e, 0x00ef4444, 0x00f59e0b
    .word 0x0017181a, 0x001e2023, 0x0030333a, 0x00f2f3f5, 0x00b6bac1
    .hword 0x250c, 0x2500, 0x2510, 0x2502, 0x0020, 0x2502, 0x2514, 0x2500, 0x2518
    .byte 0x2e, 0x2a, 0x2b, 0x21, 0x78
    .byte 0x31, 0x32, 0x33, 0x34, 0x37
    .ascii "\033[39m\033[49m"
    .asciz "\033[38;2;"
    .ascii "\033[?2026h\033[H"
    .ascii "\033[0m\033[?2026l"
    .asciz "SUBAGENTS"
    .asciz "TRANSCRIPT"
    .asciz "PROMPT"
    .ascii "> "
    .asciz "NEON"
    .asciz "w"
    .ascii "\033[?1049h\033[?25l\033[2J"
    .ascii "\033[?25h\033[?1049l"
    .asciz " PI-ASM %s %.1fus F:%llu"
    .asciz "%u ok %.2fms"
    .asciz " Esc:quit D:%zu %zuB"
    .asciz "/quit"
    .asciz "/subagents "

.zerofill __DATA,__bss,Lg_winch,4,2

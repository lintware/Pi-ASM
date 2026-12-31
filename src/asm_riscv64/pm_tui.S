.include "pm_asm_abi_linux_riscv64.inc"

.text

.p2align 2
l_tpro:
    mv t2, ra
    call pm_pro_28m
    addi sp, sp, -48
    lla s10, l_tui_ro
    jr t2

.p2align 2
l_emit_rgb:
    sext.w t0, a2
    li t1, -0x1000000
    bne t0, t1, Lergb_true
    lla t0, l_tui_ro
    slli t1, a1, 32
    addi a1, t0, 76
    beqz t1, Lergb_def
    addi a1, t0, 81
Lergb_def:
    li a2, 5
    tail pm_buf_append
Lergb_true:
    mv t0, ra
    call l_tpro
    li t0, 0x003b323b38335b1b
    sd t0, 0(sp)
    slli t0, s2, 32
    beqz t0, Lergb_fg
    li t0, 0x34
    sb t0, 2(sp)
Lergb_fg:
    addi s4, sp, 7
    li s5, 16
Lergb_l:
    srlw a1, s3, s5
    andi a1, a1, 0xff
    mv a0, s4
    call pm_u32_to_ascii_asm
    add s4, s4, a0
    li t0, 0x3b
    bnez s5, Lergb_sc
    li t0, 0x6d
Lergb_sc:
    sb t0, 0(s4)
    addi s4, s4, 1
    addi s5, s5, -8
    bgez s5, Lergb_l
    mv a0, s1
    mv a1, sp
    sub a2, s4, a1
    call pm_buf_append
    tail pm_ep_28

.globl pm_tui_screen_init
.p2align 2
pm_tui_screen_init:
    mv t0, ra
    call l_tpro
    li a1, SZ_PM_TUI_SCR
    call pm_zero
    slli s2, s2, 32
    srli s2, s2, 32
    slli s3, s3, 32
    srli s3, s3, 32
    li t0, 10
    bgeu s2, t0, Ltsi_cok
    li s2, 80
Ltsi_cok:
    li t0, 5
    bgeu s3, t0, Ltsi_rok
    li s3, 24
Ltsi_rok:
    sw s2, OFF_SCR_COLS(s1)
    sw s3, OFF_SCR_ROWS(s1)
    mul s4, s2, s3
    li t0, 36
    mul a0, s4, t0
    call malloc
    beqz a0, Ltsi_fail
    sd a0, OFF_SCR_FRONT(s1)
    slli t0, s4, 4
    add t0, a0, t0
    sd t0, OFF_SCR_BACK(s1)
    slli t0, s4, 5
    add t0, a0, t0
    sd t0, OFF_SCR_DIRTY(s1)
    addi a0, s1, OFF_SCR_OUTBUF
    slli a1, s4, 3
    call pm_buf_init
    ld a0, OFF_SCR_FRONT(s1)
    li a1, 0xff
    slli a2, s4, 4
    call memset
    mv a0, s1
    lwu a1, 28(s10)
    call pm_tui_clear
    li t0, 1
    sb t0, OFF_SCR_FIRST(s1)
    tail pm_ep_28_0
Ltsi_fail:
    tail pm_ep_28_m1

.globl pm_tui_screen_resize
.p2align 2
pm_tui_screen_resize:
    lwu t0, OFF_SCR_COLS(a0)
    lwu t1, OFF_SCR_ROWS(a0)
    slli t2, a1, 32
    srli t2, t2, 32
    slli t3, a2, 32
    srli t3, t3, 32
    bne t2, t0, Ltsr_do
    beq t3, t1, Ltsr_done
Ltsr_do:
    mv t0, ra
    call pm_pro_22m
    call pm_tui_screen_destroy
    mv a0, s1
    mv a1, s2
    mv a2, s3
    call pm_tui_screen_init
    tail pm_ep_22
Ltsr_done:
    ret

.globl pm_tui_screen_destroy
.p2align 2
pm_tui_screen_destroy:
    mv t0, ra
    call pm_pro_20m
    ld a0, OFF_SCR_FRONT(s1)
    call free
    addi a0, s1, OFF_SCR_OUTBUF
    call pm_buf_free
    mv a0, s1
    li a1, SZ_PM_TUI_SCR
    call pm_zero
    tail pm_ep_20

.globl pm_tui_clear
.p2align 2
pm_tui_clear:
    lwu t0, OFF_SCR_COLS(a0)
    lwu t1, OFF_SCR_ROWS(a0)
    mul t0, t0, t1
    beqz t0, Ltc_done
    ld t2, OFF_SCR_BACK(a0)
    li t3, 0x00dee0e100000020
    slli t4, a1, 32
    srli t4, t4, 32
    li t5, 0x0001000000000000
    or t4, t4, t5
Ltc_loop:
    sd t3, 0(t2)
    sd t4, 8(t2)
    addi t2, t2, 16
    addi t0, t0, -1
    bnez t0, Ltc_loop
Ltc_done:
    ret

.globl pm_tui_fill_row
.p2align 2
pm_tui_fill_row:
    lwu t0, OFF_SCR_COLS(a0)
    lwu t1, OFF_SCR_ROWS(a0)
    slli a1, a1, 32
    srli a1, a1, 32
    bgeu a1, t1, Ltfr_done
    beqz t0, Ltfr_done
    mul t5, a1, t0
    slli t5, t5, 4
    ld t2, OFF_SCR_BACK(a0)
    add t2, t2, t5
    li t3, 0x00dee0e100000020
    slli t4, a2, 32
    srli t4, t4, 32
    li t5, 0x0001000000000000
    or t4, t4, t5
Ltfr_l:
    sd t3, 0(t2)
    sd t4, 8(t2)
    addi t2, t2, 16
    addi t0, t0, -1
    bnez t0, Ltfr_l
Ltfr_done:
    ret

.globl pm_tui_draw_hline
.p2align 2
pm_tui_draw_hline:
    lwu t0, OFF_SCR_COLS(a0)
    lwu t1, OFF_SCR_ROWS(a0)
    slli a1, a1, 32
    srli a1, a1, 32
    bgeu a1, t1, Lthl_done
    beqz t0, Lthl_done
    mul t5, a1, t0
    slli t5, t5, 4
    ld t2, OFF_SCR_BACK(a0)
    add t2, t2, t5
    slli t3, a2, 32
    li t5, 0x2500
    or t3, t3, t5
    slli t4, a3, 32
    srli t4, t4, 32
    li t5, 0x0001000000000000
    or t4, t4, t5
Lthl_l:
    sd t3, 0(t2)
    sd t4, 8(t2)
    addi t2, t2, 16
    addi t0, t0, -1
    bnez t0, Lthl_l
Lthl_done:
    ret

.globl pm_tui_put_cell
.p2align 2
pm_tui_put_cell:
    lwu t0, OFF_SCR_COLS(a0)
    lwu t1, OFF_SCR_ROWS(a0)
    slli t5, a1, 32
    srli t5, t5, 32
    slli t6, a2, 32
    srli t6, t6, 32
    bgeu t5, t0, Ltpc_done
    bgeu t6, t1, Ltpc_done
    mul t2, t6, t0
    add t2, t2, t5
    slli t2, t2, 4
    ld t3, OFF_SCR_BACK(a0)
    add t3, t3, t2
    sw a3, OFF_CELL_CH(t3)
    sw a4, OFF_CELL_FG(t3)
    sw a5, OFF_CELL_BG(t3)
    sh a6, OFF_CELL_ATTRS(t3)
    li t4, 1
    sh t4, OFF_CELL_WIDTH(t3)
Ltpc_done:
    ret

.globl pm_tui_draw_text
.p2align 2
pm_tui_draw_text:
    beqz a4, Ltdt_ret0
    lwu t0, OFF_SCR_COLS(a0)
    lwu t1, OFF_SCR_ROWS(a0)
    slli a1, a1, 32
    srli a1, a1, 32
    slli a2, a2, 32
    srli a2, a2, 32
    bgeu a2, t1, Ltdt_ret0
    bgeu a1, t0, Ltdt_ret0
    slli a3, a3, 32
    srli a3, a3, 32
    add a3, a1, a3
    bleu a3, t0, Ltdt_okw
    mv a3, t0
Ltdt_okw:
    mv t0, ra
    call l_tpro
    mv s5, a4
    mv s6, a5
    mv s7, a6
    mv s8, a7
    lhu s9, 16(s0)
    li s10, 0
Ltdt_loop:
    bgeu s10, s6, Ltdt_done
    bgeu s2, s4, Ltdt_done
    sw zero, 0(sp)
    add a0, s5, s10
    sub a1, s6, s10
    mv a2, sp
    call pm_utf8_decode
    beqz a0, Ltdt_done
    lwu a3, 0(sp)
    li t0, 0x0a
    beq a3, t0, Ltdt_done
    li t0, 0x0d
    beq a3, t0, Ltdt_done
    add s10, s10, a0
    li t0, 0x09
    bne a3, t0, Ltdt_put
    li a3, 0x20
Ltdt_put:
    mv a0, s1
    mv a1, s2
    mv a2, s3
    mv a4, s7
    mv a5, s8
    mv a6, s9
    call pm_tui_put_cell
    addi s2, s2, 1
    j Ltdt_loop
Ltdt_done:
    tail pm_ep_28
Ltdt_ret0:
    ret

.globl pm_tui_draw_box
.p2align 2
pm_tui_draw_box:
    slli a3, a3, 32
    srli a3, a3, 32
    slli a4, a4, 32
    srli a4, a4, 32
    li t0, 2
    bltu a3, t0, Ltdb_ret0
    bltu a4, t0, Ltdb_ret0
    mv t0, ra
    call l_tpro
    slli s2, s2, 32
    srli s2, s2, 32
    slli s3, s3, 32
    srli s3, s3, 32
    mv s5, a4
    mv s6, a5
    mv s7, a6
    mv s8, a7
    li s9, 0
Ltdb_rloop:
    bgeu s9, s5, Ltdb_title
    add t0, s3, s9
    lwu t1, OFF_SCR_ROWS(s1)
    bgeu t0, t1, Ltdb_title
    li t2, 0
    beqz s9, Ltdb_rbase
    addi t1, s9, 1
    li t2, 6
    beq t1, s5, Ltdb_rbase
    li t2, 3
Ltdb_rbase:
    sd t2, 16(sp)
    li t3, 0
    sd t3, 24(sp)
Ltdb_cloop:
    ld t3, 24(sp)
    add a1, s2, t3
    lwu t0, OFF_SCR_COLS(s1)
    bgeu a1, t0, Ltdb_rnext
    li t4, 0
    beqz t3, Ltdb_cidx
    addi t1, t3, 1
    li t4, 2
    beq t1, s4, Ltdb_cidx
    li t4, 1
Ltdb_cidx:
    ld t2, 16(sp)
    add t4, t2, t4
    slli t4, t4, 1
    addi t5, s10, 48
    add t5, t5, t4
    lhu a3, 0(t5)
    mv a4, s6
    li t0, 0x20
    bne a3, t0, Ltdb_fgok
    lwu a4, 40(s10)
Ltdb_fgok:
    mv a0, s1
    add a2, s3, s9
    mv a5, s7
    li a6, 0
    call pm_tui_put_cell
    ld t3, 24(sp)
    addi t3, t3, 1
    sd t3, 24(sp)
    bltu t3, s4, Ltdb_cloop
Ltdb_rnext:
    addi s9, s9, 1
    j Ltdb_rloop
Ltdb_title:
    beqz s8, Ltdb_done
    lbu t0, 0(s8)
    beqz t0, Ltdb_done
    li t0, 4
    bleu s4, t0, Ltdb_done
    mv a0, s8
    call strlen
    mv a5, a0
    mv a3, a0
    li t0, 6
    bleu s4, t0, Ltdb_t1
    addi t1, s4, -6
    bleu a5, t1, Ltdb_t1
    mv a3, t1
Ltdb_t1:
    mv a0, s1
    addi a1, s2, 2
    mv a2, s3
    mv a4, s8
    lwu a6, 8(s10)
    mv a7, s7
    li t0, 1
    sd t0, 0(sp)
    call pm_tui_draw_text
Ltdb_done:
    tail pm_ep_28
Ltdb_ret0:
    ret

.globl pm_tui_draw_markdown_line
.p2align 2
pm_tui_draw_markdown_line:
    beqz a4, Ltdm_ret0
    lwu t0, OFF_SCR_COLS(a0)
    lwu t1, OFF_SCR_ROWS(a0)
    slli a1, a1, 32
    srli a1, a1, 32
    slli a2, a2, 32
    srli a2, a2, 32
    bgeu a2, t1, Ltdm_ret0
    bgeu a1, t0, Ltdm_ret0
    li t2, 0
    andi t3, a6, 0xff
    bnez t3, Ltdm_cb
    li t3, 3
    bltu a5, t3, Ltdm_hdr
    lbu t3, 0(a4)
    li t4, 0x60
    bne t3, t4, Ltdm_hdr
    lbu t3, 1(a4)
    bne t3, t4, Ltdm_hdr
    lbu t3, 2(a4)
    bne t3, t4, Ltdm_hdr
    li t3, 120
    li t2, 0
    j Ltdm_draw_full
Ltdm_cb:
    li t3, 16
    j Ltdm_draw_full
Ltdm_hdr:
    li t3, 2
    bltu a5, t3, Ltdm_inl
    lbu t3, 0(a4)
    li t4, 0x23
    bne t3, t4, Ltdm_inl
    li t3, 24
    li t2, 1
Ltdm_draw_full:
    addi sp, sp, -16
    sd ra, 8(sp)
    lla t4, l_tui_ro
    add t4, t4, t3
    lwu a6, 0(t4)
    sd t2, 0(sp)
    call pm_tui_draw_text
    ld ra, 8(sp)
    addi sp, sp, 16
    ret
Ltdm_inl:
    slli a3, a3, 32
    srli a3, a3, 32
    add a3, a1, a3
    bleu a3, t0, Ltdm_okw
    mv a3, t0
Ltdm_okw:
    mv t0, ra
    call l_tpro
    mv s5, a4
    mv s6, a5
    mv s7, a7
    li s8, 0
    li s9, 0
    li t0, 2
    bltu s6, t0, Ltdm_loop
    lbu t0, 0(s5)
    li t1, 0x2d
    beq t0, t1, Ltdm_chk_sp
    li t1, 0x2a
    bne t0, t1, Ltdm_loop
Ltdm_chk_sp:
    lbu t0, 1(s5)
    li t1, 0x20
    bne t0, t1, Ltdm_loop
    mv a0, s1
    mv a1, s2
    mv a2, s3
    li a3, 0x2022
    lwu a4, 12(s10)
    mv a5, s7
    li a6, 0
    call pm_tui_put_cell
    addi s2, s2, 1
    addi s8, s8, 1
Ltdm_loop:
    bgeu s8, s6, Ltdm_done
    bgeu s2, s4, Ltdm_done
    andi t0, s9, 2
    bnez t0, Ltdm_bt
    addi t0, s8, 1
    bgeu t0, s6, Ltdm_bt
    add t1, s5, s8
    lbu t2, 0(t1)
    li t3, 0x2a
    bne t2, t3, Ltdm_bt
    lbu t2, 1(t1)
    bne t2, t3, Ltdm_bt
    xori s9, s9, 1
    addi s8, s8, 2
    j Ltdm_loop
Ltdm_bt:
    add t1, s5, s8
    lbu t2, 0(t1)
    li t3, 0x60
    bne t2, t3, Ltdm_dec
    xori s9, s9, 2
    addi s8, s8, 1
    j Ltdm_loop
Ltdm_dec:
    sw zero, 0(sp)
    add a0, s5, s8
    sub a1, s6, s8
    mv a2, sp
    call pm_utf8_decode
    beqz a0, Ltdm_done
    add s8, s8, a0
    lwu a3, 0(sp)
    mv a5, s7
    lwu a4, 40(s10)
    andi t0, s9, 2
    beqz t0, Ltdm_put
    lwu a4, 12(s10)
Ltdm_put:
    mv a0, s1
    mv a1, s2
    mv a2, s3
    andi a6, s9, 1
    call pm_tui_put_cell
    addi s2, s2, 1
    j Ltdm_loop
Ltdm_done:
    tail pm_ep_28
Ltdm_ret0:
    ret

.globl pm_tui_draw_subagent_grid
.p2align 2
pm_tui_draw_subagent_grid:
    mv t0, ra
    call l_tpro
    slli s2, s2, 32
    srli s2, s2, 32
    slli s3, s3, 32
    srli s3, s3, 32
    slli s4, s4, 32
    srli s4, s4, 32
    slli s5, a4, 32
    srli s5, s5, 32
    mv s6, a5
    mv s7, a6
    mv a0, s1
    mv a1, s2
    mv a2, s3
    mv a3, s4
    mv a4, s5
    lwu a5, 36(s10)
    lwu a6, 32(s10)
    addi a7, s10, 124
    call pm_tui_draw_box
    li t0, 6
    bltu s4, t0, Ltsg_done
    li t0, 4
    bltu s5, t0, Ltsg_done
    addi t0, s4, -4
    li t1, 3
    divu s8, t0, t1
    bnez s8, Ltsg_cok
    li s8, 1
Ltsg_cok:
    addi s9, s5, -3
    sd zero, 0(sp)
Ltsg_loop:
    ld t0, 0(sp)
    bgeu t0, s7, Ltsg_done
    divu t1, t0, s8
    remu t2, t0, s8
    bgeu t1, s9, Ltsg_done
    add t3, s6, t0
    lbu t3, 0(t3)
    li t4, 5
    bltu t3, t4, Ltsg_stok
    li t3, 0
Ltsg_stok:
    sd t3, 24(sp)
    slli t4, t2, 1
    add t4, t4, t2
    add t4, t4, s2
    addi t4, t4, 2
    sd t4, 8(sp)
    add t5, t1, s3
    addi t5, t5, 2
    sd t5, 16(sp)
    mv a0, s1
    mv a1, t4
    mv a2, t5
    li a3, 0x5b
    lwu a4, 36(s10)
    lwu a5, 32(s10)
    li a6, 0
    call pm_tui_put_cell
    ld t3, 24(sp)
    ld t4, 8(sp)
    addi t4, t4, 1
    sd t4, 8(sp)
    ld t5, 16(sp)
    mv a0, s1
    mv a1, t4
    mv a2, t5
    addi t6, s10, 66
    add t6, t6, t3
    lbu a3, 0(t6)
    addi t6, s10, 8
    slli t2, t3, 2
    add t6, t6, t2
    lwu a4, 0(t6)
    lwu a5, 32(s10)
    li a6, 1
    call pm_tui_put_cell
    ld t4, 8(sp)
    addi t4, t4, 1
    ld t5, 16(sp)
    mv a0, s1
    mv a1, t4
    mv a2, t5
    li a3, 0x5d
    lwu a4, 36(s10)
    lwu a5, 32(s10)
    li a6, 0
    call pm_tui_put_cell
    ld t0, 0(sp)
    addi t0, t0, 1
    sd t0, 0(sp)
    j Ltsg_loop
Ltsg_done:
    tail pm_ep_28

.globl pm_tui_diff_and_emit
.p2align 2
pm_tui_diff_and_emit:
    mv t0, ra
    call l_tpro
    addi s2, s1, OFF_SCR_OUTBUF
    lwu t0, OFF_SCR_COLS(s1)
    lwu t1, OFF_SCR_ROWS(s1)
    mul s4, t0, t1
    call pm_cntvct
    sd a0, 40(sp)
    ld a0, OFF_SCR_FRONT(s1)
    ld a1, OFF_SCR_BACK(s1)
    mv a2, s4
    ld a3, OFF_SCR_DIRTY(s1)
    mv a4, s4
    call pm_neon_cell_diff
    mv s3, a0
    call pm_cntvct
    ld t0, 40(sp)
    sub a0, a0, t0
    sd a0, OFF_SCR_DTICKS(s1)
    sd s3, OFF_SCR_DCELLS(s1)
    mv a0, s2
    call pm_buf_clear
    bnez s3, Ltde_emit
    lbu t0, OFF_SCR_FIRST(s1)
    bnez t0, Ltde_emit
    sd zero, OFF_SCR_ETICKS(s1)
    sd zero, OFF_SCR_DCELLS(s1)
    ld t0, OFF_SCR_FRAMES(s1)
    addi t0, t0, 1
    sd t0, OFF_SCR_FRAMES(s1)
    tail pm_ep_28_0
Ltde_emit:
    call pm_cntvct
    sd a0, 40(sp)
    lbu t0, OFF_SCR_FIRST(s1)
    sb zero, OFF_SCR_FIRST(s1)
    li a2, 8
    beqz t0, Ltde_hdr
    li a2, 11
Ltde_hdr:
    mv a0, s2
    addi a1, s10, 94
    call pm_buf_append
    li s5, 0xfeffffff
    mv s6, s5
    li s7, -1
    li s8, -1
    li s9, 0xffff
    li s4, 0
Ltde_loop:
    bgeu s4, s3, Ltde_fin
    ld t0, OFF_SCR_DIRTY(s1)
    slli t1, s4, 2
    add t0, t0, t1
    lwu t2, 0(t0)
    lwu t3, OFF_SCR_COLS(s1)
    divu t4, t2, t3
    remu t5, t2, t3
    slli t2, t2, 4
    ld t0, OFF_SCR_BACK(s1)
    add t0, t0, t2
    ld a0, 0(t0)
    ld a1, 8(t0)
    ld t1, OFF_SCR_FRONT(s1)
    add t1, t1, t2
    sd a0, 0(t1)
    sd a1, 8(t1)
    sd a0, 0(sp)
    sd a1, 8(sp)
    bne t4, s8, Ltde_move
    beq t5, s7, Ltde_attr
Ltde_move:
    mv s8, t4
    mv s7, t5
    li t0, 0x1b
    sb t0, 16(sp)
    li t0, 0x5b
    sb t0, 17(sp)
    addi a0, sp, 18
    addi a1, s8, 1
    call pm_u32_to_ascii_asm
    addi t0, sp, 18
    add t0, t0, a0
    li t1, 0x3b
    sb t1, 0(t0)
    addi t0, t0, 1
    sd t0, 32(sp)
    mv a0, t0
    addi a1, s7, 1
    call pm_u32_to_ascii_asm
    ld t0, 32(sp)
    add t0, t0, a0
    li t1, 0x48
    sb t1, 0(t0)
    addi t0, t0, 1
    mv a0, s2
    addi a1, sp, 16
    sub a2, t0, a1
    call pm_buf_append
Ltde_attr:
    lhu t0, OFF_CELL_ATTRS(sp)
    beq t0, s9, Ltde_fg
    mv s9, t0
    addi a1, sp, 16
    li t1, 0x1b
    sb t1, 0(a1)
    li t1, 0x5b
    sb t1, 1(a1)
    li t1, 0x30
    sb t1, 2(a1)
    addi a1, a1, 3
    addi t2, s10, 71
    li t3, 0
Ltde_aloop:
    srl t4, s9, t3
    andi t4, t4, 1
    beqz t4, Ltde_anx
    li t5, 0x3b
    sb t5, 0(a1)
    add t5, t2, t3
    lbu t5, 0(t5)
    sb t5, 1(a1)
    addi a1, a1, 2
Ltde_anx:
    addi t3, t3, 1
    li t4, 5
    bltu t3, t4, Ltde_aloop
    li t1, 0x6d
    sb t1, 0(a1)
    addi a1, a1, 1
    mv a0, s2
    addi t0, sp, 16
    sub a2, a1, t0
    mv a1, t0
    call pm_buf_append
    li s5, 0xfeffffff
    mv s6, s5
Ltde_fg:
    lwu a2, OFF_CELL_FG(sp)
    beq a2, s5, Ltde_bg
    mv s5, a2
    mv a0, s2
    li a1, 0
    call l_emit_rgb
Ltde_bg:
    lwu a2, OFF_CELL_BG(sp)
    beq a2, s6, Ltde_ch
    mv s6, a2
    mv a0, s2
    li a1, 1
    call l_emit_rgb
Ltde_ch:
    lwu a0, OFF_CELL_CH(sp)
    bnez a0, Ltde_enc
    li a0, 0x20
Ltde_enc:
    addi a1, sp, 16
    call pm_utf8_encode
    mv a2, a0
    mv a0, s2
    addi a1, sp, 16
    call pm_buf_append
    addi s7, s7, 1
    addi s4, s4, 1
    j Ltde_loop
Ltde_fin:
    mv a0, s2
    addi a1, s10, 105
    li a2, 12
    call pm_buf_append
    call pm_cntvct
    ld t0, 40(sp)
    sub a0, a0, t0
    sd a0, OFF_SCR_ETICKS(s1)
    ld a0, OFF_BUF_LEN(s2)
    sd a0, OFF_SCR_BYTES(s1)
    ld t0, OFF_SCR_FRAMES(s1)
    addi t0, t0, 1
    sd t0, OFF_SCR_FRAMES(s1)
    tail pm_ep_28

.section .rodata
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

.section .note.GNU-stack,"",@progbits

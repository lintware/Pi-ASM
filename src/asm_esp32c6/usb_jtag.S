.equ USB_JTAG_BASE,       0x6000F000
.equ USB_EP1_REG,         0x00
.equ USB_EP1_CONF_REG,    0x04
.equ USB_WR_DONE,         0x01
.equ USB_IN_FREE,         0x02
.equ USB_OUT_AVAIL,       0x04

.section .text, "ax", @progbits

.globl usb_putc
.p2align 2
usb_putc:
    li t0, USB_JTAG_BASE
    li t1, 800000
Lputc_wait:
    lw t2, USB_EP1_CONF_REG(t0)
    andi t2, t2, USB_IN_FREE
    bnez t2, Lputc_write
    addi t1, t1, -1
    bnez t1, Lputc_wait
    ret
Lputc_write:
    andi t3, a0, 0xFF
    sw t3, USB_EP1_REG(t0)
    la t4, g_usb_tx_pending
    li t5, 1
    sw t5, 0(t4)
    li t6, 10
    bne t3, t6, Lputc_done
    sw t5, USB_EP1_CONF_REG(t0)
    sw zero, 0(t4)
Lputc_done:
    ret

.globl usb_flush
.p2align 2
usb_flush:
    la t4, g_usb_tx_pending
    lw t5, 0(t4)
    beqz t5, Lflush_ret
    li t0, USB_JTAG_BASE
    li t1, USB_WR_DONE
    sw t1, USB_EP1_CONF_REG(t0)
    sw zero, 0(t4)
Lflush_ret:
    ret

.globl usb_puts
.p2align 2
usb_puts:
    addi sp, sp, -16
    sw ra, 12(sp)
    sw s0, 8(sp)
    mv s0, a0
Lputs_loop:
    lbu a0, 0(s0)
    beqz a0, Lputs_end
    call usb_putc
    addi s0, s0, 1
    j Lputs_loop
Lputs_end:
    call usb_flush
    lw s0, 8(sp)
    lw ra, 12(sp)
    addi sp, sp, 16
    ret

.globl usb_putn
.p2align 2
usb_putn:
    addi sp, sp, -16
    sw ra, 12(sp)
    sw s0, 8(sp)
    sw s1, 4(sp)
    mv s0, a0
    mv s1, a1
Lputn_loop:
    beqz s1, Lputn_end
    lbu a0, 0(s0)
    call usb_putc
    addi s0, s0, 1
    addi s1, s1, -1
    j Lputn_loop
Lputn_end:
    call usb_flush
    lw s1, 4(sp)
    lw s0, 8(sp)
    lw ra, 12(sp)
    addi sp, sp, 16
    ret

.globl usb_put_u32
.p2align 2
usb_put_u32:
    addi sp, sp, -32
    sw ra, 28(sp)
    mv t0, a0
    addi t1, sp, 16
    mv t2, t1
    li t3, 10
    bnez t0, Lpu32_div
    li t4, 0x30
    addi t1, t1, -1
    sb t4, 0(t1)
    j Lpu32_emit
Lpu32_div:
    beqz t0, Lpu32_emit
    remu t4, t0, t3
    divu t0, t0, t3
    addi t4, t4, 0x30
    addi t1, t1, -1
    sb t4, 0(t1)
    j Lpu32_div
Lpu32_emit:
    mv a0, t1
    sub a1, t2, t1
    call usb_putn
    lw ra, 28(sp)
    addi sp, sp, 32
    ret

.globl usb_put_hex_byte
.p2align 2
usb_put_hex_byte:
    addi sp, sp, -16
    sw ra, 12(sp)
    sw s0, 8(sp)
    mv s0, a0
    srli a0, s0, 4
    andi a0, a0, 0xF
    call Lhex_nibble
    call usb_putc
    andi a0, s0, 0xF
    call Lhex_nibble
    call usb_putc
    lw s0, 8(sp)
    lw ra, 12(sp)
    addi sp, sp, 16
    ret

Lhex_nibble:
    li t0, 10
    bltu a0, t0, Lhex_dig
    addi a0, a0, 87
    ret
Lhex_dig:
    addi a0, a0, 48
    ret

.globl usb_put_hex32
.p2align 2
usb_put_hex32:
    addi sp, sp, -16
    sw ra, 12(sp)
    sw s0, 8(sp)
    sw s1, 4(sp)
    mv s0, a0
    li s1, 28
Lph32_loop:
    srl a0, s0, s1
    andi a0, a0, 0xF
    call Lhex_nibble
    call usb_putc
    addi s1, s1, -4
    bgez s1, Lph32_loop
    call usb_flush
    lw s1, 4(sp)
    lw s0, 8(sp)
    lw ra, 12(sp)
    addi sp, sp, 16
    ret

.globl usb_put_hex64
.p2align 2
usb_put_hex64:
    addi sp, sp, -16
    sw ra, 12(sp)
    sw s0, 8(sp)
    mv s0, a0
    mv a0, a1
    call usb_put_hex32
    mv a0, s0
    call usb_put_hex32
    lw s0, 8(sp)
    lw ra, 12(sp)
    addi sp, sp, 16
    ret

.globl usb_put_hex_bytes
.p2align 2
usb_put_hex_bytes:
    addi sp, sp, -16
    sw ra, 12(sp)
    sw s0, 8(sp)
    sw s1, 4(sp)
    mv s0, a0
    mv s1, a1
Lphb_loop:
    beqz s1, Lphb_done
    lbu a0, 0(s0)
    call usb_put_hex_byte
    addi s0, s0, 1
    addi s1, s1, -1
    j Lphb_loop
Lphb_done:
    call usb_flush
    lw s1, 4(sp)
    lw s0, 8(sp)
    lw ra, 12(sp)
    addi sp, sp, 16
    ret

.globl usb_getc_nb
.p2align 2
usb_getc_nb:
    li t0, USB_JTAG_BASE
    lw t1, USB_EP1_CONF_REG(t0)
    andi t1, t1, USB_OUT_AVAIL
    beqz t1, Lgetc_none
    lw a0, USB_EP1_REG(t0)
    andi a0, a0, 0xFF
    ret
Lgetc_none:
    li a0, -1
    ret

.globl usb_getc
.p2align 2
usb_getc:
    addi sp, sp, -16
    sw ra, 12(sp)
Lgetc_spin:
    call usb_getc_nb
    bltz a0, Lgetc_spin
    lw ra, 12(sp)
    addi sp, sp, 16
    ret

.globl usb_readline
.p2align 2
usb_readline:
    addi sp, sp, -32
    sw ra, 28(sp)
    sw s0, 24(sp)
    sw s1, 20(sp)
    sw s2, 16(sp)
    mv s0, a0
    addi s1, a1, -1
    li s2, 0
Lrl_loop:
    call usb_getc
    li t0, 10
    bne a0, t0, Lrl_not_lf
    la t1, g_usb_last_cr
    lw t2, 0(t1)
    sw zero, 0(t1)
    bnez t2, Lrl_loop
    j Lrl_done
Lrl_not_lf:
    la t1, g_usb_last_cr
    sw zero, 0(t1)
    li t0, 13
    bne a0, t0, Lrl_not_cr
    li t2, 1
    sw t2, 0(t1)
    j Lrl_done
Lrl_not_cr:
    li t0, 8
    beq a0, t0, Lrl_bs
    li t0, 127
    beq a0, t0, Lrl_bs
    li t0, 32
    bltu a0, t0, Lrl_loop
    bgeu s2, s1, Lrl_loop
    add t0, s0, s2
    sb a0, 0(t0)
    addi s2, s2, 1
    j Lrl_loop
Lrl_bs:
    beqz s2, Lrl_loop
    addi s2, s2, -1
    j Lrl_loop
Lrl_done:
    add t0, s0, s2
    sb zero, 0(t0)
    mv a0, s2
    lw s2, 16(sp)
    lw s1, 20(sp)
    lw s0, 24(sp)
    lw ra, 28(sp)
    addi sp, sp, 32
    ret

.section .bss
.p2align 2
g_usb_tx_pending:
    .space 4
g_usb_last_cr:
    .space 4

.option arch, +zicsr

.equ TIMG0_BASE,          0x60008000
.equ TIMG1_BASE,          0x60009000
.equ TIMG_WDTCONFIG0,     0x48
.equ TIMG_WDTWPROTECT,    0x64
.equ TIMG_WDT_CONF_UPD,   0x00400000
.equ LP_WDT_BASE,         0x600B1C00
.equ LP_WDT_CONFIG0,      0x00
.equ LP_WDT_WPROTECT,     0x18
.equ LP_WDT_SWD_CONFIG,   0x1C
.equ LP_WDT_SWD_WPROTECT, 0x20
.equ LP_WDT_SWD_OFF_BITS, 0x40040000
.equ WDT_WKEY,            0x50D83AA1

.equ SYSTIMER_BASE,       0x6000A000
.equ SYSTIMER_CONF,       0x00
.equ SYSTIMER_UNIT0_OP,   0x04
.equ SYSTIMER_UNIT0_LO,   0x44
.equ SYSTIMER_BIT30,      0x40000000
.equ SYSTIMER_BIT29,      0x20000000

.equ PCR_BASE,            0x60096000
.equ PCR_SYSCLK_CONF,     0x110
.equ PCR_CPU_FREQ_CONF,   0x118
.equ PCR_AHB_FREQ_CONF,   0x11C

.equ EFUSE_BASE,          0x600B0800
.equ EFUSE_MAC0,          0x44
.equ EFUSE_MAC1,          0x48
.equ EFUSE_SYS3,          0x50

.section .text.boot, "ax", @progbits
.globl _start
.p2align 2
_start:
    csrw mstatus, zero
    csrw mie, zero
    la sp, _stack_top

    la t0, _trap_handler
    csrw mtvec, t0

    li t1, 1
    .option norvc
    csrw 0x7e0, t1
    csrw 0x7e1, t1
    csrw 0x7e2, zero
    .option rvc

    li t0, TIMG0_BASE
    li t1, WDT_WKEY
    li t2, TIMG_WDT_CONF_UPD
    sw t1, TIMG_WDTWPROTECT(t0)
    sw t2, TIMG_WDTCONFIG0(t0)
    sw zero, TIMG_WDTWPROTECT(t0)

    li t0, TIMG1_BASE
    sw t1, TIMG_WDTWPROTECT(t0)
    sw t2, TIMG_WDTCONFIG0(t0)
    sw zero, TIMG_WDTWPROTECT(t0)

    li t0, LP_WDT_BASE
    sw t1, LP_WDT_WPROTECT(t0)
    sw zero, LP_WDT_CONFIG0(t0)
    sw zero, LP_WDT_WPROTECT(t0)

    sw t1, LP_WDT_SWD_WPROTECT(t0)
    lw t2, LP_WDT_SWD_CONFIG(t0)
    li t3, LP_WDT_SWD_OFF_BITS
    or t2, t2, t3
    sw t2, LP_WDT_SWD_CONFIG(t0)
    sw zero, LP_WDT_SWD_WPROTECT(t0)

    la t0, _bss_start
    la t1, _bss_end
Lbss_zero:
    bgeu t0, t1, Lbss_done
    sw zero, 0(t0)
    addi t0, t0, 4
    j Lbss_zero
Lbss_done:

    call pm_cycle_init
    call pm_rdcycle
    mv s10, a0

    li t0, PCR_BASE
    lw t1, PCR_SYSCLK_CONF(t0)
    lw t2, PCR_CPU_FREQ_CONF(t0)
    la t3, g_boot_pcr_sysclk
    sw t1, 0(t3)
    la t3, g_boot_pcr_cpufreq
    sw t2, 0(t3)

    li t4, 0x00030000
    and t5, t1, t4
    srli t5, t5, 16
    li t6, 1
    bne t5, t6, Lclk_done

    lw t3, PCR_AHB_FREQ_CONF(t0)
    li t4, ~0x0000FF00
    and t3, t3, t4
    li t4, 0x00000300
    or t3, t3, t4
    sw t3, PCR_AHB_FREQ_CONF(t0)
    li t4, ~0x0001FF00
    and t2, t2, t4
    sw t2, PCR_CPU_FREQ_CONF(t0)

Lclk_done:
    call pm_core_init
    call pm_rdcycle
    la t2, g_cycle_mode
    lw t2, 0(t2)
    beqz t2, Lboot_cyc_raw
    sub a0, a0, s10
Lboot_cyc_raw:
    la t1, g_boot_cycles
    sw a0, 0(t1)

    call pm_calibrate_cpu_mhz
    call pm_repl_main

Lhalt:
    wfi
    j Lhalt

.section .text, "ax", @progbits
.globl _trap_handler
.p2align 8
_trap_handler:
    addi sp, sp, -16
    sw t0, 0(sp)
    sw t1, 4(sp)
    la t0, g_probe_active
    lw t1, 0(t0)
    beqz t1, Ltrap_hang
    la t0, g_probe_fault
    li t1, 1
    sw t1, 0(t0)
    csrr t0, mepc
    addi t0, t0, 4
    csrw mepc, t0
    lw t0, 0(sp)
    lw t1, 4(sp)
    addi sp, sp, 16
    mret
Ltrap_hang:
    j Ltrap_hang

.globl pm_cycle_init
.p2align 2
pm_cycle_init:
    la t0, g_probe_active
    li t1, 1
    sw t1, 0(t0)
    la t2, g_probe_fault
    sw zero, 0(t2)

    .option norvc
    csrw 0x320, zero
    .option rvc

    sw zero, 0(t2)
    .option norvc
    csrr t3, mcycle
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    csrr t4, mcycle
    .option rvc

    sw zero, 0(t0)
    lw t5, 0(t2)
    bnez t5, Lcyc_use_mpccr
    beq t3, t4, Lcyc_use_mpccr

    la t0, g_cycle_mode
    li t1, 1
    sw t1, 0(t0)
    ret

Lcyc_use_mpccr:
    la t0, g_cycle_mode
    sw zero, 0(t0)
    ret

.globl pm_rdcycle
.p2align 2
pm_rdcycle:
    la t0, g_cycle_mode
    lw t1, 0(t0)
    beqz t1, Lrd_mpccr
    .option norvc
    csrr a0, mcycle
    .option rvc
    ret
Lrd_mpccr:
    .option norvc
    csrr a0, 0x7e2
    .option rvc
    ret

.globl pm_systimer_lo
.p2align 2
pm_systimer_lo:
    li t0, SYSTIMER_BASE
    li t1, SYSTIMER_BIT30
    sw t1, SYSTIMER_UNIT0_OP(t0)
    li t2, SYSTIMER_BIT29
    li t3, 10000
Lsyst_wait:
    lw t4, SYSTIMER_UNIT0_OP(t0)
    and t4, t4, t2
    bnez t4, Lsyst_ok
    addi t3, t3, -1
    bnez t3, Lsyst_wait
Lsyst_ok:
    lw a0, SYSTIMER_UNIT0_LO(t0)
    ret

.globl pm_calibrate_cpu_mhz
.p2align 2
pm_calibrate_cpu_mhz:
    addi sp, sp, -32
    sw ra, 28(sp)
    sw s0, 24(sp)
    sw s1, 20(sp)
    sw s2, 16(sp)

    li t0, SYSTIMER_BASE
    lw t1, SYSTIMER_CONF(t0)
    li t2, SYSTIMER_BIT30
    or t1, t1, t2
    sw t1, SYSTIMER_CONF(t0)

    call pm_systimer_lo
    mv s0, a0
    call pm_rdcycle
    mv s1, a0
    li s2, 2000000
Lcal_wait:
    call pm_systimer_lo
    sub t0, a0, s0
    li t1, 16000
    bgeu t0, t1, Lcal_done
    addi s2, s2, -1
    bnez s2, Lcal_wait
    li a0, 160
    j Lcal_store
Lcal_done:
    call pm_rdcycle
    sub t0, a0, s1
    addi t0, t0, 500
    li t1, 1000
    divu a0, t0, t1
    bnez a0, Lcal_store
    li a0, 40
Lcal_store:
    la t0, g_cpu_mhz
    sw a0, 0(t0)
    lw s2, 16(sp)
    lw s1, 20(sp)
    lw s0, 24(sp)
    lw ra, 28(sp)
    addi sp, sp, 32
    ret

.globl pm_read_efuse_mac
.p2align 2
pm_read_efuse_mac:
    li t0, EFUSE_BASE
    lw t1, EFUSE_MAC0(t0)
    lw t2, EFUSE_MAC1(t0)
    srli t3, t2, 8
    sb t3, 0(a0)
    sb t2, 1(a0)
    srli t3, t1, 24
    sb t3, 2(a0)
    srli t3, t1, 16
    sb t3, 3(a0)
    srli t3, t1, 8
    sb t3, 4(a0)
    sb t1, 5(a0)
    ret

.globl pm_read_chip_rev
.p2align 2
pm_read_chip_rev:
    li t0, EFUSE_BASE
    lw t1, EFUSE_SYS3(t0)
    srli a0, t1, 22
    andi a0, a0, 3
    srli a1, t1, 18
    andi a1, a1, 15
    srli a2, t1, 24
    andi a2, a2, 7
    ret

.globl pm_read_csr_ids
.p2align 2
pm_read_csr_ids:
    la t0, g_probe_active
    li t1, 1
    sw t1, 0(t0)
    sw zero, 0(a0)
    sw zero, 4(a0)
    sw zero, 8(a0)
    sw zero, 12(a0)
    .option norvc
    csrr t2, misa
    sw t2, 0(a0)
    csrr t2, mvendorid
    sw t2, 4(a0)
    csrr t2, marchid
    sw t2, 8(a0)
    csrr t2, mimpid
    sw t2, 12(a0)
    .option rvc
    sw zero, 0(t0)
    ret

.section .bss
.p2align 2
.globl g_cycle_mode
g_cycle_mode:
    .space 4
.globl g_cpu_mhz
g_cpu_mhz:
    .space 4
.globl g_boot_cycles
g_boot_cycles:
    .space 4
.globl g_boot_pcr_sysclk
g_boot_pcr_sysclk:
    .space 4
.globl g_boot_pcr_cpufreq
g_boot_pcr_cpufreq:
    .space 4
g_probe_active:
    .space 4
g_probe_fault:
    .space 4

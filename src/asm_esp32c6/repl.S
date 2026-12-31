.section .text, "ax", @progbits

Lprint_banner:
    addi sp, sp, -320
    sw ra, 316(sp)
    la a0, Lban_line1
    call usb_puts
    li a0, 0
    li a1, 0
    mv a2, sp
    li a3, 288
    call tool_chip_info
    add t0, sp, a0
    sb zero, 0(t0)
    mv a0, sp
    call usb_puts
    li a0, 10
    call usb_putc

    la a0, Lban_boot1
    call usb_puts
    la t0, g_boot_cycles
    lw a0, 0(t0)
    call usb_put_u32
    la a0, Lban_boot2
    call usb_puts
    la t0, g_boot_cycles
    lw t1, 0(t0)
    li t2, 1000
    mul a0, t1, t2
    mulhu a1, t1, t2
    la t3, g_cpu_mhz
    lw a2, 0(t3)
    call pm_udiv64_32
    call usb_put_u32
    la a0, Lban_boot3
    call usb_puts
    la t0, g_boot_pcr_sysclk
    lw a0, 0(t0)
    call usb_put_hex32
    la a0, Lban_boot4
    call usb_puts
    la t0, g_boot_pcr_cpufreq
    lw a0, 0(t0)
    call usb_put_hex32
    li a0, 10
    call usb_putc
    la a0, Lban_hint
    call usb_puts
    lw ra, 316(sp)
    addi sp, sp, 320
    ret

Lcmd_help:
    addi sp, sp, -32
    sw ra, 28(sp)
    sw s0, 24(sp)
    la a0, Lhelp_txt
    call usb_puts
    la s0, g_tool_table
Lhlp_loop:
    lw t0, 8(s0)
    beqz t0, Lhlp_done
    la a0, Lhlp_sp
    call usb_puts
    lw a0, 8(s0)
    call usb_puts
    la a0, Lhlp_sep
    call usb_puts
    lw a0, 20(s0)
    call usb_puts
    li a0, 10
    call usb_putc
    addi s0, s0, 24
    j Lhlp_loop
Lhlp_done:
    lw s0, 24(sp)
    lw ra, 28(sp)
    addi sp, sp, 32
    ret

Lcmd_info:
    addi sp, sp, -320
    sw ra, 316(sp)
    li a0, 0
    li a1, 0
    mv a2, sp
    li a3, 288
    call tool_chip_info
    add t0, sp, a0
    sb zero, 0(t0)
    mv a0, sp
    call usb_puts
    li a0, 10
    call usb_putc
    li a0, 0
    li a1, 0
    mv a2, sp
    li a3, 288
    call tool_mem_stats
    add t0, sp, a0
    sb zero, 0(t0)
    mv a0, sp
    call usb_puts
    li a0, 10
    call usb_putc
    lw ra, 316(sp)
    addi sp, sp, 320
    ret

Lsplit_first_tok:
    mv t0, a0
    mv t1, a1
Lsk_lead:
    beqz t1, Lsk_done
    lbu t2, 0(t0)
    li t3, 32
    bne t2, t3, Lsk_tok
    addi t0, t0, 1
    addi t1, t1, -1
    j Lsk_lead
Lsk_tok:
    mv t4, t0
Lsk_scan:
    beqz t1, Lsk_end_tok
    lbu t2, 0(t0)
    li t3, 32
    beq t2, t3, Lsk_end_tok
    addi t0, t0, 1
    addi t1, t1, -1
    j Lsk_scan
Lsk_end_tok:
    mv a0, t4
    sub a1, t0, t4
Lsk_skip_sp:
    beqz t1, Lsk_ret
    lbu t2, 0(t0)
    li t3, 32
    bne t2, t3, Lsk_ret
    addi t0, t0, 1
    addi t1, t1, -1
    j Lsk_skip_sp
Lsk_done:
    mv a0, t0
    li a1, 0
Lsk_ret:
    mv a2, t0
    mv a3, t1
    ret

Lexec_named_tool:
    addi sp, sp, -320
    sw ra, 316(sp)
    sw s0, 312(sp)
    mv a4, sp
    li a5, 288
    call pm_tool_exec
    bltz a0, Lent_unk
    mv a0, sp
    call usb_puts
    li a0, 10
    call usb_putc
    li a0, 1
    j Lent_ret
Lent_unk:
    li a0, 0
Lent_ret:
    lw s0, 312(sp)
    lw ra, 316(sp)
    addi sp, sp, 320
    ret

Lrepl_dispatch_line:
    addi sp, sp, -64
    sw ra, 60(sp)
    sw s0, 56(sp)
    sw s1, 52(sp)
    sw s2, 48(sp)
    sw s3, 44(sp)
    mv s0, a0
    mv s1, a1

    beqz s1, Lrdl_done
    lbu t0, 0(s0)
    li t1, 0x7b
    bne t0, t1, Lrdl_not_json
    mv a0, s0
    mv a1, s1
    call pm_agent_exec_json
    j Lrdl_done

Lrdl_not_json:
    li t0, 5
    bltu s1, t0, Lrdl_not_sse
    mv a0, s0
    la a1, Lcmd_sse_data
    li a2, 5
    call pm_memcmp
    bnez a0, Lrdl_not_sse
    mv a0, s0
    mv a1, s1
    mv a2, sp
    call pm_sse_parse_line
    li t0, 1
    bne a0, t0, Lrdl_sse_other
    lw a0, 4(sp)
    lw a1, 8(sp)
    call pm_agent_exec_json
    j Lrdl_done
Lrdl_sse_other:
    la a0, Lsse_ack
    call usb_puts
    j Lrdl_done

Lrdl_not_sse:
    mv a0, s0
    mv a1, s1
    call Lsplit_first_tok
    mv s0, a0
    mv s1, a1
    mv s2, a2
    mv s3, a3
    beqz s1, Lrdl_done

    li t0, 5
    bne s1, t0, Lrdl_chk_info
    mv a0, s0
    la a1, Lcmd_s_help
    li a2, 5
    call pm_memcmp
    bnez a0, Lrdl_chk_info
    call Lcmd_help
    j Lrdl_done

Lrdl_chk_info:
    li t0, 5
    bne s1, t0, Lrdl_chk_test
    mv a0, s0
    la a1, Lcmd_s_info
    li a2, 5
    call pm_memcmp
    bnez a0, Lrdl_chk_test
    call Lcmd_info
    j Lrdl_done

Lrdl_chk_test:
    li t0, 5
    bne s1, t0, Lrdl_chk_bench
    mv a0, s0
    la a1, Lcmd_s_test
    li a2, 5
    call pm_memcmp
    bnez a0, Lrdl_chk_bench
    call pm_run_tests
    j Lrdl_done

Lrdl_chk_bench:
    li t0, 6
    bne s1, t0, Lrdl_chk_demo
    mv a0, s0
    la a1, Lcmd_s_bench
    li a2, 6
    call pm_memcmp
    bnez a0, Lrdl_chk_demo
    call pm_run_bench
    j Lrdl_done

Lrdl_chk_demo:
    li t0, 5
    bne s1, t0, Lrdl_chk_tool
    mv a0, s0
    la a1, Lcmd_s_demo
    li a2, 5
    call pm_memcmp
    bnez a0, Lrdl_chk_tool
    call pm_agent_run_demo
    j Lrdl_done

Lrdl_chk_tool:
    li t0, 5
    bne s1, t0, Lrdl_try_bare
    mv a0, s0
    la a1, Lcmd_s_tool
    li a2, 5
    call pm_memcmp
    bnez a0, Lrdl_try_bare
    mv a0, s2
    mv a1, s3
    call Lsplit_first_tok
    beqz a1, Lrdl_unk
    call Lexec_named_tool
    bnez a0, Lrdl_done
    j Lrdl_unk

Lrdl_try_bare:
    mv a0, s0
    mv a1, s1
    mv a2, s2
    mv a3, s3
    call Lexec_named_tool
    bnez a0, Lrdl_done

Lrdl_unk:
    la a0, Lstr_unknown
    call usb_puts

Lrdl_done:
    lw s3, 44(sp)
    lw s2, 48(sp)
    lw s1, 52(sp)
    lw s0, 56(sp)
    lw ra, 60(sp)
    addi sp, sp, 64
    ret

.globl pm_repl_main
.p2align 2
pm_repl_main:
    addi sp, sp, -528
    sw ra, 524(sp)
    call Lprint_banner

Lrepl_loop:
    la a0, Lprompt
    call usb_puts
    mv a0, sp
    li a1, 512
    call usb_readline
    beqz a0, Lrepl_loop
    mv a1, a0
    mv a0, sp
    call Lrepl_dispatch_line
    j Lrepl_loop

.section .rodata
Lban_line1:
    .asciz "\n=== Pi-ASM Bare-Metal RV32IMAC Core (ESP32-C6) ===\n"
Lban_boot1:
    .asciz "cold_boot="
Lban_boot2:
    .asciz " cyc ("
Lban_boot3:
    .asciz " ns) pcr_sysclk=0x"
Lban_boot4:
    .asciz " pcr_cpufreq=0x"
Lban_hint:
    .asciz "commands: /help /info /test /bench /demo /tool <name> [arg] | JSON | SSE\n"
Lprompt:
    .asciz "pi-asm> "
Lhelp_txt:
    .asciz "REPL commands:\n  /help              Show commands and registered tools\n  /info              Show live silicon info, CSRs, MAC, arena, ring\n  /test              Run 11-test self-test suite on silicon\n  /bench             Run real-silicon RV32 cycle benchmarks\n  /demo              Run 4-turn streaming SSE->Ring->JSON->Tool agent demo\n  /tool <name> [arg] Execute a hardware-aware tool\n  {...} / data: ...  Dispatch raw JSON tool call or SSE data line\nRegistered tools:\n"
Lhlp_sp:
    .asciz "  "
Lhlp_sep:
    .asciz " - "
Lcmd_sse_data:
    .ascii "data:"
Lsse_ack:
    .asciz "sse: [DONE]\n"
Lcmd_s_help:
    .ascii "/help"
Lcmd_s_info:
    .ascii "/info"
Lcmd_s_test:
    .ascii "/test"
Lcmd_s_bench:
    .ascii "/bench"
Lcmd_s_demo:
    .ascii "/demo"
Lcmd_s_tool:
    .ascii "/tool"
Lstr_unknown:
    .asciz "unknown command (try /help)\n"

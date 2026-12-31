.section .text, "ax", @progbits

.globl pm_tool_dispatch
.p2align 2
pm_tool_dispatch:
    addi sp, sp, -32
    sw ra, 28(sp)
    sw s0, 24(sp)
    sw s1, 20(sp)
    sw s2, 16(sp)
    sw s3, 12(sp)
    sw s4, 8(sp)
    mv s0, a0
    mv s1, a1
    call pm_fnv1a64
    mv s2, a0
    mv s3, a1
    la s4, g_tool_table
Ldisp_loop:
    lw t0, 8(s4)
    beqz t0, Ldisp_miss
    lw t1, 0(s4)
    bne t1, s2, Ldisp_next
    lw t2, 4(s4)
    bne t2, s3, Ldisp_next
    lw t3, 12(s4)
    bne t3, s1, Ldisp_next
    mv a0, t0
    mv a1, s0
    mv a2, s1
    call pm_memcmp
    bnez a0, Ldisp_next
    mv a0, s4
    j Ldisp_ret
Ldisp_next:
    addi s4, s4, 24
    j Ldisp_loop
Ldisp_miss:
    li a0, 0
Ldisp_ret:
    lw s4, 8(sp)
    lw s3, 12(sp)
    lw s2, 16(sp)
    lw s1, 20(sp)
    lw s0, 24(sp)
    lw ra, 28(sp)
    addi sp, sp, 32
    ret

.globl pm_tool_exec
.p2align 2
pm_tool_exec:
    addi sp, sp, -32
    sw ra, 28(sp)
    sw s0, 24(sp)
    sw s1, 20(sp)
    sw s2, 16(sp)
    sw s3, 12(sp)
    mv s0, a2
    mv s1, a3
    mv s2, a4
    mv s3, a5
    call pm_tool_dispatch
    beqz a0, Ltexec_miss
    lw t0, 16(a0)
    mv a0, s0
    mv a1, s1
    mv a2, s2
    mv a3, s3
    jalr ra, t0, 0
    bgeu a0, s3, Ltexec_ret
    add t1, s2, a0
    sb zero, 0(t1)
    j Ltexec_ret
Ltexec_miss:
    li a0, -1
Ltexec_ret:
    lw s3, 12(sp)
    lw s2, 16(sp)
    lw s1, 20(sp)
    lw s0, 24(sp)
    lw ra, 28(sp)
    addi sp, sp, 32
    ret

Lextract_payload:
    addi sp, sp, -48
    sw ra, 44(sp)
    sw s0, 40(sp)
    sw s1, 36(sp)
    sw s2, 32(sp)
    sw s3, 28(sp)
    mv s0, a0
    mv s1, a1
    mv s2, a2
    mv s3, a3
    beqz s1, Lexp_raw
    lbu t0, 0(s0)
    li t1, 0x7b
    bne t0, t1, Lexp_raw
    mv a0, s0
    mv a1, s1
    la a2, Lstr_key_data
    addi a3, sp, 0
    addi a4, sp, 4
    call pm_json_find_field
    bnez a0, Lexp_unesc
    mv a0, s0
    mv a1, s1
    la a2, Lstr_key_text
    addi a3, sp, 0
    addi a4, sp, 4
    call pm_json_find_field
    beqz a0, Lexp_raw
Lexp_unesc:
    mv a0, s2
    mv a1, s3
    lw a2, 0(sp)
    lw a3, 4(sp)
    call pm_json_unescape
    mv a1, a0
    mv a0, s2
    j Lexp_ret
Lexp_raw:
    mv a0, s0
    mv a1, s1
Lexp_ret:
    lw s3, 28(sp)
    lw s2, 32(sp)
    lw s1, 36(sp)
    lw s0, 40(sp)
    lw ra, 44(sp)
    addi sp, sp, 48
    ret

.globl tool_chip_info
.p2align 2
tool_chip_info:
    addi sp, sp, -96
    sw ra, 92(sp)
    sw s0, 88(sp)
    sw s1, 84(sp)
    sw s2, 80(sp)
    sw s3, 76(sp)
    sw s4, 72(sp)
    sw s5, 68(sp)
    mv s0, a2
    mv s1, a3
    li s2, 0

    addi a0, sp, 0
    call pm_read_efuse_mac
    call pm_read_chip_rev
    mv s3, a0
    mv s4, a1
    mv s5, a2
    addi a0, sp, 16
    call pm_read_csr_ids

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lci_hdr
    call pm_buf_str
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    mv a3, s3
    call pm_buf_u32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    li a3, 0x2e
    call pm_buf_char
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    mv a3, s4
    call pm_buf_u32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lci_pkg
    call pm_buf_str
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    mv a3, s5
    call pm_buf_u32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lci_mac
    call pm_buf_str
    mv s2, a0

    li s3, 0
Lci_mac_loop:
    beqz s3, Lci_mac_nocolon
    mv a0, s0
    mv a1, s2
    mv a2, s1
    li a3, 0x3a
    call pm_buf_char
    mv s2, a0
Lci_mac_nocolon:
    add t0, sp, s3
    lbu a3, 0(t0)
    mv a0, s0
    mv a1, s2
    mv a2, s1
    call pm_buf_hex_byte
    mv s2, a0
    addi s3, s3, 1
    li t0, 6
    bltu s3, t0, Lci_mac_loop

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lci_cpu
    call pm_buf_str
    mv s2, a0

    la t0, g_cpu_mhz
    lw a3, 0(t0)
    mv a0, s0
    mv a1, s2
    mv a2, s1
    call pm_buf_u32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lci_csr
    call pm_buf_str
    mv s2, a0

    la t0, g_cycle_mode
    lw t1, 0(t0)
    beqz t1, Lci_csr_mpccr
    la a3, Lstr_csr_mcycle
    j Lci_csr_put
Lci_csr_mpccr:
    la a3, Lstr_csr_mpccr
Lci_csr_put:
    mv a0, s0
    mv a1, s2
    mv a2, s1
    call pm_buf_str
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lci_misa
    call pm_buf_str
    mv s2, a0

    lw a3, 16(sp)
    mv a0, s0
    mv a1, s2
    mv a2, s1
    call pm_buf_hex32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lci_img
    call pm_buf_str
    mv s2, a0

    la t0, _img_end
    la t1, _text_start
    sub a3, t0, t1
    mv a0, s0
    mv a1, s2
    mv a2, s1
    call pm_buf_u32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lci_cyc
    call pm_buf_str
    mv s2, a0

    call pm_rdcycle
    mv a3, a0
    mv a0, s0
    mv a1, s2
    mv a2, s1
    call pm_buf_u32

    lw s5, 68(sp)
    lw s4, 72(sp)
    lw s3, 76(sp)
    lw s2, 80(sp)
    lw s1, 84(sp)
    lw s0, 88(sp)
    lw ra, 92(sp)
    addi sp, sp, 96
    ret

.globl tool_mem_stats
.p2align 2
tool_mem_stats:
    addi sp, sp, -48
    sw ra, 44(sp)
    sw s0, 40(sp)
    sw s1, 36(sp)
    sw s2, 32(sp)
    sw s3, 28(sp)
    mv s0, a2
    mv s1, a3
    li s2, 0
    la s3, g_arena

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lms_base
    call pm_buf_str
    mv s2, a0

    lw a3, 0(s3)
    mv a0, s0
    mv a1, s2
    mv a2, s1
    call pm_buf_hex32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lms_used
    call pm_buf_str
    mv s2, a0

    lw a3, 4(s3)
    mv a0, s0
    mv a1, s2
    mv a2, s1
    call pm_buf_u32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lms_peak
    call pm_buf_str
    mv s2, a0

    lw a3, 12(s3)
    mv a0, s0
    mv a1, s2
    mv a2, s1
    call pm_buf_u32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lms_cap
    call pm_buf_str
    mv s2, a0

    lw a3, 8(s3)
    mv a0, s0
    mv a1, s2
    mv a2, s1
    call pm_buf_u32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lms_free
    call pm_buf_str
    mv s2, a0

    lw t0, 8(s3)
    lw t1, 4(s3)
    sub a3, t0, t1
    mv a0, s0
    mv a1, s2
    mv a2, s1
    call pm_buf_u32
    mv s2, a0

    la s3, g_agent_ring
    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lms_ring
    call pm_buf_str
    mv s2, a0

    lw a3, 16(s3)
    mv a0, s0
    mv a1, s2
    mv a2, s1
    call pm_buf_u32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    li a3, 0x2f
    call pm_buf_char
    mv s2, a0

    lw a3, 20(s3)
    mv a0, s0
    mv a1, s2
    mv a2, s1
    call pm_buf_u32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lms_sp
    call pm_buf_str
    mv s2, a0

    mv a3, sp
    mv a0, s0
    mv a1, s2
    mv a2, s1
    call pm_buf_hex32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lms_stk
    call pm_buf_str
    mv s2, a0

    la t0, _stack_top
    sub a3, t0, sp
    mv a0, s0
    mv a1, s2
    mv a2, s1
    call pm_buf_u32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    li a3, 0x42
    call pm_buf_char

    lw s3, 28(sp)
    lw s2, 32(sp)
    lw s1, 36(sp)
    lw s0, 40(sp)
    lw ra, 44(sp)
    addi sp, sp, 48
    ret

.globl tool_sha256
.p2align 2
tool_sha256:
    addi sp, sp, -320
    sw ra, 316(sp)
    sw s0, 312(sp)
    sw s1, 308(sp)
    sw s2, 304(sp)
    sw s3, 300(sp)
    sw s4, 296(sp)
    sw s5, 292(sp)
    mv s0, a2
    mv s1, a3

    addi a2, sp, 32
    li a3, 256
    call Lextract_payload
    mv s3, a0
    mv s4, a1

    call pm_rdcycle
    mv s5, a0
    mv a0, s3
    mv a1, s4
    mv a2, sp
    call pm_sha256
    call pm_rdcycle
    sub s5, a0, s5

    li s2, 0
    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lsh_pfx
    call pm_buf_str
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    mv a3, sp
    li a4, 32
    call pm_buf_hex_bytes
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lsh_len
    call pm_buf_str
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    mv a3, s4
    call pm_buf_u32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lsh_cyc
    call pm_buf_str
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    mv a3, s5
    call pm_buf_u32

    lw s5, 292(sp)
    lw s4, 296(sp)
    lw s3, 300(sp)
    lw s2, 304(sp)
    lw s1, 308(sp)
    lw s0, 312(sp)
    lw ra, 316(sp)
    addi sp, sp, 320
    ret

.globl tool_cycle_bench
.p2align 2
tool_cycle_bench:
    addi sp, sp, -80
    sw ra, 76(sp)
    sw s0, 72(sp)
    sw s1, 68(sp)
    sw s2, 64(sp)
    sw s3, 60(sp)
    sw s4, 56(sp)
    mv s0, a2
    mv s1, a3

    call pm_rdcycle
    mv s3, a0
    li s4, 64
Ltcb_loop:
    la a0, Lvec_pi16
    li a1, 16
    mv a2, sp
    call pm_sha256
    addi s4, s4, -1
    bnez s4, Ltcb_loop
    call pm_rdcycle
    sub s3, a0, s3

    li s2, 0
    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lcb_hdr
    call pm_buf_str
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    mv a3, s3
    call pm_buf_u32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lcb_op
    call pm_buf_str
    mv s2, a0

    srli s4, s3, 6
    mv a0, s0
    mv a1, s2
    mv a2, s1
    mv a3, s4
    call pm_buf_u32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lcb_ns
    call pm_buf_str
    mv s2, a0

    li t0, 1000
    mul a0, s4, t0
    mulhu a1, s4, t0
    la t1, g_cpu_mhz
    lw a2, 0(t1)
    call pm_udiv64_32
    mv a3, a0
    mv a0, s0
    mv a1, s2
    mv a2, s1
    call pm_buf_u32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lcb_mhz
    call pm_buf_str
    mv s2, a0

    la t1, g_cpu_mhz
    lw a3, 0(t1)
    mv a0, s0
    mv a1, s2
    mv a2, s1
    call pm_buf_u32

    lw s4, 56(sp)
    lw s3, 60(sp)
    lw s2, 64(sp)
    lw s1, 68(sp)
    lw s0, 72(sp)
    lw ra, 76(sp)
    addi sp, sp, 80
    ret

.globl tool_echo
.p2align 2
tool_echo:
    addi sp, sp, -320
    sw ra, 316(sp)
    sw s0, 312(sp)
    sw s1, 308(sp)
    sw s2, 304(sp)
    sw s3, 300(sp)
    sw s4, 296(sp)
    sw s5, 292(sp)
    sw s6, 288(sp)
    mv s0, a2
    mv s1, a3

    addi a2, sp, 16
    li a3, 256
    call Lextract_payload
    mv s3, a0
    mv s4, a1

    mv a0, s3
    mv a1, s4
    call pm_fnv1a64
    mv s5, a0
    mv s6, a1

    mv a0, s3
    mv a1, s4
    li a2, 0
    call pm_crc32c
    sw a0, 0(sp)

    li s2, 0
    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lec_pfx
    call pm_buf_str
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    mv a3, s3
    mv a4, s4
    call pm_buf_mem
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lec_len
    call pm_buf_str
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    mv a3, s4
    call pm_buf_u32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lec_fnv
    call pm_buf_str
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    mv a3, s6
    call pm_buf_hex32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    mv a3, s5
    call pm_buf_hex32
    mv s2, a0

    mv a0, s0
    mv a1, s2
    mv a2, s1
    la a3, Lec_crc
    call pm_buf_str
    mv s2, a0

    lw a3, 0(sp)
    mv a0, s0
    mv a1, s2
    mv a2, s1
    call pm_buf_hex32

    lw s6, 288(sp)
    lw s5, 292(sp)
    lw s4, 296(sp)
    lw s3, 300(sp)
    lw s2, 304(sp)
    lw s1, 308(sp)
    lw s0, 312(sp)
    lw ra, 316(sp)
    addi sp, sp, 320
    ret

.globl pm_agent_exec_json
.p2align 2
pm_agent_exec_json:
    addi sp, sp, -352
    sw ra, 348(sp)
    sw s0, 344(sp)
    sw s1, 340(sp)
    sw s2, 336(sp)
    mv s0, a0
    mv s1, a1

    mv a0, s0
    mv a1, s1
    mv a2, sp
    call pm_json_parse_tool_call
    beqz a0, Laej_bad

    call pm_rdcycle
    mv s2, a0

    lw a0, 8(sp)
    lw a1, 12(sp)
    lw a2, 16(sp)
    lw a3, 20(sp)
    addi a4, sp, 32
    li a5, 288
    call pm_tool_exec
    bltz a0, Laej_unk

    call pm_rdcycle
    sub s2, a0, s2

    la a0, Lag_id
    call usb_puts
    lw t0, 4(sp)
    beqz t0, Laej_noid
    lw a0, 0(sp)
    lw a1, 4(sp)
    call usb_putn
    j Laej_pr_tool
Laej_noid:
    la a0, Lag_inline
    call usb_puts
Laej_pr_tool:
    la a0, Lag_tool
    call usb_puts
    lw a0, 8(sp)
    lw a1, 12(sp)
    call usb_putn
    la a0, Lag_cyc1
    call usb_puts
    mv a0, s2
    call usb_put_u32
    la a0, Lag_cyc2
    call usb_puts
    addi a0, sp, 32
    call usb_puts
    li a0, 10
    call usb_putc
    li a0, 1
    j Laej_ret

Laej_unk:
    la a0, Lag_err_unk
    call usb_puts
    lw a0, 8(sp)
    lw a1, 12(sp)
    call usb_putn
    li a0, 10
    call usb_putc
    li a0, 0
    j Laej_ret

Laej_bad:
    la a0, Lag_err_json
    call usb_puts
    li a0, 0
Laej_ret:
    lw s2, 336(sp)
    lw s1, 340(sp)
    lw s0, 344(sp)
    lw ra, 348(sp)
    addi sp, sp, 352
    ret

Ldemo_sse_cb:
    addi sp, sp, -48
    sw ra, 44(sp)
    sw s0, 40(sp)
    sw s1, 36(sp)
    sw s2, 32(sp)
    sw s3, 28(sp)
    mv s0, a0
    mv s1, a1

    lw t0, 0(s0)
    li t1, 1
    bne t0, t1, Ldcb_ret

    lw s2, 8(s0)
    la a0, g_arena
    addi a1, s2, 8
    li a2, 4
    call pm_arena_alloc
    beqz a0, Ldcb_ret
    mv s3, a0
    sw s2, 0(s3)
    addi a0, s3, 4
    lw a1, 4(s0)
    mv a2, s2
    call pm_memcpy
    add t0, s3, s2
    sb zero, 4(t0)

    la a0, g_agent_ring
    mv a1, s3
    call pm_ring_push

    la a0, g_agent_ring
    addi a1, sp, 0
    call pm_ring_pop
    beqz a0, Ldcb_ret

    lw s3, 0(sp)
    lw t0, 0(s1)
    addi t0, t0, 1
    sw t0, 0(s1)

    la a0, Ldemo_turn
    call usb_puts
    lw a0, 0(s1)
    call usb_put_u32
    la a0, Ldemo_turn_end
    call usb_puts

    addi a0, s3, 4
    lw a1, 0(s3)
    call pm_agent_exec_json

Ldcb_ret:
    lw s3, 28(sp)
    lw s2, 32(sp)
    lw s1, 36(sp)
    lw s0, 40(sp)
    lw ra, 44(sp)
    addi sp, sp, 48
    ret

.globl pm_agent_run_demo
.p2align 2
pm_agent_run_demo:
    addi sp, sp, -592
    sw ra, 588(sp)
    sw s0, 584(sp)
    sw s1, 580(sp)
    sw s2, 576(sp)
    sw s3, 572(sp)

    la a0, g_arena
    call pm_arena_reset
    la a0, g_agent_ring
    la a1, g_agent_ring_slots
    li a2, 16
    call pm_ring_init

    mv a0, sp
    li a1, 0
    li a2, 544
    call pm_memset

    la a0, Ldemo_hdr
    call usb_puts

    call pm_rdcycle
    mv s3, a0

    la s0, Ldemo_sse_script
    mv a0, s0
    call pm_strlen
    mv s1, a0
    sw zero, 544(sp)

Ldemo_chunk_loop:
    beqz s1, Ldemo_done
    li s2, 19
    bleu s2, s1, Ldemo_chk_ok
    mv s2, s1
Ldemo_chk_ok:
    mv a0, sp
    mv a1, s0
    mv a2, s2
    la a3, Ldemo_sse_cb
    addi a4, sp, 544
    call pm_sse_feed
    add s0, s0, s2
    sub s1, s1, s2
    j Ldemo_chunk_loop

Ldemo_done:
    call pm_rdcycle
    sub s3, a0, s3

    la a0, Ldemo_sum1
    call usb_puts
    lw a0, 544(sp)
    call usb_put_u32
    la a0, Ldemo_sum2
    call usb_puts
    mv a0, s3
    call usb_put_u32
    la a0, Ldemo_sum3
    call usb_puts
    la t0, g_arena
    lw a0, 4(t0)
    call usb_put_u32
    la a0, Ldemo_sum4
    call usb_puts
    la t0, g_agent_ring
    lw a0, 20(t0)
    call usb_put_u32
    la a0, Ldemo_sum5
    call usb_puts

    lw s3, 572(sp)
    lw s2, 576(sp)
    lw s1, 580(sp)
    lw s0, 584(sp)
    lw ra, 588(sp)
    addi sp, sp, 592
    ret

Ltest_report:
    addi sp, sp, -32
    sw ra, 28(sp)
    sw s0, 24(sp)
    sw s1, 20(sp)
    sw s2, 16(sp)
    mv s0, a0
    mv s1, a1
    mv s2, a2
    lw t0, 4(s2)
    addi t0, t0, 1
    sw t0, 4(s2)
    beqz s1, Ltr_fail
    lw t0, 0(s2)
    addi t0, t0, 1
    sw t0, 0(s2)
    la a0, Lstr_pass
    call usb_puts
    j Ltr_name
Ltr_fail:
    la a0, Lstr_fail
    call usb_puts
Ltr_name:
    mv a0, s0
    call usb_puts
    li a0, 10
    call usb_putc
    lw s2, 16(sp)
    lw s1, 20(sp)
    lw s0, 24(sp)
    lw ra, 28(sp)
    addi sp, sp, 32
    ret

.globl pm_run_tests
.p2align 2
pm_run_tests:
    addi sp, sp, -768
    sw ra, 764(sp)
    sw s0, 760(sp)
    sw s1, 756(sp)
    sw s2, 752(sp)
    sw s3, 748(sp)
    sw s4, 744(sp)

    sw zero, 720(sp)
    sw zero, 724(sp)
    addi s4, sp, 720

    la a0, Lt_hdr
    call usb_puts

    addi a0, sp, 0
    addi a1, sp, 95
    li t0, -32
    and a1, a1, t0
    mv s3, a1
    li a2, 128
    call pm_arena_init
    addi a0, sp, 0
    li a1, 13
    li a2, 16
    call pm_arena_alloc
    mv s0, a0
    addi a0, sp, 0
    li a1, 17
    li a2, 32
    call pm_arena_alloc
    mv s1, a0
    addi a0, sp, 0
    li a1, 256
    li a2, 8
    call pm_arena_alloc
    mv s2, a0
    li a1, 0
    bne s0, s3, Lt1_rep
    addi t0, s3, 32
    bne s1, t0, Lt1_rep
    bnez s2, Lt1_rep
    andi t0, s1, 31
    bnez t0, Lt1_rep
    lw t1, 12(sp)
    li t2, 49
    bne t1, t2, Lt1_rep
    addi a0, sp, 0
    call pm_arena_reset
    lw t3, 4(sp)
    bnez t3, Lt1_rep
    lw t1, 12(sp)
    bne t1, t2, Lt1_rep
    li a1, 1
Lt1_rep:
    la a0, Lt_n1
    mv a2, s4
    call Ltest_report

    addi a0, sp, 0
    addi a1, sp, 64
    li a2, 4
    call pm_ring_init
    li s0, 1
    li s1, 11
Lt2_push:
    addi a0, sp, 0
    mv a1, s1
    call pm_ring_push
    and s0, s0, a0
    addi s1, s1, 11
    li t0, 55
    bltu s1, t0, Lt2_push
    addi a0, sp, 0
    li a1, 99
    call pm_ring_push
    bnez a0, Lt2_fail
    li s1, 11
Lt2_pop:
    addi a0, sp, 0
    addi a1, sp, 32
    call pm_ring_pop
    beqz a0, Lt2_fail
    lw t0, 32(sp)
    bne t0, s1, Lt2_fail
    addi s1, s1, 11
    li t0, 55
    bltu s1, t0, Lt2_pop
    addi a0, sp, 0
    addi a1, sp, 32
    call pm_ring_pop
    bnez a0, Lt2_fail
    mv a1, s0
    j Lt2_rep
Lt2_fail:
    li a1, 0
Lt2_rep:
    la a0, Lt_n2
    mv a2, s4
    call Ltest_report

    la a0, Lvec_empty
    li a1, 0
    call pm_fnv1a64
    li t0, 0x84222325
    li t1, 0xcbf29ce4
    bne a0, t0, Lt3_fail
    bne a1, t1, Lt3_fail
    la a0, Lvec_foobar
    li a1, 6
    call pm_fnv1a64
    li t0, 0xf73967e8
    li t1, 0x85944171
    bne a0, t0, Lt3_fail
    bne a1, t1, Lt3_fail
    la a0, Lvec_pimetal
    li a1, 8
    call pm_fnv1a64
    li t0, 0x33515f74
    li t1, 0x7a2fafa6
    bne a0, t0, Lt3_fail
    bne a1, t1, Lt3_fail
    li a1, 1
    j Lt3_rep
Lt3_fail:
    li a1, 0
Lt3_rep:
    la a0, Lt_n3
    mv a2, s4
    call Ltest_report

    la a0, Lvec_empty
    li a1, 0
    li a2, 0
    call pm_crc32c
    bnez a0, Lt4_fail
    la a0, Lvec_123456789
    li a1, 9
    li a2, 0
    call pm_crc32c
    li t0, 0xe3069283
    bne a0, t0, Lt4_fail
    la a0, Lvec_pimetal
    li a1, 8
    li a2, 0
    call pm_crc32c
    li t0, 0x5a6384f8
    bne a0, t0, Lt4_fail
    li a1, 1
    j Lt4_rep
Lt4_fail:
    li a1, 0
Lt4_rep:
    la a0, Lt_n4
    mv a2, s4
    call Ltest_report

    la a0, Lvec_empty
    li a1, 0
    addi a2, sp, 0
    call pm_sha256
    addi a0, sp, 0
    la a1, Lexp_sha_empty
    li a2, 32
    call pm_memcmp
    seqz a1, a0
    la a0, Lt_n5
    mv a2, s4
    call Ltest_report

    la a0, Lvec_abc
    li a1, 3
    addi a2, sp, 0
    call pm_sha256
    addi a0, sp, 0
    la a1, Lexp_sha_abc
    li a2, 32
    call pm_memcmp
    seqz a1, a0
    la a0, Lt_n6
    mv a2, s4
    call Ltest_report

    la a0, Lvec_sha56
    li a1, 56
    addi a2, sp, 0
    call pm_sha256
    addi a0, sp, 0
    la a1, Lexp_sha_56
    li a2, 32
    call pm_memcmp
    seqz a1, a0
    la a0, Lt_n7
    mv a2, s4
    call Ltest_report

    la a0, Lvec_json_tc
    call pm_strlen
    mv s0, a0
    la a0, Lvec_json_tc
    mv a1, s0
    addi a2, sp, 0
    call pm_json_parse_tool_call
    beqz a0, Lt8_fail
    lw t0, 12(sp)
    li t1, 6
    bne t0, t1, Lt8_fail
    lw a0, 8(sp)
    la a1, Ltn_sha256
    li a2, 6
    call pm_memcmp
    bnez a0, Lt8_fail
    lw a0, 16(sp)
    lw a1, 20(sp)
    la a2, Lstr_key_data
    addi a3, sp, 32
    addi a4, sp, 36
    call pm_json_find_field
    beqz a0, Lt8_fail
    addi a0, sp, 64
    li a1, 32
    lw a2, 32(sp)
    lw a3, 36(sp)
    call pm_json_unescape
    li t0, 3
    bne a0, t0, Lt8_fail
    addi a0, sp, 64
    la a1, Lexp_str_unesc
    li a2, 3
    call pm_memcmp
    bnez a0, Lt8_fail
    li a1, 1
    j Lt8_rep
Lt8_fail:
    li a1, 0
Lt8_rep:
    la a0, Lt_n8
    mv a2, s4
    call Ltest_report

    addi a0, sp, 0
    li a1, 0
    li a2, 544
    call pm_memset
    la s0, Lvec_sse_stream
    mv a0, s0
    call pm_strlen
    mv s1, a0
Lt9_chunk:
    beqz s1, Lt9_check
    li s2, 7
    bleu s2, s1, Lt9_ck
    mv s2, s1
Lt9_ck:
    addi a0, sp, 0
    mv a1, s0
    mv a2, s2
    li a3, 0
    li a4, 0
    call pm_sse_feed
    add s0, s0, s2
    sub s1, s1, s2
    j Lt9_chunk
Lt9_check:
    lw t0, 8(sp)
    li t1, 1
    bne t0, t1, Lt9_fail
    lw t2, 12(sp)
    bne t2, t1, Lt9_fail
    li a1, 1
    j Lt9_rep
Lt9_fail:
    li a1, 0
Lt9_rep:
    la a0, Lt_n9
    mv a2, s4
    call Ltest_report

    la a0, Ltn_chip_info
    li a1, 9
    call pm_tool_dispatch
    beqz a0, Lt10_fail
    la a0, Ltn_mem_stats
    li a1, 9
    call pm_tool_dispatch
    beqz a0, Lt10_fail
    la a0, Ltn_sha256
    li a1, 6
    call pm_tool_dispatch
    beqz a0, Lt10_fail
    la a0, Ltn_cycle_bench
    li a1, 11
    call pm_tool_dispatch
    beqz a0, Lt10_fail
    la a0, Ltn_echo
    li a1, 4
    call pm_tool_dispatch
    beqz a0, Lt10_fail
    la a0, Lvec_nope
    li a1, 4
    call pm_tool_dispatch
    bnez a0, Lt10_fail
    la a0, Ltn_echo
    li a1, 4
    la a2, Lvec_abc
    li a3, 3
    addi a4, sp, 0
    li a5, 128
    call pm_tool_exec
    bltz a0, Lt10_fail
    addi a0, sp, 0
    la a1, Lexp_echo_abc
    li a2, 10
    call pm_memcmp
    bnez a0, Lt10_fail
    li a1, 1
    j Lt10_rep
Lt10_fail:
    li a1, 0
Lt10_rep:
    la a0, Lt_n10
    mv a2, s4
    call Ltest_report

    la a0, g_agent_ring
    la a1, g_agent_ring_slots
    li a2, 16
    call pm_ring_init
    la a0, g_agent_ring
    la a1, Lvec_e2e_json
    call pm_ring_push
    beqz a0, Lt11_fail
    la a0, g_agent_ring
    addi a1, sp, 0
    call pm_ring_pop
    beqz a0, Lt11_fail
    lw s0, 0(sp)
    mv a0, s0
    call pm_strlen
    mv a1, a0
    mv a0, s0
    addi a2, sp, 16
    call pm_json_parse_tool_call
    beqz a0, Lt11_fail
    lw a0, 24(sp)
    lw a1, 28(sp)
    lw a2, 32(sp)
    lw a3, 36(sp)
    addi a4, sp, 64
    li a5, 192
    call pm_tool_exec
    bltz a0, Lt11_fail
    addi a0, sp, 64
    la a1, Lexp_e2e_pfx
    li a2, 15
    call pm_memcmp
    bnez a0, Lt11_fail
    li a1, 1
    j Lt11_rep
Lt11_fail:
    li a1, 0
Lt11_rep:
    la a0, Lt_n11
    mv a2, s4
    call Ltest_report

    la a0, Lt_sum1
    call usb_puts
    lw a0, 0(s4)
    call usb_put_u32
    li a0, 0x2f
    call usb_putc
    lw a0, 4(s4)
    call usb_put_u32
    la a0, Lt_sum2
    call usb_puts

    lw s4, 744(sp)
    lw s3, 748(sp)
    lw s2, 752(sp)
    lw s1, 756(sp)
    lw s0, 760(sp)
    lw ra, 764(sp)
    addi sp, sp, 768
    ret

Lbench_print_row:
    addi sp, sp, -48
    sw ra, 44(sp)
    sw s0, 40(sp)
    sw s1, 36(sp)
    sw s2, 32(sp)
    sw s3, 28(sp)
    sw s4, 24(sp)
    mv s0, a0
    mv s1, a1
    mv s2, a2

    mv a0, s0
    call usb_puts
    la a0, Lb_col1
    call usb_puts
    mv a0, s2
    call usb_put_u32
    la a0, Lb_col2
    call usb_puts

    li t0, 10
    mul a0, s1, t0
    mulhu a1, s1, t0
    mv a2, s2
    call pm_udiv64_32
    mv s3, a0
    li t0, 10
    divu a0, s3, t0
    call usb_put_u32
    li a0, 0x2e
    call usb_putc
    li t0, 10
    remu a0, s3, t0
    call usb_put_u32

    la a0, Lb_col3
    call usb_puts
    li t0, 10000
    mul a0, s1, t0
    mulhu a1, s1, t0
    la t1, g_cpu_mhz
    lw t2, 0(t1)
    mul a2, s2, t2
    call pm_udiv64_32
    mv s4, a0
    li t0, 10
    divu a0, s4, t0
    call usb_put_u32
    li a0, 0x2e
    call usb_putc
    li t0, 10
    remu a0, s4, t0
    call usb_put_u32
    la a0, Lb_col4
    call usb_puts

    lw s4, 24(sp)
    lw s3, 28(sp)
    lw s2, 32(sp)
    lw s1, 36(sp)
    lw s0, 40(sp)
    lw ra, 44(sp)
    addi sp, sp, 48
    ret

.globl pm_run_bench
.p2align 2
pm_run_bench:
    addi sp, sp, -128
    sw ra, 124(sp)
    sw s0, 120(sp)
    sw s1, 116(sp)
    sw s2, 112(sp)
    sw s3, 108(sp)

    la a0, Lb_hdr1
    call usb_puts
    la t0, g_cpu_mhz
    lw a0, 0(t0)
    call usb_put_u32
    la a0, Lb_hdr2
    call usb_puts
    la t0, g_cycle_mode
    lw t1, 0(t0)
    beqz t1, Lb_h_mpccr
    la a0, Lstr_csr_mcycle
    j Lb_h_put
Lb_h_mpccr:
    la a0, Lstr_csr_mpccr
Lb_h_put:
    call usb_puts
    la a0, Lb_hdr3
    call usb_puts

    la a0, Lb_n_boot
    la t0, g_boot_cycles
    lw a1, 0(t0)
    li a2, 1
    call Lbench_print_row

    la a0, g_arena
    call pm_arena_reset
    call pm_rdcycle
    mv s0, a0
    li s1, 512
Lb_arena_loop:
    la a0, g_arena
    li a1, 64
    li a2, 16
    call pm_arena_alloc
    addi s1, s1, -1
    bnez s1, Lb_arena_loop
    call pm_rdcycle
    sub a1, a0, s0
    la a0, Lb_n_arena
    li a2, 512
    call Lbench_print_row

    la a0, g_agent_ring
    la a1, g_agent_ring_slots
    li a2, 16
    call pm_ring_init
    call pm_rdcycle
    mv s0, a0
    li s1, 1024
Lb_ring_loop:
    la a0, g_agent_ring
    mv a1, s1
    call pm_ring_push
    la a0, g_agent_ring
    addi a1, sp, 0
    call pm_ring_pop
    addi s1, s1, -1
    bnez s1, Lb_ring_loop
    call pm_rdcycle
    sub a1, a0, s0
    la a0, Lb_n_ring
    li a2, 1024
    call Lbench_print_row

    la a0, Lvec_bench_json
    call pm_strlen
    mv s2, a0
    call pm_rdcycle
    mv s0, a0
    li s1, 256
Lb_json_loop:
    la a0, Lvec_bench_json
    mv a1, s2
    addi a2, sp, 0
    call pm_json_parse_tool_call
    addi s1, s1, -1
    bnez s1, Lb_json_loop
    call pm_rdcycle
    sub a1, a0, s0
    la a0, Lb_n_json
    li a2, 256
    call Lbench_print_row

    la a0, Lvec_bench_sse
    call pm_strlen
    mv s2, a0
    call pm_rdcycle
    mv s0, a0
    li s1, 1024
Lb_sse_loop:
    la a0, Lvec_bench_sse
    mv a1, s2
    addi a2, sp, 0
    call pm_sse_parse_line
    addi s1, s1, -1
    bnez s1, Lb_sse_loop
    call pm_rdcycle
    sub a1, a0, s0
    la a0, Lb_n_sse
    li a2, 1024
    call Lbench_print_row

    call pm_rdcycle
    mv s0, a0
    li s1, 128
Lb_sha64_loop:
    la a0, Lvec_bench_64b
    li a1, 64
    addi a2, sp, 0
    call pm_sha256
    addi s1, s1, -1
    bnez s1, Lb_sha64_loop
    call pm_rdcycle
    sub a1, a0, s0
    la a0, Lb_n_sha64
    li a2, 128
    call Lbench_print_row

    la a0, g_arena
    call pm_arena_reset
    la a0, g_arena
    li a1, 1024
    li a2, 16
    call pm_arena_alloc
    mv s2, a0
    mv a0, s2
    li a1, 0x61
    li a2, 1024
    call pm_memset
    call pm_rdcycle
    mv s0, a0
    li s1, 32
Lb_sha1k_loop:
    mv a0, s2
    li a1, 1024
    addi a2, sp, 0
    call pm_sha256
    addi s1, s1, -1
    bnez s1, Lb_sha1k_loop
    call pm_rdcycle
    sub a1, a0, s0
    la a0, Lb_n_sha1k
    li a2, 32
    call Lbench_print_row

    call pm_rdcycle
    mv s0, a0
    li s1, 1024
Lb_disp_loop:
    la a0, Ltn_cycle_bench
    li a1, 11
    call pm_tool_dispatch
    addi s1, s1, -1
    bnez s1, Lb_disp_loop
    call pm_rdcycle
    sub a1, a0, s0
    la a0, Lb_n_disp
    li a2, 1024
    call Lbench_print_row

    call pm_rdcycle
    mv s0, a0
    li s1, 1024
Lb_fnv_loop:
    la a0, Lvec_bench_64b
    li a1, 64
    call pm_fnv1a64
    addi s1, s1, -1
    bnez s1, Lb_fnv_loop
    call pm_rdcycle
    sub a1, a0, s0
    la a0, Lb_n_fnv
    li a2, 1024
    call Lbench_print_row

    call pm_rdcycle
    mv s0, a0
    li s1, 1024
Lb_crc_loop:
    la a0, Lvec_bench_64b
    li a1, 64
    li a2, 0
    call pm_crc32c
    addi s1, s1, -1
    bnez s1, Lb_crc_loop
    call pm_rdcycle
    sub a1, a0, s0
    la a0, Lb_n_crc
    li a2, 1024
    call Lbench_print_row

    la a0, Lb_ftr
    call usb_puts

    lw s3, 108(sp)
    lw s2, 112(sp)
    lw s1, 116(sp)
    lw s0, 120(sp)
    lw ra, 124(sp)
    addi sp, sp, 128
    ret

.section .rodata
.p2align 2
.globl g_tool_table
g_tool_table:
    .word 0x63ee4c8c, 0x6ba0cd35, Ltn_chip_info, 9, tool_chip_info, Ltd_chip_info
    .word 0xa56fd06e, 0xaf8706fe, Ltn_mem_stats, 9, tool_mem_stats, Ltd_mem_stats
    .word 0x214e1c5a, 0x31c5f470, Ltn_sha256, 6, tool_sha256, Ltd_sha256
    .word 0x01c59110, 0x260db2d1, Ltn_cycle_bench, 11, tool_cycle_bench, Ltd_cycle_bench
    .word 0x26044164, 0x3000e560, Ltn_echo, 4, tool_echo, Ltd_echo
    .word 0, 0, 0, 0, 0, 0

Ltn_chip_info:
    .asciz "chip_info"
Ltn_mem_stats:
    .asciz "mem_stats"
Ltn_sha256:
    .asciz "sha256"
Ltn_cycle_bench:
    .asciz "cycle_bench"
Ltn_echo:
    .asciz "echo"

Ltd_chip_info:
    .asciz "Read live ESP32-C6 silicon info, MAC, CSRs, clock"
Ltd_mem_stats:
    .asciz "Report bump arena, SPSC ring, and stack usage"
Ltd_sha256:
    .asciz "Compute FIPS 180-4 SHA-256 digest with cycles"
Ltd_cycle_bench:
    .asciz "Run live RV32 cycle benchmark kernel on chip"
Ltd_echo:
    .asciz "Echo payload with FNV-1a64 and CRC32C hashes"

Lstr_key_data:
    .asciz "data"
Lstr_key_text:
    .asciz "text"
.globl Lstr_csr_mcycle
Lstr_csr_mcycle:
    .asciz "mcycle(0xB00)"
.globl Lstr_csr_mpccr
Lstr_csr_mpccr:
    .asciz "mpccr(0x7E2)"

Lci_hdr:
    .asciz "chip=ESP32-C6 rev=v"
Lci_pkg:
    .asciz " pkg="
Lci_mac:
    .asciz " mac="
Lci_cpu:
    .asciz " cpu="
Lci_csr:
    .asciz "MHz csr="
Lci_misa:
    .asciz " misa=0x"
Lci_img:
    .asciz " img="
Lci_cyc:
    .asciz "B cyc="

Lms_base:
    .asciz "arena=0x"
Lms_used:
    .asciz " used="
Lms_peak:
    .asciz "B peak="
Lms_cap:
    .asciz "B cap="
Lms_free:
    .asciz "B free="
Lms_ring:
    .asciz "B ring(push/pop)="
Lms_sp:
    .asciz " sp=0x"
Lms_stk:
    .asciz " stk_used="

Lsh_pfx:
    .asciz "sha256="
Lsh_len:
    .asciz " len="
Lsh_cyc:
    .asciz " cyc="

Lcb_hdr:
    .asciz "bench=sha256_16b iters=64 total_cyc="
Lcb_op:
    .asciz " cyc/op="
Lcb_ns:
    .asciz " ns/op="
Lcb_mhz:
    .asciz " mhz="

Lec_pfx:
    .asciz "echo=\""
Lec_len:
    .asciz "\" len="
Lec_fnv:
    .asciz " fnv1a64="
Lec_crc:
    .asciz " crc32c="

Lag_id:
    .asciz "id="
Lag_inline:
    .asciz "inline"
Lag_tool:
    .asciz " tool="
Lag_cyc1:
    .asciz " ("
Lag_cyc2:
    .asciz " cyc) -> "
Lag_err_unk:
    .asciz "error: unknown tool: "
Lag_err_json:
    .asciz "error: invalid tool-call JSON\n"

Ldemo_hdr:
    .asciz "=== Pi-ASM Multi-Turn Agent Demo (SSE -> Ring -> JSON -> Dispatch) ===\n"
Ldemo_turn:
    .asciz "[turn "
Ldemo_turn_end:
    .asciz "] "
Ldemo_sum1:
    .asciz "agent_demo: turns="
Ldemo_sum2:
    .asciz " total_cyc="
Ldemo_sum3:
    .asciz " arena_used="
Ldemo_sum4:
    .asciz "B ring_popped="
Ldemo_sum5:
    .asciz " status=[DONE]\n"

Ldemo_sse_script:
    .ascii "event: message_start\n"
    .ascii "data: {\"type\":\"tool_use\",\"id\":\"call_01\",\"name\":\"chip_info\",\"input\":{}}\n\n"
    .ascii "event: tool_use\n"
    .ascii "data: {\"type\":\"tool_use\",\"id\":\"call_02\",\"name\":\"sha256\",\"input\":{\"data\":\"pi-metal-esp32c6\"}}\n\n"
    .ascii "event: tool_use\n"
    .ascii "data: {\"type\":\"tool_use\",\"id\":\"call_03\",\"name\":\"mem_stats\",\"input\":{}}\n\n"
    .ascii "event: tool_use\n"
    .ascii "data: {\"type\":\"tool_use\",\"id\":\"call_04\",\"name\":\"echo\",\"input\":{\"text\":\"pure RV32IMAC silicon\"}}\n"
    .asciz "data: [DONE]\n\n"

Lt_hdr:
    .asciz "=== Pi-ASM RV32IMAC Self-Test Suite ===\n"
Lstr_pass:
    .asciz "[PASS] "
Lstr_fail:
    .asciz "[FAIL] "
Lt_n1:
    .asciz "arena_init_alloc_align_oom_reset"
Lt_n2:
    .asciz "spsc_ring_push_pop_full_empty"
Lt_n3:
    .asciz "fnv1a64_exact_vectors"
Lt_n4:
    .asciz "crc32c_exact_vectors"
Lt_n5:
    .asciz "sha256_nist_empty"
Lt_n6:
    .asciz "sha256_nist_abc"
Lt_n7:
    .asciz "sha256_nist_56b_two_block"
Lt_n8:
    .asciz "json_tool_call_and_unescape"
Lt_n9:
    .asciz "sse_streaming_chunk_parser"
Lt_n10:
    .asciz "tool_table_dispatch_and_exec"
Lt_n11:
    .asciz "agent_ring_json_sha256_e2e"
Lt_sum1:
    .asciz "SELF-TEST SUMMARY: "
Lt_sum2:
    .asciz " PASSED\n"

Lvec_empty:
    .asciz ""
Lvec_foobar:
    .asciz "foobar"
Lvec_pimetal:
    .asciz "pi-metal"
Lvec_pi16:
    .asciz "pi-metal-esp32c6"
Lvec_123456789:
    .asciz "123456789"
Lvec_abc:
    .asciz "abc"
Lvec_sha56:
    .asciz "abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq"
Lvec_nope:
    .asciz "nope"
Lvec_json_tc:
    .asciz "{\"type\":\"tool_use\",\"id\":\"t9\",\"name\":\"sha256\",\"input\":{\"data\":\"a\\\"b\"}}"
Lexp_str_unesc:
    .ascii "a\"b"
Lvec_sse_stream:
    .asciz "event: msg\ndata: {\"name\":\"echo\"}\ndata: [DONE]\n"
Lexp_echo_abc:
    .ascii "echo=\"abc\""
Lvec_e2e_json:
    .asciz "{\"type\":\"tool_use\",\"id\":\"e2e\",\"name\":\"sha256\",\"input\":{\"data\":\"abc\"}}"
Lexp_e2e_pfx:
    .ascii "sha256=ba7816bf"

Lexp_sha_empty:
    .byte 0xe3,0xb0,0xc4,0x42,0x98,0xfc,0x1c,0x14,0x9a,0xfb,0xf4,0xc8,0x99,0x6f,0xb9,0x24
    .byte 0x27,0xae,0x41,0xe4,0x64,0x9b,0x93,0x4c,0xa4,0x95,0x99,0x1b,0x78,0x52,0xb8,0x55
Lexp_sha_abc:
    .byte 0xba,0x78,0x16,0xbf,0x8f,0x01,0xcf,0xea,0x41,0x41,0x40,0xde,0x5d,0xae,0x22,0x23
    .byte 0xb0,0x03,0x61,0xa3,0x96,0x17,0x7a,0x9c,0xb4,0x10,0xff,0x61,0xf2,0x00,0x15,0xad
Lexp_sha_56:
    .byte 0x24,0x8d,0x6a,0x61,0xd2,0x06,0x38,0xb8,0xe5,0xc0,0x26,0x93,0x0c,0x3e,0x60,0x39
    .byte 0xa3,0x3c,0xe4,0x59,0x64,0xff,0x21,0x67,0xf6,0xec,0xed,0xd4,0x19,0xdb,0x06,0xc1

Lb_hdr1:
    .asciz "=== Pi-ASM Real-Silicon RV32 Benchmarks ("
Lb_hdr2:
    .asciz " MHz, csr="
Lb_hdr3:
    .asciz ") ===\n"
Lb_col1:
    .asciz "  iters="
Lb_col2:
    .asciz "  cyc/op="
Lb_col3:
    .asciz "  ns/op="
Lb_col4:
    .asciz "\n"
Lb_ftr:
    .asciz "=== Benchmark Complete ===\n"

Lb_n_boot:
    .asciz "cold_boot       "
Lb_n_arena:
    .asciz "arena_alloc_64b "
Lb_n_ring:
    .asciz "ring_push_pop   "
Lb_n_json:
    .asciz "json_tool_parse "
Lb_n_sse:
    .asciz "sse_data_parse  "
Lb_n_sha64:
    .asciz "sha256_64b      "
Lb_n_sha1k:
    .asciz "sha256_1024b    "
Lb_n_disp:
    .asciz "tool_dispatch   "
Lb_n_fnv:
    .asciz "fnv1a64_64b     "
Lb_n_crc:
    .asciz "crc32c_64b      "

Lvec_bench_json:
    .asciz "{\"type\":\"tool_use\",\"id\":\"call_42\",\"name\":\"sha256\",\"input\":{\"data\":\"pi-metal-esp32c6\"}}"
Lvec_bench_sse:
    .asciz "data: {\"type\":\"tool_use\",\"id\":\"call_42\",\"name\":\"sha256\",\"input\":{\"data\":\"abc\"}}\r\n"
Lvec_bench_64b:
    .ascii "pi-metal-esp32c6-pure-rv32imac-bare-metal-benchmark-payload-0123"

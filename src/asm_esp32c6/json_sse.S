.section .text, "ax", @progbits

.globl pm_json_scan
.p2align 2
pm_json_scan:
    li t0, 0
    li t1, 0
    li t2, 0
    li t3, 0
Ljsc_loop:
    bgeu t1, a1, Ljsc_done
    add t4, a0, t1
    lbu t5, 0(t4)
    bnez t2, Ljsc_instr
    li t6, 0x22
    beq t5, t6, Ljsc_open_str
    li t6, 0x7b
    beq t5, t6, Ljsc_emit
    li t6, 0x7d
    beq t5, t6, Ljsc_emit
    li t6, 0x5b
    beq t5, t6, Ljsc_emit
    li t6, 0x5d
    beq t5, t6, Ljsc_emit
    li t6, 0x3a
    beq t5, t6, Ljsc_emit
    li t6, 0x2c
    beq t5, t6, Ljsc_emit
    addi t1, t1, 1
    j Ljsc_loop
Ljsc_open_str:
    li t2, 1
    li t3, 0
    j Ljsc_emit
Ljsc_instr:
    bnez t3, Ljsc_clr_esc
    li t6, 0x5c
    beq t5, t6, Ljsc_set_esc
    li t6, 0x22
    bne t5, t6, Ljsc_next
    li t2, 0
    j Ljsc_emit
Ljsc_set_esc:
    li t3, 1
    addi t1, t1, 1
    j Ljsc_loop
Ljsc_clr_esc:
    li t3, 0
Ljsc_next:
    addi t1, t1, 1
    j Ljsc_loop
Ljsc_emit:
    bgeu t0, a3, Ljsc_next
    slli t4, t0, 2
    add t4, a2, t4
    sw t1, 0(t4)
    addi t0, t0, 1
    addi t1, t1, 1
    j Ljsc_loop
Ljsc_done:
    mv a0, t0
    ret

.globl pm_json_unescape
.p2align 2
pm_json_unescape:
    li t0, 0
    li t1, 0
    addi t2, a1, -1
Lju_loop:
    bgeu t1, a3, Lju_done
    bgeu t0, t2, Lju_done
    add t3, a2, t1
    lbu t4, 0(t3)
    li t5, 0x5c
    bne t4, t5, Lju_store
    addi t6, t1, 1
    bgeu t6, a3, Lju_store
    add t3, a2, t6
    lbu t4, 0(t3)
    addi t1, t1, 1
    li t5, 0x6e
    bne t4, t5, Lju_not_n
    li t4, 10
    j Lju_store
Lju_not_n:
    li t5, 0x72
    bne t4, t5, Lju_not_r
    li t4, 13
    j Lju_store
Lju_not_r:
    li t5, 0x74
    bne t4, t5, Lju_not_t
    li t4, 9
    j Lju_store
Lju_not_t:
    li t5, 0x62
    bne t4, t5, Lju_not_b
    li t4, 8
    j Lju_store
Lju_not_b:
    li t5, 0x66
    bne t4, t5, Lju_store
    li t4, 12
Lju_store:
    add t3, a0, t0
    sb t4, 0(t3)
    addi t0, t0, 1
    addi t1, t1, 1
    j Lju_loop
Lju_done:
    beqz a1, Lju_ret
    add t3, a0, t0
    sb zero, 0(t3)
Lju_ret:
    mv a0, t0
    ret

.globl pm_json_find_field
.p2align 2
pm_json_find_field:
    addi sp, sp, -48
    sw ra, 44(sp)
    sw s0, 40(sp)
    sw s1, 36(sp)
    sw s2, 32(sp)
    sw s3, 28(sp)
    sw s4, 24(sp)
    sw s5, 20(sp)
    sw s6, 16(sp)
    sw s7, 12(sp)

    mv s0, a0
    mv s1, a1
    mv s2, a2
    mv s3, a3
    mv s4, a4

    mv a0, s2
    call pm_strlen
    mv s5, a0

    li s6, 0
    li s7, 0
Ljf_scan:
    bgeu s6, s1, Ljf_miss
    add t0, s0, s6
    lbu t1, 0(t0)
    li t2, 0x7b
    beq t1, t2, Ljf_inc_d
    li t2, 0x7d
    beq t1, t2, Ljf_dec_d
    li t2, 0x22
    beq t1, t2, Ljf_str
    addi s6, s6, 1
    j Ljf_scan
Ljf_inc_d:
    addi s7, s7, 1
    addi s6, s6, 1
    j Ljf_scan
Ljf_dec_d:
    beqz s7, Ljf_dec_z
    addi s7, s7, -1
Ljf_dec_z:
    addi s6, s6, 1
    j Ljf_scan
Ljf_str:
    addi t3, s6, 1
    mv t4, t3
    li t5, 0
Ljf_str_end:
    bgeu t4, s1, Ljf_miss
    add t0, s0, t4
    lbu t1, 0(t0)
    bnez t5, Ljf_str_unesc
    li t2, 0x5c
    beq t1, t2, Ljf_str_esc
    li t2, 0x22
    beq t1, t2, Ljf_str_closed
    addi t4, t4, 1
    j Ljf_str_end
Ljf_str_esc:
    li t5, 1
    addi t4, t4, 1
    j Ljf_str_end
Ljf_str_unesc:
    li t5, 0
    addi t4, t4, 1
    j Ljf_str_end
Ljf_str_closed:
    sub t6, t4, t3
    addi s6, t4, 1
    li t2, 1
    bne s7, t2, Ljf_scan
    bne t6, s5, Ljf_scan
    add a0, s0, t3
    mv a1, s2
    mv a2, s5
    call pm_memcmp
    bnez a0, Ljf_scan

Ljf_skip_ws1:
    bgeu s6, s1, Ljf_miss
    add t0, s0, s6
    lbu t1, 0(t0)
    li t2, 0x20
    beq t1, t2, Ljf_ws1_next
    li t2, 0x09
    beq t1, t2, Ljf_ws1_next
    li t2, 0x0a
    beq t1, t2, Ljf_ws1_next
    li t2, 0x0d
    beq t1, t2, Ljf_ws1_next
    li t2, 0x3a
    bne t1, t2, Ljf_scan
    addi s6, s6, 1
    j Ljf_skip_ws2
Ljf_ws1_next:
    addi s6, s6, 1
    j Ljf_skip_ws1

Ljf_skip_ws2:
    bgeu s6, s1, Ljf_miss
    add t0, s0, s6
    lbu t1, 0(t0)
    li t2, 0x20
    beq t1, t2, Ljf_ws2_next
    li t2, 0x09
    beq t1, t2, Ljf_ws2_next
    li t2, 0x0a
    beq t1, t2, Ljf_ws2_next
    li t2, 0x0d
    beq t1, t2, Ljf_ws2_next
    j Ljf_val_start
Ljf_ws2_next:
    addi s6, s6, 1
    j Ljf_skip_ws2

Ljf_val_start:
    li t2, 0x22
    beq t1, t2, Ljf_val_str
    li t2, 0x7b
    beq t1, t2, Ljf_val_obj
    li t2, 0x5b
    beq t1, t2, Ljf_val_arr

    mv t3, s6
Ljf_prim_loop:
    bgeu s6, s1, Ljf_prim_done
    add t0, s0, s6
    lbu t1, 0(t0)
    li t2, 0x2c
    beq t1, t2, Ljf_prim_done
    li t2, 0x7d
    beq t1, t2, Ljf_prim_done
    li t2, 0x5d
    beq t1, t2, Ljf_prim_done
    li t2, 0x20
    beq t1, t2, Ljf_prim_done
    li t2, 0x0a
    beq t1, t2, Ljf_prim_done
    li t2, 0x0d
    beq t1, t2, Ljf_prim_done
    li t2, 0x09
    beq t1, t2, Ljf_prim_done
    addi s6, s6, 1
    j Ljf_prim_loop
Ljf_prim_done:
    add t4, s0, t3
    sw t4, 0(s3)
    sub t5, s6, t3
    sw t5, 0(s4)
    li a0, 4
    j Ljf_ret

Ljf_val_str:
    addi t3, s6, 1
    mv t4, t3
    li t5, 0
Ljf_vs_loop:
    bgeu t4, s1, Ljf_miss
    add t0, s0, t4
    lbu t1, 0(t0)
    bnez t5, Ljf_vs_unesc
    li t2, 0x5c
    beq t1, t2, Ljf_vs_esc
    li t2, 0x22
    beq t1, t2, Ljf_vs_done
    addi t4, t4, 1
    j Ljf_vs_loop
Ljf_vs_esc:
    li t5, 1
    addi t4, t4, 1
    j Ljf_vs_loop
Ljf_vs_unesc:
    li t5, 0
    addi t4, t4, 1
    j Ljf_vs_loop
Ljf_vs_done:
    add t0, s0, t3
    sw t0, 0(s3)
    sub t1, t4, t3
    sw t1, 0(s4)
    li a0, 1
    j Ljf_ret

Ljf_val_obj:
    li a5, 0x7b
    li a6, 0x7d
    li a7, 2
    j Ljf_val_nested
Ljf_val_arr:
    li a5, 0x5b
    li a6, 0x5d
    li a7, 3
Ljf_val_nested:
    mv t3, s6
    mv t4, s6
    li t5, 0
    li t6, 0
    li a2, 0
Ljf_vn_loop:
    bgeu t4, s1, Ljf_miss
    add t0, s0, t4
    lbu t1, 0(t0)
    bnez t6, Ljf_vn_instr
    li t2, 0x22
    beq t1, t2, Ljf_vn_open_str
    beq t1, a5, Ljf_vn_inc
    beq t1, a6, Ljf_vn_dec
    addi t4, t4, 1
    j Ljf_vn_loop
Ljf_vn_open_str:
    li t6, 1
    li a2, 0
    addi t4, t4, 1
    j Ljf_vn_loop
Ljf_vn_instr:
    bnez a2, Ljf_vn_clr_esc
    li t2, 0x5c
    beq t1, t2, Ljf_vn_set_esc
    li t2, 0x22
    bne t1, t2, Ljf_vn_inext
    li t6, 0
Ljf_vn_inext:
    addi t4, t4, 1
    j Ljf_vn_loop
Ljf_vn_set_esc:
    li a2, 1
    addi t4, t4, 1
    j Ljf_vn_loop
Ljf_vn_clr_esc:
    li a2, 0
    addi t4, t4, 1
    j Ljf_vn_loop
Ljf_vn_inc:
    addi t5, t5, 1
    addi t4, t4, 1
    j Ljf_vn_loop
Ljf_vn_dec:
    addi t5, t5, -1
    addi t4, t4, 1
    bnez t5, Ljf_vn_loop
    add t0, s0, t3
    sw t0, 0(s3)
    sub t1, t4, t3
    sw t1, 0(s4)
    mv a0, a7
    j Ljf_ret

Ljf_miss:
    li a0, 0
Ljf_ret:
    lw s7, 12(sp)
    lw s6, 16(sp)
    lw s5, 20(sp)
    lw s4, 24(sp)
    lw s3, 28(sp)
    lw s2, 32(sp)
    lw s1, 36(sp)
    lw s0, 40(sp)
    lw ra, 44(sp)
    addi sp, sp, 48
    ret

.globl pm_json_parse_tool_call
.p2align 2
pm_json_parse_tool_call:
    addi sp, sp, -32
    sw ra, 28(sp)
    sw s0, 24(sp)
    sw s1, 20(sp)
    sw s2, 16(sp)
    mv s0, a0
    mv s1, a1
    mv s2, a2

    mv a0, s2
    li a1, 0
    li a2, 32
    call pm_memset

    mv a0, s0
    mv a1, s1
    la a2, Lkey_name
    addi a3, s2, 8
    addi a4, s2, 12
    call pm_json_find_field
    beqz a0, Ljtc_fail

    mv a0, s0
    mv a1, s1
    la a2, Lkey_id
    addi a3, s2, 0
    addi a4, s2, 4
    call pm_json_find_field

    mv a0, s0
    mv a1, s1
    la a2, Lkey_input
    addi a3, s2, 16
    addi a4, s2, 20
    call pm_json_find_field
    bnez a0, Ljtc_got_arg

    mv a0, s0
    mv a1, s1
    la a2, Lkey_arguments
    addi a3, s2, 16
    addi a4, s2, 20
    call pm_json_find_field
Ljtc_got_arg:
    sw a0, 24(s2)
    li a0, 1
    j Ljtc_ret
Ljtc_fail:
    li a0, 0
Ljtc_ret:
    lw s2, 16(sp)
    lw s1, 20(sp)
    lw s0, 24(sp)
    lw ra, 28(sp)
    addi sp, sp, 32
    ret

.globl pm_sse_parse_line
.p2align 2
pm_sse_parse_line:
    addi sp, sp, -32
    sw ra, 28(sp)
    sw s0, 24(sp)
    sw s1, 20(sp)
    sw s2, 16(sp)
    mv s0, a0
    mv s1, a1
    mv s2, a2

    sw zero, 0(s2)
    sw s0, 4(s2)
    sw zero, 8(s2)
    sw zero, 12(s2)

Lsse_trim:
    beqz s1, Lsse_empty
    add t0, s0, s1
    lbu t1, -1(t0)
    li t2, 10
    beq t1, t2, Lsse_trim_dec
    li t2, 13
    beq t1, t2, Lsse_trim_dec
    j Lsse_check
Lsse_trim_dec:
    addi s1, s1, -1
    j Lsse_trim

Lsse_empty:
    li a0, 0
    sw a0, 0(s2)
    j Lsse_ret

Lsse_check:
    lbu t0, 0(s0)
    li t1, 0x3a
    bne t0, t1, Lsse_try_data
    li a0, 4
    sw a0, 0(s2)
    addi t2, s0, 1
    sw t2, 4(s2)
    addi t3, s1, -1
    sw t3, 8(s2)
    j Lsse_ret

Lsse_try_data:
    li t0, 5
    bltu s1, t0, Lsse_try_event
    mv a0, s0
    la a1, Lsse_pfx_data
    li a2, 5
    call pm_memcmp
    bnez a0, Lsse_try_event
    addi t1, s0, 5
    addi t2, s1, -5
    beqz t2, Lsse_data_set
    lbu t3, 0(t1)
    li t4, 0x20
    bne t3, t4, Lsse_data_set
    addi t1, t1, 1
    addi t2, t2, -1
Lsse_data_set:
    sw t1, 4(s2)
    sw t2, 8(s2)
    li t4, 6
    bne t2, t4, Lsse_is_data
    mv a0, t1
    la a1, Lsse_done_tok
    li a2, 6
    call pm_memcmp
    bnez a0, Lsse_is_data
    li a0, 3
    sw a0, 0(s2)
    j Lsse_ret
Lsse_is_data:
    li a0, 1
    sw a0, 0(s2)
    j Lsse_ret

Lsse_try_event:
    li t0, 6
    bltu s1, t0, Lsse_other
    mv a0, s0
    la a1, Lsse_pfx_event
    li a2, 6
    call pm_memcmp
    bnez a0, Lsse_other
    addi t1, s0, 6
    addi t2, s1, -6
    beqz t2, Lsse_evt_set
    lbu t3, 0(t1)
    li t4, 0x20
    bne t3, t4, Lsse_evt_set
    addi t1, t1, 1
    addi t2, t2, -1
Lsse_evt_set:
    sw t1, 4(s2)
    sw t2, 8(s2)
    li a0, 2
    sw a0, 0(s2)
    j Lsse_ret

Lsse_other:
    sw s0, 4(s2)
    sw s1, 8(s2)
    li a0, 5
    sw a0, 0(s2)
Lsse_ret:
    lw s2, 16(sp)
    lw s1, 20(sp)
    lw s0, 24(sp)
    lw ra, 28(sp)
    addi sp, sp, 32
    ret

.globl pm_sse_feed
.p2align 2
pm_sse_feed:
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
    mv s3, a3
    mv s4, a4

Lfeed_loop:
    beqz s2, Lfeed_done
    lbu t0, 0(s1)
    addi s1, s1, 1
    addi s2, s2, -1
    li t1, 10
    beq t0, t1, Lfeed_flush_line
    lw t2, 0(s0)
    li t3, 511
    bgeu t2, t3, Lfeed_loop
    addi t4, s0, 16
    add t4, t4, t2
    sb t0, 0(t4)
    addi t2, t2, 1
    sw t2, 0(s0)
    j Lfeed_loop

Lfeed_flush_line:
    lw a1, 0(s0)
    addi a0, s0, 16
    add t4, a0, a1
    sb zero, 0(t4)
    sw zero, 0(s0)
    mv a2, sp
    call pm_sse_parse_line
    lw t0, 4(s0)
    addi t0, t0, 1
    sw t0, 4(s0)
    li t1, 1
    bne a0, t1, Lfeed_chk_done
    lw t0, 8(s0)
    addi t0, t0, 1
    sw t0, 8(s0)
    j Lfeed_cb
Lfeed_chk_done:
    li t1, 3
    bne a0, t1, Lfeed_cb
    li t0, 1
    sw t0, 12(s0)
Lfeed_cb:
    beqz s3, Lfeed_loop
    mv a0, sp
    mv a1, s4
    jalr ra, s3, 0
    j Lfeed_loop

Lfeed_done:
    lw s4, 24(sp)
    lw s3, 28(sp)
    lw s2, 32(sp)
    lw s1, 36(sp)
    lw s0, 40(sp)
    lw ra, 44(sp)
    addi sp, sp, 48
    ret

.section .rodata
Lkey_name:
    .asciz "name"
Lkey_id:
    .asciz "id"
Lkey_input:
    .asciz "input"
Lkey_arguments:
    .asciz "arguments"
Lsse_pfx_data:
    .ascii "data:"
Lsse_pfx_event:
    .ascii "event:"
Lsse_done_tok:
    .ascii "[DONE]"

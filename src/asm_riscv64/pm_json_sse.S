.text

.globl pm_neon_json_scan
.p2align 2
pm_neon_json_scan:
    li a4, 0
    li a5, 0
    li a6, 0
    li a7, 0
Ljs_loop:
    bgeu a5, a1, Ljs_done
    add t0, a0, a5
    lbu t1, 0(t0)
    bnez a6, Ljs_instr
    li t2, 0x22
    beq t1, t2, Ljs_open_str
    li t2, 0x7b
    beq t1, t2, Ljs_emit
    li t2, 0x7d
    beq t1, t2, Ljs_emit
    li t2, 0x5b
    beq t1, t2, Ljs_emit
    li t2, 0x5d
    beq t1, t2, Ljs_emit
    li t2, 0x3a
    beq t1, t2, Ljs_emit
    li t2, 0x2c
    beq t1, t2, Ljs_emit
    addi a5, a5, 1
    j Ljs_loop
Ljs_open_str:
    li a6, 1
    li a7, 0
    j Ljs_emit
Ljs_instr:
    bnez a7, Ljs_clear_esc
    li t2, 0x5c
    beq t1, t2, Ljs_set_esc
    li t2, 0x22
    bne t1, t2, Ljs_next
    li a6, 0
    j Ljs_emit
Ljs_set_esc:
    li a7, 1
    addi a5, a5, 1
    j Ljs_loop
Ljs_clear_esc:
    li a7, 0
Ljs_next:
    addi a5, a5, 1
    j Ljs_loop
Ljs_emit:
    bgeu a4, a3, Ljs_next
    slli t0, a4, 2
    add t0, a2, t0
    sw a5, 0(t0)
    addi a4, a4, 1
    addi a5, a5, 1
    j Ljs_loop
Ljs_done:
    mv a0, a4
    ret

.globl pm_neon_sse_scan_line
.p2align 2
pm_neon_sse_scan_line:
    li a2, 0x0a
    li a3, 0x0d
    j l_scan_pair

.globl pm_neon_json_str_end
.p2align 2
pm_neon_json_str_end:
    li a2, 0x22
    li a3, 0x5c
l_scan_pair:
    li t0, 0
Lsl_loop:
    bgeu t0, a1, Lsl_none
    add t1, a0, t0
    lbu t2, 0(t1)
    beq t2, a2, Lsl_found
    beq t2, a3, Lsl_found
    addi t0, t0, 1
    j Lsl_loop
Lsl_found:
    mv a0, t0
    ret
Lsl_none:
    li a0, -1
    ret

.globl pm_json_escape_copy
.p2align 2
pm_json_escape_copy:
    li a4, 0
    li a5, 0
Ljec_loop:
    bgeu a5, a3, Ljec_done
    add t0, a2, a5
    lbu t1, 0(t0)
    li t2, 0x22
    beq t1, t2, Ljec_q
    li t2, 0x5c
    beq t1, t2, Ljec_bs
    li t2, 0x0a
    beq t1, t2, Ljec_nl
    li t2, 0x0d
    beq t1, t2, Ljec_cr
    li t2, 0x09
    beq t1, t2, Ljec_tab
    li t2, 0x20
    bltu t1, t2, Ljec_ctrl
    bgeu a4, a1, Ljec_done
    add t3, a0, a4
    sb t1, 0(t3)
    addi a4, a4, 1
    addi a5, a5, 1
    j Ljec_loop
Ljec_q:
    li t4, 0x22
    j Ljec_emit2
Ljec_bs:
    li t4, 0x5c
    j Ljec_emit2
Ljec_nl:
    li t4, 0x6e
    j Ljec_emit2
Ljec_cr:
    li t4, 0x72
    j Ljec_emit2
Ljec_tab:
    li t4, 0x74
Ljec_emit2:
    addi t5, a4, 2
    bltu a1, t5, Ljec_done
    add t3, a0, a4
    li t2, 0x5c
    sb t2, 0(t3)
    sb t4, 1(t3)
    addi a4, a4, 2
    addi a5, a5, 1
    j Ljec_loop
Ljec_ctrl:
    addi t5, a4, 6
    bltu a1, t5, Ljec_done
    add t3, a0, a4
    li t2, 0x5c
    sb t2, 0(t3)
    li t2, 0x75
    sb t2, 1(t3)
    li t2, 0x30
    sb t2, 2(t3)
    sb t2, 3(t3)
    srli t4, t1, 4
    andi t4, t4, 0x0f
    li t6, 10
    bltu t4, t6, Ljec_h1d
    addi t4, t4, 0x57
    j Ljec_h1s
Ljec_h1d:
    addi t4, t4, 0x30
Ljec_h1s:
    sb t4, 4(t3)
    andi t4, t1, 0x0f
    bltu t4, t6, Ljec_h2d
    addi t4, t4, 0x57
    j Ljec_h2s
Ljec_h2d:
    addi t4, t4, 0x30
Ljec_h2s:
    sb t4, 5(t3)
    addi a4, a4, 6
    addi a5, a5, 1
    j Ljec_loop
Ljec_done:
    mv a0, a4
    ret

.section .note.GNU-stack,"",@progbits

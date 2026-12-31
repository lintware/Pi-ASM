.include "pm_asm_abi_linux_riscv64.inc"
.include "pm_common_defs.inc"
.include "pm_common_blob_z.inc"

.section .rodata
.p2align 2
Lsha256_iv:
    .word 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a
    .word 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19
Lsha256_k:
    .word 0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5
    .word 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5
    .word 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3
    .word 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174
    .word 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc
    .word 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da
    .word 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7
    .word 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967
    .word 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13
    .word 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85
    .word 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3
    .word 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070
    .word 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5
    .word 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3
    .word 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208
    .word 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2

.text

.globl pm_str_ensure
.p2align 2
pm_str_ensure:
    lla t0, Lpm_common_bss
    ld t1, 0(t0)
    fence r, rw
    li t2, 2
    beq t1, t2, Lse_done
    li t1, PM_COMMON_BLOB_RAW_LEN
    lla t2, Lpm_common_blob_z
    li t3, PM_COMMON_BLOB_Z_LEN
    tail pm_zlib_unpack_once
Lse_done:
    ret

.globl pm_str_base
.p2align 2
pm_str_base:
    lla a0, Lpm_common_bss
    ret

.globl pm_sp
.p2align 2
pm_sp:
    lla t0, Lpm_common_bss
    slli a0, a0, 32
    srli a0, a0, 32
    add a0, t0, a0
    ret

.globl pm_sp1
.p2align 2
pm_sp1:
    lla t0, Lpm_common_bss
    slli a1, a1, 32
    srli a1, a1, 32
    add a1, t0, a1
    ret

.globl pm_senv
.p2align 2
pm_senv:
    lla t0, Lpm_common_bss
    slli a0, a0, 32
    srli a0, a0, 32
    add a0, t0, a0
    tail getenv

.globl pm_scmp
.p2align 2
pm_scmp:
    lla t0, Lpm_common_bss
    slli a1, a1, 32
    srli a1, a1, 32
    add a1, t0, a1
    tail strcmp

.globl pm_sstrstr
.p2align 2
pm_sstrstr:
    lla t0, Lpm_common_bss
    slli a1, a1, 32
    srli a1, a1, 32
    add a1, t0, a1
    tail strstr

.globl pm_bcs
.p2align 2
pm_bcs:
    lla t0, Lpm_common_bss
    slli a1, a1, 32
    srli a1, a1, 32
    add a1, t0, a1
    tail pm_buf_append_cstr

.globl pm_bcs_cstr
.p2align 2
pm_bcs_cstr:
    mv t0, ra
    call pm_pro_22m
    call pm_bcs
    mv a0, s1
    mv a1, s3
    call pm_buf_append_cstr
    tail pm_ep_22

.globl pm_bcs19
.p2align 2
pm_bcs19:
    mv a0, s1
    tail pm_bcs

.globl pm_bch19
.p2align 2
pm_bch19:
    mv a0, s1
    tail pm_buf_append_char

.globl pm_bkv19
.p2align 2
pm_bkv19:
    mv a0, s1
    tail pm_bkv

.globl pm_bkvn19
.p2align 2
pm_bkvn19:
    mv a0, s1
    tail pm_bkvn

.globl pm_comma19
.p2align 2
pm_comma19:
    mv a0, s1
    tail pm_comma

.globl pm_jemit19
.p2align 2
pm_jemit19:
    mv a0, s1
    tail pm_jemit

.globl pm_bkvn19_c
.p2align 2
pm_bkvn19_c:
    mv t0, ra
    call pm_pro_20
    call pm_bkvn19
Lpb19_cb:
    li a1, 0x7d
    call pm_bch19
    tail pm_ep_20

.globl pm_bkv19_c
.p2align 2
pm_bkv19_c:
    mv t0, ra
    call pm_pro_20
    call pm_bkv19
    j Lpb19_cb

.globl pm_jog
.p2align 2
pm_jog:
    lla t0, Lpm_common_bss
    slli a1, a1, 32
    srli a1, a1, 32
    add a1, t0, a1
    tail pm_json_obj_get

.globl pm_jgs
.p2align 2
pm_jgs:
    lla t0, Lpm_common_bss
    slli a1, a1, 32
    srli a1, a1, 32
    add a1, t0, a1
    tail pm_json_get_str

.globl pm_jgn
.p2align 2
pm_jgn:
    lla t0, Lpm_common_bss
    slli a1, a1, 32
    srli a1, a1, 32
    add a1, t0, a1
    tail pm_json_get_num

.globl pm_jgb
.p2align 2
pm_jgb:
    lla t0, Lpm_common_bss
    slli a1, a1, 32
    srli a1, a1, 32
    add a1, t0, a1
    tail pm_json_get_bool

.globl pm_snpr_id
.p2align 2
pm_snpr_id:
    lla t0, Lpm_common_bss
    slli a2, a2, 32
    srli a2, a2, 32
    add a2, t0, a2
    tail snprintf

.globl pm_buf_fmt_id
.p2align 2
pm_buf_fmt_id:
    lla t0, Lpm_common_bss
    slli a1, a1, 32
    srli a1, a1, 32
    add a1, t0, a1
    tail pm_buf_append_fmt

.globl pm_dprintf_id
.p2align 2
pm_dprintf_id:
    lla t0, Lpm_common_bss
    slli a1, a1, 32
    srli a1, a1, 32
    add a1, t0, a1
    tail dprintf

.globl pm_cstr_next
.p2align 2
pm_cstr_next:
    lbu t0, 0(a0)
    addi a0, a0, 1
    bnez t0, pm_cstr_next
    ret

.globl pm_str_eq_c
.p2align 2
pm_str_eq_c:
    li a3, 0
Lpsec_l:
    add t0, a2, a3
    lbu a4, 0(t0)
    beqz a4, Lpsec_e
    bgeu a3, a1, Lpsec_n
    add t0, a0, a3
    lbu a5, 0(t0)
    bne a4, a5, Lpsec_n
    addi a3, a3, 1
    j Lpsec_l
Lpsec_e:
    xor t0, a3, a1
    seqz a0, t0
    ret
Lpsec_n:
    li a0, 0
    ret

.globl pm_seq
.p2align 2
pm_seq:
    lla t0, Lpm_common_bss
    slli a2, a2, 32
    srli a2, a2, 32
    add a2, t0, a2
    tail pm_str_eq_c

.globl pm_ends_with
.p2align 2
pm_ends_with:
    mv t0, a2
Lpew_sl:
    lbu t1, 0(t0)
    addi t0, t0, 1
    bnez t1, Lpew_sl
    sub t0, t0, a2
    addi t0, t0, -1
    bltu a1, t0, Lpew_no
    sub t1, a1, t0
    add a0, a0, t1
    mv a1, t0
    tail pm_str_eq_c
Lpew_no:
    li a0, 0
    ret

.globl pm_sends
.p2align 2
pm_sends:
    lla t0, Lpm_common_bss
    slli a2, a2, 32
    srli a2, a2, 32
    add a2, t0, a2
    tail pm_ends_with

.globl pm_starts_with
.p2align 2
pm_starts_with:
    li t0, 0
Lpsw_l:
    add t1, a1, t0
    lbu t2, 0(t1)
    beqz t2, Lpsw_yes
    add t1, a0, t0
    lbu t3, 0(t1)
    bne t2, t3, Lpsw_no
    addi t0, t0, 1
    j Lpsw_l
Lpsw_yes:
    li a0, 1
    ret
Lpsw_no:
    li a0, 0
    ret

.globl pm_sstarts
.p2align 2
pm_sstarts:
    lla t0, Lpm_common_bss
    slli a1, a1, 32
    srli a1, a1, 32
    add a1, t0, a1
    tail pm_starts_with

.globl pm_has_crlf
.p2align 2
pm_has_crlf:
    beqz a0, Lphc_no
Lphc_l:
    lbu t0, 0(a0)
    addi a0, a0, 1
    beqz t0, Lphc_no
    li t1, 0x0d
    beq t0, t1, Lphc_yes
    li t1, 0x0a
    bne t0, t1, Lphc_l
Lphc_yes:
    li a0, 1
    ret
Lphc_no:
    li a0, 0
    ret

.globl pm_is_alnum
.p2align 2
pm_is_alnum:
    andi a0, a0, 0xff
    addi t0, a0, -0x61
    li t1, 26
    bltu t0, t1, Lpia_yes
    addi t0, a0, -0x41
    bltu t0, t1, Lpia_yes
    addi t0, a0, -0x30
    li t1, 10
    sltu a0, t0, t1
    ret
Lpia_yes:
    li a0, 1
    ret

.globl pm_b64_val
.p2align 2
pm_b64_val:
    andi a0, a0, 0xff
    addi t0, a0, -0x41
    li t1, 26
    bgeu t0, t1, Lpb64_lo
    mv a0, t0
    ret
Lpb64_lo:
    addi t0, a0, -0x61
    bgeu t0, t1, Lpb64_dig
    addi a0, t0, 26
    ret
Lpb64_dig:
    addi t0, a0, -0x30
    li t1, 10
    bgeu t0, t1, Lpb64_sym
    addi a0, t0, 52
    ret
Lpb64_sym:
    li t1, 0x2b
    beq a0, t1, Lpb64_62
    li t1, 0x2d
    beq a0, t1, Lpb64_62
    li t1, 0x2f
    beq a0, t1, Lpb64_63
    li t1, 0x5f
    beq a0, t1, Lpb64_63
    li t1, 0x3d
    beq a0, t1, Lpb64_eq
    li a0, -1
    ret
Lpb64_eq:
    li a0, -2
    ret
Lpb64_62:
    li a0, 62
    ret
Lpb64_63:
    li a0, 63
    ret

.globl pm_str_table_match
.p2align 2
pm_str_table_match:
    lla t0, Lpm_common_bss
    slli a2, a2, 32
    srli a2, a2, 32
    add a2, t0, a2
    li t0, 0
Lpstm_next:
    lbu t1, 0(a2)
    beqz t1, Lpstm_no
    li t2, 0
Lpstm_cmp:
    add t5, a2, t2
    lbu t3, 0(t5)
    beq t2, a1, Lpstm_end
    add t5, a0, t2
    lbu t4, 0(t5)
    beqz t4, Lpstm_end
    bne t3, t4, Lpstm_sk
    addi t2, t2, 1
    j Lpstm_cmp
Lpstm_end:
    bnez t3, Lpstm_sk
    beq t2, a1, Lpstm_hit
    add t5, a0, t2
    lbu t4, 0(t5)
    beqz t4, Lpstm_hit
Lpstm_sk:
    lbu t1, 0(a2)
    addi a2, a2, 1
    bnez t1, Lpstm_sk
    addi t0, t0, 1
    j Lpstm_next
Lpstm_no:
    li a0, -1
    ret
Lpstm_hit:
    mv a0, t0
    ret

.globl pm_cstr_table_match
.p2align 2
pm_cstr_table_match:
    mv a2, a1
    li a1, -1
    tail pm_str_table_match

.globl pm_cstr_pfx_match
.p2align 2
pm_cstr_pfx_match:
    lla t0, Lpm_common_bss
    slli a1, a1, 32
    srli a1, a1, 32
    add a2, t0, a1
    li t0, 0
Lpcpm_next:
    lbu t1, 0(a2)
    beqz t1, Lpcpm_no
    li t2, 0
Lpcpm_cmp:
    add t5, a2, t2
    lbu t3, 0(t5)
    beqz t3, Lpcpm_hit
    add t5, a0, t2
    lbu t4, 0(t5)
    bne t3, t4, Lpcpm_sk
    addi t2, t2, 1
    j Lpcpm_cmp
Lpcpm_sk:
    lbu t1, 0(a2)
    addi a2, a2, 1
    bnez t1, Lpcpm_sk
    addi t0, t0, 1
    j Lpcpm_next
Lpcpm_no:
    li a0, -1
    ret
Lpcpm_hit:
    add a1, a0, t2
    mv a0, t0
    ret

.globl pm_buf_jstr_cstr
.p2align 2
pm_buf_jstr_cstr:
    bnez a1, Lpbjc_l0
    lla t0, Lpm_common_bss
    li t1, CS_EMPTY
    add a1, t0, t1
Lpbjc_l0:
    mv a2, a1
Lpbjc_l1:
    lbu t0, 0(a2)
    addi a2, a2, 1
    bnez t0, Lpbjc_l1
    sub a2, a2, a1
    addi a2, a2, -1
    tail pm_buf_append_json_str

.globl pm_bkv
.p2align 2
pm_bkv:
    mv t0, ra
    call pm_pro_22m
    call pm_bcs
    mv a0, s1
    mv a1, s3
    call pm_buf_jstr_cstr
    tail pm_ep_22

.globl pm_buf_jstrn
.p2align 2
pm_buf_jstrn:
    bnez a1, Lpbjn_go
    lla t0, Lpm_common_bss
    li t1, CS_EMPTY
    add a1, t0, t1
    li a2, 0
Lpbjn_go:
    tail pm_buf_append_json_str

.globl pm_bkvn
.p2align 2
pm_bkvn:
    mv t0, ra
    call pm_pro_22m
    call pm_bcs
    mv a0, s1
    mv a1, s3
    mv a2, s4
    call pm_buf_jstrn
    tail pm_ep_22

.globl pm_buf_set
.p2align 2
pm_buf_set:
    mv t0, ra
    call pm_pro_22m
    call pm_buf_clear
    mv a0, s1
    mv a1, s2
    mv a2, s3
    call pm_buf_append
    tail pm_ep_22

.globl pm_buf_init_n
.p2align 2
pm_buf_init_n:
    mv t0, ra
    call pm_pro_22m
Lpbin_l:
    beqz s2, Lpbin_d
    mv a0, s1
    mv a1, s3
    call pm_buf_init
    addi s1, s1, SZ_PM_BUF
    addiw s2, s2, -1
    j Lpbin_l
Lpbin_d:
    tail pm_ep_22

.globl pm_buf_free_n
.p2align 2
pm_buf_free_n:
    mv t0, ra
    call pm_pro_20m
Lpbfn_l:
    beqz s2, Lpbfn_d
    mv a0, s1
    call pm_buf_free
    addi s1, s1, SZ_PM_BUF
    addiw s2, s2, -1
    j Lpbfn_l
Lpbfn_d:
    tail pm_ep_20

.globl pm_buf_strip_char
.p2align 2
pm_buf_strip_char:
    andi a1, a1, 0xff
Lpbsc_l:
    ld t0, OFF_BUF_DATA(a0)
    ld t1, OFF_BUF_LEN(a0)
    beqz t1, Lpbsc_d
    addi t2, t1, -1
    add t3, t0, t2
    lbu t4, 0(t3)
    bne t4, a1, Lpbsc_d
    sb zero, 0(t3)
    sd t2, OFF_BUF_LEN(a0)
    j Lpbsc_l
Lpbsc_d:
    ret

.globl pm_comma
.p2align 2
pm_comma:
    ld t0, 0(a1)
    li t1, 1
    sd t1, 0(a1)
    beqz t0, Lpcom_r
    li a1, 0x2c
    tail pm_buf_append_char
Lpcom_r:
    ret

.globl pm_strcpy_n
.p2align 2
pm_strcpy_n:
    li t0, 0
Lpscn_l:
    bgeu t0, a2, Lpscn_z
    add t1, a1, t0
    lbu t2, 0(t1)
    add t3, a0, t0
    sb t2, 0(t3)
    beqz t2, Lpscn_r
    addi t0, t0, 1
    j Lpscn_l
Lpscn_z:
    add t3, a0, t0
    sb zero, 0(t3)
Lpscn_r:
    ret

.globl pm_zero_free
.p2align 2
pm_zero_free:
    beqz a0, Lpzf_r
    mv t0, ra
    call pm_pro_20m
    call pm_zero
    mv a0, s1
    call free
    tail pm_ep_20
Lpzf_r:
    ret

.globl pm_jgs_to_buf
.p2align 2
pm_jgs_to_buf:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -16
    mv a2, sp
    call pm_jgs
    beqz a0, Lpjtb_no
    ld a1, 0(sp)
    ld a2, 8(sp)
    andi t0, s4, 1
    beqz t0, Lpjtb_go
    beqz a2, Lpjtb_no
Lpjtb_go:
    mv a0, s3
    andi t0, s4, 2
    beqz t0, Lpjtb_app
    call pm_buf_set
    j Lpjtb_yes
Lpjtb_app:
    call pm_buf_append
Lpjtb_yes:
    tail pm_ep_22_1
Lpjtb_no:
    tail pm_ep_22_0

.globl pm_jgn_i64
.p2align 2
pm_jgn_i64:
    mv t0, ra
    call pm_pro_20
    addi sp, sp, -16
    mv a2, sp
    call pm_jgn
    beqz a0, Lpjni_z
    fld fa0, 0(sp)
    fcvt.l.d a0, fa0, rtz
    tail pm_ep_20
Lpjni_z:
    tail pm_ep_20_0

.globl pm_jgn_u64_tbl
.p2align 2
pm_jgn_u64_tbl:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -16
    mv a0, s2
    call pm_sp
    mv s2, a0
Lpjut_l:
    lbu t0, 0(s2)
    beqz t0, Lpjut_d
    mv a0, s1
    mv a1, s2
    mv a2, sp
    call pm_json_get_num
    li t0, 0
    beqz a0, Lpjut_st
    fld fa0, 0(sp)
    fcvt.lu.d t0, fa0, rtz
Lpjut_st:
    sd t0, 0(s3)
    addi s3, s3, 8
    mv a0, s2
    call pm_cstr_next
    mv s2, a0
    j Lpjut_l
Lpjut_d:
    tail pm_ep_22

.globl pm_find_last_role
.p2align 2
pm_find_last_role:
    mv t0, a1
    li t1, SZ_PM_MSG
Lpflr_l:
    beqz t0, Lpflr_no
    addi t0, t0, -1
    mul t2, t0, t1
    add t2, a0, t2
    lw t3, OFF_MSG_ROLE(t2)
    sext.w t4, a2
    bne t3, t4, Lpflr_l
    mv a0, t0
    ret
Lpflr_no:
    li a0, -1
    ret

.globl pm_jemit
.p2align 2
pm_jemit:
    mv t0, ra
    call pm_pro_22m
    mv a0, s2
    call pm_sp
    mv s2, a0
Lpje_l:
    lbu s4, 0(s2)
    addi s2, s2, 1
    beqz s4, Lpje_d
    mv a0, s1
    li t0, 1
    bne s4, t0, Lpje_not1
    lbu t1, 0(s2)
    lbu t2, 1(s2)
    addi s2, s2, 2
    slli t2, t2, 8
    or a1, t1, t2
    call pm_bcs
    j Lpje_l
Lpje_not1:
    lbu t1, 0(s2)
    addi s2, s2, 1
    li t0, 2
    bne s4, t0, Lpje_slot
    mv a1, t1
    call pm_buf_append_char
    j Lpje_l
Lpje_slot:
    slli t2, t1, 3
    add t2, s3, t2
    ld a1, 0(t2)
    li t0, 3
    bne s4, t0, Lpje_c4
    call pm_buf_jstr_cstr
    j Lpje_l
Lpje_c4:
    li t0, 4
    bne s4, t0, Lpje_c5
    ld a2, 8(t2)
    call pm_buf_jstrn
    j Lpje_l
Lpje_c5:
    li t0, 5
    bne s4, t0, Lpje_c6
    call pm_buf_append_u64
    j Lpje_l
Lpje_c6:
    li t0, 6
    bne s4, t0, Lpje_c7
    ld a2, 8(t2)
    call pm_buf_append
    j Lpje_l
Lpje_c7:
    li t0, 7
    bne s4, t0, Lpje_c8
    call pm_buf_append_cstr
    j Lpje_l
Lpje_c8:
    li t0, 8
    bne s4, t0, Lpje_c9
    call pm_bcs
    j Lpje_l
Lpje_c9:
    call pm_sp1
    mv a0, s1
    call pm_buf_jstr_cstr
    j Lpje_l
Lpje_d:
    tail pm_ep_22

.globl pm_buf_strip_slash
.p2align 2
pm_buf_strip_slash:
    li a1, 0x2f
    tail pm_buf_strip_char

.globl pm_buf_zero_free
.p2align 2
pm_buf_zero_free:
    mv t0, ra
    call pm_pro_20m
    ld a0, OFF_BUF_DATA(s1)
    ld a1, OFF_BUF_LEN(s1)
    beqz a0, Lpbzf_f
    call pm_zero
Lpbzf_f:
    mv a0, s1
    call pm_buf_free
    tail pm_ep_20

.globl pm_load_image_b64
.p2align 2
pm_load_image_b64:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -144
    li s6, 0
    mv a0, s1
    li a1, (SYS_O_RDONLY | SYS_O_NONBLOCK | SYS_O_NOFOLLOW)
    call open
    bltz a0, Lplib_fail
    mv s4, a0
    mv a1, sp
    call fstat
    bnez a0, Lplib_close
    lwu t0, OFF_STAT_MODE(sp)
    li t1, SYS_S_IFMT
    and t0, t0, t1
    li t1, SYS_S_IFREG
    bne t0, t1, Lplib_close
    ld s5, OFF_STAT_SIZE(sp)
    li t0, 8
    bltu s5, t0, Lplib_close
    li t0, 0x300000
    bltu t0, s5, Lplib_close
    slli t0, s5, 1
    add a0, s5, t0
    addi a0, a0, 16
    call malloc
    mv s6, a0
    beqz s6, Lplib_close
    mv a0, s4
    mv a1, s6
    addi a2, s5, 1
    call read
    bne a0, s5, Lplib_close
    mv a0, s4
    call close
    ld t0, 0(s6)
    li t1, 0x0a1a0a0d474e5089
    li s7, 0
    beq t0, t1, Lplib_valid
    li t2, 0xffffff
    and t0, t0, t2
    li t1, 0xffd8ff
    bne t0, t1, Lplib_free
    li s7, 1
Lplib_valid:
    sw s7, 0(s3)
    li a0, RS_BASE64
    call pm_sp
    mv t0, s6
    add t1, s6, s5
    sb zero, 0(t1)
    sb zero, 1(t1)
    sb zero, 2(t1)
    sb zero, 3(t1)
    addi a1, t1, 4
    mv t2, a1
Lplib_enc:
    lbu t3, 0(t0)
    lbu t4, 1(t0)
    lbu t5, 2(t0)
    addi t0, t0, 3
    slli t3, t3, 16
    slli t4, t4, 8
    or t3, t3, t4
    or t3, t3, t5
    srli t4, t3, 18
    andi t4, t4, 63
    add t5, a0, t4
    lbu t5, 0(t5)
    sb t5, 0(t2)
    srli t4, t3, 12
    andi t4, t4, 63
    add t5, a0, t4
    lbu t5, 0(t5)
    sb t5, 1(t2)
    srli t4, t3, 6
    andi t4, t4, 63
    add t5, a0, t4
    lbu t5, 0(t5)
    sb t5, 2(t2)
    andi t4, t3, 63
    add t5, a0, t4
    lbu t5, 0(t5)
    sb t5, 3(t2)
    addi t2, t2, 4
    bltu t0, t1, Lplib_enc
    beq t0, t1, Lplib_app
    li t3, 61
    sb t3, -1(t2)
    addi t0, t0, -1
    beq t0, t1, Lplib_app
    sb t3, -2(t2)
Lplib_app:
    sub a2, t2, a1
    mv a0, s2
    call pm_buf_append
    mv a0, s6
    call free
    tail pm_ep_28_0
Lplib_close:
    mv a0, s4
    call close
Lplib_free:
    mv a0, s6
    call free
Lplib_fail:
    tail pm_ep_28_1

.globl pm_emit_tool_schema
.p2align 2
pm_emit_tool_schema:
    mv t0, ra
    call pm_pro_26m
    li a1, RS_SC_HEAD
    call pm_bcs19
    beqz s2, Lpets_close
    ld s7, OFF_TDEF_NAME(s2)
    beqz s7, Lpets_close
    li a0, RS_SCHEMA_TBL
    call pm_sp
    mv s3, a0
Lpets_find:
    lbu t0, 0(s3)
    beqz t0, Lpets_custom
    mv a0, s7
    mv a1, s3
    call strcmp
    mv s4, a0
    mv a0, s3
    call pm_cstr_next
    mv s3, a0
    beqz s4, Lpets_props
Lpets_skip:
    lbu t0, 0(s3)
    beqz t0, Lpets_skip1
    mv a0, s3
    call pm_cstr_next
    mv s3, a0
    j Lpets_skip
Lpets_skip1:
    addi s3, s3, 1
    j Lpets_find
Lpets_props:
    mv s4, s3
    li s5, 0
Lpets_ploop:
    lbu s6, 0(s3)
    beqz s6, Lpets_pend
    beqz s5, Lpets_p0
    li a1, 0x2c
    call pm_bch19
Lpets_p0:
    li s5, 1
    mv s7, s3
    li s8, RS_TY_STR
    li a0, RS_RTY_TBL
    call pm_sp
    mv t0, a0
    li t1, 0
Lpets_tchk:
    add t2, t0, t1
    lbu t3, 0(t2)
    beq s6, t3, Lpets_thit
    addi t1, t1, 1
    li t4, 4
    bltu t1, t4, Lpets_tchk
    j Lpets_p_emit
Lpets_thit:
    addi s7, s3, 1
    addi t0, t0, 4
    slli t2, t1, 1
    add t2, t0, t2
    lbu t3, 0(t2)
    lbu t4, 1(t2)
    slli t4, t4, 8
    or s8, t3, t4
Lpets_p_emit:
    mv a0, s1
    mv a1, s7
    call pm_buf_jstr_cstr
    mv a1, s8
    call pm_bcs19
    mv a0, s3
    call pm_cstr_next
    mv s3, a0
    j Lpets_ploop
Lpets_pend:
    li a1, 0x7d
    call pm_bch19
    mv s3, s4
    li s5, 0
Lpets_rloop:
    lbu s6, 0(s3)
    beqz s6, Lpets_rend
    li t0, 0x2a
    bne s6, t0, Lpets_rnext
    li a1, RS_SC_REQ
    beqz s5, Lpets_req0
    li a1, RS_COMMA
Lpets_req0:
    li s5, 1
    addi a2, s3, 1
    call pm_bkv19
Lpets_rnext:
    mv a0, s3
    call pm_cstr_next
    mv s3, a0
    j Lpets_rloop
Lpets_rend:
    beqz s5, Lpets_fin
    li a1, 0x5d
    call pm_bch19
    j Lpets_fin
Lpets_custom:
    ld s4, OFF_TDEF_REQ_CNT(s2)
    beqz s4, Lpets_close
    li t0, 8
    bleu s4, t0, Lpets_cok
    mv s4, t0
Lpets_cok:
    li s6, 0
Lpets_cpass:
    li s5, 0
Lpets_cloop:
    bgeu s5, s4, Lpets_cend
    beqz s5, Lpets_c0
    li a1, 0x2c
    call pm_bch19
Lpets_c0:
    addi t0, s2, OFF_TDEF_REQ
    slli t1, s5, 3
    add t0, t0, t1
    ld a1, 0(t0)
    mv a0, s1
    call pm_buf_jstr_cstr
    bnez s6, Lpets_cnx
    li a1, RS_TY_STR
    call pm_bcs19
Lpets_cnx:
    addi s5, s5, 1
    j Lpets_cloop
Lpets_cend:
    bnez s6, Lpets_crend
    li a1, 0x7d
    call pm_bch19
    li a1, RS_SC_REQ
    call pm_bcs19
    li s6, 1
    j Lpets_cpass
Lpets_crend:
    li a1, 0x5d
    call pm_bch19
    j Lpets_fin
Lpets_close:
    li a1, 0x7d
    call pm_bch19
Lpets_fin:
    li a1, 0x7d
    call pm_bch19
    tail pm_ep_26

.p2align 2
l_rd_u16:
    lbu t0, 0(a0)
    lbu t1, 1(a0)
    slli t1, t1, 8
    or a1, t0, t1
    ret

.globl pm_emit_tools_json
.p2align 2
pm_emit_tools_json:
    beqz a1, Lpetj_ret
    ld a1, OFF_PCFG_TOOLS(a1)
    beqz a1, Lpetj_ret
    li t0, OFF_TREG_COUNT
    add t0, a1, t0
    ld t0, 0(t0)
    beqz t0, Lpetj_ret
    mv t0, ra
    call pm_pro_26m
    mv a0, s3
    call pm_sp
    mv s3, a0
    li t0, OFF_TREG_COUNT
    add t0, s2, t0
    ld s4, 0(t0)
    mv a0, s3
    call l_rd_u16
    call pm_bcs19
    li s5, 0
Lpetj_l:
    bgeu s5, s4, Lpetj_end
    beqz s5, Lpetj_nc
    li a1, 0x2c
    call pm_bch19
Lpetj_nc:
    addi s6, s2, OFF_TREG_TOOLS
    slli t0, s5, 7
    add s6, s6, t0
    addi a0, s3, 2
    call l_rd_u16
    ld a2, OFF_TDEF_NAME(s6)
    call pm_bkv19
    ld a2, OFF_TDEF_DESC(s6)
    bnez a2, Lpetj_hasd
    ld a2, OFF_TDEF_NAME(s6)
Lpetj_hasd:
    addi a0, s3, 4
    call l_rd_u16
    call pm_bkv19
    addi a0, s3, 6
    call l_rd_u16
    call pm_bcs19
    mv a0, s1
    mv a1, s6
    call pm_emit_tool_schema
    addi a0, s3, 8
    call l_rd_u16
    call pm_bcs19
    addi s5, s5, 1
    j Lpetj_l
Lpetj_end:
    addi a0, s3, 10
    call l_rd_u16
    call pm_bcs19
    tail pm_ep_26
Lpetj_ret:
    ret

.globl pm_collect_sys
.p2align 2
pm_collect_sys:
    mv t0, ra
    call pm_pro_28m
    beqz s2, Lpcs_msgs
    ld s6, OFF_PCFG_SYS(s2)
    beqz s6, Lpcs_msgs
    lbu t0, 0(s6)
    beqz t0, Lpcs_msgs
    mv a0, s1
    mv a1, s6
    call pm_buf_append_cstr
Lpcs_msgs:
    li s6, 0
Lpcs_loop:
    bgeu s6, s4, Lpcs_done
    li t0, SZ_PM_MSG
    mul t0, s6, t0
    add s7, s3, t0
    lw t1, OFF_MSG_ROLE(s7)
    bnez t1, Lpcs_nx
    ld s8, OFF_MSG_TEXT(s7)
    ld s9, OFF_MSG_TEXT_LEN(s7)
    beqz s8, Lpcs_nx
    beqz s9, Lpcs_nx
    ld t2, OFF_BUF_LEN(s1)
    beqz t2, Lpcs_app
    bne t2, s9, Lpcs_nl
    ld a0, OFF_BUF_DATA(s1)
    mv a1, s8
    mv a2, s9
    call memcmp
    beqz a0, Lpcs_nx
Lpcs_nl:
    mv a0, s1
    li a1, RS_NL2
    call pm_bcs
Lpcs_app:
    mv a0, s1
    mv a1, s8
    mv a2, s9
    call pm_buf_append
Lpcs_nx:
    addi s6, s6, 1
    j Lpcs_loop
Lpcs_done:
    tail pm_ep_28

.globl pm_append_raw_json
.p2align 2
pm_append_raw_json:
    mv t0, ra
    call pm_pro_24m
    addi sp, sp, -48
    beqz s2, Lparj_empty
    beqz s3, Lparj_empty
    slli s4, s3, 3
    li t0, 4096
    add s4, s4, t0
    li t0, 0x1000000
    bleu s4, t0, Lparj_capok
    mv s4, t0
Lparj_capok:
    mv a0, sp
    mv a1, s4
    mv a2, s2
    mv a3, s3
    call pm_parse_json_obj
    beqz a0, Lparj_dest_empty
    mv a1, s1
    call pm_json_stringify
    mv a0, sp
    call pm_arena_destroy
    tail pm_ep_24
Lparj_dest_empty:
    mv a0, sp
    call pm_arena_destroy
Lparj_empty:
    mv a0, s1
    li a1, RS_EOBJ
    call pm_bcs
    tail pm_ep_24

.globl pm_parse_json_obj
.p2align 2
pm_parse_json_obj:
    mv t0, ra
    call pm_pro_22m
    sd zero, 0(s1)
    sd zero, 8(s1)
    sd zero, 16(s1)
    sd zero, 24(s1)
    bnez s2, Lppjo_init
    slli s2, s4, 4
    li t0, 65536
    add s2, s2, t0
Lppjo_init:
    mv a0, s1
    mv a1, s2
    call pm_arena_init
    bnez a0, Lppjo_null
    mv a0, s1
    mv a1, s3
    mv a2, s4
    li a3, 0
    call pm_json_parse
    beqz a0, Lppjo_null
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 5
    bne t0, t1, Lppjo_null
    tail pm_ep_22
Lppjo_null:
    tail pm_ep_22_0

.globl pm_hex_encode
.p2align 2
pm_hex_encode:
    mv t0, ra
    call pm_pro_22m
    li a0, OS_HEX_LO
    call pm_sp
    mv t0, a0
    li t1, 0
    li t2, 0
Lphe_l:
    bgeu t1, s2, Lphe_done
    add t3, s1, t1
    lbu t4, 0(t3)
    srli t5, t4, 4
    add t5, t0, t5
    lbu t5, 0(t5)
    add t6, s3, t2
    sb t5, 0(t6)
    addi t2, t2, 1
    andi t5, t4, 15
    add t5, t0, t5
    lbu t5, 0(t5)
    add t6, s3, t2
    sb t5, 0(t6)
    addi t2, t2, 1
    addi t1, t1, 1
    j Lphe_l
Lphe_done:
    add t6, s3, t2
    sb zero, 0(t6)
    mv a0, t2
    tail pm_ep_22

.globl pm_extract_chatgpt_acct
.p2align 2
pm_extract_chatgpt_acct:
    mv t0, ra
    call pm_pro_28m
    addi sp, sp, -64
    beqz s1, Lpeca_fail0
    beqz s3, Lpeca_fail0
    beqz s4, Lpeca_fail0
    sb zero, 0(s3)
    li s5, 0
Lpeca_d1:
    bgeu s5, s2, Lpeca_fail0
    add t0, s1, s5
    lbu t0, 0(t0)
    li t1, 0x2e
    beq t0, t1, Lpeca_f1
    addi s5, s5, 1
    j Lpeca_d1
Lpeca_f1:
    beqz s5, Lpeca_fail0
    addi s6, s5, 1
    mv s7, s6
Lpeca_d2:
    bgeu s7, s2, Lpeca_fail0
    add t0, s1, s7
    lbu t0, 0(t0)
    li t1, 0x2e
    beq t0, t1, Lpeca_f2
    addi s7, s7, 1
    j Lpeca_d2
Lpeca_f2:
    sub s5, s7, s6
    beqz s5, Lpeca_fail0
    li t0, 65536
    bltu t0, s5, Lpeca_fail0
    addi t0, s7, 1
    bgeu t0, s2, Lpeca_fail0
Lpeca_d3:
    bgeu t0, s2, Lpeca_dec
    add t1, s1, t0
    lbu t1, 0(t1)
    li t2, 0x2e
    beq t1, t2, Lpeca_fail0
    addi t0, t0, 1
    j Lpeca_d3
Lpeca_dec:
    add s6, s1, s6
    addi a0, s5, 16
    call malloc
    mv s7, a0
    beqz s7, Lpeca_fail0
    li s8, 0
    li s9, 0
    li s10, 0
    li s1, 0
Lpeca_b64:
    bgeu s8, s5, Lpeca_b64_end
    add t0, s6, s8
    lbu a0, 0(t0)
    call pm_b64_val
    li t0, -2
    beq a0, t0, Lpeca_b64_end
    bltz a0, Lpeca_free_dec
    slliw s10, s10, 6
    or s10, s10, a0
    addiw s1, s1, 6
    li t0, 8
    blt s1, t0, Lpeca_b64_nx
    addiw s1, s1, -8
    srlw t0, s10, s1
    add t1, s7, s9
    sb t0, 0(t1)
    addi s9, s9, 1
Lpeca_b64_nx:
    addi s8, s8, 1
    j Lpeca_b64
Lpeca_b64_end:
    add t1, s7, s9
    sb zero, 0(t1)
    beqz s9, Lpeca_free_dec
    addi a0, sp, 16
    li a1, 0
    mv a2, s7
    mv a3, s9
    call pm_parse_json_obj
    beqz a0, Lpeca_free_ar
    li a1, RS_JWT_CLAIM
    call pm_jog
    beqz a0, Lpeca_free_ar
    lw t0, OFF_JVAL_TYPE(a0)
    li t1, 5
    bne t0, t1, Lpeca_free_ar
    li a1, RS_JWT_ACCT
    mv a2, sp
    call pm_jgs
    beqz a0, Lpeca_free_ar
    ld s8, 0(sp)
    ld s10, 8(sp)
    beqz s8, Lpeca_free_ar
    beqz s10, Lpeca_free_ar
    bgeu s10, s4, Lpeca_free_ar
    li t0, 0
Lpeca_vchk:
    bgeu t0, s10, Lpeca_vok
    add t1, s8, t0
    lbu t1, 0(t1)
    addi t1, t1, -0x20
    li t2, 0x5f
    bgeu t1, t2, Lpeca_free_ar
    addi t0, t0, 1
    j Lpeca_vchk
Lpeca_vok:
    mv a0, s3
    mv a1, s8
    mv a2, s10
    call memcpy
    add t0, s3, s10
    sb zero, 0(t0)
    mv s5, s10
    j Lpeca_cl_ar
Lpeca_free_ar:
    li s5, 0
Lpeca_cl_ar:
    addi a0, sp, 16
    call pm_arena_zero_destroy
    j Lpeca_cl_dec
Lpeca_free_dec:
    li s5, 0
Lpeca_cl_dec:
    mv a0, s7
    mv a1, s9
    call pm_zero_free
    mv a0, s5
    tail pm_ep_28
Lpeca_fail0:
    tail pm_ep_28_0

.globl pm_scpy
.p2align 2
pm_scpy:
    beqz a2, Lpscp_done
    bnez a1, Lpscp_go
    sb zero, 0(a0)
    ret
Lpscp_go:
    addi a2, a2, -1
    li a3, 0
Lpscp_l:
    bgeu a3, a2, Lpscp_t
    add t0, a1, a3
    lbu a4, 0(t0)
    beqz a4, Lpscp_t
    add t0, a0, a3
    sb a4, 0(t0)
    addi a3, a3, 1
    j Lpscp_l
Lpscp_t:
    add t0, a0, a3
    sb zero, 0(t0)
Lpscp_done:
    ret

.globl pm_scpy_n
.p2align 2
pm_scpy_n:
    beqz a3, Lpscpn_done
    bnez a1, Lpscpn_go
    sb zero, 0(a0)
    ret
Lpscpn_go:
    addi a3, a3, -1
    bleu a2, a3, Lpscpn_lenok
    mv a2, a3
Lpscpn_lenok:
    li a4, 0
Lpscpn_l:
    bgeu a4, a2, Lpscpn_t
    add t0, a1, a4
    lbu a5, 0(t0)
    add t0, a0, a4
    sb a5, 0(t0)
    addi a4, a4, 1
    j Lpscpn_l
Lpscpn_t:
    add t0, a0, a4
    sb zero, 0(t0)
Lpscpn_done:
    ret

.globl pm_scpy_id
.p2align 2
pm_scpy_id:
    mv t1, ra
    call pm_sp1
    mv ra, t1
    tail pm_scpy

.globl pm_scasecmp
.p2align 2
pm_scasecmp:
    mv t1, ra
    call pm_sp1
    mv ra, t1
    tail strcasecmp

.globl pm_buf_zero_free_n
.p2align 2
pm_buf_zero_free_n:
    mv t0, ra
    call pm_pro_20m
Lpbzfn_l:
    beqz s2, Lpbzfn_d
    mv a0, s1
    call pm_buf_zero_free
    addi s1, s1, SZ_PM_BUF
    addiw s2, s2, -1
    j Lpbzfn_l
Lpbzfn_d:
    tail pm_ep_20

.globl pm_arena_zero_destroy
.p2align 2
pm_arena_zero_destroy:
    mv t0, ra
    call pm_pro_20m
    ld a0, OFF_ARENA_BASE(s1)
    ld a1, OFF_ARENA_CAP(s1)
    beqz a0, Lpazd_d
    beqz a1, Lpazd_d
    call pm_zero
Lpazd_d:
    mv a0, s1
    call pm_arena_destroy
    tail pm_ep_20

.p2align 2
l_sha256_init:
    lla t0, Lsha256_iv
    li t1, 0
Lsh_i:
    lw t2, 0(t0)
    sw t2, 0(a0)
    addi t0, t0, 4
    addi a0, a0, 4
    addi t1, t1, 1
    li t3, 8
    bltu t1, t3, Lsh_i
    sd zero, 64(a0)
    sw zero, 72(a0)
    ret

.p2align 2
l_sha256_transform:
    addi sp, sp, -368
    sd ra, 360(sp)
    sd s0, 352(sp)
    sd s1, 344(sp)
    sd s2, 336(sp)
    sd s3, 328(sp)
    sd s4, 320(sp)
    sd s5, 312(sp)
    sd s6, 304(sp)
    sd s7, 296(sp)
    sd s8, 288(sp)
    sd s9, 280(sp)
    sd s10, 272(sp)
    sd s11, 264(sp)
    mv s9, a0
    li t0, 0
Lsh_load:
    slli t1, t0, 2
    add t2, a1, t1
    lbu t3, 0(t2)
    lbu t4, 1(t2)
    lbu t5, 2(t2)
    lbu t6, 3(t2)
    slli t3, t3, 24
    slli t4, t4, 16
    slli t5, t5, 8
    or t3, t3, t4
    or t3, t3, t5
    or t3, t3, t6
    add t2, sp, t1
    sw t3, 0(t2)
    addi t0, t0, 1
    li t4, 16
    bltu t0, t4, Lsh_load
Lsh_exp:
    slli t1, t0, 2
    add t2, sp, t1
    lw t3, -60(t2)
    srliw t4, t3, 7
    slliw t5, t3, 25
    or t4, t4, t5
    srliw t5, t3, 18
    slliw t6, t3, 14
    or t5, t5, t6
    xor t4, t4, t5
    srliw t5, t3, 3
    xor t4, t4, t5
    lw t3, -8(t2)
    srliw t5, t3, 17
    slliw t6, t3, 15
    or t5, t5, t6
    srliw t6, t3, 19
    slliw a2, t3, 13
    or t6, t6, a2
    xor t5, t5, t6
    srliw t6, t3, 10
    xor t5, t5, t6
    lw t3, -64(t2)
    lw t6, -28(t2)
    addw t3, t3, t4
    addw t3, t3, t6
    addw t3, t3, t5
    sw t3, 0(t2)
    addi t0, t0, 1
    li t4, 64
    bltu t0, t4, Lsh_exp
    lw s1, 0(s9)
    lw s2, 4(s9)
    lw s3, 8(s9)
    lw s4, 12(s9)
    lw s5, 16(s9)
    lw s6, 20(s9)
    lw s7, 24(s9)
    lw s8, 28(s9)
    lla s10, Lsha256_k
    li s11, 0
Lsh_rnd:
    srliw t0, s5, 6
    slliw t1, s5, 26
    or t0, t0, t1
    srliw t1, s5, 11
    slliw t2, s5, 21
    or t1, t1, t2
    xor t0, t0, t1
    srliw t1, s5, 25
    slliw t2, s5, 7
    or t1, t1, t2
    xor t0, t0, t1
    and t1, s5, s6
    not t2, s5
    and t2, t2, s7
    xor t1, t1, t2
    slli t3, s11, 2
    add t4, s10, t3
    lw t4, 0(t4)
    add t5, sp, t3
    lw t5, 0(t5)
    addw t6, s8, t0
    addw t6, t6, t1
    addw t6, t6, t4
    addw t6, t6, t5
    srliw t0, s1, 2
    slliw t1, s1, 30
    or t0, t0, t1
    srliw t1, s1, 13
    slliw t2, s1, 19
    or t1, t1, t2
    xor t0, t0, t1
    srliw t1, s1, 22
    slliw t2, s1, 10
    or t1, t1, t2
    xor t0, t0, t1
    and t1, s1, s2
    and t2, s1, s3
    and t3, s2, s3
    xor t1, t1, t2
    xor t1, t1, t3
    addw t0, t0, t1
    mv s8, s7
    mv s7, s6
    mv s6, s5
    addw s5, s4, t6
    mv s4, s3
    mv s3, s2
    mv s2, s1
    addw s1, t6, t0
    addi s11, s11, 1
    li t4, 64
    bltu s11, t4, Lsh_rnd
    lw t0, 0(s9)
    addw t0, t0, s1
    sw t0, 0(s9)
    lw t0, 4(s9)
    addw t0, t0, s2
    sw t0, 4(s9)
    lw t0, 8(s9)
    addw t0, t0, s3
    sw t0, 8(s9)
    lw t0, 12(s9)
    addw t0, t0, s4
    sw t0, 12(s9)
    lw t0, 16(s9)
    addw t0, t0, s5
    sw t0, 16(s9)
    lw t0, 20(s9)
    addw t0, t0, s6
    sw t0, 20(s9)
    lw t0, 24(s9)
    addw t0, t0, s7
    sw t0, 24(s9)
    lw t0, 28(s9)
    addw t0, t0, s8
    sw t0, 28(s9)
    mv a0, sp
    li a1, 256
    call pm_zero
    ld s11, 264(sp)
    ld s10, 272(sp)
    ld s9, 280(sp)
    ld s8, 288(sp)
    ld s7, 296(sp)
    ld s6, 304(sp)
    ld s5, 312(sp)
    ld s4, 320(sp)
    ld s3, 328(sp)
    ld s2, 336(sp)
    ld s1, 344(sp)
    ld s0, 352(sp)
    ld ra, 360(sp)
    addi sp, sp, 368
    ret

.p2align 2
l_sha256_update:
    mv t0, ra
    call pm_pro_24m
    beqz s3, Lshu_done
    ld t0, 96(s1)
    add t0, t0, s3
    sd t0, 96(s1)
    lwu s4, 104(s1)
    beqz s4, Lshu_blocks
    li t0, 64
    sub s5, t0, s4
    bleu s3, s5, Lshu_tail_copy
    addi a0, s1, 32
    add a0, a0, s4
    mv a1, s2
    mv a2, s5
    call memcpy
    mv a0, s1
    addi a1, s1, 32
    call l_sha256_transform
    add s2, s2, s5
    sub s3, s3, s5
    sw zero, 104(s1)
    li s4, 0
Lshu_blocks:
    li t0, 64
    bltu s3, t0, Lshu_tail_copy
    mv a0, s1
    mv a1, s2
    call l_sha256_transform
    addi s2, s2, 64
    addi s3, s3, -64
    j Lshu_blocks
Lshu_tail_copy:
    beqz s3, Lshu_done
    addi a0, s1, 32
    add a0, a0, s4
    mv a1, s2
    mv a2, s3
    call memcpy
    addw s4, s4, s3
    sw s4, 104(s1)
Lshu_done:
    tail pm_ep_24

.p2align 2
l_sha256_final:
    mv t0, ra
    call pm_pro_22m
    lwu s3, 104(s1)
    addi t0, s1, 32
    add t1, t0, s3
    li t2, 0x80
    sb t2, 0(t1)
    addi s3, s3, 1
    li t3, 56
    bleu s3, t3, Lshf_pad
    addi a0, s1, 32
    add a0, a0, s3
    li t4, 64
    sub a1, t4, s3
    call pm_zero
    mv a0, s1
    addi a1, s1, 32
    call l_sha256_transform
    li s3, 0
Lshf_pad:
    addi a0, s1, 32
    add a0, a0, s3
    li t3, 56
    sub a1, t3, s3
    beqz a1, Lshf_len
    call pm_zero
Lshf_len:
    ld t0, 96(s1)
    slli t0, t0, 3
    addi t1, s1, 88
    li t2, 7
Lshf_lbe:
    sb t0, 7(t1)
    srli t0, t0, 8
    addi t1, t1, -1
    addi t2, t2, -1
    bgez t2, Lshf_lbe
    mv a0, s1
    addi a1, s1, 32
    call l_sha256_transform
    li t0, 0
Lshf_out:
    slli t1, t0, 2
    add t2, s1, t1
    lwu t3, 0(t2)
    add t4, s2, t1
    srliw t5, t3, 24
    sb t5, 0(t4)
    srliw t5, t3, 16
    sb t5, 1(t4)
    srliw t5, t3, 8
    sb t5, 2(t4)
    sb t3, 3(t4)
    addi t0, t0, 1
    li t6, 8
    bltu t0, t6, Lshf_out
    tail pm_ep_22

.globl pm_sha256
.p2align 2
pm_sha256:
    mv t0, ra
    call pm_pro_22m
    addi sp, sp, -112
    mv a0, sp
    call l_sha256_init
    mv a0, sp
    mv a1, s1
    mv a2, s2
    call l_sha256_update
    mv a0, sp
    mv a1, s3
    call l_sha256_final
    mv a0, sp
    li a1, 112
    call pm_zero
    mv a0, s3
    tail pm_ep_22

.globl pm_hmac_sha256
.p2align 2
pm_hmac_sha256:
    mv t0, ra
    call pm_pro_26m
    mv s5, a4
    addi sp, sp, -352
    mv a0, sp
    li a1, 64
    call pm_zero
    li t0, 64
    bltu t0, s2, Lhm_hashk
    beqz s2, Lhm_pads
    mv a0, sp
    mv a1, s1
    mv a2, s2
    call memcpy
    j Lhm_pads
Lhm_hashk:
    mv a0, s1
    mv a1, s2
    mv a2, sp
    call pm_sha256
Lhm_pads:
    li t0, 0
Lhm_xor:
    add t1, sp, t0
    lbu t2, 0(t1)
    xori t3, t2, 0x36
    sb t3, 64(t1)
    xori t4, t2, 0x5c
    sb t4, 128(t1)
    addi t0, t0, 1
    li t5, 64
    bltu t0, t5, Lhm_xor
    addi a0, sp, 224
    call l_sha256_init
    addi a0, sp, 224
    addi a1, sp, 64
    li a2, 64
    call l_sha256_update
    addi a0, sp, 224
    mv a1, s3
    mv a2, s4
    call l_sha256_update
    addi a0, sp, 224
    addi a1, sp, 192
    call l_sha256_final
    addi a0, sp, 224
    call l_sha256_init
    addi a0, sp, 224
    addi a1, sp, 128
    li a2, 64
    call l_sha256_update
    addi a0, sp, 224
    addi a1, sp, 192
    li a2, 32
    call l_sha256_update
    addi a0, sp, 224
    mv a1, s5
    call l_sha256_final
    mv a0, sp
    li a1, 352
    call pm_zero
    mv a0, s5
    tail pm_ep_26

.bss
.p2align 3
Lpm_common_bss:
    .zero PM_COMMON_BSS_LEN

.section .note.GNU-stack,"",@progbits

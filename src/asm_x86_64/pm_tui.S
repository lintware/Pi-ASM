.include "pm_asm_abi_linux_x86_64.inc"

.text

.p2align 4
.Lemit_rgb:
    cmpl $0xff000000, %edx
    jne .Lergb_true
    leaq .Ltui_ro(%rip), %rax
    leaq 76(%rax), %rcx
    leaq 81(%rax), %rdx
    testl %esi, %esi
    movq %rcx, %rsi
    cmovneq %rdx, %rsi
    movl $5, %edx
    jmp pm_buf_append@PLT
.Lergb_true:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $40, %rsp
    movq %rdi, %rbx
    movl %edx, %r14d
    leaq .Ltui_ro(%rip), %rax
    movq 86(%rax), %rax
    movq %rax, (%rsp)
    testl %esi, %esi
    jz .Lergb_fg
    movb $0x34, 2(%rsp)
.Lergb_fg:
    leaq 7(%rsp), %r12
    movl $16, %r13d
.Lergb_l:
    movl %r14d, %esi
    movl %r13d, %ecx
    shrl %cl, %esi
    andl $0xff, %esi
    movq %r12, %rdi
    call pm_u32_to_ascii_asm@PLT
    addq %rax, %r12
    movl $0x3b, %eax
    movl $0x6d, %ecx
    testl %r13d, %r13d
    cmovel %ecx, %eax
    movb %al, (%r12)
    incq %r12
    subl $8, %r13d
    jge .Lergb_l
    movq %rbx, %rdi
    movq %rsp, %rsi
    movq %r12, %rdx
    subq %rsi, %rdx
    call pm_buf_append@PLT
    addq $40, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_tui_screen_init
.type pm_tui_screen_init, @function
.p2align 4
pm_tui_screen_init:
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    subq $8, %rsp
    movq %rdi, %rbx
    movl %esi, %r12d
    movl %edx, %r13d
    movl $SZ_PM_TUI_SCR, %esi
    call pm_zero@PLT
    cmpl $10, %r12d
    movl $80, %eax
    cmovbl %eax, %r12d
    cmpl $5, %r13d
    movl $24, %eax
    cmovbl %eax, %r13d
    movl %r12d, OFF_SCR_COLS(%rbx)
    movl %r13d, OFF_SCR_ROWS(%rbx)
    movl %r12d, %r12d
    movl %r13d, %r13d
    movq %r12, %r14
    imulq %r13, %r14
    imulq $36, %r14, %rdi
    call malloc@PLT
    testq %rax, %rax
    jz .Ltsi_fail
    movq %rax, OFF_SCR_FRONT(%rbx)
    movq %r14, %rcx
    shlq $4, %rcx
    leaq (%rax, %rcx), %rdx
    movq %rdx, OFF_SCR_BACK(%rbx)
    leaq (%rax, %rcx, 2), %rdx
    movq %rdx, OFF_SCR_DIRTY(%rbx)
    leaq OFF_SCR_OUTBUF(%rbx), %rdi
    leaq (,%r14,8), %rsi
    call pm_buf_init@PLT
    movq OFF_SCR_FRONT(%rbx), %rdi
    movl $0xff, %esi
    movq %r14, %rdx
    shlq $4, %rdx
    call memset@PLT
    movq %rbx, %rdi
    leaq .Ltui_ro(%rip), %rax
    movl 28(%rax), %esi
    call pm_tui_clear
    movb $1, OFF_SCR_FIRST(%rbx)
    xorl %eax, %eax
    addq $8, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret
.Ltsi_fail:
    movl $-1, %eax
    addq $8, %rsp
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    ret

.globl pm_tui_screen_resize
.type pm_tui_screen_resize, @function
.p2align 4
pm_tui_screen_resize:
    cmpl OFF_SCR_COLS(%rdi), %esi
    jne .Ltsr_do
    cmpl OFF_SCR_ROWS(%rdi), %edx
    je .Ltsr_done
.Ltsr_do:
    pushq %rbx
    pushq %r12
    pushq %r13
    movq %rdi, %rbx
    movl %esi, %r12d
    movl %edx, %r13d
    call pm_tui_screen_destroy
    movq %rbx, %rdi
    movl %r12d, %esi
    movl %r13d, %edx
    call pm_tui_screen_init
    popq %r13
    popq %r12
    popq %rbx
.Ltsr_done:
    ret

.globl pm_tui_screen_destroy
.type pm_tui_screen_destroy, @function
.p2align 4
pm_tui_screen_destroy:
    pushq %rbx
    movq %rdi, %rbx
    movq OFF_SCR_FRONT(%rbx), %rdi
    call free@PLT
    leaq OFF_SCR_OUTBUF(%rbx), %rdi
    call pm_buf_free@PLT
    movq %rbx, %rdi
    movl $SZ_PM_TUI_SCR, %esi
    call pm_zero@PLT
    popq %rbx
    ret

.globl pm_tui_clear
.type pm_tui_clear, @function
.p2align 4
pm_tui_clear:
    movl OFF_SCR_COLS(%rdi), %eax
    movl OFF_SCR_ROWS(%rdi), %ecx
    imulq %rcx, %rax
    testq %rax, %rax
    jz .Ltc_done
    movq OFF_SCR_BACK(%rdi), %rdx
    movabsq $0x00dee0e100000020, %r8
    movl %esi, %r9d
    movabsq $0x0001000000000000, %rcx
    orq %rcx, %r9
.Ltc_loop:
    movq %r8, (%rdx)
    movq %r9, 8(%rdx)
    addq $16, %rdx
    decq %rax
    jnz .Ltc_loop
.Ltc_done:
    ret

.globl pm_tui_fill_row
.type pm_tui_fill_row, @function
.p2align 4
pm_tui_fill_row:
    movl OFF_SCR_COLS(%rdi), %ecx
    cmpl OFF_SCR_ROWS(%rdi), %esi
    jae .Ltfr_done
    testl %ecx, %ecx
    jz .Ltfr_done
    movl %esi, %eax
    imulq %rcx, %rax
    shlq $4, %rax
    addq OFF_SCR_BACK(%rdi), %rax
    movabsq $0x00dee0e100000020, %r8
    movl %edx, %r9d
    movabsq $0x0001000000000000, %rdx
    orq %rdx, %r9
.Ltfr_l:
    movq %r8, (%rax)
    movq %r9, 8(%rax)
    addq $16, %rax
    decl %ecx
    jnz .Ltfr_l
.Ltfr_done:
    ret

.globl pm_tui_draw_hline
.type pm_tui_draw_hline, @function
.p2align 4
pm_tui_draw_hline:
    movl OFF_SCR_COLS(%rdi), %r8d
    cmpl OFF_SCR_ROWS(%rdi), %esi
    jae .Lthl_done
    testl %r8d, %r8d
    jz .Lthl_done
    movl %esi, %eax
    imulq %r8, %rax
    shlq $4, %rax
    addq OFF_SCR_BACK(%rdi), %rax
    movl %edx, %r9d
    shlq $32, %r9
    orq $0x2500, %r9
    movl %ecx, %r10d
    movabsq $0x0001000000000000, %rdx
    orq %rdx, %r10
.Lthl_l:
    movq %r9, (%rax)
    movq %r10, 8(%rax)
    addq $16, %rax
    decl %r8d
    jnz .Lthl_l
.Lthl_done:
    ret

.globl pm_tui_put_cell
.type pm_tui_put_cell, @function
.p2align 4
pm_tui_put_cell:
    movl OFF_SCR_COLS(%rdi), %eax
    cmpl %eax, %esi
    jae .Ltpc_done
    cmpl OFF_SCR_ROWS(%rdi), %edx
    jae .Ltpc_done
    movl %edx, %edx
    imulq %rax, %rdx
    movl %esi, %eax
    addq %rax, %rdx
    shlq $4, %rdx
    addq OFF_SCR_BACK(%rdi), %rdx
    movl %ecx, OFF_CELL_CH(%rdx)
    movl %r8d, OFF_CELL_FG(%rdx)
    movl %r9d, OFF_CELL_BG(%rdx)
    movzwl 8(%rsp), %eax
    orl $0x10000, %eax
    movl %eax, OFF_CELL_ATTRS(%rdx)
.Ltpc_done:
    ret

.globl pm_tui_draw_text
.type pm_tui_draw_text, @function
.p2align 4
pm_tui_draw_text:
    testq %r8, %r8
    jz .Ltdt_ret0
    movl OFF_SCR_COLS(%rdi), %r10d
    cmpl OFF_SCR_ROWS(%rdi), %edx
    jae .Ltdt_ret0
    cmpl %r10d, %esi
    jae .Ltdt_ret0
    addl %esi, %ecx
    movl $0xffffffff, %eax
    cmovcl %eax, %ecx
    cmpl %r10d, %ecx
    cmoval %r10d, %ecx
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $40, %rsp
    movq %rdi, %rbx
    movl %esi, %r12d
    movl %edx, 12(%rsp)
    movl %ecx, 16(%rsp)
    movq %r8, %r13
    movq %r9, %r14
    movl 16(%rbp), %eax
    movl %eax, 20(%rsp)
    movl 24(%rbp), %eax
    movl %eax, 24(%rsp)
    movzwl 32(%rbp), %eax
    movl %eax, 28(%rsp)
    xorl %r15d, %r15d
.Ltdt_loop:
    cmpq %r14, %r15
    jae .Ltdt_done
    cmpl 16(%rsp), %r12d
    jae .Ltdt_done
    movl $0, 8(%rsp)
    leaq (%r13, %r15), %rdi
    movq %r14, %rsi
    subq %r15, %rsi
    leaq 8(%rsp), %rdx
    call pm_utf8_decode@PLT
    testq %rax, %rax
    jz .Ltdt_done
    movl 8(%rsp), %ecx
    cmpl $0x0a, %ecx
    je .Ltdt_done
    cmpl $0x0d, %ecx
    je .Ltdt_done
    addq %rax, %r15
    cmpl $0x09, %ecx
    movl $0x20, %eax
    cmovel %eax, %ecx
    movq %rbx, %rdi
    movl %r12d, %esi
    movl 12(%rsp), %edx
    movl 20(%rsp), %r8d
    movl 24(%rsp), %r9d
    movl 28(%rsp), %eax
    movl %eax, (%rsp)
    call pm_tui_put_cell
    incl %r12d
    jmp .Ltdt_loop
.Ltdt_done:
    addq $40, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
.Ltdt_ret0:
    ret

.globl pm_tui_draw_box
.type pm_tui_draw_box, @function
.p2align 4
pm_tui_draw_box:
    cmpl $2, %ecx
    jb .Ltdb_ret0
    cmpl $2, %r8d
    jb .Ltdb_ret0
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $72, %rsp
    movq %rdi, %rbx
    movl %esi, 40(%rsp)
    movl %edx, 44(%rsp)
    movl %ecx, 48(%rsp)
    movl %r8d, 52(%rsp)
    movl %r9d, 28(%rsp)
    movl 16(%rbp), %eax
    movl %eax, 24(%rsp)
    movq 24(%rbp), %rax
    movq %rax, 32(%rsp)
    leaq .Ltui_ro(%rip), %r15
    xorl %r12d, %r12d
.Ltdb_rloop:
    cmpl 52(%rsp), %r12d
    jae .Ltdb_title
    movl 44(%rsp), %eax
    addl %r12d, %eax
    cmpl OFF_SCR_ROWS(%rbx), %eax
    jae .Ltdb_title
    leal 1(%r12d), %edx
    cmpl 52(%rsp), %edx
    movl $6, %r14d
    movl $3, %edx
    cmovnel %edx, %r14d
    testl %r12d, %r12d
    movl $0, %edx
    cmovel %edx, %r14d
    xorl %r13d, %r13d
.Ltdb_cloop:
    movl 40(%rsp), %esi
    addl %r13d, %esi
    cmpl OFF_SCR_COLS(%rbx), %esi
    jae .Ltdb_rnext
    leal 1(%r13d), %eax
    cmpl 48(%rsp), %eax
    movl $2, %ecx
    movl $1, %edx
    cmovnel %edx, %ecx
    testl %r13d, %r13d
    movl $0, %edx
    cmovel %edx, %ecx
    addl %r14d, %ecx
    movzwl 48(%r15, %rcx, 2), %ecx
    movl 28(%rsp), %r8d
    cmpl $0x20, %ecx
    cmovel 40(%r15), %r8d
    movq %rbx, %rdi
    movl 44(%rsp), %edx
    addl %r12d, %edx
    movl 24(%rsp), %r9d
    movl $0, (%rsp)
    call pm_tui_put_cell
    incl %r13d
    cmpl 48(%rsp), %r13d
    jb .Ltdb_cloop
.Ltdb_rnext:
    incl %r12d
    jmp .Ltdb_rloop
.Ltdb_title:
    movq 32(%rsp), %rdi
    testq %rdi, %rdi
    jz .Ltdb_done
    cmpb $0, (%rdi)
    je .Ltdb_done
    cmpl $4, 48(%rsp)
    jbe .Ltdb_done
    call strlen@PLT
    movq %rax, %r9
    movl %eax, %ecx
    movl 48(%rsp), %edx
    cmpl $6, %edx
    jbe .Ltdb_t1
    subl $6, %edx
    cmpq %rdx, %r9
    cmoval %edx, %ecx
.Ltdb_t1:
    movq %rbx, %rdi
    movl 40(%rsp), %esi
    addl $2, %esi
    movl 44(%rsp), %edx
    movq 32(%rsp), %r8
    movl 8(%r15), %eax
    movl %eax, 0(%rsp)
    movl 24(%rsp), %eax
    movl %eax, 8(%rsp)
    movl $1, 16(%rsp)
    call pm_tui_draw_text
.Ltdb_done:
    addq $72, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
.Ltdb_ret0:
    ret

.globl pm_tui_draw_markdown_line
.type pm_tui_draw_markdown_line, @function
.p2align 4
pm_tui_draw_markdown_line:
    testq %r8, %r8
    jz .Ltdm_ret0
    movl OFF_SCR_COLS(%rdi), %r10d
    cmpl OFF_SCR_ROWS(%rdi), %edx
    jae .Ltdm_ret0
    cmpl %r10d, %esi
    jae .Ltdm_ret0
    xorl %r11d, %r11d
    testb $0xff, 8(%rsp)
    jnz .Ltdm_cb
    cmpq $3, %r9
    jb .Ltdm_hdr
    cmpw $0x6060, (%r8)
    jne .Ltdm_hdr
    cmpb $0x60, 2(%r8)
    jne .Ltdm_hdr
    movl $120, %r10d
    jmp .Ltdm_draw_full
.Ltdm_cb:
    movl $16, %r10d
    jmp .Ltdm_draw_full
.Ltdm_hdr:
    cmpq $2, %r9
    jb .Ltdm_inl
    cmpb $0x23, (%r8)
    jne .Ltdm_inl
    movl $24, %r10d
    movl $1, %r11d
.Ltdm_draw_full:
    movl 16(%rsp), %eax
    subq $40, %rsp
    movl %eax, 8(%rsp)
    movl %r11d, 16(%rsp)
    leaq .Ltui_ro(%rip), %rax
    movl (%rax, %r10), %eax
    movl %eax, 0(%rsp)
    call pm_tui_draw_text
    addq $40, %rsp
    ret
.Ltdm_inl:
    addl %esi, %ecx
    movl $0xffffffff, %eax
    cmovcl %eax, %ecx
    cmpl %r10d, %ecx
    cmoval %r10d, %ecx
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $40, %rsp
    movq %rdi, %rbx
    movl %esi, %r12d
    movl %edx, 12(%rsp)
    movl %ecx, 16(%rsp)
    movq %r8, %r13
    movq %r9, 32(%rsp)
    movl 24(%rbp), %eax
    movl %eax, 24(%rsp)
    xorl %r14d, %r14d
    xorl %r15d, %r15d
    cmpq $2, %r9
    jb .Ltdm_loop
    movzbl (%r13), %eax
    cmpl $0x2d, %eax
    je .Ltdm_chk_sp
    cmpl $0x2a, %eax
    jne .Ltdm_loop
.Ltdm_chk_sp:
    cmpb $0x20, 1(%r13)
    jne .Ltdm_loop
    movq %rbx, %rdi
    movl %r12d, %esi
    movl 12(%rsp), %edx
    movl $0x2022, %ecx
    leaq .Ltui_ro(%rip), %rax
    movl 12(%rax), %r8d
    movl 24(%rsp), %r9d
    movl $0, (%rsp)
    call pm_tui_put_cell
    incl %r12d
    incq %r14
.Ltdm_loop:
    cmpq 32(%rsp), %r14
    jae .Ltdm_done
    cmpl 16(%rsp), %r12d
    jae .Ltdm_done
    testl $2, %r15d
    jnz .Ltdm_bt
    leaq 1(%r14), %rax
    cmpq 32(%rsp), %rax
    jae .Ltdm_bt
    cmpw $0x2a2a, (%r13, %r14)
    jne .Ltdm_bt
    xorl $1, %r15d
    addq $2, %r14
    jmp .Ltdm_loop
.Ltdm_bt:
    cmpb $0x60, (%r13, %r14)
    jne .Ltdm_dec
    xorl $2, %r15d
    incq %r14
    jmp .Ltdm_loop
.Ltdm_dec:
    movl $0, 8(%rsp)
    leaq (%r13, %r14), %rdi
    movq 32(%rsp), %rsi
    subq %r14, %rsi
    leaq 8(%rsp), %rdx
    call pm_utf8_decode@PLT
    testq %rax, %rax
    jz .Ltdm_done
    addq %rax, %r14
    leaq .Ltui_ro(%rip), %rax
    movl 40(%rax), %r8d
    testl $2, %r15d
    cmovnel 12(%rax), %r8d
    movq %rbx, %rdi
    movl %r12d, %esi
    movl 12(%rsp), %edx
    movl 8(%rsp), %ecx
    movl 24(%rsp), %r9d
    movl %r15d, %eax
    andl $1, %eax
    movl %eax, (%rsp)
    call pm_tui_put_cell
    incl %r12d
    jmp .Ltdm_loop
.Ltdm_done:
    addq $40, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
.Ltdm_ret0:
    ret

.globl pm_tui_draw_subagent_grid
.type pm_tui_draw_subagent_grid, @function
.p2align 4
pm_tui_draw_subagent_grid:
    pushq %rbp
    movq %rsp, %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $72, %rsp
    movq %rdi, %rbx
    movl %esi, 24(%rsp)
    movl %edx, 28(%rsp)
    movl %ecx, 32(%rsp)
    movl %r8d, 36(%rsp)
    movq %r9, 40(%rsp)
    movq 16(%rbp), %rax
    movq %rax, 48(%rsp)
    leaq .Ltui_ro(%rip), %r15
    movl 36(%r15), %r9d
    movl 32(%r15), %eax
    movl %eax, 0(%rsp)
    leaq 124(%r15), %rax
    movq %rax, 8(%rsp)
    call pm_tui_draw_box
    movl 32(%rsp), %eax
    cmpl $6, %eax
    jb .Ltsg_done
    movl 36(%rsp), %ecx
    cmpl $4, %ecx
    jb .Ltsg_done
    subl $4, %eax
    xorl %edx, %edx
    movl $3, %r12d
    divl %r12d
    movl %eax, %r12d
    testl %r12d, %r12d
    movl $1, %eax
    cmovel %eax, %r12d
    leal -3(%rcx), %r13d
    xorl %r14d, %r14d
.Ltsg_loop:
    cmpq 48(%rsp), %r14
    jae .Ltsg_done
    movq %r14, %rax
    xorl %edx, %edx
    divq %r12
    cmpl %r13d, %eax
    jae .Ltsg_done
    leal (%edx, %edx, 2), %edx
    addl 24(%rsp), %edx
    addl $2, %edx
    movl %edx, 56(%rsp)
    addl 28(%rsp), %eax
    addl $2, %eax
    movl %eax, 60(%rsp)
    movq 40(%rsp), %rcx
    movzbl (%rcx, %r14), %eax
    cmpl $5, %eax
    movl $0, %ecx
    cmovael %ecx, %eax
    movl %eax, 64(%rsp)
    movq %rbx, %rdi
    movl 56(%rsp), %esi
    movl 60(%rsp), %edx
    movl $0x5b, %ecx
    movl 36(%r15), %r8d
    movl 32(%r15), %r9d
    movl $0, (%rsp)
    call pm_tui_put_cell
    movl 64(%rsp), %eax
    movq %rbx, %rdi
    movl 56(%rsp), %esi
    incl %esi
    movl 60(%rsp), %edx
    movzbl 66(%r15, %rax), %ecx
    movl 8(%r15, %rax, 4), %r8d
    movl 32(%r15), %r9d
    movl $1, (%rsp)
    call pm_tui_put_cell
    movq %rbx, %rdi
    movl 56(%rsp), %esi
    addl $2, %esi
    movl 60(%rsp), %edx
    movl $0x5d, %ecx
    movl 36(%r15), %r8d
    movl 32(%r15), %r9d
    movl $0, (%rsp)
    call pm_tui_put_cell
    incq %r14
    jmp .Ltsg_loop
.Ltsg_done:
    addq $72, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.globl pm_tui_diff_and_emit
.type pm_tui_diff_and_emit, @function
.p2align 4
pm_tui_diff_and_emit:
    pushq %rbp
    pushq %rbx
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    subq $120, %rsp
    movq %rdi, %rbx
    leaq OFF_SCR_OUTBUF(%rbx), %r12
    movl OFF_SCR_COLS(%rbx), %eax
    movl OFF_SCR_ROWS(%rbx), %ecx
    imulq %rcx, %rax
    movq %rax, 80(%rsp)
    call pm_cntvct@PLT
    movq %rax, 88(%rsp)
    movq OFF_SCR_FRONT(%rbx), %rdi
    movq OFF_SCR_BACK(%rbx), %rsi
    movq 80(%rsp), %rdx
    movq OFF_SCR_DIRTY(%rbx), %rcx
    movq %rdx, %r8
    call pm_neon_cell_diff@PLT
    movq %rax, %r13
    call pm_cntvct@PLT
    subq 88(%rsp), %rax
    movq %rax, OFF_SCR_DTICKS(%rbx)
    movq %r13, OFF_SCR_DCELLS(%rbx)
    movq %r12, %rdi
    call pm_buf_clear@PLT
    testq %r13, %r13
    jnz .Ltde_emit
    cmpb $0, OFF_SCR_FIRST(%rbx)
    jne .Ltde_emit
    movq $0, OFF_SCR_ETICKS(%rbx)
    movq $0, OFF_SCR_BYTES(%rbx)
    incq OFF_SCR_FRAMES(%rbx)
    xorl %eax, %eax
    jmp .Ltde_ret
.Ltde_emit:
    call pm_cntvct@PLT
    movq %rax, 88(%rsp)
    movzbl OFF_SCR_FIRST(%rbx), %eax
    movb $0, OFF_SCR_FIRST(%rbx)
    movl $8, %edx
    movl $11, %ecx
    testl %eax, %eax
    cmovnel %ecx, %edx
    leaq .Ltui_ro(%rip), %r15
    movq %r12, %rdi
    leaq 94(%r15), %rsi
    call pm_buf_append@PLT
    movl $0xfeffffff, 48(%rsp)
    movl $0xfeffffff, 52(%rsp)
    movl $-1, 56(%rsp)
    movl $-1, 60(%rsp)
    movl $0xffff, 64(%rsp)
    xorl %r14d, %r14d
.Ltde_loop:
    cmpq %r13, %r14
    jae .Ltde_fin
    movq OFF_SCR_DIRTY(%rbx), %rax
    movl (%rax, %r14, 4), %ecx
    movl %ecx, %eax
    xorl %edx, %edx
    divl OFF_SCR_COLS(%rbx)
    movq %rcx, %rsi
    shlq $4, %rsi
    movq OFF_SCR_BACK(%rbx), %rdi
    movq (%rdi, %rsi), %r8
    movq 8(%rdi, %rsi), %r9
    movq OFF_SCR_FRONT(%rbx), %rdi
    movq %r8, (%rdi, %rsi)
    movq %r9, 8(%rdi, %rsi)
    movq %r8, 0(%rsp)
    movq %r9, 8(%rsp)
    cmpl 60(%rsp), %eax
    jne .Ltde_move
    cmpl 56(%rsp), %edx
    je .Ltde_attr
.Ltde_move:
    movl %eax, 60(%rsp)
    movl %edx, 56(%rsp)
    movw $0x5b1b, 16(%rsp)
    leaq 18(%rsp), %rdi
    leal 1(%eax), %esi
    call pm_u32_to_ascii_asm@PLT
    leaq 18(%rsp, %rax), %rcx
    movb $0x3b, (%rcx)
    incq %rcx
    movq %rcx, 72(%rsp)
    movq %rcx, %rdi
    movl 56(%rsp), %esi
    incl %esi
    call pm_u32_to_ascii_asm@PLT
    movq 72(%rsp), %rcx
    addq %rax, %rcx
    movb $0x48, (%rcx)
    incq %rcx
    movq %r12, %rdi
    leaq 16(%rsp), %rsi
    movq %rcx, %rdx
    subq %rsi, %rdx
    call pm_buf_append@PLT
.Ltde_attr:
    movzwl OFF_CELL_ATTRS(%rsp), %eax
    cmpl 64(%rsp), %eax
    je .Ltde_fg
    movl %eax, 64(%rsp)
    leaq 16(%rsp), %rdi
    movw $0x5b1b, (%rdi)
    addq $2, %rdi
    movb $0x30, (%rdi)
    incq %rdi
    xorl %ecx, %ecx
.Ltde_aloop:
    btl %ecx, %eax
    jnc .Ltde_anx
    movb $0x3b, (%rdi)
    incq %rdi
    movb 71(%r15, %rcx), %dl
    movb %dl, (%rdi)
    incq %rdi
.Ltde_anx:
    incl %ecx
    cmpl $5, %ecx
    jb .Ltde_aloop
    movb $0x6d, (%rdi)
    incq %rdi
    leaq 16(%rsp), %rsi
    movq %rdi, %rdx
    subq %rsi, %rdx
    movq %r12, %rdi
    call pm_buf_append@PLT
    movl $0xfeffffff, 48(%rsp)
    movl $0xfeffffff, 52(%rsp)
.Ltde_fg:
    movl OFF_CELL_FG(%rsp), %edx
    cmpl 48(%rsp), %edx
    je .Ltde_bg
    movl %edx, 48(%rsp)
    movq %r12, %rdi
    xorl %esi, %esi
    call .Lemit_rgb
.Ltde_bg:
    movl OFF_CELL_BG(%rsp), %edx
    cmpl 52(%rsp), %edx
    je .Ltde_ch
    movl %edx, 52(%rsp)
    movq %r12, %rdi
    movl $1, %esi
    call .Lemit_rgb
.Ltde_ch:
    movl OFF_CELL_CH(%rsp), %edi
    testl %edi, %edi
    movl $0x20, %eax
    cmovel %eax, %edi
    leaq 16(%rsp), %rsi
    call pm_utf8_encode@PLT
    movq %r12, %rdi
    leaq 16(%rsp), %rsi
    movq %rax, %rdx
    call pm_buf_append@PLT
    incl 56(%rsp)
    incq %r14
    jmp .Ltde_loop
.Ltde_fin:
    movq %r12, %rdi
    leaq 105(%r15), %rsi
    movl $12, %edx
    call pm_buf_append@PLT
    call pm_cntvct@PLT
    subq 88(%rsp), %rax
    movq %rax, OFF_SCR_ETICKS(%rbx)
    movq OFF_BUF_LEN(%r12), %rax
    movq %rax, OFF_SCR_BYTES(%rbx)
    incq OFF_SCR_FRAMES(%rbx)
.Ltde_ret:
    addq $120, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbx
    popq %rbp
    ret

.section .rodata
.p2align 3
.Ltui_ro:
    .double 1000.0
    .long 0x007e888e, 0x00a798d7, 0x0068b78d, 0x00ea7f81, 0x00cd9a22
    .long 0x0017181a, 0x001e2023, 0x0030333a, 0x00dee0e1, 0x009da5a9
    .short 0x250c, 0x2500, 0x2510, 0x2502, 0x0020, 0x2502, 0x2514, 0x2500, 0x2518
    .byte 0x2e, 0x2a, 0x2b, 0x21, 0x78
    .byte 0x31, 0x32, 0x33, 0x34, 0x37
    .ascii "\033[39m\033[49m"
    .asciz "\033[38;2;"
    .ascii "\033[?2026h\033[H"
    .ascii "\033[0m\033[?2026l"
    .byte 0, 0, 0
    .long 0x00768186
    .asciz "SUBAGENTS"

.section .note.GNU-stack,"",@progbits

.include "pm_asm_abi.inc"
.include "pm_metal_blob_z.inc"

.equ S_CONTENTS, 0
.equ S_LENGTH, 1
.equ S_GPUADDR, 2
.equ S_NEWBUF, 3
.equ S_NEWBUFNOCOPY, 4
.equ S_CMDBUF_UNRET, 5
.equ S_COMP_ENC, 6
.equ S_SET_PSO, 7
.equ S_SET_BUF, 8
.equ S_DISPATCH, 9
.equ S_END_ENC, 10
.equ S_COMMIT, 11
.equ S_WAIT_COMP, 12
.equ S_RESET, 13
.equ S_BEGIN_CB, 14
.equ S_END_CB, 15
.equ S_USE_RSET, 16
.equ S_ADD_RSET, 17
.equ S_REM_RSET, 18
.equ S_ADD_ALLOC, 19
.equ S_REM_ALLOC, 20
.equ S_REQ_RES, 21
.equ S_END_RES, 22
.equ S_SET_ADDR, 23
.equ S_SET_ARGTBL, 24
.equ S_COMMIT_CNT, 25
.equ S_SIG_EV, 26
.equ S_WAIT_EV, 27
.equ S_RELEASE, 28
.equ S_NEW, 29
.equ S_NEW_Q3, 30
.equ S_STR_UTF8, 31
.equ S_NEW_LIB, 32
.equ S_NEW_FN, 33
.equ S_NEW_PSO, 34
.equ S_SUP_FAM, 35
.equ S_RESP_SEL, 36
.equ S_NEW_Q4, 37
.equ S_NEW_ALLOC, 38
.equ S_NEW_CB, 39
.equ S_SET_MAXBIND, 40
.equ S_NEW_ARGTBL, 41
.equ S_SET_INITCAP, 42
.equ S_NEW_RSET, 43
.equ S_NEW_EV, 44
.equ S_NAME, 45
.equ S_UTF8, 46
.equ S_COUNT, 47

.equ C_NSSTR, 0
.equ C_ARGTBL, 1
.equ C_RSET, 2
.equ C_COUNT, 3

.equ K_GREP, 0
.equ K_MULTI, 1
.equ K_HASH, 2
.equ K_REDUCE, 3
.equ K_ROUTE, 4

.equ GM_INITIALIZED, 0
.equ GM_AVAILABLE, 1
.equ GM_M4_ACTIVE, 2
.equ GM_BLOB, 8
.equ GM_RSET4, 16
.equ GM_ARGTBL4, 24
.equ GM_CMDBUF4, 32
.equ GM_ALLOC4, 40
.equ GM_QUEUE4, 48
.equ GM_EVENT4, 56
.equ GM_LIBRARY, 64
.equ GM_QUEUE3, 72
.equ GM_DEVICE, 80
.equ GM_BUFS, 88
.equ GM_PSO, 144
.equ GM_EV_VAL, 184
.equ GM_CLS_NAMES, 192
.equ GM_KERN_NAMES, 216
.equ GM_SEL, 256
.equ GM_INFO, 632
.equ GM_LIB_EXTRA, 800
.equ GM_BLOB_EXTRA, 808

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.p2align 2
l_msg:
    adrp x9, l_g_metal@PAGE
    add x9, x9, l_g_metal@PAGEOFF
    add x9, x9, #GM_SEL
    ldr x1, [x9, x1, lsl #3]
    b _objc_msgSend

.p2align 2
l_gm_msg:
    adrp x9, l_g_metal@PAGE
    add x9, x9, l_g_metal@PAGEOFF
    ldr x0, [x9, w0, uxtw]
    b l_msg

.p2align 2
l_dev_msg:
    mov w0, #GM_DEVICE
    b l_gm_msg

.p2align 2
l_buf_contents:
    mov x1, #S_CONTENTS
    b l_msg

.p2align 2
l_obj_release:
    cbz x0, Lor_done
    mov x1, #S_RELEASE
    b l_msg
Lor_done:
    ret

.p2align 2
l_make_nsstr:
    mov x9, x30
    bl _pm_pro_20m
    adrp x8, l_g_metal@PAGE
    add x8, x8, l_g_metal@PAGEOFF
    ldr x0, [x8, #GM_CLS_NAMES]
    bl _objc_getClass
    mov x1, #S_STR_UTF8
    mov x2, x19
    bl l_msg
    b _pm_ep_20

.p2align 2
l_compile_lib:
    mov x9, x30
    bl _pm_pro_20m
    sub sp, sp, #16
    mov x0, x19
    bl l_make_nsstr
    mov x2, x0
    str xzr, [sp]
    mov x1, #S_NEW_LIB
    mov x3, #0
    mov x4, sp
    bl l_dev_msg
    b _pm_ep_20

.p2align 2
l_compile_pso_from:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #16
    adrp x23, l_g_metal@PAGE
    add x23, x23, l_g_metal@PAGEOFF
    bl _objc_autoreleasePoolPush
    mov x24, x0
    add x8, x23, #GM_KERN_NAMES
    ldr x0, [x8, x20, lsl #3]
    bl l_make_nsstr
    mov x2, x0
    mov x0, x19
    mov x1, #S_NEW_FN
    bl l_msg
    mov x22, x0
    cbz x22, Lcpf_pop
    str xzr, [sp]
    mov x1, #S_NEW_PSO
    mov x2, x22
    mov x3, sp
    bl l_dev_msg
    add x8, x23, #GM_PSO
    str x0, [x8, x20, lsl #3]
    mov x0, x22
    bl l_obj_release
Lcpf_pop:
    mov x0, x24
    bl _objc_autoreleasePoolPop
    add x8, x23, #GM_PSO
    ldr x0, [x8, x20, lsl #3]
    b _pm_ep_24

.p2align 2
l_get_pso_grep:
    adrp x9, l_g_metal@PAGE
    add x9, x9, l_g_metal@PAGEOFF
    ldr x0, [x9, #GM_PSO]
    cbnz x0, Lgpg_ret
    ldr x0, [x9, #GM_LIBRARY]
    mov x1, #K_GREP
    b l_compile_pso_from
Lgpg_ret:
    ret

.p2align 2
l_get_pso_extra:
    uxtw x8, w0
    adrp x9, l_g_metal@PAGE
    add x9, x9, l_g_metal@PAGEOFF
    add x10, x9, #GM_PSO
    ldr x0, [x10, x8, lsl #3]
    cbz x0, Lgpe_slow
    ret
Lgpe_slow:
    mov x9, x30
    bl _pm_pro_24
    sub sp, sp, #16
    adrp x19, l_g_metal@PAGE
    add x19, x19, l_g_metal@PAGEOFF
    mov x20, x8
    ldr x0, [x19, #GM_LIB_EXTRA]
    cbnz x0, Lgpe_pso
    movz x21, #(PM_METAL_EXTRA_RAW_LEN & 0xffff)
    movk x21, #((PM_METAL_EXTRA_RAW_LEN >> 16) & 0xffff), lsl #16
    str x21, [sp]
    mov x0, x21
    bl _malloc
    str x0, [x19, #GM_BLOB_EXTRA]
    cbz x0, Lgpe_null
    mov x1, sp
    adrp x2, l_pm_metal_extra_z@PAGE
    add x2, x2, l_pm_metal_extra_z@PAGEOFF
    movz x3, #(PM_METAL_EXTRA_Z_LEN & 0xffff)
    movk x3, #((PM_METAL_EXTRA_Z_LEN >> 16) & 0xffff), lsl #16
    bl _uncompress
    cbnz w0, Lgpe_null
    ldr x21, [x19, #GM_BLOB_EXTRA]
    mov x22, #1
Lgpe_scan:
    add x23, x19, #GM_KERN_NAMES
    str x21, [x23, x22, lsl #3]
Lgpe_adv:
    ldrb w8, [x21], #1
    cbnz w8, Lgpe_adv
    add x22, x22, #1
    cmp x22, #5
    b.lo Lgpe_scan
    bl _objc_autoreleasePoolPush
    mov x24, x0
    mov x0, x21
    bl l_compile_lib
    str x0, [x19, #GM_LIB_EXTRA]
    mov x0, x24
    bl _objc_autoreleasePoolPop
    ldr x0, [x19, #GM_LIB_EXTRA]
    cbz x0, Lgpe_null
Lgpe_pso:
    mov x1, x20
    bl l_compile_pso_from
    b _pm_ep_24
Lgpe_null:
    mov x0, #0
    b _pm_ep_24

.p2align 2
l_rset_add_and_commit:
    mov x9, x30
    bl _pm_pro_20m
    mov x2, x20
    mov x1, #S_ADD_ALLOC
    bl l_msg
    mov x0, x19
    mov x1, #S_COMMIT
    bl l_msg
    mov x0, x19
    mov x1, #S_REQ_RES
    bl l_msg
    b _pm_ep_20

.p2align 2
l_ensure_slot_buf:
    mov x9, x30
    bl _pm_pro_24
    adrp x19, l_g_metal@PAGE
    add x19, x19, l_g_metal@PAGEOFF
    uxtw x20, w0
    mov x8, #4096
    cmp x1, x8
    csel x21, x8, x1, lo
    add x8, x19, #GM_BUFS
    ldr x22, [x8, x20, lsl #3]
    cbz x22, Lesb_alloc
    mov x0, x22
    mov x1, #S_LENGTH
    bl l_msg
    cmp x0, x21
    b.lo Lesb_alloc
    mov x0, x22
    b Lesb_ret
Lesb_alloc:
    mov x2, #4096
Lesb_grow:
    cmp x2, x21
    b.hs Lesb_new
    lsl x2, x2, #1
    b Lesb_grow
Lesb_new:
    mov x1, #S_NEWBUF
    mov x3, #0
    bl l_dev_msg
    cbz x0, Lesb_ret
    mov x23, x0
    ldrb w8, [x19, #GM_M4_ACTIVE]
    cbz w8, Lesb_rel
    cbz x22, Lesb_m4add
    mov w0, #GM_RSET4
    mov x1, #S_REM_ALLOC
    mov x2, x22
    bl l_gm_msg
Lesb_m4add:
    ldr x0, [x19, #GM_RSET4]
    mov x1, x23
    bl l_rset_add_and_commit
Lesb_rel:
    mov x0, x22
    bl l_obj_release
    add x8, x19, #GM_BUFS
    str x23, [x8, x20, lsl #3]
    mov x0, x23
Lesb_ret:
    b _pm_ep_24

.p2align 2
l_slot_copy_in:
    mov x9, x30
    bl _pm_pro_24m
    mov w0, w19
    mov x8, #16
    cmp x21, #0
    csel x1, x21, x8, ne
    bl l_ensure_slot_buf
    mov x23, x0
    cbz x23, Lsci_ret
    cbz x21, Lsci_ret
    bl l_buf_contents
    mov x1, x20
    mov x2, x21
    bl _memcpy
    mov x0, x23
Lsci_ret:
    b _pm_ep_24

.p2align 2
l_map_or_copy_corpus:
    str xzr, [x2]
    mov x9, x30
    bl _pm_pro_22m
    cbz x20, Lmcc_copy
    orr x8, x19, x20
    tst x8, #0x3fff
    b.ne Lmcc_copy
    mov x1, #S_NEWBUFNOCOPY
    mov x2, x19
    mov x3, x20
    mov x4, #0
    mov x5, #0
    bl l_dev_msg
    cbz x0, Lmcc_copy
    str x0, [x21]
    b Lmcc_ret
Lmcc_copy:
    mov w0, #0
    mov x1, x19
    mov x2, x20
    bl l_slot_copy_in
Lmcc_ret:
    b _pm_ep_22

.p2align 2
l_new_m4_obj:
    mov x9, x30
    bl _pm_pro_24
    sub sp, sp, #16
    adrp x19, l_g_metal@PAGE
    add x19, x19, l_g_metal@PAGEOFF
    uxtw x20, w1
    mov x21, x2
    uxtw x22, w3
    uxtw x8, w0
    add x9, x19, #GM_CLS_NAMES
    ldr x0, [x9, x8, lsl #3]
    bl _objc_getClass
    cbz x0, Lnm4_ret
    mov x1, #S_NEW
    bl l_msg
    mov x23, x0
    mov x1, x20
    mov x2, x21
    bl l_msg
    str xzr, [sp]
    mov x1, x22
    mov x2, x23
    mov x3, sp
    bl l_dev_msg
    mov x24, x0
    mov x0, x23
    bl l_obj_release
    mov x0, x24
Lnm4_ret:
    b _pm_ep_24

.p2align 2
l_dispatch_compute:
    cbz x0, Ldc_fail0
    mov x9, x30
    bl _pm_pro_28
    sub sp, sp, #48
    adrp x19, l_g_metal@PAGE
    add x19, x19, l_g_metal@PAGEOFF
    mov x23, x0
    mov x20, x1
    mov x21, x2
    mov x22, x4
    uxtw x8, w3
    mov x9, #1
    mov x10, #256
    stp x8, x9, [sp]
    stp x9, x10, [sp, #16]
    stp x9, x9, [sp, #32]
    bl _objc_autoreleasePoolPush
    mov x24, x0
    ldrb w28, [x19, #GM_M4_ACTIVE]
    mov x25, #0
    cbz w28, Ldc_m3_pre
    cbz x22, Ldc_m4_begin
    mov w0, #C_RSET
    mov w1, #S_SET_INITCAP
    mov x2, #1
    mov w3, #S_NEW_RSET
    bl l_new_m4_obj
    mov x25, x0
    cbz x25, Ldc_m4_begin
    mov x1, x22
    bl l_rset_add_and_commit
    mov w0, #GM_QUEUE4
    mov x1, #S_ADD_RSET
    mov x2, x25
    bl l_gm_msg
Ldc_m4_begin:
    mov w0, #GM_ALLOC4
    mov x1, #S_RESET
    bl l_gm_msg
    mov w0, #GM_CMDBUF4
    mov x1, #S_BEGIN_CB
    ldr x2, [x19, #GM_ALLOC4]
    bl l_gm_msg
    mov w0, #GM_CMDBUF4
    mov x1, #S_USE_RSET
    ldr x2, [x19, #GM_RSET4]
    bl l_gm_msg
    cbz x25, Ldc_m4_binds
    mov w0, #GM_CMDBUF4
    mov x1, #S_USE_RSET
    mov x2, x25
    bl l_gm_msg
Ldc_m4_binds:
    mov x27, #0
Ldc_m4_bloop:
    cmp x27, x21
    b.hs Ldc_m4_enc
    ldr x0, [x20, x27, lsl #3]
    mov x1, #S_GPUADDR
    bl l_msg
    mov x2, x0
    mov w0, #GM_ARGTBL4
    mov x1, #S_SET_ADDR
    mov x3, x27
    bl l_gm_msg
    add x27, x27, #1
    b Ldc_m4_bloop
Ldc_m4_enc:
    mov w0, #GM_CMDBUF4
    mov x1, #S_COMP_ENC
    bl l_gm_msg
    mov x26, x0
    mov x1, #S_SET_ARGTBL
    ldr x2, [x19, #GM_ARGTBL4]
    bl l_msg
    b Ldc_dispatch
Ldc_m3_pre:
    mov w0, #GM_QUEUE3
    mov x1, #S_CMDBUF_UNRET
    bl l_gm_msg
    mov x25, x0
    mov x1, #S_COMP_ENC
    bl l_msg
    mov x26, x0
    mov x27, #0
Ldc_m3_bloop:
    cmp x27, x21
    b.hs Ldc_dispatch
    mov x0, x26
    mov x1, #S_SET_BUF
    ldr x2, [x20, x27, lsl #3]
    mov x3, #0
    mov x4, x27
    bl l_msg
    add x27, x27, #1
    b Ldc_m3_bloop
Ldc_dispatch:
    mov x0, x26
    mov x1, #S_SET_PSO
    mov x2, x23
    bl l_msg
    mov x0, x26
    mov x1, #S_DISPATCH
    mov x2, sp
    add x3, sp, #24
    bl l_msg
    mov x0, x26
    mov x1, #S_END_ENC
    bl l_msg
    cbz w28, Ldc_m3_post
    mov w0, #GM_CMDBUF4
    mov x1, #S_END_CB
    bl l_gm_msg
    mov w0, #GM_QUEUE4
    mov x1, #S_COMMIT_CNT
    add x2, x19, #GM_CMDBUF4
    mov x3, #1
    bl l_gm_msg
    ldr x3, [x19, #GM_EV_VAL]
    add x3, x3, #1
    str x3, [x19, #GM_EV_VAL]
    mov w0, #GM_QUEUE4
    mov x1, #S_SIG_EV
    ldr x2, [x19, #GM_EVENT4]
    bl l_gm_msg
    mov w0, #GM_EVENT4
    mov x1, #S_WAIT_EV
    ldr x2, [x19, #GM_EV_VAL]
    mov x3, #5000
    bl l_gm_msg
    cbz x25, Ldc_pop
    mov w0, #GM_QUEUE4
    mov x1, #S_REM_RSET
    mov x2, x25
    bl l_gm_msg
    mov x0, x25
    mov x1, #S_END_RES
    bl l_msg
    mov x0, x25
    bl l_obj_release
    b Ldc_pop
Ldc_m3_post:
    mov x0, x25
    mov x1, #S_COMMIT
    bl l_msg
    mov x0, x25
    mov x1, #S_WAIT_COMP
    bl l_msg
Ldc_pop:
    mov x0, x24
    bl _objc_autoreleasePoolPop
    mov w0, #0
    b _pm_ep_28
Ldc_fail0:
    mov w0, #-1
    ret

.globl _pm_metal_init
.p2align 2
_pm_metal_init:
    mov x9, x30
    bl _pm_pro_24
    sub sp, sp, #16
    adrp x19, l_g_metal@PAGE
    add x19, x19, l_g_metal@PAGEOFF
    mov x20, x0
    ldrb w8, [x19, #GM_INITIALIZED]
    cbnz w8, Lmi_done
    mov w8, #1
    strb w8, [x19, #GM_INITIALIZED]
    movz x21, #(PM_METAL_BLOB_RAW_LEN & 0xffff)
    movk x21, #((PM_METAL_BLOB_RAW_LEN >> 16) & 0xffff), lsl #16
    str x21, [sp]
    mov x0, x21
    bl _malloc
    str x0, [x19, #GM_BLOB]
    cbz x0, Lmi_done
    mov x1, sp
    adrp x2, l_pm_metal_blob_z@PAGE
    add x2, x2, l_pm_metal_blob_z@PAGEOFF
    movz x3, #(PM_METAL_BLOB_Z_LEN & 0xffff)
    movk x3, #((PM_METAL_BLOB_Z_LEN >> 16) & 0xffff), lsl #16
    bl _uncompress
    cbnz w0, Lmi_done
    ldr x21, [x19, #GM_BLOB]
    mov x22, #0
Lmi_scan:
    cmp x22, #S_COUNT
    b.hs Lmi_str
    mov x0, x21
    bl _sel_registerName
    add x23, x19, #GM_SEL
    str x0, [x23, x22, lsl #3]
    b Lmi_adv
Lmi_str:
    sub x8, x22, #S_COUNT
    add x23, x19, #GM_CLS_NAMES
    str x21, [x23, x8, lsl #3]
Lmi_adv:
    ldrb w8, [x21], #1
    cbnz w8, Lmi_adv
    add x22, x22, #1
    cmp x22, #(S_COUNT + C_COUNT + 1)
    b.lo Lmi_scan
    bl _objc_autoreleasePoolPush
    mov x22, x0
    bl _MTLCreateSystemDefaultDevice
    str x0, [x19, #GM_DEVICE]
    cbz x0, Lmi_pop
    mov x1, #S_NEW_Q3
    bl l_msg
    str x0, [x19, #GM_QUEUE3]
    cbz x0, Lmi_pop
    mov x0, x21
    bl l_compile_lib
    str x0, [x19, #GM_LIBRARY]
    cbz x0, Lmi_pop
    bl l_get_pso_grep
    cbz x0, Lmi_pop
    mov x1, #S_RESP_SEL
    add x8, x19, #GM_SEL
    ldr x2, [x8, #(S_NEW_Q4 * 8)]
    bl l_dev_msg
    tbz x0, #0, Lmi_avail
    mov x1, #S_SUP_FAM
    mov x2, #5002
    bl l_dev_msg
    tbz x0, #0, Lmi_avail
    adrp x23, l_m4_init_tbl@PAGE
    add x23, x23, l_m4_init_tbl@PAGEOFF
    mov x24, #0
Lmi_m4l:
    ldrb w1, [x23, x24]
    add x9, x23, #4
    ldrb w21, [x9, x24]
    bl l_dev_msg
    str x0, [x19, x21]
    cbz x0, Lmi_avail
    add x24, x24, #1
    cmp x24, #4
    b.lo Lmi_m4l
    mov w0, #C_ARGTBL
    mov w1, #S_SET_MAXBIND
    mov x2, #8
    mov w3, #S_NEW_ARGTBL
    bl l_new_m4_obj
    str x0, [x19, #GM_ARGTBL4]
    cbz x0, Lmi_avail
    mov w0, #C_RSET
    mov w1, #S_SET_INITCAP
    mov x2, #16
    mov w3, #S_NEW_RSET
    bl l_new_m4_obj
    str x0, [x19, #GM_RSET4]
    cbz x0, Lmi_avail
    mov x1, #S_COMMIT
    bl l_msg
    mov w0, #GM_RSET4
    mov x1, #S_REQ_RES
    bl l_gm_msg
    mov w0, #GM_QUEUE4
    mov x1, #S_ADD_RSET
    ldr x2, [x19, #GM_RSET4]
    bl l_gm_msg
    mov w8, #1
    strb w8, [x19, #GM_M4_ACTIVE]
Lmi_avail:
    mov w8, #1
    strb w8, [x19, #GM_AVAILABLE]
    strb w8, [x19, #(GM_INFO + OFF_MINFO_AVAIL)]
    ldrb w9, [x19, #GM_M4_ACTIVE]
    strb w9, [x19, #(GM_INFO + OFF_MINFO_M4)]
    mov x1, #S_NAME
    bl l_dev_msg
    mov x1, #S_UTF8
    bl l_msg
    cbz x0, Lmi_maxtg
    mov x1, x0
    add x0, x19, #(GM_INFO + OFF_MINFO_NAME)
    mov x2, #127
    bl _strncpy
Lmi_maxtg:
    mov w8, #1024
    str w8, [x19, #(GM_INFO + OFF_MINFO_MAXTG)]
Lmi_pop:
    mov x0, x22
    bl _objc_autoreleasePoolPop
Lmi_done:
    cbz x20, Lmi_retcode
    mov x0, x20
    add x1, x19, #GM_INFO
    mov x2, #SZ_PM_METAL_INFO
    bl _memcpy
Lmi_retcode:
    ldrb w8, [x19, #GM_AVAILABLE]
    cmp w8, #0
    mov w9, #-1
    csel w0, wzr, w9, ne
    b _pm_ep_24

.globl _pm_metal_shutdown
.p2align 2
_pm_metal_shutdown:
    adrp x8, l_g_metal@PAGE
    add x8, x8, l_g_metal@PAGEOFF
    ldrb w9, [x8, #GM_INITIALIZED]
    cbz w9, Lms_ret
    mov x9, x30
    bl _pm_pro_20
    mov x19, x8
    ldr x0, [x19, #GM_RSET4]
    cbz x0, Lms_rel_start
    ldr x0, [x19, #GM_QUEUE4]
    cbz x0, Lms_end_res
    mov x1, #S_REM_RSET
    ldr x2, [x19, #GM_RSET4]
    bl l_msg
Lms_end_res:
    mov w0, #GM_RSET4
    mov x1, #S_END_RES
    bl l_gm_msg
Lms_rel_start:
    mov x20, #GM_RSET4
Lms_rel_loop:
    ldr x0, [x19, x20]
    bl l_obj_release
    add x20, x20, #8
    cmp x20, #GM_EV_VAL
    b.lo Lms_rel_loop
    ldr x0, [x19, #GM_LIB_EXTRA]
    bl l_obj_release
    ldr x0, [x19, #GM_BLOB]
    bl _free
    ldr x0, [x19, #GM_BLOB_EXTRA]
    bl _free
    mov x0, x19
    mov x1, #1024
    bl _pm_zero
    b _pm_ep_20
Lms_ret:
    ret

.globl _pm_metal_is_available
.p2align 2
_pm_metal_is_available:
    adrp x8, l_g_metal@PAGE
    add x8, x8, l_g_metal@PAGEOFF
    ldrb w0, [x8, #GM_AVAILABLE]
    ret

.globl _pm_metal_get_info
.p2align 2
_pm_metal_get_info:
    cbz x0, Lmgi_ret
    adrp x1, l_g_metal@PAGE
    add x1, x1, l_g_metal@PAGEOFF
    add x1, x1, #GM_INFO
    mov x2, #SZ_PM_METAL_INFO
    b _memcpy
Lmgi_ret:
    ret

.globl _pm_metal_buf_create
.p2align 2
_pm_metal_buf_create:
    adrp x8, l_g_metal@PAGE
    add x8, x8, l_g_metal@PAGEOFF
    ldrb w9, [x8, #GM_AVAILABLE]
    cbz w9, Lmbc_null
    mov x9, x30
    bl _pm_pro_22
    mov x19, x8
    mov x9, #4096
    cmp x0, x9
    csel x20, x9, x0, lo
    mov x1, #S_NEWBUF
    mov x2, x20
    mov x3, #0
    bl l_dev_msg
    cbz x0, Lmbc_pop
    mov x21, x0
    ldrb w8, [x19, #GM_M4_ACTIVE]
    cbz w8, Lmbc_alloc
    ldr x0, [x19, #GM_RSET4]
    mov x1, x21
    bl l_rset_add_and_commit
Lmbc_alloc:
    mov x0, #1
    mov x1, #16
    bl _calloc
    cbz x0, Lmbc_pop
    stp x21, x20, [x0]
Lmbc_pop:
    b _pm_ep_22
Lmbc_null:
    mov x0, #0
    ret

.globl _pm_metal_buf_data
.p2align 2
_pm_metal_buf_data:
    cbz x0, Lmbd_null
    ldr x0, [x0]
    cbz x0, Lmbd_null
    b l_buf_contents
Lmbd_null:
    mov x0, #0
    ret

.globl _pm_metal_buf_destroy
.p2align 2
_pm_metal_buf_destroy:
    cbz x0, Lmbx_ret
    mov x9, x30
    bl _pm_pro_20m
    ldr x20, [x19]
    cbz x20, Lmbx_free
    adrp x8, l_g_metal@PAGE
    add x8, x8, l_g_metal@PAGEOFF
    ldrb w9, [x8, #GM_M4_ACTIVE]
    cbz w9, Lmbx_rel
    mov w0, #GM_RSET4
    mov x1, #S_REM_ALLOC
    mov x2, x20
    bl l_gm_msg
    mov w0, #GM_RSET4
    mov x1, #S_COMMIT
    bl l_gm_msg
Lmbx_rel:
    mov x0, x20
    bl l_obj_release
Lmbx_free:
    mov x0, x19
    bl _free
    b _pm_ep_20
Lmbx_ret:
    ret

.p2align 2
l_run_grep_dispatch:
    mov x9, x30
    bl _pm_pro_28
    sub sp, sp, #48
    mov x19, x0
    mov x20, x2
    mov x21, x6
    mov x22, x7
    mov x23, x8
    mov w24, w5
    stp x1, x3, [sp]
    str x4, [sp, #16]
    mov w0, #3
    mov x1, #4
    bl l_ensure_slot_buf
    mov x25, x0
    str x0, [sp, #24]
    mov x8, #1
    cmp x22, #0
    csel x1, x22, x8, ne
    lsl x1, x1, #3
    mov w0, #4
    bl l_ensure_slot_buf
    mov x26, x0
    str x0, [sp, #32]
    mov x0, x25
    bl l_buf_contents
    mov x27, x0
    str wzr, [x27]
    add w8, w24, #15
    lsr w8, w8, #4
    add w8, w8, #3
    lsr w8, w8, #2
    cmp w8, #0
    csinc w8, w8, wzr, ne
    add w8, w8, #255
    lsr w3, w8, #8
    mov x0, x19
    mov x1, sp
    mov x2, #5
    mov x4, x20
    bl l_dispatch_compute
    ldr w28, [x27]
    cmp x28, x22
    csel x24, x28, x22, lo
    cbz x21, Lrgd_cnt
    cbz x24, Lrgd_cnt
    mov x0, x26
    bl l_buf_contents
    mov x1, x0
    mov x0, x21
    lsl x2, x24, #3
    bl _memcpy
Lrgd_cnt:
    cbz x23, Lrgd_done
    str x28, [x23]
Lrgd_done:
    mov w0, #0
    b _pm_ep_28

.p2align 2
l_run_grep_on_buf:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #16
    mov x23, x4
    and w24, w5, #1
    mov x25, x6
    mov x26, x7
    mov x27, x8
    mov w0, #1
    mov x1, x22
    mov x2, x23
    bl l_slot_copy_in
    mov x28, x0
    mov w0, #2
    mov x1, #20
    bl l_ensure_slot_buf
    str x0, [sp]
    bl l_buf_contents
    stp w21, w23, [x0]
    stp w24, w26, [x0, #8]
    mov w9, #64
    str w9, [x0, #16]
    bl l_get_pso_grep
    sub x5, x21, x23
    add w5, w5, #1
    mov x1, x19
    mov x2, x20
    mov x3, x28
    ldr x4, [sp]
    mov x6, x25
    mov x7, x26
    mov x8, x27
    bl l_run_grep_dispatch
    b _pm_ep_28

.globl _pm_metal_grep_resident
.p2align 2
_pm_metal_grep_resident:
    adrp x8, l_g_metal@PAGE
    add x8, x8, l_g_metal@PAGEOFF
    ldrb w9, [x8, #GM_AVAILABLE]
    cbz w9, Lmgr_err
    cbz x0, Lmgr_err
    ldr x9, [x0]
    cbz x9, Lmgr_err
    cbz x3, Lmgr_zero
    cmp x3, x1
    b.hi Lmgr_zero
    mov x8, x7
    mov x7, x6
    mov x6, x5
    mov w5, w4
    mov x4, x3
    mov x3, x2
    mov x2, x1
    mov x1, #0
    mov x0, x9
    b l_run_grep_on_buf
Lmgr_zero:
    cbz x7, Lmgr_zret
    str xzr, [x7]
Lmgr_zret:
    mov w0, #0
    ret
Lmgr_err:
    mov w0, #-1
    ret

.globl _pm_metal_grep_scan
.p2align 2
_pm_metal_grep_scan:
    adrp x8, l_g_metal@PAGE
    add x8, x8, l_g_metal@PAGEOFF
    ldrb w9, [x8, #GM_AVAILABLE]
    cbz w9, Lmgs_err
    cbz x3, Lmgs_zero
    cmp x3, x1
    b.hi Lmgs_zero
    mov x9, x30
    bl _pm_pro_26
    sub sp, sp, #16
    mov x19, x1
    mov x20, x2
    mov x21, x3
    mov w22, w4
    mov x23, x5
    mov x24, x6
    mov x25, x7
    str xzr, [sp]
    mov x2, sp
    bl l_map_or_copy_corpus
    ldr x1, [sp]
    mov x2, x19
    mov x3, x20
    mov x4, x21
    mov w5, w22
    mov x6, x23
    mov x7, x24
    mov x8, x25
    bl l_run_grep_on_buf
    mov w26, w0
    ldr x0, [sp]
    bl l_obj_release
    mov w0, w26
    b _pm_ep_26
Lmgs_zero:
    cbz x7, Lmgs_zret
    str xzr, [x7]
Lmgs_zret:
    mov w0, #0
    ret
Lmgs_err:
    mov w0, #-1
    ret

.globl _pm_metal_multi_grep_resident
.p2align 2
_pm_metal_multi_grep_resident:
    ldr x8, [sp]
    adrp x9, l_g_metal@PAGE
    add x9, x9, l_g_metal@PAGEOFF
    ldrb w10, [x9, #GM_AVAILABLE]
    cbz w10, Lmmg_err
    cbz x0, Lmmg_err
    ldr x9, [x0]
    cbz x9, Lmmg_err
    cbz x4, Lmmg_zero
    cmp x4, #8
    b.hi Lmmg_zero
    cbz x1, Lmmg_zero
    mov x9, x30
    bl _pm_pro_28
    sub sp, sp, #128
    ldr x19, [x0]
    mov x20, x1
    mov x21, x2
    mov x22, x3
    mov x23, x4
    and w24, w5, #1
    mov x25, x6
    mov x26, x7
    ldr x27, [x29, #16]
    mov x0, sp
    mov x1, #112
    bl _pm_zero
    stp w20, w23, [sp]
    stp w24, w26, [sp, #8]
    mov x8, #0
    mov x9, #0
    movz w13, #0x0101
    movk w13, #0x0101, lsl #16
Lmmg_ploop:
    add x14, sp, #16
    str w9, [x14, x8, lsl #2]
    ldr w10, [x22, x8, lsl #2]
    add x14, sp, #48
    str w10, [x14, x8, lsl #2]
    mov w11, #0
    cbz w10, Lmmg_b0_done
    ldr x12, [x21, x8, lsl #3]
    ldrb w11, [x12]
Lmmg_b0_done:
    cbz w24, Lmmg_no_ic
    orr w11, w11, #0x20
Lmmg_no_ic:
    mul w11, w11, w13
    add x14, sp, #80
    str w11, [x14, x8, lsl #2]
    add x9, x9, x10
    add x8, x8, #1
    cmp x8, x23
    b.lo Lmmg_ploop
    mov x10, #16
    cmp x9, #0
    csel x1, x9, x10, ne
    mov w0, #1
    bl l_ensure_slot_buf
    str x0, [sp, #112]
    bl l_buf_contents
    mov x28, x0
    mov x24, #0
Lmmg_cloop:
    ldr w2, [x22, x24, lsl #2]
    cbz w2, Lmmg_cnext
    add x8, sp, #16
    ldr w9, [x8, x24, lsl #2]
    add x0, x28, x9
    ldr x1, [x21, x24, lsl #3]
    bl _memcpy
Lmmg_cnext:
    add x24, x24, #1
    cmp x24, x23
    b.lo Lmmg_cloop
    mov w0, #2
    mov x1, sp
    mov x2, #112
    bl l_slot_copy_in
    str x0, [sp, #120]
    mov w0, #K_MULTI
    bl l_get_pso_extra
    mov x1, x19
    mov x2, #0
    ldr x3, [sp, #112]
    ldr x4, [sp, #120]
    mov w5, w20
    mov x6, x25
    mov x7, x26
    mov x8, x27
    bl l_run_grep_dispatch
    b _pm_ep_28
Lmmg_zero:
    cbz x8, Lmmg_zret
    str xzr, [x8]
Lmmg_zret:
    mov w0, #0
    ret
Lmmg_err:
    mov w0, #-1
    ret

.globl _pm_metal_batch_hash_score
.p2align 2
_pm_metal_batch_hash_score:
    adrp x8, l_g_metal@PAGE
    add x8, x8, l_g_metal@PAGEOFF
    ldrb w9, [x8, #GM_AVAILABLE]
    cbz w9, Lmbh_err
    cbz x3, Lmbh_zero
    mov x9, x30
    bl _pm_pro_26
    sub sp, sp, #64
    mov x26, x0
    mov x19, x1
    mov x20, x2
    mov x21, x3
    mov x22, x4
    mov x23, x5
    mov x24, x6
    mov x25, x7
    mov x8, #0
    mov x9, #0
Lmbh_max_loop:
    ldr w10, [x19, x8, lsl #2]
    ldr w11, [x20, x8, lsl #2]
    add x10, x10, x11
    cmp x10, x9
    csel x9, x10, x9, hi
    add x8, x8, #1
    cmp x8, x21
    b.lo Lmbh_max_loop
    str xzr, [sp, #56]
    mov x0, x26
    mov x1, x9
    add x2, sp, #56
    bl l_map_or_copy_corpus
    str x0, [sp]
    mov w0, #1
    mov x1, x19
    lsl x2, x21, #2
    bl l_slot_copy_in
    str x0, [sp, #8]
    mov w0, #2
    mov x1, x20
    lsl x2, x21, #2
    bl l_slot_copy_in
    str x0, [sp, #16]
    mov w0, #3
    mov x1, x22
    mov x2, x23
    bl l_slot_copy_in
    str x0, [sp, #24]
    mov w0, #4
    mov x1, #8
    bl l_ensure_slot_buf
    str x0, [sp, #32]
    bl l_buf_contents
    stp w21, w23, [x0]
    mov w0, #5
    lsl x1, x21, #3
    bl l_ensure_slot_buf
    str x0, [sp, #40]
    mov w0, #6
    lsl x1, x21, #2
    bl l_ensure_slot_buf
    str x0, [sp, #48]
    mov w0, #K_HASH
    bl l_get_pso_extra
    add x8, x21, #255
    lsr x8, x8, #8
    mov x1, sp
    mov x2, #7
    mov w3, w8
    ldr x4, [sp, #56]
    bl l_dispatch_compute
    cbz x24, Lmbh_scores
    ldr x0, [sp, #40]
    bl l_buf_contents
    mov x1, x0
    mov x0, x24
    lsl x2, x21, #3
    bl _memcpy
Lmbh_scores:
    cbz x25, Lmbh_rel
    ldr x0, [sp, #48]
    bl l_buf_contents
    mov x1, x0
    mov x0, x25
    lsl x2, x21, #2
    bl _memcpy
Lmbh_rel:
    ldr x0, [sp, #56]
    bl l_obj_release
    mov w0, #0
    b _pm_ep_26
Lmbh_zero:
    mov w0, #0
    ret
Lmbh_err:
    mov w0, #-1
    ret

.globl _pm_metal_subagent_reduce
.p2align 2
_pm_metal_subagent_reduce:
    adrp x8, l_g_metal@PAGE
    add x8, x8, l_g_metal@PAGEOFF
    ldrb w9, [x8, #GM_AVAILABLE]
    cbz w9, Lmsr_err
    cbz x2, Lmsr_err
    stp xzr, xzr, [x2]
    stp xzr, xzr, [x2, #16]
    str xzr, [x2, #32]
    cbz x1, Lmsr_zero
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #32
    add x8, x20, #255
    lsr x8, x8, #8
    uxtw x22, w8
    mov w0, #0
    mov x1, x19
    lsl x2, x20, #5
    bl l_slot_copy_in
    str x0, [sp]
    mov w0, #1
    mov x1, #4
    bl l_ensure_slot_buf
    str x0, [sp, #8]
    bl l_buf_contents
    str w20, [x0]
    mov w0, #2
    add x1, x22, x22, lsl #2
    lsl x1, x1, #3
    bl l_ensure_slot_buf
    str x0, [sp, #16]
    mov w0, #K_REDUCE
    bl l_get_pso_extra
    mov x1, sp
    mov x2, #3
    mov w3, w22
    mov x4, #0
    bl l_dispatch_compute
    ldr x0, [sp, #16]
    bl l_buf_contents
    mov w8, #0
    mov w9, #0
    mov w10, #0
    mov w11, #0
    mov x12, #0
    mov x13, #0
    mov x14, #0
Lmsr_loop:
    ldp w15, w16, [x0, #OFF_GSUM_COMP]
    add w8, w8, w15
    add w9, w9, w16
    ldp w15, w16, [x0, #OFF_GSUM_ABORT]
    add w10, w10, w15
    add w11, w11, w16
    ldp x15, x16, [x0, #OFF_GSUM_TOK]
    add x12, x12, x15
    add x13, x13, x16
    ldr x15, [x0, #OFF_GSUM_MLAT]
    cmp x15, x14
    csel x14, x15, x14, hi
    add x0, x0, #SZ_PM_GPU_SUM
    subs x22, x22, #1
    b.ne Lmsr_loop
    stp w8, w9, [x21, #OFF_GSUM_COMP]
    stp w10, w11, [x21, #OFF_GSUM_ABORT]
    stp x12, x13, [x21, #OFF_GSUM_TOK]
    str x14, [x21, #OFF_GSUM_MLAT]
    mov w0, #0
    b _pm_ep_22
Lmsr_zero:
    mov w0, #0
    ret
Lmsr_err:
    mov w0, #-1
    ret

.globl _pm_metal_batch_route
.p2align 2
_pm_metal_batch_route:
    adrp x8, l_g_metal@PAGE
    add x8, x8, l_g_metal@PAGEOFF
    ldrb w9, [x8, #GM_AVAILABLE]
    cbz w9, Lmbr_err
    cbz x0, Lmbr_err
    ldr x9, [x0, #OFF_TTBL_SLOTS]
    cbz x9, Lmbr_err
    cbz x2, Lmbr_zero
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #32
    ldr x23, [x19, #OFF_TTBL_MASK]
    add x23, x23, #1
    mov w0, #0
    lsl x1, x23, #4
    bl l_ensure_slot_buf
    str x0, [sp]
    bl l_buf_contents
    ldr x8, [x19, #OFF_TTBL_SLOTS]
    mov x9, x23
Lmbr_sloop:
    ldr x10, [x8, #OFF_TSLOT_HASH]
    ldr w11, [x8, #OFF_TSLOT_IDX]
    stp x10, x11, [x0], #16
    add x8, x8, #SZ_PM_TOOL_SLOT
    subs x9, x9, #1
    b.ne Lmbr_sloop
    mov w0, #1
    mov x1, #16
    bl l_ensure_slot_buf
    str x0, [sp, #8]
    bl l_buf_contents
    ldr x8, [x19, #OFF_TTBL_MASK]
    uxtw x9, w21
    stp x8, x9, [x0]
    mov w0, #2
    mov x1, x20
    lsl x2, x21, #3
    bl l_slot_copy_in
    str x0, [sp, #16]
    mov w0, #3
    lsl x1, x21, #2
    bl l_ensure_slot_buf
    str x0, [sp, #24]
    mov w0, #K_ROUTE
    bl l_get_pso_extra
    add x8, x21, #255
    lsr x8, x8, #8
    mov x1, sp
    mov x2, #4
    mov w3, w8
    mov x4, #0
    bl l_dispatch_compute
    ldr x0, [sp, #24]
    bl l_buf_contents
    mov x1, x0
    mov x0, x22
    lsl x2, x21, #2
    bl _memcpy
    mov w0, #0
    b _pm_ep_24
Lmbr_zero:
    mov w0, #0
    ret
Lmbr_err:
    mov w0, #-1
    ret

.section __TEXT,__const
l_m4_init_tbl:
    .byte S_NEW_Q4, S_NEW_ALLOC, S_NEW_CB, S_NEW_EV
    .byte GM_QUEUE4, GM_ALLOC4, GM_CMDBUF4, GM_EVENT4

.zerofill __DATA,__bss,l_g_metal,1024,4

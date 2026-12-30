.include "pm_asm_abi.inc"
.include "pm_auth_blob_z.inc"

.equ CMD_CACHE_MAX, 4
.equ OFF_CC_USED, 0
.equ OFF_CC_OK, 4
.equ OFF_CC_CMD, 8
.equ OFF_CC_VAL, 264
.equ SZ_CC_SLOT, 8464

.equ LOCK_SLOT_MAX, 8
.equ OFF_LS_USED, 0
.equ OFF_LS_STOP, 4
.equ OFF_LS_DEV, 8
.equ OFF_LS_INO, 16
.equ OFF_LS_TH, 24
.equ OFF_LS_PATH, 32
.equ SZ_LOCK_SLOT, 1088

.equ OFF_STAT_DEV, 0
.equ OFF_STAT_INO, 8
.equ SYS_S_IFLNK, 40960
.equ SYS_WNOHANG, 1

.section __TEXT,__const
.p2align 2
Lcs_k_scopes:
    .asciz "scopes"
Lcs_j_fscopes:
    .asciz ",\n    \"scopes\": ["
Lcs_j_arr_sep:
    .asciz ", "
Lcs_openai_id:
    .asciz "openai"
Lcs_chatgpt_id:
    .asciz "openai-chatgpt"

.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.p2align 2
l_astr_ensure:
    adrp x17, Lauth_bss@PAGE
    add x17, x17, Lauth_bss@PAGEOFF
    ldar x16, [x17]
    cmp x16, #2
    b.eq Lae_done
    mov x16, #PM_AUTH_BLOB_RAW_LEN
    adrp x15, Lpm_auth_blob_z@PAGE
    add x15, x15, Lpm_auth_blob_z@PAGEOFF
    mov x14, #PM_AUTH_BLOB_Z_LEN
    b _pm_zlib_unpack_once
Lae_done:
    ret

.p2align 2
l_as:
    adrp x9, Lauth_bss@PAGE
    add x9, x9, Lauth_bss@PAGEOFF
    add x0, x9, w0, uxtw
    ret

.p2align 2
l_acpy:
    cbz x2, Lac_done
    cbnz x1, Lac_go
    strb wzr, [x0]
    ret
Lac_go:
    sub x2, x2, #1
    mov x3, #0
Lac_l:
    cmp x3, x2
    b.hs Lac_t
    ldrb w4, [x1, x3]
    cbz w4, Lac_t
    strb w4, [x0, x3]
    add x3, x3, #1
    b Lac_l
Lac_t:
    strb wzr, [x0, x3]
Lac_done:
    ret

.p2align 2
l_acpy_n:
    cbz x3, Lacn_done
    cbnz x1, Lacn_go
    strb wzr, [x0]
    ret
Lacn_go:
    sub x3, x3, #1
    cmp x2, x3
    csel x2, x3, x2, hi
    mov x4, #0
Lacn_l:
    cmp x4, x2
    b.hs Lacn_t
    ldrb w5, [x1, x4]
    strb w5, [x0, x4]
    add x4, x4, #1
    b Lacn_l
Lacn_t:
    strb wzr, [x0, x4]
Lacn_done:
    ret

.p2align 2
l_cstr_skip:
    ldrb w11, [x0], #1
    cbnz w11, l_cstr_skip
    ret

.p2align 2
l_lock_spin_acq:
    adrp x9, Llock_tbl_spin@PAGE
    add x9, x9, Llock_tbl_spin@PAGEOFF
Llsa_try:
    mov x10, #0
    mov x11, #1
    casal x10, x11, [x9]
    cbz x10, Llsa_ok
    yield
    b Llsa_try
Llsa_ok:
    ret

.p2align 2
l_lock_spin_rel:
    adrp x9, Llock_tbl_spin@PAGE
    add x9, x9, Llock_tbl_spin@PAGEOFF
    stlr xzr, [x9]
    ret

.p2align 2
l_lock_renew_fn:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #160
    bl _pm_now_ms
    mov x20, x0
Llr_loop:
    add x9, x19, #OFF_LS_STOP
    ldar w10, [x9]
    cbnz w10, Llr_done
    mov w0, #2000
    bl _usleep
    add x9, x19, #OFF_LS_STOP
    ldar w10, [x9]
    cbnz w10, Llr_done
    bl _pm_now_ms
    sub x9, x0, x20
    mov w10, #5000
    cmp x9, x10
    b.lo Llr_loop
    mov x20, x0
    add x0, x19, #OFF_LS_PATH
    add x1, sp, #0
    bl _lstat
    cbnz w0, Llr_done
    ldr w9, [sp, #OFF_STAT_DEV]
    ldr w10, [x19, #OFF_LS_DEV]
    cmp w9, w10
    b.ne Llr_done
    ldr x9, [sp, #OFF_STAT_INO]
    ldr x10, [x19, #OFF_LS_INO]
    cmp x9, x10
    b.ne Llr_done
    add x0, x19, #OFF_LS_PATH
    mov x1, #0
    bl _utimes
    b Llr_loop
Llr_done:
    mov x0, #0
    b _pm_ep_22

.p2align 2
l_decode_prov:
    mov x9, x30
    bl _pm_pro_22m
    mov x0, x20
    mov x1, #SZ_PM_PMETA
    bl _pm_zero
    ldrb w9, [x19], #1
    str w9, [x20, #OFF_PM_KIND]
    ldrb w9, [x19], #1
    str w9, [x20, #OFF_PM_FLAGS]
    ldrb w9, [x19], #1
    ldrb w10, [x19], #1
    orr w9, w9, w10, lsl #8
    mov w10, #1000
    mul w9, w9, w10
    str w9, [x20, #OFF_PM_CTXW]
    add x0, x20, #OFF_PM_ID
    mov x1, x19
    mov w2, #32
    bl l_acpy
    mov x0, x19
    bl l_cstr_skip
    mov x19, x0
    add x0, x20, #OFF_PM_NAME
    mov x1, x19
    mov w2, #40
    bl l_acpy
    mov x0, x19
    bl l_cstr_skip
    mov x19, x0
    add x0, x20, #OFF_PM_MODEL
    mov x1, x19
    mov w2, #64
    bl l_acpy
    mov x0, x19
    bl l_cstr_skip
    mov x19, x0
    add x0, x20, #OFF_PM_URL
    mov x1, x19
    mov w2, #128
    bl l_acpy
    mov x0, x19
    bl l_cstr_skip
    mov x19, x0
    add x0, x20, #OFF_PM_ENVK
    mov x1, x19
    mov w2, #40
    bl l_acpy
    mov x0, x19
    bl l_cstr_skip
    b _pm_ep_22

.globl _pm_auth_provider_count
.p2align 2
_pm_auth_provider_count:
    mov x0, #PM_AUTH_PROV_COUNT
    ret

.globl _pm_auth_provider_get
.p2align 2
_pm_auth_provider_get:
    mov x9, x30
    bl _pm_pro_22m
    cbz x20, Lapg_no
    cmp x19, #PM_AUTH_PROV_COUNT
    b.hs Lapg_no
    bl l_astr_ensure
    mov w0, #AS_PROV_TBL
    bl l_as
    mov x21, x0
    mov x22, #0
Lapg_sk:
    cmp x22, x19
    b.hs Lapg_dec
    ldrb w9, [x21]
    cmp w9, #0xff
    b.eq Lapg_no
    add x21, x21, #4
    mov w9, #5
Lapg_sks:
    mov x0, x21
    bl l_cstr_skip
    mov x21, x0
    subs w9, w9, #1
    b.ne Lapg_sks
    add x22, x22, #1
    b Lapg_sk
Lapg_dec:
    ldrb w9, [x21]
    cmp w9, #0xff
    b.eq Lapg_no
    mov x0, x21
    mov x1, x20
    bl l_decode_prov
    mov w0, #1
    b _pm_ep_22
Lapg_no:
    mov w0, #0
    b _pm_ep_22

.globl _pm_auth_provider_find
.p2align 2
_pm_auth_provider_find:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #336
    cbz x19, Lapf_no
    ldrb w9, [x19]
    cbz w9, Lapf_no
    mov x21, #0
    mov w22, #-1
Lapf_l:
    cmp x21, #PM_AUTH_PROV_COUNT
    b.hs Lapf_fb
    mov x0, x21
    mov x1, sp
    bl _pm_auth_provider_get
    cbz w0, Lapf_fb
    add x0, sp, #OFF_PM_ID
    mov x1, x19
    bl _strcasecmp
    cbz w0, Lapf_hit
    tbnz w22, #31, Lapf_chk_nm
    b Lapf_nx
Lapf_chk_nm:
    add x0, sp, #OFF_PM_NAME
    mov x1, x19
    bl _strcasecmp
    cbnz w0, Lapf_nx
    mov w22, w21
Lapf_nx:
    add x21, x21, #1
    b Lapf_l
Lapf_hit:
    cbz x20, Lapf_hret
    mov x0, x20
    mov x1, sp
    mov w2, #SZ_PM_PMETA
    bl _memcpy
Lapf_hret:
    mov w0, w21
    b _pm_ep_26
Lapf_fb:
    tbnz w22, #31, Lapf_no
    cbz x20, Lapf_fret
    mov x0, x22
    mov x1, x20
    bl _pm_auth_provider_get
Lapf_fret:
    mov w0, w22
    b _pm_ep_26
Lapf_no:
    mov w0, #-1
    b _pm_ep_26

.globl _pm_auth_agent_dir
.p2align 2
_pm_auth_agent_dir:
    mov x9, x30
    bl _pm_pro_26m
    cbz x19, Laad_0
    cmp x20, #4
    b.lo Laad_0
    strb wzr, [x19]
    bl l_astr_ensure
    mov w0, #AS_AGENT_DIR_ENV
    bl l_as
    bl _getenv
    mov x21, x0
    cbz x21, Laad_home
    ldrb w9, [x21]
    cbz w9, Laad_home
    cmp w9, #0x7e
    b.ne Laad_cp_env
    ldrb w10, [x21, #1]
    cbz w10, Laad_tilde
    cmp w10, #0x2f
    b.ne Laad_cp_env
Laad_tilde:
    mov w0, #AS_HOME
    bl l_as
    bl _getenv
    cbz x0, Laad_0
    ldrb w9, [x0]
    cbz w9, Laad_0
    mov x22, x0
    bl _strlen
    mov x23, x0
    add x0, x21, #1
    bl _strlen
    mov x24, x0
    add x25, x23, x24
    cmp x25, x20
    b.hs Laad_0
    mov x0, x19
    mov x1, x22
    mov x2, x23
    bl _memcpy
    add x0, x19, x23
    add x1, x21, #1
    mov x2, x24
    bl _memcpy
    strb wzr, [x19, x25]
    b Laad_trim
Laad_cp_env:
    mov x0, x21
    bl _strlen
    mov x22, x0
    cmp x22, x20
    b.hs Laad_0
    mov x0, x19
    mov x1, x21
    add x2, x22, #1
    bl _memcpy
    b Laad_trim
Laad_home:
    mov w0, #AS_HOME
    bl l_as
    bl _getenv
    cbz x0, Laad_0
    ldrb w9, [x0]
    cbz w9, Laad_0
    mov x21, x0
    bl _strlen
    mov x22, x0
    mov w0, #AS_PI_AGENT_REL
    bl l_as
    mov x23, x0
    bl _strlen
    mov x24, x0
    add x25, x22, x24
    cmp x25, x20
    b.hs Laad_0
    mov x0, x19
    mov x1, x21
    mov x2, x22
    bl _memcpy
    add x0, x19, x22
    mov x1, x23
    add x2, x24, #1
    bl _memcpy
Laad_trim:
    mov x0, x19
    bl _strlen
    mov x22, x0
Laad_tl:
    cmp x22, #1
    b.ls Laad_ret
    sub x9, x22, #1
    ldrb w10, [x19, x9]
    cmp w10, #0x2f
    b.ne Laad_ret
    strb wzr, [x19, x9]
    mov x22, x9
    b Laad_tl
Laad_ret:
    mov w0, w22
    b _pm_ep_26
Laad_0:
    cbz x19, Laad_0r
    cbz x20, Laad_0r
    strb wzr, [x19]
Laad_0r:
    mov w0, #0
    b _pm_ep_26

.globl _pm_auth_path
.p2align 2
_pm_auth_path:
    mov x9, x30
    bl _pm_pro_24m
    cbz x19, Lap_0
    cmp x20, #16
    b.lo Lap_0
    mov x0, x19
    mov x1, x20
    bl _pm_auth_agent_dir
    cbz w0, Lap_0
    mov x21, x0
    mov w0, #AS_AUTH_FILE
    bl l_as
    mov x22, x0
    bl _strlen
    mov x23, x0
    add x9, x21, x23
    cmp x9, x20
    b.hs Lap_0
    add x0, x19, x21
    mov x1, x22
    add x2, x23, #1
    bl _memcpy
    add x0, x21, x23
    b _pm_ep_24
Lap_0:
    cbz x19, Lap_0r
    cbz x20, Lap_0r
    strb wzr, [x19]
Lap_0r:
    mov w0, #0
    b _pm_ep_24

.p2align 2
l_mkdir_p_0700:
    mov x9, x30
    bl _pm_pro_22m
    sub sp, sp, #1040
    cbz x19, Lmp_ret
    mov x0, x19
    bl _strlen
    cmp x0, #1024
    b.hs Lmp_ret
    mov x0, sp
    mov x1, x19
    mov w2, #1024
    bl l_acpy
    mov x20, #1
Lmp_l:
    ldrb w9, [sp, x20]
    cbz w9, Lmp_fin
    cmp w9, #0x2f
    b.ne Lmp_nx
    strb wzr, [sp, x20]
    mov x0, sp
    mov w1, #0x1c0
    bl _mkdir
    mov w9, #0x2f
    strb w9, [sp, x20]
Lmp_nx:
    add x20, x20, #1
    b Lmp_l
Lmp_fin:
    mov x0, sp
    mov w1, #0x1c0
    bl _mkdir
    cbnz w0, Lmp_ret
    mov x0, sp
    mov w1, #0x1c0
    bl _chmod
Lmp_ret:
    b _pm_ep_22

.globl _pm_auth_lock
.p2align 2
_pm_auth_lock:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #1216
    cbz x19, Lalk_fail
    cbz x20, Lalk_fail
    cmp x21, #16
    b.lo Lalk_fail
    bl l_astr_ensure
    mov x0, x19
    bl _strlen
    mov x23, x0
    add x9, x23, #6
    cmp x9, x21
    b.hi Lalk_fail
    cmp x9, #1056
    b.hi Lalk_fail
    add x0, sp, #16
    mov x1, x19
    add x2, x23, #1
    bl _memcpy
    add x0, sp, #16
    mov w1, #0x2f
    bl _strrchr
    cbz x0, Lalk_mkname
    strb wzr, [x0]
    add x0, sp, #16
    bl l_mkdir_p_0700
Lalk_mkname:
    mov x0, x20
    mov x1, x19
    mov x2, x23
    bl _memcpy
    mov w0, #AS_LOCK_SFX
    bl l_as
    mov x1, x0
    add x0, x20, x23
    mov x2, #6
    bl _memcpy
    cmp w22, #0
    mov w9, #30000
    csel w22, w22, w9, gt
    bl _pm_now_ms
    add x24, x0, w22, uxtw
Lalk_try:
    mov x0, x20
    mov w1, #0x1c0
    bl _mkdir
    cbz w0, Lalk_got
    bl ___error
    ldr w9, [x0]
    cmp w9, #SYS_EEXIST
    b.ne Lalk_fail
    mov x0, x20
    add x1, sp, #1056
    bl _lstat
    cbnz w0, Lalk_wait
    ldr x25, [sp, #(1056 + OFF_STAT_MTIME_SEC)]
    mov w9, #1000
    mul x25, x25, x9
    bl _pm_now_ms
    sub x9, x0, x25
    mov w10, #30000
    cmp x9, x10
    b.le Lalk_wait
    mov x0, x20
    bl _rmdir
    cbz w0, Lalk_try
    b Lalk_wait
Lalk_wait:
    bl _pm_now_ms
    cmp x0, x24
    b.hs Lalk_fail
    mov w0, #20000
    bl _usleep
    b Lalk_try
Lalk_got:
    mov x0, x20
    add x1, sp, #1056
    bl _lstat
    cbnz w0, Lalk_ok
    ldr w25, [sp, #(1056 + OFF_STAT_DEV)]
    ldr x26, [sp, #(1056 + OFF_STAT_INO)]
    bl l_lock_spin_acq
    adrp x27, Llock_slots@PAGE
    add x27, x27, Llock_slots@PAGEOFF
    mov w28, #0
Lalk_sl:
    cmp w28, #LOCK_SLOT_MAX
    b.hs Lalk_sl_none
    mov w9, #SZ_LOCK_SLOT
    madd x10, x28, x9, x27
    ldr w11, [x10, #OFF_LS_USED]
    cbz w11, Lalk_sl_hit
    add w28, w28, #1
    b Lalk_sl
Lalk_sl_hit:
    mov x27, x10
    mov w9, #1
    str w9, [x27, #OFF_LS_USED]
    add x9, x27, #OFF_LS_STOP
    stlr wzr, [x9]
    str w25, [x27, #OFF_LS_DEV]
    str x26, [x27, #OFF_LS_INO]
    str xzr, [x27, #OFF_LS_TH]
    add x0, x27, #OFF_LS_PATH
    mov x1, x20
    mov w2, #1056
    bl l_acpy
    bl l_lock_spin_rel
    add x0, x27, #OFF_LS_TH
    mov x1, #0
    adrp x2, l_lock_renew_fn@PAGE
    add x2, x2, l_lock_renew_fn@PAGEOFF
    mov x3, x27
    bl _pthread_create
    cbz w0, Lalk_ok
    str xzr, [x27, #OFF_LS_TH]
    b Lalk_ok
Lalk_sl_none:
    bl l_lock_spin_rel
Lalk_ok:
    mov w0, #0
    b _pm_ep_28
Lalk_fail:
    mov w0, #-1
    b _pm_ep_28

.globl _pm_auth_unlock
.p2align 2
_pm_auth_unlock:
    cbz x0, Lau_ret0
    ldrb w9, [x0]
    cbz w9, Lau_ret0
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #160
    bl l_lock_spin_acq
    adrp x20, Llock_slots@PAGE
    add x20, x20, Llock_slots@PAGEOFF
    mov w21, #0
    mov x22, #0
Lau_find:
    cmp w21, #LOCK_SLOT_MAX
    b.hs Lau_f_done
    mov w9, #SZ_LOCK_SLOT
    madd x23, x21, x9, x20
    ldr w9, [x23, #OFF_LS_USED]
    cbz w9, Lau_fnx
    add x0, x23, #OFF_LS_PATH
    mov x1, x19
    bl _strcmp
    cbnz w0, Lau_fnx
    mov x22, x23
    add x9, x22, #OFF_LS_STOP
    mov w10, #1
    stlr w10, [x9]
    b Lau_f_done
Lau_fnx:
    add w21, w21, #1
    b Lau_find
Lau_f_done:
    bl l_lock_spin_rel
    cbz x22, Lau_end
    ldr x23, [x22, #OFF_LS_TH]
    cbz x23, Lau_chk_ino
    mov x0, x23
    mov x1, #0
    bl _pthread_join
Lau_chk_ino:
    ldr w24, [x22, #OFF_LS_DEV]
    ldr x25, [x22, #OFF_LS_INO]
    mov x0, x19
    add x1, sp, #0
    bl _lstat
    cbnz w0, Lau_clr
    ldr w9, [sp, #OFF_STAT_DEV]
    cmp w9, w24
    b.ne Lau_clr
    ldr x9, [sp, #OFF_STAT_INO]
    cmp x9, x25
    b.ne Lau_clr
    mov x0, x19
    bl _rmdir
Lau_clr:
    bl l_lock_spin_acq
    mov x0, x22
    mov w1, #SZ_LOCK_SLOT
    bl _pm_zero
    bl l_lock_spin_rel
Lau_end:
    b _pm_ep_26
Lau_ret0:
    ret

.p2align 2
l_read_file_raw:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #176
    str xzr, [x20]
    mov w9, #-1
    cbz x21, Lrfr_noex
    str w9, [x21]
Lrfr_noex:
    mov x0, x19
    mov w1, #(SYS_O_RDONLY | SYS_O_CLOEXEC)
    str xzr, [sp]
    bl _open
    cmp w0, #0
    b.ge Lrfr_open_ok
    bl ___error
    ldr w9, [x0]
    cmp w9, #SYS_ENOENT
    b.ne Lrfr_miss
    cbz x21, Lrfr_miss
    mov w9, #1
    str w9, [x21]
    b Lrfr_miss
Lrfr_open_ok:
    mov w22, w0
    mov w0, w22
    add x1, sp, #16
    bl _fstat
    cbnz w0, Lrfr_cl
    ldr x23, [sp, #(16 + OFF_STAT_SIZE)]
    cbnz x23, Lrfr_sz_nz
    cbz x21, Lrfr_cl
    mov w9, #1
    str w9, [x21]
    b Lrfr_cl
Lrfr_sz_nz:
    cmp x23, #0
    b.lt Lrfr_cl
    movz x9, #0x40, lsl #16
    cmp x23, x9
    b.hi Lrfr_cl
    add x0, x23, #1
    bl _malloc
    cbz x0, Lrfr_cl
    mov x24, x0
    mov x25, #0
Lrfr_rd:
    cmp x25, x23
    b.hs Lrfr_eof
    mov w0, w22
    add x1, x24, x25
    sub x2, x23, x25
    bl _read
    cmp x0, #0
    b.gt Lrfr_rd_add
    b.eq Lrfr_eof
    bl ___error
    ldr w9, [x0]
    cmp w9, #SYS_EINTR
    b.eq Lrfr_rd
    mov x0, x24
    mov x1, x23
    bl _pm_zero
    mov x0, x24
    bl _free
    b Lrfr_cl
Lrfr_rd_add:
    add x25, x25, x0
    b Lrfr_rd
Lrfr_eof:
    strb wzr, [x24, x25]
    mov w0, w22
    bl _close
    cmp x25, #3
    b.lo Lrfr_nobom
    ldrb w9, [x24]
    cmp w9, #0xef
    b.ne Lrfr_nobom
    ldrb w9, [x24, #1]
    cmp w9, #0xbb
    b.ne Lrfr_nobom
    ldrb w9, [x24, #2]
    cmp w9, #0xbf
    b.ne Lrfr_nobom
    sub x25, x25, #3
    mov x0, x24
    add x1, x24, #3
    add x2, x25, #1
    bl _memmove
Lrfr_nobom:
    str x25, [x20]
    cbz x21, Lrfr_okret
    str wzr, [x21]
Lrfr_okret:
    mov x0, x24
    b _pm_ep_26
Lrfr_cl:
    mov w0, w22
    bl _close
Lrfr_miss:
    mov x0, #0
    b _pm_ep_26

.p2align 2
l_is_all_ws:
    mov x2, #0
Liaw_l:
    cmp x2, x1
    b.hs Liaw_yes
    ldrb w3, [x0, x2]
    cmp w3, #0x20
    b.eq Liaw_nx
    cmp w3, #0x09
    b.eq Liaw_nx
    cmp w3, #0x0a
    b.eq Liaw_nx
    cmp w3, #0x0d
    b.ne Liaw_no
Liaw_nx:
    add x2, x2, #1
    b Liaw_l
Liaw_yes:
    mov w0, #1
    ret
Liaw_no:
    mov w0, #0
    ret

.p2align 2
l_parse_cred_obj:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #32
    mov x0, x20
    mov w1, #SZ_PM_AUTH_CRED
    bl _pm_zero
    mov w0, #AS_K_TYPE
    bl l_as
    mov x1, x0
    mov x0, x19
    add x2, sp, #0
    bl _pm_json_get_str
    cbz w0, Lpco_0
    mov w0, #AS_V_API_KEY
    bl l_as
    mov x2, x0
    ldp x0, x1, [sp, #0]
    cmp x1, #7
    b.ne Lpco_chk_oa
    mov x1, x2
    mov w2, #7
    bl _memcmp
    cbnz w0, Lpco_chk_oa
    mov w9, #1
    str w9, [x20, #OFF_AC_TYPE]
    mov w0, #AS_K_KEY
    bl l_as
    mov x1, x0
    mov x0, x19
    add x2, sp, #0
    bl _pm_json_get_str
    cbz w0, Lpco_ak_env
    ldp x1, x2, [sp, #0]
    mov w3, #PM_AUTH_KEY_MAX_V
    cmp x2, x3
    b.hs Lpco_ovf
    add x0, x20, #OFF_AC_KEY
    bl l_acpy_n
Lpco_ak_env:
    mov w0, #AS_K_ENV
    bl l_as
    mov x1, x0
    mov x0, x19
    bl _pm_json_obj_get
    cbz x0, Lpco_ok
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lpco_ok
    ldr x21, [x0, #OFF_JVAL_OBJ_ENTRIES]
    ldr x22, [x0, #OFF_JVAL_OBJ_COUNT]
    mov x23, #0
    mov w24, #0
Lpco_el:
    cmp x23, x22
    b.hs Lpco_edone
    add x9, x23, x23, lsl #1
    add x25, x21, x9, lsl #3
    ldr x26, [x25, #OFF_JKV_VAL]
    cbz x26, Lpco_enx
    ldr w9, [x26, #OFF_JVAL_TYPE]
    cmp w9, #3
    b.ne Lpco_enx
    cmp w24, #PM_AUTH_MAX_ENV_V
    b.hs Lpco_ovf
    ldp x1, x2, [x25, #OFF_JKV_KEY]
    cmp x2, #48
    b.hs Lpco_ovf
    ldp x1, x2, [x26, #OFF_JVAL_STR]
    mov w3, #PM_AUTH_ENV_VAL_MAX_V
    cmp x2, x3
    b.hs Lpco_ovf
    mov w9, #OFF_AC_ENV
    add x10, x20, x9
    mov w9, #SZ_PM_AUTH_ENV
    madd x10, x24, x9, x10
    str x10, [sp, #16]
    add x0, x10, #OFF_AE_NAME
    ldp x1, x2, [x25, #OFF_JKV_KEY]
    mov w3, #48
    bl l_acpy_n
    ldr x10, [sp, #16]
    add x0, x10, #OFF_AE_VAL
    ldp x1, x2, [x26, #OFF_JVAL_STR]
    mov w3, #PM_AUTH_ENV_VAL_MAX_V
    bl l_acpy_n
    add w24, w24, #1
Lpco_enx:
    add x23, x23, #1
    b Lpco_el
Lpco_edone:
    str w24, [x20, #OFF_AC_ENV_CNT]
    b Lpco_ok
Lpco_chk_oa:
    mov w0, #AS_V_OAUTH
    bl l_as
    mov x2, x0
    ldp x0, x1, [sp, #0]
    cmp x1, #5
    b.ne Lpco_0
    mov x1, x2
    mov w2, #5
    bl _memcmp
    cbnz w0, Lpco_0
    mov w9, #2
    str w9, [x20, #OFF_AC_TYPE]
    mov w0, #AS_K_ACCESS
    bl l_as
    mov x1, x0
    mov x0, x19
    add x2, sp, #0
    bl _pm_json_get_str
    cbz w0, Lpco_oa_ref
    ldp x1, x2, [sp, #0]
    mov w3, #PM_AUTH_KEY_MAX_V
    cmp x2, x3
    b.hs Lpco_ovf
    add x0, x20, #OFF_AC_KEY
    bl l_acpy_n
Lpco_oa_ref:
    mov w0, #AS_K_REFRESH
    bl l_as
    mov x1, x0
    mov x0, x19
    add x2, sp, #0
    bl _pm_json_get_str
    cbz w0, Lpco_oa_exp
    ldp x1, x2, [sp, #0]
    mov w3, #PM_AUTH_REF_MAX_V
    cmp x2, x3
    b.hs Lpco_ovf
    mov w9, #OFF_AC_REFRESH
    add x0, x20, x9
    bl l_acpy_n
Lpco_oa_exp:
    mov w0, #AS_K_EXPIRES
    bl l_as
    mov x1, x0
    mov x0, x19
    add x2, sp, #0
    bl _pm_json_get_num
    cbz w0, Lpco_oa_cid
    ldr d0, [sp, #0]
    fcvtzs x9, d0
    str x9, [x20, #OFF_AC_EXPIRES]
Lpco_oa_cid:
    mov w0, #AS_K_CLIENT_ID
    bl l_as
    mov x1, x0
    mov x0, x19
    add x2, sp, #0
    bl _pm_json_get_str
    cbnz w0, Lpco_oa_cid_cp
    mov w0, #AS_K_ACCT_ID
    bl l_as
    mov x1, x0
    mov x0, x19
    add x2, sp, #0
    bl _pm_json_get_str
    cbz w0, Lpco_oa_sc
Lpco_oa_cid_cp:
    ldp x1, x2, [sp, #0]
    mov w3, #128
    cmp x2, x3
    b.hs Lpco_ovf
    mov w9, #OFF_AC_EXTRA_ID
    add x0, x20, x9
    bl l_acpy_n
Lpco_oa_sc:
    mov w0, #AS_K_SCOPE
    bl l_as
    mov x1, x0
    mov x0, x19
    add x2, sp, #0
    bl _pm_json_get_str
    cbz w0, Lpco_oa_scs
    ldp x1, x2, [sp, #0]
    mov w3, #PM_AUTH_SCOPE_MAX_V
    cmp x2, x3
    b.hs Lpco_ovf
    mov w9, #OFF_AC_EXTRA_SC
    add x0, x20, x9
    bl l_acpy_n
    b Lpco_ok
Lpco_oa_scs:
    adrp x1, Lcs_k_scopes@PAGE
    add x1, x1, Lcs_k_scopes@PAGEOFF
    mov x0, x19
    bl _pm_json_obj_get
    cbz x0, Lpco_ok
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #4
    b.ne Lpco_ok
    ldr x21, [x0, #OFF_JVAL_ARR_ITEMS]
    ldr x22, [x0, #OFF_JVAL_ARR_COUNT]
    mov x23, #0
    mov x24, #0
    mov w9, #OFF_AC_EXTRA_SC
    add x25, x20, x9
Lpco_scl:
    cmp x23, x22
    b.hs Lpco_sc_done
    ldr x26, [x21, x23, lsl #3]
    cbz x26, Lpco_sc_nx
    ldr w9, [x26, #OFF_JVAL_TYPE]
    cmp w9, #3
    b.ne Lpco_sc_nx
    ldp x27, x28, [x26, #OFF_JVAL_STR]
    cbz x28, Lpco_sc_nx
    cbz x24, Lpco_sc_cp
    add x9, x24, #1
    cmp x9, #PM_AUTH_SCOPE_MAX_V
    b.hs Lpco_ovf
    mov w10, #0x20
    strb w10, [x25, x24]
    mov x24, x9
Lpco_sc_cp:
    add x9, x24, x28
    cmp x9, #PM_AUTH_SCOPE_MAX_V
    b.hs Lpco_ovf
    add x0, x25, x24
    mov x1, x27
    mov x2, x28
    bl _memcpy
    add x24, x24, x28
Lpco_sc_nx:
    add x23, x23, #1
    b Lpco_scl
Lpco_sc_done:
    strb wzr, [x25, x24]
Lpco_ok:
    mov w0, #1
    b _pm_ep_28
Lpco_ovf:
    mov x0, x20
    bl _pm_auth_zero_cred
    mov w0, #-1
    b _pm_ep_28
Lpco_0:
    mov w0, #0
    b _pm_ep_28

.globl _pm_auth_zero_cred
.p2align 2
_pm_auth_zero_cred:
    cbz x0, Lazc_ret
    mov w1, #SZ_PM_AUTH_CRED
Lazc_l:
    strb wzr, [x0], #1
    subs w1, w1, #1
    b.ne Lazc_l
Lazc_ret:
    ret

.globl _pm_auth_read
.p2align 2
_pm_auth_read:
    mov x9, x30
    bl _pm_pro_26m
    sub sp, sp, #1088
    cbz x20, Lar_m1
    mov x0, x20
    bl _pm_auth_zero_cred
    cbz x19, Lar_0
    ldrb w9, [x19]
    cbz w9, Lar_0
    bl l_astr_ensure
    add x0, sp, #48
    mov w1, #1024
    bl _pm_auth_path
    cbz w0, Lar_m1
    add x0, sp, #48
    add x1, sp, #0
    add x2, sp, #8
    bl l_read_file_raw
    mov x21, x0
    ldr x22, [sp, #0]
    cbnz x21, Lar_got
    ldr w9, [sp, #8]
    cmp w9, #1
    b.eq Lar_0
    b Lar_m1
Lar_got:
    mov x0, x21
    mov x1, x22
    bl l_is_all_ws
    cbnz w0, Lar_free0
    add x0, sp, #16
    lsl x1, x22, #4
    movz x9, #0x4, lsl #16
    add x1, x1, x9
    bl _pm_arena_init
    add x0, sp, #16
    mov x1, x21
    mov x2, x22
    mov x3, #0
    bl _pm_json_parse
    mov x23, x0
    mov w24, #-2
    cbz x23, Lar_clean
    ldr w9, [x23, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lar_clean
    mov w24, #0
    mov x0, x23
    mov x1, x19
    bl _pm_json_obj_get
    cbz x0, Lar_clean
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lar_clean
    mov x1, x20
    bl l_parse_cred_obj
    mov w24, w0
Lar_clean:
    ldr x0, [sp, #(16 + OFF_ARENA_BASE)]
    ldr x1, [sp, #(16 + OFF_ARENA_CAP)]
    cbz x0, Lar_ad
    bl _pm_zero
Lar_ad:
    add x0, sp, #16
    bl _pm_arena_destroy
    mov x0, x21
    mov x1, x22
    bl _pm_zero
    mov x0, x21
    bl _free
    mov w0, w24
    b _pm_ep_26
Lar_free0:
    mov x0, x21
    mov x1, x22
    bl _pm_zero
    mov x0, x21
    bl _free
Lar_0:
    mov w0, #0
    b _pm_ep_26
Lar_m1:
    mov w0, #-1
    b _pm_ep_26

.p2align 2
l_emit_as:
    mov x9, x30
    bl _pm_pro_20m
    mov w0, w20
    bl l_as
    mov x1, x0
    mov x0, x19
    bl _pm_buf_append_cstr
    b _pm_ep_20

.p2align 2
l_emit_jstr_cstr:
    mov x9, x30
    bl _pm_pro_20m
    mov x0, x20
    bl _strlen
    mov x2, x0
    mov x0, x19
    mov x1, x20
    bl _pm_buf_append_json_str
    b _pm_ep_20

.p2align 2
l_emit_scopes_arr:
    mov x9, x30
    bl _pm_pro_26m
    mov x0, x19
    adrp x1, Lcs_j_fscopes@PAGE
    add x1, x1, Lcs_j_fscopes@PAGEOFF
    bl _pm_buf_append_cstr
    mov x21, x20
    mov w22, #0
Lesa_skip:
    ldrb w9, [x21]
    cbz w9, Lesa_end
    cmp w9, #0x20
    b.hi Lesa_tok
    add x21, x21, #1
    b Lesa_skip
Lesa_tok:
    mov x23, x21
Lesa_te:
    ldrb w9, [x23]
    cbz w9, Lesa_emit
    cmp w9, #0x20
    b.ls Lesa_emit
    add x23, x23, #1
    b Lesa_te
Lesa_emit:
    cbz w22, Lesa_e0
    mov x0, x19
    adrp x1, Lcs_j_arr_sep@PAGE
    add x1, x1, Lcs_j_arr_sep@PAGEOFF
    bl _pm_buf_append_cstr
Lesa_e0:
    mov w22, #1
    mov x0, x19
    mov x1, x21
    sub x2, x23, x21
    bl _pm_buf_append_json_str
    mov x21, x23
    b Lesa_skip
Lesa_end:
    mov x0, x19
    mov w1, #0x5d
    bl _pm_buf_append_char
    b _pm_ep_26

.p2align 2
l_emit_cred_json:
    mov x9, x30
    bl _pm_pro_24m
    mov x24, x21
    ldr w9, [x20, #OFF_AC_TYPE]
    cmp w9, #2
    b.eq Lecj_oa
    mov x0, x19
    mov w1, #AS_J_AK0
    bl l_emit_as
    ldrb w9, [x20, #OFF_AC_KEY]
    cbz w9, Lecj_ak_env
    mov x0, x19
    mov w1, #AS_J_FKEY
    bl l_emit_as
    mov x0, x19
    add x1, x20, #OFF_AC_KEY
    bl l_emit_jstr_cstr
Lecj_ak_env:
    ldr w21, [x20, #OFF_AC_ENV_CNT]
    cbz w21, Lecj_end
    mov x0, x19
    mov w1, #AS_J_FENV
    bl l_emit_as
    mov w22, #0
Lecj_el:
    cmp w22, w21
    b.hs Lecj_eend
    cbz w22, Lecj_en0
    mov x0, x19
    mov w1, #AS_J_SEP
    bl l_emit_as
Lecj_en0:
    mov w9, #OFF_AC_ENV
    add x23, x20, x9
    mov w9, #SZ_PM_AUTH_ENV
    madd x23, x22, x9, x23
    mov x0, x19
    mov w1, #AS_J_IND6
    bl l_emit_as
    mov x0, x19
    add x1, x23, #OFF_AE_NAME
    bl l_emit_jstr_cstr
    mov x0, x19
    mov w1, #AS_J_COL
    bl l_emit_as
    mov x0, x19
    add x1, x23, #OFF_AE_VAL
    bl l_emit_jstr_cstr
    add w22, w22, #1
    b Lecj_el
Lecj_eend:
    mov x0, x19
    mov w1, #AS_J_ENV_END
    bl l_emit_as
    b Lecj_end
Lecj_oa:
    mov x0, x19
    mov w1, #AS_J_OA0
    bl l_emit_as
    mov x0, x19
    mov w1, #AS_J_FACC
    bl l_emit_as
    mov x0, x19
    add x1, x20, #OFF_AC_KEY
    bl l_emit_jstr_cstr
    mov x0, x19
    mov w1, #AS_J_FREF
    bl l_emit_as
    mov w9, #OFF_AC_REFRESH
    add x1, x20, x9
    mov x0, x19
    bl l_emit_jstr_cstr
    mov x0, x19
    mov w1, #AS_J_FEXP
    bl l_emit_as
    mov x0, x19
    ldr x1, [x20, #OFF_AC_EXPIRES]
    bl _pm_buf_append_i64
    mov w9, #OFF_AC_EXTRA_ID
    ldrb w9, [x20, x9]
    cbz w9, Lecj_oa_sc
    mov w22, #AS_J_FCID
    cbz x24, Lecj_oa_cidk
    mov w0, #AS_CODEX_ID
    bl l_as
    mov x1, x0
    mov x0, x24
    bl _strcmp
    mov w9, #AS_J_FAID
    cmp w0, #0
    csel w22, w9, w22, eq
Lecj_oa_cidk:
    mov x0, x19
    mov w1, w22
    bl l_emit_as
    mov w9, #OFF_AC_EXTRA_ID
    add x1, x20, x9
    mov x0, x19
    bl l_emit_jstr_cstr
Lecj_oa_sc:
    mov w9, #OFF_AC_EXTRA_SC
    ldrb w9, [x20, x9]
    cbz w9, Lecj_end
    cbz x24, Lecj_oa_sc_str
    mov x0, x24
    adrp x1, Lcs_openai_id@PAGE
    add x1, x1, Lcs_openai_id@PAGEOFF
    bl _strcmp
    cbz w0, Lecj_oa_sc_arr
    mov x0, x24
    adrp x1, Lcs_chatgpt_id@PAGE
    add x1, x1, Lcs_chatgpt_id@PAGEOFF
    bl _strcmp
    cbnz w0, Lecj_oa_sc_str
Lecj_oa_sc_arr:
    mov x0, x19
    mov w9, #OFF_AC_EXTRA_SC
    add x1, x20, x9
    bl l_emit_scopes_arr
    b Lecj_end
Lecj_oa_sc_str:
    mov x0, x19
    mov w1, #AS_J_FSCP
    bl l_emit_as
    mov w9, #OFF_AC_EXTRA_SC
    add x1, x20, x9
    mov x0, x19
    bl l_emit_jstr_cstr
Lecj_end:
    mov x0, x19
    mov w1, #AS_J_OBJ_END
    bl l_emit_as
    b _pm_ep_24

.p2align 2
l_resolve_write_target:
    mov x9, x30
    bl _pm_pro_24m
    sub sp, sp, #1216
    mov x0, x19
    mov x1, x20
    bl _realpath
    cbnz x0, Lrwt_ok
    mov x0, x19
    add x1, sp, #0
    bl _lstat
    cbnz w0, Lrwt_orig
    ldrh w9, [sp, #OFF_STAT_MODE]
    and w9, w9, #SYS_S_IFMT
    cmp w9, #SYS_S_IFLNK
    b.ne Lrwt_orig
    mov x0, x19
    add x1, sp, #160
    mov x2, #1023
    bl _readlink
    cmp x0, #0
    b.le Lrwt_orig
    add x9, sp, #160
    strb wzr, [x9, x0]
    mov x22, x0
    ldrb w10, [x9]
    cmp w10, #0x2f
    b.ne Lrwt_rel
    cmp x22, x21
    b.hs Lrwt_err
    mov x0, x20
    mov x1, x9
    add x2, x22, #1
    bl _memcpy
    b Lrwt_mkp
Lrwt_rel:
    mov x0, x19
    mov w1, #0x2f
    bl _strrchr
    cbz x0, Lrwt_orig
    sub x23, x0, x19
    add x23, x23, #1
    add x9, x23, x22
    cmp x9, x21
    b.hs Lrwt_err
    mov x0, x20
    mov x1, x19
    mov x2, x23
    bl _memcpy
    add x0, x20, x23
    add x1, sp, #160
    add x2, x22, #1
    bl _memcpy
Lrwt_mkp:
    add x0, sp, #160
    mov x1, x20
    mov w2, #1024
    bl l_acpy
    add x0, sp, #160
    mov w1, #0x2f
    bl _strrchr
    cbz x0, Lrwt_ok
    strb wzr, [x0]
    add x0, sp, #160
    bl l_mkdir_p_0700
    b Lrwt_ok
Lrwt_orig:
    mov x0, x19
    bl _strlen
    cmp x0, x21
    b.hs Lrwt_err
    mov x1, x19
    add x2, x0, #1
    mov x0, x20
    bl _memcpy
Lrwt_ok:
    mov w0, #0
    b _pm_ep_24
Lrwt_err:
    mov w0, #-1
    b _pm_ep_24

.p2align 2
l_auth_modify:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #4096
    sub sp, sp, #320
    str w21, [sp, #120]
    cbz x19, Lam_m1
    ldrb w9, [x19]
    cbz w9, Lam_m1
    bl l_astr_ensure
    add x0, sp, #128
    mov w1, #1024
    bl _pm_auth_path
    cbz w0, Lam_m1
    ldr w9, [sp, #120]
    cbz w9, Lam_nolock
    add x0, sp, #128
    add x1, sp, #1152
    mov w2, #1056
    mov w3, #30000
    bl _pm_auth_lock
    cbnz w0, Lam_m1
    b Lam_read
Lam_nolock:
    add x0, sp, #2208
    add x1, sp, #128
    mov w2, #1024
    bl l_acpy
    add x0, sp, #2208
    mov w1, #0x2f
    bl _strrchr
    cbz x0, Lam_read
    strb wzr, [x0]
    add x0, sp, #2208
    bl l_mkdir_p_0700
Lam_read:
    add x0, sp, #128
    add x1, sp, #0
    add x2, sp, #8
    bl l_read_file_raw
    mov x21, x0
    ldr x22, [sp, #0]
    cbnz x21, Lam_have_f
    ldr w9, [sp, #8]
    cmp w9, #1
    b.eq Lam_have_f
    mov w28, #-1
    b Lam_unl
Lam_have_f:
    add x0, sp, #16
    lsl x1, x22, #4
    movz x9, #0x4, lsl #16
    add x1, x1, x9
    bl _pm_arena_init
    mov x23, #0
    cbz x21, Lam_build
    mov x0, x21
    mov x1, x22
    bl l_is_all_ws
    cbnz w0, Lam_build
    add x0, sp, #16
    mov x1, x21
    mov x2, x22
    mov x3, #0
    bl _pm_json_parse
    mov x23, x0
    cbz x23, Lam_broken
    ldr w9, [x23, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lam_broken
Lam_build:
    add x0, sp, #48
    mov w1, #512
    bl _pm_buf_init
    add x0, sp, #48
    mov w1, #AS_J_OPEN
    bl l_emit_as
    mov w24, #0
    mov w25, #0
    cbz x23, Lam_emit_new
    ldr x26, [x23, #OFF_JVAL_OBJ_ENTRIES]
    ldr x27, [x23, #OFF_JVAL_OBJ_COUNT]
    mov x28, #0
Lam_el:
    cmp x28, x27
    b.hs Lam_emit_new
    add x9, x28, x28, lsl #1
    add x9, x26, x9, lsl #3
    str x9, [sp, #80]
    ldp x0, x1, [x9, #OFF_JKV_KEY]
    str x1, [sp, #88]
    mov x0, x19
    bl _strlen
    ldr x1, [sp, #88]
    cmp x0, x1
    b.ne Lam_keep
    ldr x9, [sp, #80]
    ldr x0, [x9, #OFF_JKV_KEY]
    mov x1, x19
    ldr x2, [sp, #88]
    bl _memcmp
    cbnz w0, Lam_keep
    mov w25, #1
    b Lam_enx
Lam_keep:
    cbz w24, Lam_kn0
    add x0, sp, #48
    mov w1, #AS_J_SEP
    bl l_emit_as
Lam_kn0:
    add x0, sp, #48
    mov w1, #AS_J_IND2
    bl l_emit_as
    ldr x9, [sp, #80]
    add x0, sp, #48
    ldp x1, x2, [x9, #OFF_JKV_KEY]
    bl _pm_buf_append_json_str
    add x0, sp, #48
    mov w1, #AS_J_COL
    bl l_emit_as
    ldr x9, [sp, #80]
    ldr x0, [x9, #OFF_JKV_VAL]
    add x1, sp, #48
    bl _pm_json_stringify
    add w24, w24, #1
Lam_enx:
    add x28, x28, #1
    b Lam_el
Lam_emit_new:
    cbz x20, Lam_chk_del
    cbz w24, Lam_nn0
    add x0, sp, #48
    mov w1, #AS_J_SEP
    bl l_emit_as
Lam_nn0:
    add x0, sp, #48
    mov w1, #AS_J_IND2
    bl l_emit_as
    add x0, sp, #48
    mov x1, x19
    bl l_emit_jstr_cstr
    add x0, sp, #48
    mov w1, #AS_J_COL
    bl l_emit_as
    add x0, sp, #48
    mov x1, x20
    mov x2, x19
    bl l_emit_cred_json
    add w24, w24, #1
    b Lam_close_j
Lam_chk_del:
    cbnz w25, Lam_close_j
    mov w28, #0
    b Lam_clean_buf
Lam_close_j:
    cbnz w24, Lam_cj_ne
    add x0, sp, #48
    bl _pm_buf_clear
    add x0, sp, #48
    mov w1, #AS_J_EMPTY
    bl l_emit_as
    b Lam_write
Lam_cj_ne:
    add x0, sp, #48
    mov w1, #AS_J_CLOSE
    bl l_emit_as
Lam_write:
    add x0, sp, #128
    add x1, sp, #2208
    mov w2, #1024
    bl l_resolve_write_target
    mov w28, #-1
    cbnz w0, Lam_clean_buf
    bl _getpid
    mov w26, w0
    bl _arc4random
    mov w27, w0
    add x9, sp, #2208
    stp x9, x26, [sp, #96]
    str x27, [sp, #112]
    mov w0, #AS_TMP_FMT
    bl l_as
    mov x2, x0
    add x0, sp, #3232
    mov w1, #1088
    ldp x9, x10, [sp, #96]
    ldr x11, [sp, #112]
    sub sp, sp, #32
    stp x9, x10, [sp, #0]
    str x11, [sp, #16]
    bl _snprintf
    add sp, sp, #32
    cmp w0, #0
    b.le Lam_clean_buf
    cmp w0, #1088
    b.ge Lam_clean_buf
    add x0, sp, #3232
    movz w1, #(SYS_O_WRONLY | SYS_O_CREAT | SYS_O_EXCL)
    movk w1, #0x0100, lsl #16
    sub sp, sp, #16
    mov x9, #0x180
    str x9, [sp, #0]
    bl _open
    add sp, sp, #16
    mov w26, w0
    mov w28, #-1
    cmp w26, #0
    b.lt Lam_clean_buf
    mov w0, w26
    mov w1, #0x180
    bl _fchmod
    mov w0, w26
    ldp x1, x2, [sp, #(48 + OFF_BUF_DATA)]
    bl _pm_write_all
    mov w27, w0
    mov w0, w26
    bl _fsync
    mov w0, w26
    bl _close
    cbnz w27, Lam_unlk_tmp
    add x0, sp, #3232
    add x1, sp, #2208
    bl _rename
    cbnz w0, Lam_unlk_tmp
    cmp x20, #0
    mov w9, #0
    mov w10, #1
    csel w28, w9, w10, ne
    b Lam_clean_buf
Lam_unlk_tmp:
    add x0, sp, #3232
    bl _unlink
    mov w28, #-1
Lam_clean_buf:
    ldp x0, x1, [sp, #(48 + OFF_BUF_DATA)]
    cbz x0, Lam_bfree
    bl _pm_zero
Lam_bfree:
    add x0, sp, #48
    bl _pm_buf_free
    b Lam_clean
Lam_broken:
    mov w28, #-2
Lam_clean:
    ldr x0, [sp, #(16 + OFF_ARENA_BASE)]
    ldr x1, [sp, #(16 + OFF_ARENA_CAP)]
    cbz x0, Lam_ad
    bl _pm_zero
Lam_ad:
    add x0, sp, #16
    bl _pm_arena_destroy
    cbz x21, Lam_unl
    mov x0, x21
    mov x1, x22
    bl _pm_zero
    mov x0, x21
    bl _free
Lam_unl:
    ldr w9, [sp, #120]
    cbz w9, Lam_ret
    add x0, sp, #1152
    bl _pm_auth_unlock
Lam_ret:
    mov w0, w28
    b _pm_ep_28
Lam_m1:
    mov w0, #-1
    b _pm_ep_28

.globl _pm_auth_write
.p2align 2
_pm_auth_write:
    cbz x1, Law_m1
    mov w2, #1
    b l_auth_modify
Law_m1:
    mov w0, #-1
    ret

.globl _pm_auth_write_locked
.globl _pm_auth_write_unlocked
.p2align 2
_pm_auth_write_locked:
_pm_auth_write_unlocked:
    cbz x1, Lawl_m1
    mov w2, #0
    b l_auth_modify
Lawl_m1:
    mov w0, #-1
    ret

.globl _pm_auth_delete
.p2align 2
_pm_auth_delete:
    mov x1, #0
    mov w2, #1
    b l_auth_modify

.globl _pm_auth_list
.p2align 2
_pm_auth_list:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #1104
    cbz x21, Lal_0
    bl l_astr_ensure
    add x0, sp, #64
    mov w1, #1024
    bl _pm_auth_path
    cbz w0, Lal_0
    add x0, sp, #64
    add x1, sp, #0
    add x2, sp, #8
    bl l_read_file_raw
    mov x22, x0
    ldr x23, [sp, #0]
    cbz x22, Lal_0
    add x0, sp, #16
    lsl x1, x23, #4
    movz x9, #0x4, lsl #16
    add x1, x1, x9
    bl _pm_arena_init
    add x0, sp, #16
    mov x1, x22
    mov x2, x23
    mov x3, #0
    bl _pm_json_parse
    mov x24, #0
    cbz x0, Lal_clean
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lal_clean
    ldr x25, [x0, #OFF_JVAL_OBJ_ENTRIES]
    ldr x26, [x0, #OFF_JVAL_OBJ_COUNT]
    mov x27, #0
Lal_l:
    cmp x27, x26
    b.hs Lal_clean
    cmp x24, x21
    b.hs Lal_clean
    add x9, x27, x27, lsl #1
    add x28, x25, x9, lsl #3
    cbz x19, Lal_ty
    mov w9, #48
    madd x0, x24, x9, x19
    ldp x1, x2, [x28, #OFF_JKV_KEY]
    mov w3, #48
    bl l_acpy_n
Lal_ty:
    cbz x20, Lal_inc
    mov w9, #0
    strb w9, [x20, x24]
    ldr x0, [x28, #OFF_JKV_VAL]
    cbz x0, Lal_inc
    ldr w9, [x0, #OFF_JVAL_TYPE]
    cmp w9, #5
    b.ne Lal_inc
    mov w0, #AS_K_TYPE
    bl l_as
    mov x1, x0
    ldr x0, [x28, #OFF_JKV_VAL]
    add x2, sp, #48
    bl _pm_json_get_str
    cbz w0, Lal_inc
    ldp x9, x10, [sp, #48]
    mov w11, #0
    cmp x10, #7
    b.ne Lal_to
    ldrb w12, [x9]
    cmp w12, #0x61
    b.ne Lal_to
    mov w11, #1
    b Lal_st
Lal_to:
    cmp x10, #5
    b.ne Lal_st
    ldrb w12, [x9]
    cmp w12, #0x6f
    b.ne Lal_st
    mov w11, #2
Lal_st:
    strb w11, [x20, x24]
Lal_inc:
    add x24, x24, #1
    add x27, x27, #1
    b Lal_l
Lal_clean:
    ldr x0, [sp, #(16 + OFF_ARENA_BASE)]
    ldr x1, [sp, #(16 + OFF_ARENA_CAP)]
    cbz x0, Lal_ad
    bl _pm_zero
Lal_ad:
    add x0, sp, #16
    bl _pm_arena_destroy
    mov x0, x22
    mov x1, x23
    bl _pm_zero
    mov x0, x22
    bl _free
    mov x0, x24
    b _pm_ep_28
Lal_0:
    mov x0, #0
    b _pm_ep_28

.globl _pm_auth_reset_cmd_cache
.p2align 2
_pm_auth_reset_cmd_cache:
    adrp x0, Lcmd_cache@PAGE
    add x0, x0, Lcmd_cache@PAGEOFF
    mov w1, #(SZ_CC_SLOT * CMD_CACHE_MAX)
    b _pm_zero

.p2align 2
l_run_bang_cmd:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #144
    bl l_astr_ensure
    adrp x22, Lcmd_cache@PAGE
    add x22, x22, Lcmd_cache@PAGEOFF
    mov w23, #0
Lrbc_cl:
    cmp w23, #CMD_CACHE_MAX
    b.hs Lrbc_exec
    mov w9, #SZ_CC_SLOT
    madd x24, x23, x9, x22
    ldr w9, [x24, #OFF_CC_USED]
    cbz w9, Lrbc_cnx
    add x0, x24, #OFF_CC_CMD
    mov x1, x19
    bl _strcmp
    cbnz w0, Lrbc_cnx
    ldr w9, [x24, #OFF_CC_OK]
    cbz w9, Lrbc_fail0
    add x0, x24, #OFF_CC_VAL
    bl _strlen
    cmp x0, x21
    b.hs Lrbc_ovf
    mov x0, x20
    add x1, x24, #OFF_CC_VAL
    mov x2, x21
    bl l_acpy
    mov x0, x20
    bl _strlen
    b _pm_ep_28
Lrbc_cnx:
    add w23, w23, #1
    b Lrbc_cl
Lrbc_exec:
    add x0, sp, #0
    bl _pipe
    cbnz w0, Lrbc_fail0
    ldr w0, [sp, #0]
    mov w1, #SYS_F_SETFD
    sub sp, sp, #16
    mov x9, #SYS_FD_CLOEXEC
    str x9, [sp, #0]
    bl _fcntl
    ldr w0, [sp, #20]
    mov w1, #SYS_F_SETFD
    mov x9, #SYS_FD_CLOEXEC
    str x9, [sp, #0]
    bl _fcntl
    add sp, sp, #16
    add x0, sp, #16
    bl _posix_spawn_file_actions_init
    mov w0, #AS_DEVNULL
    bl l_as
    mov x2, x0
    add x0, sp, #16
    mov w1, #0
    mov w3, #SYS_O_RDONLY
    mov w4, #0
    bl _posix_spawn_file_actions_addopen
    mov w0, #AS_DEVNULL
    bl l_as
    mov x2, x0
    add x0, sp, #16
    mov w1, #2
    mov w3, #SYS_O_WRONLY
    mov w4, #0
    bl _posix_spawn_file_actions_addopen
    add x0, sp, #16
    ldr w1, [sp, #0]
    bl _posix_spawn_file_actions_addclose
    add x0, sp, #16
    ldr w1, [sp, #4]
    mov w2, #1
    bl _posix_spawn_file_actions_adddup2
    add x0, sp, #16
    ldr w1, [sp, #4]
    bl _posix_spawn_file_actions_addclose
    mov w0, #AS_SH_PATH
    bl l_as
    mov x23, x0
    mov w0, #AS_SH_C
    bl l_as
    stp x23, x0, [sp, #32]
    stp x19, xzr, [sp, #48]
    adrp x9, _environ@GOTPAGE
    ldr x9, [x9, _environ@GOTPAGEOFF]
    ldr x5, [x9]
    add x0, sp, #64
    mov x1, x23
    add x2, sp, #16
    mov x3, #0
    add x4, sp, #32
    bl _posix_spawn
    mov w24, w0
    add x0, sp, #16
    bl _posix_spawn_file_actions_destroy
    ldr w0, [sp, #4]
    bl _close
    cbnz w24, Lrbc_clpipe
    bl _pm_now_ms
    mov w9, #10000
    add x25, x0, x9
    mov x26, #0
    sub x27, x21, #1
    mov w28, #0
Lrbc_rd:
    cmp x26, x27
    b.hs Lrbc_rd_ovfchk
    bl _pm_now_ms
    subs x9, x25, x0
    b.le Lrbc_to
    ldr w10, [sp, #0]
    mov w11, #SYS_POLLIN
    str w10, [sp, #80]
    str w11, [sp, #84]
    add x0, sp, #80
    mov w1, #1
    mov w2, w9
    bl _poll
    cmp w0, #0
    b.gt Lrbc_do_rd
    b.eq Lrbc_to
    bl ___error
    ldr w9, [x0]
    cmp w9, #SYS_EINTR
    b.eq Lrbc_rd
    b Lrbc_wait
Lrbc_do_rd:
    ldr w0, [sp, #0]
    add x1, x20, x26
    sub x2, x27, x26
    bl _read
    cmp x0, #0
    b.gt Lrbc_rd_adv
    b.eq Lrbc_wait
    bl ___error
    ldr w9, [x0]
    cmp w9, #SYS_EINTR
    b.eq Lrbc_rd
    b Lrbc_wait
Lrbc_rd_adv:
    add x26, x26, x0
    b Lrbc_rd
Lrbc_rd_ovfchk:
    bl _pm_now_ms
    subs x9, x25, x0
    b.le Lrbc_to
    ldr w10, [sp, #0]
    mov w11, #SYS_POLLIN
    str w10, [sp, #80]
    str w11, [sp, #84]
    add x0, sp, #80
    mov w1, #1
    mov w2, w9
    bl _poll
    cmp w0, #0
    b.gt Lrbc_ovf_rd
    b.eq Lrbc_to
    bl ___error
    ldr w9, [x0]
    cmp w9, #SYS_EINTR
    b.eq Lrbc_rd_ovfchk
    b Lrbc_wait
Lrbc_ovf_rd:
    ldr w0, [sp, #0]
    add x1, sp, #96
    mov w2, #1
    bl _read
    cmp x0, #0
    b.gt Lrbc_ovf_ch
    b.eq Lrbc_wait
    bl ___error
    ldr w9, [x0]
    cmp w9, #SYS_EINTR
    b.eq Lrbc_rd_ovfchk
    b Lrbc_wait
Lrbc_ovf_ch:
    ldrb w9, [sp, #96]
    cmp w9, #0x0a
    b.eq Lrbc_rd_ovfchk
    cmp w9, #0x0d
    b.eq Lrbc_rd_ovfchk
    cmp w9, #0x20
    b.eq Lrbc_rd_ovfchk
    cmp w9, #0x09
    b.eq Lrbc_rd_ovfchk
    mov w28, #2
    b Lrbc_wait
Lrbc_to:
    mov w28, #1
    ldr w0, [sp, #64]
    mov w1, #SYS_SIGKILL
    bl _kill
Lrbc_wait:
    ldr w0, [sp, #0]
    bl _close
    cbnz w28, Lrbc_reap_blk
Lrbc_wloop:
    ldr w0, [sp, #64]
    add x1, sp, #68
    mov w2, #SYS_WNOHANG
    bl _waitpid
    cmp w0, #0
    b.gt Lrbc_reaped
    b.lt Lrbc_werr
    bl _pm_now_ms
    cmp x0, x25
    b.hs Lrbc_wkill
    mov w0, #20000
    bl _usleep
    b Lrbc_wloop
Lrbc_werr:
    bl ___error
    ldr w9, [x0]
    cmp w9, #SYS_EINTR
    b.eq Lrbc_wloop
    b Lrbc_reaped
Lrbc_wkill:
    mov w28, #1
    ldr w0, [sp, #64]
    mov w1, #SYS_SIGKILL
    bl _kill
Lrbc_reap_blk:
    ldr w0, [sp, #64]
    add x1, sp, #68
    mov w2, #0
    bl _waitpid
    cmp w0, #0
    b.ge Lrbc_reaped
    bl ___error
    ldr w9, [x0]
    cmp w9, #SYS_EINTR
    b.eq Lrbc_reap_blk
Lrbc_reaped:
    cmp w28, #2
    b.eq Lrbc_ovf
    cbnz w28, Lrbc_st_fail
    ldr w9, [sp, #68]
    and w10, w9, #0x7f
    cbnz w10, Lrbc_st_fail
    lsr w10, w9, #8
    and w10, w10, #0xff
    cbnz w10, Lrbc_st_fail
Lrbc_tr:
    cbz x26, Lrbc_st_fail
    sub x9, x26, #1
    ldrb w10, [x20, x9]
    cmp w10, #0x0a
    b.eq Lrbc_tr1
    cmp w10, #0x0d
    b.eq Lrbc_tr1
    cmp w10, #0x20
    b.eq Lrbc_tr1
    cmp w10, #0x09
    b.ne Lrbc_ok_store
Lrbc_tr1:
    mov x26, x9
    b Lrbc_tr
Lrbc_ok_store:
    strb wzr, [x20, x26]
    mov w28, #1
    b Lrbc_cache_put
Lrbc_clpipe:
    ldr w0, [sp, #0]
    bl _close
Lrbc_st_fail:
    mov x0, x20
    mov x1, x21
    bl _pm_zero
    mov x26, #0
    mov w28, #0
Lrbc_cache_put:
    mov w23, #0
Lrbc_cp:
    cmp w23, #CMD_CACHE_MAX
    b.hs Lrbc_ret
    mov w9, #SZ_CC_SLOT
    madd x24, x23, x9, x22
    ldr w9, [x24, #OFF_CC_USED]
    cbnz w9, Lrbc_cpnx
    mov w9, #1
    str w9, [x24, #OFF_CC_USED]
    str w28, [x24, #OFF_CC_OK]
    add x0, x24, #OFF_CC_CMD
    mov x1, x19
    mov w2, #256
    bl l_acpy
    cbz w28, Lrbc_ret
    add x0, x24, #OFF_CC_VAL
    mov x1, x20
    mov w2, #PM_AUTH_KEY_MAX_V
    bl l_acpy
    b Lrbc_ret
Lrbc_cpnx:
    add w23, w23, #1
    b Lrbc_cp
Lrbc_ret:
    mov w0, w26
    b _pm_ep_28
Lrbc_ovf:
    mov x0, x20
    mov x1, x21
    bl _pm_zero
    mov w0, #-1
    b _pm_ep_28
Lrbc_fail0:
    strb wzr, [x20]
    mov w0, #0
    b _pm_ep_28

.p2align 2
l_lookup_env_cred:
    mov x9, x30
    bl _pm_pro_24m
    cbz x19, Llec_env
    ldr w21, [x19, #OFF_AC_ENV_CNT]
    mov w22, #0
Llec_l:
    cmp w22, w21
    b.hs Llec_env
    mov w9, #OFF_AC_ENV
    add x23, x19, x9
    mov w9, #SZ_PM_AUTH_ENV
    madd x23, x22, x9, x23
    add x0, x23, #OFF_AE_NAME
    mov x1, x20
    bl _strcmp
    cbnz w0, Llec_nx
    add x0, x23, #OFF_AE_VAL
    ldrb w9, [x0]
    cbnz w9, Llec_ret
Llec_nx:
    add w22, w22, #1
    b Llec_l
Llec_env:
    mov x0, x20
    bl _getenv
    cbz x0, Llec_ret
    ldrb w9, [x0]
    cmp w9, #0
    csel x0, x0, xzr, ne
Llec_ret:
    b _pm_ep_24

.p2align 2
l_is_vstart:
    sub w1, w0, #0x41
    cmp w1, #26
    b.lo Livs_y
    sub w1, w0, #0x61
    cmp w1, #26
    b.lo Livs_y
    cmp w0, #0x5f
    cset w0, eq
    ret
Livs_y:
    mov w0, #1
    ret

.p2align 2
l_is_vcont:
    sub w1, w0, #0x30
    cmp w1, #10
    b.lo Livc_y
    b l_is_vstart
Livc_y:
    mov w0, #1
    ret

.globl _pm_auth_resolve_value
.p2align 2
_pm_auth_resolve_value:
    mov x9, x30
    bl _pm_pro_28m
    sub sp, sp, #80
    cbz x21, Larv_0
    cbz x22, Larv_0
    strb wzr, [x21]
    cbz x19, Larv_0
    ldrb w9, [x19]
    cbz w9, Larv_0
    cmp w9, #0x21
    b.ne Larv_tpl
    add x0, x19, #1
    mov x1, x21
    mov x2, x22
    bl l_run_bang_cmd
    b _pm_ep_28
Larv_tpl:
    mov x23, x19
    mov x24, #0
    sub x25, x22, #1
Larv_l:
    ldrb w26, [x23]
    cbz w26, Larv_done
    cmp w26, #0x24
    b.ne Larv_emit1
    ldrb w27, [x23, #1]
    cmp w27, #0x24
    b.eq Larv_esc
    cmp w27, #0x21
    b.eq Larv_esc
    cmp w27, #0x7b
    b.eq Larv_brace
    mov w0, w27
    bl l_is_vstart
    cbz w0, Larv_emit1
    add x23, x23, #1
    mov x28, #0
Larv_bn:
    ldrb w0, [x23]
    cbz w0, Larv_sub
    bl l_is_vcont
    cbz w0, Larv_sub
    cmp x28, #62
    b.hs Larv_bn_sk
    ldrb w9, [x23]
    strb w9, [sp, x28]
    add x28, x28, #1
Larv_bn_sk:
    add x23, x23, #1
    b Larv_bn
Larv_brace:
    add x9, x23, #2
    ldrb w0, [x9]
    bl l_is_vstart
    cbz w0, Larv_emit1
    mov x28, #0
Larv_br:
    ldrb w10, [x9]
    cmp w10, #0x7d
    b.eq Larv_br_ok
    cbz w10, Larv_emit1
    mov w0, w10
    bl l_is_vcont
    cbz w0, Larv_emit1
    cmp x28, #62
    b.hs Larv_br_nx
    ldrb w10, [x9]
    strb w10, [sp, x28]
    add x28, x28, #1
Larv_br_nx:
    add x9, x9, #1
    b Larv_br
Larv_br_ok:
    add x23, x9, #1
Larv_sub:
    strb wzr, [sp, x28]
    mov x0, x20
    mov x1, sp
    bl l_lookup_env_cred
    cbz x0, Larv_fail
    mov x9, x0
Larv_subc:
    ldrb w10, [x9], #1
    cbz w10, Larv_l
    cmp x24, x25
    b.hs Larv_ovf
    strb w10, [x21, x24]
    add x24, x24, #1
    b Larv_subc
Larv_esc:
    cmp x24, x25
    b.hs Larv_ovf
    strb w27, [x21, x24]
    add x24, x24, #1
Larv_esc2:
    add x23, x23, #2
    b Larv_l
Larv_emit1:
    cmp x24, x25
    b.hs Larv_ovf
    strb w26, [x21, x24]
    add x24, x24, #1
Larv_e1n:
    add x23, x23, #1
    b Larv_l
Larv_done:
    strb wzr, [x21, x24]
    mov w0, w24
    b _pm_ep_28
Larv_ovf:
    mov x0, x21
    mov x1, x22
    bl _pm_zero
    mov w0, #-1
    b _pm_ep_28
Larv_fail:
    mov x0, x21
    mov x1, x22
    bl _pm_zero
Larv_0:
    mov w0, #0
    b _pm_ep_28

.globl _pm_auth_get_env
.p2align 2
_pm_auth_get_env:
    mov x9, x30
    bl _pm_pro_26m
    cbz x21, Lage_0
    cbz x22, Lage_0
    strb wzr, [x21]
    cbz x20, Lage_0
    cbz x19, Lage_proc
    mov x0, #1
    mov x1, #SZ_PM_AUTH_CRED
    bl _calloc
    mov x23, x0
    cbz x23, Lage_proc
    mov x0, x19
    mov x1, x23
    bl _pm_auth_read
    cmp w0, #1
    b.ne Lage_free
    mov x0, x23
    mov x1, x20
    bl l_lookup_env_cred
    mov x24, x0
    cbz x24, Lage_free
    mov x0, x24
    bl _strlen
    mov x25, x0
    cmp x25, x22
    b.hs Lage_free_ovf
    mov x0, x21
    mov x1, x24
    add x2, x25, #1
    bl _memcpy
    mov x0, x23
    bl _pm_auth_zero_cred
    mov x0, x23
    bl _free
    mov w0, w25
    b _pm_ep_26
Lage_free_ovf:
    mov x0, x23
    bl _pm_auth_zero_cred
    mov x0, x23
    bl _free
    mov w0, #-1
    b _pm_ep_26
Lage_free:
    mov x0, x23
    bl _pm_auth_zero_cred
    mov x0, x23
    bl _free
Lage_proc:
    mov x0, x20
    bl _getenv
    mov x24, x0
    cbz x24, Lage_0
    ldrb w9, [x24]
    cbz w9, Lage_0
    mov x0, x24
    bl _strlen
    mov x25, x0
    cmp x25, x22
    b.hs Lage_ovf
    mov x0, x21
    mov x1, x24
    add x2, x25, #1
    bl _memcpy
    mov w0, w25
    b _pm_ep_26
Lage_ovf:
    mov w0, #-1
    b _pm_ep_26
Lage_0:
    mov w0, #0
    b _pm_ep_26

.globl _pm_oauth_login
.weak_definition _pm_oauth_login
.p2align 2
_pm_oauth_login:
    mov w0, #-1
    ret

.globl _pm_oauth_refresh
.weak_definition _pm_oauth_refresh
.p2align 2
_pm_oauth_refresh:
    mov w0, #-1
    ret

.zerofill __DATA,__bss,Lauth_bss,PM_AUTH_BLOB_BSS_LEN,3
.zerofill __DATA,__bss,Lcmd_cache,(SZ_CC_SLOT * CMD_CACHE_MAX),3
.zerofill __DATA,__bss,Llock_slots,(SZ_LOCK_SLOT * LOCK_SLOT_MAX),3
.zerofill __DATA,__bss,Llock_tbl_spin,8,3

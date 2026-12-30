.section __TEXT,__text,regular,pure_instructions
.subsections_via_symbols

.globl _main
.p2align 2
_main:
    b _pm_run_cli

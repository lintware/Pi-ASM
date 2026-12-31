OUTPUT_ARCH("riscv")
ENTRY(_start)

MEMORY
{
    RAM (rwx) : ORIGIN = 0x40804000, LENGTH = 0x64000
}

SECTIONS
{
    .text 0x40804000 :
    {
        _text_start = .;
        KEEP(*(.text.boot))
        *(.text .text.*)
        . = ALIGN(4);
        _text_end = .;
    } > RAM

    .rodata : ALIGN(4)
    {
        _rodata_start = .;
        *(.rodata .rodata.* .srodata .srodata.*)
        . = ALIGN(4);
        _rodata_end = .;
    } > RAM

    .data : ALIGN(4)
    {
        _data_start = .;
        *(.data .data.* .sdata .sdata.*)
        . = ALIGN(4);
        _data_end = .;
        _img_end = .;
    } > RAM

    .bss (NOLOAD) : ALIGN(16)
    {
        _bss_start = .;
        *(.bss .bss.* .sbss .sbss.* COMMON)
        . = ALIGN(16);
        _bss_end = .;
    } > RAM

    _stack_top = 0x40868000;

    /DISCARD/ :
    {
        *(.comment)
        *(.eh_frame)
        *(.riscv.attributes)
        *(.note.*)
    }
}

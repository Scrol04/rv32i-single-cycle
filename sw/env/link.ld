OUTPUT_ARCH(riscv)
ENTRY(_start)

MEMORY { mem (rwx) : ORIGIN = 0x00000000, LENGTH = 16K }

SECTIONS
{
  .text : { *(.text.init) *(.text .text.*) } > mem
  .data : ALIGN(16) { *(.rodata .rodata.* .srodata .srodata.*) *(.data .data.* .sdata .sdata.*) . = ALIGN(4); } > mem
  .bss (NOLOAD) : ALIGN(4) {
    _bss_start = .;
    *(.sbss .sbss.* .bss .bss.* COMMON)
    . = ALIGN(4);
    _bss_end = .;
  } > mem
  _stack_top = ORIGIN(mem) + LENGTH(mem);
  /DISCARD/ : { *(.comment) *(.note*) *(.riscv.attributes) *(.eh_frame*) }
}

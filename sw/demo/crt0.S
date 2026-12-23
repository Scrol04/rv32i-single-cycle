        .section .text.init
        .globl _start
_start: la   sp, _stack_top
        la   t0, _bss_start
        la   t1, _bss_end
1:      bgeu t0, t1, 2f
        sw   zero, 0(t0)
        addi t0, t0, 4
        j    1b
2:      call main
        // Same result code as the other tests: gp = 1 when main returns 0.
        slli gp, a0, 1
        ori  gp, gp, 1
        ecall

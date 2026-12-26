// One program per CASE. Each faulting instruction targets gp where it can,
// so gp stays 1 only if the instruction has no effect and nothing runs after it.
#include "check.h"
RVTEST_CODE_BEGIN
        li   a0, 0x2000
        li   gp, 1
#if   CASE == 1
        .word 0x00000000
#elif CASE == 2
        .word 0xffffffff
#elif CASE == 3
        .word 0x0000100f        // fence.i
#elif CASE == 4
        .word 0xc00021f3        // csrr gp, cycle
#elif CASE == 5
        .word 0x025281b3        // mul gp, t0, t0
#elif CASE == 6
        .word 0x02029193        // slli gp, t0, 32
#elif CASE == 7
        .word 0x30200073        // mret
#elif CASE == 8
        .word 0x00053183        // ld gp, 0(a0)
#elif CASE == 9
        lw   gp, 1(a0)
#elif CASE == 10
        lw   gp, 2(a0)
#elif CASE == 11
        lh   gp, 1(a0)
#elif CASE == 12
        lhu  gp, 3(a0)
#elif CASE == 13
        sw   a0, 1(a0)
#elif CASE == 14
        sw   a0, 2(a0)
#elif CASE == 15
        sh   a0, 3(a0)
#elif CASE == 16
        .word 0x006001ef        // jal gp, .+6
#elif CASE == 17
        jalr gp, 2(a0)
#elif CASE == 18
        .word 0x00000363        // beq x0, x0, .+6
#elif CASE == 19
        lw   gp, 3(a0)
#elif CASE == 20
        lh   gp, 3(a0)
#elif CASE == 21
        sw   a0, 3(a0)
#elif CASE == 22
        sh   a0, 1(a0)
#elif CASE == 23
        jalr gp, 3(a0)
#else
#error "unknown CASE"
#endif
        li   gp, 5
        ecall

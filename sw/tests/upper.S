#include "check.h"
RVTEST_CODE_BEGIN
        lui   t0, 0xfffff
        CHECK(1, t0, 0xfffff000)
        lui   t0, 0x12345
        CHECK(2, t0, 0x12345000)
        .align 4
here:   auipc t0, 0
        la    t1, here
        li    gp, 3
        bne   t0, t1, fail
        auipc t0, 0x80000
        la    t1, here
        sub   t0, t0, t1
        // This auipc is 5 instructions after here: la takes two.
        CHECK(4, t0, 0x80000014)
        FINISH

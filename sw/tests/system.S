#include "check.h"
RVTEST_CODE_BEGIN
        li   a0, 7
        fence
        fence rw, w
        // FENCE with rd and rs1 set: the fields are reserved, still a NOP.
        .word 0x0ff5050f
        CHECK(1, a0, 7)
        li   gp, 1
        ebreak
        // Reached only if EBREAK does not halt.
        li   gp, 2
fail:   RVTEST_FAIL
        RVTEST_CODE_END

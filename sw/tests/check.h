#include "riscv_test.h"

#define CHECK(n, reg, want) \
        li gp, n;           \
        li t6, want;        \
        bne reg, t6, fail;

#define FINISH              \
        RVTEST_PASS         \
fail:   RVTEST_FAIL         \
        RVTEST_CODE_END

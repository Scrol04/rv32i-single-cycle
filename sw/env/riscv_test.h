// Environment for riscv-tests on a core without CSRs.
// Result is in gp when the core halts: 1 = pass, (n << 1) | 1 = check n failed.
#ifndef RISCV_TEST_H
#define RISCV_TEST_H

#define RVTEST_RV32U
#define RVTEST_RV64U
#define TESTNUM gp

#define RVTEST_CODE_BEGIN       \
        .section .text.init;    \
        .globl _start;          \
_start: li TESTNUM, 0;

#define RVTEST_CODE_END         \
1:      j 1b;

#define RVTEST_PASS             \
        li TESTNUM, 1;          \
        ecall;

// Failing with gp = 0 would encode as a pass, so loop until the timeout.
#define RVTEST_FAIL             \
1:      beqz TESTNUM, 1b;       \
        slli TESTNUM, TESTNUM, 1; \
        ori TESTNUM, TESTNUM, 1; \
        ecall;

#define RVTEST_DATA_BEGIN .align 4;
#define RVTEST_DATA_END

#endif

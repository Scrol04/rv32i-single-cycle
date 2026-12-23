#include "check.h"
RVTEST_CODE_BEGIN
        li    a0, 0x80000005
        addi  t0, a0, -6
        CHECK(1, t0, 0x7fffffff)
        slti  t0, a0, -2048
        CHECK(2, t0, 1)
        // The immediate is sign-extended, then compared as unsigned.
        sltiu t0, a0, -1
        CHECK(3, t0, 1)
        xori  t0, a0, -1
        CHECK(4, t0, 0x7ffffffa)
        ori   t0, a0, 0x7f0
        CHECK(5, t0, 0x800007f5)
        andi  t0, a0, -4
        CHECK(6, t0, 0x80000004)
        slli  t0, a0, 31
        CHECK(7, t0, 0x80000000)
        srli  t0, a0, 31
        CHECK(8, t0, 1)
        srai  t0, a0, 31
        CHECK(9, t0, 0xffffffff)
        addi  x0, a0, 1
        CHECK(10, x0, 0)
        FINISH

#include "check.h"
RVTEST_CODE_BEGIN
        li   a0, 0x80000005
        li   a1, 3
        add  t0, a0, a1
        CHECK(1, t0, 0x80000008)
        sub  t0, a1, a0
        CHECK(2, t0, 0x7ffffffe)
        sll  t0, a0, a1
        CHECK(3, t0, 0x28)
        slt  t0, a0, a1
        CHECK(4, t0, 1)
        sltu t0, a0, a1
        CHECK(5, t0, 0)
        xor  t0, a0, a1
        CHECK(6, t0, 0x80000006)
        srl  t0, a0, a1
        CHECK(7, t0, 0x10000000)
        sra  t0, a0, a1
        CHECK(8, t0, 0xf0000000)
        or   t0, a0, a1
        CHECK(9, t0, 0x80000007)
        and  t0, a0, a1
        CHECK(10, t0, 1)
        // Only the low five bits of rs2 are the shift amount.
        li   a1, 0xffffffe1
        sll  t0, a0, a1
        CHECK(11, t0, 0xa)
        add  x0, a0, a1
        CHECK(12, x0, 0)
        add  a0, a0, a0
        CHECK(13, a0, 0xa)
        FINISH

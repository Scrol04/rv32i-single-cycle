#include "check.h"
RVTEST_CODE_BEGIN
        la   a0, word
        lw   t0, 0(a0)
        CHECK(1, t0, 0x83f281f0)
        lb   t0, 0(a0)
        CHECK(2, t0, 0xfffffff0)
        lb   t0, 1(a0)
        CHECK(3, t0, 0xffffff81)
        lb   t0, 2(a0)
        CHECK(4, t0, 0xfffffff2)
        lb   t0, 3(a0)
        CHECK(5, t0, 0xffffff83)
        lbu  t0, 0(a0)
        CHECK(6, t0, 0xf0)
        lbu  t0, 1(a0)
        CHECK(7, t0, 0x81)
        lbu  t0, 2(a0)
        CHECK(8, t0, 0xf2)
        lbu  t0, 3(a0)
        CHECK(9, t0, 0x83)
        lh   t0, 0(a0)
        CHECK(10, t0, 0xffff81f0)
        lh   t0, 2(a0)
        CHECK(11, t0, 0xffff83f2)
        lhu  t0, 0(a0)
        CHECK(12, t0, 0x81f0)
        lhu  t0, 2(a0)
        CHECK(13, t0, 0x83f2)
        lb   t0, 4(a0)
        CHECK(14, t0, 0x78)
        lh   t0, 6(a0)
        CHECK(15, t0, 0x1234)
        addi a0, a0, 8
        lw   t0, -4(a0)
        CHECK(16, t0, 0x12345678)
        lw   a0, -8(a0)
        CHECK(17, a0, 0x83f281f0)
        FINISH
        .data
        .align 4
word:   .word 0x83f281f0, 0x12345678

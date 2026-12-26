#include "check.h"
RVTEST_CODE_BEGIN
        la   a0, buf
        li   a1, 0xa1b2c3d4
        sw   a1, 0(a0)
        lw   t0, 0(a0)
        CHECK(1, t0, 0xa1b2c3d4)
        li   a1, 0x55667788
        sb   a1, 0(a0)
        lw   t0, 0(a0)
        CHECK(2, t0, 0xa1b2c388)
        sb   a1, 1(a0)
        lw   t0, 0(a0)
        CHECK(3, t0, 0xa1b28888)
        sb   a1, 2(a0)
        lw   t0, 0(a0)
        CHECK(4, t0, 0xa1888888)
        sb   a1, 3(a0)
        lw   t0, 0(a0)
        CHECK(5, t0, 0x88888888)
        li   a1, 0x1234cdef
        sh   a1, 0(a0)
        lw   t0, 0(a0)
        CHECK(6, t0, 0x8888cdef)
        sh   a1, 2(a0)
        lw   t0, 0(a0)
        CHECK(7, t0, 0xcdefcdef)
        // The neighbours of buf must be untouched.
        lw   t0, -4(a0)
        CHECK(8, t0, 0x11111111)
        lw   t0, 4(a0)
        CHECK(9, t0, 0x22222222)
        addi a0, a0, 16
        sw   a1, -16(a0)
        lw   t0, -16(a0)
        CHECK(10, t0, 0x1234cdef)
        // Last word of the data memory. Clearing any one address bit must
        // reach another word.
        li   a0, 0x3ffc
        sw   a1, 0(a0)
        li   a2, 4
        li   a3, 0x4000
1:      xor  a4, a0, a2
        sw   zero, 0(a4)
        slli a2, a2, 1
        bne  a2, a3, 1b
        lw   t0, 0(a0)
        CHECK(11, t0, 0x1234cdef)
        FINISH
        .data
        .align 4
        .word 0x11111111
buf:    .word 0
        .word 0x22222222

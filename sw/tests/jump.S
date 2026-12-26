#include "check.h"
RVTEST_CODE_BEGIN
        li   gp, 1
        jal  t0, 1f
back:   j    fail
1:      la   t1, back
        bne  t0, t1, fail

        li   gp, 2
        la   a0, 2f
        jalr t0, 0(a0)
link:   j    fail
2:      la   t1, link
        bne  t0, t1, fail

        // JALR clears bit 0 of the target. The instruction memory ignores the
        // low address bits, so read the PC back to see an odd value.
        li   gp, 3
        la   a0, 3f
        jalr t0, 1(a0)
        j    fail
3:      auipc t0, 0
        bne  t0, a0, fail

        // rd = rs1: the jump must use the old value.
        li   gp, 4
        la   a0, 4f
        jalr a0, -4(a0)
link4:  j    fail
        j    5f
4:      j    fail
5:      la   t1, link4
        bne  a0, t1, fail

        li   gp, 5
        jal  x0, 6f
        j    fail
6:      bnez x0, fail

        // Last word of the instruction memory. If an address bit is ignored,
        // the fetch gets a zero word, which is illegal.
        li   gp, 6
        la   a0, last
        jalr t0, 0(a0)
        FINISH
        .org 0x3ffc
last:   jr   t0

#include "check.h"

#define TAKEN(n, op, x, y)  \
        li gp, n;           \
        li a0, x;           \
        li a1, y;           \
        op a0, a1, 1f;      \
        j fail;             \
1:

#define NOT_TAKEN(n, op, x, y) \
        li gp, n;           \
        li a0, x;           \
        li a1, y;           \
        op a0, a1, fail;

RVTEST_CODE_BEGIN
        TAKEN(1, beq, 5, 5)
        NOT_TAKEN(2, beq, 5, 6)
        TAKEN(3, bne, 5, 6)
        NOT_TAKEN(4, bne, 5, 5)
        TAKEN(5, blt, -1, 1)
        NOT_TAKEN(6, blt, 1, -1)
        NOT_TAKEN(7, blt, 1, 1)
        TAKEN(8, bge, 1, -1)
        TAKEN(9, bge, 1, 1)
        NOT_TAKEN(10, bge, -1, 1)
        TAKEN(11, bltu, 1, -1)
        NOT_TAKEN(12, bltu, -1, 1)
        TAKEN(13, bgeu, -1, 1)
        TAKEN(14, bgeu, 1, 1)
        NOT_TAKEN(15, bgeu, 1, -1)

        li   a0, 5
        li   a1, 0
2:      add  a1, a1, a0
        addi a0, a0, -1
        bnez a0, 2b
        CHECK(16, a1, 15)

        // bne x0, x0, .+6: a misaligned target is no fault if not taken.
        li   gp, 17
        .word 0x00001363
        FINISH

#include <stdint.h>

#define N 64

static int32_t data[N];

static uint32_t next(uint32_t x)
{
    x ^= x << 13;
    x ^= x >> 17;
    x ^= x << 5;
    return x;
}

static void sort(int32_t *a, int n)
{
    for (int i = 1; i < n; i++) {
        int32_t v = a[i];
        int j = i;
        for (; j > 0 && a[j - 1] > v; j--)
            a[j] = a[j - 1];
        a[j] = v;
    }
}

int main(void)
{
    uint32_t seed = 2463534242u, sum = 0;

    for (int i = 0; i < N; i++) {
        seed = next(seed);
        data[i] = (int32_t)seed;
        sum += seed;
    }

    sort(data, N);

    for (int i = 0; i < N; i++) {
        if (i > 0 && data[i - 1] > data[i])
            return 1;
        sum -= (uint32_t)data[i];
    }
    return sum == 0 ? 0 : 2;
}

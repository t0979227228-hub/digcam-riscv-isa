#define OUT (*(volatile unsigned int *)0x10000000)
static void putc_(char c) { OUT = c; }
static void puts_(const char *s) { while (*s) putc_(*s++); }
static void putnum(int n) {
    char buf[12]; int i = 0;
    if (n < 0) { putc_('-'); n = -n; }
    if (n == 0) buf[i++] = '0';
    while (n > 0) { int q = 0, r = n; while (r >= 10) { r -= 10; q++; } buf[i++] = '0' + r; n = q; }
    while (i > 0) putc_(buf[--i]);
}
static inline unsigned rdcycle(void) { unsigned x; asm volatile("rdcycle %0" : "=r"(x)); return x; }
static inline int dot2(unsigned a, unsigned b) {
    int r; asm volatile(".insn r 0x0b, 1, 0, %0, %1, %2" : "=r"(r) : "r"(a), "r"(b)); return r;
}
static short p[8] __attribute__((aligned(4))) = { 10, -20, 30, 40, -50, 60, 70, -80 };
static short c[8] __attribute__((aligned(4))) = { 1, 2, -3, 4, 5, -6, 7, 8 };
__attribute__((noinline)) int dot8_plain(const short *a, const short *b) {
    return a[0]*b[0] + a[1]*b[1] + a[2]*b[2] + a[3]*b[3] + a[4]*b[4] + a[5]*b[5] + a[6]*b[6] + a[7]*b[7];
}
__attribute__((noinline)) int dot8_hw(const short *a, const short *b) {
    const unsigned *x = (const unsigned *)a, *y = (const unsigned *)b;
    return dot2(x[0], y[0]) + dot2(x[1], y[1]) + dot2(x[2], y[2]) + dot2(x[3], y[3]);
}
int main(void) {
    int i, s1 = 0, s2 = 0;
    unsigned t0, t1, t2;
    puts_("dot2 test: "); putnum(dot2((3u << 16) | 2u, (6u << 16) | 5u));       /* 2*5+3*6 = 28 */
    putc_(' ');         putnum(dot2((3u << 16) | 0xfffeu, (0xfffau << 16) | 5u)); /* -2*5+3*-6 = -28 */
    putc_('\n');
    puts_("dot8 plain="); putnum(dot8_plain(p, c));
    puts_(" hw="); putnum(dot8_hw(p, c)); putc_('\n');
    t0 = rdcycle();
    for (i = 0; i < 100; i++) { s1 += dot8_plain(p, c); asm volatile("" ::: "memory"); }
    t1 = rdcycle();
    for (i = 0; i < 100; i++) { s2 += dot8_hw(p, c); asm volatile("" ::: "memory"); }
    t2 = rdcycle();
    puts_("cycles for 100 dot8: plain="); putnum(t1 - t0);
    puts_(" hw="); putnum(t2 - t1);
    puts_(s1 == s2 ? " PASS\n" : " FAIL\n");
    return 0;
}

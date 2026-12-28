#define OUT    (*(volatile unsigned int *)0x10000000)
#define PINSEL (*(volatile unsigned int *)0x10000004)   /* which TMD_D pin sends the UART output */
#define STATUS (*(volatile unsigned int *)0x20000000)   /* bit 0 = PASS LED, bit 1 = FAIL LED */
#define RESULT ((volatile unsigned int *)0x30000000)     /* sixteen words read by the PC over JTAG */
#define TIMER  (*(volatile unsigned int *)0x40000000)     /* microseconds */
#ifndef REPEAT
#define REPEAT 100000                                   /* dot8 calls in the timer comparison */
#endif
#ifndef DELAY_CYCLES
#define DELAY_CYCLES 25000000u                          /* 0.5 s at 50 MHz */
#endif
static void putc_(char c) { if (c == '\n') OUT = '\r'; OUT = c; }
static void puts_(const char *s) { while (*s) putc_(*s++); }
static void putnum(int n) {
    char buf[12]; int i = 0;
    if (n < 0) { putc_('-'); n = -n; }
    if (n == 0) buf[i++] = '0';
    while (n > 0) { int q = 0, r = n; while (r >= 10) { r -= 10; q++; } buf[i++] = '0' + r; n = q; }
    while (i > 0) putc_(buf[--i]);
}
static inline unsigned rdcycle(void) { unsigned x; asm volatile("rdcycle %0" : "=r"(x)); return x; }
static inline unsigned rdinstret(void) { unsigned x; asm volatile("rdinstret %0" : "=r"(x)); return x; }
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
static int run_test(void) {
    int i, s1 = 0, s2 = 0, d1, d2, p1, p2, ok;
    unsigned t0, t1, t2;
    d1 = dot2((3u << 16) | 2u, (6u << 16) | 5u);            /*  2*5 + 3*6  =  28 */
    d2 = dot2((3u << 16) | 0xfffeu, (0xfffau << 16) | 5u);  /* -2*5 + 3*-6 = -28 */
    puts_("dot2 test: "); putnum(d1); putc_(' '); putnum(d2); putc_('\n');
    p1 = dot8_plain(p, c);
    p2 = dot8_hw(p, c);
    puts_("dot8 plain="); putnum(p1); puts_(" hw="); putnum(p2); putc_('\n');
    t0 = rdcycle();
    for (i = 0; i < 100; i++) { s1 += dot8_plain(p, c); asm volatile("" ::: "memory"); }
    t1 = rdcycle();
    for (i = 0; i < 100; i++) { s2 += dot8_hw(p, c); asm volatile("" ::: "memory"); }
    t2 = rdcycle();
    ok = d1 == 28 && d2 == -28 && p1 == p2 && s1 == s2;
    puts_("cycles for 100 dot8: plain="); putnum(t1 - t0);
    puts_(" hw="); putnum(t2 - t1);
    RESULT[1] = d1;
    RESULT[2] = d2;
    RESULT[3] = p1;
    RESULT[4] = p2;
    RESULT[5] = t1 - t0;
    RESULT[6] = t2 - t1;
    RESULT[7] = ok;
    puts_(ok ? " PASS\n" : " FAIL\n");
    return ok;
}
/* The same loop with and without dot2, measured with timer, cycle and retired instructions. */
static int run_timer_test(void) {
    int i, s1 = 0, s2 = 0;
    unsigned instret0, instret1, cycle0, cycle1, timer0, timer1;

    instret0 = rdinstret(); cycle0 = rdcycle(); timer0 = TIMER;
    for (i = 0; i < REPEAT; i++) { s1 += dot8_plain(p, c); asm volatile("" ::: "memory"); }
    timer1 = TIMER; cycle1 = rdcycle(); instret1 = rdinstret();
    RESULT[9] = timer1 - timer0;
    RESULT[11] = cycle1 - cycle0;
    RESULT[13] = instret1 - instret0;

    instret0 = rdinstret(); cycle0 = rdcycle(); timer0 = TIMER;
    for (i = 0; i < REPEAT; i++) { s2 += dot8_hw(p, c); asm volatile("" ::: "memory"); }
    timer1 = TIMER; cycle1 = rdcycle(); instret1 = rdinstret();
    RESULT[10] = timer1 - timer0;
    RESULT[12] = cycle1 - cycle0;
    RESULT[14] = instret1 - instret0;

    RESULT[8] = REPEAT;
    RESULT[15] = s1 == s2 && s1 == REPEAT * -720;
    return s1 == s2 && s1 == REPEAT * -720;
}
int main(void) {
    int run = 0;
    for (;;) {
        unsigned t;
        int ok;
        PINSEL = run & 7;
        puts_("\n[T-Core PicoRV32 + dot2] TX pin = TMD_D["); putnum(run & 7); puts_("]\n");
        run++;
        ok = run_test();
        ok &= run_timer_test();
        STATUS = ok ? 1 : 2;
        RESULT[0] = run;                                 /* number of finished test runs */
        t = rdcycle();
        while (rdcycle() - t < DELAY_CYCLES) { }
    }
}

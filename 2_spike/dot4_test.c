#include <stdio.h>
#include <stdint.h>
int main(void){
  long acc = 1; uint64_t a = 0x0004000300020001ULL, b = 0x0008000700060005ULL;
  asm volatile(".insn r 0x0b, 1, 0, %0, %1, %2" : "+r"(acc) : "r"(a), "r"(b));
  printf("acc=%ld\n", acc);
  return 0;
}

#include <stdio.h>
int main(void){
  long acc = 10, a = 6, b = 7;
  asm volatile(".insn r 0x0b, 0, 0, %0, %1, %2" : "+r"(acc) : "r"(a), "r"(b));
  printf("acc=%ld\n", acc);
  return 0;
}

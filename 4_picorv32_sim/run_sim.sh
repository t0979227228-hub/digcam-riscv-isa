#!/bin/sh
# Simulate PicoRV32 + dot2 with the supplied fw.hex. "./run_sim.sh rebuild" compiles main.c first.
set -e
cd "$(dirname "$0")"
if [ "$1" = rebuild ]; then
  riscv64-unknown-elf-gcc -march=rv32im_zicsr -mabi=ilp32 -O1 -ffreestanding -nostdlib -T link.ld start.S main.c -o fw.elf
  riscv64-unknown-elf-objcopy -O binary fw.elf fw.bin
  python3 bin2hex.py fw.bin fw.hex
fi
iverilog -o sim.out tb.v pcpi_dot2.v picorv32.v
vvp sim.out

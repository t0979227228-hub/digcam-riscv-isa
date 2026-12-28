#!/bin/sh
# Rebuild the firmware (Linux). Usage: ./build.sh [output folder] [extra gcc flags]
set -e
cd "$(dirname "$0")"
out=${1:-..}; [ $# -gt 0 ] && shift
riscv64-unknown-elf-gcc -march=rv32im -mabi=ilp32 -O2 -fno-schedule-insns -ffreestanding -nostdlib \
  -T link.ld "$@" start.S main.c -o fw.elf
riscv64-unknown-elf-objcopy -O binary fw.elf fw.bin
python3 bin2lanes.py fw.bin "$out"
rm -f fw.bin fw.elf

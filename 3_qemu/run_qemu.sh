#!/bin/sh
# Usage: ./run_qemu.sh <path to the patched qemu-riscv64>   (run 1_digcam/build_riscv.sh first)
set -e
Q=$(realpath "$1")
cd "$(dirname "$0")/../1_digcam/build"   # digcam reads image.txt and writes uat_out.txt here
"$Q" -cpu max ./mac_test    # acc=52
"$Q" -cpu max ./dot4_test   # acc=71
for v in base mac dot4; do
  rm -f uat_out.txt
  "$Q" -cpu max ./digcam_$v
  diff -q --strip-trailing-cr ../work/uat_out_ref.txt uat_out.txt >/dev/null && echo "OK $v" || { echo "FAIL $v"; exit 1; }
done

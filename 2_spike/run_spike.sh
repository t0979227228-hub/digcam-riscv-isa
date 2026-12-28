#!/bin/sh
# Usage: ./run_spike.sh <path to spike> <path to pk>   (run 1_digcam/build_riscv.sh first)
# Checks the outputs, then counts the instructions executed in the DCT functions.
set -e
SPIKE=$(realpath "$1"); PK=$(realpath "$2")
HERE=$(realpath "$(dirname "$0")")
cd "$HERE/../1_digcam/build"      # digcam reads image.txt and writes uat_out.txt here
ISA=rv64gcv_zicond_zba_zbb_zbs_zcb_zfa_zfhmin_zawrs_zihintpause_zvbb
"$SPIKE" --isa=$ISA "$PK" ./mac_test    # acc=52
"$SPIKE" --isa=$ISA "$PK" ./dot4_test   # acc=71
for v in base mac dot4; do
  rm -f uat_out.txt
  "$SPIKE" -l --log=/dev/stdout --isa=$ISA "$PK" ./digcam_$v | python3 "$HERE/measure.py" ./digcam_$v
  diff -q --strip-trailing-cr ../work/uat_out_ref.txt uat_out.txt >/dev/null && echo "OK $v" || { echo "FAIL $v"; exit 1; }
done

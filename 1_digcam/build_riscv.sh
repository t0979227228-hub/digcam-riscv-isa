#!/bin/sh
# Build digcam_base, digcam_mac, digcam_dot4 and the two instruction tests into build/ (run prepare.sh first).
set -e
cd "$(dirname "$0")"
CC=${CC:-riscv64-linux-gnu-gcc}
mkdir -p build
$CC -static ../2_spike/mac_test.c -o build/mac_test
$CC -static ../2_spike/dot4_test.c -o build/dot4_test
[ -d work/final ] || { echo "Instruction tests built. Run prepare.sh to build digcam as well."; exit 1; }
cp work/final/image.txt build/
for v in "base" "mac -DUSE_MAC" "dot4 -DUSE_DOT4"; do
  set -- $v
  $CC -static -O2 -fsigned-char $2 work/final/*.c -o build/digcam_$1 -lm
done
ls build

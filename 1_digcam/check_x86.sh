#!/bin/sh
# Build every step on the PC and compare the output with the reference (run prepare.sh first).
set -e
cd "$(dirname "$0")/work"
for v in original dot8_row fixed_point mac final; do
  ( cd $v && gcc -O0 -g *.c -o digcam -lm && rm -f uat_out.txt && ./digcam )
  diff -q --strip-trailing-cr uat_out_ref.txt $v/uat_out.txt >/dev/null && echo "OK   $v" || { echo "FAIL $v"; exit 1; }
done

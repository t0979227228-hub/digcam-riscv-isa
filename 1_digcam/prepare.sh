#!/bin/sh
# Usage: ./prepare.sh <DIGCAM SYSLEVEL folder> <reference uat_out.txt>
# Copies the textbook sources into work/ (ignored by git) and applies our patches.
# work/original, work/dot8_row, work/fixed_point, work/mac, work/final = codec.c at each step.
set -e
[ $# -eq 2 ] || { sed -n 2p "$0"; exit 1; }
SRC=$(realpath "$1"); REF=$(realpath "$2")
cd "$(dirname "$0")"
rm -rf work; mkdir -p work/original
for f in "$SRC"/*.c "$SRC"/*.h "$SRC"/image.txt; do tr -d '\r' < "$f" > "work/original/$(basename "$f")"; done
tr -d '\r' < "$REF" > work/uat_out_ref.txt
prev=original
for s in dot8_row:01_dot8_row fixed_point:02_fixed_point mac:03_mac final:04_dot4; do
  dir=${s%%:*}
  cp -r "work/$prev" "work/$dir"
  patch -s -d "work/$dir" -p1 < "patches/${s#*:}.patch"
  prev=$dir
done
ls work

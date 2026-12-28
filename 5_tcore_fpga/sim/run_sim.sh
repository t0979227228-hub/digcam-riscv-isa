#!/bin/sh
# Simulate the whole T-Core design. The firmware is rebuilt with 100 timer repetitions
# (100,000 on the board) and a short pause so that the simulation finishes quickly.
set -e
P=$(realpath "$(dirname "$0")/..")
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
"$P/firmware/build.sh" "$t" -DREPEAT=100 -DDELAY_CYCLES=1000u
cd "$t"
iverilog -g2005 -o tb -P tb.RUNS=1 "$P/sim/tb.v" "$P/sim/altsource_probe.v" "$P/T_CORE_dot2.v" "$P/picorv32.v" "$P/pcpi_dot2.v"
vvp tb

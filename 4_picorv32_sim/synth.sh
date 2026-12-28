#!/bin/sh
# Hardware cost of the dot2 unit alone (Yosys, Xilinx 7 series cells).
cd "$(dirname "$0")" && yosys -p 'read_verilog pcpi_dot2.v; synth_xilinx -top pcpi_dot2; stat' | sed -n '/=== pcpi_dot2/,/^End/p'

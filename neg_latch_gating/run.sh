#!/bin/bash

verilator --binary -j 0 -Wall neg_latch_gating.v neg_latch_gating_tb.v --top neg_latch_gating_tb --timing --CFLAGS "c++20" --trace -Wno-UNUSEDSIGNAL


cd obj_dir || { echo "obj_dir not found " ; exit 1; }

make -f Vneg_latch_gating_tb.mk Vneg_latch_gating_tb || { echo "compilation error"; exit 1; }

./Vneg_latch_gating_tb || { echo " Simulation Error"; exit 1; }

gtkwave neg_latch_gating.vcd || { echo "Error in loading vcd file " ; exit 1; } 



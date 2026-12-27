#!/bin/bash

verilator --binary -j 0 -Wall pos_latch_gating.v pos_latch_gating_tb.v --top pos_latch_gating_tb --timing --CFLAGS "c++20" --trace -Wno-UNUSEDSIGNAL


cd obj_dir || { echo "obj_dir not found " ; exit 1; }

make -f Vpos_latch_gating_tb.mk Vpos_latch_gating_tb || { echo "compilation error"; exit 1; }

./Vpos_latch_gating_tb || { echo " Simulation Error"; exit 1; }

gtkwave pos_latch_gating.vcd || { echo "Error in loading vcd file " ; exit 1; } 



#!/bin/bash

verilator --binary -j 0 -Wall icg_cell_model.v icg_cell_model_tb.v --top icg_cell_model_tb --timing --CFLAGS "c++20" --trace -Wno-UNUSEDSIGNAL


cd obj_dir || { echo "obj_dir not found " ; exit 1; }

make -f Vicg_cell_model_tb.mk Vicg_cell_model_tb || { echo "compilation error"; exit 1; }

./Vicg_cell_model_tb || { echo " Simulation Error"; exit 1; }

gtkwave icg_cell_model.vcd || { echo "Error in loading vcd file " ; exit 1; } 



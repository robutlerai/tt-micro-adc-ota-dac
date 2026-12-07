#!/bin/sh
# lvs/run_lvs.sh : device-level LVS of this tile with its custom layout cells as black boxes. Run from the repository root
# inside the LibreLane image (it has magic, netgen and yosys), with PDK_ROOT pointing at a gf180mcuD install, e.g.
#   docker run --rm -v $PWD:/r -v $PDK_ROOT:/pdk:ro -e PDK_ROOT=/pdk -w /r ghcr.io/librelane/librelane:3.0.14 sh lvs/run_lvs.sh
# 1. magic reads gds/TOP.gds, marks each custom cell (lvs/blackbox_cells.txt) as an abstract view, and extracts the tile:
#    every standard-cell transistor is extracted, each custom cell becomes one subcircuit call with its pin labels.
# 2. netgen compares that with gl/TOP.v over the PDK's cell SPICE and its netgen setup, with -blackbox: the standard cells are
#    compared device by device, each custom cell by name and by the net on every pin.
# 3. yosys reads gl/TOP.v the way the TT precheck does (read_verilog -sv).
# Output in lvs/out/: layout.spice, lvs.rpt, lvs.json, the logs. "Final result: Circuits match uniquely." is the pass line.
set -e
TOP=$(python3 -c "import re; print(re.search(r'top_module:\s*\"(\w+)\"', open('info.yaml').read()).group(1))"); S=${PDK_ROOT:-/pdk}/gf180mcuD; R=$PWD; O=$R/lvs/out
mkdir -p $O
{ echo "gds read $R/gds/$TOP.gds"; for c in $(cat $R/lvs/blackbox_cells.txt); do echo "load $c"; echo "property LEFview TRUE"; done
  echo "load $TOP"; echo "select top cell"; echo "extract do local"; echo "extract all"; echo "ext2spice lvs"
  echo "ext2spice -o $O/layout.spice"; echo "quit -noprompt"; } > $O/ext.tcl
(cd $O && magic -dnull -noconsole -rcfile $S/libs.tech/magic/gf180mcuD.magicrc ext.tcl > magic.log 2>&1)
cat > $O/lvs.tcl <<EOT
set c1 [readnet spice $O/layout.spice]
set c2 [readnet spice $S/libs.ref/gf180mcu_fd_sc_mcu7t5v0/spice/gf180mcu_fd_sc_mcu7t5v0.spice]
readnet verilog $R/gl/$TOP.v \$c2
lvs "\$c1 $TOP" "\$c2 $TOP" $S/libs.tech/netgen/gf180mcuD_setup.tcl $O/lvs.rpt -blackbox -json
EOT
(cd $O && netgen -batch source lvs.tcl > netgen.log 2>&1) || true
yosys -q -p "read_verilog -sv $R/gl/$TOP.v" > $O/yosys.log 2>&1 && echo "yosys read_verilog -sv: OK" || echo "yosys read_verilog -sv: FAILED (lvs/out/yosys.log)"
grep "Final result" $O/lvs.rpt

#!/bin/sh
# Area and timing of cpu_top on a Lattice ECP5, with Yosys and nextpnr.
# Usage: scripts/synth_ecp5.sh [HEX]
# The program is part of the design, so the area depends on it.
cd "$(dirname "$0")/.." || exit 1
HEX=${1:-build/prog/demo.hex}
SEEDS=${SEEDS:-"1 2 3"}
FREQ=${FREQ:-50}
OUT=build/ecp5

[ -f "$HEX" ] || { echo "missing $HEX, run: make programs"; exit 1; }
rm -rf $OUT
mkdir -p $OUT/rtl
cp "$HEX" $OUT/program.hex

# Yosys 0.51 does not read a package import, so write the package name out in a copy.
for f in rtl/*.sv; do
  case $f in
    */rv32i_pkg.sv) cp "$f" $OUT/rtl/ ;;
    *) sed -E '/^ *import rv32i_pkg::\*;/d
         s/\b(alu_op_t|imm_sel_t|wb_sel_t|ALU_[A-Z]+|IMM_[ISBUJ]|WB_[A-Z0-9]+)\b/rv32i_pkg::\1/g' \
         "$f" > "$OUT/rtl/$(basename "$f")" ;;
  esac
done

yosys -q -l $OUT/yosys.log -p "
  read_verilog -sv $OUT/rtl/rv32i_pkg.sv
  $(for f in $OUT/rtl/*.sv; do [ "$f" = $OUT/rtl/rv32i_pkg.sv ] || echo "read_verilog -sv $f"; done)
  chparam -set INIT_FILE \"$OUT/program.hex\" cpu_top
  synth_ecp5 -top cpu_top -json $OUT/cpu.json
  tee -o $OUT/stat.txt stat" || exit 1

# Placement is random, so one seed is not a reliable Fmax.
for s in $SEEDS; do
  nextpnr-ecp5 --45k --package CABGA256 --speed 6 --json $OUT/cpu.json --seed "$s" \
    --freq "$FREQ" --lpf-allow-unconstrained --timing-allow-fail \
    --parallel-refine --router router2 --threads 4 \
    --report $OUT/report_$s.json > $OUT/pnr_$s.log 2>&1 || touch $OUT/failed_$s &
done
wait
status=0
for s in $SEEDS; do
  if [ -e $OUT/failed_$s ]; then
    echo "seed $s: failed, see $OUT/pnr_$s.log"; status=1
  else
    echo "seed $s: $(grep 'Max frequency for clock' $OUT/pnr_$s.log | tail -1 | sed 's/^.*: //')"
  fi
done
exit $status

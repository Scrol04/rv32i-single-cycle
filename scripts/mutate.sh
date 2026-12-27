#!/bin/sh
# Inject one RTL bug at a time and check that the tests notice.
# Each bug goes into its own copy under build/mut, so rtl/ is never changed.
cd "$(dirname "$0")/.." || exit 1
JOBS=${JOBS:-5}
OUT=build/mut
rm -rf $OUT
mkdir -p $OUT

# name | file | sed expression
cat > $OUT/list <<'EOF'
sub-adds|alu.sv|s/y = a - b;/y = a + b;/
sra-is-logical|alu.sv|s/y = \$signed(a) >>> /y = a >> /
slt-is-unsigned|alu.sv|s/\$signed(a) < \$signed(b)/a < b/
x0-is-writable|regfile.sv|s/(rs1 == 5'd0) ? '0 : regs\[rs1\]/regs[rs1]/
b-imm-bit11-wrong|imm_gen.sv|s/instr\[31\], instr\[7\], instr\[30:25\]/instr[31], instr[31], instr[30:25]/
bltu-is-signed|branch_unit.sv|s/cond = (a < b);/cond = ($signed(a) < $signed(b));/
lh-no-sign|load_store_unit.sv|s/sign & rhalf\[15\]/1'b0/
sh-wrong-lane|load_store_unit.sv|s/offset\[1\] ? 4'b1100 : 4'b0011/4'b0011/
srli-funct7-ignored|decoder.sv|s/illegal = ({funct7\[6\], funct7\[4:0\]} != 6'b0);/illegal = 1'b0;/
jalr-keeps-bit0|cpu_top.sv|s/{alu_y\[31:1\], 1'b0}/alu_y/
jump-fault-missing|cpu_top.sv|s/ || (redirect && alu_y\[1\])//
fault-still-writes|cpu_top.sv|s/reg_we && !stop/reg_we/
fault-still-stores|cpu_top.sv|s/{4{!stop && !rst}}/{4{!rst}}/
link-is-pc-plus-8|cpu_top.sv|s/wb_data = pc4;/wb_data = pc4 + 32'd4;/
EOF

# run DIR TARGETS: test the RTL in DIR/rtl, leave the failed targets in DIR/failed
run() {
  dir=$1; shift
  LC_ALL=C make -k -j2 -O "$@" asm isa demo RTL="$dir/rtl" BUILD="$dir" > "$dir/make.log" 2>&1
  sed -n 's/^make.*\*\*\* \[[^]]*: \([a-z]*-[^]]*\)\] Error.*/\1/p' "$dir/make.log" | sort > "$dir/failed"
}

try() {
  name=$1 file=$2 expr=$3 dir=$OUT/$1 unit=
  mkdir -p "$dir"
  cp -r rtl "$dir/rtl"
  sed "$expr" "rtl/$file" > "$dir/rtl/$file"
  if cmp -s "rtl/$file" "$dir/rtl/$file"; then
    echo "$name: ERROR, the edit changed nothing" > "$dir/result"; return
  fi
  # The other unit tests do not contain the edited module.
  [ -f "tb/tb_$file" ] && unit=unit-${file%.sv}
  run "$dir" $unit
  if grep -q '/sim\] Error' "$dir/make.log"; then
    echo "$name: ERROR, the edited RTL does not build" > "$dir/result"; return
  fi
  set -- $(grep -c '^unit-' "$dir/failed") $(grep -Ec '^(run-[a-z]*|err-.*)$' "$dir/failed") $(grep -c '^run-rv32ui-' "$dir/failed")
  if [ -s "$dir/failed" ]; then verdict=caught; else verdict="NOT CAUGHT"; fi
  echo "$name: $verdict (failing: $1 unit, $2 program, $3 riscv-tests)" > "$dir/result"
}

make -s programs || exit 1

# Control: without a bug nothing may fail, or the results below mean nothing.
mkdir -p $OUT/control
cp -r rtl $OUT/control/rtl
run $OUT/control unit
passed=$(grep -c '^PASS' $OUT/control/make.log)
if [ -s $OUT/control/failed ] || [ "$passed" -eq 0 ]; then
  echo "control: the unmodified RTL fails, see $OUT/control/make.log"; exit 1
fi
echo "control: unmodified RTL passes all $passed tests"

n=0
while IFS='|' read -r name file expr; do
  try "$name" "$file" "$expr" < /dev/null &
  n=$((n + 1))
  [ $((n % JOBS)) -eq 0 ] && wait
done < $OUT/list
wait

cut -d'|' -f1 $OUT/list | while read -r name; do cat "$OUT/$name/result"; done | tee $OUT/summary
caught=$(grep -c ': caught' $OUT/summary)
echo "$caught of $n bugs caught"
[ "$caught" -eq "$n" ]

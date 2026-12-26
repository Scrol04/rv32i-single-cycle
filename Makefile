# make test       unit tests, assembly tests, riscv-tests, C demo
# make lint       Verilator lint of the RTL
# make mutate     inject RTL bugs and check that the tests catch them
# make trace P=x  run one program from build/prog with an instruction trace
CROSS     ?= riscv64-unknown-elf-
VERILATOR ?= verilator
RTL       ?= rtl
BUILD     ?= build
PROG      ?= build/prog
export OBJCACHE ?= $(shell command -v ccache 2>/dev/null)

UNITS  := alu regfile imm_gen branch_unit decoder
ASM    := reg imm upper load store branch jump system
FAULTS := $(addprefix fault_,$(shell seq 1 23))

ISA_DIR  := third_party/riscv-tests/isa
# fence_i needs Zifencei and self-modifying code; ma_data needs misaligned
# loads and stores to work. Both are outside the spec of this core.
ISA_SKIP := fence_i ma_data
ISA      := $(filter-out $(ISA_SKIP),$(basename $(notdir $(wildcard $(ISA_DIR)/rv32ui/*.S))))

SRC   := $(RTL)/rv32i_pkg.sv $(filter-out $(RTL)/rv32i_pkg.sv,$(wildcard $(RTL)/*.sv))
CFLAGS_RV := -march=rv32i -mabi=ilp32 -nostdlib -nostartfiles -static -Wl,--no-relax,--no-warn-rwx-segments -T sw/env/link.ld -Isw/env
VFLAGS := --binary --timing -Wall --x-initial unique --x-assign unique -CFLAGS -O0
# Memories and registers start with random values, from a fixed seed.
PLUS   := +verilator+rand+reset+2 +verilator+seed+1

# $(call sim,binary,log name,arguments): fails unless the run prints PASS
sim = mkdir -p $(BUILD)/log; \
      $(1) $(PLUS) $(3) > $(BUILD)/log/$(2).log 2>&1 && grep '^PASS' $(BUILD)/log/$(2).log \
      || { cat $(BUILD)/log/$(2).log; exit 1; }

.PHONY: test unit asm isa demo programs lint mutate trace clean isa-missing
.SECONDARY:
.DELETE_ON_ERROR:

test: unit asm isa demo
	@echo "All tests passed: $(words $(UNITS)) unit, $(words $(ASM) $(FAULTS)) assembly, $(words $(ISA)) riscv-tests, 1 C demo"

unit: $(UNITS:%=unit-%)
asm:  $(ASM:%=run-%) $(FAULTS:%=err-%)
isa:  $(or $(ISA:%=run-rv32ui-%),isa-missing)
demo: run-demo

isa-missing:
	@echo "missing $(ISA_DIR), run: git submodule update --init"; exit 1

programs: $(patsubst %,$(PROG)/%.hex,$(ASM) $(FAULTS) $(ISA:%=rv32ui-%) demo)

$(BUILD)/%/sim: tb/%.sv $(SRC)
	@mkdir -p $(@D)
	@$(VERILATOR) $(VFLAGS) --top-module $* -Mdir $(@D) -o sim $(SRC) $< > $(@D)/build.log 2>&1 || { cat $(@D)/build.log; exit 1; }

unit-%: $(BUILD)/tb_%/sim
	@$(call sim,$<,tb_$*)

run-%: $(BUILD)/tb_cpu/sim $(PROG)/%.hex
	@$(call sim,$<,$*,+hex=$(PROG)/$*.hex)

err-%: $(BUILD)/tb_cpu/sim $(PROG)/%.hex
	@$(call sim,$<,$*,+hex=$(PROG)/$*.hex +error=1)

trace: $(BUILD)/tb_cpu/sim $(PROG)/$(P).hex
	@$< $(PLUS) +hex=$(PROG)/$(P).hex +trace

SW_DEPS := sw/env/riscv_test.h sw/env/link.ld

$(PROG)/fault_%.elf: sw/tests/fault.S sw/tests/check.h $(SW_DEPS)
	@mkdir -p $(@D)
	@$(CROSS)gcc $(CFLAGS_RV) -DCASE=$* $< -o $@

# The rv32ui programs include the rv64ui ones.
ISA_DEPS := $(wildcard $(ISA_DIR)/rv64ui/*.S $(ISA_DIR)/macros/scalar/*.h)

$(PROG)/rv32ui-%.elf: $(ISA_DIR)/rv32ui/%.S $(ISA_DEPS) $(SW_DEPS)
	@mkdir -p $(@D)
	@$(CROSS)gcc $(CFLAGS_RV) -I$(ISA_DIR)/macros/scalar $< -o $@

$(PROG)/demo.elf: sw/demo/crt0.S sw/demo/sort.c $(SW_DEPS)
	@mkdir -p $(@D)
	@$(CROSS)gcc $(CFLAGS_RV) -O2 -Wall -ffreestanding $(filter %.S %.c,$^) -lgcc -o $@

$(PROG)/%.elf: sw/tests/%.S sw/tests/check.h $(SW_DEPS)
	@mkdir -p $(@D)
	@$(CROSS)gcc $(CFLAGS_RV) $< -o $@

%.hex: %.elf
	@$(CROSS)objcopy -O verilog --verilog-data-width=4 $< $@

lint:
	$(VERILATOR) --lint-only -Wall --top-module cpu_top $(SRC)

mutate:
	sh scripts/mutate.sh

clean:
	rm -rf build

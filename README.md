# RV32I single-cycle CPU

A 32-bit RISC-V processor in SystemVerilog. It runs all RV32I base
instructions, one per clock cycle.

- `FENCE` is a NOP. `ECALL` and `EBREAK` halt the core.
- An illegal instruction or a misaligned access halts it and sets `error`.
- 16 KB instruction memory and 16 KB data memory, both with combinational read.
- No CSRs, interrupts, caches or pipeline.

## Results

| Test | Result |
|---|---|
| Unit tests: ALU, register file, immediates, branches, decoder | 5 of 5 pass |
| Assembly tests: 8 instruction groups, 23 fault cases | 31 of 31 pass |
| Official riscv-tests, rv32ui | 41 of 41 run pass, 2 skipped |
| C demo: insertion sort of 64 integers | passes, 7741 cycles |
| Injected RTL bugs | 14 of 14 caught |

Measured with Verilator 5.036 and GCC 15.1.0 (`-O2` for the demo). The cycle
count covers the whole program, from reset to `ECALL`, and changes with the
compiler version.

Skipped riscv-tests:

- `fence_i` needs the Zifencei extension and self-modifying code.
- `ma_data` needs misaligned loads and stores to work. Here they are faults.

The first round of bug injection missed one bug: a JALR that does not clear
bit 0 of its target. `sw/tests/jump.S` now checks this.

### FPGA

Lattice ECP5 LFE5U-45F, speed grade 6, after place and route with Yosys 0.51
and nextpnr 0.7. The C demo is loaded in the memories.

| Quantity | Result |
|---|---|
| LUT4 | 23905 of 43848, of which about 12500 are LUT RAM |
| Flip-flops | 35 |
| Block RAM | 7, for the instruction memory |
| Fmax | 19.8 to 21.1 MHz over three placement seeds |
| Critical path | a load: instruction memory, register file, ALU, data memory, register write |

About three quarters of the critical path is wiring, because the 16 KB data
memory is spread over 2048 small LUT RAMs. Not measured with Vivado yet, and
not tested on a board.

Why this chip:

- The whole ECP5 flow runs on free tools, Yosys and nextpnr, so anyone can
  repeat the measurement.
- The data memory needs LUT RAM, which the ECP5 has.
- The 45F leaves room for changes. The design also places and routes on the
  next one down, the 25F, but fills 98 % of it: 23905 of 24288 LUTs.
- Speed grade 6 is the slowest one, so the clock figure is conservative.

It is a chip model, not a board. The package (CABGA256) was picked freely and
the pins are not assigned.

## Build and run

Needs Verilator 5, `riscv64-unknown-elf-gcc`, GNU Make, Python 3 and a C++20
compiler.

    git clone --recurse-submodules https://github.com/Scrol04/rv32i-single-cycle
    cd rv32i-single-cycle
    make -j4 test

On Ubuntu 24.04: `sudo apt install make g++ verilator gcc-riscv64-unknown-elf`.
On Windows, use the MSYS2 UCRT64 shell with the packages `make`,
`mingw-w64-ucrt-x86_64-gcc`, `mingw-w64-ucrt-x86_64-python`,
`mingw-w64-ucrt-x86_64-verilator` and
`mingw-w64-ucrt-x86_64-riscv64-unknown-elf-gcc`.
If `ccache` is installed, the Makefile uses it.

| Command | Purpose |
|---|---|
| `make test` | all tests |
| `make lint` | Verilator lint with `-Wall` |
| `make mutate` | inject the bugs, takes a few minutes |
| `make trace P=load` | print every executed instruction of one program |

Synthesis for ECP5 takes several minutes and needs Yosys and nextpnr-ecp5. The
Vivado script has not been run yet.

    make programs
    sh scripts/synth_ecp5.sh
    vivado -mode batch -source scripts/synth.tcl -tclargs PART

## Layout

| Path | Content |
|---|---|
| `rtl/` | the core, top module `cpu_top` |
| `tb/` | self-checking testbenches |
| `sw/tests/`, `sw/demo/` | assembly tests, C demo |
| `sw/env/` | linker script and CSR-free `riscv_test.h` |
| `scripts/` | bug injection, synthesis for ECP5 and Vivado |
| `third_party/riscv-tests` | official tests, pinned submodule |

## Limitations

- Addresses wrap: only bits 13:2 select a word, so an access beyond 16 KB
  reaches a lower address instead of faulting.
- The two memories are separate. A store never changes the instructions.
- A load needs its data in the same cycle, so on an FPGA the data memory is
  built from LUT RAM instead of block RAM.
- The clock period must fit fetch, decode, execute, memory and write-back.

## Future work

Planned, not implemented.

1. **Multiply-accumulate.** Add `mul`, then a custom instruction that does two
   16-bit multiply-accumulates, for autocorrelation pitch detection.
   Change `decoder.sv`, `alu.sv`, `rv32i_pkg.sv`. Test with rv32um `mul`, a
   random unit test and a C reference. Measure cycles and area against plain
   RV32I code.
2. **5-stage pipeline with forwarding.** Change `cpu_top.sv`; add pipeline
   registers, a forwarding unit and a hazard unit. Run the same tests plus
   hazard cases. Measure CPI, Fmax and run time against this version.
3. **FPGA demo.** Add a board top level, constraints and an output such as
   LEDs or a UART. Test by comparing the board result with simulation. Measure
   LUTs, FFs and the highest working clock.
4. **RTL to GDSII** with OpenLane and SKY130. Replace the memories with SRAM
   macros or smaller arrays and add a flow configuration. Test with gate-level
   simulation, DRC and LVS. Measure area, timing and power.

## License

MIT, see [LICENSE](LICENSE). `third_party/riscv-tests` keeps its own license.

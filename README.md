# RV32I-subset CPU: single-cycle and 5-stage pipeline

A RISC-V CPU written in SystemVerilog, built twice: first as a single-cycle design, then as a classic 5-stage pipeline with full hazard handling. Both versions run the same programs and are checked against each other, and both were synthesized for an Intel Cyclone V FPGA to measure the real speed-up.

**Highlights**

- 5-stage pipeline (IF, ID, EX, MEM, WB) with forwarding, load-use stall and branch flush
- 24 automated tests, run with a single `make`, including a differential test that compares the pipeline with the single-cycle CPU register by register
- Each hazard mechanism was also checked the other way: with the mechanism disabled, its test fails
- Synthesized in Quartus Prime Lite on Cyclone V: **Fmax went from 60.02 MHz to 131.41 MHz (×2.19)**, with 14% fewer logic resources
- Timing-driven optimization: the critical path was located in the timing report and shortened with a one-line change (106 → 131 MHz), and the next step was evaluated and rejected with a cycles-versus-clock trade-off

## Results

Both designs were compiled for the same device (`5CSEMA5F31C6`), with the same memories, the same synthesis program and the same clock constraint (5 ns, tighter than either design can reach, so the fitter optimizes both fully). Fmax is from the Timing Analyzer, Slow 1100mV 85C model.

| | Single-cycle | 5-stage pipeline |
|---|---|---|
| **Fmax** | 60.02 MHz | **131.41 MHz** |
| Clock period | 16.66 ns | 7.61 ns |
| Logic (ALMs) | 5,223 | 4,469 |
| Registers | 9,302 | 8,643 |
| Block memory bits | 0 | 2,048 |

The pipeline needs more cycles per program (4 cycles to fill, plus stalls and branch penalties), but each cycle is much shorter:

| Program | Single-cycle | Pipeline | Speed-up |
|---|---|---|---|
| `prog_alu_mem` (9 instructions) | 9 × 16.66 = 150 ns | 13 × 7.61 = 99 ns | ×1.52 |
| 1,000 instructions, no hazards | 1,000 × 16.66 = 16.7 µs | 1,004 × 7.61 = 7.6 µs | ×2.18 |

Short programs gain little, because the 4 fill cycles are a large part of the run. On long programs the speed-up approaches the clock ratio.

<details>
<summary>Quartus reports</summary>

| Single-cycle | Pipeline |
|---|---|
| ![Single-cycle Fmax](docs/quartus_single_fmax.png) | ![Pipeline Fmax](docs/quartus_pipeline_fmax.png) |
| ![Single-cycle summary](docs/quartus_single_summary.png) | ![Pipeline summary](docs/quartus_pipeline_summary.png) |

</details>

## Instruction set

A deliberate subset of RV32I, enough to cover every instruction format and every pipeline hazard:

| Type | Instructions |
|---|---|
| R-type | `ADD`, `SUB`, `AND`, `OR` |
| I-type | `ADDI`, `LW` |
| S-type | `SW` |
| B-type | `BEQ` |

## Pipeline architecture

![5-stage pipeline](docs/pipeline.svg)

### Hazard handling

| Hazard | Example | Solution | Cost |
|---|---|---|---|
| RAW, distance 1 | `add x5,x3,x4` → `sub x7,x5,x3` | Forward from EX/MEM to the ALU | 0 cycles |
| RAW, distance 2 | result used two instructions later | Forward from MEM/WB to the ALU | 0 cycles |
| RAW, distance 3 | writer in WB, reader in ID | Register file write-through (read returns the value being written) | 0 cycles |
| Load-use | `lw x4,8(x0)` → `add x5,x4,x4` | Stall 1 cycle (hold PC and IF/ID, bubble into ID/EX), then forward from MEM/WB | 1 cycle |
| Store after load | `lw x4,…` → `sw x4,…` | Same stall; the store data is also forwarded | 1 cycle |
| Branch (control) | `beq` taken | Predict not-taken; resolve in EX with a dedicated equality comparator on the forwarded operands, jump to `id_ex_pc + imm`, flush IF/ID (NOP) and ID/EX (bubble) | 2 cycles if taken, 0 if not |
| Structural | — | Avoided by design: separate instruction and data memories, 2 read ports + 1 write port in the register file | — |

Forwarding priority: if both EX/MEM and MEM/WB write the needed register, EX/MEM wins, because it holds the newer value.

The register-file write-through is a parameter (`BYPASS`). It is on in the pipeline and off in the single-cycle CPU, where the writer and the reader are the same instruction and a bypass would create a combinational loop (see [Bugs found](#bugs-found-by-the-tests)).

## Verification

```
make            # run all tests
make unit       # unit tests of the building blocks
make cpu        # single-cycle and pipeline integration tests
make compare    # single-cycle vs pipeline on every program
```

**Unit tests (8):** ALU, decoder, immediate generator, register file, data memory, instruction memory, program counter, single-cycle datapath.

**Integration tests (9):** each one loads a small program, runs a fixed number of cycles, and checks registers, memory and the final PC. Expected values and cycle counts are computed by hand.

| Test | What it proves |
|---|---|
| `cpu_tb`, `cpu_beq_tb` | Single-cycle CPU, including a taken branch |
| `cpu_pipelined_tb` | Pipeline with NOPs between dependent instructions (no hazards) |
| `cpu_pipelined_hazard_tb` | Same program without NOPs: forwarding and write-through |
| `cpu_pipelined_load_use_tb` | Load-use stall into the ALU |
| `cpu_pipelined_load_store_tb` | Load-use stall into the store data of `SW` |
| `cpu_pipelined_load_use_rd_tb` | The stalled instruction runs exactly once (`add x4,x4,x4` after `lw x4`) |
| `cpu_pipelined_beq_tb` | Taken branch: the skipped instruction must not execute |
| `cpu_pipelined_beq_not_taken_tb` | Not-taken branch: no flush, and the branch sees forwarded values |

**Differential test:** `cpu_compare_tb` runs the same program on both CPUs, then compares all 31 registers and the first 16 data-memory words. `make compare` runs it on every program in `programs/`.

**Negative checks:** each hazard mechanism was disabled on purpose, to confirm that its test then fails. Without the load-use stall, `x5 = 16` instead of 14 (the ALU receives the load *address*, 8, instead of the loaded value). Without the branch flush, the skipped `addi x5, x0, 99` executes.

### Bugs found by the tests

1. **Combinational loop in the single-cycle CPU.** The register-file write-through, added for the pipeline, broke the single-cycle CPU on instructions such as `add x4,x4,x4`: the read port returned the value being written, which depends on the ALU result, which depends on the read port. The simulator resolved `a = a + a` to 0. None of the existing tests used `rd == rs`; the differential test found it. Fix: the `BYPASS` parameter.
2. **Stalled instruction executed twice.** A wrong condition in the ID/EX bubble logic (`||` instead of the correct combination) meant that no bubble was ever inserted. The instruction in ID entered EX and also stayed in ID, so it ran twice. All tests still passed, because the second run overwrote the first. A new test (`add x4,x4,x4` after `lw x4`) makes the double execution visible: it gives 32 instead of 14.

## Synthesis setup

A design with only `clk` and `reset` and an empty instruction memory is removed almost completely by synthesis (the first attempt gave 0 registers). Three changes make the measurement meaningful:

- **A debug output** (`debug_wb_data` = write-back data) on both CPUs, so the logic drives a pin and is not optimized away.
- **A ROM version of the instruction memory** (`synth/instruction_memory_rom.sv`) that loads a program at compile time. It replaces `rtl/instruction_memory.sv` only in the Quartus projects; simulation is unchanged.
- **A synthesis program** (`synth/prog_synth.hex`): 256 random instructions from the supported set, using all 31 registers, so that no part of the CPU is constant.

`synth/cpu.sdc` defines a 200 MHz (5 ns) clock on `clk`. The target is deliberately out of reach: with a 10 ns target the pipeline met timing and the fitter stopped optimizing, while the single-cycle CPU failed it and was optimized fully. With 5 ns both are pushed to their limit. (For the pipeline the result did not change, 106.37 MHz with both targets: the limit was the logic itself, not the placement.)

## Timing optimization

**1. Find the critical path.** In the first version, all 10 worst paths started at the forwarding control (`mem_wb_reg_write`, `ex_mem_rd`, `mem_wb_rd`) and ended at `if_id_instruction` or the register-file read address. That is the branch-resolution loop, crossing three stages in one cycle: forwarding select, forwarding mux, the `alu_b` mux, a 32-bit subtraction, the zero flag, `branch_taken`, and the flush mux into IF/ID.

**2. Shorten it.** `beq` only needs to know whether two values are equal, not their difference. `branch_taken` now compares the forwarded operands directly:

```systemverilog
assign branch_taken = id_ex_branch && (forwarded_a == forwarded_b);
```

An equality test checks each bit independently, with no carry chain, and it skips the `alu_b` mux and the ALU operation mux. Fmax rose from **106.37 to 131.41 MHz (+24%)**, for 70 extra ALMs, with no change in cycle counts. All tests pass unchanged.

The branch loop is still the critical path (data delay 7.3 ns), now without the ALU:

![Pipeline critical paths after the change](docs/quartus_pipeline_critical_paths.png)

**3. Decide whether to go further.** The only way to break this loop is to register the branch decision and resolve it in MEM, which raises the taken-branch penalty from 2 to 3 cycles. Before changing anything, the next path was measured: forwarding into the ALU and into `ex_mem_alu_result`, a path every forwarding pipeline has. Its worst slack is −1.978 ns against 5 ns, so the clock could reach at most about 1 / 6.98 ns ≈ 143 MHz (+9%).

![Next path: forwarding into the ALU](docs/quartus_pipeline_alu_paths.png)

With *b* = the fraction of instructions that are taken branches, the time per instruction is (1 + 2*b*) × 7.61 ns today and (1 + 3*b*) × 6.98 ns with the decision in MEM. The two are equal at *b* ≈ 11%, which is roughly where taken branches sit in loop-heavy code. The change was therefore not made: the gain would be small at best and could vanish, at the cost of more complex flush and stall control.

**To reproduce:** create a Quartus project per CPU (top-level `cpu` or `cpu_pipelined`) in a folder named `quartus_*` inside the repository. Add the `rtl/` files of that CPU, but replace `rtl/instruction_memory.sv` with `synth/instruction_memory_rom.sv`, and add `synth/cpu.sdc`. Device: Cyclone V `5CSEMA5F31C6`.

## Limitations and possible improvements

- **Memories are built from registers and logic, not from block RAM.** The data memory alone is 8,192 registers with a 256-to-1 read multiplexer. A real design would use synchronous block RAM, which needs a registered read.
- **The branch decision is still on the critical path.** Comparing in ID would cut the penalty to 1 cycle but needs forwarding and extra stalls into ID; resolving in MEM was evaluated and rejected (see [Timing optimization](#timing-optimization)).
- **The stages are not balanced**, and the pipeline adds forwarding and hazard logic on its longest paths, so the clock improves by ×2.19 rather than the ideal ×5.
- **One device and one compilation.** Quartus results vary slightly between runs; the gap between 60 and 131 MHz is large enough that the conclusion does not change.
- **CPI on real programs was not measured.** The execution-time examples above are calculated.

## Repository structure

```
rtl/        CPU source: shared modules, cpu.sv + Datapath.sv (single-cycle), cpu_pipelined.sv
tb/         unit, integration and differential testbenches
programs/   test programs (hex, one instruction per line, with comments)
synth/      Quartus-only files: ROM instruction memory, synthesis program, clock constraint
docs/       pipeline diagram and Quartus screenshots
Makefile    test runner
```

The single-cycle version before the pipeline work is tagged `single-cycle-v1`.

## Requirements

- [Icarus Verilog](https://steveicarus.github.io/iverilog/) (`iverilog`, `vvp`), with SystemVerilog 2012 support
- `make`
- Optional: a VCD viewer (GTKWave, Surfer, or a VS Code extension) to look at waveforms
- Optional: Quartus Prime Lite with Cyclone V support, for synthesis

Iverilog prints `sorry: constant selects in always_* processes are not fully supported` for `immediate_generator.sv`. It is a known simulator limitation and does not affect the results; the Makefile hides it.

## Author

Tal Moyal

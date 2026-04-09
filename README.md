# CMP3020 — VLSI Lab Assignments

**Cairo University — Faculty of Engineering — Computer Engineering Department**

This repository contains lab assignments for CMP3020 (VLSI), covering UVM verification, RTL synthesis, ASIC physical design, and datapath optimization. The labs use the SkyWater 130nm (sky130) PDK and the OpenLane 2 ASIC flow.

---

## Repository Structure

```
.
├── lab_1/
│   ├── design.sv
│   ├── my_sequence.svh
│   ├── my_testbench_pkg.svh
│   └── testbench.sv
├── lab_2/
│   ├── config.json
│   └── src/
│       ├── debouncer.v
│       ├── debouncer_tb.v
│       └── verify_debouncer.v
├── Lab_3/
│   ├── config_baseline.json
│   ├── config_opt.json
│   ├── simulate_gls.sh
│   ├── Analysis.md
│   ├── MetricsComparison.docx
│   └── src/
│       ├── matrix_vector_multiplier.v
│       ├── matrix_vector_multiplier_baseline.v
│       ├── matrix_vector_multiplier_opt_tb.v
│       └── matrix_vector_multiplier_synth_tb.v
└── Lab4/
    ├── configs/
    │   └── config_stream.json
    ├── src/
    │   ├── dot_product_stream.v
    │   └── dot_product_stream_tb.v
    └── waves/
        ├── Pipeline Testbench Simulation part 1.png
        ├── Pipeline Testbench Simulation part 2.png
        ├── Post Synthesis Pipeline Testbench Simulation part 1.png
        └── Post Synthesis Pipeline Testbench Simulation part 2.png
```

---

## Lab 1: UVM Verification of a 4-bit Johnson Counter

### Assignment Overview

This lab focuses on modifying an existing UVM (Universal Verification Methodology) testbench to verify a custom 4-bit Johnson Counter. The goal is to practice the UVM component hierarchy while editing both the DUT and its verification components.

### Design Specifications

- **Counting Sequence (8 states):** `0000 → 1000 → 1100 → 1110 → 1111 → 0111 → 0011 → 0001 → 0000`
- **Synchronous Reset:** Resets the counter state to `4'b1111` on the clock edge.
- **Enable Logic:** Counting only proceeds when `EN = 1`.

### File Structure

```
lab_1/
├── design.sv              # Interface (dut_if) and DUT modules: dut_async_reset, dut_sync_reset
├── my_sequence.svh        # Stimulus to verify full counting cycle, reset, and enable behavior
├── my_testbench_pkg.svh   # UVM environment, agent, driver, and test classes
└── testbench.sv           # Top-level: selects DUT via ifdef SYNC_RESET_TEST, starts UVM
```

### How to Run

This lab requires a SystemVerilog simulator with UVM library support (e.g., Mentor Questa, Cadence Xcelium, Synopsys VCS, or EDA Playground).

1. Compile all `.sv` and `.svh` files with the UVM library linked.
2. To run the **synchronous reset** test:
   ```bash
   # Add the macro and specify the test name
   +define+SYNC_RESET_TEST +UVM_TESTNAME=synchronous_reset_test
   ```
3. To run the **asynchronous reset** test:
   ```bash
   +UVM_TESTNAME=asynchronous_test
   ```
4. Check the simulator transcript for UVM pass/fail messages (e.g., `PASS: Output reset correctly on the clock edge.`).

---

## Lab 2: Synthesizable FSM Button Debouncer

### Assignment Overview

This lab implements a synthesizable synchronous FSM to filter noisy mechanical button input. The design replaces a behavioral model with a gate-level-compatible RTL implementation, then synthesizes it using OpenLane 2 targeting the sky130 PDK.

### Design Specifications

- **Clock Period:** 10 ns
- **Debounce Time:** 50 ns (5 clock cycles) — the button must remain stable low for this duration to register a valid press
- **Output:** A single clean pulse, one clock cycle wide, per valid press

### FSM States

| State | Encoding | Behavior |
|---|---|---|
| `IDLE` | `2'b00` | Waits for button to go low |
| `CHECK` | `2'b01` | Times the debounce period; resets to IDLE if button goes high before counter completes |
| `PULSE` | `2'b10` | Outputs `clean_pulse = 1` for one cycle, then returns to IDLE |

### File Structure

```
lab_2/
├── config.json        # OpenLane synthesis configuration (CLOCK_PERIOD = 10.0)
└── src/
    ├── debouncer.v         # Synthesizable FSM solution
    ├── debouncer_tb.v      # Behavioral reference model
    └── verify_debouncer.v  # Comparison testbench
```

### How to Run

**RTL Simulation (Icarus Verilog):**

```bash
# Run from lab_2/src/
cd lab_2/src

# Compile
iverilog -o debouncer_sim verify_debouncer.v debouncer.v debouncer_tb.v

# Run
vvp debouncer_sim

# View waveforms
gtkwave debouncer_waves.vcd
```

The testbench runs 5 test cases: clean press, short noise, almost-valid noise, reset during CHECK, and reset during PULSE. The output signals `clean_pulse_tb` and `clean_pulse_synth` must be identical.

**Synthesis (OpenLane):**

```bash
# Run from lab_2/
openlane config.json
```

---

## Lab 3: ASIC Flow — Power-Optimized Matrix-Vector Multiplier

### Assignment Overview

This lab walks through the complete RTL-to-GDSII ASIC flow using OpenLane 2. The design is a parameterized matrix-vector multiplier. The task is to optimize the baseline design for lower dynamic power consumption, then run the full Place-and-Route (PnR) flow and verify the final netlist using Gate-Level Simulation (GLS).

### ASIC Flow Stages

1. **Synthesis** (Yosys) — RTL to gate-level netlist
2. **Floorplanning & Placement** (OpenROAD) — die sizing, I/O pin placement, cell placement
3. **Clock Tree Synthesis (CTS)** — balanced clock distribution network
4. **Routing** (OpenROAD) — metal wire routing between cells
5. **Signoff** — DRC, LVS, and STA checks; final GDSII output

### Design Specifications

- **Module:** Parameterized matrix-vector multiplier (`N=3`, `WIDTH=8` by default)
- **Optimization Target:** Reduce dynamic (switching) power using techniques such as clock gating or operand isolation
- **Clock Period:** 25 ns (fixed)
- **PDK:** SkyWater sky130

### File Structure

```
Lab_3/
├── config_baseline.json                     # OpenLane config for baseline
├── config_opt.json                          # OpenLane config for optimized design
├── simulate_gls.sh                          # Gate-level simulation script
├── Analysis.md                              # PPA analysis and answers
├── MetricsComparison.docx                   # Metrics comparison document
└── src/
    ├── matrix_vector_multiplier.v           # Power-optimized solution
    ├── matrix_vector_multiplier_baseline.v  # Unoptimized baseline
    ├── matrix_vector_multiplier_opt_tb.v    # RTL comparison testbench
    └── matrix_vector_multiplier_synth_tb.v  # GLS testbench
```

### Key Metrics (from `runs/<tag>/final/metrics.csv`)

| Metric | Description |
|---|---|
| `power_total` | Total power estimate (dynamic + static), in mW |
| `timing_setup_ws` | Worst setup slack in ns (positive = timing met) |
| `design_die_area` | Die boundary area in µm² |

### How to Run

**Synthesis — Baseline:**

```bash
# Run from Lab_3/
openlane config_baseline.json --run-tag baseline_N3_W8
```

**Synthesis — Optimized:**

```bash
openlane config_opt.json --run-tag opt_N3_W8
```

**RTL Simulation:**

```bash
# Run from Lab_3/src/
cd Lab_3/src

iverilog -o sim_opt_vs_baseline.vvp \
  matrix_vector_multiplier_opt_tb.v \
  matrix_vector_multiplier_baseline.v \
  matrix_vector_multiplier.v

vvp sim_opt_vs_baseline.vvp
gtkwave opt_vs_baseline_waves.vcd
```

**Gate-Level Simulation:**

```bash
# Run from Lab_3/
chmod +x simulate_gls.sh

# Fix Windows line endings if needed
sed -i 's/\r$//' simulate_gls.sh

./simulate_gls.sh
```

The GLS script compiles the final signoff netlist with the sky130 PDK cell models using `-DFUNCTIONAL -DUNIT_DELAY=#1` flags to avoid X-propagation issues from timing-annotated cell models.

---

## Lab 4: Datapath Optimization — Streaming Pipelined Dot Product

### Assignment Overview

This lab analyzes the trade-offs between sequential and pipelined hardware architectures by designing a streaming dot product accelerator. The baseline uses a single time-multiplexed MAC unit over N cycles. The task is to implement a 2-stage pipelined version that accepts one scalar input pair per cycle, increasing clock frequency and hardware utilization.

**Dot Product:**

```
Y = sum(A[i] * B[i]) for i = 0 to N-1
```

### Sequential Baseline (`dot_product.v`)

- Processes one element per cycle using a single Multiply-Accumulate (MAC) unit
- Handshake interface: `valid/ready` protocol
- `ready` goes low immediately after accepting data (core is busy for N cycles)
- Latency: N cycles per result

### Streaming Pipeline (`dot_product_stream.v`)

- **Stage 1:** Multiply scalar inputs `A[i] * B[i]`, store result in a pipeline register
- **Stage 2:** Add registered product to accumulator
- **Latency:** N + 2 cycles for first result (2-stage pipeline depth)
- **Throughput:** One new result every N cycles during continuous streaming
- **Self-draining:** If `input_valid` drops low, the pipeline continues processing in-flight data until the accumulator result is written out

### File Structure

```
Lab4/
├── configs/
│   └── config_stream.json         # OpenLane config for pipelined design
├── src/
│   ├── dot_product_stream.v       # Pipelined streaming implementation
│   └── dot_product_stream_tb.v    # Streaming testbench (scalar interface)
└── waves/
    ├── Pipeline Testbench Simulation part 1.png
    ├── Pipeline Testbench Simulation part 2.png
    ├── Post Synthesis Pipeline Testbench Simulation part 1.png
    └── Post Synthesis Pipeline Testbench Simulation part 2.png
```

### Testbench Requirements

The streaming testbench must verify four scenarios, matching the baseline results exactly:

1. **Identity** — input vector of all 1s
2. **Weighted Sum** — non-trivial input values
3. **Zero Multiplication** — one vector is all zeros
4. **Saturation** — maximum-value inputs to check for overflow

It must also verify **self-draining behavior**: assert `input_valid` for exactly N cycles, then de-assert it and confirm that `output_valid` fires 2 cycles later.

### How to Run

**RTL Simulation:**

```bash
# Run from Lab4/src/
cd Lab4/src

iverilog -o dot_product_stream_sim.vvp dot_product_stream_tb.v dot_product_stream.v
vvp dot_product_stream_sim.vvp
gtkwave <waveform_file>.vcd
```

**Synthesis:**

```bash
# Run from Lab4/
openlane configs/config_stream.json --design-dir . --run-tag stream_run
```

Results are written to `runs/stream_run/reports/metrics.csv`.

**GLS Verification:**

Compile the final signoff netlist from `runs/stream_run/final/nl/dot_product_stream.nl.v` together with the sky130 PDK cell models:

```bash
iverilog -o gls_sim.vvp -g2012 \
  -DFUNCTIONAL -DUNIT_DELAY="#1" \
  src/dot_product_stream_tb.v \
  runs/stream_run/final/nl/dot_product_stream.nl.v \
  $PDK_ROOT/sky130A/libs.ref/sky130_fd_sc_hd/verilog/primitives.v \
  $PDK_ROOT/sky130A/libs.ref/sky130_fd_sc_hd/verilog/sky130_fd_sc_hd.v

vvp gls_sim.vvp
```

---

## Tools & Dependencies

| Tool | Purpose |
|---|---|
| [OpenLane 2](https://github.com/The-OpenROAD-Project/OpenLane2) | ASIC synthesis and PnR flow |
| [Yosys](https://github.com/YosysHQ/yosys) | RTL synthesis (used internally by OpenLane) |
| [OpenROAD](https://github.com/The-OpenROAD-Project/OpenROAD) | Placement, CTS, routing (used internally by OpenLane) |
| [Icarus Verilog](http://iverilog.icarus.com/) | RTL and GLS simulation |
| [GTKWave](http://gtkwave.sourceforge.net/) | VCD waveform viewer |
| [SkyWater sky130 PDK](https://github.com/google/skywater-pdk) | 130nm standard cell library |

---

## Notes

- All synthesis configurations target the SkyWater sky130 PDK.
- GLS requires the PDK Verilog cell models (`sky130_fd_sc_hd.v` and `primitives.v`). Their paths are recorded in each run's configuration snapshot at `runs/<tag>/09-checker-netlistassignstatements/config.json` under the `CELL_VERILOG_MODELS` key.
- If OpenLane reports an I/O placement error (`PPL-0024`) for large designs, decrease `FP_CORE_UTIL` in the config to force a larger die area.

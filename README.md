# Clock Gating Techniques in Verilog

A hands-on comparison of three latch-based clock gating architectures in Verilog, simulated with **Verilator** and visualized in **GTKWave**.

Each module drives a 4-bit counter (`count[3:0]`) using `gated_clk` under the exact same enable stimulus—including a short enable glitch near the rising edge of `clk`—to demonstrate why **positive-latch gating is unsafe** and why **negative-latch / ICG-based gating** is used in ASIC designs.

---

## Repository Structure

```text
clock_gating_technique/
├── .gitignore
├── README.md
├── pos_latch_gating/          # Positive-latch clock gating (unsafe, demonstrates glitches)
│   ├── pos_latch_gating.v
│   ├── pos_latch_gating_tb.v
│   ├── run.sh
│   └── waveform.png
├── neg_latch_gating/          # Negative-latch clock gating (glitch-free)
│   ├── neg_latch_gating.v
│   ├── neg_latch_gating_tb.v
│   ├── run.sh
│   └── waveform.png
└── icg_cell_model/            # Behavioral Integrated Clock Gating (ICG) cell model
    ├── icg_cell_model.v
    ├── icg_cell_model_tb.v
    ├── run.sh
    └── waveform.png
```

---

## Architecture Comparison

| Design | Latch Transparency | Extra Output | Final `count` (at 150 ps) | Glitch Behavior | ASIC Safe |
| :--- | :--- | :--- | :---: | :--- | :---: |
| [`pos_latch_gating`](./pos_latch_gating) | High (`clk == 1`) | — | `9` (4 spurious) | Spurious truncated pulse at `57–60 ps` and delta-cycle glitches at `55`, `65`, `125 ps` | No |
| [`neg_latch_gating`](./neg_latch_gating) | Low (`clk == 0`) | — | `5` (expected) | Filters out `57–60 ps` glitch; clean full-width clock pulses | Yes |
| [`icg_cell_model`](./icg_cell_model) | Low (`clk == 0`) | `en_latch_out` | `5` (expected) | Filters out `57–60 ps` glitch; exposes internal latch state | Yes |

### Shared Testbench Stimulus

All three testbenches apply the same clock (`#5 clk = ~clk`, 10 ps period) and stimulus (`1 ps` timescale):

| Time (ps) | Event | Purpose |
| :---: | :--- | :--- |
| `0` | `rst = 1`, `en = 0` | Reset counter to `0` |
| `12` | `rst = 0` | Release reset |
| `22` | `en = 1` | Enable asserted while `clk` is low |
| `52` | `en = 0` | Enable deasserted while `clk` is low |
| `57–60` | `en = 1` → `0` | Short glitch pulse while `clk` is high (`55–60 ps`) |
| `100` | `en = 1` | Enable asserted at falling edge of `clk` |
| `120` | `en = 0` | Enable deasserted at falling edge of `clk` |
| `150` | `$finish` | End simulation |

With clean clock gating, `clk` rises while enabled at **25, 35, 45, 105, and 115 ps** — producing **5** counter increments.

---

## Module Details & Waveforms

### 1. Positive-Latch Clock Gating (`pos_latch_gating/`)

Because the latch is transparent when `clk` is high (`if (clk) en_latch <= en;`), changes to `en` during the high phase pass straight through to `gated_clk = clk & en_latch`.

- **Ports:** `clk`, `en`, `rst` (inputs); `count[3:0]`, `gated_clk` (outputs)
- **Observed issues:**
  - At **`55 ps`**, **`65 ps`**, and **`125 ps`**, `clk` rises while `en_latch` is still `1` from the previous high phase, creating a zero-time delta-cycle glitch on `gated_clk` that falsely increments `count` (visible in the counter jumping even though no full pulse appears in the VCD).
  - At **`57–60 ps`**, the short `en` pulse occurs while `clk` is high, immediately passing through `en_latch` to produce a truncated `gated_clk` pulse and another spurious increment.
  - Final count reaches **`9`** instead of **`5`**.

![Positive-latch clock gating waveform](./pos_latch_gating/waveform.png)

---

### 2. Negative-Latch Clock Gating (`neg_latch_gating/`)

The latch is transparent only while `clk` is low (`if (!clk) en_latch <= en;`) and holds its value throughout the entire high phase of `clk`.

- **Ports:** `clk`, `en`, `rst` (inputs); `count[3:0]`, `gated_clk` (outputs)
- **Observed behavior:**
  - Enable changes at `22 ps`, `52 ps`, `100 ps`, and `120 ps` are safely captured before the next rising edge of `clk`.
  - The short enable glitch at **`57–60 ps`** happens while `clk` is high, so the latch stays closed and `gated_clk` remains flat.
  - Clean clock pulses occur at `25, 35, 45, 105, 115 ps`, incrementing `count` from `0` to **`5`**.

![Negative-latch clock gating waveform](./neg_latch_gating/waveform.png)

---

### 3. Behavioral ICG Cell Model (`icg_cell_model/`)

Models an Integrated Clock Gating (ICG) cell using the same safe negative-level-sensitive latch structure, while exposing `en_latch_out` so the latched enable signal can be observed directly at the module boundary.

- **Ports:** `clk`, `en`, `rst` (inputs); `count[3:0]`, `gated_clk`, `en_latch_out` (outputs)
- **Observed behavior:**
  - Identical glitch-free operation to `neg_latch_gating` (`count` reaches **`5`** cleanly).
  - `en_latch_out` mirrors the internal `en_latch` state for waveform verification.

![ICG cell model waveform](./icg_cell_model/waveform.png)

---

## Prerequisites

- [Verilator](https://verilator.org/) (with `--binary` and `--timing` support, plus a C++20 compiler and `make`)
- [GTKWave](https://gtkwave.sourceforge.net/) (for viewing generated `.vcd` waveforms)

## How to Run

Each directory contains a `run.sh` script that compiles with Verilator, runs the simulation to generate a `.vcd` dump inside `obj_dir/`, and opens it in GTKWave:

```bash
# Positive-latch gating (unsafe)
cd pos_latch_gating && ./run.sh

# Negative-latch gating (glitch-free)
cd neg_latch_gating && ./run.sh

# Behavioral ICG cell model
cd icg_cell_model && ./run.sh
```

> **Note:** Generated `obj_dir/` directories and `.vcd` files are excluded from Git via `.gitignore` and recreated whenever `./run.sh` is executed.
>
> **Simulation portability note:** The testbenches declare `reg clk;` without an explicit initial value (Verilator initializes it to `0` by default). If running in 4-state simulators such as Icarus Verilog, initialize it explicitly (`reg clk = 0;`).

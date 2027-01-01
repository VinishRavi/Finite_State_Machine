# 4-Bit Sequence Detectors

[![Simulation CI](https://github.com/VinishRavi/Finite_State_Machine/actions/workflows/sim.yml/badge.svg?branch=vinishravi-sequence-detector-1011)](https://github.com/VinishRavi/Finite_State_Machine/actions/workflows/sim.yml)

Two Verilog FSM implementations detect configurable, overlapping 4-bit
patterns. Both default to `1011` and use a synchronous active-low reset.

## Interface

| Port | Direction | Description |
| --- | --- | --- |
| `clk` | input | Rising-edge clock |
| `rst` | input | Synchronous active-low reset; sampled on `posedge clk` |
| `in_bit` | input | Serial input bit |
| `detected` | output | Match indication; timing depends on the selected FSM type |

## Configurable pattern

Both modules expose `parameter [3:0] PATTERN = 4'b1011`. `PATTERN[3]` is the
first serial bit and `PATTERN[0]` is the last. For example:

```verilog
fsm_seq_detector #(.PATTERN(4'b1101)) detector (...);
fsm_seq_detector_mealy #(.PATTERN(4'b1101)) detector (...);
```

The transition logic retains the longest suffix that is also a prefix of the
configured pattern, so both versions support overlaps. For `1011`, the stream
`1011011` produces two detections.

## Moore and Mealy comparison

| Property | Moore (`fsm_seq_detector`) | Mealy (`fsm_seq_detector_mealy`) |
| --- | --- | --- |
| States | 5 (`S0`–`S4`) | 4 (`S0`–`S3`) |
| Output | Current state is `S4` | State is `S3` and `in_bit` is the final pattern bit |
| Timing | One-cycle `S4` pulse after the final bit is sampled | Combinational result in the final-bit cycle; 0 additional cycles |
| Glitch sensitivity | State-only output is stable against input changes between clock edges | Depends directly on `in_bit`; input changes can cause glitches |

The Moore pulse is asserted immediately after the rising edge that samples the
final bit, and remains high for one full cycle. This is often described as the
one-cycle Moore output state; it does not wait an additional full clock edge.
The Mealy result can be observed before that edge, trading an output state for
combinational sensitivity. Use the Moore output where a glitch-free indication
is required; register or otherwise condition the Mealy output at its interface
if the receiving logic requires a synchronous signal.

Both implementations use binary state encodings: the Moore FSM has five states
in three flip-flops, and the Mealy FSM has four states in two flip-flops. A
one-hot Moore encoding would use five flip-flops (one per state) and may reduce
decode depth or improve timing at the cost of more registers. The RTL uses
explicit binary encodings; synthesis tools may offer their own FSM recoding.

## State table

For the default `PATTERN=1011`, the Moore states are encoded as `S0=000` through
`S4=100`:

| State | Meaning / output | `in_bit=0` | `in_bit=1` |
| --- | --- | --- | --- |
| `S0` (`000`) | no prefix / `detected=0` | `S0` | `S1` |
| `S1` (`001`) | prefix `1` / `detected=0` | `S2` | `S1` |
| `S2` (`010`) | prefix `10` / `detected=0` | `S0` | `S3` |
| `S3` (`011`) | prefix `101` / `detected=0` | `S2` | `S4` |
| `S4` (`100`) | match `1011` / `detected=1` | `S2` | `S1` |

`S4` retains the matched suffix `1`: on the next `0` it continues as `10`
(`S2`), and on the next `1` it continues as `1` (`S1`).

The default Mealy implementation uses `M0=00` through `M3=11`; its output is
asserted on the `M3` transition with input `1`:

| Current state | Matched prefix | `in_bit=0` | `in_bit=1` |
| --- | --- | --- | --- |
| `M0` (`00`) | none | `M0`, `detected=0` | `M1`, `detected=0` |
| `M1` (`01`) | `1` | `M2`, `detected=0` | `M1`, `detected=0` |
| `M2` (`10`) | `10` | `M0`, `detected=0` | `M3`, `detected=0` |
| `M3` (`11`) | `101` | `M2`, `detected=0` | `M1`, `detected=1` |

## Reset and illegal-state recovery

`rst` is synchronous and active-low in both modules. The `default` branch in
each next-state `case` recovers to `S0`; in the binary Moore encoding, illegal
codes `3'b101`, `3'b110`, and `3'b111` recover on the next rising edge.

## Quick start (about one minute)

For the default-pattern simulation, install Git, GNU Make, and Icarus Verilog
(`iverilog` and `vvp`). On Ubuntu or Debian:

```sh
sudo apt-get update
sudo apt-get install -y git make iverilog
```

Clone the repository and run both self-checking simulations:

```sh
git clone https://github.com/VinishRavi/Finite_State_Machine.git
cd Finite_State_Machine
make sim
```

Optional tools for the other Make targets: install Verilator for `make lint`,
Yosys for `make area`, and GTKWave for `make wave` (which also runs `make sim`).
For all tools on Ubuntu or Debian, install `verilator yosys gtkwave` as well.

## Verification

Each parameterized self-checking testbench checks a single match with leading
noise, a near-match, an overlapping/repeated match, and reset during a partial
prefix. Both were simulated with all 16 possible 4-bit `PATTERN` values. The
testbenches also feed 128 deterministic pseudo-random bits through a sliding
history reference model. The Moore testbench prints visit counts for `S0`–`S4`
and transition counts for input `0` and `1` from each state, and fails if any
coverage bin is empty. The Mealy testbench checks outputs against the same
history-based reference model but does not collect state or transition
coverage. The Moore testbench writes the GTKWave-compatible trace
`docs/fsm_seq_detector.vcd`; `docs/waveform.svg` is rendered from that trace.

Additional project commands:

```sh
make lint  # Verilator --lint-only -Wall on both RTL modules
make area  # Yosys LUT4 estimates for Moore and Mealy
make wave  # Run simulation, then open the VCD in GTKWave
make clean # Remove compiled build outputs
```

The testbenches are parameterized too. To run both with `PATTERN=4'b1101`
(decimal 13):

```sh
iverilog -g2005 -Ptb_fsm_seq_detector.PATTERN=13 -o sim/moore_1101 src/fsm_seq_detector.v sim/tb_fsm_seq_detector.v
vvp sim/moore_1101
iverilog -g2005 -Ptb_fsm_seq_detector_mealy.PATTERN=13 -o sim/mealy_1101 src/fsm_seq_detector_mealy.v sim/tb_fsm_seq_detector_mealy.v
vvp sim/mealy_1101
```

Each testbench prints `PASS` on success and terminates with an error on mismatch.
The GitHub Actions workflow runs the simulations and Verilator lint on every
push and pull request. `make lint` passes Verilator `--lint-only -Wall` on both
RTL modules with no warnings, including no inferred-latch warnings. The
simulation trace can also be opened directly with
`gtkwave docs/fsm_seq_detector.vcd`.

Yosys 0.52 estimates for the default `PATTERN=1011`, using generic 4-input
LUTs:

| Implementation | Flip-flops | LUT4s |
| --- | ---: | ---: |
| Moore (binary, 5 states) | 3 | 5 |
| Mealy (binary, 4 states) | 2 | 3 |

Run `make area` to regenerate the reports. These are comparative synthesis
estimates, not device-specific timing or placement results.

## Reports

See the [verification report](reports/verification-summary.md) for the CI
simulation and coverage results, lint status, and synthesis estimate.

## Research materials

See [research materials](research/README.md) for annotated FSM, synthesis,
simulation, waveform, and lint references.

`sim/fsm_seq_detector_sva.sv` contains concurrent assertions that check the
Moore output/state relationship and that synchronous reset clears the detector.
Icarus Verilog 12 does not support concurrent `assert property` syntax, so the
regular Icarus testbench runs equivalent procedural checks. To enable the
concurrent checker, compile the Moore testbench and this file with a
SystemVerilog simulator that supports SVA and define `ENABLE_CONCURRENT_SVA`.

## Visuals

### UI design concept

The dashboard mockup illustrates pattern setup, Moore/Mealy selection,
overlapping match visualization, live FSM state monitoring, and Reports and
Research navigation entries. The report and research details are in
[reports/verification-summary.md](reports/verification-summary.md) and
[research/README.md](research/README.md). This is a static design preview; the
repository contains RTL and simulation tools, not a GUI application.

![Sequence Detector Lab UI design concept](docs/ui_design.svg)

### State diagram

The Moore state diagram shows prefix tracking and overlap-preserving
transitions:

![1011 Moore FSM state diagram](docs/state_diagram.svg)

The Mealy diagram labels each transition as `input / output`; the highlighted
edge is the detection transition:

![1011 Mealy FSM state diagram](docs/mealy_state_diagram.svg)

The timing view compares combinational Mealy matches with the Moore pulse
after the matching bit is sampled:

![Moore and Mealy detection timing](docs/moore_mealy_timing.svg)

The waveform shows two detections for the overlapping input stream `10110110`:

![Simulation waveform for the overlapping test stream](docs/waveform.svg)

## Project structure

```text
.
├── .github/
│   └── workflows/
│       └── sim.yml                 # Simulation and lint CI
├── .gitignore
├── Makefile                        # sim, lint, area, wave, and clean targets
├── reports/
│   └── verification-summary.md     # Simulation, coverage, lint, and area report
├── research/
│   └── README.md                   # Annotated external references
├── src/
│   ├── fsm_seq_detector.v           # Configurable 5-state Moore FSM
│   └── fsm_seq_detector_mealy.v     # Configurable 4-state Mealy FSM
├── sim/
│   ├── tb_fsm_seq_detector.v        # Moore self-checking testbench
│   ├── tb_fsm_seq_detector_mealy.v  # Mealy self-checking testbench
│   └── fsm_seq_detector_sva.sv      # Optional concurrent SVA checker
├── synth/
│   ├── moore.ys                    # Moore LUT4 area report
│   └── mealy.ys                    # Mealy LUT4 area report
├── docs/
│   ├── mealy_state_diagram.svg     # Four-state Mealy FSM diagram
│   ├── moore_mealy_timing.svg      # Output timing comparison
│   ├── state_diagram.svg           # FSM state diagram
│   ├── waveform.svg                # Rendered simulation trace
│   ├── ui_design.svg               # Static dashboard UI concept
│   └── fsm_seq_detector.vcd        # GTKWave-compatible simulation dump
└── README.md
```

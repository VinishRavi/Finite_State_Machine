# Sequence Detector Verification Report

**Design:** overlapping 4-bit sequence detector, default pattern `1011`

**CI run:** [Simulation CI #53095692174](https://github.com/VinishRavi/Finite_State_Machine/actions/runs/53095692174)
**Result:** simulation, Verilator lint, Yosys LUT4 estimation, and cleanup passed

## Simulation

Both Moore and Mealy self-checking testbenches passed in CI. Each testbench
checks directed cases and 128 deterministic pseudo-random input bits against a
sliding-history reference model. The Moore testbench also confirmed coverage
of all five states and both input transitions from each state:

| Moore state | Visits | Input `0` transitions | Input `1` transitions |
| --- | ---: | ---: | ---: |
| `S0` | 45 | 17 | 28 |
| `S1` | 62 | 35 | 27 |
| `S2` | 41 | 15 | 26 |
| `S3` | 23 | 6 | 17 |
| `S4` | 15 | 5 | 10 |

A local parameter sweep also passed both testbenches for all 16 possible
4-bit patterns. The Mealy testbench checks match outputs against its reference
model but does not collect state or transition coverage; the coverage counts
above apply only to the Moore FSM.

## Lint

Both RTL modules passed Verilator `--lint-only -Wall` with no warnings.

## Synthesis estimate

Yosys 0.52 mapped the default-pattern designs to generic 4-input LUTs:

| Implementation | State encoding | Flip-flops | LUT4s |
| --- | --- | ---: | ---: |
| Moore | Binary, 5 states | 3 | 5 |
| Mealy | Binary, 4 states | 2 | 3 |

These are comparative generic estimates, not device-specific timing or
placement results. Reproduce the complete checks from the repository root:
`make sim`, `make lint`, and `make area`.

## Assertions

The optional concurrent SVA checker is in `sim/fsm_seq_detector_sva.sv`.
Concurrent SVA was not run in this CI workflow; Icarus Verilog does not support
the `assert property` syntax. The regular Moore testbench runs procedural
checks for the output/state relationship and synchronous reset behavior.

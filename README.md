# 1011 Sequence Detector

A Verilog Mealy finite-state machine that detects the serial bit pattern `1011`.
The output is asserted for the cycle in which the final `1` is presented, and
overlapping occurrences are supported.

## Interface

| Port | Direction | Description |
| --- | --- | --- |
| `clk` | input | Rising-edge clock |
| `reset_n` | input | Synchronous, active-low reset; clears the matched prefix |
| `data_in` | input | Serial input bit |
| `detected` | output | Mealy pulse while the current input completes `1011` |

## State diagram description

The four states record the longest suffix of the input seen so far that is also
a prefix of `1011`:

- `IDLE`: no prefix matched. `0` stays in `IDLE`; `1` goes to `SEEN_1`.
- `SEEN_1`: prefix `1` matched. `0` goes to `SEEN_10`; `1` stays in `SEEN_1`.
- `SEEN_10`: prefix `10` matched. `0` goes to `IDLE`; `1` goes to `SEEN_101`.
- `SEEN_101`: prefix `101` matched. `0` goes to `SEEN_10`; `1` asserts
  `detected` and goes to `SEEN_1`.

The transition from `SEEN_101` to `SEEN_1` after a detection retains the final
`1` as the start of a possible overlapping match. Reset is sampled only on a
rising clock edge.

## Simulation

With Icarus Verilog installed, compile and run from the project directory:

```sh
iverilog -g2005 -o detector_test sequence_detector_1011.v tb_sequence_detector_1011.v
vvp detector_test
```

The testbench checks the expected Mealy output for directed single-match,
overlap, false-start, trailing-bit, and mid-prefix-reset scenarios. It prints a
`PASS` message when all checks succeed and terminates with an error on a mismatch.

## Project structure

```text
.
├── sequence_detector_1011.v       # Synthesizable detector
├── tb_sequence_detector_1011.v    # Self-checking testbench
└── README.md                      # Interface, FSM behavior, and simulation guide
```

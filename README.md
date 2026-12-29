# 1011 Sequence Detector

A five-state, overlapping **Moore** FSM implemented in Verilog. It asserts
`detected` for one full clock cycle after the serial pattern `1011` completes.

## Interface

| Port | Direction | Description |
| --- | --- | --- |
| `clk` | input | Rising-edge clock |
| `rst` | input | Synchronous active-low reset; sampled on `posedge clk` |
| `in_bit` | input | Serial input bit |
| `detected` | output | Moore output; high for one cycle after a completed `1011` |

## State encoding and transitions

The states represent prefixes of `1011`; `S4` is the one-cycle detection state.
The encodings are `S0=000`, `S1=001`, `S2=010`, `S3=011`, and `S4=100`.

| Current state | Meaning / output | `in_bit=0` | `in_bit=1` |
| --- | --- | --- | --- |
| `S0` (`000`) | no prefix / `detected=0` | `S0` | `S1` |
| `S1` (`001`) | prefix `1` / `detected=0` | `S2` | `S1` |
| `S2` (`010`) | prefix `10` / `detected=0` | `S0` | `S3` |
| `S3` (`011`) | prefix `101` / `detected=0` | `S2` | `S4` |
| `S4` (`100`) | match `1011` / `detected=1` | `S2` | `S1` |

The detection state retains the matched suffix `1`: with a following `0` the
machine proceeds to `S2` (`10`), and with a following `1` it proceeds to `S1`
(`1`). Thus `1011011` produces two detections. `detected` depends only on the
current state and is high for exactly one full cycle after the final input bit
is sampled.

![1011 Moore FSM state diagram](docs/state_diagram.svg)

## Verification

The self-checking testbench covers a single match with leading noise, the
overlapping stream `10110110`, false starts, and reset during the partial prefix
`101`. It checks the Moore output after each rising edge and writes a VCD trace
to `docs/fsm_seq_detector.vcd`.

With Icarus Verilog installed, run from the repository root:

```sh
iverilog -g2005 -o sim/detector_test src/fsm_seq_detector.v sim/tb_fsm_seq_detector.v
vvp sim/detector_test
```

The testbench prints `PASS` if every expected Moore output matches; a mismatch
terminates the simulation with an error. Open the recorded trace with GTKWave:

```sh
gtkwave docs/fsm_seq_detector.vcd
```

![Simulation waveform for the overlapping test stream](docs/waveform.svg)

## Project structure

```text
.
├── src/
│   └── fsm_seq_detector.v           # Synthesizable 1011 Moore FSM
├── sim/
│   └── tb_fsm_seq_detector.v       # Directed self-checking testbench
├── docs/
│   ├── state_diagram.svg           # FSM state diagram
│   ├── waveform.svg                # Rendered simulation trace
│   └── fsm_seq_detector.vcd        # GTKWave-compatible simulation dump
└── README.md
```

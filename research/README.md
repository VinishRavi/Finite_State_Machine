# Research Materials

This collection links the design to primary tool documentation and a small
number of introductory references. The links are for further study; the
project's behavior and measured results come from its RTL, testbenches, and CI
reports.

## FSM design background

- [Moore machine](https://en.wikipedia.org/wiki/Moore_machine) — introductory
  reference for machines whose outputs are associated with states. Compare
  this model with `src/fsm_seq_detector.v` and the Moore state diagram in
  `docs/state_diagram.svg`.
- [Mealy machine](https://en.wikipedia.org/wiki/Mealy_machine) — introductory
  reference for machines whose outputs depend on state and input. Compare it
  with `src/fsm_seq_detector_mealy.v` and the comparison in `README.md`.

These encyclopedia pages are conceptual starting points, not normative
Verilog specifications.

## Toolchain references

- [Yosys FSM handling](https://yosyshq.readthedocs.io/projects/yosys/en/latest/using_yosys/synthesis/fsm.html)
  — reference for Yosys finite-state-machine synthesis passes and state
  handling.
- [Yosys ABC toolbox](https://yosyshq.readthedocs.io/projects/yosys/en/latest/using_yosys/synthesis/abc.html)
  — background for logic optimization and mapping used by the LUT4 area
  scripts in `synth/`.
- [Icarus Verilog: Getting Started](https://steveicarus.github.io/iverilog/usage/getting_started.html)
  — compiler/runtime workflow (`iverilog` followed by `vvp`) used by `make sim`.
- [Icarus Verilog: Viewing Waveforms](https://steveicarus.github.io/iverilog/usage/waveform_viewer.html)
  — generating VCD traces and viewing them with GTKWave; this project writes
  `docs/fsm_seq_detector.vcd`.
- [Verilator command-line reference](https://verilator.org/guide/latest/exe_verilator.html)
  and [warning reference](https://verilator.org/guide/latest/warnings.html)
  — references for the `--lint-only -Wall` check in `make lint`.

The Yosys online manual is rolling documentation. CI area results in
`reports/verification-summary.md` were generated with Yosys 0.52 and the
repository's checked-in synthesis scripts.

## Project references

- [Design and simulation overview](../README.md)
- [Verification and synthesis report](../reports/verification-summary.md)
- [Moore and Mealy testbenches](../sim/)
- [Synthesis scripts](../synth/)
- [State diagram, waveform, and UI concept](../docs/)

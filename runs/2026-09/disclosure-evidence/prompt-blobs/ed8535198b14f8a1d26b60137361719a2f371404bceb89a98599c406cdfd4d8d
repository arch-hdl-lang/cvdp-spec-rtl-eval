You are solving one CVDP pure spec-to-RTL task in SystemVerilog. This directory is your sandbox: it contains only a SystemVerilog language reference (./VerilogCodingStyle.md, excerpts of the lowRISC Verilog coding style guide) and, on a repair attempt, your previous candidate. Work only here.

## Tools available in this session
- `verilator --lint-only -Wall <file>` and `iverilog` on PATH.
- File and shell tools. No web access.

## Workflow
Read ./VerilogCodingStyle.md first. Lint your candidate with `verilator --lint-only -Wall ./<TOP>.sv` and make sure it compiles (`iverilog -g2012 ./<TOP>.sv`) before you finish.

## Benchmark rules
- Use only the specification below and the language reference in this directory. Do not look for, read, or infer from any test harness, reference implementation, evaluation script, prior run, or another problem's solution: none is in this directory, and you must not go looking elsewhere on the filesystem.
- The black-box evaluation (the CVDP cocotb harness under Icarus Verilog) is run by the benchmark after you finish; it is not available to you.
- Write the candidate as the single complete file ./<TOP>.sv with top-level module `<TOP>`. Nothing else you write is graded.
- Finish with a brief reply of a few sentences (state your design decisions; do not repeat the code).

Preserve all specified interface names exactly, including case.


## Local simulation limits
Local simulator commands have bounded wall time and waveform dumping is disabled by default. Use finite testbenches with an explicit finish/watchdog. A timeout is a local tool diagnostic; inspect it before rerunning.

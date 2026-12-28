You are solving one CVDP pure spec-to-RTL task in ARCH HDL. This directory is your sandbox: it contains only the ARCH language documentation (./arch-programming/) and, on a repair attempt, your previous candidate. Work only here.

## Tools available in this session
- The pinned ARCH 0.72.2 compiler as `arch` on PATH (`arch check`, `arch build`), plus `verilator --lint-only -Wall` and `iverilog` on PATH.
- File and shell tools. There is no MCP server in this session and no web access.
- Do not use `arch advise`, learning-store commands, graph/index/context/impact tools, or cross-problem retrieval. These runtime assistance features are excluded in this lane, even if the generic skill documentation mentions them. Use only static language documentation, compiler checks/builds, and lint.

## Workflow (the arch-programming skill, CLI form)
Follow ./arch-programming/SKILL.md using the local CLI: read ./arch-programming/references/Arch_AI_Reference_Card.md first; for anything the card does not cover, read the relevant section of ./arch-programming/references/ARCH_HDL_Specification.md. Type-check with `arch check <file>`; build with `arch build --o <TOP>.sv <file>` and lint the result with `verilator --lint-only -Wall <TOP>.sv`. Where the task text below mentions MCP/skill guidance, use this documentation and the CLI instead.

## Benchmark rules
- Use only the specification below and the ARCH documentation in ./arch-programming/. Do not look for, read, or infer from any test harness, reference implementation, evaluation script, prior run, or another problem's solution: none is in this directory, and you must not go looking elsewhere on the filesystem.
- The black-box evaluation (`arch check`, `arch build`, then the CVDP cocotb harness under Icarus Verilog) is run by the benchmark after you finish; it is not available to you. Make sure `arch build` succeeds on your final candidate before you finish.
- Write the candidate as the single complete file ./<TOP>.arch with top-level ARCH construct `<TOP>` that emits the required SystemVerilog module. Nothing else you write is graded.
- Finish with a brief reply of a few sentences (state your design decisions; do not repeat the code).

## ARCH construct selection
- When the specification requires an FSM design, prefer ARCH's first-class `fsm` construct. A manually encoded state register inside `module` is an alternative implementation, not use of the `fsm` construct. If you choose that alternative, explicitly identify the required behavior or timing that `fsm` cannot express, or the specific compiler limitation that prevents its use; cite relevant documentation or an observed diagnostic. Icarus rejection of generated SVA alone is not a reason to avoid `fsm`; use the compatibility build described below.
- For combinational logic or an enable/hold datapath with no distinct control states, use `module`. Preserve the required interface and cycle timing when choosing constructs.
- Use first-class `fifo`, `ram`, `arbiter`, and `pipeline` constructs when their semantics match the specification.
- For parameterized packed-vector arithmetic, favor direct packed slice assignments, helper functions, or straightforward runtime loops over `generate_for` plus per-lane instantiated helper modules unless the prompt explicitly describes a repeated hardware instance array.
- Derive output timing from the specification. Registered assignments sample pre-update state at the clock edge; combinational expressions reevaluate when state changes. Preserve the required sampling behavior without adding extra pipeline stages.

## ARCH/Icarus portability rules
- Do not use `.reverse(...)`; use explicit loops/concats for bit swizzling.
- Do not use ARCH `inside` set-membership expressions; write explicit equality comparisons joined with `||`, or use `match`/`unique match` for case selection.
- Do not bit-select or slice arithmetic expressions, casts, conversions, or method-call results directly.
- Use wrapping arithmetic operators such as `+%`, `-%`, and `*%` for modular arithmetic.
- Assign arithmetic, casts, conversions, and sign/zero extensions to named typed intermediates before any bit-select or slice.


## ARCH constructs and local simulator compatibility
- Do not replace `fsm`, `thread`, or other ARCH constructs merely because Icarus rejects compiler-generated SVA. That is a simulator compatibility error, not evidence that the construct or its RTL is invalid.
- Canonical check/build: `arch check <TOP>.arch`, then `arch build -o <TOP>.sv <TOP>.arch`. This preserves default compiler-generated assertions and coverage.
- For your own Icarus simulation, build a separate compatibility copy: `mkdir -p .local-icarus` followed by `arch build --no-auto-asserts -o .local-icarus/<TOP>.sv <TOP>.arch`. Compile that copy with `iverilog -g2012 -gno-assertions -s <your_tb_top> -o .local-icarus/sim .local-icarus/<TOP>.sv <your_tb.sv>`. Replace placeholders with actual names. Do not rewrite the ARCH design to remove generated assertions.
- Verilator supports generated assertions: `verilator --lint-only --assert --top-module <TOP> <TOP>.sv` checks their syntax; it does not execute them. Use an appropriate testbench with Verilator `--binary --timing --assert` if you want runtime assertion checks. Optional `arch build --auto-thread-asserts` adds thread properties; it is not required for this Icarus-gated workflow.
- The benchmark's Icarus compatibility pass removes non-synthesizable assertion/coverage regions from its simulation copy. The original ARCH source and canonical generated SV retain their constructs. Handwritten assertions need a supporting simulator as well; disabling automatic assertions does not remove user-written assertions.

Preserve all specified interface names exactly, including case.


## Local simulation limits
Local simulator commands have bounded wall time and waveform dumping is disabled by default. Use finite testbenches with an explicit finish/watchdog. A timeout is a local tool diagnostic; inspect it before rerunning.

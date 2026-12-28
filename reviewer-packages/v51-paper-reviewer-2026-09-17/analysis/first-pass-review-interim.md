# v51 A versus C first-pass review

Read-only review of frozen v51 results. Comparison is r1 all 50 plus r2 first 49 completed A cases (99 paired problem/repetition instances). A 61 first passes, C 66. C-only first-pass wins: 16; A-only wins: 11. No causal attribution to MCP/store without paired ablation. All sessions are fresh; A's retained store is the deliberate cross-attempt/repetition channel.

## C passed first, A did not

| Repetition | Problem | A's first evaluated failure |
|---|---|---|
| 1 | QAM mapper 0001 | Signed mapping produced +1 instead of -3; initial feature query returned no matches |
| 1 | AXIS joiner | Wrong output data; first repair corrected sync reset to async (not sufficient alone) |
| 1 | BCD counter | 24-hour rollover/reset assertion; repair removed extra output pipeline and corrected rollover logic |
| 1 | Fibonacci | Overflow-boundary output lag; repair changed which registered value is exposed |
| 1 | Hebbian | Icarus could not bind target_w, although canonical SV declares it after earlier uses |
| 1 | Load/store | Dmem request absent at expected point; initial implementation inserted extra capture staging |
| 1 | Morse | Wrong constants for digits 6–8; initial feature query returned no matches |
| 1 | Perceptron | Icarus could not bind _t1.._t4; canonical SV declares them later; final MCP Verilator lint passed |
| 2 | QAM mapper 0001 | Variable-based ordinary SV part-select bounds; MCP lint already reported 16 errors before submission |
| 2 | QAM demapper 0006 | Packed symbol bit/lane ordering mismatch |
| 2 | Data width converter | LogicArray TypeError while formatting assertion obscures underlying mismatch; do not treat repair hypothesis as proven |
| 2 | Edge detector | Expected pulse absent; repair changed combinational outputs to registered pulses |
| 2 | Morse | let-initialized combined also procedurally driven, causing dual-driver rejection |
| 2 | Perfect squares | Required reset interface renamed rst after misinterpreting parser diagnostic |
| 2 | Thermostat | Initial state output XXX; output reset/polarity corrected in repair |
| 2 | TTC timer | Required reset interface renamed rst after misinterpreting parser diagnostic |

Failure categories: 4 generated-SV compile rejections; 2 interface-name errors; 9 behavioral failures; 1 assertion-formatting failure that obscures the mismatch. Compile rejections alone do not prove a compiler bug; canonical output, evaluator-transformed output and simulator compatibility need independent reproduction.

## Concrete diagnostic trap

Both perfect-squares r2 and TTC r2 initially wrote grouped-looking ports, with lines `clk: in Clock<SysDomain>;` followed by `reset: in Reset<...>;`. The diagnostic reported `expected param, port, reg, ... found reset`. The model interpreted this as reset being an illegal name, changed it to rst, and later repaired the port grammar without restoring the specified interface name. The required syntax is `port reset: in Reset<Async, High>;`. The final evaluated design compiled but had the wrong interface. Perfect squares even created a small test_reset_port.arch that repeated the malformed grouped syntax, reinforcing its mistaken diagnosis.

## MCP and learning observations

A requires construct-syntax calls, write_and_check, build/lint, feature retrieval before implementation and error advice during repair. C uses static docs and CLI, with no retrieval. The compiler and static reference inputs are shared. Thus similar expected performance is a reasonable hypothesis, but identical draws are not expected.

Bad retrieval appears in traces (e.g. Fibonacci query matched an edge detector; load/store query matched a clock mux). However QAM r1 and Morse r1 failed with no feature matches, and Hebbian explicitly described its unrelated retrieval as not influencing the design. These examples do not establish a retrieval-caused first-pass loss.

Verification is uneven: Hebbian r1 and Morse r2 had no completed MCP build/lint call in their initial traces; QAM r2 received hard Verilator errors but still submitted. Perceptron passed MCP Verilator lint yet failed Icarus, so enforcing lint alone would not resolve all cases.

## Suggested next work after v51

1. Reproduce the four compilation failures, distinguish invalid ARCH accepted by check from codegen/adapter/simulator problems.
2. Add a targeted parser hint for missing repeated `port` keywords; emphasize preserving interface names when fixing grammar.
3. Evaluate consistent simulator-specific compile completion for both ARCH lanes, with bounded/accounted followups rather than free repairs.
4. For learning causality, replay selected initial-generation cases with the same configuration and retrieval enabled/disabled across several samples. The new relevance filter is not active in v51.

No running benchmark files were changed, and no new generation was launched during this review.

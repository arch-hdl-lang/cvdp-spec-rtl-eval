# FSM-preserving workflow v10

A and C first attempted a first-class FSM for the original dice specification. Both encountered Icarus 12 errors on compiler-generated concurrent coverage properties while locally compiling default ARCH output. A had successfully type-checked its FSM before replacing it. Both then used manual state/control logic to satisfy the local Icarus check. Their behavior was driven by a real simulator incompatibility plus incomplete guidance, not evidence that ARCH FSMs failed to compile or could not express the design.

Versioned A/C guidance now distinguishes the canonical assertion-bearing build from a local Icarus compatibility copy built with `arch build --no-auto-asserts`. It explains that Verilator `--lint-only --assert` validates syntax, not runtime properties, and recommends an assertion-enabled Verilator simulation for runtime checks. It removes the blanket handwritten assert/cover prohibition and reconciles conflicting FSM guidance: use FSMs for genuine control, and simple modules for pure enable/hold datapaths; never remove a construct merely to avoid generated SVA. User assertions still require simulator support. The benchmark gate itself remains Icarus with its existing assertion stripping; this change does not claim to enable runtime assertion coverage in the gate.

Reproduction uses A's actual saved, type-checked FSM from its first dice attempt. ARCH check/build pass; default SV fails plain Icarus (exit 4); the compatibility copy passes Icarus (exit 0); default SV passes Verilator assertion lint (exit 0). After removing non-synthesizable assertion regions, both SV files are identical ignoring whitespace. See validation/results.json and saved tool logs.

Changes are confined to this new version. The running v8 pilot and completed v9 dice trials are unchanged. B prompts and the v9 dataset are byte-identical. All 50 ARCH prompts receive the new generic workflow, while the current experiment manifest remains a dice-only follow-up template. No new model run was launched; behavioral adoption by A/C still needs a fresh controlled trial. See workflow.md and prompt.diff. The future full-run configuration should take its prompts from this version and use the corrected v9 dice contract.

## Fresh controlled rerun

User authorized fresh generation for designs whose first attempts abandoned an FSM after generated SVA errors. Selected bus arbiter, digital dice roller, and load/store unit; selection-evidence.json preserves the observed traces. Run A and C, three repetitions each, for 18 trajectories, with five evaluator seeds and up to four repairs. All sessions/candidates are fresh. Each A repetition starts with an empty private store; it accumulates only within these three problems. No B run is needed for this A/C workflow diagnostic. Dice uses the corrected v9 public contract. This is a selected diagnostic, not a replacement for the whole pilot score. Record first-class FSM retention and local compatibility-workflow use alongside success, repairs, tokens, and time. The guidance permits a simpler datapath where genuinely appropriate; lack of an FSM alone is not a failure.

## Completed results

All 18 trajectories passed all five evaluator seeds. The experiment finished September 12 at 14:00 PDT, about 38.5 minutes after launch. No driver errors were reported.

| Problem | A first-pass / final | C first-pass / final |
| --- | --- | --- |
| Bus arbiter | 0/3; 3/3 | 0/3; 3/3 |
| Dice roller (corrected contract) | 3/3; 3/3 | 3/3; 3/3 |
| Load/store unit | 3/3; 3/3 | 3/3; 3/3 |
| Total | 6/9; 9/9 | 6/9; 9/9 |

A used three repairs total; C used four (one arbiter needed two). First-class `fsm` constructs appear in 7/9 final A candidates and 8/9 final C candidates: A arbiter 2/3, dice 2/3, load/store 3/3; C arbiter 3/3, dice 2/3, load/store 3/3. All 18 trajectories used `--no-auto-asserts` in their local command workflow. The final candidates retain the same FSM presence as their first attempts. The remaining manual implementations are not failures merely because they lack a first-class construct: dice can be a valid enable/hold datapath, and A's manual arbiter description cites explicit signal/encoding correspondence rather than an SVA compatibility objection.

| Metric | A | C |
| --- | ---: | ---: |
| Uncached input tokens | 913,265 | 552,545 |
| Cached input tokens | 23,472,640 | 25,373,056 |
| Output tokens (including reasoning) | 373,606 | 429,478 |
| Summed generation + gate seconds | 2,259.4 | 2,306.9 |
| Repairs | 3 | 4 |

Cache-write counters are unavailable, not zero. Summed lane time is not additive overall elapsed time because lanes ran concurrently. A used about 13% fewer output tokens, but more uncached input; this alone does not establish a monetary advantage. The compatibility workaround was adopted and first-class FSMs survived into passing designs. The arbiter still required functional repairs in both lanes, so removing the simulator obstacle does not guarantee first-pass correctness. This selected three-problem diagnostic is separate from the full pilot and is not evidence of a general A-over-C advantage.

# Harness, provenance, and reporting limitations

## Evaluation changes to disclose

| Finding | Affected examples / scope | Executed treatment and limit |
|---|---|---|
| Undriven inputs produce X-dependent failures | `cvdp_copilot_data_bus_controller_0001`; generic top-input initialization | Evaluator initializes top-level inputs to zero before test stimulus. This is an explicit harness assumption, not a design correction. |
| Wall-clock/unseeded random stimulus | Randomized CVDP runners and tests, including parameter sweeps | Deterministic seeds 1–5 propagate to runner/test random state; wall-clock reseeding is redirected. All five must pass; five passing seeds do not prove correctness. |
| Testbench writes internal implementation signals | `cvdp_copilot_restoring_division_0001` | Input-only harness changes plus `CVDP_INPUT_WRITE_GUARD=1` protect public input-only writes. Frozen input-only transformation is included. |
| Free parameter defaults differ across implementations | `cvdp_copilot_perf_counters_0001` (`CNT_W=8`), matrix output width, other configured problems | Public parameter values/sweeps are specified independently of candidate defaults. Exact policy: `frozen-inputs/tools/task5_shared_parameters.py`. |
| Handshake/timing/scoreboard mismatches | AXI upscale, performance counter, stopwatch, Hebbian, vending, clock contracts and other corrected cases | The frozen dataset contains the executed tests; included transformation/contract files document changes. Results are for this corrected protocol, not untouched CVDP. |
| Broken assertion formatting | Cascaded adder | Non-crashing numerical diagnostic formatting; evaluator output and sim logs feed repair sessions. |
| Simulator syntax compatibility | Generated SV, including packed reads and `unique if` | Frozen adapter transforms supported patterns for Icarus. These are part of the evaluation stack. SVA is disabled/removed as implemented; no auto-assertion advantage should be claimed. |

The table identifies major known categories, not a newly audited exhaustive equivalence proof for every historical harness modification. Review the exact frozen dataset and adapter source before asserting complete benchmark fidelity. Compiling successfully does not validate behavioral equivalence of adapters.

## Driver diff and execution record

`provenance/driver-vs-base.diff` compares frozen executed `tools/run_lane.py` with the same repository path at benchmark base commit `8ef7d8cb`. It is not a claim to contain every change since the original Claude task or every evaluator correction. Other frozen driver/bridge/evaluator dependencies are included separately; `provenance/driver-diff.json` identifies the comparison exactly.

`provenance/captured-attempt-commands.json` contains saved invocation records ordered by lane, stage, problem and evaluated attempt. Lanes ran concurrently; this list is not an asserted global chronological ordering. The pinned launch/batch/configure scripts and per-run timestamps supplement it. No complete shell-history reconstruction is claimed.

On September 17, API credit exhaustion interrupted A r2 vending attempt 3 and C r3 AXI-upscale attempt 5. After user replenishment, both resumed with preserved `.aborted-*` directories and the same evaluated attempt numbers. Those abandoned sessions are excluded from reported completed-attempt tokens/time. The store was not reset. The resume script is retained if available in `provenance/resume-v51-billing.py`; the directory inventory is in `provenance/aborted-attempt-directories.json`.

## Original task scope versus v51

The original TASK5 requested a different model/compiler stack, initially independent stores, and both CVDP and VerilogEval. Subsequent user instructions authorized the mini/high model, cumulative A store, revised driver/compiler/harnesses and concurrent lanes. This package covers the completed v51 CVDP experiment only. It does not certify completion of the original 206-problem/two-repository task.

## Held changes

No insertion deferral, feature-retrieval disabling, validation-aware ranking, candidate exclusion, or new learning-entry format was applied for this package. Previously prepared compiler/relevance/preflight changes also remain outside the frozen v51 experiment. Candidate results were not rerun or patched during packaging.

## Verification and omissions

Packaging checked 112 frozen input hashes, snapshot file hashes and continuity, all 450 final records, five-seed passing verdicts, and available evaluated candidate hashes. It exported 843 evaluated-attempt rows and all 249 completed A advice calls. The verifier recomputes aggregate outcomes from packaged raw records and checks packaged hashes without contacting a model or evaluator.

The compiler binary, full model streams, simulator work directories, waveforms and complete gate logs are omitted to keep the review bundle small. Source locations remain available locally; advice extracts, candidate sources and final gate/seed records are included. Reference-document token counts were added after initial packaging using tiktoken 0.14.0 / o200k_base on the exact frozen files; no experiment inputs or results were changed. Credentials and the user's global learning store are not included.

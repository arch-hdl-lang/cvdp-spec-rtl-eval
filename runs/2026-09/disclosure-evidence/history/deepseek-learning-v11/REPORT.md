# Lane A cumulative learning setup v11

The full rerun has NOT started. Smoke testing is complete using synthetic source, not benchmark solutions. The future full-run stores under runs/ are not initialized; the smoke store remains separate.

## Fixes

- A shell `arch` and its MCP server use the same private per-repetition store through arch-a-store. A's worker HOME/CODEX_HOME remain isolated. Only the compiler child sees the store HOME and enabled capture. B/C keep the original no-learning configuration.
- The router holds an exclusive per-store lock across compiler/index operations, avoiding the release's unsafe concurrent store rewrites. It refreshes the BM25 index automatically before advice. It rejects missing/out-of-experiment store paths and refuses in-run clearing/pruning.
- A guidance requires relevant retrieval before implementation/repair and after failures, preferring structured MCP calls, with an explanation of whether results helped. No matches remain valid results. Advice is fallible context, not authority over the task specification.
- A starts with an empty store per repetition, and accumulates across problems and repairs only within that repetition. No shared user store or historical benchmark store is imported.
- Persistent workers now live under /Users/shuqingzhao/github/task5-deepseek-workers-v11. ARCH 0.72.2's src/learn.rs is_unmatchable_path rejects source paths containing /tmp/ or /var/folders/, so the previous temporary workers could harvest features but could not capture pending error/fix pairs. No supported environment override for this filter was found in the pinned source. This materially limits earlier conclusions about learning-store efficacy.

## Validation

A synthetic compile fails on missing_signal and succeeds after replacement with a valid expression. The actual compiler emits an error_fix event. In a fresh DeepSeek session, MCP arch_advise and shell arch advise both retrieve that exact previous file and source diff, with matching score/error classification. A distinct repetition and both B/C return no matching synthetic learning. Shared ~/.arch/learn fingerprint is unchanged. See smoke/results.json, smoke/session2/stream.jsonl, and smoke/arch-full/run1/store-audit.jsonl.

The first smoke diagnostic intentionally remains archived: widening UInt<4> to UInt<8> was accepted, so it was not a valid forced error. A second diagnostic confirmed that a real failure under /tmp produced no pending error/fix pair; moving only the worker source location to a non-temporary directory enabled capture. No fabricated events were inserted into the store.

Setup validation confirms the real error_fix event, all seven smoke assertions, Python syntax validity, identical B/C prompts and dataset, and no initialized full-run stores. setup.diff records changes. configure.py and launch.py load the isolated driver snapshot in tools/, keeping previous run code unchanged. The v10 FSM compatibility guidance and corrected v9 dice contract are retained.

Isolation is by process environment, paths, and prompt rules, not a hard filesystem security boundary. Full-run analysis should report retrieval attempts, matches, and whether model explanations indicate use, separately from compiler-feature retrieval and passive store size.

## Full run authorized

The user authorized all 50 problems, all three lanes, and three repetitions per lane (450 fresh trajectories). Five simulation seeds and at most four repairs per trajectory. Lanes run concurrently, with one worker per lane; each lane processes problems and repetitions sequentially. No old candidates or smoke-store entries seed the full run. The assertion policy remains the existing Icarus scoring gate with optional local validation; systematic assertion support is deferred. experiment.json freezes the dataset hash and scope. batch-status.json and summary.json report progress. This larger experiment tests whether the pilot's modest repair advantage generalizes; prior results are not mixed into its scores.


## Restoring-division correction in progress

The original harness had a start-edge scheduling race. v12 reevaluates the same saved initial candidates and reruns repairs with stable stimulus, settled sampling, specified completion timing, one-cycle valid, and explicit asynchronous-reset checks. See [CORRECTED_REPORT.md](CORRECTED_REPORT.md). Original v11 artifacts are preserved; do not treat the original restoring-division pass/repair counts as corrected results.

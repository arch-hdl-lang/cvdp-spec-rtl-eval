# DeepSeek Flash A/B/C pilot — v8

Same frozen 15-problem stratified pilot as the Spark experiment: three independent generation repetitions per lane (135 trajectories total), five simulation seeds per candidate, initial generation plus at most four repairs. Model: deepseek-flash, high reasoning, through Codex 0.142.5 and DeepSeek Responses API. All lanes use identical provider settings and the official DeepSeek model catalog. This changes model and reasoning setting from Spark/medium and is disclosed explicitly.

A (ARCH + MCP + private learning store), B (SystemVerilog), and C (ARCH without MCP/retrieval) run concurrently, one worker per lane. Each lane processes its problems and repetitions sequentially. A starts an empty private learning store for each repetition and accumulates within that repetition only. Workers use fresh HOME/CODEX_HOME and disabled memory, plugins, web search, and subagents. Prior benchmark outputs are not supplied. This is configuration/path isolation, not a hard filesystem boundary.

Authentication uses a command-backed private key file. No key is copied into worker authentication files, command arguments, environment snapshots, or this report. No HTTP debug tracing is enabled.

The driver, feedback filter, evaluator, and v8 dataset are unchanged from the previous experiment (see provenance.json). The transport changes are in driver.diff. The new batch.py schedules three independent lane chains concurrently and stops scheduling new lane repetitions on driver errors; active lane processes can finish their current run. Existing driver behavior stops a lane on transport/evaluator errors rather than counting them as benchmark failures or silently retrying whole attempts.

Preflight: 37 unit tests pass. All three preliminary candidates passed five evaluator seeds. Initial MCP verification exposed missing reference documents in the restored temporary bundle; the pinned documents were restored. Those preliminary candidates are excluded from pilot scores. A separate MCP verification checks actual tool invocation after restoration. Original Spark results and its paused monitor are untouched.

Official model metadata source: https://api-docs.deepseek.com/quick_start/agent_integrations/codex . Saved verbatim as parsed JSON in deepseek-models.json. No upstream setup script was executed. The official metadata removed the fallback model warning during the dedicated probe.

Progress: batch-status.json and per-lane logs. Run summarize.py for completed trajectory totals. Preflight outcomes are not part of those totals. The pilot is stratified and should not be presented as a representative estimate of all 50 problems.

## Driver recovery (September 12)

42 unit tests pass. Reconnect warning events followed by a completed turn are retained as recovered diagnostics instead of fatal errors. Unrecovered errors and explicit failed turns remain fatal. Input-port extraction removes comments before identifying the ANSI header terminator, fixing a valid candidate whose comment contained `);`. Evaluator infrastructure errors now stop the lane rather than consume repair budget; new model-result.json checkpoints allow evaluation retries without regeneration.

C run1 decode_firstbit attempt 3 was recovered from its existing completed stream and candidate. Its wall time is reconstructed approximately from command/result file timestamps and labeled in the record. No new generation was used for that attempt. B run1 decode_firstbit attempt 2 was re-evaluated unchanged and fails all five seeds. B's later repairs and final record were moved to driver-recovery/B-before-corrected-feedback and are excluded from corrected scores; its tail will be replayed with the actual failure feedback. These archived calls still incurred costs and should be reported separately from corrected trajectory costs.

The corrected coordinator records live state in recovery-batch-status.json and recovery-batch.log. It resumes C immediately and waits for each original A/B run1 to exit before taking that lane over. This prevents duplicate workers and preserves current work. The original batch-status.json describes only the old coordinator. All three lanes can proceed concurrently under the corrected coordinator.

## Dice results superseded

The dice harness conflicts with its reset specification. Original dice results are retained for provenance but excluded from the corrected comparison. Fresh replacements and validated protocol are in ../deepseek-dice-v9; use its corrected-summary.json for the combined scores. Other problems remain unchanged.

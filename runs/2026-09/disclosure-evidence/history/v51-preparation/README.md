# v51 preparation — not a launched benchmark

These driver files are derived from frozen v50. Copy `tools/task5_sim_guard.py`
and the modified `tools/run_lane.py` into the next fully pinned run alongside
its remaining transport/support files. Do not copy them into a live run.

Local worker simulator protection, identical in A/B/C:

- PATH wrappers bound vvp runs to 60 seconds and Icarus/Verilator compilation
  commands to 120 seconds. Timeout is reported to the agent with exit code 124
  and recorded in simulator-audit.jsonl; it does not silently add a repair turn.
- vvp waveform dumping is disabled, including explicit format flags. A real
  Icarus test confirms `$dumpfile`/`$dumpvars` plus `-fst` produces no waveform.
- Guarded commands inherit a 64 MiB per-file limit and a dedicated process group.
  Group members are stopped on timeout and normal return. macOS group-signaling
  denial falls back to verified member PIDs.
- After every model attempt, including timeout/error, the driver kills remaining
  processes with cwd inside its exclusively owned worker before deleting anything.
  This also catches detached commands launched using absolute simulator paths.
- Shell profiles and MCP PATH both route local tools through these wrappers.
  Private learning-store routing is unchanged. Only operational metadata is audited.

This is operational protection, not a security sandbox: arbitrary absolute-path
commands can bypass wrappers and their per-command limits. End-of-attempt cwd
cleanup is the independent fallback; a deliberately detached process that also
changes cwd outside the worker is outside its coverage. The existing overall
attempt deadline remains in force. Black-box evaluator timeout rules are unchanged.

Validation: four tests in `tests/test_sim_guard.py` exercise timeout and normal
exit child cleanup, real Icarus waveform suppression, detached worker cleanup
with an unrelated process preserved, and the file-size cap. No model API calls
or official run inputs were used or modified during validation.

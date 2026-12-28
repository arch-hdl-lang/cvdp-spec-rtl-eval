# Frozen benchmark setup v31

Compiler remains ARCH 0.72.2. This is a benchmark setup revision, not a compiler release.

Includes plain-text MCP results (v27), removal of edge-observed output guidance (v28), approved specification-based timing prompt (v29), inclusive loop/range explanations and corrected shift example, and Icarus qualified-if compatibility (v30). B uses the same evaluator compatibility treatment.

`input-pins.json` records 114 input hashes. `provenance.json` records source snapshots, the fixed benchmark Git revision, and Docker image digest. The evaluator and reverify driver are private copies; subsequent edits to the shared evaluator cannot alter this run. Completed v26 reports and pins remain unchanged.

## Preflight pilot

GPT-5 mini 2025-08-07, high reasoning. Data-bus controller, convolutional encoder, and DBI; one fresh generation per lane, five evaluation seeds, up to four repairs. Nine trajectories total, with lanes concurrent and problems sequential within a lane. This validates setup and does not estimate a statistically reliable language advantage.

A begins with an empty private cumulative learning store under this directory. B/C cannot retrieve it. Worker homes and report directories are private to v31. The existing API key is accessed through the private authentication command; its contents are not copied into this snapshot.

Static preflight verified all pins and full task prompt inclusion. Focused checks passed for exact MCP text preservation, Icarus qualifier/comment/case preservation and idempotence, and identical skill/MCP reference snapshots. These checks used the configured MCP Python runtime.

Use `batch-status.json` for live state and `python3 summarize.py` to refresh `summary.json`. The full benchmark has not been launched.

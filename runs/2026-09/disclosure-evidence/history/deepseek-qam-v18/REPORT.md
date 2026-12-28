# Lane A QAM fresh initial generation

**PASS on all five simulator seeds, zero evaluator repair rounds.** DeepSeek Flash/high through Codex; generation and local checks took386.4 seconds, evaluation63.1 seconds (about7.5 minutes total).

The earlier A run2 implementation traversed input from the least-significant end while shift-appending output symbols in opposite order. The fresh implementation uses consistent most-significant-first input/output ordering and passes the unchanged evaluator. No prior candidate or diagnosis was supplied.

Same prompt, compiler, documentation, refreshed MCP and harness configuration as the AXI v17 retry. A fresh private store was used, without importing AXI or historical learning. Two MCP arch_advise queries returned No matches. Syntax lookup, write_and_check and build/lint were used. Local edits/checks remain part of the initial generation, not evaluator repairs. One fresh success does not establish why the model changed its implementation or a learning-store advantage.

The shared-store fingerprint changed: pending count197 to201, while event size/mtime and index mtime stayed unchanged. Worker command audit records all routed ARCH calls under the private run store. Shared entries modified during the run concern AES and buffer-manager sources, not QAM, consistent with concurrent unrelated activity; timestamps do not prove process attribution. No shared entries were altered or removed by this investigation. Details are retained in store-observation.json.

Original benchmark scores remain unchanged. Per-attempt artifacts and logs are under runs/arch-full/run2/cvdp_copilot_16qam_mapper_0006.

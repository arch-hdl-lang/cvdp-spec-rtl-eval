# Lane A AXI upscale fresh initial generation

**PASS on all five simulator seeds, with zero evaluator repair rounds.** One new DeepSeek Flash/high generation; about 214 seconds of generation/local checks plus 3 seconds of evaluation. Local checks and edits inside that initial session are included in generation, not counted as evaluator repairs.

The previously failing A run2 candidate computed a formatted MSB for extension but concatenated unchanged input bit23 into the output. This new candidate correctly forwards the optionally inverted bit into bit23, and uses it for bits31:24 when sign extension is enabled. The existing v13 handshake/formatting harness passes.

Configuration inherits v16: optional naming guidance removed from supplied docs, explicit interface-name preservation instruction, pinned ARCH0.72.2, and refreshed private MCP server. The hardware specification and evaluator are unchanged. No old failure diagnostics or candidate were supplied to the worker. Original reports and runs were not patched.

This isolated A store started empty. MCP syntax lookup, write_and_check, arch_build_and_lint, and arch_advise were used successfully. The initial advice query returned No matches, so this pass does not demonstrate a benefit from accumulated retrieval. It also cannot establish that documentation changes caused the success; this is one fresh model sample. The global ~/.arch/learn store remained unchanged.

Per-attempt source, model stream and evaluator logs are under runs/arch-full/run2/cvdp_copilot_axi_stream_upscale_0001. experiment.json records the setup; summary.json records results and MCP calls.

Other previously reviewed A first-pass misses to examine next are QAM symbol packing, thermostat fault-state encoding, and divider completion timing. Stopwatch naming already passed the earlier v14 retry.

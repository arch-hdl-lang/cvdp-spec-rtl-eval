# Explicit interface-name rule and refreshed MCP

Added “Preserve all specified interface names exactly, including case.” to all three lane preambles in this isolated v16 configuration. Verified it appears in the actual submitted generation prompt. Skill documentation, compiler, hardware specification, and harness remain unchanged from v15; experiment.json records checks and hashes.

## Fresh generation result

One lane C GF multiplier generation with DeepSeek Flash/high, zero evaluator repair rounds: **0/5 simulator seeds passed**. Compilation succeeds, but the candidate again exposes lowercase `a` and `b` instead of specified `A` and `B`. All seeds fail on the missing `A` port before arithmetic validation. Thus this fresh sample still violates the explicit requirement; neither removing guidance nor adding this sentence guarantees preservation. It is not evidence of an arithmetic bug or MCP malfunction. The global learning store was verified unchanged.

A useful next change would be a local interface-validation gate that reports expected versus generated names to the repair agent. Such corrections should remain visible and count as repairs. This run did not add that gate or silently rename the candidate.

## MCP refresh completed

Created a private copy of the pinned 0.72.2 MCP server and updated its three documentation resources and naming docstring. v16 configure.py now points lane A at this copy. Started a fresh stdio process, initialized the protocol, fetched all three resources, and confirmed byte-for-byte equality with the updated skill snapshot. All 19 tool schemas loaded and the old PascalCase docstring is absent. Evidence: mcp-smoke.json and check_mcp.py.

The smoke-test process exited cleanly. Future A sessions under this configuration start a new process with these files, reloading instructions and cached syntax. No persistent shared or Claude MCP process was changed. The C generation uses no MCP. Historical run configurations remain unchanged.

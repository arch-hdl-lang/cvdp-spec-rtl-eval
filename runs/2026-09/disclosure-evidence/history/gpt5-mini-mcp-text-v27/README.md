# Plain-text MCP bridge revision

Prepared from the v26 adapter on 2026-09-13. The v26 benchmark and its current
diagnostic retain their original adapter so results do not mix formats.

`tools/task5_codex_backend.py` selects the corrected adjacent
`tools/task5_mcp_appserver.py`; this directory is the adapter snapshot for the
next experiment, not a launched benchmark.

The adapter forwards MCP text blocks verbatim to Codex inputText blocks. It
omits structuredContent only when it is exactly the duplicate single-text
`{"result": text}` wrapper returned by the ARCH server. Distinct structured
data remains available. Non-text blocks retain the old full-payload fallback.
MCP isError still controls success. The raw MCP audit payload is unchanged.

No unescaping, newline replacement, truncation, prompt change, tool schema
change, or compiler error reclassification is performed. The MCP transport
still uses JSON; its text content is no longer itself JSON-serialized.

Validation: run test_result_format.py with the existing MCP venv Python.
The offline replay covered all 206 tool results from v26 lane A run1, with
exact text preservation and 53.9% fewer model-facing characters. This is not
a measured token, cost, or model-accuracy improvement. No paid model test has
been launched for this revision.

MCP reference: https://modelcontextprotocol.io/specification/2025-11-25/server/tools

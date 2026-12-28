# Executed stack and protocol

- Model: gpt-5-mini-2025-08-07; effort high; OpenAI API through Codex app-server bridge. Captured run metadata reports codex-cli 0.142.5. This is neither Opus nor the originally requested GPT-5.5 experiment.
- Compiler commit: 165841f187ae6c26349ee59b23b4b63bc8ecf60d. Binary SHA-256: d081282bb149a2db15dfc532331f3437d00616114a8c79c1b774bacb4550cedd. Directory/server names containing v0.72.2 are historical labels, not evidence of an unmodified released compiler.
- OSVB image: ghcr.io/hdl/sim/osvb@sha256:6fc999d943f1b8f8c49e7221459ae01e57afd33f7e73c3734b9a65be25e7f434; Icarus evaluator. Frozen evaluator and all adapters are included.
- Dataset SHA-256: 04e4e60b6228cd8d33fae0f794c756656eb81f657ff76a227c56f1899e07362c.
- A: ARCH documentation + MCP + error/fix and feature retrieval, initially empty private store retained across all three stages. B: SystemVerilog with reference documentation and shell lint/compiler access, no MCP. C: ARCH documentation with shell tooling, no MCP/learning.
- Fresh model session per evaluated attempt; previous candidate, numbered cumulative evaluator feedback and repair ledger carry the repair history. No conversational context is carried between different problems. A's explicit store is the exception for persistent knowledge.
- Same fifty problems, same order, five seeds 1–5, max four repairs, up to two bounded local artifact followups. Three lanes concurrent, stages sequential within a lane.
- Exact enabled/disabled feature configuration, MCP server definition, model/effort, timestamps, source hashes and isolation evidence: raw/A|B|C/r1|r2|r3/run.json. Exact invocation arrays: provenance/captured-attempt-commands.json. Static scripts/settings/prompts: frozen-inputs/.
- Shared ~/.arch/learn was not used by this run; run metadata records its unchanged fingerprint. A private store boundaries and hashes verified during packaging. Existing no-learn protections remain in the frozen driver.
- Frozen document token counts, measured with tiktoken 0.14.0 and encoding_for_model("gpt-5-mini") resolving to o200k_base: ARCH reference card 22,628; full ARCH specification 123,275; ARCH SKILL.md 1,399; SystemVerilog style guide 19,527. Counts/hashes are in tables/reference-documents.csv and provenance/reference-token-counts.json. These are standalone complete-file counts, not evidence that each document was read in full in every attempt; actual usage is reported separately.

## Metadata correction (frozen files preserved)

experiment.json contains stale learning_store='empty per repetition' and selection wording describing independent repetitions. The same file's learning_policy, PROTOCOL.md, executed driver learning_home(), run metadata and snapshot continuity establish the actual cumulative policy. Its intervention label 'shared ... final compilation validation' does not mean identical simulator compilation for every lane: see the local-validation asymmetry in 10-results.md. Do not quote these stale shorthand fields as executed methodology.

Compiler binary omitted from the review archive; hash and source commit retained. This is an auditable results package, not a portable one-command execution environment. Frozen scripts retain original absolute paths and external runtime dependencies. Full traces/simulator logs remain at the original run location, linked in provenance/source-location.txt.

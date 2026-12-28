# Paper reviewer handoff: v51

Read 10-results.md first, then 00-stack.md and 20-harness-and-provenance.md. Validate tables/cases.csv against raw/*/*/*/final.json. All 450 cases are complete. No new LLM runs or score substitutions were made while packaging.

Suggested paper statement: "On 50 CVDP problems evaluated over three stages with GPT-5 mini at high reasoning effort, full ARCH tooling achieved 137/150 final case passes, compared with 133/150 for SystemVerilog and 132/150 for ARCH without MCP/retrieval. Full tooling had fewer first-pass successes (88 versus 101 and 99) and more evaluated repairs (137 versus 126 and 130). Its learning store persisted across stages, so these results do not isolate retrieval effects or represent independent repetitions."

Please examine: (1) appropriate repeated-task/cumulative-learning framing; (2) artifact followup accounting and compiler-check asymmetry; (3) harness modifications and parameter/reset/timing contracts; (4) token/time accounting exclusions; (5) whether modest final-pass differences support the paper's claims; (6) lack of causal evidence for feature retrieval.

Do not claim that larger stores improve performance, that A has a repair-count advantage, that all features represent working solutions, that automatic assertions supplied an advantage, or that this package completes TASK5's VerilogEval portion. Do not combine diagnostic reruns with official v51 outcomes. The interim first-pass review is explicitly an earlier partial-run investigation; final aggregates are in 10-results.md.

Changes discussed after v51 are on hold and absent from the executed run. This handoff does not authorize reruns, compiler edits, or alterations of the archived data.

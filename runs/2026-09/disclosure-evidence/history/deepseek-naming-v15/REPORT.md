# Fresh GF multiplier generation after removing naming guidance

One fresh lane C DeepSeek Flash/high generation, ARCH 0.72.2, unchanged v13 harness and hardware prompt, zero evaluator repair rounds. Evaluation: **0/5 simulator seeds passed**.

The specification explicitly names inputs `A` and `B`; the new candidate again declares `a` and `b`. All five evaluations fail at interface lookup (`gf_multiplier contains no child object named A`), before validating multiplication. Compilation succeeds.

The v15 snapshot retains the stripped v14 reference card and surgically removes naming recommendations from the full specification and compiler-status document. No other sections were replaced. All supplied skill Markdown was checked for snake_case/PascalCase/UPPER_SNAKE guidance and references to the optional coding style guide; none remain. The worker read the modified card and sections of the full specification. No casing recommendation appeared in completed tool output.

This one fresh sample shows removing written style recommendations is insufficient to guarantee interface-name preservation; it does not establish whether removal improves the overall success rate. A direct instruction to preserve specified public names exactly is the next controlled change to test.

Lane C uses no MCP (verified zero calls), ARCH_NO_LEARN=1, and a private HOME. The driver verified the shared ~/.arch/learn store was unchanged. Original runs remain untouched. experiment.json records documentation hashes and settings; per-attempt sources, prompt, model stream and evaluator logs are under runs/.

## MCP loading

In the edited compiler worktree, Python server instructions and construct syntax are cached at process startup, while reference-card/specification/status resources read files on each call. A running server needs restarting for Python/startup-cache changes, and it must point to the edited checkout. Restarting the old pinned benchmark server alone does not install the new documentation. Fresh A sessions start their own MCP process; this C retry needs none.

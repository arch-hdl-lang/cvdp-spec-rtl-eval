# TASK7B v51 disclosure handoff

Read the four disclosures:

- [Harness corrections](runs/2026-09/harness-corrections.md)
- [Prompt history](runs/2026-09/prompt-history.md)
- [Evaluator corrections](runs/2026-09/evaluator-corrections.md)
- [Pragma counts](runs/2026-09/pragma-count-report.md)

The original [v51 reviewer package](reviewer-packages/v51-paper-reviewer-2026-09-17/REVIEWER_HANDOFF.md) is included unchanged, including its measured reference-document token counts. The new disclosures and supporting evidence are separate. No LLM generation, simulation, rescoring, or edits to executed candidates/harnesses were performed.

The corrective purpose was to make the harness match the public design contract, not favor ARCH lanes. This purpose is recorded alongside the actual common-lane corrections, assumptions where the prose was ambiguous, and remaining failures. Adaptive diagnosis and incomplete historical provenance should still be disclosed; neither establishes lane favoritism.

Important findings, with exact counts and evidence in the linked documents:

- Frozen dataset changes affect more than ten selected problems; committed per-problem diffs can reconstruct the frozen tests byte-for-byte.
- Historical suppression pragmas are nonzero; the v51 evaluated candidates have zero hits. Snapshot/replay duplicates are distinguished.
- The upstream checkout commit does not track the downloaded full dataset; the actual downloaded bytes are separately hashed.
- Exact chronological revision totals, exact edit timestamps for some historical fixes, and contemporaneous lane-failure status are not fully recoverable. They remain **unknown**, not invented numbers or unsupported “no” assertions. This is an explicit limitation of completing the requested historical accounting.

Verification: `python3 scripts/task7b_verify_disclosure.py` needs only Python and Git, and does not read external run roots. Repeating the original scan/build scripts requires the original source roots named in the evidence files. The packaged source inventory and hashes support review without those roots.

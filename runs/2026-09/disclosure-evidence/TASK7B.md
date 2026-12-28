# TASK7B: disclosure documents for the v51 CVDP run

Repo: `cvdp-spec-rtl-eval`. This is the accounting for the frozen v51
run you executed; the source of truth is the v51 package
(`v51-paper-reviewer-2026-09-17/`) plus the repository history behind
it. Nothing here reruns, rescored, or edits any candidate or harness.

Ground rules as in TASK5/6: branch, plain commit messages with no
AI-authorship trailers, every number cites a file. No LLM calls.

## Steps

2.1 `runs/2026-09/harness-corrections.md`, one row per CVDP problem
    whose executed test differs from upstream in the frozen v51
    dataset. Enumerate by diffing `frozen-inputs/protocol/dataset.jsonl`
    tests against upstream `NVlabs/cvdp` at the pinned commit, plus
    every problem touched by `tools/task5_harnesses/*`,
    `task5_corrected_harness.py`, `task5_input_only_harness.py`,
    `task5_shared_parameters.py`, `task5_public_contracts.py`,
    `task5_scoreboard_contracts.py`, `task5_axi_contract.py`.
    Columns: problem; upstream defect (quote the line); correction;
    the specification sentence(s) it derives from; v-iteration and
    date introduced; whether any lane's candidate was failing on that
    harness when it was introduced (yes/no, with the run id). Commit
    the per-problem diffs. If the count exceeds ten, say so in the
    first sentence — do not bury it.

2.2 `runs/2026-09/prompt-history.md`: every revision of the three lane
    prompts and of the SKILL/reference set from v1 to v51 — date,
    one-line change, trigger (design decision / observed failure on
    problem X / tool change). Total revisions, and how many were
    reactions to a specific problem's failure. Each version by hash.

2.3 `runs/2026-09/evaluator-corrections.md`: same treatment for the
    evaluator itself — top-input initialization, seed propagation,
    input-write guard, Icarus adapter transforms (list each transform
    with an example), SVA stripping. Date and trigger each.

2.4 Pragma count. Across all archived and v51 candidates in both
    benchmark repos, grep the Arch sources for `pragma cdc_safe` /
    `pragma rdc_safe` (and any other check-suppressing pragma the
    compiler accepts — list them from the compiler source). Report
    the count per lane per run; commit the grep script. Expected: 0.

## Deliverable

Four documents (`harness-corrections.md`, `prompt-history.md`,
`evaluator-corrections.md`, pragma-count report) plus the per-problem
harness diffs and the grep script, committed alongside the v51 package.

# Reference-card naming removal: fresh generation retry

Removed the naming/casing recommendation from the canonical reference card and its synchronized skill snapshot in `/private/tmp/arch-wt-reference-naming` (branch `codex/reference-card-no-naming-style`). Retained the compiler's reserved-identifier restriction. The change removes 138 characters from the reference card; the main prompt text is unchanged.

Retried the four original naming failures with fresh DeepSeek Flash/high sessions, the pinned ARCH 0.72.2 compiler, and v13 evaluation. Initial generation only, no repair feedback or repair rounds. Each candidate is evaluated with five simulator seeds; these are four model generations, not twenty. Historical artifacts and installed/shared docs were not modified. Lane A uses a fresh isolated store, not its original historical store.

| Lane / repetition | Problem | Required names preserved | Evaluation |
|---|---|---|---|
| arch-noretrieval run1 | gf_multiplier_0001 | no | fail,fail,fail,fail,fail |
| arch-noretrieval run2 | gf_multiplier_0001 | yes | 5/5 pass |
| arch-noretrieval run1 | decode_firstbit_0001 | yes | 5/5 pass |
| arch-full run3 | digital_stopwatch_0001 | yes | 5/5 pass |

The retry does not establish causality: model sampling is fresh, there is no contemporaneous unchanged-card control, and the A store starts empty. Other documentation remains unchanged. In particular, the still-failing C GF run1 worker read the full language specification's recommendation that signals, registers, **ports**, and locals use snake_case. Removing only the reference-card sentence therefore does not eliminate the potentially conflicting guidance.

The documentation diff passes `git diff --check` and all nine skill snapshot consistency checks. `experiment.json` records before/after reference hashes and experiment settings; `summary.json` records names, outcomes, observed guidance, and modified-card reads. Per-attempt prompts, streams and gates are retained under `runs/`. No key was copied into prompts or logs; the existing authentication-command setup was reused.

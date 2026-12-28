# Suppression pragma audit

**Historical count is not zero.** The scan found 27 executable pragma occurrences in 4763 physical candidate/source files across the explicitly enumerated roots; 11 distinct file contents contain a hit. Raw counts include saved snapshots/replay copies, which are separated in the tables rather than claimed as independent model uses. Source: [pragma-summary.json](disclosure-evidence/pragma-summary.json), [pragma-hits.csv](disclosure-evidence/pragma-hits.csv).

The v51 evaluated-source population has **zero** hits; historical hits belong to GFCM candidates. VerilogEval roots scanned also have zero hits. Do not generalize zero to the earlier CVDP/Claude/DeepSeek/v50 populations.

Exact accepted module pragmas at v51 compiler `165841f187ae6c26349ee59b23b4b63bc8ecf60d`: `cdc_safe`, `rdc_safe`, `comb_loops_allowed`, `allow_dead_skid_feedback`. They suppress CDC, reset-domain, combinational-loop and dead-skid feedback checks respectively. Parser evidence: [compiler-pragma-parser.txt](disclosure-evidence/compiler-pragma-parser.txt). This inventory covers `pragma` syntax, not every possible annotation or compiler command-line switch.

## Nonzero groups

| root | experiment | lane | run | population | files | cdc_safe | rdc_safe | comb_loops_allowed | allow_dead_skid_feedback |
|---|---|---|---|---|---|---|---|---|---|
| cvdp-deepseek-mini-history | deepseek-initial-evaluator-replay-v33 | A | run1 | snapshot-replay-or-diagnostic | 50 | 1 | 0 | 0 | 0 |
| cvdp-deepseek-mini-history | deepseek-initial-evaluator-replay-v33 | A | run2 | snapshot-replay-or-diagnostic | 50 | 1 | 1 | 0 | 0 |
| cvdp-deepseek-mini-history | deepseek-initial-evaluator-replay-v33 | C | run2 | snapshot-replay-or-diagnostic | 50 | 1 | 1 | 0 | 0 |
| cvdp-deepseek-mini-history | deepseek-initial-evaluator-replay-v33 | C | run3 | snapshot-replay-or-diagnostic | 50 | 0 | 1 | 0 | 0 |
| cvdp-deepseek-mini-history | deepseek-learning-v11 | A | run1 | evaluated-or-archived-source | 62 | 1 | 0 | 0 | 0 |
| cvdp-deepseek-mini-history | deepseek-learning-v11 | A | run2 | evaluated-or-archived-source | 64 | 1 | 1 | 0 | 0 |
| cvdp-deepseek-mini-history | deepseek-learning-v11 | C | run2 | evaluated-or-archived-source | 61 | 1 | 1 | 0 | 0 |
| cvdp-deepseek-mini-history | deepseek-learning-v11 | C | run3 | evaluated-or-archived-source | 63 | 0 | 1 | 0 | 0 |
| cvdp-deepseek-mini-history | gpt5-mini-full-artifact-check-v50 | C | run3 | evaluated-or-archived-source | 102 | 0 | 5 | 0 | 0 |
| cvdp-deepseek-mini-history | gpt5-mini-full-artifact-check-v50 | C | run3 | snapshot-replay-or-diagnostic | 104 | 0 | 5 | 0 | 0 |
| cvdp-deepseek-mini-history | v50-C-tooling-diagnostic | unclassified | run3 | snapshot-replay-or-diagnostic | 9 | 0 | 1 | 0 | 0 |
| cvdp-original-and-claude | original | A | run1 | evaluated-or-archived-source | 100 | 2 | 2 | 0 | 0 |

## v51 and VerilogEval groups (including zero-hit source groups)

| root | experiment | lane | run | population | files | cdc_safe | rdc_safe | comb_loops_allowed | allow_dead_skid_feedback |
|---|---|---|---|---|---|---|---|---|---|
| cvdp-v51 | original | A | run1 | evaluated-or-archived-source | 94 | 0 | 0 | 0 | 0 |
| cvdp-v51 | original | A | run1 | snapshot-replay-or-diagnostic | 95 | 0 | 0 | 0 | 0 |
| cvdp-v51 | original | A | run2 | evaluated-or-archived-source | 95 | 0 | 0 | 0 | 0 |
| cvdp-v51 | original | A | run2 | snapshot-replay-or-diagnostic | 95 | 0 | 0 | 0 | 0 |
| cvdp-v51 | original | A | run3 | evaluated-or-archived-source | 98 | 0 | 0 | 0 | 0 |
| cvdp-v51 | original | A | run3 | snapshot-replay-or-diagnostic | 98 | 0 | 0 | 0 | 0 |
| cvdp-v51 | original | C | run1 | evaluated-or-archived-source | 88 | 0 | 0 | 0 | 0 |
| cvdp-v51 | original | C | run1 | snapshot-replay-or-diagnostic | 90 | 0 | 0 | 0 | 0 |
| cvdp-v51 | original | C | run2 | evaluated-or-archived-source | 98 | 0 | 0 | 0 | 0 |
| cvdp-v51 | original | C | run2 | snapshot-replay-or-diagnostic | 100 | 0 | 0 | 0 | 0 |
| cvdp-v51 | original | C | run3 | evaluated-or-archived-source | 94 | 0 | 0 | 0 | 0 |
| cvdp-v51 | original | C | run3 | snapshot-replay-or-diagnostic | 95 | 0 | 0 | 0 | 0 |
| verilogeval-original | original | ARCH-original | original-or-unspecified | evaluated-or-archived-source | 175 | 0 | 0 | 0 | 0 |

SV lane B does not generate ARCH sources; its ARCH pragma count is zero/not applicable, not an audited absence of SV suppression constructs. Full per-lane/per-run groups, including all zero-hit groups, are in [pragma-counts.csv](disclosure-evidence/pragma-counts.csv). Every scanned path/hash is in [pragma-files.csv](disclosure-evidence/pragma-files.csv); hits include source lines.

Reproduce with `python3 scripts/task7b_pragma_audit.py --roots runs/2026-09/disclosure-evidence/pragma-roots.json --out /private/tmp/task7b-pragma-recheck`. The script strips comments and strings before matching, scans existing physical files, skips tool/docs/store trees and records snapshots/replays separately. Roots include both benchmark repositories plus the historical Codex worktrees and dedicated v51 run; their exact paths are committed in the roots JSON. It does not scan unreachable Git objects or recover deleted untracked candidates, and duplicate mirrored archival files are not independent implementations. No root was modified.

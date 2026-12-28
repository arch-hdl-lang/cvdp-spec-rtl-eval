# v51 CVDP results for paper review

Completed GPT-5-mini-2025-08-07 / high-effort experiment: 50 problems × 3 lanes × 3 stages = 450 completed cases. This is the CVDP portion only; no v51 VerilogEval run is included. Later user-authorized protocol changes supersede the original TASK5 instructions.

## Results

| Lane | Stage | First /50 | Final /50 | Repairs | Artifact followups |
|---|---|---|---|---|---|
| A | 1 | 32 | 45 | 44 | 1 |
| A | 2 | 29 | 46 | 45 | 0 |
| A | 3 | 27 | 46 | 48 | 0 |
| B | 1 | 33 | 44 | 51 | 5 |
| B | 2 | 35 | 44 | 39 | 0 |
| B | 3 | 33 | 45 | 36 | 5 |
| C | 1 | 35 | 45 | 38 | 5 |
| C | 2 | 31 | 43 | 48 | 6 |
| C | 3 | 33 | 44 | 44 | 2 |

## Lane aggregates

| Lane | First /150 | Final /150 | Mean first [range] /50 | Mean final [range] /50 | Repairs | Mean evaluated attempts |
|---|---|---|---|---|---|---|
| A | 88 | 137 | 29.33 [27–32] | 45.67 [45–46] | 137 | 1.913 |
| B | 101 | 133 | 33.67 [33–35] | 44.33 [44–45] | 126 | 1.840 |
| C | 99 | 132 | 33.00 [31–35] | 44.00 [43–45] | 130 | 1.867 |

A final success: 137/150 (91.33%); B: 133/150 (88.67%); C: 132/150 (88.00%). A exceeds B by four case passes (2.67 percentage points) and C by five (3.33 pp), but has fewer first-pass successes and more repairs. These descriptive differences are not a significance or causal claim.

## Tokens and time

| Lane | Uncached input total /mean case | Cache-read input total /mean case | Output total /mean case | Cache-write | Mean agent+gate seconds/case |
|---|---|---|---|---|---|
| A | 10,276,912 / 68,512.7 | 111,659,648 / 744,397.7 | 2,638,502 / 17,590.0 | not reported | 267.9 |
| B | 6,591,579 / 43,943.9 | 75,130,752 / 500,871.7 | 1,641,358 / 10,942.4 | not reported | 179.8 |
| C | 12,788,323 / 85,255.5 | 171,015,680 / 1,140,104.5 | 2,236,170 / 14,907.8 | not reported | 259.4 |

Output includes reported reasoning output; do not add reasoning tokens again. Input and cache-read columns are disjoint in the normalized driver records. Cache-write is unavailable/null, not zero. Tokens include recorded artifact-completion followups of evaluated attempts but exclude abandoned interrupted sessions; not a full billing total. No dollar cost is reported. Mean time sums recorded agent and gate durations, not calendar span, queue time, or billing pauses. Per-attempt tool calls and raw usage fields are in tables/attempts.csv and raw/*/*/*/final.json.

## A versus C: combined-tooling difference

| Stage | A−C first passes | A−C final passes | A−C repairs |
|---|---|---|---|
| 1 | -3 | 0 | 6 |
| 2 | -2 | 3 | -3 |
| 3 | -6 | 2 | 4 |
| Mean | -3.6666666666666665 | 1.6666666666666667 | 2.3333333333333335 |

A−C combines MCP availability, runtime tool interactions and learning retrieval. It does not isolate learning-store benefit. A stages retain history across repeated tasks and must not be treated as three independent replications.

## Never passed in any stage

- A: cvdp_copilot_prbs_gen_0003
- B: cvdp_copilot_GFCM_0001, cvdp_copilot_load_store_unit_0001, cvdp_copilot_prbs_gen_0003
- C: cvdp_copilot_prbs_gen_0003, cvdp_copilot_vending_machine_0001

## Requested sentinel problems

| Problem | Lane | Stage | First | Final | Repairs |
|---|---|---|---|---|---|
| cvdp_copilot_clock_jitter_detection_module_0003 | A | 1 | False | True | 3 |
| cvdp_copilot_perf_counters_0001 | A | 1 | True | True | 0 |
| cvdp_copilot_clock_jitter_detection_module_0003 | A | 2 | False | False | 4 |
| cvdp_copilot_perf_counters_0001 | A | 2 | True | True | 0 |
| cvdp_copilot_clock_jitter_detection_module_0003 | A | 3 | False | False | 4 |
| cvdp_copilot_perf_counters_0001 | A | 3 | True | True | 0 |
| cvdp_copilot_clock_jitter_detection_module_0003 | B | 1 | False | False | 4 |
| cvdp_copilot_perf_counters_0001 | B | 1 | True | True | 0 |
| cvdp_copilot_clock_jitter_detection_module_0003 | B | 2 | False | True | 1 |
| cvdp_copilot_perf_counters_0001 | B | 2 | True | True | 0 |
| cvdp_copilot_clock_jitter_detection_module_0003 | B | 3 | True | True | 0 |
| cvdp_copilot_perf_counters_0001 | B | 3 | True | True | 0 |
| cvdp_copilot_clock_jitter_detection_module_0003 | C | 1 | False | False | 4 |
| cvdp_copilot_perf_counters_0001 | C | 1 | True | True | 0 |
| cvdp_copilot_clock_jitter_detection_module_0003 | C | 2 | False | False | 4 |
| cvdp_copilot_perf_counters_0001 | C | 2 | True | True | 0 |
| cvdp_copilot_clock_jitter_detection_module_0003 | C | 3 | False | True | 4 |
| cvdp_copilot_perf_counters_0001 | C | 3 | True | True | 0 |

## Order analysis (descriptive, different problems in each half)

| Lane | Stage | Half | First /25 | Final /25 | Mean attempts |
|---|---|---|---|---|---|
| A | 1 | first25 | 17 | 23 | 1.8 |
| A | 1 | last25 | 15 | 22 | 1.96 |
| A | 2 | first25 | 17 | 23 | 1.68 |
| A | 2 | last25 | 12 | 23 | 2.12 |
| A | 3 | first25 | 14 | 24 | 1.84 |
| A | 3 | last25 | 13 | 22 | 2.08 |
| B | 1 | first25 | 16 | 22 | 1.96 |
| B | 1 | last25 | 17 | 22 | 2.08 |
| B | 2 | first25 | 19 | 24 | 1.44 |
| B | 2 | last25 | 16 | 20 | 2.12 |
| B | 3 | first25 | 19 | 24 | 1.4 |
| B | 3 | last25 | 14 | 21 | 2.04 |
| C | 1 | first25 | 18 | 22 | 1.76 |
| C | 1 | last25 | 17 | 23 | 1.76 |
| C | 2 | first25 | 15 | 22 | 1.76 |
| C | 2 | last25 | 16 | 21 | 2.16 |
| C | 3 | first25 | 15 | 22 | 2.0 |
| C | 3 | last25 | 18 | 22 | 1.76 |

First and last halves contain different fixed-order problems. A difference cannot establish a learning effect without controlling task difficulty.

## Learning-store exposure

| repetition | queries | matched_queries | feature_queries | queries_with_prior_repetition | problems_with_prior_same_problem | error_fix_queries_with_earlier_problem_same_rep |
|---|---|---|---|---|---|---|
| 1 | 77 | 65 | 68 | 0 | 0 | 8 |
| 2 | 83 | 81 | 71 | 79 | 42 | 5 |
| 3 | 89 | 88 | 73 | 87 | 47 | 8 |

| repetition | boundary | total | feature | error_fix |
|---|---|---|---|---|
| 1 | before | 0 | 0 | 0 |
| 1 | after | 124 | 65 | 59 |
| 2 | before | 124 | 65 | 59 |
| 2 | after | 243 | 123 | 120 |
| 3 | before | 243 | 123 | 120 |
| 3 | after | 359 | 179 | 180 |

Earlier-problem error/fix counts above count queries containing at least one returned, absolute-path-attributable earlier-problem entry in the same stage; they are lower bounds because relative source paths may be ambiguous. Retrieved does not mean applied or causally helpful.

Feature entries are compiler-harvested documentation, inserted after parsing before later compilation checks; they carry no evaluator pass status. Error/fix entries indicate compiler failure followed by compiler success, not behavior validation. The external evaluator does not promote/delete store entries. Review learning/worsened-cases.md for 13 regressions: current failed-candidate self-retrieval, duplicate-looking paths, missing successful history, and correct advice ignored. Some improvements (joiner/thermostat) are consistent with useful advice, but no counterfactual demonstrates benefit.

## Interpretation boundaries

- First pass means first evaluated candidate after up to two bounded local artifact-completion followups; it is not necessarily the first raw output. Repairs count subsequent black-box evaluated candidates, capped at four.
- Local artifact validation was NOT simulator-symmetric: ARCH check/build plus top-name check for A/C; local Icarus compilation for B. The later proposal to run all generated SV through pinned Icarus was not applied.
- A starts empty once, then persists across stages. r2/r3 may retrieve earlier solutions to the exact same problem. This differs from independent runs and from strictly cross-problem-only retrieval.
- A has higher final success but no overall first-pass or repair-count advantage. B uses fewer reported tokens. No causal advantage of ARCH, MCP, or the learning store follows from these aggregates alone.
- Run artifacts contain historical archived_* fields. Do not mistake those for current v51 scores; use gate status in final.json or normalized tables/cases.csv.
- Original results.csv attempts column follows driver repair-count convention. Normalized tables explicitly separate evaluated_attempts and repairs.
- Proposed compiler insertion deferral, validation-aware retrieval, feature disabling, relevance filtering and new preflight changes are not incorporated. No post-hoc diagnostic rerun is substituted into v51.
- Per-case outcomes are paired across the same problems; 450 cases are not 450 independent problem samples. No statistical-significance claim is supplied.

See 00-stack.md, 20-harness-and-provenance.md, and REVIEWER_HANDOFF.md.

## Frozen reference document token counts

Measured with tiktoken 0.14.0, encoding_for_model("gpt-5-mini") = o200k_base. Counts exclude message wrappers and tool definitions.

| Document | Tokens |
|---|---:|
| ARCH reference card | 22,628 |
| Full ARCH specification | 123,275 |
| ARCH SKILL.md | 1,399 |
| SystemVerilog style guide | 19,527 |

These standalone file counts do not establish full-document inclusion on every attempt. Do not add them to measured generation usage, which already accounts for actual inputs.

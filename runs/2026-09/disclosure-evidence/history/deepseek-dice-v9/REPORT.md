# Corrected dice protocol v9

Fresh dice-only replacement for the v8 DeepSeek pilot: A/B/C, three generation repetitions each, five evaluator seeds, initial generation plus four repairs. Same DeepSeek Flash/high settings, pinned ARCH compiler, model metadata, and tool restrictions as v8. A uses a new empty private learning store for each dice trial; these standalone replacements do not inherit the preceding problems from the original A pilot, which limits comparison with an in-sequence A rerun. A full run should use this corrected contract from its start.

The corrected public-port test drives reset_n and requires asynchronous reset to zero, per-rising-edge counting 1 through 6 with wrap, and hold when idle. Reset is the explicit exception to the 1..6 range; initial idle remains zero until rolling begins. Public timing details are disclosed identically to ARCH and SV in public-contract.md. No internal state, DICE_MAX, or extra reset port is accessed. Only the dice harness file changes in the dataset; only the dice prompt receives the added contract.

Validation: two independent storage arrangements pass all five seeds; seven faulty variants fail all five seeds (constant 0/1, reset to 1, synchronous-only reset, wrap at 7, counting while idle, clearing on release). See validation-results.json. All 44 unit tests pass, including scope and identical-contract checks.

Original v8 results are retained. They are superseded for dice in the corrected comparison. summarize_corrected.py combines other completed v8 problems with completed v9 dice replacements; pending replacements are excluded rather than filled with old scores. It writes corrected-summary.json. Raw run costs, including superseded generations, remain separate from the corrected-score trajectories.

Status: batch-status.json and per-lane logs. No full 50-problem run has been launched by this change.

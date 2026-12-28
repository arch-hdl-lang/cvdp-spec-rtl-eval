# DeepSeek saved initial-candidate evaluator replay

State: complete. No model calls, regeneration, or repairs. ARCH 0.72.2, five seeds per case, frozen v31 evaluator and dataset. Original candidates and reports preserved.

| Lane | Completed | Original first pass /150 | Divider-corrected baseline /150 | Replay passes so far | Improvements | Regressions |
|---|---:|---:|---:|---:|---:|---:|
| arch-full | 150 | 120 | 119 | 128 | 9 | 0 |
| sv-symmetrized | 150 | 124 | 124 | 132 | 8 | 0 |
| arch-noretrieval | 150 | 120 | 118 | 128 | 10 | 0 |

Changes compare the same initial source against the divider-corrected baseline. Protocol changes are listed in protocol-changes.json. Partial replay totals must not be compared directly against full baseline totals. Repair counts and final repaired success rates are not estimated by this replay.

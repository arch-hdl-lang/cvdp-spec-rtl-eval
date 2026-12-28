# DeepSeek saved repair-sequence replay

State: complete. Same frozen evaluator and dataset as initial replay v33 (no packed-array adapter). No model calls or source edits.

| Lane | Completed /150 | First pass | Final pass so far | Repairs so far | Historical repairs /150 |
|---|---:|---:|---:|---:|---:|
| arch-full | 150 | 128 | 150 | 26 | 38 |
| sv-symmetrized | 150 | 132 | 149 | 20 | 35 |
| arch-noretrieval | 150 | 128 | 150 | 27 | 42 |

Initial passes are reused from the completed 450-case v33 replay. Remaining saved candidates are evaluated in original order, stopping at the first five-seed pass. Restoring-divider sequences come from v12, matching the corrected baseline. Missing candidates retain their missing verdict and consume their historical repair slot. No unsaved repairs are invented. Partial repair totals must not be compared to complete historical totals.

These are corrected counts along historical repair paths, not a fresh model run under corrected feedback. Active mini run and all earlier reports remain unchanged.

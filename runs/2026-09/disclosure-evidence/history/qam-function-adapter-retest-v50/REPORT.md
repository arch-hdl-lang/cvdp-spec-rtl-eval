# QAM packed-array function-argument adapter retest

Source: v50 lane C, repetition 1, QAM mapper initial candidate (unchanged).
The diagnostic evaluator is the frozen v50 evaluator plus the packed-array read adapter; no other evaluator changes.

- Original SV: Icarus rejects nested variable packed-array selections in `map2bits` arguments.
- Adapted SV: Icarus compilation succeeds.
- Five-seed evaluator: simulation reached; all five seeds fail behavior checks.
- Example mismatch: Q output [-1, -2, -3], expected [-3, -2, -1].
- Three adapter regression tests pass, covering read-only function argument dispatch, X preservation, idempotence, unsafe-call exclusions, and existing direct assignments.
- All running v50 frozen input hashes verified unchanged.

The working evaluator contains this adapter for the next snapshot. Do not overwrite the running v50 evaluator or replace its official results with this diagnostic replay.

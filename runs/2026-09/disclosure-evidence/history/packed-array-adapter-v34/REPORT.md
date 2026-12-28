# Packed-array read adapter v34

Implemented in the shared evaluator's simulation-copy path, equally for ARCH and direct SystemVerilog lanes. Canonical candidate sources remain unchanged. Active v32 mini benchmark and v33 DeepSeek replay pin checks passed unchanged; neither run silently adopts this revision.

## Supported rewrite

A module-scope four-state logic/reg/wire two-dimensional packed array with a simple single-name declaration can have reads a[index][constant selection] lowered to an automatic helper(a[index]). The helper accepts a one-dimensional logic argument with the original inner range and returns the selected bits. Constant selections may use recognized module parameters; indexed +:/-: widths are preserved. Supported read locations are direct assignment RHSs and complete case/casez/casex selectors. Function arguments, lvalue writes, macro-containing modules, shadowed names, two-state arrays and other unrecognized forms are left unchanged. No global packed-to-unpacked conversion occurs.

## Validation

- All 68,792 input vectors across N=2,4,6,12,16: original vs rewritten RTL equivalent under Verilator; rewritten output vectors match the exact benchmark Icarus image byte-for-byte after filtering simulator banners. N=2 and N=4 input spaces exhaustively enumerated; larger sizes use deterministic pseudorandom vectors.
- Four-state data, unknown indices and out-of-range indices agree with an independent one-dimensional intermediate under host Icarus.
- Idempotence, write-context exclusion, dynamic-width exclusion, side-effecting-index exclusion, comments, shadowed identifiers and two-state exclusion checked.
- Untouched initial C QAM ARCH candidate replayed on five evaluator seeds: original constant-index elaboration errors disappear. Functional tests still fail, as expected, because this adapter preserves the original reversed output packing. This is not counted as a benchmark pass.

This conservative lexical adapter is not a full SystemVerilog parser; unsupported expressions retain the original diagnostics. Tests, before/after snapshots, diff, simulation outputs, and replay logs are preserved here. No LLM calls were made.

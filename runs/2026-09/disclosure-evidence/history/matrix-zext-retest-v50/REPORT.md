# Matrix multiplier compiler correction

Compiler commit: `165841f1` (isolated `codex/concat-literal-sizing` worktree).

The saved v50 lane C repetition 3 final matrix multiplier candidate fails all five seeds under the old compiler. With the corrected compiler it passes seeds 1–5. The ARCH source is byte-for-byte unchanged.

Root cause: `.zext<N>()` emitted a SystemVerilog `$unsigned` around widening arithmetic. This creates a self-determined expression context, causing multiplication to lose the upper product bits before zero-extension. The fix evaluates direct addition, subtraction, and multiplication receivers at their ARCH width before converting to unsigned and extending to the destination width.

Validation: parameterized Icarus regression covering multiplication, addition, subtraction, signed product zero-extension, and wrapping multiplication; two pipeline resize regressions; existing arithmetic slice-width regression in both Icarus and Verilator; five-seed benchmark replay.

This is a diagnostic correction, not an edit to the frozen v50 score or active run inputs. No model repair was needed for this candidate. No claim is made about other candidates not replayed with this compiler.

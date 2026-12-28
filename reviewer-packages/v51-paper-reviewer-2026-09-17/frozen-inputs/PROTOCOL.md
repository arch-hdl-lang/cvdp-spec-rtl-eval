# v51 cumulative learning benchmark

GPT-5 mini 2025-08-07, high effort. Same 50 problems and order as v50.
Three repetitions per lane, seeds 1–5 per evaluated candidate, at most four
repairs, unchanged bounded artifact-completion rule and complete cumulative
feedback. All candidates freshly generated. No human diagnostic RTL corrections
or prior-run stores are imported.

A uses ARCH + MCP with one initially empty private learning store, accumulating
across r1, r2 and r3 sequentially. Both default error/fix and feature retrieval
are available. Full store snapshots and hashes are recorded before and after each
repetition. Every MCP query/result is in attempt traces; usage and repairs are
recorded. These repetitions are repeated-task learning stages, not independent
samples. B is SV; C is ARCH with no MCP or learning. Fresh model sessions remain
per evaluated attempt in every lane. Lanes run concurrently; repetitions within
each lane run sequentially.

Compiler 165841f187ae6c26349ee59b23b4b63bc8ecf60d includes advice-filter fixes,
feature lookup, module-closing diagnostics and arithmetic widening. Evaluator
includes packed-read adapters (compound expressions and known input functions)
and non-crashing cascaded-adder assertion messages. Dataset otherwise unchanged
from v50. Documentation is pinned with the compiler. No new reset/timing rules
or human fixes for jitter, divider, Hebbian, or TTC are injected.

Local simulation has bounded runtime, waveform suppression, a per-file limit,
and end-of-attempt worker cleanup. Worker Git roots are isolated from this repo.
Durable worktree and reports are separate from v50 and Claude runs. Shared
~/.arch/learn is never used. Interpret improvements as combined tooling plus
learning changes; no causal learning-store claim without a fresh-store control.

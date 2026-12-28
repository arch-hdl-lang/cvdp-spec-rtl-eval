# Icarus qualified-if compatibility replay

The evaluator now removes unique, unique0, and priority immediately before if
from temporary simulator RTL for all lanes. Canonical candidate sources and RTL
remain unchanged. Comments, strings, escaped identifiers, case qualifiers, and
line positions are preserved. Normal if/else execution is preserved, but runtime
uniqueness/completeness checks associated with the qualifiers are not performed.

Scanned all 135 original first attempts. Five candidates contained qualified if.
Exact saved sources were replayed on seeds 1–5 without model calls:

| Lane | Round | Problem | Replay |
|---|---|---|---|
| A | 2 | Data-width converter | Pass 5/5 |
| A | 3 | Morse code | Pass 5/5 |
| C | 1 | Perceptron | Pass 5/5 |
| C | 2 | 64b66b encoder | Pass 5/5 |
| C | 2 | Packet controller | Fail 5/5; unsized concatenation operands still prevent Icarus compilation |

Replay-adjusted first-pass counts: A 28/45 (original 26), B 27/45 (unchanged),
C 25/45 (original 23). This is a compatibility replay, not a fresh experiment.
Original pilot reports and pins are preserved. Future launch preflights must
explicitly pin the revised evaluator hash in revision.json; existing v26 pins
intentionally reject this changed evaluator rather than silently mixing protocols.

No API cost. Before/after evaluator snapshots and per-seed logs are stored here.

# Reset-related repair audit

Scope: saved round-1 attempts in GPT-5 mini v32 lanes A/B/C and available v40 lane A attempts at audit time. Scanned repair responses, source reset changes and evaluator failures; inspected relevant frozen specifications and reset stimulus. Not an audit of all older DeepSeek runs.

## Confirmed harness assumption: Fibonacci
Specification gives active-high reset but does not specify synchronous versus asynchronous. Original harness uses a 2 ns pulse against a 10 ns clock; subsequent reset can miss all rising edges. B v32 repair 2 and C v32 repair 2 changed to asynchronous reset and passed. A v40 final remains synchronous and fails.

Isolated replay: unchanged A v40 final source with only harness reset stimulus changed to assert at a falling edge, hold through a rising edge, and release at the following falling edge passes all five seeds. No official input or result changed. See fibonacci-clocked-reset/gate/SUMMARY.md.

## Misdiagnosed reset failure: TTC lane C v32
Repair 1 changed Sync to Async, but still failed reset register 4. The match flag incorrectly latched when count and match were both zero despite timer disabled. Repair 2 gated match detection on enable and passed. Synchronous-reset version of repair 1 still fails the same assertion; the final candidate with synchronous reset passes all five seeds, confirming async is unnecessary. See ttc-final-sync/gate/SUMMARY.md.

## Implementation errors, not demonstrated harness reset defects
Load-store: explicit asynchronous active-low reset; initial A v40 chose active-high. Performance counters: explicit asynchronous reset; A initially chose synchronous. Bus arbiter, 64b66b encoder, decode-firstbit and stopwatch explicitly require asynchronous reset/cleared outputs; their reset-related repairs address missing or incorrect RTL reset behavior.

## Explicit synchronous reset checks
AXI upscale holds reset across clocked steps. Palindrome holds reset for five rising edges. PRBS holds reset for five clock cycles. These do not reproduce the missed-clock Fibonacci issue. Clock-jitter stimulus also clocks the design during reset. This does not certify every other aspect of these harnesses.

No frozen benchmark files changed. Probes use private report/candidate directories and disable learning-store access.

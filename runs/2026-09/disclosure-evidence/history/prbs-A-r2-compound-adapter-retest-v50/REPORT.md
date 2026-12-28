# PRBS packed-read adapter retest

Adapter commit: `2cf31cc0`. Frozen v50 compiler and harness; unchanged A repetition 2 attempt 1 ARCH candidate.

Icarus compilation now succeeds. Five-seed evaluation reaches behavioral checks but fails all five seeds. No packed-array constant-index diagnostics remain.

Five adapter regression tests pass, including four-state feedback simulation, idempotence and preservation of writes/unknown calls/side-effecting indices. Official run inputs and scores remain unchanged.

Representative behavioral feedback:

- AssertionError: Mismatch at cycle 0: Expected 00101010, Got 01111111
- AssertionError: No error expected, but error detected at cycle 1
- AssertionError: Mismatch at cycle 0: Expected 10101010, Got 11111111

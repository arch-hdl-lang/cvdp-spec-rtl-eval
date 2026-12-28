# PRBS lane A repetition 2 audit

All initial/four repair candidates compiled but failed simulation. B/C v32 repetition 1 also exhausted repairs.

Initial candidate performed only one LFSR step per clock and sliced the state rather than producing WIDTH successive feedback bits. Repair 1 removed required output reset, introducing X; repair 2 restored reset without fixing the algorithm. Repair 3 finally unrolled WIDTH steps but used different taps, serial-bit selection and packing. Repair 4 changed registered output to combinational, retaining these algorithm differences.

The frozen harness represents state as an MSB-first Python list. Its list indices POLY_TAP-1 and POLY_LENGTH-1 correspond to packed-vector indices POLY_LENGTH-POLY_TAP and 0. It outputs each newly computed feedback bit into bit i (LSB-first) then shifts right/inserts feedback at MSB. A instead used packed indices POLY_LENGTH-1 and POLY_TAP-1, sampled the old LSB, and packed MSB-first.

The prose requires WIDTH steps, synchronous reset to all ones, right shift with feedback inserted at MSB and registered output latency. Exact positional numbering and output packing are less explicit; a common public pseudocode contract would remove those ambiguities without giving a lane-specific hint.

Controlled evaluator replay: copied attempt_04 (repair 3), preserving registered output and synchronous reset. Changed only tap index, feedback operand and selected/packed output bit. All five seeds pass the existing evaluator (including its parameter sweep). See gate/SUMMARY.md. No model calls, official scores, frozen inputs or learning stores changed.

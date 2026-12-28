# Harness audit and saved-candidate replay (v13)

Seven audited problems, all three original generation repetitions in all three lanes, five identical simulator seeds: **63 initial candidates / 315 evaluations**. These are simulator replays of unchanged saved RTL; no model calls, new generation, repair, or learning-store writes were made. Original reports remain unchanged.

## Initial-pass comparison

| Lane | Previous initial passes | Replayed initial composite | Audited seven problems |
|---|---:|---:|---:|
| A | 119/150 | 128/150 | 20/21 |
| B | 124/150 | 132/150 | 20/21 |
| C | 118/150 | 128/150 | 20/21 |

The composite replaces only these seven problems' initial outcomes, retaining v12 divider results and all other original outcomes. It is not a fresh end-to-end run: later A learning history remains unchanged. Do not interpret this as a new final pass rate or subtract old repair counts to invent a corrected repair-efficiency result.

| Problem | A old → replay | B old → replay | C old → replay |
|---|---:|---:|---:|
| 16qam_mapper_0006 | 1/3 → 2/3 | 3/3 → 3/3 | 3/3 → 3/3 |
| 64b66b_encoder_0001 | 1/3 → 3/3 | 3/3 → 3/3 | 2/3 → 3/3 |
| GFCM_0001 | 3/3 → 3/3 | 2/3 → 2/3 | 3/3 → 3/3 |
| convolutional_encoder_0001 | 3/3 → 3/3 | 1/3 → 3/3 | 0/3 → 3/3 |
| decode_firstbit_0001 | 0/3 → 3/3 | 0/3 → 3/3 | 0/3 → 2/3 |
| sync_lifo_0001 | 3/3 → 3/3 | 3/3 → 3/3 | 2/3 → 3/3 |
| ttc_lite_0001 | 0/3 → 3/3 | 0/3 → 3/3 | 0/3 → 3/3 |

## Corrections and evidence

- **64b66b:** drive inputs with the clock low, check output remains unchanged before the next rising edge, then sample settled registered output. Verify asynchronous reset away from a clock edge. This fixes the original sampling race while enforcing the explicitly specified one-cycle register.
- **Convolutional encoder:** remove the private `shift_reg` lookup. Validate history behavior through output bits across deterministic/random inputs and a mid-test asynchronous reset. Public outputs, not a private name, establish correctness.
- **LIFO:** one explicit clock edge per modeled operation, settled reads, correct acceptance based on occupancy before the edge, full/empty checks, overflow, underflow hold and reset/reuse. The original test leaves enables high across extra timers and does not consistently account for those operations. Simultaneous push/pop priority remains untested because the spec does not define it.
- **TTC:** public register-map writes/readback, reads sampled while read-enable remains asserted; counting, hold at match, interval reload, interrupt/status clear and reset are checked. Accepts registered or combinational reads without comparing against private live state at a different time. Read data while read-enable is low is not treated as defined.
- **Decoder:** numeric validity, settled edge sampling, one output per accepted input, invalid-data perturbation, bounded drain and stable observed latency. A controlled B run1 replay changed only `if dut.Out_Valid.value` to `if int(dut.Out_Valid.value)` in the original test and turned failure into pass. Actual runtime trace: `VALID_TYPE=LogicArray BOOL=True INT=0`. The old test exited its wait on a zero validity value. The spec does not provide an unambiguous total latency equation combining all register parameters; recorded latencies are diagnostics, not a new latency specification. The new test preserves the original intended valid-driven behavior.
- **Clock switch:** retain the original positive-edge handoff deadline test and add full-source-pulse integrity checks with synchronous clocks and source-synchronous select changes. B run3's initial design has clean pulses but misses the stated deadline; its repair meets the old check but truncates a 20 ns high pulse to 16 ns. Pulse-only exploratory results are excluded from scores. B's initial failure is not excused as harness noise.
- **16QAM:** remove the hierarchical `ERROR_THRESHOLD` lookup and use an external threshold of 1. All nine saved initial candidates independently implement value 1; only its public visibility differs. The spec mentions this as an example name, not a required public parameter. Existing parameter sweep and bit/error comparisons are retained. This is a documented common-value evaluation assumption; it does not establish that any arbitrary future threshold choice violates the original prose.

## Remaining initial failures

- A run2, 16qam_mapper_0006: AssertionError: assert LogicArray('00111110', Range(7, 'downto', 0)) == '11100011'; AssertionError: assert LogicArray('0111011100111110', Range(15, 'downto', 0)) == '1110001101110111'
- B run3, GFCM_0001: AssertionError: Glitch detected, clkout is 1
- C run1, decode_firstbit_0001: AttributeError: 'cvdp_copilot_decode_firstbit contains no child object named Clk'

## Saved final repairs: separate diagnostic

The final saved candidates for the six non-QAM problems were also checked once (seed 1; 54 candidates). Five fail the revised tests: A run2/run3 and C run2 encoder repairs removed the required output register; C run3 LIFO repair returns the wrong popped item; B run3 clock-switch repair truncates a pulse. These are existing repairs, not newly generated designs. The original initial candidates are preferable for the encoder and LIFO cases. B's clock switch still requires a genuine repair satisfying both constraints.

Decoder final repairs have a different observed latency from most initial candidates. This replay verifies valid-associated functional behavior but does not bless a one-cycle implementation of the ambiguous parameterized latency contract.

## Validation and reproducibility

`validation/results.json` records 16 positive/negative controls, all with expected outcomes: working candidates pass; combinational encoder, missing asynchronous reset, wrong LIFO index, incorrect convolutional polynomial, stuck validity, corrupt decoder index, wrong TTC readback, late clock handoff and truncated pulse fail. QAM's existing A run2 mapping defect continues failing while correct candidates pass.

The frozen protocol starts from v12, retaining the earlier divider correction. `protocol/manifest.json` records original/replacement test hashes; every authoritative replay stores candidate and harness hashes plus complete simulator output. `build_protocol.py`, `replay.py`, `replay_clock_contract.py`, `validate.py`, `probe_decoder.py` and this report generator are included. `pilot-replays`, `pulse-only-replays` and `decoder-cause` are diagnostics and are not score inputs. The existing pinned Icarus container and assertion-disabled setting are preserved; automatic assertion support was not enabled.

No model regeneration or corrected repair loop was run. Before the next full benchmark, make the decoder total-latency contract explicit and retain the distinction between saved-candidate reevaluation and a fresh run with new learning history.

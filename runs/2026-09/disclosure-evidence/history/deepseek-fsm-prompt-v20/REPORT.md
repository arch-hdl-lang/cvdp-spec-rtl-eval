# FSM prompt clarification

Prepared an isolated v20 configuration for future runs. One fresh thermostat generation completed; no historical report changed.

Both A and C now explicitly prefer the first-class ARCH fsm construct when the specification requires an FSM. A manual state register is identified as an alternative, not use of that construct. Choosing it requires an explicit required-behavior/timing limitation or compiler limitation, supported by documentation or a diagnostic. Icarus rejection of generated SVA is excluded as a sufficient reason.

Changed top-level module wording to top-level ARCH construct that emits the required SV module. Limited plain-module guidance to combinational or enable/hold datapaths without distinct control states. Removed duplicate/conflicting construct-selection sentences from the embedded ARCH task wrappers, leaving the preference once per assembled prompt. Other portability guidance remains unchanged.

Validated assembled A/C prompts for all50 problems (100 prompts): exactly one clarified preference, no old conflicting selection sentences. All hardware specification and evaluation-contract text is unchanged, as are laneB prompts and the evaluator dataset. Preview files show the final thermostat prompts. Existing pinned compiler, refreshed private MCP and learning-store isolation are retained.

## Thermostat rerun

DeepSeek Flash/high, lane A, fresh private store: **PASS on all five seeds, zero evaluator repair rounds**. Generation/local checks245.3 seconds; evaluation3.2 seconds. The final source uses `fsm thermostat`, preserving the first-class construct through local Icarus compatibility testing and benchmark evaluation. Shared learning-store fingerprint unchanged.

Compared with v19, the new candidate uses the first-class fsm and passes the cooling-bit mapping that previously failed. This is one fresh sample with a changed prompt, not proof that fsm use caused functional correctness or an estimate of pass-rate improvement. Per-attempt artifacts are in runs/arch-full/run1/cvdp_copilot_thermostat_0001.

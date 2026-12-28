# Lane A restoring divider fresh initial generation

DeepSeek Flash/high, fresh private store, clarified v20 FSM prompt: **FAIL on all five seeds**, zero evaluator repairs. Generation/local checks384.6 seconds; evaluator14.1 seconds (about6.6 minutes). Shared learning-store fingerprint unchanged.

The candidate uses `fsm restoring_division` with Idle/Calc states. It emits a one-cycle valid pulse, but performs WIDTH iterations and declares completion at WIDTH for every parameter value. The supplied specification requires WIDTH+1 for non-power-of-two WIDTH. The evaluator therefore observes valid one cycle early (e.g. WIDTH3: cycle3 instead of4). The source comments explicitly choose WIDTH steps with no extra state; the missing conditional completion delay is already present in ARCH, not introduced by the compiler.

B's earlier passing implementation explicitly handled the power-of-two distinction. First-class FSM selection now works in this sample, but does not enforce the natural-language timing requirement. No evaluator repair or candidate mutation was performed. Historical scores remain unchanged.

The worker also created a small syntax probe at /tmp/resize_probe.arch outside its requested sandbox. This is a recorded workspace-scope deviation; it was not historical benchmark data or evaluator feedback. The final benchmark candidate and evaluation artifacts are under runs/arch-full/run1/cvdp_copilot_restoring_division_0001.

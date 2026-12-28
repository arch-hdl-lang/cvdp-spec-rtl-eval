# Lane A thermostat fresh initial generation

DeepSeek Flash/high: **FAIL on all five seeds**, zero evaluator repair rounds. Generation/local checks192.9 seconds; evaluation3.3 seconds. Same configuration as v18, fresh isolated A store and updated MCP. Shared learning-store fingerprint unchanged.

The candidate is a plain module with state_r and fault_r registers. It queried MCP fsm syntax and called its implementation an FSM in prose, but did not use the first-class ARCH fsm construct.

It retains the seven public states, avoiding the earlier eighth ERROR state. The current first observed failure is different: the source maps feedback[2] to COOL_FULL and feedback[0] to COOL_LOW. The supplied spec says feedback[0] is full hot and feedback[2] is low hot. On the full-hot test the evaluator expects6 (COOL_FULL) but receives binary100=4 (COOL_LOW). The comments repeat the same reversed interpretation. This is a source-level specification mismatch, not a demonstrated compiler error. Other behavior is not established by a test that stops at this first failure.

No repair or diagnostic mutation was run. Historical scores remain unchanged. The fresh attempt source, stream and gate logs are under runs/arch-full/run1/cvdp_copilot_thermostat_0001.

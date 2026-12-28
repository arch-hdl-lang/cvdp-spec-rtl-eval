# GPT-5 mini full benchmark v32

Frozen v31 compiler, MCP bridge, prompts, reference documents, and evaluator. GPT-5 mini 2025-08-07, high reasoning, ARCH 0.72.2.

50 problems × 3 fresh generation repetitions × 3 lanes = 450 trajectories. Each evaluator attempt runs five simulator seeds; at most four repairs per trajectory. Lanes run concurrently; one problem at a time within each lane. Every repair session receives cumulative numbered evaluator feedback.

A: ARCH with MCP and cumulative private learning within each repetition. Each repetition starts empty. B: SystemVerilog. C: ARCH without retrieval. No pilot candidates, feedback, or stores imported. Private worker homes and all outputs live here; the user's shared learning store is not used.

run-plan.json freezes scope and settings. input-pins.json records the setup hashes. batch-status.json holds live progress; summarize.py refreshes summary.json. All prior reports remain unchanged.

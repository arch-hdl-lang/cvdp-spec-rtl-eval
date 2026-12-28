# GPT-5 mini 15-problem A/B/C experiment — prepared

Prepared only; no model calls or benchmark workers launched.

`gpt-5-mini-2025-08-07`, high reasoning, 15 problems × 3 independent fresh
generations × 3 lanes = **135 trajectories**. Each trajectory permits four
repairs; each candidate is tested with five simulator seeds. Each attempt has
a 30-minute timeout. Three lanes run concurrently; within a lane, problems and
generation repetitions run sequentially in the canonical manifest order.

A uses ARCH plus all 19 MCP functions through the verified eager-function
bridge. A's learning store starts empty for each repetition and accumulates
across its 15 problems. B generates SV without MCP; C generates ARCH without
MCP or retrieval. All lanes use Codex 0.142.5 app-server, fresh ephemeral sessions,
disabled memories, and private HOME/CODEX_HOME. No historical solutions or
learning data imported. The three problems already used in the small pilot
are regenerated; their old results do not count here.

Worker root: `/Users/shuqingzhao/github/task5-gpt5-mini-workers-v26`.
Prompts, reference documents, compiler, MCP server, corrected harness, and full
numbered repair feedback are unchanged from the completed mini v25 pilot.
The shared home learning store is never a destination for experiment learning.

Selected problems (the previously prepared v22 set):

1. 64b66b encoder
2. Caesar cipher
3. Clock divider 0003
4. Convolutional encoder
5. Data bus controller
6. Data width converter 0003
7. DBI
8. Factorial
9. Matrix multiplier
10. Morse code
11. Moving average
12. Packet controller
13. Perceptron
14. TTC lite
15. Vending machine

Budget estimate: **$15–30 API cost**. The nine-trajectory mini pilot finished at
$1.06282385; simple 15× scaling gives $15.94. Problem difficulty and repair count
may change actual spend; this is not a hard spending cap.

Read-only preflight verifies all 45 initial problem/lane prompts, complete spec
inclusion, model/effort, compiler and MCP paths, key-file permissions, and pinned
input hashes. It neither reads the key value nor makes model calls. Input pins
cover the installed CLI and compiler plus local prompts, protocol, tools, and
shared evaluator sources. Changed inputs cause launch to fail rather than drift.

To launch explicitly:

```sh
python3 /private/tmp/task5-deepseek-cvdp/runs/2026-09/gpt5-mini-15-high-v26/start.py --launch
```

After launch: `batch-status.json` holds job status; `summary.json` holds completed
results. Original per-attempt app-server events and MCP results remain auditable.

The model's May 2024 knowledge cutoff does not prove that CVDP was absent from
training or establish an expected winner. General SV familiarity can benefit B.
The comparison measures observed first-pass success, repair success, tool usage,
token consumption, and cost under these fixed conditions.

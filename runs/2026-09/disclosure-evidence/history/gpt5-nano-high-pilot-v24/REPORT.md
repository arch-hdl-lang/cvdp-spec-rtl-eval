# GPT-5 nano high-effort A/B/C pilot

Pinned `gpt-5-nano-2025-08-07`, high reasoning, same three problems as medium v23:
Caesar cipher, factorial, vending machine. One fresh generation per lane/problem,
up to four repairs, five simulator seeds per candidate, 30-minute attempt timeout.
Three lanes concurrent; problems sequential within each lane.

All lanes now use the same installed Codex CLI 0.142.5 through its app-server
interface. A alone receives the 19 unchanged ARCH MCP tools as eager dynamic
functions. Every attempt has an ephemeral session and private HOME/CODEX_HOME,
with memories disabled. A starts with an empty private store and accumulates
learning only within this pilot. No medium-pilot candidates or stores imported.

Separate worker root: `/Users/shuqingzhao/github/task5-gpt5-nano-workers-v24`.
The API key remains in the private credential file, read by an auth command.
No key values are copied to prompts, environment snapshots, or logs.

Prompts, reference documents, compiler, MCP server, corrected harness and repair
feedback are copied unchanged from v23. Model reasoning effort is high for all
lanes. Comparison limitation: medium A already used this app-server bridge, but
medium B/C used `codex exec`. Thus the B/C medium-to-high comparison also changes
entrypoint; it is not a perfectly controlled effort-only comparison.

Live status: `batch-status.json`; completed trajectories: `summary.json`.
Token-based costs exclude incomplete trajectories and transport smoke tests.
This small pilot tests feasibility; it cannot establish a robust ARCH advantage.

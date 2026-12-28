# GPT-5 mini high-effort A/B/C pilot

Pinned model: `gpt-5-mini-2025-08-07`. High reasoning, same Codex 0.142.5
app-server transport as nano v24. Same three problems: Caesar cipher, factorial,
vending machine; one fresh generation per lane/problem, up to four repairs,
five simulator seeds per candidate, 30-minute per-attempt timeout.

Three concurrent lanes, sequential problems within each lane. A receives all
19 unchanged ARCH MCP functions through the verified eager-function bridge.
A starts with an empty private learning store. B and C have no MCP or retrieval.
Every attempt has a fresh ephemeral Codex session, private HOME/CODEX_HOME,
and disabled memories. No nano candidates or learning data imported.

Worker root: `/Users/shuqingzhao/github/task5-gpt5-mini-workers-v25`.
Prompts, documents, compiler, MCP server, corrected harness, feedback protocol,
and execution budgets are unchanged from v24. Mini's dated snapshot is marked
deprecated in public documentation; live availability is checked before launch.

Preflight tests require the model to actually create a small file, with and
without MCP; the A test also requires a real `arch_advise` call. Passing this
does not guarantee file delivery on harder hardware tasks. These tests use
separate directories and stores, and are excluded from benchmark results.

Live status: `batch-status.json`. Completed results: `summary.json`.
Token-based cost estimates use $0.25/M uncached input, $0.025/M cached input,
and $2.00/M output, excluding unfinished trajectories and smoke tests.
The API key remains in its private credential file, never in prompts or logs.

This pilot is exploratory; nine trajectories do not establish robust language
or tooling advantages. All prior nano runs are preserved.

Preflight passed: the pinned snapshot was available and wrote files on the first
request both without and with MCP; the latter also invoked real `arch_advise`.
Both files contained an extra trailing blank line. The initial strict-whitespace
checker rejected this; the delivery check was corrected to ignore surrounding
whitespace, without retrying either model request. Exact-whitespace failures are
recorded separately. Hardware evaluation and its assertions were not changed.

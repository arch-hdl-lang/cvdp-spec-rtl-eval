# GPT-5 nano A/B/C pilot

Model: `gpt-5-nano-2025-08-07`, OpenAI Responses API, medium reasoning.

Three problems, one fresh generation per lane, up to four evaluator repairs,
five simulator seeds per candidate. Lanes run concurrently; each lane processes
problems sequentially in the existing canonical manifest order.

- Caesar cipher (`cvdp_copilot_caesar_cipher_0001`)
- Factorial (`cvdp_copilot_factorial_0001`)
- Vending machine (`cvdp_copilot_vending_machine_0001`)

A uses ARCH with MCP and an initially empty private learning store that
accumulates across this pilot. B generates SystemVerilog. C uses ARCH without
MCP or learning retrieval. Every generation and repair uses a fresh ephemeral
Codex session with memories disabled. Full numbered evaluator feedback remains
available to each repair. No historical solutions or learning stores imported.

Copied v22's latest prompts, reference documents, and corrected harness without
content changes. Model catalog preserves the common Codex instructions and tool
configuration, with nano-specific identity, 400k context, reasoning levels, and
reasoning-summary support disabled. Separate worker root:
`/Users/shuqingzhao/github/task5-gpt5-nano-workers-v23`.

API key is read using an auth command from a private credentials file; its value
is not copied into worker environments, prompts, or report files.

Preflight: direct API medium-reasoning/function-call round trip passed; isolated
Codex shell-tool round trip passed; Docker available; compiler/MCP paths exist;
copied prompts/specs/harness are byte-identical to baseline.

Live state: `batch-status.json`. Completed results: `summary.json`.
Costs are token-based estimates at $0.05/M uncached input, $0.005/M cached input,
and $0.40/M output; summaries exclude in-progress trajectories and smoke tests.

This pilot checks infrastructure and basic task feasibility. Nine trajectories
cannot establish a reliable A/B/C performance advantage. Pilot learning data
must not seed any subsequent fresh comparison.

## Compatibility incident

Lane A's first request was rejected because the installed CLI injects native
`tool_search`, unsupported by GPT-5 nano. Disabling legacy feature switches did
not remove it. Alternative tool-mode smoke tests did not verify an MCP call.
These are infrastructure failures, not hardware repair attempts.

An official GitHub Codex v0.114.0 macOS binary was downloaded to a separate
temporary directory for compatibility testing. macOS terminated both execution
attempts with exit 137. The user subsequently reported a malware warning.
No causal determination or false-positive claim has been established. The
downloaded executable and archive were removed; no security bypass was applied.
The installed Codex CLI was never replaced. Further compatibility trials stopped.

## Follow-up: nano can use unchanged ARCH MCP

After the user requested a server-customization investigation, the newer CLI
already bundled in the installed app (0.153.4) was tested without downloading
anything. Omitting deferred tools avoided the rejected API type but did not
give the model usable direct MCP tools; that smoke test failed.

`direct_mcp_smoke.py` then exposed all 19 tool schemas from the unchanged MCP
server as ordinary Responses API function definitions. GPT-5 nano at medium
successfully called `arch_advise`, the bridge relayed the actual MCP call, and
the model consumed the successful result. A private store audit confirmed the
real `advise` command returned 0. Evidence:
`direct-mcp-smoke/arch-full/summary.json`.

This proves model/server compatibility via function calling. It does not yet
fix the Codex benchmark transport or complete Lane A. No server customization
is necessary for this verified path; the remaining change belongs in the client
transport. The diagnostic store is separate from all benchmark stores.

## Lane A transport fix and restart

The original installed CLI (0.142.5, also used by B/C) now runs through its
app-server interface for A. All 19 unchanged ARCH tool schemas are registered
as eager dynamic functions (`deferLoading: false`), relayed to the same MCP
server and isolated store. Codex still supplies the model loop, shell, and file
tools. MCP function names use their original short names because Codex reserves
the `mcp__` prefix. Server instructions are supplied as developer instructions.
Private HOME/CODEX_HOME and disabled memories remain in place; the fresh
app-server thread is ephemeral. The raw notifications and actual MCP results
are saved alongside normalized driver events and token usage.

The integrated smoke test verified both `arch_advise` and a native shell call:
`bridge-smoke/arch-full/summary.json`. No compiler/server/harness changes made.

A's failed infrastructure-only run is preserved in `infrastructure-attempts/`;
its restart begins with an empty store. Track the restart using
`lane-A-retry-status.json` and `lane-A-retry.log`. The original `batch-status.json`
retains the old A failure while continuing to track the untouched B/C jobs.
This transport difference must be disclosed in pilot comparisons; a later
controlled rerun should use the same app-server transport for all three lanes.

B completed: 2/3 final passes, 0/3 initial passes, eight total evaluator repairs.
Caesar cipher passed after one repair; factorial after three; vending machine
failed after four. Estimated B cost: $0.05969616. C was still running when A
was restarted; consult current artifacts for its eventual outcome.

#!/usr/bin/env python3
"""TASK5 Phase 4: write runs/2026-09/10-results.md from the per-run results.csv / final.json files.

Everything in the report is computed from the committed run artifacts; nothing is typed in by hand
except the harness-quality table's prose (section 5), which cites problem ids found in the runs.

Usage: tools/task5_report.py [--out runs/2026-09/10-results.md]
"""
from __future__ import annotations

import argparse
import csv
import glob
import json
import re
import statistics
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RUNS = ROOT / "runs" / "2026-09" / "codex-gpt55"
LANES = [("arch-full", "A", "Arch, full tooling (MCP + learning store)"),
         ("sv-symmetrized", "B", "direct SystemVerilog, symmetrized (verilator lint + style-guide excerpt)"),
         ("arch-noretrieval", "C", "Arch, no cross-problem retrieval")]
REF_TOKENS = {"arch-full": 21889, "arch-noretrieval": 21889, "sv-symmetrized": 19506}   # 00-stack.md, difference method
WATCH = ["cvdp_copilot_perf_counters_0001", "cvdp_copilot_clock_jitter_detection_module_0003"]
TOK = ["tokens_in", "cache_write", "cache_read", "tokens_out"]
TOK_LABEL = {"tokens_in": "input (uncached)", "cache_write": "input (cache write)", "cache_read": "input (cache read)", "tokens_out": "output"}


def load_runs(lane: str) -> list[dict]:
    runs = []
    for rd in sorted(RUNS.glob(f"{lane}/run[0-9]*")):
        if not (rd / "results.csv").exists():
            continue
        rows = list(csv.DictReader((rd / "results.csv").open()))
        finals = {p.parent.name: json.loads(p.read_text()) for p in rd.glob("cvdp_*/final.json")}
        meta = json.loads((rd / "run.json").read_text()) if (rd / "run.json").exists() else {}
        aborted = []
        for f in rd.glob("cvdp_*/attempt_*.aborted-*/result.json"):
            u = json.loads(f.read_text()).get("usage", {})
            aborted.append({k: u.get(k, 0) or 0 for k in ("input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens", "output_tokens")})
        runs.append({"dir": rd, "n": int(rd.name[3:]), "rows": rows, "finals": finals, "meta": meta, "aborted": aborted})
    return runs


def passed(r: dict) -> bool:
    return r["final_multiseed"] != "" and all(x == "pass" for x in r["final_multiseed"].split(","))


def first_passed(r: dict) -> bool:
    return all(x == "pass" for x in r["first_pass_multiseed"].split(","))


def mean(xs):
    return statistics.mean(xs) if xs else float("nan")


def fmt(x, nd=1):
    return "n/a" if x != x else (f"{x:,.{nd}f}" if isinstance(x, float) else f"{x:,}")


def advise_hits(run: dict) -> tuple[int, int, int]:
    """(arch_advise calls, calls whose result cites another problem's sandbox path, problems with such a hit)."""
    order = run["meta"].get("problems", [])
    calls = cites = 0
    probs = set()
    for f in run["dir"].glob("cvdp_*/attempt_*/arch_advise.json"):
        prob = f.parent.parent.name
        for rec in json.loads(f.read_text()):
            calls += 1
            text = str(rec.get("result", ""))
            others = {p for p in order[:order.index(prob)] if p in text} if prob in order else set()
            if others:
                cites += 1
                probs.add(prob)
    return calls, cites, len(probs)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=str(RUNS / "10-results.md"))
    a = ap.parse_args()
    L = []
    w = L.append
    w("# TASK5 Phase 4: CVDP regeneration results (runs/2026-09)\n")
    w(f"Generated {time.strftime('%Y-%m-%d %H:%M %Z')} by `tools/task5_report.py` from `runs/2026-09/<lane>/run<N>/results.csv` "
      "and `final.json`. Stack: `00-stack.md`. Gate: `tools/reverify.py --seeds 1,2,3,4,5` with the undriven-input shim; "
      "a problem passes only if every seed passes. Budget: first pass + at most 4 repairs.\n")
    data = {lane: load_runs(lane) for lane, _, _ in LANES}

    # ── 1. pass counts ────────────────────────────────────────────────────────
    w("## 1. Pass counts per lane and run\n")
    w("| Lane | Run | Problems | First-pass pass | Final pass | Never-passed in this run |")
    w("|---|---|---|---|---|---|")
    never_any = {}
    for lane, tag, desc in LANES:
        runs = data[lane]
        if not runs:
            w(f"| {tag} `{lane}` | — | not run | | | |")
            continue
        for run in runs:
            rows = run["rows"]
            fp = sum(first_passed(r) for r in rows)
            fin = sum(passed(r) for r in rows)
            w(f"| {tag} `{lane}` | run{run['n']} | {len(rows)} | {fp} | {fin} | {len(rows) - fin} |")
        fps = [sum(first_passed(r) for r in run["rows"]) for run in runs]
        fins = [sum(passed(r) for r in run["rows"]) for run in runs]
        w(f"| {tag} `{lane}` | **mean (range)** | | **{fmt(mean(fps))} ({min(fps)}–{max(fps)})** | **{fmt(mean(fins))} ({min(fins)}–{max(fins)})** | |")
        allp = set().union(*[{r["problem"] for r in run["rows"]} for run in runs])
        never_any[lane] = sorted(p for p in allp if not any(passed(r) for run in runs for r in run["rows"] if r["problem"] == p))
    w("")
    for lane, tag, desc in LANES:
        if lane in never_any:
            w(f"- **{tag} `{lane}`, never passed in any run ({len(never_any[lane])})**: " + (", ".join(f"`{p}`" for p in never_any[lane]) or "none"))
    w("")

    # ── 2. tokens / attempts / wall ───────────────────────────────────────────
    w("## 2. Tokens, attempts and wall time per lane\n")
    w("Token counters are normalized Codex JSONL usage fields summed over every gated attempt of a problem "
      "(`tokens_in` = uncached input, `cache_write` = unavailable (n/a), `cache_read` = `cache_read_input_tokens`, "
      "`tokens_out` = output). Dollars are not reported. Wall time = agent wall + gate wall per attempt, summed per problem.\n")
    w("| Lane | Runs | Mean per problem: uncached in / cache write / cache read / out | Total per run (mean): uncached in / cache write / cache read / out | Mean repair attempts | Mean wall s/problem | Reference document tokens (per attempt, mostly cache reads) |")
    w("|---|---|---|---|---|---|---|")
    for lane, tag, desc in LANES:
        runs = data[lane]
        if not runs:
            continue
        rows = [r for run in runs for r in run["rows"]]
        per = [mean([(int(r[k]) if r[k] else float("nan")) for r in rows]) for k in TOK]
        tot = [mean([sum((int(r[k]) if r[k] else float("nan")) for r in run["rows"]) for run in runs]) for k in TOK]
        w(f"| {tag} `{lane}` | {len(runs)} | {' / '.join(fmt(x, 0) for x in per)} | {' / '.join(fmt(x, 0) for x in tot)} | "
          f"{fmt(mean([int(r['attempts']) for r in rows]), 2)} | {fmt(mean([float(r['wall_s']) for r in rows]), 0)} | {REF_TOKENS[lane]:,} |")
    w("")
    w("Interrupted attempts (a `codex exec --json` session that ended in an error before its gate, e.g. the account's usage limit; "
      "set aside as `attempt_NN.aborted-*`, re-issued in a fresh session, excluded from the sums above):\n")
    w("| Lane | Run | Interrupted attempts | Their tokens: uncached in / cache write / cache read / out |")
    w("|---|---|---|---|")
    for lane, tag, desc in LANES:
        for run in data[lane]:
            ab = run["aborted"]
            if ab:
                s = [sum(x[k] for x in ab) for k in ("input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens", "output_tokens")]
                w(f"| {tag} `{lane}` | run{run['n']} | {len(ab)} | {' / '.join(f'{v:,}' for v in s)} |")
    w("")

    # ── 3. A minus C ──────────────────────────────────────────────────────────
    w("## 3. Cross-problem retrieval contribution (Lane A minus Lane C)\n")
    A, C = data["arch-full"], data["arch-noretrieval"]
    if A and C:
        w("| Run | A first-pass | C first-pass | A final | C final | A − C final | A mean attempts | C mean attempts |")
        w("|---|---|---|---|---|---|---|---|")
        diffs = []
        for ra, rc in zip(A, C):
            af, cf = sum(first_passed(r) for r in ra["rows"]), sum(first_passed(r) for r in rc["rows"])
            an, cn = sum(passed(r) for r in ra["rows"]), sum(passed(r) for r in rc["rows"])
            diffs.append(an - cn)
            w(f"| run{ra['n']} vs run{rc['n']} | {af} | {cf} | {an} | {cn} | {an - cn:+d} | "
              f"{fmt(mean([int(r['attempts']) for r in ra['rows']]), 2)} | {fmt(mean([int(r['attempts']) for r in rc['rows']]), 2)} |")
        w(f"| **average** | | | **{fmt(mean([sum(passed(r) for r in ra['rows']) for ra in A]))}** | "
          f"**{fmt(mean([sum(passed(r) for r in rc['rows']) for rc in C]))}** | **{fmt(mean(diffs), 2)}** | | |")
    else:
        w("Not computable yet: " + ("Lane A" if not A else "Lane C") + " has no completed run.")
    w("")

    # ── 3b. Lane A order effect ───────────────────────────────────────────────
    w("## 3b. Lane A: does the learning store help later problems?\n")
    if A:
        w("| Run | First 25: pass rate / mean attempts | Last 25: pass rate / mean attempts | `arch_advise` calls | Calls whose result cites an earlier problem of the same run | Problems with such a hit |")
        w("|---|---|---|---|---|---|")
        for run in A:
            order = run["meta"].get("problems") or [r["problem"] for r in run["rows"]]
            byp = {r["problem"]: r for r in run["rows"]}
            first, last = [byp[p] for p in order[:25] if p in byp], [byp[p] for p in order[25:] if p in byp]
            calls, cites, nprob = advise_hits(run)
            w(f"| run{run['n']} | {sum(passed(r) for r in first)}/{len(first)} / {fmt(mean([int(r['attempts']) for r in first]), 2)} | "
              f"{sum(passed(r) for r in last)}/{len(last)} / {fmt(mean([int(r['attempts']) for r in last]), 2)} | {calls} | {cites} | {nprob} |")
        w("\nA 'hit' is an `arch_advise` tool result (saved per attempt in `arch_advise.json`) whose text names another "
          "problem's sandbox path from the same run; the store starts empty for every run, so such hits can only come "
          "from earlier problems in run order.")
    else:
        w("Lane A has no completed run yet.")
    w("")

    # ── 4. watched problems ───────────────────────────────────────────────────
    w("## 4. `perf_counters_0001` and `clock_jitter_detection_module_0003`\n")
    w("| Problem | Lane | Run | First-pass seeds | Attempts | Final seeds | Result |")
    w("|---|---|---|---|---|---|---|")
    for p in WATCH:
        for lane, tag, desc in LANES:
            for run in data[lane]:
                for r in run["rows"]:
                    if r["problem"] == p:
                        w(f"| `{p[13:]}` | {tag} | run{run['n']} | {r['first_pass_multiseed']} | {r['attempts']} | {r['final_multiseed']} | {'pass' if passed(r) else 'fail'} |")
    w("")

    # ── 5. harness-quality findings ───────────────────────────────────────────
    w("## 5. Harness-quality findings and what the gate does about them\n")
    dd = sorted({r["problem"] for lane, _, _ in LANES for run in data[lane] for r in run["rows"] if r.get("draw_dependent") == "True"})
    w("| Finding | Problems | Effect on an unshimmed run | What the shim / multi-seed gate does |")
    w("|---|---|---|---|")
    w("| Undriven DUT inputs (harness never drives some inputs; Icarus leaves them X) | `data_bus_controller_0001` (root-caused), every harness touched by `input_ports_of` | verdict depends on X-propagation and the harness's own random draws | evaluator drives every never-driven input to 0 at the start of each cocotb test (`inject_input_init`, README 'Documented Compatibility Shims') |")
    w("| Unseeded stimulus (cocotb seeds `random` from the wall clock; `test_runner.py` draws parameters unseeded) | `perf_counters_0001` (archived pass was a lucky draw; the spec miss is real), `data_bus_controller_0001`, `digital_stopwatch_0001`, `packet_controller_0001`, `vending_machine_0001` | a single run is one draw; the same candidate can pass or fail on rerun | `--seed` shim makes every draw a function of the seed; the gate runs seeds 1–5 and passes only if all pass (`draw_dependent` column flags candidates that split) |")
    w(f"| Draw-dependent verdicts observed in the 2026-09 runs | {', '.join(f'`{p[13:]}`' for p in dd) if dd else 'none so far'} | a candidate that passes some seeds and fails others | counted as a failure; listed per run in `results.csv` |")
    w("| Functional disagreement with the harness | `clock_jitter_detection_module_0003` (archived 6/6 fail on re-verification) | independent of the draw | no shim; reported as a failure in every lane |")
    w("")

    # ── 6. commands ───────────────────────────────────────────────────────────
    w("## 6. Commands run, in order\n")
    w("Runs were launched by the Codex coordinator after approval. Times from `run.json`; "
      "driver stops and resumes from `DRIVER_ERROR.txt`.\n")
    w("| Started | Finished | Command | Notes |")
    w("|---|---|---|---|")
    events = []
    for lane, tag, desc in LANES:
        for run in data[lane]:
            m = run["meta"]
            jobs = m.get("jobs", 1)
            cmd = f"`python3 tools/run_lane.py --lane {lane} --run {run['n']}" + (f" --jobs {jobs}" if jobs and jobs > 1 else "") + "`"
            note = []
            de = run["dir"] / "DRIVER_ERROR.txt"
            if de.exists():
                lines = [l for l in de.read_text().splitlines() if l.strip()]
                note.append(f"stopped by a driver error {len(lines)}× (usage limit / error; see DRIVER_ERROR.txt), resumed with `--resume`")
            if run["aborted"]:
                note.append(f"{len(run['aborted'])} interrupted attempts set aside")
            events.append((m.get("started", ""), m.get("finished", ""), cmd, "; ".join(note)))
    for e in sorted(events):
        w(f"| {e[0]} | {e[1]} | {e[2]} | {e[3]} |")
    w("")
    w("Gate per attempt (run by the driver): `tools/reverify.py --lane <arch|direct-verilog> --runtime osvb-docker --seeds 1,2,3,4,5 --jobs 5 --candidate-root <attempt>/candidates --out <attempt>/gate --problems <id>`.\n")

    Path(a.out).write_text("\n".join(L) + "\n")
    print(f"wrote {a.out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

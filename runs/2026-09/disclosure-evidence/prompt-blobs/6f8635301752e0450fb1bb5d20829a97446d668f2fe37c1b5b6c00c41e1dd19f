#!/usr/bin/env python3
"""TASK5 lane driver: regenerate the 50 CVDP problems with Codex CLI / gpt-5.5, one fresh
non-interactive session per attempt, gated by tools/reverify.py --seeds 1,2,3,4,5.

This is the per-attempt form of the archived protocol (prompts/*-codex-run-fullprompt.md),
whose "driver" was the Codex session itself. What is reused unchanged: the per-problem
prompt text (prompts/<lane>.jsonl, re-exported under runs/2026-09/prompts/ with only the
compiler-pin tokens changed), the first-pass + max-4-repairs budget, the black-box rule, and
the evaluator (scripts/evaluate_candidate.py) behind the multi-seed gate (tools/reverify.py).
What is new: each attempt is `codex exec --json` in a disposable sandbox, and the driver — not the
agent — runs the gate and feeds back only the scrubbed black-box result.

Layout (repo):  runs/2026-09/<lane>/run<N>/<problem_id>/attempt_<K>/{prompt.md, stream.jsonl,
                result.json, attempt.json, response.txt, <top>.<ext>, <top>.sv, gate/}
                runs/2026-09/<lane>/run<N>/{results.csv, run.json, learn-home/ (Lane A)}
Sandbox (agent cwd, outside $HOME so no CLAUDE.md ancestor exists):
                $CVDP_SANDBOX_ROOT/<lane>/run<N>/<problem_id>/  — reference docs + candidate only.

Usage:
  tools/run_lane.py --lane sv-symmetrized --run 1 [--problems ID ...] [--jobs 4] [--dry-run] [--resume]
Lanes: arch-full (A), sv-symmetrized (B), arch-noretrieval (C). Lane A is always sequential
(the learning store accumulates in run order).
"""
from __future__ import annotations

import argparse
import csv
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import task5_codex_backend as backend
from task5_feedback import simulation_feedback

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "runs" / "2026-09" / "codex-gpt55"
RUNS = ROOT / "runs" / "2026-09" / "codex-gpt55-numbered-feedback"
EVALUATOR_JSONL = RUNS / "protocol" / "corrected-dataset-v1.jsonl"
EVALUATION_PROTOCOL = "task5-corrected-harness-v1"
STACK = ASSETS / "stack"
PROMPTS = ASSETS / "prompts"
SANDBOX_ROOT = Path(os.environ.get("CVDP_SANDBOX_ROOT", "/private/tmp/cvdp-codex-gpt55-numbered-feedback-2026-09"))

ARCH_HOME = Path.home() / ".local" / "arch-v0.72.2"
ARCH_BIN = os.environ.get("ARCH_BIN", str(ARCH_HOME / "arch-aarch64-apple-darwin" / "arch"))
ARCH_EXPORT = ARCH_HOME / "arch-com-v0.72.2-skill-mcp"          # git archive of tag v0.72.2: skills/ + mcp/
MCP_SERVER = STACK / "arch-v0.72.2" / "mcp" / "arch_mcp_server.py"
MCP_PYTHON = Path.home() / "github" / "arch-com" / "mcp" / ".venv" / "bin" / "python3"
SKILL_DIR = ARCH_EXPORT / "skills" / "arch-programming"
MCP_NAME = "arch-hdl-release-v0722"

MODEL = "gpt-5.5"
EFFORT = "medium"
SEEDS = "1,2,3,4,5"          # the gate's seed list; never written into the sandbox or the prompt
GATE_JOBS = 5
MAX_REPAIRS = 4
ATTEMPT_TIMEOUT_S = int(os.environ.get("CVDP_ATTEMPT_TIMEOUT_S", "1800"))

LANES = {
    "arch-full":        dict(cvdp_lane="arch",           ext=".arch", preamble="lane-A-arch-full.md",        docs="skill",      mcp=True,  learn="store"),
    "sv-symmetrized":   dict(cvdp_lane="direct-verilog", ext=".sv",   preamble="lane-B-sv-symmetrized.md",   docs="styleguide", mcp=False, learn="none"),
    "arch-noretrieval": dict(cvdp_lane="arch",           ext=".arch", preamble="lane-C-arch-noretrieval.md", docs="skill",      mcp=False, learn="off"),
}

REVERIFY_COLUMNS = ["problem", "top_module", "candidate", "archived_first_pass", "archived_final", "archived_passing_attempt",
                    "arch_build_ok", "sim_result", "wall_time_s", "sv_identical", "outcome_changed", "runtime",
                    "seeds", "seed_results", "draw_dependent", "lane"]
EXTRA_COLUMNS = ["first_pass_multiseed", "final_multiseed", "passing_attempt", "attempts",
                 "tokens_in", "tokens_out", "cache_write", "cache_read", "wall_s", "artifact_followups", "initial_raw_artifact", "initial_final_artifact"]

_print_lock = threading.Lock()
STOP = threading.Event()      # set on the first driver error; no further attempt is launched after it


def log(msg: str) -> None:
    with _print_lock:
        print(time.strftime("%H:%M:%S"), msg, flush=True)


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


# ── inputs ─────────────────────────────────────────────────────────────────────

def problems() -> list[dict]:
    return json.loads((ROOT / "manifests" / "cvdp_spec_icarus.json").read_text())["problems"]


def load_prompts(cvdp_lane: str) -> dict[str, dict]:
    out = {}
    for line in (PROMPTS / f"{cvdp_lane}.jsonl").read_text().splitlines():
        if line.strip():
            rec = json.loads(line)
            out[rec["id"]] = rec
    return out


def learn_store_fingerprint() -> dict:
    """Fingerprint of the user's real ~/.arch/learn (must be unchanged by every lane)."""
    d = Path.home() / ".arch" / "learn"
    fp = {"dir": str(d), "exists": d.exists()}
    if d.exists():
        ev = d / "events.jsonl"
        fp["events_size"] = ev.stat().st_size if ev.exists() else None
        fp["events_mtime"] = ev.stat().st_mtime if ev.exists() else None
        fp["pending_count"] = len(list((d / "pending").glob("*"))) if (d / "pending").exists() else None
        fp["index_mtime"] = (d / "index.json").stat().st_mtime if (d / "index.json").exists() else None
    return fp


# ── sandbox + environment ───────────────────────────────────────────────────────

def make_sandbox(lane: dict, sandbox: Path, top: str, candidate: Path | None) -> None:
    if sandbox.exists():
        shutil.rmtree(sandbox)
    sandbox.mkdir(parents=True)
    subprocess.run(["git", "init", "-q", str(sandbox)], check=True)
    if lane["docs"] == "skill":
        dst = sandbox / "arch-programming"
        dst.mkdir()
        shutil.copyfile(SKILL_DIR / "SKILL.md", dst / "SKILL.md")
        shutil.copytree(SKILL_DIR / "references", dst / "references")
    else:
        shutil.copyfile(STACK / "VerilogCodingStyle.md", sandbox / "VerilogCodingStyle.md")
    if candidate is not None:
        shutil.copyfile(candidate, sandbox / f"{top}{lane['ext']}")
        ledger = candidate.parent / "repair_ledger.md"
        if ledger.exists():
            shutil.copyfile(ledger, sandbox / "repair_ledger.md")


def clean_env(lane: dict, lane_name: str) -> dict[str, str]:
    """The agent's environment: the user's login basics, no Claude-session or ARCH-learn state."""
    keep = {"HOME", "USER", "LOGNAME", "SHELL", "TERM", "LANG", "LC_ALL", "TMPDIR"}
    env = {k: v for k, v in os.environ.items() if k in keep}
    env.setdefault("TERM", "dumb")
    env.setdefault("LANG", "en_US.UTF-8")
    path = ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin", "/usr/sbin", "/sbin", str(Path.home() / ".local" / "bin")]
    if lane["docs"] == "skill":
        path.insert(0, str(STACK / "bin"))          # `arch` -> the pinned 0.72.2 binary (lanes A and C)
    env["PATH"] = os.pathsep.join(path)
    # Shell-run `arch` must never write the user's global ~/.arch/learn. Lane A's learning
    # store lives in the MCP server process only (its env re-enables capture under a per-run HOME).
    env["ARCH_NO_LEARN"] = "1"
    if lane["docs"] == "skill":
        env["ARCH_BIN"] = ARCH_BIN
    return env


LEARN_ROUTER = Path(__file__).resolve().parent.parent / 'arch-a-store'

def learning_home(run_dir):
    return run_dir.parent / 'run1' / 'learn-home'


def worker_env(lane, lane_name, run_dir, sandbox, dry_run):
    env = clean_env(lane, lane_name)
    if lane['learn'] == 'store':
        bindir = sandbox / '.lane-bin'
        bindir.mkdir(parents=True, exist_ok=True)
        link = bindir / 'arch'
        if not link.exists(): link.symlink_to(LEARN_ROUTER)
        env['PATH'] = str(bindir) + os.pathsep + env['PATH']
        env['ARCH_BIN'] = str(LEARN_ROUTER)
        env['ARCH_LEARN_HOME'] = str(learning_home(run_dir))
        env['ARCH_LEARN_AUDIT'] = str(run_dir / 'store-audit.jsonl')
    from task5_sim_guard import install
    env = install(env, sandbox, sandbox / 'simulator-audit.jsonl')
    return backend.isolate_env(env, sandbox, dry_run)

def mcp_config(run_dir: Path, sandbox: Path) -> dict:
    learn_home = learning_home(run_dir)
    return {"mcpServers": {MCP_NAME: {
        "command": str(MCP_PYTHON),
        "args": [str(MCP_SERVER)],
        "env": {
            # arch-locked: the pinned binary behind a per-store flock (arch-com's events.jsonl
            # rewrite is not concurrency-safe; parallel tool calls would corrupt the run's store)
            "ARCH_BIN": str(LEARN_ROUTER),
            "ARCH_LEARN_HOME": str(learn_home),
            "ARCH_LEARN_AUDIT": str(run_dir / "store-audit.jsonl"),
            "ARCH_REAL_BIN": ARCH_BIN,
            "ARCH_MCP_WORKSPACE_ROOTS": str(sandbox),
            "HOME": str(learn_home),            # per-run, initially empty learning store: <learn_home>/.arch/learn
            "ARCH_NO_LEARN": "0",
            "PATH": os.pathsep.join([str(sandbox / '.sim-bin'), "/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin"]),
            "VVP_DUMPER": "none",
        },
    }}}


def codex_cmd(lane: dict, attempt_dir: Path) -> list[str]:
    return backend.command(lane, attempt_dir, model=MODEL, effort=EFFORT)


# ── prompt ──────────────────────────────────────────────────────────────────────

SCRUB_PATTERNS = [re.compile(p, re.I) for p in (
    r"seed", r"shim", r"_cvdp_", r"inject_", r"COCOTB_RANDOM", r"RANDOM_SEED", r"reverify", r"candidate-root",
    r"arch advise",   # the gate's compiler must not hint at any learning store
)]


def scrub(text: str) -> str:
    """Black-box feedback: drop any line that could reveal the seed list or the evaluator shims;
    replace scratch paths."""
    out = []
    for line in text.splitlines():
        line = re.sub(r"/(?:private/)?var/folders/\S+?/T/cvdp[_-]\S+?/", "<workdir>/", line)
        line = re.sub(r"/(?:private/)?tmp/cvdp-reverify-\S+?/", "<workdir>/", line)
        if any(p.search(line) for p in SCRUB_PATTERNS):
            out.append("[line withheld by the benchmark driver]")
            continue
        out.append(line)
    return "\n".join(out)


def blackbox_text(reverify_log: str) -> str:
    """Extract runtime errors before truncation; never forward harness source frames."""
    stdout, _, stderr = reverify_log.partition("\n--- stderr ---\n")
    parts = []
    for line in stdout.splitlines():
        line = line.strip()
        if line.startswith("{") and '"id"' in line:
            try:
                d = json.loads(line)
            except json.JSONDecodeError:
                continue
            parts.append(simulation_feedback(d))
            if d.get("status") in ("build_fail", "timeout", "unsupported_harness", "evaluator_error"):
                parts.append(f"[evaluator status: {d['status']}]")
    diag = "\n".join(l for l in stderr.splitlines() if l.strip())
    if diag:
        parts.append("Compiler / evaluator diagnostics:\n" + diag)
    return "\n".join(parts)


def saved_evaluator_feedback(gate_dir: Path, pid: str, seeds: list[str]) -> str:
    sections = []
    for index, seed in enumerate(seeds, 1):
        lp = gate_dir / "logs" / f"{pid}_seed{seed}.log"
        if not lp.exists():
            raise DriverError(f"Missing full evaluator log: {lp}")
        sections.append(f"Evaluation {index}:\n" + blackbox_text(lp.read_text()))
    return "\n\n".join(sections)


def feedback_text(gate: dict, top: str, ext: str) -> str:
    status = gate["status"]
    parts = [f"Result: FAIL ({status})."]
    if status in ("build_fail", "missing"):
        parts.append("The candidate did not get to simulation." if status == "build_fail" else
                     f"No candidate file ./{top}{ext} was found in the sandbox after your previous attempt.")
    log_text = gate.get("log", "")
    if log_text:
        parts.append("Black-box evaluator diagnostics:\n```\n" + scrub(log_text) + "\n```")
    return "\n\n".join(parts)


def build_prompt(lane: dict, rec: dict, attempt: int, feedback: list[str] | None) -> str:
    preamble = (PROMPTS / lane["preamble"]).read_text().rstrip()
    top = rec["toplevel"]
    body = [preamble.replace("<TOP>", top),
            "\n---\n\n# Task\n",
            rec["prompt"].rstrip(),
            "\nBenchmark reset convention (all lanes): Follow the specification's reset polarity and timing. "
            "If reset timing is unspecified, use asynchronous reset. If polarity is unspecified, use "
            "active-high reset. Explicit specification requirements, including synchronous reset, "
            "take precedence over these defaults. This convention applies to both initial generation "
            "and repairs.\n"]
    if attempt > 1:
        body.append(f"\n---\n\n# Repair (attempt {attempt - 1} of {MAX_REPAIRS} repair attempts)\n")
        body.append(f"Your previous candidate ./{top}{lane['ext']} is still in this directory; it failed the black-box "
                    "evaluation. Diagnose using your candidate"
                    + (", the SystemVerilog it builds to (run the build yourself)" if lane["ext"] == ".arch" else "")
                    + " and the evaluator output below. Make targeted changes based on an explicit hypothesis "
                    "(state it in your reply); do not start over from scratch unless the design is unsalvageable. "
                    f"Overwrite ./{top}{lane['ext']} with the complete corrected candidate.\n")
        body.append(f"The current candidate was evaluated in attempt {attempt - 1}. "
                    f"Read ./feedback_{attempt - 1:02d}.txt FIRST, before editing: it is the latest "
                    "evaluator result for this candidate. Identify that attempt and its current failure "
                    "in your repair hypothesis. Earlier logs describe earlier candidates and errors "
                    "that may already be fixed.\n")
        body.append("Before attempting other fixes, check the candidate's reset behavior against the specification: "
                    "reset signal, active polarity, synchronous/asynchronous timing, reset values for state, "
                    "registers and outputs, and reset guards. State any mismatch in your repair hypothesis "
                    "and correct it first; if reset matches, say so and investigate the current failure. "
                    "Do not infer polarity from the signal name alone or change a matching reset merely "
                    "because a test failed. If the specification leaves a reset detail unspecified, "
                    "identify that ambiguity and follow any explicit benchmark default.\n")
        body.append("Read ./feedback_index.md for the ordered attempt history. Each feedback_NN.txt "
                    "contains the complete evaluator output for that attempt, including all evaluations, "
                    "subject only to the benchmark black-box redactions. Read/search the earlier files "
                    "to avoid reintroducing prior errors. No evaluator output has been truncated.\n")
    body.append("Submission checks (all lanes): save the complete required file and compile its final contents before ending the session. "
                "The driver will verify the saved artifact and may allow at most two same-session completion turns for missing, empty, or non-compiling files. "
                "All turns, tokens, and time are recorded within the attempt budget; no hidden evaluator feedback is supplied by these checks.\n")
    if attempt > 1:
        body.append("Maintain ./repair_ledger.md: confirmed interface/reset/timing requirements; changes already tried; evaluator evidence that confirmed or disproved each hypothesis. "
                    "Read the ordered feedback before updating it. Do not reverse a confirmed correction without stating new evidence. "
                    "The ledger is fallible working notes, not a source that overrides the specification or evaluator output.\n")
    return "\n".join(body).rstrip() + "\n"


def write_feedback_files(sandbox: Path, attempt_dir: Path, history: list[str], attempt: int) -> None:
    """Keep each complete failed-attempt record separately addressable."""
    if len(history) != attempt - 1 or not history:
        raise ValueError("Feedback history must contain every preceding attempt")
    index = [f"# Feedback history for repair of attempt {attempt - 1}", "",
             f"Read feedback_{attempt - 1:02d}.txt FIRST: it evaluates the current candidate.", ""]
    for number, text in enumerate(history, 1):
        filename = f"feedback_{number:02d}.txt"
        index.append(f"- Attempt {number}: failed overall; {filename}" +
                     (" — latest result for the current candidate" if number == attempt - 1 else " — earlier candidate"))
        for directory in (sandbox, attempt_dir):
            (directory / filename).write_text(text + "\n")
    for directory in (sandbox, attempt_dir):
        (directory / "feedback_index.md").write_text("\n".join(index) + "\n")
    # Preserve the historical aggregate for coordinator audits only.
    (attempt_dir / "evaluator_feedback.txt").write_text("\n\n".join(history) + "\n")


# ── stream-json parsing ─────────────────────────────────────────────────────────

def parse_stream(stream_path: Path) -> dict:
    return backend.parse_stream(stream_path)


# ── one attempt ─────────────────────────────────────────────────────────────────

class DriverError(RuntimeError):
    pass


def run_attempt(lane: dict, lane_name: str, run_dir: Path, rec: dict, attempt: int, sandbox: Path,
                feedback: list[str] | None, dry_run: bool) -> dict:
    pid, top, ext = rec["id"], rec["toplevel"], lane["ext"]
    if STOP.is_set():
        raise DriverError(f"{pid} attempt {attempt}: not started, the run is stopping after an earlier driver error")
    attempt_dir = run_dir / pid / f"attempt_{attempt:02d}"
    if attempt_dir.exists() and not (attempt_dir / "attempt.json").exists() and any(attempt_dir.iterdir()):
        # an attempt that never reached its gate (driver error, e.g. the account's usage limit):
        # keep its artifacts aside for the record and start this attempt afresh
        aside = attempt_dir.with_name(f"{attempt_dir.name}.aborted-{time.strftime('%Y%m%dT%H%M%S')}")
        attempt_dir.rename(aside)
        log(f"{pid} attempt {attempt}: previous unfinished attempt moved to {aside.name}")
    attempt_dir.mkdir(parents=True, exist_ok=True)
    if feedback is not None:
        write_feedback_files(sandbox, attempt_dir, feedback, attempt)
    prompt = build_prompt(lane, rec, attempt, feedback)
    (attempt_dir / "prompt.md").write_text(prompt)
    if lane["mcp"]:
        (attempt_dir / "mcp.json").write_text(json.dumps(mcp_config(run_dir, sandbox), indent=2) + "\n")
    validation = {"filename": f"{top}{ext}", "top": top,
                  "language": "arch" if ext == ".arch" else "sv",
                  "compiler": ARCH_BIN if ext == ".arch" else shutil.which("iverilog"),
                  "timeout_s": 30, "max_followups": 2}
    if not validation["compiler"]:
        raise DriverError("Icarus is unavailable for local artifact validation")
    (attempt_dir / "artifact-config.json").write_text(json.dumps(validation, indent=2) + "\n")
    cmd = codex_cmd(lane, attempt_dir)
    env = worker_env(lane, lane_name, run_dir, sandbox, dry_run)
    (attempt_dir / "command.json").write_text(json.dumps({"argv": cmd, "cwd": str(sandbox), "env": env,
                                                          "stdin": "prompt.md", "timeout_s": ATTEMPT_TIMEOUT_S}, indent=2) + "\n")
    if dry_run:
        return {"attempt": attempt, "dry_run": True, "attempt_dir": str(attempt_dir)}

    t0 = time.time()
    stream_path = attempt_dir / "stream.jsonl"
    timed_out = False
    try:
        with open(stream_path, "w") as out, open(attempt_dir / "stderr.txt", "w") as err:
            proc = subprocess.Popen(cmd, cwd=sandbox, env=env, stdin=subprocess.PIPE, stdout=out, stderr=err,
                                    text=True, start_new_session=True)
            try:
                proc.communicate(prompt, timeout=ATTEMPT_TIMEOUT_S)
            except subprocess.TimeoutExpired:
                timed_out = True
                from task5_sim_guard import stop_group
                stop_group(proc.pid)
                proc.wait()
    finally:
        from task5_sim_guard import cleanup_worker
        cleanup_worker(sandbox, attempt_dir / 'process-cleanup.jsonl')
        sim_audit = sandbox / 'simulator-audit.jsonl'
        if sim_audit.exists():
            shutil.copyfile(sim_audit, attempt_dir / sim_audit.name)
    # Preserve internal diagnostics before the ephemeral worker home is removed.
    # Never copy auth/config files; SQLite backup includes committed WAL records.
    if timed_out or proc.returncode != 0:
        from task5_preserve_logs import preserve_logs
        preserve_logs(sandbox / ".codex", attempt_dir / "internal-logs")
    shutil.rmtree(sandbox / ".codex", ignore_errors=True)
    ledger = sandbox / "repair_ledger.md"
    if ledger.exists():
        shutil.copyfile(ledger, attempt_dir / "repair_ledger.md")
    agent_wall = time.time() - t0
    try:
        parsed = parse_stream(stream_path)
    except (ValueError, KeyError) as exc:
        STOP.set()
        raise DriverError(f"Invalid Codex JSONL in {stream_path}: {exc}") from exc
    if timed_out:
        STOP.set()
        raise DriverError(f"Codex timed out; stopped without retry: {attempt_dir}")
    result = parsed["result"]
    if result is not None:
        (attempt_dir / "result.json").write_text(json.dumps(result, indent=2) + "\n")
        (attempt_dir / "response.txt").write_text(str(result.get("result", "")))
    if parsed["arch_advise"]:
        (attempt_dir / "arch_advise.json").write_text(json.dumps(parsed["arch_advise"], indent=2) + "\n")

    if not timed_out:
        if proc.returncode != 0 or result is None or result.get("subtype") != "success" or result.get("is_error"):
            STOP.set()
            raise DriverError(f"{pid} attempt {attempt}: codex rc={proc.returncode}, result subtype="
                              f"{None if result is None else result.get('subtype')}, is_error="
                              f"{None if result is None else result.get('is_error')}: "
                              f"{'' if result is None else str(result.get('result'))[:200]!r}; see {attempt_dir}")
    if lane["learn"] == "off":
        store = sandbox / ".home" / ".arch" / "learn"
        if store.exists() or any(name.startswith("mcp__") for name in parsed["tool_calls"]):
            STOP.set()
            raise DriverError(f"Lane C isolation violation: learning store or MCP use in {attempt_dir}")
        (attempt_dir / "lane_c_isolation.json").write_text(json.dumps({
            "private_learning_store_absent": True, "mcp_calls": 0,
            "arch_no_learn": env["ARCH_NO_LEARN"], "private_home": env["HOME"]}, indent=2) + "\n")
    usage = (result or {}).get("usage", {}) or {}
    cand = sandbox / f"{top}{ext}"
    completion = json.loads((attempt_dir / "artifact-completion.json").read_text())
    record = {
        "artifact_completion": completion,
        "problem": pid, "top_module": top, "attempt": attempt, "kind": "first_pass" if attempt == 1 else f"repair_{attempt - 1}",
        "prompt_sha256": hashlib.sha256(prompt.encode()).hexdigest(),
        "agent_timed_out": timed_out, "codex_rc": proc.returncode,
        "init": parsed["init"], "num_turns": (result or {}).get("num_turns"),
        "duration_ms": (result or {}).get("duration_ms"), "duration_api_ms": (result or {}).get("duration_api_ms"),
        "agent_wall_s": round(agent_wall, 1),
        "usage": {k: usage.get(k) for k in ("input_tokens", "output_tokens", "cache_creation_input_tokens", "cache_read_input_tokens")},
        "model_usage_models": sorted(((result or {}).get("modelUsage") or {}).keys()),
        "tool_calls": parsed["tool_calls"], "n_tool_calls": len(parsed["tool_calls"]),
        "arch_advise_calls": len(parsed["arch_advise"]),
        "candidate_present": cand.exists(),
    }
    if cand.exists():
        shutil.copyfile(cand, attempt_dir / f"{top}{ext}")
        record["candidate_sha256"] = sha256(cand)
    (attempt_dir / "model-result.json").write_text(json.dumps(record, indent=2) + "\n")
    return record


# ── gate ────────────────────────────────────────────────────────────────────────

def gate_attempt(lane: dict, rec: dict, attempt_dir: Path) -> dict:
    pid, top, ext = rec["id"], rec["toplevel"], lane["ext"]
    cand_root = attempt_dir / "candidates"
    gate_dir = attempt_dir / "gate"
    if gate_dir.exists():
        shutil.rmtree(gate_dir)
    (cand_root / pid).mkdir(parents=True, exist_ok=True)
    src = attempt_dir / f"{top}{ext}"
    if src.exists():
        shutil.copyfile(src, cand_root / pid / f"{top}{ext}")
    cmd = [sys.executable, str(Path(__file__).resolve().parent / "reverify.py"), "--lane", lane["cvdp_lane"], "--runtime", "osvb-docker",
           "--capture-full-output", "--seeds", SEEDS, "--jobs", str(GATE_JOBS), "--candidate-root", str(cand_root), "--out", str(gate_dir), "--problems", pid]
    # The gate's compiler runs outside every sandbox: never read or write a learning store there.
    env = dict(os.environ, ARCH_BIN=ARCH_BIN, ARCH_NO_LEARN="1", HOME=str(gate_dir / "private-home"))
    Path(env["HOME"]).mkdir(parents=True, exist_ok=True)
    env["CVDP_JSONL"] = str(EVALUATOR_JSONL)
    env["DOCKER_CONFIG"] = os.environ.get("DOCKER_CONFIG", str(Path.home() / ".docker"))
    t0 = time.time()
    proc = subprocess.run(cmd, cwd=ROOT, env=env, text=True, capture_output=True)
    (gate_dir / "reverify.stdout.txt").write_text(proc.stdout)
    (gate_dir / "reverify.stderr.txt").write_text(proc.stderr)
    if proc.returncode != 0 or not (gate_dir / "results.csv").exists():
        STOP.set()
        raise DriverError(f"{pid}: gate failed rc={proc.returncode}; see {gate_dir}")
    row = next(csv.DictReader((gate_dir / "results.csv").open()))
    if row['sim_result'] == 'evaluator_error':
        STOP.set()
        raise DriverError(f"{pid}: evaluator infrastructure error; repair budget not consumed; see {gate_dir}")
    seed_results = row["seed_results"].split(",")
    seeds = row["seeds"].split(",")
    log_text = saved_evaluator_feedback(gate_dir, pid, seeds)
    if lane["ext"] == ".arch" and (cand_root / pid / f"{top}.sv").exists():
        shutil.copyfile(cand_root / pid / f"{top}.sv", attempt_dir / f"{top}.sv")
    shutil.rmtree(cand_root, ignore_errors=True)
    return {"status": row["sim_result"], "seed_results": row["seed_results"], "seeds": row["seeds"],
            "row": row, "gate_wall_s": round(time.time() - t0, 1), "log": log_text}


# ── one problem ─────────────────────────────────────────────────────────────────

def run_problem(lane: dict, lane_name: str, run_dir: Path, run_n: int, rec: dict, dry_run: bool, resume: bool) -> dict:
    pid, top, ext = rec["id"], rec["toplevel"], lane["ext"]
    pdir = run_dir / pid
    final_path = pdir / "final.json"
    if resume and final_path.exists():
        log(f"{pid}: done (resume)")
        return json.loads(final_path.read_text())
    sandbox = SANDBOX_ROOT / lane_name / f"run{run_n}" / pid
    attempts: list[dict] = []
    feedback = None
    feedback_history: list[str] = []
    last_candidate: Path | None = None
    for attempt in range(1, MAX_REPAIRS + 2):
        adir = pdir / f"attempt_{attempt:02d}"
        done = adir / "attempt.json"
        if resume and done.exists() and json.loads(done.read_text()).get("gate"):
            a = json.loads(done.read_text())
            log(f"{pid} attempt {attempt}: reused (resume) -> {a['gate']['status']} {a['gate']['seed_results']}")
        else:
            checkpoint = adir / 'model-result.json'
            if resume and checkpoint.exists():
                a = json.loads(checkpoint.read_text())
                candidate = adir / f"{top}{ext}"
                if a.get('candidate_present') and (not candidate.exists() or sha256(candidate) != a['candidate_sha256']):
                    raise DriverError(f"Candidate checkpoint changed: {candidate}")
                log(f"{pid} attempt {attempt}: evaluating saved model checkpoint")
            else:
                make_sandbox(lane, sandbox, top, last_candidate)
                a = run_attempt(lane, lane_name, run_dir, rec, attempt, sandbox, feedback, dry_run)
            if dry_run:
                log(f"{pid} attempt {attempt}: dry run, prompt+command written to {a['attempt_dir']}")
                return {"problem": pid, "dry_run": True}
            a["gate"] = gate_attempt(lane, rec, adir)
            done.write_text(json.dumps({k: v for k, v in a.items() if k != "gate"} | {"gate": {k: v for k, v in a["gate"].items() if k != "log"}}, indent=2) + "\n")
            log(f"{pid} attempt {attempt}: {a['gate']['status']} seeds={a['gate']['seed_results']} "
                f"tokens in/out/cw/cr={a['usage']['input_tokens']}/{a['usage']['output_tokens']}/"
                f"{a['usage']['cache_creation_input_tokens']}/{a['usage']['cache_read_input_tokens']} "
                f"agent={a['agent_wall_s']}s gate={a['gate']['gate_wall_s']}s tools={len(a['tool_calls'])}")
        attempts.append(a)
        if a["gate"]["status"] == "pass":
            break
        if "log" not in a["gate"]:
            a["gate"]["log"] = saved_evaluator_feedback(adir / "gate", pid, a["gate"]["seeds"].split(","))
        feedback_history.append(f"## Failed attempt {attempt}\n\n" + feedback_text(a["gate"], top, ext))
        feedback = list(feedback_history)
        cand = adir / f"{top}{ext}"
        last_candidate = cand if cand.exists() else last_candidate
    shutil.rmtree(sandbox, ignore_errors=True)

    first, last = attempts[0], attempts[-1]
    passed = last["gate"]["status"] == "pass"
    tok = lambda k: None if any(a["usage"].get(k) is None for a in attempts) else sum(a["usage"][k] for a in attempts)
    row = dict(last["gate"]["row"])
    row.update({
        "candidate": str((pdir / f"attempt_{last['attempt']:02d}" / f"{top}{ext}").relative_to(ROOT)),
        "first_pass_multiseed": first["gate"]["seed_results"],
        "final_multiseed": last["gate"]["seed_results"],
        "passing_attempt": (last["attempt"] - 1) if passed else "",
        "attempts": len(attempts) - 1,
        "artifact_followups": sum(a["artifact_completion"]["followups_used"] for a in attempts),
        "initial_raw_artifact": first["artifact_completion"]["raw_check"],
        "initial_final_artifact": first["artifact_completion"]["final_check"],
        "tokens_in": tok("input_tokens"), "tokens_out": tok("output_tokens"),
        "cache_write": tok("cache_creation_input_tokens"), "cache_read": tok("cache_read_input_tokens"),
        "wall_s": round(sum(a["agent_wall_s"] + a["gate"]["gate_wall_s"] for a in attempts), 1),
    })
    final = {"problem": pid, "top_module": top, "passed": passed, "row": row,
             "attempts": [{k: v for k, v in a.items() if k != "gate"} | {"gate": {k: v for k, v in a["gate"].items() if k not in ("log", "row")}} for a in attempts]}
    final_path.write_text(json.dumps(final, indent=2) + "\n")
    return final


# ── run ─────────────────────────────────────────────────────────────────────────

def write_results(run_dir: Path, finals: list[dict]) -> None:
    cols = REVERIFY_COLUMNS + EXTRA_COLUMNS
    with (run_dir / "results.csv").open("w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=cols, extrasaction="ignore")
        w.writeheader()
        for fin in finals:
            w.writerow(fin["row"])


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--lane", choices=sorted(LANES), required=True)
    ap.add_argument("--run", type=int, required=True)
    ap.add_argument("--problems", nargs="*")
    ap.add_argument("--jobs", type=int, default=1, help="problems in parallel (lanes B and C only; Lane A is sequential)")
    ap.add_argument("--dry-run", action="store_true", help="build the sandbox, prompt and command for each problem; call nothing")
    ap.add_argument("--resume", action="store_true", help="reuse completed problems/attempts from an interrupted run")
    a = ap.parse_args()
    lane = LANES[a.lane]
    run_dir = RUNS / a.lane / f"run{a.run}"
    if run_dir.exists() and not a.resume and not a.dry_run and any(run_dir.glob("cvdp_*")):
        sys.exit(f"{run_dir} already has problem directories; pass --resume to continue it or pick another --run")
    run_dir.mkdir(parents=True, exist_ok=True)
    if a.jobs > 1 and lane["learn"] == "store":
        sys.exit("Lane A runs sequentially (the learning store accumulates in run order)")
    for req in ([SKILL_DIR / "SKILL.md", Path(ARCH_BIN)] if lane["docs"] == "skill" else [STACK / "VerilogCodingStyle.md"]) + \
               ([MCP_SERVER, MCP_PYTHON] if lane["mcp"] else []) + [STACK / "codex-settings.toml", PROMPTS / lane["preamble"], EVALUATOR_JSONL]:
        if not req.exists():
            sys.exit(f"missing prerequisite: {req}")
    if lane["docs"] == "skill":
        v = subprocess.run([ARCH_BIN, "--version"], text=True, capture_output=True).stdout.strip()
        if not v.endswith("0.72.2"):
            sys.exit(f"ARCH_BIN is {v!r}, expected arch 0.72.2")
    if lane["learn"] == "store":
        learn_dir = learning_home(run_dir) / ".arch" / "learn"
        if a.run == 1 and learn_dir.exists() and not a.resume and any(learn_dir.iterdir()):
            sys.exit(f"{learn_dir} is not empty; repetition 1 must start from an empty learning store")
        learn_dir.mkdir(parents=True, exist_ok=True)

    prompts = load_prompts(lane["cvdp_lane"])
    todo = [p for p in problems() if not a.problems or p["id"] in set(a.problems)]
    fp_before = learn_store_fingerprint()
    run_meta = {"lane": a.lane, "run": a.run, "cvdp_lane": lane["cvdp_lane"], "model": MODEL, "effort": EFFORT,
                "seeds": SEEDS, "max_repairs": MAX_REPAIRS, "attempt_timeout_s": ATTEMPT_TIMEOUT_S,
                "repair_feedback_protocol": "numbered-feedback-files-v7-simlog",
                "evaluation_protocol": EVALUATION_PROTOCOL,
                "evaluator_dataset": str(EVALUATOR_JSONL), "evaluator_dataset_sha256": sha256(EVALUATOR_JSONL),
                "driver_sha256": sha256(Path(__file__)),
                "backend_sha256": sha256(Path(backend.__file__)),
                "evaluator_sha256": sha256(Path(__file__).resolve().parent.parent / "evaluator/evaluate_candidate.py"),
                "feedback_filter_sha256": sha256(Path(__file__).resolve().parent / "task5_feedback.py"),
                "disabled_features": backend.DISABLED,
                "arch_bin": ARCH_BIN, "arch_bin_sha256": sha256(Path(ARCH_BIN)) if Path(ARCH_BIN).exists() else None,
                "mcp": mcp_config(run_dir, Path("<sandbox>")) if lane["mcp"] else None,
                "prompts_file": str(PROMPTS / f"{lane['cvdp_lane']}.jsonl"), "prompts_sha256": sha256(PROMPTS / f"{lane['cvdp_lane']}.jsonl"),
                "preamble_sha256": sha256(PROMPTS / lane["preamble"]),
                "reference_doc_sha256": sha256(SKILL_DIR / "references" / "Arch_AI_Reference_Card.md") if lane["docs"] == "skill" else sha256(STACK / "VerilogCodingStyle.md"),
                "codex_version": subprocess.run([backend.CODEX_BIN, "--version"], text=True, capture_output=True).stdout.strip(),
                "started": time.strftime("%Y-%m-%dT%H:%M:%S%z"), "problems": [p["id"] for p in todo], "jobs": a.jobs,
                "learn_store_before": fp_before, "private_learning_home": str(learning_home(run_dir)) if lane["learn"] == "store" else None, "learning_policy": "cumulative-across-repetitions" if lane["learn"] == "store" else "none"}
    if a.resume and (run_dir / "run.json").exists():
        # keep the original start time; record every resume
        prev = json.loads((run_dir / "run.json").read_text())
        run_meta["started"] = prev.get("started", run_meta["started"])
        run_meta["resumed"] = prev.get("resumed", []) + [time.strftime("%Y-%m-%dT%H:%M:%S%z")]
        run_meta["learn_store_before"] = prev.get("learn_store_before", fp_before)
        fp_before = run_meta["learn_store_before"]
    (run_dir / "run.json").write_text(json.dumps(run_meta, indent=2) + "\n")

    finals: dict[str, dict] = {}
    failed: list[str] = []

    def one(p):
        rec = dict(prompts[p["id"]]); rec["toplevel"] = p["toplevel"]
        try:
            finals[p["id"]] = run_problem(lane, a.lane, run_dir, a.run, rec, a.dry_run, a.resume)
        except DriverError as e:
            log(f"DRIVER ERROR: {e}")
            with (run_dir / "DRIVER_ERROR.txt").open("a") as f:
                f.write(time.strftime("%Y-%m-%dT%H:%M:%S ") + str(e) + "\n")
            failed.append(p["id"])
            raise

    try:
        if a.jobs > 1:
            with ThreadPoolExecutor(max_workers=a.jobs) as ex:
                list(ex.map(one, todo))
        else:
            for p in todo:
                one(p)
    except DriverError:
        pass
    finally:
        if not a.dry_run:
            done = [finals[p["id"]] for p in todo if p["id"] in finals and not finals[p["id"]].get("dry_run")]
            if done:
                write_results(run_dir, done)
            run_meta["finished"] = time.strftime("%Y-%m-%dT%H:%M:%S%z")
            run_meta["learn_store_after"] = learn_store_fingerprint()
            run_meta["global_learn_store_unchanged"] = run_meta["learn_store_after"] == fp_before
            run_meta["completed_problems"] = len(done)
            run_meta["driver_error"] = failed
            (run_dir / "run.json").write_text(json.dumps(run_meta, indent=2) + "\n")
            if done:
                n_pass = sum(1 for d in done if d["passed"])
                n_fp = sum(1 for d in done if d["attempts"][0]["gate"]["status"] == "pass")
                log(f"{a.lane} run{a.run}: {len(done)} problems, first pass {n_fp}, final {n_pass}; "
                    f"global ~/.arch/learn unchanged: {run_meta['global_learn_store_unchanged']}")
    if failed:
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""Re-verify the archived ARCH-lane final candidates with a different ARCH release.

No LLM, no MCP, no Codex. For every problem in manifests/cvdp_spec_icarus.json the
archived final candidate (runs/arch/<id>/<top>.arch — the file the repair worker
left in place; for unrepaired problems the last attempt) is rebuilt with $ARCH_BIN
and evaluated with the existing black-box harness (scripts/evaluate_candidate.py,
runtime selectable with --runtime, default osvb-docker as archived) inside a scratch git worktree of this repo, so the
archive under runs/ is never written. The regenerated SV is diffed against the
archived runs/arch/<id>/<top>.sv.

Usage: ARCH_BIN=/path/to/arch tools/reverify.py [--runtime osvb-docker|local] [--seeds 1,2,3,4,5] [--out reverify/<ver>] [--problems ID ...]
       [--lane arch|direct-verilog] [--candidate-root DIR] [--jobs N]
(--runtime local needs CVDP_SIM_PYTHON=<cocotb-1.9.2 venv python>)

--candidate-root DIR gates fresh candidates instead of the archive: the candidate is read from
DIR/<problem_id>/<top>.<arch|sv> (the archive under runs/ is still only read, for the
archived_* comparison columns), and for the arch lane the generated SV is written back to
DIR/<problem_id>/<top>.sv. This is the TASK5 repair-loop gate (README: multi-seed gate).
--jobs N runs the seeds after the first in parallel (the first seed builds the SV alone, the
rest reuse it via CVDP_ARCH_PREBUILT=1).

Outputs (default reverify/v<arch --version>/): results.csv, logs/ (evaluator log for
every build or simulation failure), sv_diffs/ (unified diffs where the SV differs),
summary.json, SUMMARY.md.
"""
import argparse, csv, difflib, json, os, re, shutil, subprocess, sys, tempfile, time
from pathlib import Path

ROOT = Path('/Users/shuqingzhao/github/cvdp-v51-codex')


def arch_version(arch_bin):
    out = subprocess.run([arch_bin, "--version"], text=True, capture_output=True).stdout.strip()
    return out.split()[-1] if out else "unknown"


def archived_outcomes(lane="arch"):
    if lane == "direct-verilog":
        # The direct lane's archive is a list of evaluator records plus a repair CSV.
        fp_list = json.loads((ROOT / "runs/direct-verilog/first_pass_accounting.json").read_text())
        fp = {"results": [{"problem_id": r["id"], "passed": r["status"] == "pass"} for r in fp_list],
              "arch_release": None, "runtime": fp_list[0].get("runtime") if fp_list else None}
        rp_rows = list(csv.DictReader((ROOT / "runs/direct-verilog/repair_accounting.csv").open()))
        rp = {"results": [{"problem_id": r["id"], "final_status": r["final_overall_status"],
                           "passing_attempt": int(r["successful_attempt"] or 0),
                           "attempt_count": int(r["repair_attempt_count"] or 0)} for r in rp_rows]}
        out = {}
        for r in fp["results"]:
            out[r["problem_id"]] = {"first_pass": "pass" if r["passed"] else "fail", "final": "pass" if r["passed"] else "fail",
                                    "passing_attempt": 0, "attempts": 0}
        for r in rp["results"]:
            o = out[r["problem_id"]]
            o["final"] = "pass" if r["final_status"] == "pass" else "fail"
            o["passing_attempt"] = r.get("passing_attempt") or 0
            o["attempts"] = r.get("attempt_count", 0)
        return out, fp, rp
    fp = json.loads((ROOT / "runs/arch/first_pass_accounting.json").read_text())
    rp = json.loads((ROOT / "runs/arch/repair_accounting.json").read_text())
    out = {}
    for r in fp["results"]:
        out[r["problem_id"]] = {"first_pass": "pass" if r["passed"] else "fail", "final": "pass" if r["passed"] else "fail",
                                "passing_attempt": 0, "attempts": 0}
    for r in rp["results"]:
        o = out[r["problem_id"]]
        o["final"] = "pass" if r["final_status"] == "pass" else "fail"
        o["passing_attempt"] = r.get("passing_attempt") or 0
        o["attempts"] = r.get("attempt_count", 0)
    return out, fp, rp


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out")
    ap.add_argument("--problems", nargs="*")
    ap.add_argument("--runtime", choices=["osvb-docker", "local"], default=os.environ.get("CVDP_EVAL_RUNTIME", "osvb-docker"),
                    help="evaluator runtime; the archive was judged with osvb-docker (default)")
    ap.add_argument("--seeds", default="", help="comma-separated evaluator seeds; a problem passes only if it passes on every seed (README: multi-seed gate). Empty = one unseeded run (wall-clock draw)")
    ap.add_argument("--lane", choices=["arch", "direct-verilog"], default="arch")
    ap.add_argument("--candidate-root", help="gate fresh candidates from DIR/<problem_id>/<top>.<ext> instead of the archive (TASK5 repair-loop gate)")
    ap.add_argument("--jobs", type=int, default=1, help="seeds after the first run in parallel with this many workers")
    ap.add_argument("--capture-full-output", action="store_true", help="save full evaluator output for filtered repair diagnostics (coordinator only)")
    a = ap.parse_args()
    lane = a.lane
    ext = ".sv" if lane == "direct-verilog" else ".arch"
    cand_root = Path(a.candidate_root).resolve() if a.candidate_root else None
    seeds = [int(x) for x in a.seeds.split(",") if x.strip()]
    arch_bin = os.environ.get("ARCH_BIN")
    if lane == "arch" and (not arch_bin or not os.access(arch_bin, os.X_OK)):
        sys.exit("set ARCH_BIN")
    ver = arch_version(arch_bin) if lane == "arch" else "n/a"
    out = Path(a.out) if a.out else ROOT / "reverify" / f"v{ver}"
    for d in ("logs", "sv_diffs"):
        (out / d).mkdir(parents=True, exist_ok=True)
    manifest = json.loads((ROOT / "manifests/cvdp_spec_icarus.json").read_text())
    problems = manifest["problems"]
    if a.problems:
        problems = [p for p in problems if p["id"] in set(a.problems)]
    archived, fp, rp = archived_outcomes(lane)

    scratch = Path(tempfile.mkdtemp(prefix="cvdp-reverify-"))
    subprocess.run(["git", "-C", str(ROOT), "worktree", "add", "--detach", "-q", str(scratch), '525d26cdc54e98d15bb52f60c97ae4aaafce2dd5'], check=True)
    rows = []
    try:
        if a.capture_full_output:
            # A fresh scratch worktree otherwise sees only committed evaluator code.
            shutil.copyfile(Path(__file__).resolve().parent.parent / "evaluator/evaluate_candidate.py", scratch / "scripts/evaluate_candidate.py")
        for p in problems:
            pid, top = p["id"], p["toplevel"]
            src = ROOT / "runs" / lane / pid / f"{top}{ext}"
            old_sv = ROOT / "runs" / lane / pid / f"{top}.sv"
            if cand_root is not None:
                # TASK5 mode: gate a fresh candidate; the archive stays read-only.
                src = cand_root / pid / f"{top}{ext}"
                scratch_dir = scratch / "runs" / lane / pid
                for stale in scratch_dir.glob(f"{top}.*"):
                    stale.unlink()
                if src.exists():
                    shutil.copyfile(src, scratch_dir / f"{top}{ext}")
                matches = []
            else:
                # which archived attempt does the in-place final candidate equal?
                matches = [q.name for q in sorted((ROOT / "runs" / lane / pid).glob(f"repair_attempt_*{ext}")) if q.read_bytes() == src.read_bytes()]
            env = dict(os.environ, ARCH_BIN=arch_bin or "",
                       CVDP_CAPTURE_FULL_OUTPUT="1" if a.capture_full_output else "0")
            t0 = time.time()
            rec = {}

            def run_seed(seed, prebuilt=False):
                cmd = [sys.executable, "scripts/evaluate_candidate.py", "--lane", lane, "--problem", pid, "--runtime", a.runtime]
                if seed is not None:
                    cmd += ["--seed", str(seed)]
                senv = dict(env, CVDP_ARCH_PREBUILT="1") if prebuilt else env
                proc = subprocess.run(cmd, cwd=scratch, env=senv, text=True, capture_output=True)
                srec = {}
                for line in proc.stdout.splitlines():
                    line = line.strip()
                    if line.startswith("{") and '"id"' in line:
                        try:
                            d = json.loads(line)
                            if d.get("id") == pid:
                                srec = d
                        except json.JSONDecodeError:
                            pass
                return seed, srec, proc

            seed_list = seeds or [None]
            results = [run_seed(seed_list[0])]  # the first seed builds the SV (arch lane) on its own
            rest = seed_list[1:]
            first_status = results[0][1].get("status", "evaluator_error")
            if rest and first_status in ("build_fail", "missing", "evaluator_error"):
                results += [(sd, dict(results[0][1]), results[0][2]) for sd in rest]  # nothing to simulate: the verdict is the build failure on every seed
            elif rest:
                from concurrent.futures import ThreadPoolExecutor
                with ThreadPoolExecutor(max_workers=max(1, a.jobs)) as ex:
                    results += list(ex.map(lambda sd: run_seed(sd, prebuilt=(lane == "arch")), rest))
            seed_status: list[str] = []
            for seed, srec, proc in results:
                seed_status.append(srec.get("status", "evaluator_error"))
                if not rec or srec.get("status") != "pass":
                    rec = srec  # keep a failing record (its log) if any seed fails
                if a.capture_full_output or srec.get("status") != "pass":
                    (out / "logs" / f"{pid}{'_seed'+str(seed) if seed is not None else ''}.log").write_text(proc.stdout + "\n--- stderr ---\n" + proc.stderr)
            wall = time.time() - t0
            # Gate: pass only if every seed passes.
            status = "pass" if all(st == "pass" for st in seed_status) else next(st for st in seed_status if st != "pass")
            build_ok = status not in ("build_fail", "missing", "evaluator_error")
            new_sv = scratch / "runs" / lane / pid / f"{top}.sv"
            if cand_root is not None and lane == "arch" and new_sv.exists():
                shutil.copyfile(new_sv, cand_root / pid / f"{top}.sv")
            identical = new_sv.exists() and old_sv.exists() and new_sv.read_bytes() == old_sv.read_bytes()
            if new_sv.exists() and old_sv.exists() and not identical:
                (out / "sv_diffs" / f"{pid}.diff").write_text("".join(difflib.unified_diff(
                    old_sv.read_text().splitlines(True), new_sv.read_text().splitlines(True),
                    fromfile=f"archived/{pid}/{top}.sv", tofile=f"v{ver}/{pid}/{top}.sv")))
            arc = archived[pid]
            row = {"problem": pid, "top_module": top,
                   "candidate": (str(src) if cand_root is not None else (matches[-1] if matches else f"{top}{ext} (first pass)")),
                   "archived_first_pass": arc["first_pass"], "archived_final": arc["final"],
                   "archived_passing_attempt": arc["passing_attempt"], "arch_build_ok": build_ok,
                   "sim_result": status, "wall_time_s": f"{wall:.1f}", "sv_identical": identical if old_sv.exists() else "no_archived_sv",
                   "outcome_changed": status != arc["final"], "runtime": rec.get("runtime", ""), "lane": lane,
                   "seeds": ",".join(str(x) for x in seeds) if seeds else "unseeded",
                   "seed_results": ",".join(seed_status),
                   "draw_dependent": len(set(seed_status)) > 1}
            rows.append(row)
            print(f"{pid:48s} archived={arc['final']:4s} now={status:10s} seeds={','.join(seed_status)} build={'ok' if build_ok else 'FAIL'} sv={'same' if identical else 'DIFF'} {wall:.1f}s", flush=True)
    finally:
        subprocess.run(["git", "-C", str(ROOT), "worktree", "remove", "--force", str(scratch)])

    with open(out / "results.csv", "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
    s = {"arch_version": ver, "arch_bin": arch_bin, "archived_arch_release": fp.get("arch_release"),
         "archived_runtime": fp.get("runtime"), "reverify_runtime": a.runtime,
         "problems": len(rows), "build_ok": sum(r["arch_build_ok"] for r in rows), "pass": sum(r["sim_result"] == "pass" for r in rows),
         "archived_pass": sum(r["archived_final"] == "pass" for r in rows), "sv_identical": sum(r["sv_identical"] is True for r in rows),
         "seeds": seeds or "unseeded",
         "draw_dependent": [f'{r["problem"]}: {r["seed_results"]}' for r in rows if r["draw_dependent"]],
         "outcome_changed": [f'{r["problem"]}: {r["archived_final"]}->{r["sim_result"]}' for r in rows if r["outcome_changed"]]}
    (out / "summary.json").write_text(json.dumps(s, indent=2) + "\n")
    (out / "SUMMARY.md").write_text(
        f"# Re-verification with arch {ver}\n\nArchived lane: arch {s['archived_arch_release']}, runtime {s['archived_runtime']}; "
        f"this run: {s['reverify_runtime']} runtime.\n\n{s['problems']} problems: {s['build_ok']} build, {s['pass']} pass "
        f"(archived final: {s['archived_pass']} pass), {s['sv_identical']} byte-identical generated SV, "
        f"{len(s['outcome_changed'])} outcome changes.\n\n"
        + (f"Seeds: {s['seeds']} (a problem passes only if it passes on every seed).\n\n" if seeds else "Unseeded run (one wall-clock draw per problem).\n\n")
        + ("Draw-dependent problems (mixed results across seeds):\n" + "".join(f"- {x}\n" for x in s["draw_dependent"]) + "\n" if s["draw_dependent"] else "")
        + ("Outcome changes:\n" + "".join(f"- {x}\n" for x in s["outcome_changed"]) if s["outcome_changed"] else "No outcome changes.\n"))
    print(json.dumps(s, indent=2))


if __name__ == "__main__":
    main()

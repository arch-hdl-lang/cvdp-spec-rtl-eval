#!/usr/bin/env python3
"""Finish evidence-backed disclosure tables; no model or simulator execution."""
import collections, csv, hashlib, json, re, shutil, subprocess
from pathlib import Path

R=Path(__file__).resolve().parents[1]; O=R/'runs/2026-09'; E=O/'disclosure-evidence';P=R/'reviewer-packages/v51-paper-reviewer-2026-09-17';F=P/'frozen-inputs'
def sha(b):return hashlib.sha256(b).hexdigest()
def dump(p,x):p.parent.mkdir(parents=True,exist_ok=True);p.write_text(json.dumps(x,indent=2)+'\n')
def tab(head,rows):
    def esc(v):return str(v).replace('|','\\|').replace('\n',' ')
    return '\n'.join(['| '+' | '.join(head)+' |','|'+'|'.join(['---']*len(head))+'|']+['| '+' | '.join(esc(v) for v in row)+' |' for row in rows])
def git(repo,*args):return subprocess.check_output(['git',*args],cwd=repo,text=True)

history=json.loads((E/'history-inventory.json').read_text())
# Include the full available skill reference set, MCP instructions and dynamic
# prompt-building code, not just the two largest documentation files.
for h in history:
    name=h['experiment'];roots=[Path('/private/tmp/task5-codex-gpt55-cvdp/runs/2026-09')/name,Path('/private/tmp/task5-deepseek-cvdp/runs/2026-09')/name,O/name]
    extra=set()
    for root in roots:
        for p in (root/'skill/arch-programming').rglob('*'):
            if p.is_file() and p.suffix in ['.md','.yaml','.ebnf']:extra.add(str(p.relative_to(root)))
    for rel in sorted(extra):
        if any(d['role']==rel for d in h['documents']):continue
        p=next(root/rel for root in roots if (root/rel).is_file());digest=sha(p.read_bytes());dst=E/'prompt-blobs'/digest
        if not dst.exists():shutil.copy2(p,dst)
        h['documents'].append(dict(role=rel,sha256=digest,source=str(p),blob=str(dst.relative_to(O))))
    runtime=[]
    for rel in ['tools/run_lane.py','protocol/code/tools/run_lane.py','launch.py','configure.py','stack/arch-v0.72.2/mcp/instructions.md']:
        p=next((root/rel for root in roots if (root/rel).is_file()),None)
        if p:
            digest=sha(p.read_bytes());dst=E/'prompt-blobs'/digest
            if not dst.exists():shutil.copy2(p,dst)
            runtime.append(dict(role=rel,sha256=digest,source=str(p),blob=str(dst.relative_to(O))))
    h['runtime_prompt_sources']=runtime
dump(E/'history-inventory.json',history)

# A version label can refer to more than one experiment (notably v8 and v50).
# Descriptions are a navigation aid, with raw reports/metadata as authority.
changes={
1:('Packet truthiness / stopwatch contract; numbered cumulative feedback','Observed packet/stopwatch and repair-feedback failures'),
2:('Input-only write guard / initializer corrections','Observed restoring-division/internal-write failures'),
3:('Clock-jitter and vending public contracts','Observed clock_jitter_detection_module_0003 / vending_machine_0001 failures'),
4:('Shared public parameter values','Observed perf_counters_0001 cross-lane default mismatch; design policy'),
5:('Hebbian numerical assertion diagnostics','Observed hebbian_rule_0017 hidden mismatch'),
6:('AXI-upscale handshake contract','Observed axi_stream_upscale_0001 failures'),
7:('Performance-counter sampling timing','Observed perf_counters_0001 failures'),
8:('DeepSeek scoreboard pilot; separate Spark pilot shares v8 label','Model/stack experiment plus observed Hebbian/perf scoreboard problems'),
9:('Dice public contract','Observed digital_dice_roller_0001 failure'),
10:('FSM workflow / Icarus SVA compatibility','Observed first-try FSM failures; tool change'),
11:('Full DeepSeek learning-enabled setup','Design decision'),
12:('Restoring-divider harness correction','Observed restoring_division_0001 failure'),
13:('Seven-problem harness audit and saved-candidate replay','Observed QAM, encoder, GFCM, convolutional, decoder, LIFO and TTC failures'),
14:('Remove naming/casing guidance from reference card','Observed GF multiplier, decoder and stopwatch naming failures'),
15:('Remove naming style from full spec/reference set','Observed remaining gf_multiplier_0001 naming failure'),
16:('Fresh naming retry on updated tool/docs setup','Observed remaining naming failures; may reuse prior text'),
17:('A initial-generation diagnostic','Observed axi_stream_upscale_0001 first-pass failure; no automatic claim of text change'),
18:('QAM diagnostic','Observed 16qam_mapper failures; no automatic claim of text change'),
19:('Thermostat diagnostic','Observed thermostat_0001 failure; no automatic claim of text change'),
20:('Clarify when to prefer first-class FSM with explicit exceptions','Observed thermostat_0001 avoidance of fsm'),
21:('Divider diagnostic','Observed restoring_division_0001 failure; no automatic claim of text change'),
22:('Different subset / reduced effort preparation','Design decision'),
23:('GPT-5 nano pilot','Model/tool experiment'),
24:('Nano high-effort pilot','Observed small-model pilot difficulties; model/tool experiment'),
25:('GPT-5 mini pilot','Model/tool experiment'),
26:('Mini fifteen-problem pilot','Design decision'),
27:('Plain-text MCP bridge diagnostic','Observed data_bus_controller_0001 malformed edits; tool change'),
28:('Remove edge-observed output guidance','Observed convolutional_encoder_0001 / morse_code_0001 failures'),
29:('Replace timing wording with specification-derived timing instruction','Observed convolutional/morse timing concerns; explicitly prepared, not independently launched'),
30:('Icarus unique/unique0/priority-if adapter','Observed Icarus rejection; tool change'),
31:('Repin docs/compiler; inclusive loop/range clarification','Observed loop-bound confusion; tool/documentation change'),
32:('Mini full-run setup','Design decision'),
33:('DeepSeek saved-initial evaluator replay','Evaluator diagnosis; no new model prompt revision implied'),
34:('Packed-array read adapter','Observed matrix_multiplier_0001 Icarus indexing failures'),
35:('DeepSeek saved-repair evaluator replay','Evaluator diagnosis; no new model prompt revision implied'),
36:('Perceptron medium-effort diagnostic','Observed perceptron_0001 timeout'),
37:('Perceptron MCP failure signaling diagnostic','Observed perceptron_0001 / tooling issue'),
38:('Further MCP repair diagnostic','Observed perceptron_0001 / tooling issue'),
39:('Remove free-form apply_patch; preserve interruption logs','Observed perceptron_0001 malformed edits/timeouts'),
40:('Full A setup with MCP/tool corrections; later B/C','Design decision after tooling diagnostics'),
41:('Fibonacci reset diagnostic','Observed fibonacci_series_0001 failure'),
42:('Load/store repair diagnostic','Observed load_store_unit_0001 failure'),
43:('Reset harness audit','Observed reset failures; no new prompt revision assumed'),
44:('PRBS algorithm audit','Observed prbs_gen_0003 failure'),
45:('Packet handshake audit','Observed packet_controller_0001 failure'),
46:('Common reset defaults and reset-first repair checklist','Observed restoring_division_0001 and prior reset failures'),
47:('Compiler concatenation sizing fix; v46 prompts retained','Observed restoring_division_0001 concatenation failure'),
48:('Parser syntax hints; v46 reset prompts retained','Observed restoring_division_0001 syntax failure'),
49:('Private router lock fix; compiler/prompts retained','Observed deadlock; tool change'),
50:('Artifact completion, reset/ledger guidance, syntax docs; pilot/full and later diagnostics','Observed missing/partial artifacts, restoring-division syntax, matrix/PRBS/adder diagnostics'),
51:('Cumulative A store across stages; fixed simulator limits and selected compiler/adapter fixes','Design decision plus prior simulator/compiler/feedback problems'),
}
rows=[]
for v in range(1,52):
    hh=[h for h in history if h['version']==v];dates=sorted({h['first_run_started_observed'][:10] for h in hh if h['first_run_started_observed']!='not recovered'})
    hashes={d['sha256'] for h in hh for d in h['documents']};runtime={d['sha256'] for h in hh for d in h.get('runtime_prompt_sources',[])}
    ev=[e for h in hh for e in h['evidence'] if e.endswith(('.md','experiment.json','prompt-change.json'))]
    links='; '.join(f'[{Path(e).parent.name}/{Path(e).name}]({e})' for e in ev[:4]) or '[inventory](disclosure-evidence/history-inventory.json)'
    rows.append([f'v{v}',', '.join(dates) or 'not recovered',changes[v][0],changes[v][1],f'{len(hashes)} document hashes; {len(runtime)} runtime-source hashes',links])
rolehash=collections.defaultdict(set)
for h in history:
    for d in h['documents']:rolehash[d['role']].add(d['sha256'])
stats=dict(experiment_snapshots=len(history),document_observations=sum(len(h['documents']) for h in history),unique_document_bytes=len({d['sha256'] for h in history for d in h['documents']}),unique_role_content_states=sum(map(len,rolehash.values())),role_states={k:len(v) for k,v in sorted(rolehash.items())},exact_total_chronological_revisions=None,exact_problem_failure_triggered_revisions=None)
dump(E/'prompt-history-counts.json',stats)
flat=[dict(experiment=h['experiment'],version=h['version'],first_run_observed=h['first_run_started_observed'],**d) for h in history for d in h['documents']]
with (E/'prompt-hashes.csv').open('w') as f:
    w=csv.DictWriter(f,fieldnames=list(flat[0]));w.writeheader();w.writerows(flat)

logs={}
for label,repo,paths in [('cvdp-driver',R,['tools/run_lane.py','runs/2026-09/prompts','scripts/evaluate_candidate.py']),('arch-docs',Path('/private/tmp/arch-wt-concat-sizing'),['doc/Arch_AI_Reference_Card.md','doc/ARCH_HDL_Specification.md'])]:
    t=git(repo,'log','--all','--since=2026-09-01','--format=%H %aI %s','--',*paths);(E/(label+'-git-history.txt')).write_text(t);logs[label]=t
(O/'prompt-history.md').write_text('''# Prompt / documentation history through v51

This is a reconstruction from surviving frozen experiment files and repository history, not a claim that every exploratory revision was preserved. **The exact total chronological prompt revisions and the exact number caused by a specific failure cannot be recovered.** Do not replace either unknown with 51: version labels also cover evaluator-only changes, replays and tool experiments; v8 and v50 identify multiple experiments. Some shared docs were edited outside the run directory and subsequently overwritten, and several metadata files inherited stale dates.

Recovered counts are in [prompt-history-counts.json](disclosure-evidence/prompt-history-counts.json); full per-version/per-role SHA-256 values and original source paths are in [prompt-hashes.csv](disclosure-evidence/prompt-hashes.csv) and [history-inventory.json](disclosure-evidence/history-inventory.json). Each distinct byte sequence is committed in `disclosure-evidence/prompt-blobs/<sha256>`. Count content states, not independent experimental revisions. The inventory includes all surviving files in the skill reference set and separately records dynamic prompt-building driver/configuration sources and MCP instructions.

Dates below are earliest recorded **run start** for that experiment, not inferred edit dates. “Not recovered” is intentional. Change/trigger summaries combine contemporaneous report/metadata evidence and the experiment's diagnostic scope; a problem name in a directory is not proof that documentation changed. Links let reviewers inspect the supporting record and distinguish prepared-only artifacts from execution. Revisions with no saved prompt snapshot remain gaps, not invented inheritance. Compiler Git dates are in [arch-docs-git-history.txt](disclosure-evidence/arch-docs-git-history.txt); driver dates are in [cvdp-driver-git-history.txt](disclosure-evidence/cvdp-driver-git-history.txt). Bulk commit dates do not establish the original edit time.

'''+tab(['Label','Observed run date','Change / experiment','Trigger / scope','Recovered evidence counts','Evidence'],rows)+'''

## Recovered states per file role

'''+tab(['Role','Distinct content hashes'],sorted(stats['role_states'].items()))+'''

## Important disclosure points

- Naming recommendations were removed after named-port failures; timing wording changed after convolutional/morse concerns; FSM preference was clarified after thermostat; reset guidance and syntax diagnostics followed observed failures. These were adaptive changes, not a single preregistered prompt.
- A/C receive ARCH language documentation; B receives the SV style guide. Whole-file token counts in the v51 package do not prove the complete spec was loaded on every attempt.
- v51's actual cumulative store policy is in its frozen PROTOCOL.md and run metadata. Stale experiment.json independence/reset wording is not the executed policy.
- No historical prompt or candidate was changed by this audit. Exact revision totals and a fully timestamped problem-trigger count require missing historical snapshots/change records; those claims remain unsupported.
''')

# Compiler inventory is derived from the exact v51 pin, not the current checkout.
pin='165841f187ae6c26349ee59b23b4b63bc8ecf60d';repo=Path('/private/tmp/arch-wt-concat-sizing')
source=git(repo,'show',pin+':src/parser.rs');lines=source.splitlines();snips=[]
for i,line in enumerate(lines):
    if 'match pragma_name.name.as_str()' in line:snips.extend(f'{j+1}: {lines[j]}' for j in range(i,min(i+17,len(lines))))
(E/'compiler-pragma-parser.txt').write_text('Compiler '+pin+' src/parser.rs\n'+'\n'.join(snips)+'\n')
accepted=set(re.findall(r'"([a-z_]+)" => [a-z_]+ = true','\n'.join(snips)))
assert accepted=={'cdc_safe','rdc_safe','comb_loops_allowed','allow_dead_skid_feedback'}
countrows=list(csv.DictReader((E/'pragma-counts.csv').open()));summary=json.loads((E/'pragma-summary.json').read_text())
nonzero=[r for r in countrows if any(int(r[n]) for n in accepted)]
v51=[r for r in countrows if r['root']=='cvdp-v51'];ve=[r for r in countrows if r['root'].startswith('verilogeval')]
ph=['root','experiment','lane','run','population','files','cdc_safe','rdc_safe','comb_loops_allowed','allow_dead_skid_feedback']
(O/'pragma-count-report.md').write_text(f'''# Suppression pragma audit

**Historical count is not zero.** The scan found {summary['physical_occurrences']} executable pragma occurrences in {summary['files']} physical candidate/source files across the explicitly enumerated roots; {summary['unique_hit_contents']} distinct file contents contain a hit. Raw counts include saved snapshots/replay copies, which are separated in the tables rather than claimed as independent model uses. Source: [pragma-summary.json](disclosure-evidence/pragma-summary.json), [pragma-hits.csv](disclosure-evidence/pragma-hits.csv).

The v51 evaluated-source population has **zero** hits; historical hits belong to GFCM candidates. VerilogEval roots scanned also have zero hits. Do not generalize zero to the earlier CVDP/Claude/DeepSeek/v50 populations.

Exact accepted module pragmas at v51 compiler `{pin}`: `cdc_safe`, `rdc_safe`, `comb_loops_allowed`, `allow_dead_skid_feedback`. They suppress CDC, reset-domain, combinational-loop and dead-skid feedback checks respectively. Parser evidence: [compiler-pragma-parser.txt](disclosure-evidence/compiler-pragma-parser.txt). This inventory covers `pragma` syntax, not every possible annotation or compiler command-line switch.

## Nonzero groups

'''+tab(ph,[[r[k] for k in ph] for r in nonzero])+'''

## v51 and VerilogEval groups (including zero-hit source groups)

'''+tab(ph,[[r[k] for k in ph] for r in v51+ve])+'''

SV lane B does not generate ARCH sources; its ARCH pragma count is zero/not applicable, not an audited absence of SV suppression constructs. Full per-lane/per-run groups, including all zero-hit groups, are in [pragma-counts.csv](disclosure-evidence/pragma-counts.csv). Every scanned path/hash is in [pragma-files.csv](disclosure-evidence/pragma-files.csv); hits include source lines.

Reproduce with `python3 scripts/task7b_pragma_audit.py --roots runs/2026-09/disclosure-evidence/pragma-roots.json --out /private/tmp/task7b-pragma-recheck`. The script strips comments and strings before matching, scans existing physical files, skips tool/docs/store trees and records snapshots/replays separately. Roots include both benchmark repositories plus the historical Codex worktrees and dedicated v51 run; their exact paths are committed in the roots JSON. It does not scan unreachable Git objects or recover deleted untracked candidates, and duplicate mirrored archival files are not independent implementations. No root was modified.
''')

print(json.dumps(stats,indent=2))

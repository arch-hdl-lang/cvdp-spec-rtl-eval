import csv, hashlib, json, re, shutil, statistics, subprocess, tarfile
from pathlib import Path

BASE = Path('/Users/shuqingzhao/github/cvdp-v51-codex/runs/2026-09/gpt5-mini-cumulative-v51')
OUT = Path('/private/tmp/v51-paper-reviewer-2026-09-17')
LANES = {'A': 'arch-full', 'B': 'sv-symmetrized', 'C': 'arch-noretrieval'}

def write(path, value):
    p = OUT / path
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(value)

def dump(path, value):
    write(path, json.dumps(value, indent=2) + '\n')

def copy(src, dst):
    p = OUT / dst
    p.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src, p)

def table(headers, rows):
    return '\n'.join(['| ' + ' | '.join(headers) + ' |', '|' + '|'.join(['---'] * len(headers)) + '|'] + ['| ' + ' | '.join(map(str,r)) + ' |' for r in rows])

def csvout(path, rows):
    p = OUT / path
    p.parent.mkdir(parents=True, exist_ok=True)
    with p.open('w') as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)

OUT.mkdir(exist_ok=False)
pins = json.loads((BASE/'input-pins.json').read_text())
verified = []
for name, expected in pins.items():
    actual = hashlib.sha256((BASE/name).read_bytes()).hexdigest()
    assert actual == expected, name
    verified.append({'path': name, 'sha256': actual, 'included': name != 'stack/bin/arch'})
    if name != 'stack/bin/arch': copy(BASE/name, 'frozen-inputs/'+name)
copy(BASE/'input-pins.json', 'provenance/original-input-pins.json')
dump('provenance/input-verification.json', verified)
copy(Path('/Users/shuqingzhao/Downloads/TASK5.md'), 'provenance/TASK5-original.md')

cases, attempts, advice, meta, summaries, halves = [], [], [], {}, [], []
commands, interrupted = [], []
for lane, directory in LANES.items():
    for rep in range(1,4):
        run = BASE/'runs'/directory/f'run{rep}'
        m = json.loads((run/'run.json').read_text()); meta[lane,rep] = m
        assert m['completed_problems'] == 50
        copy(run/'run.json', f'raw/{lane}/r{rep}/run.json')
        copy(run/'results.csv', f'raw/{lane}/r{rep}/results.csv')
        these = []
        for position, pid in enumerate(m['problems'],1):
            p = run/pid; f = json.loads((p/'final.json').read_text())
            copy(p/'final.json', f'raw/{lane}/r{rep}/{pid}/final.json')
            aa = f['attempts']
            assert 1 <= len(aa) <= 5
            assert f['passed'] == (aa[-1]['gate']['status'] == 'pass')
            for a in aa:
                if a['gate']['status'] == 'pass': assert a['gate']['seed_results'] == 'pass,pass,pass,pass,pass'
            u = lambda k: sum(a['usage'].get(k) or 0 for a in aa)
            c = dict(lane=lane, repetition=rep, order=position, problem=pid,
                     first_pass=aa[0]['gate']['status']=='pass', final_pass=f['passed'],
                     evaluated_attempts=len(aa), repairs=len(aa)-1,
                     artifact_followups=sum(a.get('artifact_completion',{}).get('followups_used',0) for a in aa),
                     uncached_input=u('input_tokens'), cache_read_input=u('cache_read_input_tokens'),
                     cache_write_input='', output=u('output_tokens'),
                     agent_wall_s=round(sum(a['agent_wall_s'] for a in aa),3),
                     gate_wall_s=round(sum(a['gate']['gate_wall_s'] for a in aa),3),
                     source_record=f'raw/{lane}/r{rep}/{pid}/final.json')
            cases.append(c); these.append(c)
            for a in aa:
                ad = p/f"attempt_{a['attempt']:02}"
                dst = f"candidates/{lane}/r{rep}/{pid}/{ad.name}"
                for pattern in ['*.arch','*.sv','response.txt','artifact-completion.json']:
                    for src in ad.glob(pattern): copy(src, dst+'/'+src.name)
                for src in ad.glob('*.arch' if lane != 'B' else '*.sv'):
                    if src.stem == f['top_module'] and a.get('candidate_sha256'):
                        assert hashlib.sha256(src.read_bytes()).hexdigest() == a['candidate_sha256'], src
                attempts.append(dict(lane=lane,repetition=rep,problem=pid,attempt=a['attempt'],
                    status=a['gate']['status'],seed_results=a['gate']['seed_results'],
                    uncached_input=a['usage']['input_tokens'],cache_read_input=a['usage']['cache_read_input_tokens'],
                    cache_write_input='',output=a['usage']['output_tokens'],agent_wall_s=a['agent_wall_s'],gate_wall_s=a['gate']['gate_wall_s'],
                    artifact_followups=a.get('artifact_completion',{}).get('followups_used',0),
                    agent_timed_out=a.get('agent_timed_out'),candidate_sha256=a.get('candidate_sha256'),
                    tool_calls=json.dumps(a['tool_calls'])))
                cp = ad/'command.json'
                if cp.exists(): commands.append(dict(lane=lane,repetition=rep,problem=pid,attempt=a['attempt'],command=json.loads(cp.read_text())))
                if lane == 'A':
                    for line in (ad/'stream.jsonl').read_text().splitlines():
                        event=json.loads(line); item=event.get('item',{})
                        if event.get('type')=='item.completed' and item.get('tool')=='arch_advise':
                            result='\n'.join(x.get('text','') for x in item.get('result',{}).get('content',[]) if x.get('type')=='text')
                            advice.append(dict(repetition=rep,problem=pid,attempt=a['attempt'],arguments=item.get('arguments'),result=result))
            interrupted.extend(str(q.relative_to(BASE)) for q in p.glob('*.aborted-*'))
        summary=dict(lane=lane,repetition=rep,first_pass=sum(c['first_pass'] for c in these),final_pass=sum(c['final_pass'] for c in these))
        for k in ['repairs','evaluated_attempts','artifact_followups','uncached_input','cache_read_input','output','agent_wall_s','gate_wall_s']:
            summary[k]=sum(c[k] for c in these)
        summaries.append(summary)
        for label, subset in [('first25',these[:25]),('last25',these[25:])]:
            halves.append(dict(lane=lane,repetition=rep,half=label,first_pass=sum(c['first_pass'] for c in subset),final_pass=sum(c['final_pass'] for c in subset),mean_attempts=sum(c['evaluated_attempts'] for c in subset)/25))

assert len(cases)==450
assert [(sum(c['first_pass'] for c in cases if c['lane']==l),sum(c['final_pass'] for c in cases if c['lane']==l),sum(c['repairs'] for c in cases if c['lane']==l)) for l in LANES] == [(88,137,137),(101,133,126),(99,132,130)]
csvout('tables/cases.csv', cases); csvout('tables/attempts.csv', attempts); csvout('tables/run-summary.csv',summaries); csvout('tables/order-halves.csv', halves)
dump('provenance/captured-attempt-commands.json',commands)
dump('provenance/aborted-attempt-directories.json',interrupted)
write('learning/advice-calls.jsonl',''.join(json.dumps(x)+'\n' for x in advice))

snapcounts=[]
for rep in range(1,4):
    for boundary in ['before','after']:
        name=f'run{rep}-{boundary}'; root=BASE/'learning-snapshots'/name
        manifest=json.loads((BASE/'learning-snapshots'/f'{name}.json').read_text())
        for rel,h in manifest.items(): assert hashlib.sha256((root/rel).read_bytes()).hexdigest()==h
        copy(BASE/'learning-snapshots'/f'{name}.json',f'learning/snapshots/{name}.json')
        events=root/'events.jsonl'; es=[json.loads(s) for s in events.read_text().splitlines()] if events.exists() else []
        if events.exists(): copy(events,f'learning/snapshots/{name}-events.jsonl')
        snapcounts.append(dict(repetition=rep,boundary=boundary,total=len(es),feature=sum(e['kind']=='feature' for e in es),error_fix=sum(e['kind']=='error_fix' for e in es)))
for r in [1,2]:
    assert json.loads((BASE/f'learning-snapshots/run{r}-after.json').read_text()) == json.loads((BASE/f'learning-snapshots/run{r+1}-before.json').read_text())
csvout('tables/store-size.csv',snapcounts)

learning=[]
for r in range(1,4):
    qq=[x for x in advice if x['repetition']==r]; earlier=otherfix=0; same=set(); matched=0
    positions={p:i for i,p in enumerate(meta['A',r]['problems'])}
    for q in qq:
        matched += '── match #' in q['result']
        refs=re.findall(r'/run([123])/(cvdp_copilot_[^/\s]+)/',q['result'])
        if any(int(n)<r for n,p in refs): earlier+=1
        if any(int(n)<r and p==q['problem'] for n,p in refs): same.add(q['problem'])
        args=q['arguments']
        if not args.get('feature',False) and any(int(n)==r and p!=q['problem'] and positions.get(p,999)<positions[q['problem']] for n,p in refs): otherfix+=1
    learning.append(dict(repetition=r,queries=len(qq),matched_queries=matched,feature_queries=sum(q['arguments'].get('feature',False) for q in qq),queries_with_prior_repetition=earlier,problems_with_prior_same_problem=len(same),error_fix_queries_with_earlier_problem_same_rep=otherfix))
csvout('tables/learning-retrieval.csv',learning)

report=['# v51 CVDP results for paper review','', 'Completed GPT-5-mini-2025-08-07 / high-effort experiment: 50 problems × 3 lanes × 3 stages = 450 completed cases. This is the CVDP portion only; no v51 VerilogEval run is included. Later user-authorized protocol changes supersede the original TASK5 instructions.','', '## Results','',table(['Lane','Stage','First /50','Final /50','Repairs','Artifact followups'],[(s['lane'],s['repetition'],s['first_pass'],s['final_pass'],s['repairs'],s['artifact_followups']) for s in summaries]),'', '## Lane aggregates','']
agg=[]; tokens=[]
for l in LANES:
    cc=[c for c in cases if c['lane']==l]; ss=[s for s in summaries if s['lane']==l]
    agg.append([l,sum(c['first_pass'] for c in cc),sum(c['final_pass'] for c in cc),f"{statistics.mean(s['first_pass'] for s in ss):.2f} [{min(s['first_pass'] for s in ss)}–{max(s['first_pass'] for s in ss)}]",f"{statistics.mean(s['final_pass'] for s in ss):.2f} [{min(s['final_pass'] for s in ss)}–{max(s['final_pass'] for s in ss)}]",sum(c['repairs'] for c in cc),f"{statistics.mean(c['evaluated_attempts'] for c in cc):.3f}"])
    tokens.append([l,*[f"{sum(c[k] for c in cc):,} / {statistics.mean(c[k] for c in cc):,.1f}" for k in ['uncached_input','cache_read_input','output']], 'not reported', f"{statistics.mean(c['agent_wall_s']+c['gate_wall_s'] for c in cc):.1f}"])
report += [table(['Lane','First /150','Final /150','Mean first [range] /50','Mean final [range] /50','Repairs','Mean evaluated attempts'],agg),'','A final success: 137/150 (91.33%); B: 133/150 (88.67%); C: 132/150 (88.00%). A exceeds B by four case passes (2.67 percentage points) and C by five (3.33 pp), but has fewer first-pass successes and more repairs. These descriptive differences are not a significance or causal claim.','', '## Tokens and time','',table(['Lane','Uncached input total /mean case','Cache-read input total /mean case','Output total /mean case','Cache-write','Mean agent+gate seconds/case'],tokens),'', 'Output includes reported reasoning output; do not add reasoning tokens again. Input and cache-read columns are disjoint in the normalized driver records. Cache-write is unavailable/null, not zero. Tokens include recorded artifact-completion followups of evaluated attempts but exclude abandoned interrupted sessions; not a full billing total. No dollar cost is reported. Mean time sums recorded agent and gate durations, not calendar span, queue time, or billing pauses. Per-attempt tool calls and raw usage fields are in tables/attempts.csv and raw/*/*/*/final.json.','', '## A versus C: combined-tooling difference','']
delta=[]
for r in range(1,4):
    a=next(s for s in summaries if s['lane']=='A' and s['repetition']==r);c=next(s for s in summaries if s['lane']=='C' and s['repetition']==r)
    delta.append([r,a['first_pass']-c['first_pass'],a['final_pass']-c['final_pass'],a['repairs']-c['repairs']])
report += [table(['Stage','A−C first passes','A−C final passes','A−C repairs'],delta+[['Mean',-11/3,5/3,7/3]]),'', 'A−C combines MCP availability, runtime tool interactions and learning retrieval. It does not isolate learning-store benefit. A stages retain history across repeated tasks and must not be treated as three independent replications.','', '## Never passed in any stage','']
for l in LANES:
    never=[p for p in meta[l,1]['problems'] if not any(c['final_pass'] for c in cases if c['lane']==l and c['problem']==p)]
    report.append(f"- {l}: "+(', '.join(never) if never else 'none'))
report += ['', '## Requested sentinel problems','',table(['Problem','Lane','Stage','First','Final','Repairs'],[(c['problem'],c['lane'],c['repetition'],c['first_pass'],c['final_pass'],c['repairs']) for c in cases if 'perf_counters_' in c['problem'] or 'clock_jitter_detection_' in c['problem']]),'', '## Order analysis (descriptive, different problems in each half)','',table(['Lane','Stage','Half','First /25','Final /25','Mean attempts'],[[h[k] for k in ['lane','repetition','half','first_pass','final_pass','mean_attempts']] for h in halves]),'', 'First and last halves contain different fixed-order problems. A difference cannot establish a learning effect without controlling task difficulty.','', '## Learning-store exposure','',table(list(learning[0]),[list(x.values()) for x in learning]),'',table(list(snapcounts[0]),[list(x.values()) for x in snapcounts]),'', 'Earlier-problem error/fix counts above count queries containing at least one returned, absolute-path-attributable earlier-problem entry in the same stage; they are lower bounds because relative source paths may be ambiguous. Retrieved does not mean applied or causally helpful.','', 'Feature entries are compiler-harvested documentation, inserted after parsing before later compilation checks; they carry no evaluator pass status. Error/fix entries indicate compiler failure followed by compiler success, not behavior validation. The external evaluator does not promote/delete store entries. Review learning/worsened-cases.md for 13 regressions: current failed-candidate self-retrieval, duplicate-looking paths, missing successful history, and correct advice ignored. Some improvements (joiner/thermostat) are consistent with useful advice, but no counterfactual demonstrates benefit.','', '## Interpretation boundaries','', '- First pass means first evaluated candidate after up to two bounded local artifact-completion followups; it is not necessarily the first raw output. Repairs count subsequent black-box evaluated candidates, capped at four.', '- Local artifact validation was NOT simulator-symmetric: ARCH check/build plus top-name check for A/C; local Icarus compilation for B. The later proposal to run all generated SV through pinned Icarus was not applied.', '- A starts empty once, then persists across stages. r2/r3 may retrieve earlier solutions to the exact same problem. This differs from independent runs and from strictly cross-problem-only retrieval.', '- A has higher final success but no overall first-pass or repair-count advantage. B uses fewer reported tokens. No causal advantage of ARCH, MCP, or the learning store follows from these aggregates alone.', '- Run artifacts contain historical archived_* fields. Do not mistake those for current v51 scores; use gate status in final.json or normalized tables/cases.csv.', '- Original results.csv attempts column follows driver repair-count convention. Normalized tables explicitly separate evaluated_attempts and repairs.', '- Proposed compiler insertion deferral, validation-aware retrieval, feature disabling, relevance filtering and new preflight changes are not incorporated. No post-hoc diagnostic rerun is substituted into v51.', '- Per-case outcomes are paired across the same problems; 450 cases are not 450 independent problem samples. No statistical-significance claim is supplied.', '', 'See 00-stack.md, 20-harness-and-provenance.md, and REVIEWER_HANDOFF.md.']
write('10-results.md','\n'.join(report)+'\n')

copy(Path('/private/tmp/v51-worsened-store-review/REPORT.md'), 'learning/worsened-cases.md')
copy(Path('/private/tmp/v51-first-pass-review/REPORT.md'), 'analysis/first-pass-review-interim.md')
dump('provenance/package-validation.json', dict(cases=len(cases),evaluated_attempts=len(attempts),frozen_inputs_verified=len(verified),snapshot_boundaries_verified=True,advice_calls=len(advice),source=str(BASE)))
csvout('tables/reference-documents.csv',[dict(lane=l,path=p,sha256=hashlib.sha256((BASE/p).read_bytes()).hexdigest(),bytes=(BASE/p).stat().st_size,token_count='not independently measured') for l,p in [('A/C','skill/arch-programming/references/Arch_AI_Reference_Card.md'),('A/C','skill/arch-programming/references/ARCH_HDL_Specification.md'),('B','stack/VerilogCodingStyle.md')]])
write('00-stack.md', '''# Executed stack and protocol

- Model: gpt-5-mini-2025-08-07; effort high; OpenAI API through Codex app-server bridge. Captured run metadata reports codex-cli 0.142.5. This is neither Opus nor the originally requested GPT-5.5 experiment.
- Compiler commit: 165841f187ae6c26349ee59b23b4b63bc8ecf60d. Binary SHA-256: d081282bb149a2db15dfc532331f3437d00616114a8c79c1b774bacb4550cedd. Directory/server names containing v0.72.2 are historical labels, not evidence of an unmodified released compiler.
- OSVB image: ghcr.io/hdl/sim/osvb@sha256:6fc999d943f1b8f8c49e7221459ae01e57afd33f7e73c3734b9a65be25e7f434; Icarus evaluator. Frozen evaluator and all adapters are included.
- Dataset SHA-256: 04e4e60b6228cd8d33fae0f794c756656eb81f657ff76a227c56f1899e07362c.
- A: ARCH documentation + MCP + error/fix and feature retrieval, initially empty private store retained across all three stages. B: SystemVerilog with reference documentation and shell lint/compiler access, no MCP. C: ARCH documentation with shell tooling, no MCP/learning.
- Fresh model session per evaluated attempt; previous candidate, numbered cumulative evaluator feedback and repair ledger carry the repair history. No conversational context is carried between different problems. A's explicit store is the exception for persistent knowledge.
- Same fifty problems, same order, five seeds 1–5, max four repairs, up to two bounded local artifact followups. Three lanes concurrent, stages sequential within a lane.
- Exact enabled/disabled feature configuration, MCP server definition, model/effort, timestamps, source hashes and isolation evidence: raw/A|B|C/r1|r2|r3/run.json. Exact invocation arrays: provenance/captured-attempt-commands.json. Static scripts/settings/prompts: frozen-inputs/.
- Shared ~/.arch/learn was not used by this run; run metadata records its unchanged fingerprint. A private store boundaries and hashes verified during packaging. Existing no-learn protections remain in the frozen driver.
- ARCH/SV reference document byte counts and hashes are in tables/reference-documents.csv. Exact tokenizer-based reference counts were not recovered/measured for this package; do not substitute bytes or historical counts. Actual per-attempt model token usage is available.

## Metadata correction (frozen files preserved)

experiment.json contains stale learning_store='empty per repetition' and selection wording describing independent repetitions. The same file's learning_policy, PROTOCOL.md, executed driver learning_home(), run metadata and snapshot continuity establish the actual cumulative policy. Its intervention label 'shared ... final compilation validation' does not mean identical simulator compilation for every lane: see the local-validation asymmetry in 10-results.md. Do not quote these stale shorthand fields as executed methodology.

Compiler binary omitted from the review archive; hash and source commit retained. This is an auditable results package, not a portable one-command execution environment. Frozen scripts retain original absolute paths and external runtime dependencies. Full traces/simulator logs remain at the original run location, linked in provenance/source-location.txt.
''')
write('provenance/source-location.txt',str(BASE)+'\n')
write('REVIEWER_HANDOFF.md','''# Paper reviewer handoff: v51

Read 10-results.md first, then 00-stack.md and 20-harness-and-provenance.md. Validate tables/cases.csv against raw/*/*/*/final.json. All 450 cases are complete. No new LLM runs or score substitutions were made while packaging.

Suggested paper statement: "On 50 CVDP problems evaluated over three stages with GPT-5 mini at high reasoning effort, full ARCH tooling achieved 137/150 final case passes, compared with 133/150 for SystemVerilog and 132/150 for ARCH without MCP/retrieval. Full tooling had fewer first-pass successes (88 versus 101 and 99) and more evaluated repairs (137 versus 126 and 130). Its learning store persisted across stages, so these results do not isolate retrieval effects or represent independent repetitions."

Please examine: (1) appropriate repeated-task/cumulative-learning framing; (2) artifact followup accounting and compiler-check asymmetry; (3) harness modifications and parameter/reset/timing contracts; (4) token/time accounting exclusions; (5) whether modest final-pass differences support the paper's claims; (6) lack of causal evidence for feature retrieval.

Do not claim that larger stores improve performance, that A has a repair-count advantage, that all features represent working solutions, that automatic assertions supplied an advantage, or that this package completes TASK5's VerilogEval portion. Do not combine diagnostic reruns with official v51 outcomes. The interim first-pass review is explicitly an earlier partial-run investigation; final aggregates are in 10-results.md.

Changes discussed after v51 are on hold and absent from the executed run. This handoff does not authorize reruns, compiler edits, or alterations of the archived data.
''')
write('README.md','''# v51 reviewer package

- REVIEWER_HANDOFF.md: suggested claims and review questions.
- 10-results.md: final scores, token/time accounting, failures, order and learning analysis.
- 00-stack.md: executed configuration and stale metadata corrections.
- 20-harness-and-provenance.md: evaluation caveats and source/diff provenance.
- tables/: normalized case/attempt/aggregate CSVs.
- raw/: nine original results.csv/run.json pairs and 450 final.json records.
- candidates/: saved evaluated ARCH/SV candidates, generated SV, agent responses and completion records.
- learning/: extracted completed advice calls, snapshot event streams/manifests, regression review.
- frozen-inputs/: exact pinned prompts, documentation, dataset, driver, evaluator and MCP source; compiler binary excluded.
- provenance/: input hashes, commands, interrupted-attempt inventory and validation.

SHA256SUMS.json covers every packaged file except itself. verify_package.py validates hashes and independently recomputes headline scores. Absolute links in older diagnostic reports refer to original local evidence; advice extracts and candidate copies are included for portable review. No credentials, global learning store, waveforms or full raw model streams are intentionally packaged.
''')
print(json.dumps(dict(output=str(OUT),cases=len(cases),attempts=len(attempts),advice=len(advice),summaries=summaries),indent=2))

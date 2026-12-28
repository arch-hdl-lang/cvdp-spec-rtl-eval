#!/usr/bin/env python3
"""Read-only source audit; writes disclosure artifacts only. No model/simulator calls."""
import ast, csv, difflib, hashlib, json, re, shutil, subprocess
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'runs/2026-09'; EV=OUT/'disclosure-evidence'
PKG=ROOT/'reviewer-packages/v51-paper-reviewer-2026-09-17'
FROZEN=PKG/'frozen-inputs'
ARCH=Path('/private/tmp/arch-wt-concat-sizing')
HIST=[Path('/private/tmp/task5-codex-gpt55-cvdp/runs/2026-09'),Path('/private/tmp/task5-deepseek-cvdp/runs/2026-09'),Path('/Users/shuqingzhao/github/cvdp-v51-codex/runs/2026-09'),OUT]
UP=Path('/Users/shuqingzhao/github/cvdp_benchmark/full_dataset/cvdp_v1.0.4_nonagentic_code_generation_no_commercial.jsonl')

def sha(b):return hashlib.sha256(b).hexdigest()
def dump(p,x):p.parent.mkdir(parents=True,exist_ok=True);p.write_text(json.dumps(x,indent=2)+'\n')
def copy(p,q):q.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(p,q)
def csvwrite(p,rows):
    p.parent.mkdir(parents=True,exist_ok=True)
    with p.open('w') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def mdcell(x):return str(x).replace('|','\\|').replace('\n',' ')
def unified(before,after,filename):
    lines=difflib.unified_diff(before.splitlines(True),after.splitlines(True),fromfile='upstream/'+filename,tofile='v51/'+filename)
    return ''.join(line if line.endswith('\n') else line+'\n\\ No newline at end of file\n' for line in lines)
def table(head,rows):return '\n'.join(['| '+' | '.join(head)+' |','|'+'|'.join(['---']*len(head))+'|']+['| '+' | '.join(mdcell(v) for v in row)+' |' for row in rows])
def version(name):
    matches=re.findall(r'(?:^|-)v(\d+)(?=-|$)',name)
    if matches:return int(matches[-1])
    for marker,v in [('numbered-feedback',1),('saved-candidates-guarded',2),('v50-',50)]:
        if marker in name:return v
    return None

EV.mkdir(exist_ok=True)
up={x['id']:x for x in map(json.loads,UP.read_text().splitlines())}
frozen={x['id']:x for x in map(json.loads,(FROZEN/'protocol/dataset.jsonl').read_text().splitlines())}
selected=[x['id'] for x in json.loads((FROZEN/'experiment.json').read_text())['problems']]
assert len(selected)==50
changed=[pid for pid in selected if up[pid]['harness']['files']!=frozen[pid]['harness']['files']]
dump(EV/'dataset-provenance.json',{'upstream_checkout_commit':'5399ab3e5cf512c1147b45dc75cbca11d489c229','upstream_dataset_path':str(UP),'upstream_dataset_sha256':sha(UP.read_bytes()),'upstream_dataset_entries':len(up),'frozen_dataset_sha256':sha((FROZEN/'protocol/dataset.jsonl').read_bytes()),'selected_ids':selected,'changed_problem_ids':changed,'warning':'Downloaded full_dataset file is not tracked by upstream Git; checkout commit alone does not pin its bytes.'})

# Recover all available distinct top-level experiment names, preferring original
# on-disk experiments, then the committed worktree snapshot for missing files.
dirs={}
for root in HIST:
    for p in sorted(root.iterdir()):
        if p.is_dir() and version(p.name) is not None:dirs.setdefault(p.name,[]).append(p)
snapshots=[];histrows=[];evaluator_snapshots=[]
roles=['prompts/lane-A-arch-full.md','prompts/lane-B-sv-symmetrized.md','prompts/lane-C-arch-noretrieval.md','prompts/arch.jsonl','prompts/direct-verilog.jsonl','skill/arch-programming/SKILL.md','skill/arch-programming/references/Arch_AI_Reference_Card.md','skill/arch-programming/references/ARCH_HDL_Specification.md','stack/arch-v0.72.2/doc/Arch_AI_Reference_Card.md','stack/arch-v0.72.2/doc/ARCH_HDL_Specification.md','stack/VerilogCodingStyle.md']
for name,locations in sorted(dirs.items(),key=lambda x:(version(x[0]),x[0])):
    dates=[];datefiles=[]
    for loc in locations:
        for r in list(loc.glob('runs/*/run*/run.json'))+list(loc.glob('*/run*/run.json')):
            try:d=json.loads(r.read_text())
            except Exception:continue
            if d.get('started'):dates.append(d['started']);datefiles.append(str(r))
    observed=min(dates) if dates else 'not recovered'
    records=[]
    for role in roles:
        src=next((p/role for p in locations if (p/role).is_file()),None)
        if src:
            h=sha(src.read_bytes());blob=EV/'prompt-blobs'/h
            if not blob.exists():copy(src,blob)
            records.append(dict(role=role,sha256=h,source=str(src),blob=str(blob.relative_to(OUT))))
    evidence=[]
    for fn in ['REPORT.md','README.md','experiment.json','provenance.json','prompt-change.json','protocol/manifest.json','protocol/dataset.manifest.json','protocol/corrected-dataset-v1.manifest.json']:
        src=next((p/fn for p in locations if (p/fn).is_file()),None)
        if src:
            dst=EV/'history'/name/fn;copy(src,dst);evidence.append(str(dst.relative_to(OUT)))
    datasets=[]
    for loc in locations:
        for f in loc.glob('protocol/*.jsonl'):
            try:dd={x['id']:x for x in map(json.loads,f.read_text().splitlines())};assert all('harness' in x for x in dd.values())
            except Exception:continue
            if not any(t['sha256']==sha(f.read_bytes()) for t in datasets):
                datasets.append(dict(path=str(f),sha256=sha(f.read_bytes())))
                snapshots.append(dict(name=name,version=version(name),observed=observed,path=str(f),data=dd))
    for rel in ['evaluator/evaluate_candidate.py','protocol/code/scripts/evaluate_candidate.py']:
        src=next((p/rel for p in locations if (p/rel).is_file()),None)
        if src:
            h=sha(src.read_bytes());copy(src,EV/'evaluator-blobs'/h)
            evaluator_snapshots.append(dict(experiment=name,version=version(name),observed=observed,path=str(src),sha256=h))
    histrows.append(dict(experiment=name,version=version(name),first_run_started_observed=observed,date_source_files=datefiles,documents=records,evidence=evidence,datasets=datasets))
dump(EV/'history-inventory.json',histrows);dump(EV/'evaluator-snapshots.json',evaluator_snapshots)

# Capture available failure records rather than inferring causality from a name.
failures={}
for name,locations in dirs.items():
    for loc in locations:
        for run in list(loc.glob('runs/*/run*'))+list(loc.glob('*/run*')):
            if not run.is_dir():continue
            for f in run.glob('cvdp_copilot_*/final.json'):
                try:d=json.loads(f.read_text());aa=d['attempts']
                except Exception:continue
                if not aa or aa[0].get('gate',{}).get('status')=='pass':continue
                pid=f.parent.name;key=(name,run.parent.name,run.name,pid)
                failures.setdefault(key,dict(experiment=name,version=version(name),lane=run.parent.name,run=run.name,problem=pid,source=str(f),first_gate=aa[0].get('gate'),final_pass=d.get('passed')))
dump(EV/'historical-first-failures.json',list(failures.values()))

special={
'16qam_mapper_0006':('v13', 'Remove private ERROR_THRESHOLD lookup; external threshold 1 is a candidate-informed common-value assumption, NOT uniquely entailed by the original spec.', ['threshold','error']),
'64b66b_encoder_0001':('v13','Replace race-prone encoder test with low-edge input drives, settled registered outputs and async-reset check.',['registered','cycle','reset']),
'GFCM_0001':('v13','Retain positive-edge handoff deadline and add source-pulse integrity tests.',['glitch','rising','edge']),
'axi_stream_upscale_0001':('v6','Replace timing-specific checker with accepted-input/output handshake scoreboard and formatting checks.',['ready','valid','reset','sign']),
'clock_jitter_detection_module_0003':('v3','Replace prior jitter test with public clock-monitor contract; explicit evaluation assumptions require disclosure.',['jitter','threshold','cycle']),
'convolutional_encoder_0001':('v13','Remove private shift_reg assertion; verify public encoded history and reset.',['shift','reset','output']),
'decode_firstbit_0001':('v4 + v13','Freeze public parameters; replace truthiness/racy validity handling with numeric valid and settled public-output checks. Total parameterized latency remains an acknowledged ambiguity.',['valid','latency','register']),
'digital_dice_roller_0001':('v9','Replace internal-register-dependent dice checks with public-output range/hold checks; disclose chosen range contract.',['counter','random','dice']),
'digital_stopwatch_0001':('v1','Replace stopwatch test with public-interface time-counting contract; also restrict initialization to inputs.',['second','start_stop','hour']),
'hebbian_rule_0017':('v5 diagnostics + v8 scoreboard','Repair diagnostic formatting, then state-driven four-sample modular-arithmetic scoreboard accepting serial and branched paths.',['state','weight','reset']),
'packet_controller_0001':('v1','Replace LogicArray truthiness with numeric nonzero test for tx_start_o; restrict initializer to inputs.',['tx_start','transmit','output']),
'perf_counters_0001':('v4 + v7 + v8','Freeze CNT_W=8; settle sampling; replace scoreboard and explicitly specify clear/read/simultaneous-trigger behavior. These added timing choices are evaluation contracts.',['sw_req','cpu_trig','reset']),
'restoring_division_0001':('v2 + v12','Input-only guard/protocol, then corrected divider reset sequencing and public-interface checking; no direct internal-state writes.',['reset','quotient','remainder']),
'sync_lifo_0001':('v13','One modeled edge per push/pop; settled reads; occupancy, overflow, underflow and reset/reuse checks. Undefined simultaneous push/pop priority is not tested.',['push','pop','read_en','write_en']),
'ttc_lite_0001':('v13','Replace private/live-state-dependent reads with public register-map scoreboard and settled read-enable sampling.',['read','register','counter']),
'vending_machine_0001':('v3','Public-interface selection/payment/dispense/refund contract replaces former test.',['selection','coin','change']),
}
fixed={'16qam_mapper_0001','binary_to_one_hot_decoder_0001','comparator_0001','palindrome_3b_0002','sequencial_binary_to_one_hot_decoder_0001','matrix_multiplier_0001'}
table_rows=[];details=[]
for pid in changed:
    short=pid.removeprefix('cvdp_copilot_');uf=up[pid]['harness']['files'];vf=frozen[pid]['harness']['files']
    files=[f for f in sorted(set(uf)|set(vf)) if uf.get(f)!=vf.get(f)]
    diff=''.join(unified(uf.get(f,''),vf.get(f,''),f) for f in files)
    dp=EV/'harness-diffs'/f'{pid}.diff';dp.parent.mkdir(parents=True,exist_ok=True);dp.write_text(diff)
    srcdir=EV/'harness-source'/pid
    for f in files:
        for category,content in [('upstream',uf.get(f)),('v51',vf.get(f))]:
            if content is not None:q=srcdir/category/f;q.parent.mkdir(parents=True,exist_ok=True);q.write_text(content)
    spec=up[pid]['input']['prompt'];sp=srcdir/'upstream-spec.md';sp.write_text(spec)
    fp=srcdir/'v51-spec.md';fp.write_text(frozen[pid]['input']['prompt'])
    intro,desc,keywords=special.get(short,('v2 input-only guarded snapshot','Restrict blanket DUT initialization to named top-level inputs; no intended functional change.',['input','port']))
    if short in fixed:
        intro='v4 parameters'+(' + v2 input-only' if 'src/harness_library.py' in files else '')
        desc='Pin public parameter values independently of candidate defaults (matrix output width uses common formula). Values are explicit evaluation policy, not necessarily required by original prose.'
        keywords=['parameter','width','input']
    if short in special and 'src/harness_library.py' in files:desc+=' Also restrict blanket initialization to declared inputs.'
    # Prefer specific removed assertion/access lines, not entire replaced files.
    removed=[s[1:].strip() for s in diff.splitlines() if s.startswith('-') and not s.startswith('---') and s[1:].strip()]
    needles=['ERROR_THRESHOLD','shift_reg','if dut.tx_start_o.value','if dut.Out_Valid.value','if signal._type','signal.value = 0','parameters=','await RisingEdge','assert','dut.rst']
    quotes=[]
    for needle in needles:
        for s in removed:
            if needle in s and s not in quotes:quotes.append(s);break
        if len(quotes)>=2:break
    if not quotes:quotes=removed[:2]
    speclines=[(i+1,l.strip()) for i,l in enumerate(spec.splitlines()) if l.strip() and any(k.lower() in l.lower() for k in keywords)]
    specquotes=speclines[:3]
    changehistory=[]
    for f in files:
        changes=[];last=uf.get(f)
        for sn in sorted(snapshots,key=lambda s:(s['version'],s['name'])):
            val=sn['data'].get(pid,{}).get('harness',{}).get('files',{}).get(f)
            if val is None:continue
            if val!=last:
                changes.append(dict(experiment=sn['name'],version=sn['version'],first_run_observed=sn['observed'],dataset=sn['path'],before_sha256=sha((last or '').encode()),after_sha256=sha(val.encode())))
                last=val
        changehistory.append(dict(file=f,observed_transitions=changes))
    earlier=[v for v in failures.values() if v['problem']==pid and v['version']<int(re.search(r'v(\d+)',intro)[1])]
    earlier=sorted(earlier,key=lambda x:(-x['version'],x['experiment'],x['lane'],x['run']))[:3]
    # First run is evidence of availability by that date, never an edit timestamp.
    observations=[s for s in snapshots if pid in s['data'] and all(s['data'][pid]['harness']['files'].get(f)==vf.get(f) for f in files) and s['observed']!='not recovered']
    by=min((s['observed'][:10] for s in observations),default='not recovered')
    prior='Unknown at introduction; no reliable edit timestamp. '
    if earlier:prior+='Earlier initial failures: '+', '.join(f"{a['experiment']}/{a['lane']}/{a['run']}" for a in earlier)+'.'
    else:prior+='No attributable earlier failure recovered by this scan; this is not evidence of no failures.'
    if intro=='v13':
        prior='Yes, prior original-pilot failures documented in v13 REPORT.md; see per-problem initial-pass comparison and remaining failures. Exact simultaneous edit-time lane state unrecorded.'
    detail=dict(problem=pid,changed_files=files,upstream_quotes=quotes,correction=desc,introduction_label=intro,earliest_observed_changed_snapshot_date=by,exact_edit_date='not recovered',spec_quotes=[dict(line=i,text=l) for i,l in specquotes],failure_status=prior,prior_failure_records=earlier,snapshot_file_transitions=changehistory,diff=str(dp.relative_to(OUT)))
    details.append(detail)
    table_rows.append([f'[{short}](disclosure-evidence/harness-source/{pid}/upstream-spec.md)', '<br>'.join('`'+q+'`' for q in quotes),desc,'<br>'.join(f'L{i}: “{l}”' for i,l in specquotes)+'; original full spec linked. Parameter/timing additions are policy where not entailed.',intro+f'; frozen form observed by {by}; exact edit date unavailable',prior,f'[diff](disclosure-evidence/harness-diffs/{pid}.diff)'])
dump(EV/'harness-changes.json',details)

# Enumerate every explicitly requested transformer, even where files overlap.
coverage=[]
for f in sorted((FROZEN/'tools').glob('task5_harnesses/*'))+list((FROZEN/'tools').glob('task5_*contracts.py'))+[FROZEN/'tools'/n for n in ['task5_corrected_harness.py','task5_input_only_harness.py','task5_shared_parameters.py','task5_axi_contract.py']]:
    if not f.is_file():continue
    text=f.read_text();ids=sorted(set(re.findall(r'cvdp_copilot_[A-Za-z0-9_]+',text)))
    ids=sorted(set(ids)|{pid for pid in selected if "'"+pid.removeprefix('cvdp_copilot_')+"'" in text})
    coverage.append(dict(file=str(f.relative_to(PKG)),sha256=sha(f.read_bytes()),explicit_ids=ids,selected_ids=sorted(set(ids)&set(selected)),note='Harness templates without IDs are mapped by importing contract builders; see source.'))
dump(EV/'transformer-coverage.json',coverage)
(OUT/'harness-corrections.md').write_text(f'''# Frozen v51 harness corrections

**{len(changed)} of the {len(selected)} executed CVDP problems differ from the upstream downloaded dataset—more than ten.** Counts and exact IDs: [dataset-provenance.json](disclosure-evidence/dataset-provenance.json). The full frozen dataset has {len(frozen)} entries, but only the manifest's selected problems were executed; do not call all entries benchmark cases.

Compared every harness file, including runners/helpers, byte-for-byte against the local upstream v1.0.4 download. Upstream checkout commit is `5399ab3e5cf512c1147b45dc75cbca11d489c229`; **the downloaded full dataset is not a tracked blob at that commit**. Its exact SHA-256 is `{sha(UP.read_bytes())}`. Thus this is an exact downloaded-dataset comparison, not an independently authenticated Git-blob comparison. Frozen hash: `{sha((FROZEN/'protocol/dataset.jsonl').read_bytes())}`. No reference implementation is needed for the diff.

Each row links complete upstream specification, upstream/frozen changed source files, and a committed unified diff. The quoted upstream line identifies what changed; it does not automatically establish a defect. Common-parameter choices, timing contracts and candidate-informed assumptions are explicitly policy additions where the original specification is insufficient. The user states that the changes were intended to correct harnesses, not favor A or C. The v13 audit supports the concrete rationale: QAM removed a lookup of a private implementation name, and all nine saved initial candidates across A/B/C used threshold 1. The same external threshold and corrected tests were applied across lanes. The original specification did not uniquely require that threshold, so it remains a disclosed common-value assumption. This is not evidence of lane favoritism. See [v13 audit](disclosure-evidence/history/deepseek-harness-v13/REPORT.md), which also records positive/negative controls and remaining failures in each lane. No claim of a formal equivalence proof follows from the corrective intent.

**Provenance limitation:** recovered version labels and first-observed snapshot dates are not exact edit timestamps. Some early snapshots/logs were removed during disk cleanup, and many edits were bulk-committed later. Do not manufacture a yes/no claim about which lane was failing at the exact introduction time. The table records documented prior failures and marks unrecovered timing as unknown. Per-file historical hashes/transitions and failure-source paths: [harness-changes.json](disclosure-evidence/harness-changes.json), [historical-first-failures.json](disclosure-evidence/historical-first-failures.json).

'''+table(['Problem','Upstream line(s)','Correction / policy','Specification evidence','Version and date evidence','Failing candidate at introduction?','Diff'],table_rows)+'''

## Transformer coverage

All requested contract/parameter/input-only/corrected-harness scripts and every file under `task5_harnesses/` were inventoried in [transformer-coverage.json](disclosure-evidence/transformer-coverage.json). The table is based on actual frozen bytes, not just script names. Runtime-only evaluator rewrites are separate in [evaluator-corrections.md](evaluator-corrections.md). Existing v51 outcomes/candidates/harness files are unchanged.
''')

print(json.dumps(dict(changed=len(changed),history_experiments=len(histrows),prompt_document_snapshots=sum(len(h['documents']) for h in histrows),evaluator_snapshots=len(evaluator_snapshots),failure_records=len(failures))))

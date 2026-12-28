#!/usr/bin/env python3
"""Verify committed disclosure artifacts without running a model or simulator."""
import csv, hashlib, json, re, shutil, subprocess, tempfile
from pathlib import Path

root=Path(__file__).resolve().parents[1];out=root/'runs/2026-09';e=out/'disclosure-evidence'
manifest=root/'TASK7B_SHA256SUMS.json'
if manifest.exists():
    for name,digest in json.loads(manifest.read_text()).items():
        assert hashlib.sha256((root/name).read_bytes()).hexdigest()==digest,name
changes=json.loads((e/'harness-changes.json').read_text())
provenance=json.loads((e/'dataset-provenance.json').read_text())
assert sorted(c['problem'] for c in changes)==sorted(provenance['changed_problem_ids'])
verified=0
for c in changes:
    pid=c['problem'];source=e/'harness-source'/pid
    with tempfile.TemporaryDirectory(prefix='task7b-verify-') as td:
        for f in (source/'upstream').rglob('*'):
            if f.is_file():
                q=Path(td)/f.relative_to(source/'upstream');q.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(f,q)
        subprocess.run(['git','apply','--check',str(out/c['diff'])],cwd=td,check=True,capture_output=True)
        subprocess.run(['git','apply',str(out/c['diff'])],cwd=td,check=True,capture_output=True)
        for f in (source/'v51').rglob('*'):
            if f.is_file():assert f.read_bytes()==(Path(td)/f.relative_to(source/'v51')).read_bytes(),f
        verified+=1
    spec=(source/'upstream-spec.md').read_text().splitlines()
    for q in c['spec_quotes']:assert spec[q['line']-1].strip()==q['text']
for h in json.loads((e/'history-inventory.json').read_text()):
    for d in h['documents']+h.get('runtime_prompt_sources',[]):
        assert hashlib.sha256((out/d['blob']).read_bytes()).hexdigest()==d['sha256']
for name in ['harness-corrections.md','prompt-history.md','evaluator-corrections.md','pragma-count-report.md']:
    p=out/name
    for link in re.findall(r'\]\(([^)]+)\)',p.read_text()):
        if not link.startswith(('http:','https:','/')):assert (p.parent/link.split('#')[0]).exists(),(name,link)
hits=list(csv.DictReader((e/'pragma-hits.csv').open()));files=list(csv.DictReader((e/'pragma-files.csv').open()));summary=json.loads((e/'pragma-summary.json').read_text())
assert len(hits)==summary['physical_occurrences']
assert len(files)==summary['files']
assert not any(h['root']=='cvdp-v51' for h in hits)
for name,n in summary['counts'].items():assert sum(h['pragma']==name for h in hits)==n
subprocess.run(['python3',str(root/'reviewer-packages/v51-paper-reviewer-2026-09-17/verify_package.py')],check=True)
print(f'PASS: {verified} reversible harness diffs; exact spec quotes; prompt content hashes; disclosure links; pragma counts; frozen reviewer package unchanged.')

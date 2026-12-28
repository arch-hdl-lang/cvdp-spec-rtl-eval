#!/usr/bin/env python3
"""Read-only ARCH suppression audit. Explicit roots; no compiler or model calls.

python3 scripts/task7b_pragma_audit.py --roots roots.json --out output-dir
roots.json is a list of {label,path}; scan physical files, not Git history.
Strips comments/strings before counting executable pragma statements. Inventory
includes zero-hit source files. Snapshot/replay copies are separate populations.
"""
import argparse, collections, csv, hashlib, json, os, re
from pathlib import Path

NAMES = ['cdc_safe','rdc_safe','comb_loops_allowed','allow_dead_skid_feedback']
IGNORE = {'.git','.home','.codex','node_modules','target','sim_build','stack','skill','learn-home','learning-snapshots','__pycache__','internal-logs','preflight','mcp-preflight','mcp-preflight-fixed'}

def code_only(text):
    return re.sub(r'//[^\n]*|/\*[\s\S]*?\*/|"(?:\\.|[^"\\])*"',lambda m: '\n'*m.group().count('\n') if '\n' in m.group() else ' '*len(m.group()),text)

def classify(relative):
    parts=relative.parts
    lane=next(({'arch-full':'A','arch-noretrieval':'C','sv-symmetrized':'B','direct-verilog':'B','arch':'ARCH-original'}[x] for x in parts if x in ['arch-full','arch-noretrieval','sv-symmetrized','direct-verilog','arch']), 'unclassified')
    run=next((x for x in parts if re.fullmatch(r'run\d+',x)), 'original-or-unspecified')
    experiment=next((x for x in parts if re.search(r'(?:-v\d+|codex-gpt|deepseek|gpt5-|diagnostic|replay)',x)), 'original')
    population='evaluated-or-archived-source'
    if any(x in parts for x in ['artifact-turns','candidates','replay','workers']) or any('diagnostic' in x or '.aborted-' in x for x in parts):population='snapshot-replay-or-diagnostic'
    return lane,run,experiment,population

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--roots',type=Path,required=True);ap.add_argument('--out',type=Path,required=True);a=ap.parse_args()
    roots=json.loads(a.roots.read_text());a.out.mkdir(parents=True,exist_ok=True)
    inventory=[];hits=[];groups=collections.defaultdict(lambda:collections.Counter())
    for item in roots:
        root=Path(item['path'])
        if not root.exists():raise SystemExit(f'Missing audit root: {root}')
        for directory,dirs,files in os.walk(root,followlinks=False):
            dirs[:]=[d for d in dirs if d not in IGNORE and not (Path(directory)/d).is_symlink()]
            for name in files:
                if not name.endswith('.arch'):continue
                p=Path(directory)/name
                if p.is_symlink():continue
                rel=p.relative_to(root);lane,run,experiment,population=classify(rel)
                if not any(x.startswith('cvdp_copilot_') or re.match(r'Prob\d+',x) for x in rel.parts):continue
                raw=p.read_bytes();text=raw.decode(errors='replace');clean=code_only(text)
                matches=list(re.finditer(r'\bpragma\s+('+'|'.join(NAMES)+r')\s*;',clean))
                row=dict(root=item['label'],experiment=experiment,lane=lane,run=run,population=population,path=str(p),relative=str(rel),sha256=hashlib.sha256(raw).hexdigest(),occurrences=len(matches))
                inventory.append(row);g=groups[item['label'],experiment,lane,run,population];g['files']+=1;g['files_with_pragmas']+=bool(matches)
                for m in matches:
                    n=m.group(1);line=clean[:m.start()].count('\n')+1;g[n]+=1
                    hits.append(dict(row,pragma=n,line=line,source_line=text.splitlines()[line-1].strip()))
    def save(name,rows,fields):
        with (a.out/name).open('w') as f:
            w=csv.DictWriter(f,fieldnames=fields);w.writeheader();w.writerows(rows)
    save('pragma-files.csv',inventory,list(inventory[0]))
    save('pragma-hits.csv',hits,list(inventory[0])+['pragma','line','source_line'])
    rows=[dict(zip(['root','experiment','lane','run','population'],k),files=v['files'],files_with_pragmas=v['files_with_pragmas'],**{n:v[n] for n in NAMES}) for k,v in sorted(groups.items())]
    save('pragma-counts.csv',rows,list(rows[0]))
    (a.out/'pragma-summary.json').write_text(json.dumps(dict(roots=roots,files=len(inventory),physical_occurrences=len(hits),unique_hit_contents=len({h['sha256'] for h in hits}),counts={n:sum(h['pragma']==n for h in hits) for n in NAMES}),indent=2)+'\n')
    print(json.dumps(dict(files=len(inventory),occurrences=len(hits),groups=len(rows))))

if __name__=='__main__':main()

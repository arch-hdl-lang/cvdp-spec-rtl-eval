from pathlib import Path
import subprocess,sys,json,datetime,fcntl,hashlib,shutil,os
BASE=Path('/Users/shuqingzhao/github/cvdp-v51-codex/runs/2026-09/gpt5-mini-cumulative-v51')
lane=sys.argv[1]
assert lane in ['arch-full','arch-noretrieval']
lock=(BASE/f'batch-{lane}.lock').open('a');fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
for name,h in json.loads((BASE/'input-pins.json').read_text()).items():
 assert hashlib.sha256((BASE/name).read_bytes()).hexdigest()==h,name
config=json.loads((BASE/'experiment.json').read_text())
p=BASE/f'batch-{lane}-status.json';status=json.loads(p.read_text());assert status['state']=='blocked'
stamp=datetime.datetime.now().strftime('%Y%m%dT%H%M%S')
diag=BASE/'diagnostics'/f'billing-resume-{stamp}-{lane}';diag.mkdir(parents=True)
(diag/'previous-status.json').write_text(json.dumps(status,indent=2))
shutil.copy2(__file__,diag/'resume.py')
status.update(state='running',supervisor_pid=os.getpid())
def save():
 status['updated']=datetime.datetime.now().astimezone().isoformat()
 t=p.with_suffix('.tmp');t.write_text(json.dumps(status,indent=2)+'\n');t.replace(p)
def snapshot(n,phase):
 if lane!='arch-full':return
 src=BASE/'runs/arch-full/run1/learn-home/.arch/learn'
 dst=BASE/'learning-snapshots'/f'run{n}-{phase}'
 assert not dst.exists(),dst
 shutil.copytree(src,dst,ignore=shutil.ignore_patterns('.router.lock'))
 hashes={str(q.relative_to(dst)):hashlib.sha256(q.read_bytes()).hexdigest() for q in dst.rglob('*') if q.is_file()}
 (dst.parent/f'run{n}-{phase}.json').write_text(json.dumps(hashes,indent=2)+'\n')
 if phase=='before' and n>1:assert hashes==json.loads((dst.parent/f'run{n-1}-after.json').read_text())
for n in range(1,4):
 old=status['jobs'].get(str(n),{})
 if old.get('state')=='complete':continue
 resume=bool(old)
 if lane=='arch-full' and resume:
  # The original supervisor snapshots even a blocked repetition. Preserve that
  # interrupted snapshot separately; the canonical after snapshot is completion.
  for suffix in ['', '.json']:
   q=BASE/'learning-snapshots'/f'run{n}-after{suffix}'
   if q.exists():shutil.move(str(q),str(diag/q.name))
 if not resume:snapshot(n,'before')
 args=[sys.executable,str(BASE/'launch.py'),'--lane',lane,'--run',str(n),'--jobs','1','--problems',*[x['id'] for x in config['problems']]]
 if resume:args.append('--resume')
 with (BASE/f'{lane}-run{n}.log').open('a') as log:
  child=subprocess.Popen(args,stdout=log,stderr=subprocess.STDOUT)
  status['jobs'][str(n)]={'state':'running','pid':child.pid,'resumed_after_billing':resume};save();rc=child.wait()
 status['jobs'][str(n)].update(state='complete' if rc==0 else 'blocked',exit_code=rc)
 if rc:
  status['state']='blocked';save();raise SystemExit(rc)
 snapshot(n,'after');save()
status['state']='complete';save()

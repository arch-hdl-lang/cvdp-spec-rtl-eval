from pathlib import Path
import subprocess,sys,json,datetime,fcntl,hashlib,shutil,os
BASE=Path(__file__).resolve().parent
lane=sys.argv[1]
assert lane in ["arch-full","sv-symmetrized","arch-noretrieval"]
lock=(BASE/f"batch-{lane}.lock").open("a")
fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
for name,h in json.loads((BASE/"input-pins.json").read_text()).items():
 assert hashlib.sha256((BASE/name).read_bytes()).hexdigest()==h,name
config=json.loads((BASE/"experiment.json").read_text())
status={"state":"running","lane":lane,"jobs":{},"planned":150,"supervisor_pid":os.getpid()}
def save():
 status["updated"]=datetime.datetime.now().astimezone().isoformat()
 p=BASE/f"batch-{lane}-status.tmp"
 p.write_text(json.dumps(status,indent=2)+"\n")
 p.replace(BASE/f"batch-{lane}-status.json")
def snapshot(n, phase):
 if lane != 'arch-full': return
 src=BASE/'runs/arch-full/run1/learn-home/.arch/learn'
 dst=BASE/'learning-snapshots'/f'run{n}-{phase}'
 if dst.exists(): raise RuntimeError(f'Snapshot already exists: {dst}')
 if src.exists(): shutil.copytree(src,dst,ignore=shutil.ignore_patterns('.router.lock'))
 else: dst.mkdir(parents=True)
 hashes={str(p.relative_to(dst)):hashlib.sha256(p.read_bytes()).hexdigest() for p in dst.rglob('*') if p.is_file()}
 (dst.parent/f'run{n}-{phase}.json').write_text(json.dumps(hashes,indent=2)+'\n')
 if phase=='before' and n>1:
  prior=json.loads((dst.parent/f'run{n-1}-after.json').read_text())
  assert hashes==prior, 'Learning-store contents changed between repetitions'

for n in range(1,4):
 snapshot(n,"before")
 status["jobs"][str(n)]={"state":"running"};save()
 with (BASE/f"{lane}-run{n}.log").open("a") as log:
  p=subprocess.Popen([sys.executable,str(BASE/"launch.py"),"--lane",lane,"--run",str(n),"--jobs","1","--problems",*[x["id"] for x in config["problems"]]],stdout=log,stderr=subprocess.STDOUT)
  status["jobs"][str(n)]["pid"]=p.pid;save();rc=p.wait()
 snapshot(n,"after")
 status["jobs"][str(n)].update(state="complete" if rc==0 else "blocked",exit_code=rc);save()
 if rc:
  status["state"]="blocked";save();raise SystemExit(rc)
status["state"]="complete";save()

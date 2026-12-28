"""Bound local simulators and clean processes in an exclusively owned worker.

Operational protection, not a security sandbox. No API environment is logged.
"""
from pathlib import Path
import json
import os
import resource
import shutil
import signal
import subprocess
import sys
import time

SIM_TIMEOUT_S = 60
COMPILE_TIMEOUT_S = 120
WAVE_LIMIT_BYTES = 64 * 1024 * 1024


def stop_group(pgid):
    for sig in (signal.SIGTERM, signal.SIGKILL):
        try:
            os.killpg(pgid, sig)
        except ProcessLookupError:
            return
        except PermissionError:
            # Some macOS execution environments reject group signalling.
            # Signal only the verified members of our newly created group.
            rows = subprocess.check_output(['ps', '-axo', 'pid=,pgid='], text=True)
            for row in rows.splitlines():
                pid, group = map(int, row.split())
                if group == pgid:
                    try: os.kill(pid, sig)
                    except ProcessLookupError: pass
        if sig == signal.SIGTERM:
            time.sleep(0.2)


def run_bounded(argv, timeout, audit, env=None):
    def limits():
        resource.setrlimit(resource.RLIMIT_FSIZE, (WAVE_LIMIT_BYTES, WAVE_LIMIT_BYTES))
    proc = subprocess.Popen(argv, env=env, start_new_session=True, preexec_fn=limits)
    timed_out = False
    try:
        try:
            code = proc.wait(timeout=timeout)
        except subprocess.TimeoutExpired:
            timed_out = True
            code = 124
            print(f'TASK5: local simulator timed out after {timeout}s', file=sys.stderr)
    finally:
        # Also reap children when the direct command returns normally.
        stop_group(proc.pid)
        proc.wait()
        with Path(audit).open('a') as f:
            f.write(json.dumps({'tool': Path(argv[0]).name, 'pid': proc.pid,
                                'timeout_s': timeout, 'timed_out': timed_out,
                                'returncode': proc.returncode}) + '\n')
    return code


def install(env, sandbox, audit):
    bindir = sandbox / '.sim-bin'
    bindir.mkdir(exist_ok=True)
    for tool in ('vvp', 'iverilog', 'verilator'):
        real = shutil.which(tool, path=env['PATH'])
        if not real:
            continue
        wrapper = bindir / tool
        wrapper.write_text('#!' + sys.executable + '\n'
            + 'import sys\nsys.path.insert(0, ' + repr(str(Path(__file__).parent)) + ')\n'
            + 'from task5_sim_guard import main\n'
            + 'raise SystemExit(main(' + repr(real) + ', ' + repr(str(audit)) + '))\n')
        wrapper.chmod(0o755)
    env['PATH'] = str(bindir) + os.pathsep + env['PATH']
    env['VVP_DUMPER'] = 'none'
    return env


def main(real, audit):
    env = dict(os.environ)
    args = sys.argv[1:]
    if Path(real).name == 'vvp':
        # Last dumper option wins; suppress even an explicit -fst/-vcd.
        env['VVP_DUMPER'] = 'none'
        args = [a for a in args if a not in ('-fst', '-fst-space', '-fst-speed', '-vcd', '-lxt', '-lxt2', '-lx2')]
        args.append('-none')
    timeout = SIM_TIMEOUT_S if Path(real).name == 'vvp' else COMPILE_TIMEOUT_S
    return run_bounded([real, *args], timeout, audit, env)


def cleanup_worker(sandbox, audit):
    """Catch detached grandchildren, including commands using absolute paths.

    Only processes whose cwd lies inside this dedicated worker qualify.
    Caller must invoke before removing/reusing the worker directory.
    """
    sandbox = sandbox.resolve()
    own = os.getpid()
    # One process inventory avoids one lsof invocation per system process.
    result = subprocess.run(['lsof', '-d', 'cwd', '-Fpn'], capture_output=True, text=True)
    victims = []
    pid = None
    for line in result.stdout.splitlines():
        if line.startswith('p'):
            pid = int(line[1:])
        elif line.startswith('n') and pid is not None and pid != own:
            if Path(line[1:]).resolve().is_relative_to(sandbox):
                victims.append(pid)
    for pid in victims:
        try: os.kill(pid, signal.SIGTERM)
        except ProcessLookupError: pass
    if victims:
        time.sleep(0.2)
    for pid in victims:
        # Recheck cwd immediately before escalation to avoid a reused PID.
        r = subprocess.run(['lsof', '-a', '-p', str(pid), '-d', 'cwd', '-Fn'], capture_output=True, text=True)
        if any(line.startswith('n') and Path(line[1:]).resolve().is_relative_to(sandbox)
               for line in r.stdout.splitlines()):
            try: os.kill(pid, signal.SIGKILL)
            except ProcessLookupError: pass
    with Path(audit).open('a') as f:
        f.write(json.dumps({'event': 'worker_cleanup', 'pids': victims}) + '\n')

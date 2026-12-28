"""Bounded pre-evaluator validation; no harness, seeds, or reference solution."""
import hashlib, os, subprocess, tempfile, time, re
from pathlib import Path

def check_artifact(config, cwd):
    cwd = Path(cwd).resolve()
    path = cwd / config['filename']
    start = time.monotonic()
    if not path.exists():
        return {'status': 'missing', 'feedback': f"Required file ./{config['filename']} is missing. Save the complete implementation to that file.", 'wall_s': 0.0}
    if not path.resolve().is_relative_to(cwd):
        raise RuntimeError('Candidate resolves outside the worker directory')
    data = path.read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    if not data.strip():
        return {'status': 'empty', 'sha256': digest, 'feedback': f"Required file ./{config['filename']} is empty. Save the complete implementation.", 'wall_s': 0.0}
    env = dict(os.environ, ARCH_NO_LEARN='1')
    with tempfile.TemporaryDirectory(prefix='artifact-check-') as temp:
        if config['language'] == 'arch':
            commands = [[config['compiler'], 'check', str(path)],
                        [config['compiler'], 'build', '-o', str(Path(temp)/'candidate.sv'), str(path)]]
        else:
            commands = [[config['compiler'], '-g2012', '-gno-assertions', '-s', config['top'], '-o', str(Path(temp)/'candidate.vvp'), str(path)]]
        for command in commands:
            # Timeout/tool absence is an infrastructure error, not model feedback.
            remaining = config['timeout_s'] - (time.monotonic()-start)
            if remaining <= 0:
                raise RuntimeError('Local artifact compilation exceeded its time budget')
            try:
                result = subprocess.run(command, cwd=cwd, env=env, capture_output=True, text=True, timeout=remaining)
            except (OSError, subprocess.TimeoutExpired) as exc:
                raise RuntimeError(f'Local artifact compiler unavailable or timed out: {type(exc).__name__}') from exc
            if result.returncode:
                return {'status': 'compile_fail', 'sha256': digest, 'command': command,
                        'feedback': 'The saved candidate failed local compilation. Correct the file using these compiler diagnostics:\n'+result.stdout+result.stderr,
                        'wall_s': time.monotonic()-start}
        if config['language'] == 'arch':
            sv = (Path(temp)/'candidate.sv').read_text()
            if not re.search(r'\bmodule\s+' + re.escape(config['top']) + r'\b', sv):
                return {'status': 'compile_fail', 'sha256': digest,
                        'feedback': f"Required top-level module {config['top']} is absent from the generated SV. Preserve the specified top-level name.",
                        'wall_s': time.monotonic()-start}
    # Detect changes during validation instead of claiming a different file passed.
    if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
        raise RuntimeError('Candidate changed during final compilation check')
    return {'status': 'pass', 'sha256': digest, 'wall_s': time.monotonic()-start}

def completion_prompt(result, number, maximum):
    return (f"Local artifact completion {number}/{maximum}. This is a file/compiler check, not benchmark evaluator feedback.\n"
            +result['feedback']+"\nOverwrite the required file with the complete corrected implementation. Preserve the specification and previously confirmed requirements. Do not access any evaluator or reference implementation.")

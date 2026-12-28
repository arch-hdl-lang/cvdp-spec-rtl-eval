#!/usr/bin/env python3
"""Isolate performance-counter assertion sampling from clock updates."""
import ast
import hashlib
import json
from pathlib import Path

EXPECTED_SOURCE = 'a1563a12a3cbfa9e5176c1f4ffb60bbfcec242b75211b7cc32e14e2353131e00'
PID = 'cvdp_copilot_perf_counters_0001'
TARGET = 'src/test_perf_counters.py'
PROTOCOL = 'task5-perf-timing-v7'

def fix_sampling(source):
    lines = source.splitlines(keepends=True)
    result = []
    deferred = None
    for line in lines:
        if line.rstrip() == '    dut.sw_req_i.value = 0  # Deassert software request':
            # Only the overflow read has this trailing whitespace in v6.
            if line.endswith('        \n'):
                deferred = line.rstrip() + '\n'
                continue
        if line.lstrip().startswith('assert '):
            result.append("    await Timer(1, units='ns')  # Sample settled outputs, before the next clock edge.\n")
        result.append(line)
        if deferred and line.lstrip().startswith('assert '):
            result.append(deferred)
            deferred = None
    changed = ''.join(result)
    old_asserts = [ast.dump(n) for n in ast.walk(ast.parse(source)) if isinstance(n, ast.Assert)]
    new_asserts = [ast.dump(n) for n in ast.walk(ast.parse(changed)) if isinstance(n, ast.Assert)]
    if old_asserts != new_asserts or len(old_asserts) != 4 or deferred:
        raise ValueError('Unexpected assertion structure')
    if changed.count('Sample settled outputs') != 4:
        raise ValueError('Expected four sampling points')
    return changed

def build(source, output):
    raw = source.read_bytes()
    assert hashlib.sha256(raw).hexdigest() == EXPECTED_SOURCE
    assert not output.exists()
    entries = [json.loads(l) for l in raw.splitlines()]
    entry = next(e for e in entries if e['id'] == PID)
    old = entry['harness']['files'][TARGET]
    new = fix_sampling(old)
    entry['harness']['files'][TARGET] = new
    data = ''.join(json.dumps(e)+'\n' for e in entries).encode()
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_bytes(data)
    manifest = dict(protocol=PROTOCOL, source_sha256=EXPECTED_SOURCE,
        output_sha256=hashlib.sha256(data).hexdigest(), problem=PID, changed_file=TARGET,
        change='Sample each assertion 1 ns after its existing observation time; keep overflow read request high until sampled. Clock period is 10 ns.',
        assertion_predicates_changed=False, specs_changed=False, parameters_changed=False,
        historical_scores_modified=False)
    output.with_suffix('.manifest.json').write_text(json.dumps(manifest, indent=2)+'\n')
    return manifest

if __name__ == '__main__':
    import argparse
    p = argparse.ArgumentParser(); p.add_argument('--input', type=Path, required=True); p.add_argument('--output', type=Path, required=True)
    a = p.parse_args(); print(json.dumps(build(a.input, a.output), indent=2))

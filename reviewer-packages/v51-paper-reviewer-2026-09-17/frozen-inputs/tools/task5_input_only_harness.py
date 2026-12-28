#!/usr/bin/env python3
"""Create a separate v2 overlay from corrected-v1; preserve historical scores."""
import argparse
import ast
import copy
import hashlib
import json
from pathlib import Path

PID = 'cvdp_copilot_restoring_division_0001'
FILE = 'src/harness_library.py'
EXPECTED = 'd27787bf86d4baf419389ff44e52007803a7285a60326027951757379a608fe3'
INPUTS = ('clk', 'rst', 'start', 'dividend', 'divisor')


def correct_entry(entry):
    if entry['id'] != PID:
        return entry
    out = copy.deepcopy(entry)
    text = entry['harness']['files'][FILE]
    if hashlib.sha256(text.encode()).hexdigest() != EXPECTED:
        raise ValueError('Unreviewed restoring-division harness')
    node, = [n for n in ast.parse(text).body
             if isinstance(n, ast.AsyncFunctionDef) and n.name == 'dut_init']
    lines = text.splitlines(keepends=True)
    replacement = ('async def dut_init(dut):\n'
                   '    # Initialize only public input ports, never internal nets.\n'
                   f'    for name in {INPUTS!r}:\n'
                   '        getattr(dut, name).value = 0\n')
    out['harness']['files'][FILE] = ''.join(lines[:node.lineno-1]) + replacement + ''.join(lines[node.end_lineno:])
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--input', type=Path, required=True)
    ap.add_argument('--output', type=Path, required=True)
    a = ap.parse_args()
    if a.output.exists() or a.output.resolve() == a.input.resolve():
        raise SystemExit('Output must be a new, separate file')
    data = a.input.read_bytes()
    entries = [json.loads(line) for line in data.splitlines() if line.strip()]
    if sum(e['id'] == PID for e in entries) != 1:
        raise ValueError('Expected exactly one restoring-division entry')
    corrected = ''.join(json.dumps(correct_entry(e))+'\n' for e in entries).encode()
    a.output.parent.mkdir(parents=True, exist_ok=True)
    a.output.write_bytes(corrected)
    manifest = {'protocol': 'task5-input-only-v2', 'source': str(a.input.resolve()),
                'source_sha256': hashlib.sha256(data).hexdigest(),
                'output_sha256': hashlib.sha256(corrected).hexdigest(),
                'entry_count': len(entries), 'changed_problems': [PID],
                'guard_environment': {'CVDP_INPUT_WRITE_GUARD': '1'},
                'archived_scores_modified': False}
    a.output.with_suffix('.manifest.json').write_text(json.dumps(manifest, indent=2)+'\n')
    print(json.dumps(manifest, indent=2))

if __name__ == '__main__':
    main()

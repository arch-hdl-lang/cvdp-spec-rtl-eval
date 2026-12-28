#!/usr/bin/env python3
"""Correct Hebbian assertion messages without changing predicates or stimulus."""
import argparse
import ast
import hashlib
import json
import re
from pathlib import Path

EXPECTED_SOURCE = 'af81709ef5f2fb9786ab50db8c6bc053b66e368056cb17d707737e969516decc'
PROTOCOL = 'task5-hebbian-diagnostics-v5'
PID = 'cvdp_copilot_hebbian_rule_0017'
TARGET = 'src/test_hebb_gates.py'
PATTERN = re.compile(r'(assert dut\.(w1|w2|bias)\.value\.to_signed\(\) == (-?\d+), f"Expected \2=)(-?\d+)(, but got)')


def without_messages(text):
    tree = ast.parse(text)
    for node in ast.walk(tree):
        if isinstance(node, ast.Assert):
            node.msg = None
    return ast.dump(tree, include_attributes=False)


def correct_messages(text):
    def replace(m):
        return m.group(1) + m.group(3) + m.group(5)
    changed, count = PATTERN.subn(replace, text)
    if count != 12:
        raise ValueError(f'Unreviewed assertion shape/count: {count}')
    if without_messages(changed) != without_messages(text):
        raise ValueError('Unexpected behavioral change')
    return changed


def build(source, output):
    raw = source.read_bytes()
    if hashlib.sha256(raw).hexdigest() != EXPECTED_SOURCE:
        raise ValueError('Unreviewed source dataset')
    if output.exists() or output.with_suffix('.manifest.json').exists():
        raise ValueError('Output must be new and separate')
    entries = [json.loads(line) for line in raw.splitlines()]
    matching = [entry for entry in entries if entry['id'] == PID]
    if len(matching) != 1:
        raise ValueError('Expected one Hebbian entry')
    entry = matching[0]
    old = entry['harness']['files'][TARGET]
    new = correct_messages(old)
    entry['harness']['files'][TARGET] = new
    result = ''.join(json.dumps(e) + '\n' for e in entries).encode()
    manifest = {'protocol': PROTOCOL, 'source_sha256': EXPECTED_SOURCE,
                'output_sha256': hashlib.sha256(result).hexdigest(),
                'changed_file': TARGET, 'problem': PID, 'corrected_messages': 12,
                'old_file_sha256': hashlib.sha256(old.encode()).hexdigest(),
                'new_file_sha256': hashlib.sha256(new.encode()).hexdigest(),
                'predicates_stimulus_and_specs_changed': False,
                'historical_scores_modified': False,
                'guard_environment': {'CVDP_INPUT_WRITE_GUARD': '1'}}
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_bytes(result)
    output.with_suffix('.manifest.json').write_text(json.dumps(manifest, indent=2)+'\n')
    return manifest

if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--input', type=Path, required=True)
    p.add_argument('--output', type=Path, required=True)
    args = p.parse_args()
    print(json.dumps(build(args.input, args.output), indent=2))

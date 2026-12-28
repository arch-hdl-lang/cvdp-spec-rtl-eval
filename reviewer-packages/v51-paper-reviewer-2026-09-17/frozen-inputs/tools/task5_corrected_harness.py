#!/usr/bin/env python3
"""Build an explicit, separate TASK5 corrected-harness dataset; never edit input.

This is a changed evaluation protocol, not a way to revise archived scores.
The packet change fixes numeric truthiness under the pinned OSVB runtime.
The stopwatch test is replaced by a public-interface contract test.
Pass the output as CVDP_JSONL only for a fresh, separately reported run.
"""
import argparse
import copy
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent
PACKET = 'cvdp_copilot_packet_controller_0001'
STOPWATCH = 'cvdp_copilot_digital_stopwatch_0001'
# Hash guards pin the exact source tests this correction was reviewed against.
EXPECTED = {'cvdp_copilot_packet_controller_0001': ('src/test_packet_controller.py', '606ec5060089995b0d59623501206bbbec7be06e1ea417c474adc91889685ac4'), 'cvdp_copilot_digital_stopwatch_0001': ('src/test_dig_stopwatch.py', '7e3d8e17ceee47752e7718c05fd7f6e01b8fc1f9c1fe76f79877f2a4832f597a')}


def digest(data):
    return hashlib.sha256(data).hexdigest()


def correct_entry(entry):
    if entry['id'] not in EXPECTED:
        return entry
    corrected = copy.deepcopy(entry)
    path, expected = EXPECTED[entry['id']]
    original = entry['harness']['files'][path]
    if digest(original.encode()) != expected:
        raise ValueError('Unreviewed reference harness: ' + entry['id'])
    if entry['id'] == PACKET:
        replacement = original.replace('if dut.tx_start_o.value:', 'if int(dut.tx_start_o.value) != 0:')
        assert replacement != original
    else:
        replacement = (ROOT / 'task5_harnesses/stopwatch_public_contract.py').read_text()
    corrected['harness']['files'][path] = replacement
    return corrected


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--input', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    if args.input.resolve() == args.output.resolve() or args.output.exists():
        raise SystemExit('Output must be a new file, distinct from the source dataset')
    source = args.input.read_bytes()
    entries = [json.loads(line) for line in source.splitlines() if line.strip()]
    for pid in EXPECTED:
        if sum(e['id'] == pid for e in entries) != 1:
            raise SystemExit('Expected exactly one entry: ' + pid)
    corrected = [correct_entry(e) for e in entries]
    data = ''.join(json.dumps(e) + '\n' for e in corrected).encode()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_bytes(data)
    metadata = {'protocol': 'task5-corrected-harness-v1', 'source': str(args.input.resolve()),
                'source_sha256': digest(source), 'output_sha256': digest(data),
                'changed_problems': list(EXPECTED), 'entry_count': len(entries),
                'corrector_sha256': digest(Path(__file__).read_bytes()),
                'stopwatch_contract_sha256': digest((ROOT / 'task5_harnesses/stopwatch_public_contract.py').read_bytes()),
                'archived_scores_modified': False}
    args.output.with_suffix('.manifest.json').write_text(json.dumps(metadata, indent=2) + '\n')
    print(json.dumps(metadata, indent=2))

if __name__ == '__main__':
    main()

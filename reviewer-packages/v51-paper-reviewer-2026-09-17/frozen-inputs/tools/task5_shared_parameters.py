#!/usr/bin/env python3
"""Freeze lane-independent public parameter values in a separate v4 dataset."""
import argparse
import ast
import hashlib
import json
from pathlib import Path

EXPECTED_SOURCE = '1c7ab445c2d2b033174129e973b8f07b61070693d170aed01b006d8825d70de4'
PROTOCOL = 'task5-shared-parameters-v4'
PREFIX = 'cvdp_copilot_'
# Only public design parameters. Candidate-created implementation constants are
# not an interface contract (e.g. dice DICE_MAX or QAM OUT_COUNT).
FIXED = {
    '16qam_mapper_0001': {'IN_WIDTH': 4, 'OUT_WIDTH': 3},
    '16qam_mapper_0006': {'IN_WIDTH': 3, 'OUT_WIDTH': 4},
    'binary_to_one_hot_decoder_0001': {'BINARY_WIDTH': 5, 'OUTPUT_WIDTH': 32},
    'comparator_0001': {'WIDTH': 5},
    'decode_firstbit_0001': {'InWidth_g': 32, 'InReg_g': 1, 'OutReg_g': 1, 'PlRegs_g': 1},
    'palindrome_3b_0002': {'N': 3},
    'perf_counters_0001': {'CNT_W': 8},
    'sequencial_binary_to_one_hot_decoder_0001': {'BINARY_WIDTH': 5, 'OUTPUT_WIDTH': 32},
}
# These runners already supply every public parameter through explicit sweeps
# or the evaluator's per-seed deterministic Python random stream.
EXISTING = {
    'car_parking_management_0001': ['TOTAL_SPACES'],
    'cascaded_adder_0001': ['IN_DATA_NS', 'IN_DATA_WIDTH'],
    'clock_jitter_detection_module_0003': ['JITTER_THRESHOLD'],
    'data_bus_controller_0001': ['AFINITY'],
    'digital_stopwatch_0001': ['CLK_FREQ'],
    'nbit_swizzling_0001': ['DATA_WIDTH'],
    'prbs_gen_0003': ['CHECK_MODE', 'POLY_LENGTH', 'POLY_TAP', 'WIDTH'],
    'restoring_division_0001': ['WIDTH'],
    'sync_lifo_0001': ['DATA_WIDTH', 'ADDR_WIDTH'],
}
MATRIX = 'matrix_multiplier_0001'


def policy_text(short):
    if short in FIXED:
        values = ', '.join(f'{k}={v}' for k, v in FIXED[short].items())
        return ('Shared evaluation parameter contract: the evaluator explicitly sets '
                + values + ' identically for every lane. Preserve these public parameters. '
                'Other public parameters retain the common evaluation sweep; candidate defaults do not select these values.')
    if short == MATRIX:
        return ('Shared evaluation parameter contract: matrix dimensions and INPUT_DATA_WIDTH use the common evaluation sweep. '
                'The evaluator sets OUTPUT_DATA_WIDTH = 2*INPUT_DATA_WIDTH + ceil(log2(COL_A)) for every lane. '
                'Preserve these public parameters; candidate defaults do not select the evaluated output width.')
    return ''


def patch_runner(text, short):
    """Insert explicit build parameters without reformatting unrelated code."""
    tree = ast.parse(text)
    calls = [n for n in ast.walk(tree) if isinstance(n, ast.Call)
             and isinstance(n.func, ast.Attribute) and n.func.attr == 'build']
    if len(calls) != 1:
        raise ValueError(f'{short}: expected exactly one runner build, found {len(calls)}')
    call = calls[0]
    if any(k.arg is None for k in call.keywords):
        raise ValueError('Unreviewed **kwargs in runner build')
    param = next((k.value for k in call.keywords if k.arg == 'parameters'), None)
    if short == MATRIX:
        if param is None:
            raise ValueError('Matrix runner must supply dimensions')
        prior = ast.get_source_segment(text, param)
        # Existing matrix runner binds COL_A and INPUT_DATA_WIDTH as arguments.
        expr = '{**(' + prior + '), "OUTPUT_DATA_WIDTH": 2 * INPUT_DATA_WIDTH + (COL_A - 1).bit_length()}'
    else:
        fixed = repr(FIXED[short])
        expr = fixed if param is None else '{**(' + ast.get_source_segment(text, param) + '), **' + fixed + '}'
    # AST column offsets are UTF-8 byte offsets, not Unicode character offsets.
    lines = text.encode().splitlines(keepends=True)
    def offset(line, col):
        return sum(map(len, lines[:line-1])) + col
    raw = text.encode()
    if param is not None:
        start, end = offset(param.lineno,param.col_offset), offset(param.end_lineno,param.end_col_offset)
        raw = raw[:start] + expr.encode() + raw[end:]
    else:
        pos = offset(call.func.end_lineno,call.func.end_col_offset)
        pos = raw.index(b'(', pos) + 1
        raw = raw[:pos] + ('\n        parameters=' + expr + ',').encode() + raw[pos:]
    result = raw.decode()
    ast.parse(result)
    return result


def build(source, output):
    raw = source.read_bytes()
    if hashlib.sha256(raw).hexdigest() != EXPECTED_SOURCE:
        raise ValueError('Unreviewed source dataset')
    if output.exists() or output.with_suffix('.manifest.json').exists():
        raise ValueError('Output must be new and separate')
    entries = [json.loads(line) for line in raw.splitlines()]
    changes = []
    for entry in entries:
        short = entry['id'].removeprefix(PREFIX)
        if short not in FIXED and short != MATRIX:
            continue
        path = 'src/test_runner.py'
        old = entry['harness']['files'][path]
        new = patch_runner(old, short)
        entry['harness']['files'][path] = new
        entry['input']['prompt'] += '\n\n' + policy_text(short)
        changes.append({'id': entry['id'], 'file': path,
                        'old_sha256': hashlib.sha256(old.encode()).hexdigest(),
                        'new_sha256': hashlib.sha256(new.encode()).hexdigest(),
                        'contract': policy_text(short)})
    if len(changes) != len(FIXED) + 1:
        raise ValueError('Missing configured problem')
    result = ''.join(json.dumps(e) + '\n' for e in entries).encode()
    manifest = {'protocol': PROTOCOL, 'source_sha256': EXPECTED_SOURCE,
                'output_sha256': hashlib.sha256(result).hexdigest(),
                'fixed_parameters': FIXED, 'existing_explicit_sweeps': EXISTING,
                'matrix_output_width': '2*INPUT_DATA_WIDTH + ceil(log2(COL_A))',
                'changes': changes, 'historical_scores_modified': False,
                'guard_environment': {'CVDP_INPUT_WRITE_GUARD': '1'},
                'limitations': ['Existing functional harness defects are unchanged.',
                                'Implementation-only constants are not public parameters.']}
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_bytes(result)
    output.with_suffix('.manifest.json').write_text(json.dumps(manifest, indent=2) + '\n')
    return manifest


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--input', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    print(json.dumps(build(args.input, args.output), indent=2))

"""Read-only verification: python3 verify_package.py. No external dependencies."""
import csv
import hashlib
import json
from pathlib import Path

root = Path(__file__).resolve().parent
manifest = json.loads((root/'SHA256SUMS.json').read_text())
for name, expected in manifest.items():
    assert hashlib.sha256((root/name).read_bytes()).hexdigest() == expected, name
expected = {'A': (88,137,137), 'B': (101,133,126), 'C': (99,132,130)}
all_cases = list(csv.DictReader((root/'tables/cases.csv').open()))
all_attempts = list(csv.DictReader((root/'tables/attempts.csv').open()))
assert len(all_cases) == 450 and len(all_attempts) == 843
for lane in expected:
    first = final = repairs = n = 0
    for p in sorted((root/'raw'/lane).glob('r*/*/final.json')):
        d = json.loads(p.read_text()); a = d['attempts']
        n += 1; first += a[0]['gate']['status'] == 'pass'; final += d['passed']; repairs += len(a)-1
        assert d['passed'] == (a[-1]['gate']['status'] == 'pass')
        for attempt in a:
            if attempt['gate']['status'] == 'pass':
                assert attempt['gate']['seed_results'] == 'pass,pass,pass,pass,pass'
        case = next(c for c in all_cases if c['lane']==lane and c['repetition']==p.parent.parent.name[1:] and c['problem']==d['problem'])
        assert int(case['evaluated_attempts']) == len(a)
        assert int(case['repairs']) == len(a)-1
        assert (case['first_pass']=='True') == (a[0]['gate']['status']=='pass')
        assert (case['final_pass']=='True') == d['passed']
        for normalized, raw in [('uncached_input','input_tokens'),('cache_read_input','cache_read_input_tokens'),('output','output_tokens')]:
            assert int(case[normalized]) == sum(x['usage'][raw] for x in a)
    assert n == 150 and (first,final,repairs) == expected[lane]
    print(f'{lane}: first={first}/150 final={final}/150 repairs={repairs}')
print(f'PASS: {len(manifest)} hashes, 450 cases, 843 evaluated attempts, five-seed passing verdicts and normalized usage.')

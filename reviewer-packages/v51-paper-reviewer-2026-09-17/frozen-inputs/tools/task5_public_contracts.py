#!/usr/bin/env python3
"""Build a new clock/vending public-contract dataset; never overwrite sources."""
import argparse, hashlib, json
from pathlib import Path
ROOT=Path(__file__).resolve().parent
EXPECTED_SOURCE="d6d1d666c4bf207fedc2bedef404eb7991f6f453961d044b68b6da83d2027857"
REPLACEMENTS={
 'cvdp_copilot_clock_jitter_detection_module_0003':('src/test_clock_jitter_detection.py','clock_public_contract.py'),
 'cvdp_copilot_vending_machine_0001':('src/test_vending_machine.py','vending_public_contract.py'),
}
def build(source,output):
    data=source.read_bytes()
    if hashlib.sha256(data).hexdigest()!=EXPECTED_SOURCE:
        raise ValueError('Unreviewed source dataset')
    if output.exists() or output.resolve()==source.resolve():
        raise ValueError('Output must be new and separate')
    entries=[json.loads(line) for line in data.splitlines()]
    changes=[]
    for entry in entries:
        if entry['id'] not in REPLACEMENTS:continue
        target,filename=REPLACEMENTS[entry['id']]
        text=(ROOT/'task5_harnesses'/filename).read_text()
        changes.append({'id':entry['id'],'file':target,'old_sha256':hashlib.sha256(entry['harness']['files'][target].encode()).hexdigest(),'new_sha256':hashlib.sha256(text.encode()).hexdigest()})
        entry['harness']['files'][target]=text
    assert len(changes)==2
    result=''.join(json.dumps(e)+'\n' for e in entries).encode()
    output.parent.mkdir(parents=True,exist_ok=True);output.write_bytes(result)
    manifest={'protocol':'task5-public-contract-v3','source_sha256':EXPECTED_SOURCE,'output_sha256':hashlib.sha256(result).hexdigest(),'changed_tests':changes,'guard_environment':{'CVDP_INPUT_WRITE_GUARD':'1'},'historical_scores_modified':False}
    output.with_suffix('.manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
    return manifest
if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--input',type=Path,required=True);parser.add_argument('--output',type=Path,required=True);a=parser.parse_args();print(json.dumps(build(a.input,a.output),indent=2))

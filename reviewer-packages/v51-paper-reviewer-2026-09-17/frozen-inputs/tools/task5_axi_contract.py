#!/usr/bin/env python3
"""Build isolated v6 AXI handshake overlay on the reviewed v5 dataset."""
import argparse,hashlib,json
from pathlib import Path
EXPECTED_SOURCE='edc05280d39fee3f891e506a31f6ebfc026a3e9ed7bfd8e680c7cc391ca3ee25'
PID='cvdp_copilot_axi_stream_upscale_0001'
CONTRACT='''AXI-stream evaluation contract: A transfer is accepted on a rising edge only when valid and ready are both high. The DUT has one registered output stage and must preserve accepted beat order without loss or duplication. While output valid is high and downstream ready is low, output valid and data remain stable until acceptance. No particular idle value of s_axis_ready is required. The input data and format controls are held together until input acceptance. With formatting disabled, zero-pad the 24-bit input to 32 bits. Otherwise first optionally invert bit 23 according to dfmt_type, then replicate that resulting bit into bits 31:24 when dfmt_se is enabled (zero-pad when disabled). Active-low synchronous reset clears output valid/data at the clock edge and discards pending data.'''
def build(source,output):
 raw=source.read_bytes()
 if hashlib.sha256(raw).hexdigest()!=EXPECTED_SOURCE:raise ValueError('Unreviewed source dataset')
 if output.exists() or output.with_suffix('.manifest.json').exists():raise ValueError('Output must be new and separate')
 entries=[json.loads(l) for l in raw.splitlines()];matches=[e for e in entries if e['id']==PID]
 if len(matches)!=1:raise ValueError('Missing or duplicate AXI problem')
 entry=matches[0];target='src/test_axis_upscale.py';old=entry['harness']['files'][target]
 new=(Path(__file__).parent/'task5_harnesses/axis_upscale_public_contract.py').read_text()
 entry['harness']['files'][target]=new;entry['input']['prompt']+='\n\n'+CONTRACT
 result=''.join(json.dumps(e)+'\n' for e in entries).encode()
 manifest={'protocol':'task5-axi-contract-v6','source_sha256':EXPECTED_SOURCE,'output_sha256':hashlib.sha256(result).hexdigest(),'problem':PID,'changed_harness':target,'old_test_sha256':hashlib.sha256(old.encode()).hexdigest(),'new_test_sha256':hashlib.sha256(new.encode()).hexdigest(),'public_contract':CONTRACT,'historical_scores_modified':False}
 output.parent.mkdir(parents=True,exist_ok=True);output.write_bytes(result);output.with_suffix('.manifest.json').write_text(json.dumps(manifest,indent=2)+'\n');return manifest
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--input',type=Path,required=True);p.add_argument('--output',type=Path,required=True);a=p.parse_args();print(json.dumps(build(a.input,a.output),indent=2))

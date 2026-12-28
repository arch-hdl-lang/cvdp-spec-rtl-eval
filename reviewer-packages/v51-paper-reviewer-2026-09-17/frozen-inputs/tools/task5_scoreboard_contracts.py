#!/usr/bin/env python3
"""Frozen pilot overlay: observable counter and Hebbian reference checks."""
import hashlib,json,shutil
from pathlib import Path
EXPECTED_SOURCE='6b34ec440ecf7869f262e53ac819a92c184e5c995644ba809c86fb0a622d24ba'
CONTRACTS={
'cvdp_copilot_perf_counters_0001': ('src/test_perf_counters.py','perf_counter_scoreboard.py', '''Performance-counter evaluation timing contract: The stored count increments modulo 2**CNT_W on each rising edge with cpu_trig_i high and holds across idle cycles. While sw_req_i is high, p_count_o exposes the current stored count combinationally; otherwise p_count_o is zero, including between clock edges. The count visible before a software-read edge is the accumulated count. On that edge, clear the old count; if cpu_trig_i is simultaneously high, retain that event as count 1 in the new counting window. Each rising edge with sw_req_i high performs this clear/read behavior, including held requests. Active-high asynchronous reset clears the stored count without a clock edge. Inputs and outputs are driven/observed away from rising edges; CNT_W remains 8 for the benchmark.'''),
'cvdp_copilot_hebbian_rule_0017': ('src/test_hebb_gates.py','hebbian_scoreboard.py', '''Hebbian evaluation timing contract: A training batch consists of four bipolar samples for one gate selection. Active-low asynchronous reset enters state 0; a clock in state 0 initializes weights and bias to zero. start launches training. Inputs are captured on the rising edge whose previous present_state is 1. The corresponding Hebbian weight/bias update occurs on the rising edge whose previous present_state is 8. The test waits for these public states rather than requiring six cycles per sample. Both serial and branched target-selection paths through states 2 through 6 are accepted; each capture/update and completion must be reached within 20 clocks. next_state predicts present_state at the next rising edge outside reset. Every sample contributes one update, including repeated identical samples; after four updates, complete via state 10 before another capture. Tests reset between batches and hold each sample and gate selector through its update. Weights and bias use signed 4-bit modular arithmetic.''')}

def build(parent,out):
 raw=(parent/'protocol/dataset.jsonl').read_bytes()
 assert hashlib.sha256(raw).hexdigest()==EXPECTED_SOURCE,'Unreviewed dataset'
 dest=out/'protocol/dataset.jsonl';assert not dest.exists(),'Refuse to overwrite protocol'
 rows=[json.loads(l) for l in raw.splitlines()]
 for e in rows:
  if e['id'] in CONTRACTS:
   target,harness,contract=CONTRACTS[e['id']]
   e['harness']['files'][target]=(Path(__file__).parent/'task5_harnesses'/harness).read_text()
   e['input']['prompt']+='\n\n'+contract
 data=''.join(json.dumps(r)+'\n' for r in rows).encode()
 dest.parent.mkdir(parents=True);dest.write_bytes(data)
 shutil.copytree(parent/'prompts',out/'prompts')
 for lane in ('arch','direct-verilog'):
  path=out/'prompts'/f'{lane}.jsonl';prompts=[json.loads(l) for l in path.read_text().splitlines()]
  for r in prompts:
   if r['id'] in CONTRACTS:r['prompt']+='\n\n'+CONTRACTS[r['id']][2]
  path.write_text(''.join(json.dumps(r)+'\n' for r in prompts))
 manifest={'protocol':'task5-scoreboards-v8','source_sha256':EXPECTED_SOURCE,'dataset_sha256':hashlib.sha256(data).hexdigest(),'changed_problems':{k:{'harness':v[0],'public_contract':v[2]} for k,v in CONTRACTS.items()},'historical_results_modified':False}
 dest.with_suffix('.manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
 return manifest
if __name__=='__main__':
 import argparse
 p=argparse.ArgumentParser();p.add_argument('--parent',type=Path,required=True);p.add_argument('--out',type=Path,required=True);a=p.parse_args();print(json.dumps(build(a.parent,a.out),indent=2))

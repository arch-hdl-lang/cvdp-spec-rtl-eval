from pathlib import Path
import sys,os
BASE=Path(__file__).resolve().parent
ROOT=Path('/Users/shuqingzhao/github/cvdp-v51-codex')
sys.path.insert(0,str(BASE/'tools'))
import run_lane as d
d.ROOT=ROOT;d.ASSETS=ROOT/'runs/2026-09/codex-gpt55';d.STACK=BASE/'stack'
d.MCP_SERVER=d.STACK/'arch-v0.72.2/mcp/arch_mcp_server.py'
d.PROMPTS=BASE/'prompts';d.RUNS=BASE/'runs';d.SANDBOX_ROOT=BASE/'workers'
d.EVALUATOR_JSONL=BASE/'protocol/dataset.jsonl';d.EVALUATION_PROTOCOL='task5-gpt5-mini-cumulative-v51';d.GATE_JOBS=2
d.MODEL='gpt-5-mini-2025-08-07';d.EFFORT='high'
os.environ['CVDP_INPUT_WRITE_GUARD']='1'

d.SKILL_DIR=BASE/"skill/arch-programming"
d.MAX_REPAIRS=4

d.MCP_SERVER=BASE/"stack/arch-v0.72.2/mcp/arch_mcp_server.py"

d.ARCH_BIN=str(BASE/"stack/bin/arch")

#!/usr/bin/env python3
"""Extract evaluator history and illustrate pure-text adapters; no simulation."""
import ast,json,re,subprocess
from pathlib import Path

R=Path(__file__).resolve().parents[1];O=R/'runs/2026-09';E=O/'disclosure-evidence';P=R/'reviewer-packages/v51-paper-reviewer-2026-09-17'
src=P/'frozen-inputs/evaluator/evaluate_candidate.py';text=src.read_text();tree=ast.parse(text)
names=['strip_translate_off_regions','strip_unsupported_if_qualifiers','adapt_packed_array_reads','apply_sv_compatibility_shims']
# Execute only these audited pure text functions on synthetic strings. No module
# import, evaluator entry point, file writes, compiler, Docker or LLM execution.
nodes=[n for n in tree.body if isinstance(n,ast.FunctionDef) and n.name in names]
space={'re':re};exec(compile(ast.fix_missing_locations(ast.Module(body=nodes,type_ignores=[])),str(src),'exec'),space)
examples=[]
for name,s,kw in [
 ('strip_translate_off_regions','module m;\n// synopsys translate_off\na: assert property (@(posedge clk) ok);\n// synopsys translate_on\nendmodule\n',{}),
 ('strip_unsupported_if_qualifiers','unique if (a) q = b;\nunique0 if (c) q = d;\npriority if (e) q = f;\n',{}),
 ('adapt_packed_array_reads','module m(input logic [1:0] idx, output logic q);\nlogic [3:0][7:0] a;\nassign q = a[idx][0];\nendmodule\n',{}),
 ('adapt_packed_array_reads','module m(input logic [1:0] idx, input logic en, output logic q);\nlogic [3:0][7:0] a;\nassign q = en ^ a[idx][0];\nendmodule\n',{}),
 ('adapt_packed_array_reads','module m(input logic [1:0] idx, output logic q);\nlogic [3:0][7:0] a;\nfunction automatic logic f(input logic x); f = x; endfunction\nassign q = f(a[idx][0]);\nendmodule\n',{}),
 ('apply_sv_compatibility_shims','module digital_dice_roller; logic [2:0] shown_value; endmodule\n',{'lane':'arch','problem_id':'cvdp_copilot_digital_dice_roller_0001','top':'digital_dice_roller'})]:
    out=space[name](s,**kw);assert out!=s,(name,s)
    examples.append(dict(function=name,before=s,after=out,kwargs=kw))
(E/'adapter-examples.json').write_text(json.dumps(examples,indent=2)+'\n')
functions=[dict(function=n.name,line=n.lineno,end_line=n.end_lineno) for n in tree.body if isinstance(n,ast.FunctionDef)]
(E/'evaluator-function-lines.json').write_text(json.dumps(functions,indent=2)+'\n')
lookup={f['function']:f for f in functions}
specs=[
('Top-level input initialization','inject_input_init','a6197868; 2026-09-06','Observed undriven data_bus_controller inputs / X-dependent failures','Before each cocotb test, initialize recognized public inputs to 0; e.g. idle valid=X becomes 0. This changes initial stimulus assumptions; it is not a proof of RTL correctness.'),
('Input parser/indent handling','input_ports_of','45c0928d; 2026-09-06 for init indentation; non-ANSI parser included by v26 recovery','Observed harness import/indent failures; later non-ANSI input discovery issue','Parse ANSI and non-ANSI public input declarations; do not initialize arbitrary internal nets. Comment stripping avoids false declaration matches.'),
('Deterministic seeds','inject_seed','f2a18945; 2026-09-06','Observed draw-dependent outcomes / reproducibility decision','Propagate seed to pytest/cocotb; replace random.seed(time.time()) with environment-controlled seed; seed runner parameter generation. Five seeds are a gate, not independent LLM repetitions.'),
('Input-write guard','inject_input_init','v2; exact original edit date not recovered; bulk-tracked in d7b8ce8f (2026-09-14)','Observed restoring-division internal writes','CVDP_INPUT_WRITE_GUARD=1 installs setter guard so normal DUT writes target top-level inputs only. Candidate behavior and testbench API usage become separable.'),
('SVA/non-synthesis removal','strip_translate_off_regions','FSM compatibility experiments v10; exact edit date unrecorded; tracked by d7b8ce8f (2026-09-14)','Observed Icarus parser rejection of FSM cover/assert constructs','Remove complete synopsys/synthesis translate_off regions (line/block forms), plus fallback assert/cover property patterns. Broad stripping removes all contents of those regions, not just assertions. -gno-assertions is also supplied.'),
('Qualified-if removal','strip_unsupported_if_qualifiers','v30; prepared before v31 run on 2026-09-13; tracked by d7b8ce8f (2026-09-14)','Observed Icarus rejection of unique if','unique / unique0 / priority if becomes ordinary if; comments/strings and case qualifiers preserved. Omitted qualifiers lose runtime checking semantics.'),
('Packed read helper: direct RHS/case','adapt_packed_array_reads','v34; tracked by d7b8ce8f (2026-09-14); exact edit timestamp unavailable','Observed matrix_multiplier_0001 packed-array indexing failure','a[idx][constant-select] becomes a generated width/range-matched function(a[idx]); helper selects one-dimensional argument. Restricted subset only; unknown contexts unchanged.'),
('Packed read inside known input-function call','adapt_packed_array_reads','68f3c11f; 2026-09-16','Observed QAM function-argument adapter gap','f(a[idx][constant-select]) becomes f(helper(a[idx])) for recognized input-only local functions; preserves input-only restrictions.'),
('Packed read in compound RHS','adapt_packed_array_reads','2cf31cc0; 2026-09-16','Observed PRBS compound-expression adapter gap','en ^ a[idx][bit] becomes en ^ helper(a[idx]); no LHS rewrite or statement motion. Verified transformation examples are in adapter-examples.json.'),
('Dice private-name shim','apply_sv_compatibility_shims','present by frozen earlier evaluator snapshots; exact introduction date unresolved','ARCH reserved counter keyword versus harness-visible private signal','ARCH dice only: shown_value or count_value renamed counter if expected declaration absent. Lane/problem-specific transform; not a language-neutral blanket adapter. Later public-interface dice tests reduce the need but code remains executed.'),
('Runner imports / build log capture','normalize_runner_imports','base compatibility; full feedback/sim.log changes before numbered-feedback snapshot; exact initial dates unresolved','Observed missing Icarus diagnostics in repair feedback','cocotb_tools.runner import gets cocotb.runner fallback; CVDP_CAPTURE_FULL_OUTPUT wraps runner.build to print sim.log before another parameterized build overwrites it.'),
('OSVB cocotb compatibility','patch_python_harness_osvb','bulk-tracked d7b8ce8f; 2026-09-14 is repository date, not original edit date','Runtime API compatibility','Remove legacy @cocotb.coroutine; substitute TestFailure; replace raise TestSuccess with return; inject assertion-disable build argument when no build_args exists. These alter harness runtime behavior.'),
('Bounded cocotb tests','add_cocotb_test_timeouts','in frozen evaluator; exact initial date unresolved','Observed hangs / operational bounds','Add or increase per-test timeout using global/problem-specific limits. Timeouts can change termination classification and belong in protocol disclosure.'),
('Cascaded-adder formatting','copy_harness_and_rtl','a6e1cec9; 2026-09-16','Observed cascaded_adder_0001 TypeError hiding mismatch','In copied test_cascaded_adder.py, hex(dut.o_data.value) becomes str(dut.o_data.value), preserving display of X values without masking numerical failure.'),
('Simulation process cleanup / waves','run_with_process_group','8ef7d8cb / v51 preparation; 2026-09-16','Observed disk exhaustion / oversized waveform and orphaned simulations','Process-group timeout kill, plus frozen task5_sim_guard.py worker local-simulation limits, waveform suppression and cleanup. Guard and evaluator are distinct execution paths.'),
]
rows=[]
for title,name,date,trigger,meaning in specs:
    loc=lookup[name];rows.append([title,f'[{name}](../../reviewer-packages/v51-paper-reviewer-2026-09-17/frozen-inputs/evaluator/evaluate_candidate.py) L{loc["line"]}–{loc["end_line"]}',date,trigger,meaning])
def tab(head,rr):
    return '\n'.join(['| '+' | '.join(head)+' |','|'+'|'.join(['---']*len(head))+'|']+['| '+' | '.join(str(x).replace('|','\\|').replace('\n',' ') for x in r)+' |' for r in rr])
history=subprocess.check_output(['git','log','--all','--format=%H %aI %s','--','scripts/evaluate_candidate.py'],cwd=R,text=True)
(E/'evaluator-git-history.txt').write_text(history)
commit_evidence={}
for commit in ['a6197868','45c0928d','f2a18945','d7b8ce8f','68f3c11f','2cf31cc0','a6e1cec9','8ef7d8cb']:
    commit_evidence[commit]=subprocess.check_output(['git','show','-s','--format=%H%n%aI%n%s',commit],cwd=R,text=True)
(E/'evaluator-commit-dates.json').write_text(json.dumps(commit_evidence,indent=2)+'\n')
(O/'evaluator-corrections.md').write_text('''# Frozen v51 evaluator corrections

Exact executed source is in the [v51 evaluator](../../reviewer-packages/v51-paper-reviewer-2026-09-17/frozen-inputs/evaluator/evaluate_candidate.py); SHA-256 is recorded in the package's original-input-pins.json. This audit lists the active OSVB/Icarus path and distinguishes it from legacy local-runtime helpers. No simulator or model was run.

Dates labeled with a commit are repository author timestamps from [evaluator-commit-dates.json](disclosure-evidence/evaluator-commit-dates.json), not guaranteed first execution dates. `d7b8ce8f` is a bulk snapshot, so it cannot establish the first edit time of every bundled change. Earlier available file hashes, versions and run dates are in [evaluator-snapshots.json](disclosure-evidence/evaluator-snapshots.json); full commit history is in [evaluator-git-history.txt](disclosure-evidence/evaluator-git-history.txt). Unresolved first-edit dates remain disclosed gaps.

'''+tab(['Transform','Pinned source','Date / version evidence','Trigger','Correction and example / limitation'],rows)+'''

## Exact adapter examples

Before/after text produced by the frozen pure-text functions is committed in [adapter-examples.json](disclosure-evidence/adapter-examples.json). Reproduce using `python3 scripts/task7b_evaluator_disclosure.py`. This only evaluates string transformations; it does not compile or re-score candidates. Examples cover SVA stripping, all three qualified-if forms, direct packed reads, compound expressions, known-function arguments and the dice rename. They illustrate the transformation, not semantic equivalence over all possible SV.

## Active-path boundary

`evaluate_one_osvb_docker` calls `copy_harness_and_rtl`, `patch_python_harness_osvb`, `inject_input_init`, and `inject_seed`. SV copies pass through `strip_translate_off_regions`, `strip_unsupported_if_qualifiers`, `adapt_packed_array_reads`, then the dice compatibility shim. Original saved candidates are not overwritten by these runtime transforms.

`patch_binaryvalue_compat`, `preserve_shadowed_cocotb_tests`, and `prepare_runner_main` also exist in the file but belong to the alternative local-runtime path; do not attribute all their rewrites to the frozen OSVB run. File presence alone is not execution evidence.

The benchmark did not exercise generated SVA as an advantage for A/C: assertions were stripped/disabled for this simulator path. Functional seed tests remain the outcome gate. Local pre-evaluator validation is separately asymmetric (ARCH check/build for A/C, local Icarus for B), as disclosed in the v51 package.
''')
print('Wrote evaluator disclosure and pure-text examples')

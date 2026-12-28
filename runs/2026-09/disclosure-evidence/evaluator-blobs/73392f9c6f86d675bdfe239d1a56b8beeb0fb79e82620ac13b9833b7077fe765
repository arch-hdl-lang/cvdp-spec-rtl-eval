#!/usr/bin/env python3
"""Evaluate generated CVDP candidates with black-box Icarus/cocotb harnesses."""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DEFAULT_JSONL = Path("~/github/cvdp_benchmark/full_dataset/cvdp_v1.0.4_nonagentic_code_generation_no_commercial.jsonl").expanduser()
DEFAULT_MANIFEST = ROOT / "manifests" / "cvdp_spec_icarus.json"
REQUIRED_COCOTB_VERSION = "1.9.2"
DEFAULT_OSVB_IMAGE = "ghcr.io/hdl/sim/osvb@sha256:6fc999d943f1b8f8c49e7221459ae01e57afd33f7e73c3734b9a65be25e7f434"
DEFAULT_DOCKER_PLATFORM = "linux/amd64"
DEFAULT_EVALUATOR_TIMEOUT_SEC = 900
DEFAULT_COCOTB_TEST_TIMEOUT_NS = 200_000
PROBLEM_COCOTB_TEST_TIMEOUT_NS = {
    # The BCD harness models a 1 Hz clock with a 1e9 ns period and advances
    # through 23:59:59 plus 10:10:10, so its simulated time is enormous even
    # when the run is quick in wall-clock time.
    "cvdp_copilot_bcd_counter_0001": 200_000_000_000_000,
    "cvdp_copilot_digital_stopwatch_0001": 5_000_000,
    "cvdp_copilot_digital_dice_roller_0001": 20_000_000,
    "cvdp_copilot_load_store_unit_0001": 5_000_000,
    "cvdp_copilot_perf_counters_0001": 5_000_000,
    "cvdp_copilot_perfect_squares_0001": 5_000_000,
}


def load_jsonl(path: Path) -> dict[str, dict]:
    out = {}
    with path.open() as f:
        for line in f:
            entry = json.loads(line)
            out[entry["id"]] = entry
    return out


def parse_env(env_text: str) -> dict[str, str]:
    env = {}
    for line in env_text.splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        env[key.strip()] = value.strip()
    return env


def cocotb_python() -> str:
    for candidate in (
        os.environ.get("CVDP_SIM_PYTHON", ""),
        os.environ.get("PYTHON", ""),
        str(ROOT / ".venv-cvdp-cocotb192" / "bin" / "python"),
        str(Path("~/github/arch-com/.venv-cvdp/bin/python3").expanduser()),
        str(Path("~/github/arch-com/.venv/bin/python3").expanduser()),
        sys.executable,
    ):
        if candidate and Path(candidate).exists():
            return candidate
    return sys.executable


def check_cocotb_version(python: str) -> None:
    if os.environ.get("CVDP_SKIP_COCOTB_VERSION_CHECK") == "1":
        return
    result = subprocess.run(
        [
            python,
            "-c",
            "import cocotb; print(cocotb.__version__)",
        ],
        capture_output=True,
        text=True,
    )
    version = result.stdout.strip()
    if result.returncode != 0 or version != REQUIRED_COCOTB_VERSION:
        raise SystemExit(
            "CVDP evaluator requires cocotb "
            f"{REQUIRED_COCOTB_VERSION}; got {version or 'unavailable'} from {python}. "
            "Run scripts/setup_cocotb_192.sh, then set "
            "CVDP_SIM_PYTHON=$PWD/.venv-cvdp-cocotb192/bin/python."
        )


def normalize_runner_imports(text: str) -> str:
    shim = (
        "try:\n"
        "    from cocotb_tools.runner import get_runner\n"
        "except ModuleNotFoundError:\n"
        "    from cocotb.runner import get_runner\n"
    )
    if os.environ.get("CVDP_CAPTURE_FULL_OUTPUT") == "1":
        # Print each build's file log before a later parameterized build can
        # overwrite it. Keep this embedded for reverify's evaluator snapshot.
        shim += r'''
_cvdp_original_get_runner = get_runner
def get_runner(*args, **kwargs):
    runner = _cvdp_original_get_runner(*args, **kwargs)
    original_build = runner.build
    def build_with_log(*build_args, **build_kwargs):
        from pathlib import Path
        log_file = build_kwargs.get("log_file")
        log_path = Path(log_file).resolve() if log_file is not None else None
        try:
            return original_build(*build_args, **build_kwargs)
        finally:
            if log_path is not None and log_path.is_file():
                print("\nSIM.LOG (build):", flush=True)
                print(log_path.read_text(errors="replace"), flush=True)
    runner.build = build_with_log
    return runner
'''
    text = re.sub(
        r"^\s*from\s+cocotb(?:_tools)?\.runner\s+import\s+get_runner\s*$",
        "__GET_RUNNER_SHIM__",
        text,
        flags=re.MULTILINE,
    )
    if "__GET_RUNNER_SHIM__" in text:
        text = text.replace("__GET_RUNNER_SHIM__", shim.rstrip(), 1)
        text = text.replace("__GET_RUNNER_SHIM__", "")
    return text


def preserve_shadowed_cocotb_tests(text: str) -> str:
    """Rename later pytest wrappers that overwrite @cocotb.test functions."""
    cocotb_tests = set(
        re.findall(
            r"@cocotb\.test\([^)]*\)\s*\n\s*async\s+def\s+(\w+)\s*\(",
            text,
        )
    )
    for name in cocotb_tests:
        pattern = re.compile(
            rf"^((?:@[^\n]+\n)*)def\s+{re.escape(name)}\s*\(",
            re.MULTILINE,
        )

        def rename_shadow(match: re.Match) -> str:
            decorators = match.group(1)
            if "@cocotb.test" in decorators:
                return match.group(0)
            return f"{decorators}def {name}_pytest_wrapper("

        text = pattern.sub(rename_shadow, text)
    return text


def cocotb_test_timeout_ns(problem_id: str | None = None) -> int:
    timeout_ns = int(os.environ.get("CVDP_COCOTB_TEST_TIMEOUT_NS", DEFAULT_COCOTB_TEST_TIMEOUT_NS))
    return max(timeout_ns, PROBLEM_COCOTB_TEST_TIMEOUT_NS.get(problem_id, DEFAULT_COCOTB_TEST_TIMEOUT_NS))


def add_cocotb_test_timeouts(text: str, problem_id: str | None = None) -> str:
    timeout_ns = cocotb_test_timeout_ns(problem_id)

    def add_timeout(match: re.Match) -> str:
        args = match.group(1).strip()
        if "timeout_time" in args:
            return match.group(0)
        timeout = f"timeout_time={timeout_ns}, timeout_unit='ns'"
        if args:
            return f"@cocotb.test({args}, {timeout})"
        return f"@cocotb.test({timeout})"

    text = re.sub(r"@cocotb\.test\(([^)]*)\)", add_timeout, text)

    def widen_existing_timeout(match: re.Match) -> str:
        current = int(match.group(1))
        return f"timeout_time={max(current, timeout_ns)}"

    return re.sub(r"timeout_time\s*=\s*(\d+)", widen_existing_timeout, text)


def patch_binaryvalue_compat(text: str) -> str:
    """Adapt cocotb 2.x-style harness calls for the pinned cocotb 1.9.2 runtime."""
    text = text.replace(".to_unsigned()", ".integer")
    text = text.replace(".to_signed()", ".signed_integer")

    def fix_descending_value_slice(match: re.Match) -> str:
        expr, hi, lo = match.group(1), int(match.group(2)), int(match.group(3))
        if hi < lo:
            return match.group(0)
        return f"_cvdp_bv_slice({expr}, {hi}, {lo})"

    text = re.sub(
        r"(\b[\w.]+\.value)\[(\d+)\s*:\s*(\d+)\]",
        fix_descending_value_slice,
        text,
    )
    if "_cvdp_bv_slice(" in text and "class _CvdpCompatInt" not in text:
        compat = '''
class _CvdpCompatInt(int):
    def __new__(cls, value, width=None):
        obj = int.__new__(cls, int(value))
        obj._cvdp_width = width
        return obj

    @property
    def integer(self):
        return int(self)

    @property
    def signed_integer(self):
        if not self._cvdp_width:
            return int(self)
        sign_bit = 1 << (self._cvdp_width - 1)
        mask = (1 << self._cvdp_width) - 1
        value = int(self) & mask
        return value - (1 << self._cvdp_width) if value & sign_bit else value

    @property
    def binstr(self):
        width = self._cvdp_width or max(1, int(self).bit_length())
        return format(int(self), f"0{width}b")

    def __eq__(self, other):
        if isinstance(other, str) and set(other) <= {"0", "1"}:
            return format(int(self), f"0{len(other)}b") == other
        return int.__eq__(self, other)

def _cvdp_bv_slice(value, hi, lo):
    width = hi - lo + 1
    return _CvdpCompatInt((value.integer >> lo) & ((1 << width) - 1), width)

'''
        text = compat.lstrip() + text
    return text


# ── Undriven-input shim (all lanes, all problems; see README "Documented
# Compatibility Shims") ────────────────────────────────────────────────────────
# Several CVDP harnesses never drive some DUT inputs before sampling outputs
# that depend on them (e.g. the idle master's `valid`/`data` in
# cvdp_copilot_data_bus_controller_0001). Under Icarus those inputs are X, the
# candidate's logic legitimately propagates X, and cocotb raises
# `ValueError: Cannot convert Logic('X') to int` on the first sample — a verdict
# decided by the harness's wall-clock-seeded random draw, not by the RTL. The
# evaluator therefore drives every top-level input port to 0 at the start of
# every cocotb test, before the harness's own stimulus. Inputs the harness
# drives are overwritten by it as before; only never-driven inputs change (X → 0).

_ANSI_INPUT_RE = re.compile(
    r"\binput\s+(?:wire\s+|reg\s+|logic\s+)?(?:signed\s+|unsigned\s+)?(?:\[[^\]]*\]\s*)*([A-Za-z_]\w*)",
)


def input_ports_of(sv_path: Path, top: str) -> list[str]:
    """Top-level inputs, including non-ANSI body declarations."""
    text = sv_path.read_text(errors="replace")
    # Remove comments before locating the header terminator: comments may
    # themselves contain `);` or fake module/input declarations.
    text = re.sub(r"/\*.*?\*/|//[^\n]*", " ", text, flags=re.DOTALL)
    m = re.search(r"\bmodule\s+" + re.escape(top) + r"\b(.*?)\);", text, re.DOTALL)
    if not m:
        return []
    header = re.sub(r"//[^\n]*", "", m.group(1))
    header = re.sub(r"/\*.*?\*/", "", header, flags=re.DOTALL)
    names: list[str] = []
    for name in _ANSI_INPUT_RE.findall(header):
        if name not in names:
            names.append(name)
    if not re.search(r"\b(input|output|inout|ref)\b", header):
        # Non-ANSI headers contain names only. Limit body declarations to
        # this module and intersect with its public ports: task/function
        # arguments and internal signals must never enter the write allowlist.
        port_match = re.search(r"\(([^()]*)\)\s*$", header + ")")
        if not port_match:
            return []
        ports = {part.strip() for part in port_match.group(1).split(",")
                 if re.fullmatch(r"\s*[A-Za-z_]\w*\s*", part)}
        body = re.split(r"\bendmodule\b", text[m.end():], maxsplit=1)[0]
        body = re.sub(r"\b(task|function)\b.*?\bend\1\b", " ", body,
                      flags=re.DOTALL)
        for declaration in re.findall(r"\binput\b([^;]*);", body):
            declaration = re.sub(r"\[[^\]]*\]", " ", declaration)
            declaration = re.sub(r"\b(wire|reg|logic|signed|unsigned)\b", " ", declaration)
            for part in declaration.split(","):
                name = part.strip()
                if name in ports and name not in names:
                    names.append(name)
    return names



# Opt-in protocol v2: normal cocotb writes may target only top-level inputs.
# Embedded so reverify's single-file evaluator snapshot is self-contained.
INPUT_WRITE_GUARD_SOURCE = r'''

def _cvdp_install_input_write_guard(dut, inputs):
    import cocotb
    import cocotb.handle as handles
    if cocotb.__version__ != "2.0.0.dev0+8d6c1a63":
        raise RuntimeError("Input write guard requires the pinned OSVB cocotb runtime")
    base = handles.ValueObjectBase
    # Fail closed if a runtime introduces setters that bypass the wrapped base.
    for cls in vars(handles).values():
        if isinstance(cls, type) and issubclass(cls, base) and cls is not base:
            if any(name in cls.__dict__ for name in ("set", "setimmediatevalue")):
                raise RuntimeError("Unreviewed cocotb write API: " + cls.__name__)
    if not inputs:
        raise RuntimeError("Input write guard requires a nonempty input allowlist")
    allowed = frozenset(getattr(dut, name)._path for name in inputs)
    base._cvdp_allowed_input_paths = allowed
    if getattr(base, "_cvdp_input_guard_installed", False):
        return
    def wrap(original):
        def checked(self, *args, **kwargs):
            path = self._path
            if not any(path == root or path.startswith(root + "[")
                       for root in base._cvdp_allowed_input_paths):
                raise RuntimeError("Testbench write blocked: " + path +
                                   "; only top-level inputs are writable")
            return original(self, *args, **kwargs)
        return checked
    for name in ("set", "setimmediatevalue"):
        setattr(base, name, wrap(getattr(base, name)))
    base._cvdp_input_guard_installed = True
'''

def inject_input_init(text: str, inputs: list[str]) -> str:
    """Drive `inputs` to 0 as the first statement of every @cocotb.test coroutine."""
    guarded = os.environ.get("CVDP_INPUT_WRITE_GUARD") == "1"
    if guarded and "@cocotb.test" in text and not inputs:
        raise ValueError("Input write guard requires parsed top-level input ports")
    if not inputs or "@cocotb.test" not in text:
        return text
    helper = (
        "\n\n# evaluator shim: initialise never-driven DUT inputs (README, Documented Compatibility Shims)\n"
        f"_CVDP_EVAL_INIT_INPUTS = {inputs!r}\n"
        "def _cvdp_eval_init_inputs(dut):\n"
        "    for _n in _CVDP_EVAL_INIT_INPUTS:\n"
        "        _h = getattr(dut, _n, None)\n"
        "        if _h is None:\n"
        "            continue\n"
        "        try:\n"
        "            _h.value = 0\n"
        "        except Exception:\n"
        "            pass\n"
    )

    def add_call(m: re.Match) -> str:
        decorator, body_indent, dut_arg = m.group(1), m.group(2), m.group(3)
        return f"{decorator}{body_indent}_cvdp_eval_init_inputs({dut_arg})\n{body_indent}"

    def add_call(m: re.Match) -> str:
        head, dut_arg, rest = m.group(1), m.group(2), m.group(3)
        # Body indent = indent of the first non-blank, non-comment line after
        # the def line (a leading comment may be indented differently).
        body_indent = re.search(r"^([ \t]+)(?!#)\S", rest, re.MULTILINE)
        if body_indent is None:
            return m.group(0)
        return f"{head}{body_indent.group(1)}_cvdp_eval_init_inputs({dut_arg})\n{rest}"

    patched = re.sub(
        r"(@cocotb\.test\([^)]*\)[ \t]*(?:#[^\n]*)?\r?\n(?:[ \t]*\r?\n)*"
        r"async\s+def\s+\w+\s*\(\s*(\w+)[^)]*\)\s*(?:->[^:]+)?:[ \t]*(?:#[^\n]*)?\r?\n)"
        r"((?:[ \t]*(?:#[^\n]*)?\r?\n)*[ \t]+(?!#)\S)",
        add_call,
        text,
    )
    if patched == text:
        return text
    if guarded:
        helper = helper.replace(
            "def _cvdp_eval_init_inputs(dut):\n",
            "def _cvdp_eval_init_inputs(dut):\n"
            "    _cvdp_install_input_write_guard(dut, _CVDP_EVAL_INIT_INPUTS)\n")
        helper += INPUT_WRITE_GUARD_SOURCE
    return patched + helper


# ── Deterministic-seed shim (all lanes, all problems; see README) ────────────────
# The dataset harnesses draw stimulus from Python's `random`, which cocotb seeds from
# the wall clock inside the simulator, and `test_runner.py` sometimes draws DUT
# parameters in the pytest process, which nothing seeds. With `--seed N` (or
# CVDP_RANDOM_SEED=N) the evaluator forwards N as COCOTB_RANDOM_SEED / RANDOM_SEED
# into the run, seeds the pytest process from it, and redirects harness-level
# `random.seed(time.time())` calls to it, so every draw is a function of N.

EVAL_SEED: int | None = None


def inject_seed(text: str, seed: int) -> str:
    """Seed Python's `random` in this file from the evaluator seed."""
    prelude = (
        "import os as _cvdp_os, random as _cvdp_random  # evaluator seed shim (README)\n"
        f"_cvdp_random.seed(int(_cvdp_os.environ.get('COCOTB_RANDOM_SEED', '{seed}')))\n"
    )
    # Harness-level re-seeding from the clock defeats the seed; redirect it.
    text = re.sub(
        r"random\.seed\(\s*(?:int\()?\s*time\.time\(\)\s*\)?\s*\)",
        f"random.seed(int(__import__('os').environ.get('COCOTB_RANDOM_SEED', '{seed}')))",
        text,
    )
    # Insert the prelude after the leading import block (or at the top).
    lines = text.splitlines(True)
    idx = 0
    for i, line in enumerate(lines):
        if line.startswith(("import ", "from ")) or not line.strip() or line.startswith("#"):
            idx = i + 1
        else:
            break
    return "".join(lines[:idx]) + prelude + "".join(lines[idx:])


def patch_python_harness(path: Path, problem_id: str | None = None) -> None:
    text = path.read_text()
    original = text

    text = normalize_runner_imports(text)
    text = preserve_shadowed_cocotb_tests(text)
    text = add_cocotb_test_timeouts(text, problem_id)
    text = text.replace("from cocotb.sim_time_utils import", "from cocotb.utils import")
    text = patch_binaryvalue_compat(text)
    text = re.sub(r"dut\[['\"]in['\"]\]", "getattr(dut, 'in')", text)
    text = text.replace(
        "dut.In_Data.value = data_in",
        "dut.In_Data.value = data_in & ((1 << len(dut.In_Data)) - 1)",
    )

    if "from cocotb.result import" in text:
        compat = (
            "TestFailure = AssertionError\n"
            "class TestSuccess(Exception):\n"
            "    pass"
        )
        text = re.sub(r"^\s*from\s+cocotb\.result\s+import\s+.*$", compat, text, flags=re.MULTILINE)

    text = re.sub(r"^\s*raise\s+TestSuccess\(.*$", "    return", text, flags=re.MULTILINE)
    text = re.sub(r"^\s*raise\s+TestSuccess\s*$", "    return", text, flags=re.MULTILINE)

    if "get_runner" in text and ".build(" in text and "build_args=" not in text:
        text = re.sub(
            r"(\s+\w+\.build\(\n)",
            r'\1        build_args=["-gno-assertions"],\n',
            text,
            count=1,
        )

    if "os.getenv(\"WAVES\", waves)" in text:
        text = text.replace("os.getenv(\"WAVES\", waves)", "os.getenv(\"WAVES\", \"1\" if waves else \"0\")")

    def fix_odd_clock(match: re.Match) -> str:
        val = int(match.group(2))
        if val % 2:
            val += 1
        return f"Clock({match.group(1)}, {val},"

    text = re.sub(r"Clock\(([^,]+),\s*(\d+),", fix_odd_clock, text)

    if text != original:
        path.write_text(text)


def patch_python_harness_osvb(path: Path, problem_id: str | None = None) -> None:
    """Apply only official-OSVB runtime shims, preserving cocotb value semantics."""
    text = path.read_text()
    patched = normalize_runner_imports(text)
    patched = add_cocotb_test_timeouts(patched, problem_id)
    patched = re.sub(r"^\s*@cocotb\.coroutine\s*\n", "", patched, flags=re.MULTILINE)
    if "from cocotb.result import" in patched:
        compat = (
            "TestFailure = AssertionError\n"
            "class TestSuccess(Exception):\n"
            "    pass"
        )
        patched = re.sub(r"^\s*from\s+cocotb\.result\s+import\s+.*$", compat, patched, flags=re.MULTILINE)
    patched = re.sub(r"^\s*raise\s+TestSuccess\(.*$", "    return", patched, flags=re.MULTILINE)
    patched = re.sub(r"^\s*raise\s+TestSuccess\s*$", "    return", patched, flags=re.MULTILINE)
    if "get_runner" in patched and ".build(" in patched and "build_args=" not in patched:
        patched = re.sub(
            r"(\s+\w+\.build\(\n)",
            r'\1        build_args=["-gno-assertions"],\n',
            patched,
            count=1,
        )
    if patched != text:
        path.write_text(patched)


def run_with_process_group(
    cmd: list[str],
    *,
    cwd: Path,
    env: dict[str, str],
    timeout: int,
) -> subprocess.CompletedProcess[str]:
    proc = subprocess.Popen(
        cmd,
        cwd=cwd,
        env=env,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        start_new_session=True,
    )
    try:
        stdout, stderr = proc.communicate(timeout=timeout)
    except subprocess.TimeoutExpired as exc:
        os.killpg(proc.pid, signal.SIGKILL)
        stdout, stderr = proc.communicate()
        raise subprocess.TimeoutExpired(
            cmd,
            timeout,
            output=stdout,
            stderr=stderr,
        ) from exc
    return subprocess.CompletedProcess(cmd, proc.returncode, stdout, stderr)


def prepare_runner_main(path: Path) -> None:
    if not path.exists():
        return
    text = path.read_text()
    text = re.sub(r"\n*#?\s*if __name__\s*==.*", "", text, flags=re.DOTALL)
    match = re.search(r"def (\w+)\([^)]*\).*?get_runner", text, re.DOTALL)
    func = match.group(1) if match else "test_runner"
    if "@pytest.mark.parametrize" in text or len(re.findall(r"\ndef (test_\w+)\(", text)) > 1:
        text = text.rstrip() + '\n\nif __name__ == "__main__":\n    import pytest; pytest.main([__file__, "-x", "-v"])\n'
    else:
        text = text.rstrip() + f'\n\nif __name__ == "__main__":\n    {func}()\n'
    path.write_text(text)


def build_arch(problem: dict, candidate: Path) -> Path:
    arch_bin = os.environ.get("ARCH_BIN", "arch")
    out_sv = candidate.with_suffix(".sv")
    if os.environ.get("CVDP_ARCH_PREBUILT") == "1" and out_sv.exists():
        # tools/reverify.py --jobs: the first seed already built this exact candidate;
        # parallel seeds must not race on rewriting the same .sv.
        return out_sv
    subprocess.run([arch_bin, "check", str(candidate)], check=True)
    subprocess.run([arch_bin, "build", "-o", str(out_sv), str(candidate)], check=True)
    return out_sv


def strip_translate_off_regions(text: str) -> str:
    """Remove non-synthesis blocks that Icarus may still parse.

    Icarus parses some SVA before honoring -gno-assertions, so generated
    assert/cover regions must be absent from the source handed to cocotb.
    """
    line_guard = re.compile(
        r"(?ms)^[ \t]*//[ \t]*(?:synopsys|synthesis)[ \t]+translate_off\b.*?"
        r"(?=^[ \t]*//[ \t]*(?:synopsys|synthesis)[ \t]+translate_on\b.*?$|\Z)"
    )
    block_guard = re.compile(
        r"(?ms)^[ \t]*/\*[ \t]*(?:synopsys|synthesis)[ \t]+translate_off[ \t]*\*/.*?"
        r"(?=^[ \t]*/\*[ \t]*(?:synopsys|synthesis)[ \t]+translate_on[ \t]*\*/[ \t]*$|\Z)"
    )
    text = line_guard.sub("", text)
    text = block_guard.sub("", text)

    text = re.sub(
        r"(?m)^[ \t]*//[ \t]*(?:synopsys|synthesis)[ \t]+translate_on\b.*?\n?",
        "",
        text,
    )
    text = re.sub(
        r"(?m)^[ \t]*/\*[ \t]*(?:synopsys|synthesis)[ \t]+translate_on[ \t]*\*/[ \t]*\n?",
        "",
        text,
    )

    # Defensive fallback for older compiler output or malformed guards.
    text = re.sub(
        r"(?ms)^[ \t]*(?:\w+\s*:\s*)?assert\s+property\b.*?;\s*\n?[ \t]*else\b.*?;\s*(?:\n|$)",
        "",
        text,
    )
    text = re.sub(
        r"(?ms)^[ \t]*(?:\w+\s*:\s*)?(?:assert|cover)\s+property\b.*?;\s*(?:\n|$)",
        "",
        text,
    )
    return text


def apply_sv_compatibility_shims(text: str, *, lane: str, problem_id: str, top: str) -> str:
    """Apply documented benchmark-compatibility shims before simulation.

    These shims compensate for CVDP harnesses that observe implementation-visible
    names not expressible directly in the source language. They are intentionally
    narrow, deterministic, and applied only to generated SystemVerilog copied into
    the temporary simulator workdir; the original candidate source remains intact.
    """
    if (
        lane == "arch"
        and problem_id == "cvdp_copilot_digital_dice_roller_0001"
        and top == "digital_dice_roller"
    ):
        # The problem spec names an internal 3-bit register `counter` and the
        # CVDP harness observes that implementation-visible signal. ARCH reserves
        # `counter` as a construct keyword, so an ARCH candidate cannot declare a
        # register with that exact name. Rename the generated SV history register
        # used by the evaluated candidate to the harness-observed name.
        if re.search(r"\bshown_value\b", text) and not re.search(r"\blogic\s+\[2:0\]\s+counter\b", text):
            text = re.sub(r"\bshown_value\b", "counter", text)
        elif re.search(r"\bcount_value\b", text) and not re.search(r"\blogic\s+\[2:0\]\s+counter\b", text):
            text = re.sub(r"\bcount_value\b", "counter", text)
    return text


def strip_unsupported_if_qualifiers(text: str) -> str:
    """Icarus lacks qualified-if syntax; alter only the simulation copy.

    Preserve normal if/else execution, but omit unique/priority runtime checks.
    Keep comments, strings, escaped identifiers, case qualifiers and line numbers.
    """
    tokens = list(re.finditer(
        r'//[^\n]*|/\*.*?\*/|"(?:\\.|[^"\\])*"|\\[^\s]+|[A-Za-z_$][A-Za-z0-9_$]*|[^\s]',
        text, flags=re.DOTALL))
    significant = [m for m in tokens if not m.group().startswith(('//', '/*'))]
    spans = [m.span() for m, following in zip(significant, significant[1:])
             if m.group() in ('unique', 'unique0', 'priority') and following.group() == 'if']
    for start, end in reversed(spans):
        text = text[:start] + ' ' * (end - start) + text[end:]
    return text


def adapt_packed_array_reads(text: str) -> str:
    """Lower a conservative subset of 2-D packed-array reads for Icarus.

    module-scope four-state logic/reg/wire [A:B][C:D] a; a[index][constant-select]
    becomes a width/range-matched automatic helper(a[index]). The helper
    selects its one-dimensional argument. No packed/unpacked conversion,
    statement motion, added state, or index duplication occurs.

    Only plain modules, simple single-name declarations, constant selections
    using module parameters, pure compound assignment RHSs (including a single input argument
    to a known local function) and direct case selectors are
    supported. Unknown contexts and shadowed identifiers are left unchanged.
    This is intentionally not a general SystemVerilog parser.
    """
    token_re = r'//[^\n]*|/\*.*?\*/|"(?:\\.|[^"\\])*"|\\[^\s]+|[A-Za-z_$][A-Za-z0-9_$]*|\d[\w\']*|<=|>=|==|!=|\+:|-:|\+\+|--|::|[^\s]'
    toks = [m for m in re.finditer(token_re, text, re.DOTALL)
            if not m.group().startswith(('//', '/*'))]
    ts = [m.group() for m in toks]
    edits = []
    names = set(ts)

    def bracket(i, stop):
        if i >= stop or ts[i] != '[':
            return None
        depth = 1
        for j in range(i + 1, stop):
            if ts[j] == '[': depth += 1
            if ts[j] == ']': depth -= 1
            if depth == 0: return j
        return None

    def fragment(lo, hi):
        return text[toks[lo].start():toks[hi - 1].end()]

    for start in range(len(ts)):
        if ts[start] != 'module': continue
        try: end = ts.index('endmodule', start + 1)
        except ValueError: continue
        # Interfaces, macros and escaped identifiers require a full SV parser.
        if any(x in ts[start:end] for x in ('`', 'interface', 'class', 'package')):
            continue
        params = set()
        for i in range(start, end):
            if ts[i] in ('parameter', 'localparam'):
                j = i + 1
                while j < end and ts[j] not in ('=', ';', ','): j += 1
                if j < end and ts[j] == '=' and re.fullmatch(r'[A-Za-z_]\w*', ts[j - 1]):
                    params.add(ts[j - 1])

        def const_expr(lo, hi):
            if lo >= hi: return False
            for x in ts[lo:hi]:
                if x in params or x in ('+', '-', '*', '/', '%', '(', ')', ':', '+:', '-:'):
                    continue
                if re.fullmatch(r'\d+(?:\'[sS]?[bBoOdDhH][0-9a-fA-F_]+)?', x):
                    continue
                return False
            return True

        arrays = {}
        depth = parens = 0
        for i in range(start + 1, end):
            x = ts[i]
            if x in ('end', 'endfunction', 'endtask', 'endgenerate'): depth -= 1
            if x == ')': parens -= 1
            if depth == 0 and parens == 0 and x in ('logic', 'reg', 'wire'):
                j = i + 1
                if j < end and ts[j] in ('signed', 'unsigned'): j += 1
                a = bracket(j, end)
                c = bracket(a + 1, end) if a is not None else None
                if c is not None and c + 2 < end and ts[c + 2] == ';':
                    name = ts[c + 1]
                    if (re.fullmatch(r'[A-Za-z_]\w*', name)
                            and const_expr(j + 1, a) and const_expr(a + 2, c)):
                        arrays[name] = (j, c, a + 2, c)
            if x in ('begin', 'function', 'task', 'generate'): depth += 1
            if x == '(': parens += 1
        # Only local, single-input ANSI functions are known read-only call
        # contexts. Do not rewrite output/inout/ref arguments or unknown calls.
        input_functions = set()
        for f in range(start, end):
            if ts[f] != 'function': continue
            j = f + 1
            while j < end and ts[j] not in ('(', ';', 'endfunction'): j += 1
            if j >= end or ts[j] != '(': continue
            close = j + 1
            while close < end and ts[close] not in (')', '(', ';'): close += 1
            header = ts[j + 1:close]
            if (close < end and ts[close] == ')' and header
                    and header[0] == 'input'
                    and not any(x in header for x in (',', 'output', 'inout', 'ref', '='))
                    and re.fullmatch(r'[A-Za-z_]\w*', ts[j - 1])):
                input_functions.add(ts[j - 1])
        def compound_rhs_read(i, c):
            # Admit only a pure assignment expression. In particular, never
            # rewrite a possible output/ref function argument or an lvalue.
            left = i - 1
            while left > start and ts[left] not in (';', 'begin', 'end', '=', '<='):
                left -= 1
            if ts[left] not in ('=', '<='):
                return False
            right = c + 1
            while right < end and ts[right] != ';':
                right += 1
            if right == end:
                return False
            expr = ts[left + 1:right]
            if any(x in expr for x in ('=', '<=', '++', '--', ',', 'begin', 'end')):
                return False
            # Size casts such as W'(expr) are pure; calls require independent
            # argument-direction analysis and retain the narrower rule below.
            if any(re.fullmatch(r'[A-Za-z_$][A-Za-z0-9_$]*', ts[j])
                   and ts[j + 1] == '(' for j in range(left + 1, right - 1)):
                return False
            return True

        helpers = []
        for name, (decl_start, decl_end, inner_lo, inner_hi) in arrays.items():
            # A second bare use may declare/shadow the name or use the whole
            # array. Skip instead of guessing its type or lexical scope.
            uses = [i for i in range(start, end) if ts[i] == name]
            if any(i != decl_end + 1 and (
                    i + 1 >= end or ts[i + 1] != '[' or ts[i - 1] == ']'
                    or (re.fullmatch(r'[A-Za-z_$][A-Za-z0-9_$]*', ts[i - 1])
                        and ts[i - 1] not in ('begin', 'end', 'else')))
                    for i in uses):
                continue
            for i in uses:
                a = bracket(i + 1, end)
                c = bracket(a + 1, end) if a is not None else None
                if c is None or not const_expr(a + 2, c): continue
                if i > start and ts[i - 1] in ('.', '::'): continue
                if c + 1 < end and ts[c + 1] in ('[', '=', '<=', '++', '--'): continue
                # Permit only an assignment RHS or the complete case operand.
                rhs = i > start and ts[i - 1] in ('=', '<=')
                case_read = i >= 2 and ts[i - 1] == '(' and ts[i - 2] in ('case', 'casez', 'casex') and c + 1 < end and ts[c + 1] == ')'
                function_read = (i >= 3 and ts[i - 1] == '('
                                 and ts[i - 2] in input_functions
                                 and ts[i - 3] in ('=', '<=')
                                 and c + 2 < end and ts[c + 1:c + 3] == [')', ';'])
                if not rhs and not case_read and not function_read and not compound_rhs_read(i, c): continue
                # Index must be a side-effect-free arithmetic expression.
                if any(x in ts[i + 2:a] for x in ('++', '--', '=', '(', ')', '.', '::')):
                    continue
                selection = ts[a + 2:c]
                if '+:' in selection or '-:' in selection:
                    op = a + 2 + next(k for k, x in enumerate(selection) if x in ('+:', '-:'))
                    width = fragment(op + 1, c)
                elif ':' in selection:
                    # Limit fixed ranges to descending [H:0], which needs no
                    # symbolic range-direction inference.
                    op = a + 2 + selection.index(':')
                    if ts[op + 1:c] != ['0']: continue
                    width = '(' + fragment(a + 2, op) + ') + 1'
                else:
                    width = '1'
                helper = 'cvdp_packed_read_' + str(len(helpers))
                while helper in names: helper += '_'
                names.add(helper)
                inner = fragment(inner_lo, inner_hi)
                select = fragment(a + 2, c)
                helpers.append(f'\n  function automatic logic [({width})-1:0] {helper}(input logic [{inner}] word);\n    {helper} = word[{select}];\n  endfunction\n')
                edits.append((toks[i].start(), toks[c].end(), f'{helper}({fragment(i, a + 1)})'))
        if helpers:
            edits.append((toks[end].start(), toks[end].start(), ''.join(helpers)))
    for lo, hi, replacement in sorted(edits, reverse=True):
        text = text[:lo] + replacement + text[hi:]
    return text


def copy_sv_for_sim(source: Path, target: Path, *, lane: str, problem_id: str, top: str) -> None:
    text = strip_translate_off_regions(source.read_text())
    text = strip_unsupported_if_qualifiers(text)
    text = adapt_packed_array_reads(text)
    text = apply_sv_compatibility_shims(text, lane=lane, problem_id=problem_id, top=top)
    target.write_text(text)


def candidate_path(lane: str, problem: dict) -> Path:
    suffix = ".sv" if lane == "direct-verilog" else ".arch"
    return ROOT / "runs" / lane / problem["id"] / f"{problem['toplevel']}{suffix}"


def verilog_source_basenames(env_vars: dict[str, str]) -> list[str]:
    basenames = []
    for source in env_vars.get("VERILOG_SOURCES", "").split():
        name = Path(source).name
        if name.endswith((".sv", ".v")) and name not in basenames:
            basenames.append(name)
    return basenames


def copy_harness_and_rtl(
    workdir: Path,
    harness_files: dict[str, str],
    candidate: Path,
    source_sv: Path,
    lane: str,
    problem_id: str,
    top: str,
    env_vars: dict[str, str] | None = None,
) -> None:
    for rel, content in harness_files.items():
        if rel == "docker-compose.yml":
            continue
        target = workdir / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        # Assertion diagnostics must preserve four-state values. hex(LogicArray)
        # raises TypeError in cocotb 1.9, masking the actual comparison failure.
        if problem_id == "cvdp_copilot_cascaded_adder_0001" and rel.endswith("test_cascaded_adder.py"):
            content = content.replace("hex(dut.o_data.value)", "str(dut.o_data.value)")
        target.write_text(content)

    rtl_dir = workdir / "rtl"
    rtl_dir.mkdir(exist_ok=True)
    source_names = [f"{top}.sv"]
    if env_vars:
        for name in verilog_source_basenames(env_vars):
            if name not in source_names:
                source_names.append(name)
    for name in source_names:
        copy_sv_for_sim(source_sv, rtl_dir / name, lane=lane, problem_id=problem_id, top=top)

    # If the candidate directory contains helper SV files, copy them too.
    for helper in candidate.parent.glob("*.sv"):
        if helper.resolve() != source_sv.resolve():
            copy_sv_for_sim(helper, rtl_dir / helper.name, lane=lane, problem_id=problem_id, top=top)


def capture_sim_logs(workdir: Path) -> dict:
    """Read remaining simulator logs before cleanup, including timeout paths.

    Per-build logs are also echoed by the runner adapter before later builds
    overwrite them. Never follow links outside the isolated evaluation workdir.
    """
    if os.environ.get("CVDP_CAPTURE_FULL_OUTPUT") != "1":
        return {}
    root = workdir.resolve()
    logs = []
    for path in sorted(workdir.rglob("sim.log")):
        if path.is_file() and path.resolve().is_relative_to(root):
            logs.append({"path": str(path.relative_to(workdir)),
                         "text": path.read_text(errors="replace")})
    return {"sim_logs_full": logs} if logs else {}


def result_record(
    *,
    lane: str,
    problem_id: str,
    result: subprocess.CompletedProcess[str],
    workdir: Path,
    keep_workdir: bool,
    runtime: str,
) -> dict:
    stdout = result.stdout[-4000:]
    stderr = result.stderr[-4000:]
    passed = result.returncode == 0 and (
        "FAIL=0" in result.stdout
        or (" passed" in result.stdout and "failed" not in result.stdout.lower())
        or "PASSED" in result.stdout
    )
    record = {
        "id": problem_id,
        "lane": lane,
        "runtime": runtime,
        "status": "pass" if passed else "fail",
        "seed": EVAL_SEED,
        "returncode": result.returncode,
        "stdout_tail": stdout,
        "stderr_tail": stderr,
    }
    # Coordinator-only capture; worker feedback is filtered separately.
    if os.environ.get("CVDP_CAPTURE_FULL_OUTPUT") == "1":
        record["stdout_full"] = result.stdout
        record["stderr_full"] = result.stderr
        record.update(capture_sim_logs(workdir))
    if keep_workdir or not passed:
        record["workdir"] = str(workdir)
    if passed and not keep_workdir:
        shutil.rmtree(workdir, ignore_errors=True)
    return record


def evaluate_one_osvb_docker(lane: str, problem: dict, entry: dict, keep_workdir: bool = False) -> dict:
    candidate = candidate_path(lane, problem)
    if not candidate.exists():
        return {"id": problem["id"], "status": "missing", "candidate": str(candidate)}

    try:
        source_sv = candidate if lane == "direct-verilog" else build_arch(problem, candidate)
    except subprocess.CalledProcessError as exc:
        return {
            "id": problem["id"],
            "lane": lane,
            "runtime": "osvb-docker",
            "status": "build_fail",
            "returncode": exc.returncode,
        }

    harness_files = entry["harness"]["files"]
    env_vars = parse_env(harness_files.get("src/.env", ""))
    top = problem["toplevel"]

    workdir = Path(tempfile.mkdtemp(prefix=f"cvdp_{problem['id']}_osvb_"))
    try:
        copy_harness_and_rtl(workdir, harness_files, candidate, source_sv, lane, problem["id"], top, env_vars)
        for py in (workdir / "src").glob("*.py"):
            patch_python_harness_osvb(py, problem["id"])
            py.write_text(inject_input_init(py.read_text(), input_ports_of(source_sv, top)))
            if EVAL_SEED is not None:
                py.write_text(inject_seed(py.read_text(), EVAL_SEED))
        (workdir / "rundir").mkdir(exist_ok=True)

        # Diagnostic-only waveform forcing. Some CVDP runners check WAVE while
        # others check WAVES, so drive both when CVDP_FORCE_WAVE is set.
        wave_env = "1" if os.environ.get("CVDP_FORCE_WAVE") else env_vars.get("WAVE", env_vars.get("WAVES", "False"))
        docker_env = {
            "SIM": "icarus",
            "TOPLEVEL": top,
            "MODULE": env_vars.get("MODULE", "test_runner"),
            "TOPLEVEL_LANG": env_vars.get("TOPLEVEL_LANG", "verilog"),
            "VERILOG_SOURCES": env_vars.get("VERILOG_SOURCES", f"/code/rtl/{top}.sv"),
            "WAVE": wave_env,
            "WAVES": wave_env,
            "PYTHONPATH": env_vars.get("PYTHONPATH", "/src"),
        }
        if "RANDOM_SEED" in env_vars:
            docker_env["RANDOM_SEED"] = env_vars["RANDOM_SEED"]
        if EVAL_SEED is not None:
            docker_env["COCOTB_RANDOM_SEED"] = str(EVAL_SEED)
            docker_env["RANDOM_SEED"] = str(EVAL_SEED)

        image = os.environ.get("CVDP_OSVB_IMAGE", DEFAULT_OSVB_IMAGE)
        platform = os.environ.get("CVDP_DOCKER_PLATFORM", DEFAULT_DOCKER_PLATFORM)
        cmd = ["docker", "run", "--rm", "-i", "--platform", platform]
        for key, value in docker_env.items():
            cmd.extend(["-e", f"{key}={value}"])
        cmd.extend(
            [
                "-v",
                f"{workdir / 'src'}:/src:ro",
                "-v",
                f"{workdir / 'rtl'}:/code/rtl:ro",
                "-v",
                f"{workdir / 'rundir'}:/code/rundir",
                "-w",
                "/code/rundir",
                image,
                "pytest",
                "-s",
                "--log-cli-level=INFO",
                "-o",
                "cache_dir=/code/rundir/.cache",
                "/src/test_runner.py",
                "-v",
            ]
        )
        result = run_with_process_group(
            cmd,
            cwd=ROOT,
            env=os.environ.copy(),
            timeout=int(os.environ.get("CVDP_EVALUATOR_TIMEOUT_SEC", DEFAULT_EVALUATOR_TIMEOUT_SEC)),
        )
        return result_record(
            lane=lane,
            problem_id=problem["id"],
            result=result,
            workdir=workdir,
            keep_workdir=keep_workdir,
            runtime="osvb-docker",
        )
    except subprocess.TimeoutExpired:
        return {"id": problem["id"], "lane": lane, "runtime": "osvb-docker", "status": "timeout", "workdir": str(workdir), **capture_sim_logs(workdir)}
    except subprocess.CalledProcessError as exc:
        return {"id": problem["id"], "lane": lane, "runtime": "osvb-docker", "status": "build_fail", "returncode": exc.returncode}


def evaluate_one(lane: str, problem: dict, entry: dict, keep_workdir: bool = False) -> dict:
    candidate = candidate_path(lane, problem)
    if not candidate.exists():
        return {"id": problem["id"], "status": "missing", "candidate": str(candidate)}

    try:
        source_sv = candidate if lane == "direct-verilog" else build_arch(problem, candidate)
    except subprocess.CalledProcessError as exc:
        return {
            "id": problem["id"],
            "lane": lane,
            "runtime": "local-cocotb192",
            "status": "build_fail",
            "returncode": exc.returncode,
        }

    harness_files = entry["harness"]["files"]
    env_vars = parse_env(harness_files.get("src/.env", ""))
    top = problem["toplevel"]
    module = env_vars.get("MODULE", "test_runner")

    workdir = Path(tempfile.mkdtemp(prefix=f"cvdp_{problem['id']}_"))
    try:
        copy_harness_and_rtl(workdir, harness_files, candidate, source_sv, lane, problem["id"], top, env_vars)

        for py in (workdir / "src").glob("*.py"):
            patch_python_harness(py, problem["id"])
            py.write_text(inject_input_init(py.read_text(), input_ports_of(source_sv, top)))
            if EVAL_SEED is not None:
                py.write_text(inject_seed(py.read_text(), EVAL_SEED))
        prepare_runner_main(workdir / "src" / "test_runner.py")

        env = os.environ.copy()
        env.update(
            {
                "SIM": "icarus",
                "TOPLEVEL": top,
                "MODULE": module,
                "TOPLEVEL_LANG": env_vars.get("TOPLEVEL_LANG", "verilog"),
                "VERILOG_SOURCES": str(workdir / "rtl" / f"{top}.sv"),
                "WAVES": "0",
                "COCOTB_RESULTS_FILE": str(workdir / "results.xml"),
            }
        )
        if "RANDOM_SEED" in env_vars:
            env.setdefault("RANDOM_SEED", env_vars["RANDOM_SEED"])
        if EVAL_SEED is not None:
            env["COCOTB_RANDOM_SEED"] = str(EVAL_SEED)
            env["RANDOM_SEED"] = str(EVAL_SEED)

        runner = workdir / "src" / "test_runner.py"
        if not runner.exists():
            return {"id": problem["id"], "status": "unsupported_harness", "workdir": str(workdir)}

        result = run_with_process_group(
            [cocotb_python(), str(runner)],
            cwd=workdir / "src",
            env=env,
            timeout=int(os.environ.get("CVDP_EVALUATOR_TIMEOUT_SEC", DEFAULT_EVALUATOR_TIMEOUT_SEC)),
        )
        return result_record(
            lane=lane,
            problem_id=problem["id"],
            result=result,
            workdir=workdir,
            keep_workdir=keep_workdir,
            runtime="local-cocotb192",
        )
    except subprocess.TimeoutExpired:
        return {"id": problem["id"], "lane": lane, "status": "timeout", "workdir": str(workdir), **capture_sim_logs(workdir)}
    except subprocess.CalledProcessError as exc:
        return {"id": problem["id"], "lane": lane, "status": "build_fail", "returncode": exc.returncode}
    finally:
        # Passing runs are removed above. Failing runs are preserved for
        # diagnosis unless the failure occurred before a useful workdir existed.
        pass


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--lane", choices=["direct-verilog", "arch"], required=True)
    ap.add_argument("--problem")
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--jsonl", type=Path, default=Path(os.environ.get("CVDP_JSONL", DEFAULT_JSONL)))
    ap.add_argument("--manifest", type=Path, default=DEFAULT_MANIFEST)
    ap.add_argument("--keep-workdir", action="store_true")
    ap.add_argument("--runtime", choices=["local", "osvb-docker"], default=os.environ.get("CVDP_EVAL_RUNTIME", "local"))
    ap.add_argument("--seed", type=int, default=(int(os.environ["CVDP_RANDOM_SEED"]) if os.environ.get("CVDP_RANDOM_SEED") else None),
                    help="make every random draw of the harness a function of this seed (README: deterministic-seed shim)")
    args = ap.parse_args()
    global EVAL_SEED
    EVAL_SEED = args.seed

    if args.runtime == "local":
        check_cocotb_version(cocotb_python())

    manifest = json.loads(args.manifest.read_text())
    entries = load_jsonl(args.jsonl.expanduser())
    problems = manifest["problems"]
    if args.problem:
        problems = [p for p in problems if p["id"] == args.problem]
        if not problems:
            raise SystemExit(f"problem not in manifest: {args.problem}")
    elif not args.all:
        raise SystemExit("pass --problem ID or --all")

    evaluate = evaluate_one_osvb_docker if args.runtime == "osvb-docker" else evaluate_one
    results = [evaluate(args.lane, p, entries[p["id"]], args.keep_workdir) for p in problems]
    passed = sum(1 for r in results if r["status"] == "pass")
    for r in results:
        print(json.dumps(r))
    print(json.dumps({"lane": args.lane, "total": len(results), "passed": passed, "failed": len(results) - passed}))
    return 0 if passed == len(results) else 1


if __name__ == "__main__":
    raise SystemExit(main())

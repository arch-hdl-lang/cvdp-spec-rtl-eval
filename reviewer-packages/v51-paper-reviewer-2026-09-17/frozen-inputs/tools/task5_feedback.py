"""Full evaluator output with only black-box source exclusions; no length cap."""
import re

_EXCEPTION = re.compile(r"^(?:E\s+)?(?:[\w.]+(?:Error|Exception)|SystemExit|KeyboardInterrupt|Timeout)(?::(?:\s|$)|$)")


def simulation_feedback(record: dict) -> str:
    """Keep stdout/stderr in order, excluding traceback and pytest source blocks.

    Seed/shim/path scrubbing is applied by the driver. No runtime whitelist,
    truncation, or deduplication is used. Full raw records remain coordinator-only.
    """
    sections = []
    streams = [(stream.upper(), record.get(stream + "_full", record.get(stream + "_tail", "")) or "")
               for stream in ("stdout", "stderr")]
    streams.extend(("SIM.LOG", log["text"]) for log in record.get("sim_logs_full", []))
    for stream, text in streams:
        lines = []
        traceback = False
        pytest_source = False
        for line in text.splitlines():
            stripped = line.strip()
            if stripped.startswith("Traceback (") or stripped.startswith('File "'):
                traceback = True
                continue
            if _EXCEPTION.match(stripped):
                lines.append(line)
                traceback = False
                continue
            if stripped.startswith("===") and "FAILURES" in stripped:
                pytest_source = True
                lines.append(line)
                continue
            if pytest_source and (stripped.startswith("---") or stripped.startswith("===")):
                pytest_source = False
            if pytest_source:
                if stripped.startswith("E "):
                    lines.append(line)
                continue
            if traceback:
                continue
            if stripped.startswith(("def ", "assert ", "raise ", ">")):
                continue
            lines.append(line)
        if lines:
            sections.append(stream.upper() + ":\n" + "\n".join(lines))
    return "\n\n".join(sections)

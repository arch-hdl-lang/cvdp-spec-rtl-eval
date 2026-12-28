from pathlib import Path
import sqlite3, json, os

def preserve_logs(profile, destination):
    profile, destination = Path(profile), Path(destination)
    destination.mkdir(mode=0o700, parents=True, exist_ok=True)
    records = []
    for source in profile.glob("logs_*.sqlite"):
        target = destination / source.name
        try:
            fd = os.open(target, os.O_CREAT | os.O_WRONLY | os.O_TRUNC, 0o600)
            os.close(fd)
            with sqlite3.connect(f"file:{source}?mode=ro", uri=True) as src:
                with sqlite3.connect(target) as dst:
                    src.backup(dst)
            records.append({"file": source.name, "saved": True})
        except Exception as exc:
            records.append({"file": source.name, "saved": False, "error": type(exc).__name__})
    (destination / "manifest.json").write_text(json.dumps(records, indent=2) + "\n")
    return records

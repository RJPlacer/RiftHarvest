"""Run the project-local RTK compressor with local history and recovery storage."""
from pathlib import Path
import os
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
RTK = ROOT / ".tools/rtk/rtk.exe"


def main():
    if not RTK.exists():
        raise SystemExit("RTK is missing. See docs/RTK.md for the pinned Windows release.")
    env = os.environ.copy()
    env.update({
        "RTK_DB_PATH": str(RTK.parent / "history.db"),
        "RTK_RECALL_DB": str(RTK.parent / "recall.db"),
        "RTK_TELEMETRY_DISABLED": "1",
        "RTK_SUPPRESS_HOOK_WARNING": "1",
        "NO_COLOR": "1",
        "PYTHONUTF8": "1",
    })
    result = subprocess.run([str(RTK), *sys.argv[1:]], cwd=ROOT, env=env)
    return result.returncode


if __name__ == "__main__":
    raise SystemExit(main())

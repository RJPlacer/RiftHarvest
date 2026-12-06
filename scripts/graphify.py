"""Project-local Graphify launcher. Code analysis only; no AI backends or uploads."""
from pathlib import Path
import os
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
PYTHON = ROOT / ".tools/graphify-env/Scripts/python.exe"
SOURCE = ROOT / ".tools/graphify-source"
REPOSITORY = "https://github.com/Graphify-Labs/graphify.git"
REVISION = "0d369afe6710eb9dd22366fcca1ee28024083235"


def run(args, *, executable=PYTHON):
    env = os.environ.copy()
    env.update({
        "GRAPHIFY_BACKEND": "none",
        "GRAPHIFY_QUERY_LOG_DISABLE": "1",
        "GRAPHIFY_OUT": "graphify-out",
        "PYTHONUTF8": "1",
    })
    subprocess.run([str(executable), *map(str, args)], cwd=ROOT, env=env, check=True)


def main():
    args = sys.argv[1:]
    if not args:
        print('Usage: python scripts/graphify.py setup|build|query "question"|path A B|explain NAME')
        return
    command = args.pop(0)
    if command == "setup":
        if not SOURCE.exists():
            subprocess.run(["git", "clone", "--branch", "v8", REPOSITORY, str(SOURCE)], cwd=ROOT, check=True)
        remote = subprocess.check_output(["git", "-C", str(SOURCE), "remote", "get-url", "origin"], text=True).strip()
        if remote != REPOSITORY:
            raise SystemExit("Unexpected tool repository; refusing to change it.")
        subprocess.run(["git", "-C", str(SOURCE), "checkout", "--detach", REVISION], check=True)
        if not PYTHON.exists():
            run(["-m", "venv", str(PYTHON.parents[1])], executable=sys.executable)
        run(["-m", "pip", "install", "--disable-pip-version-check", "--cache-dir", ROOT / ".tools/pip-cache", SOURCE])
        return
    if not PYTHON.exists():
        raise SystemExit("Graphify is not installed here. Run python scripts/graphify.py setup first.")
    if command == "build":
        run(["-m", "graphify", "extract", "src", "--code-only", "--out", "."])
        run(["-m", "graphify", "cluster-only", "."])
    elif command in {"query", "path", "explain"}:
        run(["-m", "graphify", command, *args, "--graph", ROOT / "graphify-out/graph.json"])
    elif command == "version":
        run(["-m", "graphify", "--version"])
    else:
        raise SystemExit("Unknown command: " + command)


if __name__ == "__main__":
    main()

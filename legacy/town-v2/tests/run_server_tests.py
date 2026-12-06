r"""Run the actual server script in the Luau service fixture, with no game changes.

Optional developer check: python tests/run_server_tests.py --luau C:\path\luau.exe
Requires Python 3 and the official Luau CLI; neither is needed to play the place.
"""
import argparse
from pathlib import Path
import subprocess
import sys


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--luau", default="luau", help="Path to official Luau CLI")
    args = parser.parse_args()
    tests = Path(__file__).resolve().parent
    source = (tests.parent / "src/server/Main.server.luau").read_text(encoding="utf-8")
    fixture = (tests / "server.fixture.luau").read_text(encoding="utf-8")
    marker = "--[[SERVER_SOURCE]]"
    assert fixture.count(marker) == 1, "Fixture must have exactly one source marker"
    generated = tests / ".server-test.generated.luau"
    if generated.exists():
        raise SystemExit(f"Refusing to replace existing temporary file: {generated}")
    try:
        generated.write_text(fixture.replace(marker, source), encoding="utf-8")
        return subprocess.run([args.luau, str(generated)], cwd=tests.parent, check=False).returncode
    except FileNotFoundError:
        print("Luau CLI not found. Supply --luau with its executable path.", file=sys.stderr)
        return 2
    finally:
        generated.unlink(missing_ok=True)


if __name__ == "__main__":
    raise SystemExit(main())

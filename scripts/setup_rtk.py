"""Restore the pinned official Windows RTK OSS binary; no global installation."""
from pathlib import Path
import hashlib
import io
import json
import urllib.request
import zipfile

ROOT = Path(__file__).resolve().parents[1]
manifest = json.loads((ROOT / "rtk-tool.json").read_text())
folder = ROOT / ".tools/rtk"
binary = folder / "rtk.exe"
if binary.exists():
    if hashlib.sha256(binary.read_bytes()).hexdigest() != manifest["binary_sha256"]:
        raise SystemExit("Existing RTK differs from the pinned binary; refusing to replace it.")
    print("Pinned RTK is already installed.")
else:
    url = manifest["archive_url"]
    if not url.startswith("https://github.com/rtk-ai/rtk/releases/download/"):
        raise SystemExit("Unexpected RTK download origin.")
    data = urllib.request.urlopen(url, timeout=60).read()
    if hashlib.sha256(data).hexdigest() != manifest["archive_sha256"]:
        raise SystemExit("RTK archive checksum mismatch.")
    folder.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(io.BytesIO(data)) as archive:
        for member in archive.infolist():
            if member.is_dir():
                continue
            target = folder / Path(member.filename).name
            if target.exists():
                raise SystemExit("Refusing to replace existing tool file: " + str(target))
            target.write_bytes(archive.read(member))
    if hashlib.sha256(binary.read_bytes()).hexdigest() != manifest["binary_sha256"]:
        raise SystemExit("Extracted RTK binary checksum mismatch.")
    print("Pinned RTK OSS installed locally.")

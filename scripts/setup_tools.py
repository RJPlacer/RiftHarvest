"""Restore project-local Windows x64 tools from pinned official releases. No PATH/registry changes."""
from pathlib import Path, PurePosixPath
import urllib.request,zipfile,io,hashlib,json
ROOT=Path(__file__).resolve().parents[1]
TOOLS=ROOT/'.tools'; TOOLS.mkdir(exist_ok=True)
releases={
 'rojo':'https://github.com/rojo-rbx/rojo/releases/download/v7.7.1/rojo-7.7.1-windows-x86_64.zip',
 'luau':'https://github.com/luau-lang/luau/releases/download/0.749/luau-windows.zip',
 'rokit':'https://github.com/rojo-rbx/rokit/releases/download/v1.2.0/rokit-1.2.0-windows-x86_64.zip',
 'stylua':'https://github.com/JohnnyMorganz/StyLua/releases/download/v2.6.0/stylua-windows-x86_64.zip',
 'selene':'https://github.com/Kampfkarren/selene/releases/download/0.33.0/selene-0.33.0-windows.zip',
 'luau-lsp':'https://github.com/JohnnyMorganz/luau-lsp/releases/download/1.70.1/luau-lsp-win64.zip',
}
manifest=[]
for name,url in releases.items():
    if (TOOLS/(name+'.exe')).exists():
        print('Retaining existing tool:',name); continue
    with zipfile.ZipFile(io.BytesIO(urllib.request.urlopen(url,timeout=60).read())) as z:
        for info in z.infolist():
            if info.filename.endswith('.exe'):
                dest=TOOLS/PurePosixPath(info.filename).name
                if dest.exists(): continue
                dest.write_bytes(z.read(info))
                manifest.append({'file':dest.name,'source':url,'sha256':hashlib.sha256(dest.read_bytes()).hexdigest()})
    print('Downloaded',name)
defs=TOOLS/'roblox.d.luau'
if not defs.exists():
    defs.write_bytes(urllib.request.urlopen('https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/1.70.1/scripts/globalTypes.d.luau',timeout=60).read())
if manifest:
    log=TOOLS/'downloads.jsonl'
    with log.open('a') as f:
        for row in manifest: f.write(json.dumps(row)+'\n')
print('Tools ready. Run python scripts/check.py. Studio/plugin/editor installs are separate.')

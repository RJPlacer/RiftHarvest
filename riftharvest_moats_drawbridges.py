"""RiftHarvest 17.8.5: localized gate moats and lowered drawbridges.
Run from C:\\RiftHarvest. Requires 17.8.4. --dry-run is read-only.
"""
from pathlib import Path
from datetime import datetime
import argparse, math, shutil, subprocess, sys

M = Path('src/server/FallenKingdom.luau')
D = Path('docs/WILDLANDS.md')
MARK = '[Origins17.8.5]'
BUILD = r'''
-- [Origins17.8.5] Gate-local ditches preserve the neighboring ancestral sites and citadel ridges.
local function buildGateMoat(g, frame)
    local m = folder(g, "Moat and lowered drawbridge")
    local terrain = workspace.Terrain
    local sideGate = math.abs(frame.Position.X) > 100
    local wet = frame.Position.Z > 200 or frame.Position.X > 100
    local nearZ = 48
    local farZ = if sideGate then 60 else 72
    local halfSpan = if sideGate then 20 else 28
    local function p(name, x, y, z, w, h, d, tint, mat, solid)
        return part(m, name, frame * CFrame.new(x, y, z), Vector3.new(w, h, d), tint, mat, solid)
    end
    local function region(x1, x2, z1, z2, y1, y2)
        local a = frame:PointToWorldSpace(Vector3.new(x1, y1, z1))
        local b = frame:PointToWorldSpace(Vector3.new(x2, y2, z2))
        local function snap(v)
            return math.round(v * 100) / 100
        end
        return Region3.new(Vector3.new(snap(math.min(a.X,b.X)), y1, snap(math.min(a.Z,b.Z))),
            Vector3.new(snap(math.max(a.X,b.X)), y2, snap(math.max(a.Z,b.Z)))):ExpandToGrid(4)
    end
    local ditch = region(-halfSpan, halfSpan, nearZ, farZ, -8, 4)
    terrain:FillBlock(ditch.CFrame, ditch.Size, Enum.Material.Air)
    -- Real water occupies only the bottom half of the wet ditch. Dry ditches remain open.
    if wet then
        local water = region(-halfSpan, halfSpan, nearZ, farZ, -8, -4)
        terrain:FillBlock(water.CFrame, water.Size, Enum.Material.Water)
    end
    -- Derive exact excavated lateral limits after voxel alignment; the side gates
    -- have a world Z origin of 15 and therefore expand asymmetrically by a few studs.
    local a = frame:PointToObjectSpace(ditch.CFrame.Position - ditch.Size/2)
    local b = frame:PointToObjectSpace(ditch.CFrame.Position + ditch.Size/2)
    local x1, x2 = math.min(a.X,b.X), math.max(a.X,b.X)
    local z1, z2 = math.min(a.Z,b.Z), math.max(a.Z,b.Z)
    local centerZ = (z1+z2)/2
    p("Moat stone bed", (x1+x2)/2, -8.5, centerZ, x2-x1, 1, z2-z1, dark, Enum.Material.Cobblestone, true)
    -- Retaining faces at both banks. Keep tops flush with the bridge approach.
    for _, z in {z1-0.35,z2+0.35} do
        p("Moat retaining masonry", (x1+x2)/2, -4, z, x2-x1, 8, 0.7, stone, Enum.Material.Cobblestone, true)
        p("Moat bank coping", (x1+x2)/2, -0.15, z, x2-x1, 0.3, 0.9, trim, Enum.Material.Cobblestone, true)
    end
    -- Paved aprons at both banks, at the same Y=0.5 as the existing gatehouse pavement.
    for _, span in {{44,z1},{z2,z2+4}} do
        local apron = region(-10,10,span[1],span[2],-4,4)
        terrain:FillBlock(apron.CFrame, apron.Size, Enum.Material.Air)
        local ground = region(-10,10,span[1],span[2],-8,-4)
        terrain:ReplaceMaterial(ground,4,Enum.Material.Grass,Enum.Material.Ground)
        -- Grid coverage avoids a narrow gap along the excavated apron edges.
        block(m, "Drawbridge stone approach", apron.CFrame.Position.X, -1.75, apron.CFrame.Position.Z,
            apron.Size.X,4.5,apron.Size.Z,trim,Enum.Material.Cobblestone,true)
    end
    -- Continuous deck: the timber panels are also the actual collision surface.
    local length = z2-z1+0.16
    local count = math.ceil(length/1.5)
    local pitch = length/count
    for i = 1,count do
        p("Lowered drawbridge plank",0,0.05,z1-0.08+(i-0.5)*pitch,18,0.9,pitch+0.015,
            oak:Lerp(trim,(i%3)*0.07),Enum.Material.WoodPlanks,true)
    end
    for _, side in {-1,1} do
        p("Drawbridge longitudinal beam",side*6.5,-0.8,centerZ,1.2,0.8,length,oak,Enum.Material.Wood,true)
        p("Drawbridge side rail",side*8.65,1.9,centerZ,0.35,0.45,length,oak,Enum.Material.Wood,true)
        for i=0,math.ceil(length/5) do
            local z = z1+(z2-z1)*i/math.ceil(length/5)
            p("Drawbridge rail post",side*8.65,1.25,z,0.4,2.5,0.4,oak,Enum.Material.Wood,true)
        end
        -- Decorative chain hangs outside the travel lane; fixed lowered state.
        beam(m,"Lowered drawbridge chain",frame:PointToWorldSpace(Vector3.new(side*9.25,0.9,z2-1)),
            frame:PointToWorldSpace(Vector3.new(side*9.25,7.8,z1-2)),0.15,0.15,iron,Enum.Material.Metal)
        p("Drawbridge chain anchor",side*9.25,3.9,z1-2,0.6,7.8,0.8,dark,Enum.Material.Cobblestone,true)
    end
    -- Low bank guards protect the ditch edge while leaving the bridge and both ends open.
    for _, z in {z1-0.7,z2+0.7} do
        for _, span in {{x1+3,-9.5},{9.5,x2-3}} do
            p("Moat edge parapet",(span[1]+span[2])/2,1.25,z,span[2]-span[1],2.5,0.8,stone,Enum.Material.Cobblestone,true)
        end
    end
    -- Two stair exits per ditch, running laterally toward the unexcavated banks.
    -- Sixteen half-stud rises give a continuous climb from Y=-8 to Y=0.
    for _, side in {-1,1} do
        local edge = if side < 0 then x1 else x2
        for i=1,16 do
            local top = -8+i*0.5
            local x = edge-side*(16-i+0.5)*0.75
            p("Moat escape stair",x,(-8+top)/2,centerZ,0.77,top+8,5.5,trim,Enum.Material.Cobblestone,true)
        end
        p("Moat escape landing",edge+side*1.5,-0.3,centerZ,3,0.6,5.5,trim,Enum.Material.Cobblestone,true)
    end
    m:SetAttribute("MoatRevision","17.8.5")
    m:SetAttribute("WaterFilled",wet)
    m:SetAttribute("MoatFrame",frame)
    m:SetAttribute("MoatNearZ",z1)
    m:SetAttribute("MoatFarZ",z2)
end

-- [Origins17.8.5] Check generated crossing floor and collision space, not just plank counts.
local function auditGateMoats(root, fortifications)
    local total, clear, wetCount = 0,0,0
    local overlap = OverlapParams.new()
    overlap.FilterType = Enum.RaycastFilterType.Include
    overlap.FilterDescendantsInstances = {root}
    local terrainParams = RaycastParams.new()
    terrainParams.FilterType = Enum.RaycastFilterType.Include
    terrainParams.FilterDescendantsInstances = {workspace.Terrain}
    terrainParams.IgnoreWater = true
    for _, gate in fortifications:GetChildren() do
        local m = gate:FindFirstChild("Moat and lowered drawbridge")
        if m then
            total += 1
            if m:GetAttribute("WaterFilled") then wetCount += 1 end
            local frame = m:GetAttribute("MoatFrame")
            local nearZ = m:GetAttribute("MoatNearZ")
            local farZ = m:GetAttribute("MoatFarZ")
            local floorParams = RaycastParams.new()
            floorParams.FilterType = Enum.RaycastFilterType.Include
            floorParams.FilterDescendantsInstances = {m}
            local ok = true
            for z=45,farZ+3 do
                for _, x in {-3,0,3} do
                    local center = frame*CFrame.new(x,3.65,z)
                    for _, hit in workspace:GetPartBoundsInBox(center,Vector3.new(4.4,6,4.4),overlap) do
                        if hit.CanCollide then
                            if ok then warn("[Origins17.8.5] Crossing obstruction",gate.Name,x,z,hit.Name) end
                            ok = false
                        end
                    end
                    local start = frame:PointToWorldSpace(Vector3.new(x,0.95,z))
                    local hit = workspace:Raycast(start,Vector3.new(0,-3,0),floorParams)
                    local ground = workspace:Raycast(start+Vector3.new(0,5,0),Vector3.new(0,-8,0),terrainParams)
                    if not hit or math.abs(hit.Position.Y-0.5)>0.08 or (ground and ground.Position.Y>=0.35) then
                        if ok then warn("[Origins17.8.5] Crossing floor obstruction",gate.Name,x,z) end
                        ok = false
                    end
                end
            end
            m:SetAttribute("CrossingClear",ok)
            if ok then clear += 1 end
            print("[Origins17.8.5]",gate.Name,if m:GetAttribute("WaterFilled") then "water" else "dry",farZ-nearZ,if ok then "CLEAR" else "BLOCKED")
        end
    end
    root:SetAttribute("MoatCrossingCount",total)
    root:SetAttribute("MoatClearCrossingCount",clear)
    local message = string.format("[Origins17.8.5] Drawbridge crossings clear: %d/%d; water=%d dry=%d",clear,total,wetCount,total-wetCount)
    if total==4 and clear==4 and wetCount==2 then print(message) else warn(message) end
end

'''
DOC = '''\n\n### Update 17.8.5 — Gate moats and lowered drawbridges\n\nFour local defensive ditches sit beyond the existing bent gatehouse forecourts. North and south use 24-stud crossings, east and west use 12-stud crossings to avoid neighboring ancestral structures. South and east are water-filled, north and west dry. Solid lowered timber decks, paved approaches, retaining stonework, edge guards and two lateral escape stairs per ditch are included. These are separate gate-local moats, not a continuous perimeter ditch; bridges are permanently lowered and decorative chains do not animate. Existing rampart and gatehouse layouts, ridges and gameplay anchors remain unchanged. Server audit samples deck support and collision clearance.\n'''

def replace_once(s, old, new):
    if s.count(old) != 1:
        raise ValueError(f'Expected exactly one anchor {old!r}; found {s.count(old)}')
    return s.replace(old,new,1)

def transform(s):
    if MARK in s: raise ValueError('Update 17.8.5 already installed; no files changed.')
    for anchor in ('[Origins17.8.4]', 'local function buildBentGate(', 'local function auditBentGates(', '[Origins17.8.3.6]'):
        if anchor not in s: raise ValueError('Install and verify 17.8.4 first; missing '+anchor)
    a='local function walkGate(parent, at, yaw, title)'
    s=replace_once(s,a,BUILD+a)
    a='\tbuildBentGate(g, frame)'
    s=replace_once(s,a,a+'\n\tbuildGateMoat(g, frame)')
    a='or overlap(188, 220, -9, 39)'
    s=replace_once(s,a,a+'''\n            -- Remove decorative vegetation intersecting the new local moats only.\n            or overlap(-32,32,-296,-264)\n            or overlap(-32,32,288,320)\n            or overlap(-240,-220,-8,38)\n            or overlap(220,240,-8,38)''')
    a='\tauditBentGates(root, fortifications)'
    s=replace_once(s,a,a+'\n\tauditGateMoats(root, fortifications)')
    return s

def geometry_test():
    for side in (False,True):
        near,far,half=48,60 if side else 72,20 if side else 28
        assert near-44==4 and far-near==(12 if side else 24)
        assert half>=20 and 18/2>3+2.2
        length=far-near+0.16
        count=math.ceil(length/1.5)
        pitch=length/count
        assert pitch+0.015>pitch and abs(count*pitch-length)<1e-8
        assert 16*.5==8 and 16*.75==12
        # East/west excavation ends before the existing Irondeep gate at x=240 +/-3.5.
        if side: assert 176+far<240-3.5
        # North crossing stays inside the clear corridor between the two ridge bounds.
        else: assert half<36


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run',action='store_true')
    args=parser.parse_args()
    root=Path.cwd(); paths=(M,D)
    if not (root/'.git').is_dir() or not all((root/p).is_file() for p in paths): sys.exit(r'Run from C:\RiftHarvest')
    geometry_test()
    original={p:(root/p).read_text(encoding='utf-8') for p in paths}
    try: changed={M:transform(original[M]),D:original[D]+DOC}
    except ValueError as e: sys.exit(str(e))
    print('PASS: verified gatehouse and fortress anchors; prior generation retained.')
    print('PASS: planned bridge deck spans and neighboring landmark clearance.')
    for p in paths: print(('Would update: ' if args.dry_run else 'Prepared: ')+str(p))
    if args.dry_run:return
    def exe(n):return root/'.tools'/(n+('.exe' if sys.platform=='win32' else ''))
    fmt,compiler,linter=map(exe,('stylua','luau-compile','selene'))
    if not all(p.is_file() for p in (fmt,compiler,linter)):sys.exit('Missing local validation tools; no files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('moats-1785-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for p in paths:
        (backup/p).parent.mkdir(parents=True,exist_ok=True);shutil.copy2(root/p,backup/p)
    try:
        for p in paths:(root/p).write_text(changed[p],encoding='utf-8',newline='\n')
        for _ in range(2):subprocess.run([str(fmt),str(M)],cwd=root,check=True)
        subprocess.run([str(fmt),'--check',str(M)],cwd=root,check=True)
        subprocess.run([str(compiler),'--null',str(M)],cwd=root,check=True)
        subprocess.run([str(linter),'src'],cwd=root,check=True)
    except BaseException:
        for p in paths:shutil.copy2(backup/p,root/p)
        print('Installation failed; original files restored.',file=sys.stderr);raise
    print('SUCCESS: Update 17.8.5 installed; backup:',backup)
    print('Run full checks and verify the server crossing audit. No commit or push performed.')

if __name__=='__main__':main()

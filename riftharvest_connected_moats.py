"""Update 17.8.5.1: replace gate-local ponds with one connected defensive ditch.
Requires installed 17.8.5. Run from repository root. --dry-run is read-only.
"""
from pathlib import Path
from datetime import datetime
import argparse, math, re, shutil, subprocess, sys
M=Path('src/server/FallenKingdom.luau')
D=Path('docs/WILDLANDS.md')
MARK='[Origins17.8.5.1]'
# Grid-aligned rectangles; coordinates are world X/Z. Corner and transition overlaps
# form a single ring, with a dry northern shelf and wet remaining perimeter.
RECTS=[]
def rect(x1,x2,z1,z2): RECTS.append((x1,x2,z1,z2))
for sign in (-1,1):
    def side(a,b,z1,z2): rect(min(sign*a,sign*b),max(sign*a,sign*b),z1,z2)
    if sign<0:
        side(196,228,-256,-92); side(192,228,-92,-80)
        side(192,200,-80,-20); side(192,236,-20,-12)
    else:
        side(196,228,-256,-24); side(208,236,-24,-12)
    side(224,236,-12,44); side(208,236,44,56); side(196,228,56,296)
rect(-228,-40,-256,-240); rect(40,228,-256,-240)
rect(-40,-24,-284,-248); rect(24,40,-284,-248); rect(-24,24,-296,-268)
rect(-228,-40,264,296); rect(40,228,264,296)
rect(-40,-24,276,312); rect(24,40,276,312); rect(-24,24,292,320)
# Transition bands touch along a shared edge with a positive-width channel opening.
BUILD=r'''
-- [Origins17.8.5.1] One connected perimeter ditch, widened around each offset gate.
local moatRects = {
__RECTS__
}
local function moatOverlaps(x1,x2,z1,z2)
    for _, r in moatRects do
        if x2 > r[1] and x1 < r[2] and z2 > r[3] and z1 < r[4] then return true end
    end
    return false
end
local function moatCell(x,z)
    return moatOverlaps(x,x+4,z,z+4)
end
local function buildGateMoat(g, frame)
    local m = folder(g, "Moat and lowered drawbridge")
    local sideGate = math.abs(frame.Position.X) > 100
    local nearZ, farZ = 48, if sideGate then 60 else 76
    local offset = -10 -- actual offset outer portal in buildBentGate
    local function p(name,x,y,z,w,h,d,tint,mat,solid)
        return part(m,name,frame*CFrame.new(x,y,z),Vector3.new(w,h,d),tint,mat,solid)
    end
    local function apron(x1,x2,z1,z2)
        local a = frame:PointToWorldSpace(Vector3.new(x1,-4,z1))
        local b = frame:PointToWorldSpace(Vector3.new(x2,4,z2))
        local function snap(v) return math.round(v*100)/100 end
        local region = Region3.new(Vector3.new(snap(math.min(a.X,b.X)),-4,snap(math.min(a.Z,b.Z))),
            Vector3.new(snap(math.max(a.X,b.X)),4,snap(math.max(a.Z,b.Z)))):ExpandToGrid(4)
        workspace.Terrain:FillBlock(region.CFrame,region.Size,Enum.Material.Air)
        block(m,"Drawbridge stone approach",region.CFrame.Position.X,-1.75,region.CFrame.Position.Z,
            region.Size.X,4.5,region.Size.Z,trim,Enum.Material.Cobblestone,true)
    end
    apron(-20,0,44,nearZ)
    apron(-16,-4,farZ,farZ+4)
    apron(-16,8,farZ+4,farZ+16)
    local length = farZ-nearZ+0.12
    local count = math.ceil(length/1.4)
    local pitch = length/count
    for i=1,count do
        p("Lowered drawbridge plank",offset,0.05,nearZ-0.06+(i-0.5)*pitch,18,0.9,pitch+0.012,
            oak:Lerp(trim,(i%3)*0.06),Enum.Material.WoodPlanks,true)
    end
    for _, side in {-1,1} do
        local x = offset+side*8.65
        p("Drawbridge longitudinal beam",offset+side*6,-0.95,(nearZ+farZ)/2,1.4,1.1,length,oak,Enum.Material.Wood,true)
        p("Drawbridge side rail",x,2.1,(nearZ+farZ)/2,0.35,0.45,length,oak,Enum.Material.Wood,true)
        for i=0,math.ceil(length/4) do
            local z=nearZ+(farZ-nearZ)*i/math.ceil(length/4)
            p("Drawbridge rail post",x,1.25,z,0.4,2.5,0.4,oak,Enum.Material.Wood,true)
        end
        -- Chain is decorative and anchored to a stone pier outside the approach lane.
        p("Drawbridge chain pier",offset+side*9.5,4,nearZ-2,1.1,8,1.1,stone,Enum.Material.Cobblestone,true)
        beam(m,"Lowered drawbridge chain",frame:PointToWorldSpace(Vector3.new(offset+side*9.5,8,nearZ-2)),
            frame:PointToWorldSpace(Vector3.new(offset+side*9.5,1,farZ-1)),0.16,0.16,iron,Enum.Material.Metal)
    end
    m:SetAttribute("MoatRevision","17.8.5.1")
    m:SetAttribute("MoatFrame",frame)
    m:SetAttribute("MoatNearZ",nearZ)
    m:SetAttribute("MoatFarZ",farZ)
end

-- Carve the union of the grid rectangles, not independent ponds. Merge adjacent cells
-- into strips; no ReadVoxels table iteration and no edits outside the trench.
local function buildPerimeterMoat(root, fortifications)
    local m=folder(fortifications,"Connected perimeter moat")
    local terrain=workspace.Terrain
    local function fill(x1,x2,z1,z2,y1,y2,mat)
        terrain:FillBlock(CFrame.new((x1+x2)/2,(y1+y2)/2,(z1+z2)/2),Vector3.new(x2-x1,y2-y1,z2-z1),mat)
    end
    local count=0
    for z=-296,316,4 do
        local x=-236
        while x<236 do
            if moatCell(x,z) then
                local a=x
                repeat x+=4 until x>=236 or not moatCell(x,z)
                count+=(x-a)/4
                -- Northern terrain is a dry rock cut at the mountain margin. Other
                -- segments stay below grade and receive native terrain water.
                fill(a,x,z,z+4,-12,if z < -240 then 128 else 4,Enum.Material.Air)
                fill(a,x,z,z+4,-16,-12,Enum.Material.Rock)
                if z>=-240 then fill(a,x,z,z+4,-12,-4,Enum.Material.Water) end
            else x+=4 end
        end
    end
    -- Continuous dressed masonry on the exposed trench faces. Merge consecutive
    -- boundary cells in both axes to avoid hundreds of short retaining parts.
    local function bank(x,z,w,d)
        masonry(m,"Moat retaining wall",x,-6,z,w,12,d,stone)
        masonry(m,"Moat stepped coping",x,-0.45,z,w+0.3,0.9,d+0.3,trim)
    end
    for x=-236,236,4 do
        for _, side in {-1,1} do
            local z=-296
            local function edge(zz)
                return moatCell(if side<0 then x else x-4,zz) and not moatCell(if side<0 then x-4 else x,zz)
            end
            while z<320 do
                if edge(z) then
                    local a=z
                    repeat z+=4 until z>=320 or not edge(z)
                    bank(x-side*0.65,(a+z)/2,1.3,z-a)
                else z+=4 end
            end
        end
    end
    for z=-296,320,4 do
        for _, side in {-1,1} do
            local x=-236
            local function edge(xx)
                return moatCell(xx,if side<0 then z else z-4) and not moatCell(xx,if side<0 then z-4 else z)
            end
            while x<236 do
                if edge(x) then
                    local a=x
                    repeat x+=4 until x>=236 or not edge(x)
                    bank((a+x)/2,z-side*0.65,x-a,1.3)
                else x+=4 end
            end
        end
    end
    -- Maintenance stairs run parallel to the outer bank, with the final tread
    -- at grade. No parapet crosses the top exit. Eight exits spread around ring.
    local function escape(at,yaw)
        local frame=CFrame.new(at)*CFrame.Angles(0,yaw,0)
        for i=1,24 do
            local top=-12+i*0.5
            part(m,"Integrated moat escape stair",frame*CFrame.new(0,(-12+top)/2,(i-0.5)*0.9),
                Vector3.new(6,top+12,0.92),trim,Enum.Material.Cobblestone,true)
        end
        part(m,"Moat escape landing",frame*CFrame.new(0,-0.3,23.1),Vector3.new(6,0.6,3),trim,Enum.Material.Cobblestone,true)
    end
    for _, x in {-224,224} do
        escape(Vector3.new(x,0,-164),0)
        escape(Vector3.new(x,0,176),0)
    end
    -- Dry exits are outside the mountain ridges, on the inner lip.
    escape(Vector3.new(-208,0,-244),math.pi/2)
    escape(Vector3.new(184,0,-244),math.pi/2)
    escape(Vector3.new(-100,0,292),math.pi/2)
    escape(Vector3.new(78,0,292),math.pi/2)
    -- SiteGround's colliding road supports are not terrain. Split only the
    -- grid-aligned flush support slabs intersecting the trench, leaving every
    -- other protected building support unchanged.
    local supports=root:FindFirstChild("Protected site foundations")
    if supports then
        for _, obj in supports:GetChildren() do
            if obj:IsA("BasePart") and obj.Name=="Flush site support" then
                local x1=math.round((obj.Position.X-obj.Size.X/2)/4)*4
                local x2=math.round((obj.Position.X+obj.Size.X/2)/4)*4
                local z1=math.round((obj.Position.Z-obj.Size.Z/2)/4)*4
                local z2=math.round((obj.Position.Z+obj.Size.Z/2)/4)*4
                if moatOverlaps(x1,x2,z1,z2) then
                    for z=z1,z2-4,4 do
                        local x=x1
                        while x<x2 do
                            if not moatCell(x,z) then
                                local a=x
                                repeat x+=4 until x>=x2 or moatCell(x,z)
                                local clone=obj:Clone()
                                clone.Size=Vector3.new(x-a,obj.Size.Y,4)
                                clone.CFrame=CFrame.new((a+x)/2,obj.Position.Y,z+2)
                                clone.Parent=supports
                            else x+=4 end
                        end
                    end
                    obj:Destroy()
                end
            end
        end
    end
    -- The long, noncolliding road overlays would otherwise float across water.
    -- Split only the known road decoration along its original longitudinal axis.
    -- Existing gameplay anchors and colliding structures are never deleted.
    for _, obj in root:GetChildren() do
        if obj:IsA("BasePart") and (obj.Name=="Worn dirt road" or obj.Name=="Wagon rut") then
            local length=obj.Size.Z
            local n=math.max(1,math.ceil(length/0.5))
            local step=length/n
            local function wetAt(i)
                local v=obj.CFrame:PointToWorldSpace(Vector3.new(0,0,-length/2+(i-0.5)*step))
                local margin=if obj.Name=="Worn dirt road" then obj.Size.X/2 else obj.Size.Y/2
                return moatOverlaps(v.X-margin,v.X+margin,v.Z-margin,v.Z+margin)
            end
            local affected=false
            for i=1,n do if wetAt(i) then affected=true break end end
            if affected then
                local i=1
                while i<=n do
                    if not wetAt(i) then
                        local a=i
                        repeat i+=1 until i>n or wetAt(i)
                        local clone=obj:Clone()
                        clone.Size=Vector3.new(obj.Size.X,obj.Size.Y,(i-a)*step)
                        clone.CFrame=obj.CFrame*CFrame.new(0,0,-length/2+((a+i-2)/2)*step)
                        clone.Parent=root
                    else i+=1 end
                end
                obj:Destroy()
            end
        elseif obj:IsA("BasePart") and (obj.Name=="Elf ancestral clearing" or obj.Name=="Dwarf ancestral clearing") then
            -- These are flat scenic discs that otherwise cover the trench at Y=0.18.
            -- Preserve all shrines, paths, resources, and actual terrain beneath them.
            obj.Transparency=1
        end
    end
    m:SetAttribute("MoatRevision","17.8.5.1")
    root:SetAttribute("ConnectedMoatCells",count)
    print("[Origins17.8.5.1] Connected perimeter moat cells:",count)
end

local function auditGateMoats(root,fortifications)
    local total,clear=0,0
    local overlap=OverlapParams.new()
    overlap.FilterType=Enum.RaycastFilterType.Include
    overlap.FilterDescendantsInstances={root}
    local terrainParams=RaycastParams.new()
    terrainParams.FilterType=Enum.RaycastFilterType.Include
    terrainParams.FilterDescendantsInstances={workspace.Terrain}
    terrainParams.IgnoreWater=true
    for _, gate in fortifications:GetChildren() do
        local m=gate:FindFirstChild("Moat and lowered drawbridge")
        if m then
            total+=1
            local frame=m:GetAttribute("MoatFrame")
            local farZ=m:GetAttribute("MoatFarZ")
            local floorParams=RaycastParams.new()
            floorParams.FilterType=Enum.RaycastFilterType.Include
            floorParams.FilterDescendantsInstances={gate}
            local ok=true
            local function sample(x,z)
                for _, hit in workspace:GetPartBoundsInBox(frame*CFrame.new(x,3.65,z),Vector3.new(4.4,6,4.4),overlap) do
                    if hit.CanCollide then
                        if ok then warn("[Origins17.8.5.1] Crossing obstruction",gate.Name,x,z,hit.Name) end
                        ok=false
                    end
                end
                local start=frame:PointToWorldSpace(Vector3.new(x,1,z))
                local hit=workspace:Raycast(start,Vector3.new(0,-4,0),floorParams)
                local ground=workspace:Raycast(start+Vector3.new(0,5,0),Vector3.new(0,-10,0),terrainParams)
                if not hit or math.abs(hit.Position.Y-0.5)>0.1 or (ground and ground.Position.Y>=0.35) then
                    if ok then warn("[Origins17.8.5.1] Crossing floor obstruction",gate.Name,x,z) end
                    ok=false
                end
            end
            for z=38,farZ+10 do sample(-10,z) end
            for x=-10,0 do sample(x,farZ+10) end
            m:SetAttribute("CrossingClear",ok)
            if ok then clear+=1 end
            print("[Origins17.8.5.1] Offset crossing",gate.Name,if ok then "CLEAR" else "BLOCKED")
        end
    end
    root:SetAttribute("MoatCrossingCount",total)
    root:SetAttribute("MoatClearCrossingCount",clear)
    local report=string.format("[Origins17.8.5.1] Offset drawbridges clear: %d/%d (expected 4)",clear,total)
    if clear==4 and total==4 then print(report) else warn(report) end
end

'''.replace('__RECTS__','\n'.join('    {'+','.join(map(str,r))+'},' for r in RECTS))
DOC='''\n\n### Update 17.8.5.1 — Connected perimeter moat\n\nReplaces the four isolated ditches with a connected grid-aligned perimeter channel, with native water along the west, east and south and a dry northern mountain-margin cut. Straight wet reaches are 32 studs wide; the northern shelf, side gate bulges, and eight-stud reach beside Sylvaris mine narrow to protect existing landmarks. The bridge decks align at local X=-10, the actual bent gate doorway, with paved approaches and permanent lowered timber decks. Retaining walls and eight bank-side maintenance stairs are included. Decorative road overlays and intersecting flush road supports are split over the trench and flat ancestral clearing discs hidden; actual gameplay anchors remain untouched. Northern terrain within the ditch is excavated, not the citadel plateau. Runtime audits sample the offset bridge routes; terrain appearance and escape stair movement require Studio testing.\n'''
def transform(s):
    if MARK in s: raise ValueError('Already installed')
    for a in ('[Origins17.8.5]','local function buildBentGate(', 'local function auditBentGates(', 'local function auditGateMoats(', 'local function buildGateMoat('):
        if a not in s: raise ValueError('Missing installed 17.8.5 anchor: '+a)
    start=s.index('local function buildGateMoat(')
    end=s.index('local function walkGate(',start)
    old=s[start:end]
    if 'local function auditGateMoats(' not in old: raise ValueError('Unexpected moat function ordering')
    s=s[:start]+BUILD+s[end:]
    # Insert perimeter build after existing defenses, before vegetation cleanup/audits.
    a='\tclearFortressVegetation(root)'
    if s.count(a)!=1: raise ValueError('Unexpected vegetation call')
    s=s.replace(a,'\tbuildPerimeterMoat(root, assert(group:FindFirstChild("Fallen kingdom outer fortifications")))\n'+a)
    a='or overlap(220, 240, -8, 38)'
    if a not in s: # tolerate unformatted input
        a='or overlap(220,240,-8,38)'
    if s.count(a)!=1: raise ValueError('Unexpected vegetation bounds')
    s=s.replace(a,a+'\n\t\t\tor moatOverlaps(p.X-hx,p.X+hx,p.Z-hz,p.Z+hz)')
    return s

def geometry_test():
    cells={(x,z) for a,b,c,d in RECTS for x in range(a,b,4) for z in range(c,d,4)}
    seen=set(); stack=[next(iter(cells))]
    while stack:
        p=stack.pop()
        if p in seen or p not in cells:continue
        seen.add(p); x,z=p;stack.extend(((x+4,z),(x-4,z),(x,z+4),(x,z-4)))
    assert seen==cells, 'Disconnected trench'
    assert not any(-189<x<189 and -233<z<257 for x,z in cells), 'Tower foundations intersect ditch'
    # All side crossing cells end before x=240 gate posts; north main cut avoids plateau.
    assert all(abs(x)<240 for x,z in cells)
    assert not any(-232<=x<-204 and -72<=z<-24 for x,z in cells), "Sylvaris mine overlap"
    assert not any(-144<=x<=-56 and z<-256 for x,z in cells)
    print(f'PASS: {len(cells)} connected 4-stud grid cells; protected tower and citadel footprints.')

def main():
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('--dry-run',action='store_true');args=ap.parse_args()
    root=Path.cwd(); paths=(M,D)
    if not (root/'.git').is_dir() or not all(p.is_file() for p in paths):sys.exit(r'Run from C:\RiftHarvest')
    geometry_test()
    try: changed={M:transform(M.read_text(encoding='utf-8')),D:D.read_text(encoding='utf-8')+DOC}
    except ValueError as e:sys.exit(str(e))
    for p in paths: print(('Would update: ' if args.dry_run else 'Prepared: ')+str(p))
    if args.dry_run:return
    def exe(n):return root/'.tools'/(n+('.exe' if sys.platform=='win32' else ''))
    fmt,compiler,linter=map(exe,('stylua','luau-compile','selene'))
    if not all(p.is_file() for p in (fmt,compiler,linter)):sys.exit('Missing validation tools; no files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('connected-moats-17851-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for p in paths:(backup/p).parent.mkdir(parents=True,exist_ok=True);shutil.copy2(p,backup/p)
    try:
        for p in paths:p.write_text(changed[p],encoding='utf-8',newline='\n')
        for _ in range(2):subprocess.run([str(fmt),str(M)],cwd=root,check=True)
        subprocess.run([str(fmt),'--check',str(M)],cwd=root,check=True)
        subprocess.run([str(compiler),'--null',str(M)],cwd=root,check=True)
        subprocess.run([str(linter),'src'],cwd=root,check=True)
    except BaseException:
        for p in paths:shutil.copy2(backup/p,p)
        print('Installation failed; original files restored.',file=sys.stderr);raise
    print('SUCCESS: Update 17.8.5.1 installed; backup:',backup)
    print('Run full checks, then inspect all four crossings in Studio. No commit or push performed.')
if __name__=='__main__':main()

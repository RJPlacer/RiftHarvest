"""RiftHarvest 17.8.6: inner ward ring, raised courts, and accessible walls.
Run from the repository root after installing the connected moat update 17.8.5.1.
--dry-run does not write files. Installation backs up and validates changed sources.
"""
from pathlib import Path
from datetime import datetime
import argparse, shutil, subprocess, sys

M = Path('src/server/FallenKingdom.luau')
D = Path('docs/WILDLANDS.md')
MARK = '[Origins17.8.6]'
BUILD = r'''
-- [Origins17.8.6] Inner ward: preserve the north road and leave the citadel ridge untouched.
local function buildInnerWard(root, group)
    local ward = folder(group, "Raised inner royal ward")
    local terrain = workspace.Terrain
    local function stoneBox(name, x1, x2, z1, z2, bottom, top, tint)
        return masonry(ward, name, (x1+x2)/2, (bottom+top)/2, (z1+z2)/2,
            x2-x1, top-bottom, z2-z1, tint)
    end
    local function floor(name,x1,x2,z1,z2,y)
        return stoneBox(name,x1,x2,z1,z2,y-1,y,trim)
    end
    local function rail(x1,z1,x2,z2,y,name)
        local a = Vector3.new(x1,y+1.25,z1)
        local b = Vector3.new(x2,y+1.25,z2)
        part(ward,name,CFrame.lookAt((a+b)/2,b),Vector3.new(0.5,2.5,(b-a).Magnitude),
            stone,Enum.Material.Cobblestone,true)
    end
    local function deck(x1,x2,z1,z2)
        stoneBox("Inner curtain masonry",x1,x2,z1,z2,-3,43,stone)
        floor("Inner rampart deck",x1,x2,z1,z2,44)
    end
    -- New stone street is at the established 0.5-stud tower threshold. It remains
    -- straight, open and at ground level between the two terraces.
    local roadRegion=Region3.new(Vector3.new(-8,-4,-204),Vector3.new(8,4,-84))
    terrain:FillBlock(roadRegion.CFrame,roadRegion.Size,Enum.Material.Air)
    stoneBox("Inner ward paved royal road",-8,8,-204,-84,-4,0.5,trim)
    -- Four solid corner bastions serve as walkable lookouts (no false interior doors).
    for _, x in {-64,64} do
        for _, z in {-192,-96} do
            deck(x-8,x+8,z-8,z+8)
        end
        deck(x-6,x+6,-184,-104)
    end
    -- Full 20-stud portals; bridges at the same height as the side walls.
    for _, z in {-192,-96} do
        deck(-56,-10,z-6,z+6)
        deck(10,56,z-6,z+6)
        stoneBox("Inner gate bridge lintel",-10,10,z-6,z+6,38,43,stone)
        floor("Inner gate walkable bridge",-10,10,z-6,z+6,44)
        -- Fill the space above the arched opening without obstructing the ground road.
        stoneBox("Inner gate upper masonry",-10,10,z-6,z+6,20,38,stone)
        for i=0,19 do
            local x=-10+i+0.5
            local edge=math.max(0,math.abs(x)-0.5)
            local bottom=9+math.sqrt(math.max(0,9.5^2-edge^2))
            stoneBox("Inner gate arch spandrel",x-0.5,x+0.5,z-6,z+6,bottom,20,stone)
        end
        -- Decorative arch stones sit on the faces, clear of the central road.
        for _, side in {-1,1} do
            for i=0,10 do
                local angle=(i+0.5)*math.pi/11
                part(ward,"Inner gate arch stone",
                    CFrame.new(9.5*math.cos(angle),9+9.5*math.sin(angle),z+side*6.12)*CFrame.Angles(0,0,angle-math.pi/2),
                    Vector3.new(2.6,1.5,0.55),trim,Enum.Material.Limestone,false)
            end
            for _, x in {-10.6,10.6} do
                lantern(ward,Vector3.new(x,6.7,z+side*6.8),12,0.65)
            end
        end
    end
    -- Outer guards form a continuous ring, inner guards leave openings for the stair bridges.
    for _, z in {-197.35,-90.65} do
        rail(-69.35,z,69.35,z,44,"Inner outer parapet")
        for i=-15,15 do
            masonry(ward,"Inner wall merlon",i*4.4,47.15,z,2.4,1.3,1.1,trim)
        end
    end
    for _, side in {-1,1} do
        local x=side*69.35
        rail(x,-197.35,x,-90.65,44,"Inner outer parapet")
        for i=0,23 do
            masonry(ward,"Inner wall merlon",x,47.15,-194+i*4.4,1.1,1.3,2.4,trim)
        end
        x=side*58.65
        rail(x,-186.65,x,-177,44,"Inner courtyard parapet")
        rail(x,-169.8,x,-101.35,44,"Inner courtyard parapet")
    end
    for _, z in {-186.65,-101.35} do
        rail(-58.65,z,58.65,z,44,"Inner courtyard parapet")
    end
    -- Raised courts and two-stage stairs. Shared local side coordinates keep both
    -- halves identical without moving the church, cave, moat or existing gatehouses.
    local function sideBox(side,name,a,b,z1,z2,bottom,top,tint)
        return stoneBox(name,math.min(side*a,side*b),math.max(side*a,side*b),z1,z2,bottom,top,tint)
    end
    for _, side in {-1,1} do
        sideBox(side,"Raised royal terrace",28,54,-178,-112,-3,11,stone)
        sideBox(side,"Royal terrace flagstones",28,54,-178,-112,11,12,trim)
        -- Lower stair: starts at x=8.8, clear of the 16-stud north road.
        sideBox(side,"Terrace stair approach",8,8.8,-148,-140,-2,0.5,trim)
        for i=1,24 do
            local a=8.8+(i-1)*0.8
            sideBox(side,"Lower terrace stair tread",a,a+0.82,-148,-140,-2,i*0.5,stone)
        end
        for _, z in {-148.3,-139.7} do
            local a=Vector3.new(side*9.2,2,z)
            local b=Vector3.new(side*27.6,13.5,z)
            part(ward,"Lower terrace stair rail",CFrame.lookAt((a+b)/2,b),
                Vector3.new(0.36,0.7,(b-a).Magnitude),oak,Enum.Material.Wood,true)
        end
        -- Terrace edge protection, with an opening at the arrival of the lower stairs.
        rail(side*28.35,-178,side*28.35,-148.5,12,"Terrace balustrade")
        rail(side*28.35,-139.5,side*28.35,-112,12,"Terrace balustrade")
        rail(side*53.65,-178,side*53.65,-112,12,"Terrace balustrade")
        for _, z in {-177.65,-112.35} do
            rail(side*28.35,z,side*53.65,z,12,"Terrace balustrade")
        end
        -- Upper stair: 64 half-stud steps on top of terrace. Starts at Y=12,
        -- finishes at Y=44 (12 + 64*0.5).
        local x=side*46
        for i=1,64 do
            local top=12+i*0.5
            local z=-116-(i-0.5)*0.85
            masonry(ward,"Upper ward stair tread",x,(12+top)/2,z,8,top-12,0.87,stone)
        end
        for _, edge in {-1,1} do
            local rx=x+edge*4.24
            local a=Vector3.new(rx,13.75,-116.425)
            local b=Vector3.new(rx,45.5,-169.975)
            part(ward,"Upper ward stair rail",CFrame.lookAt((a+b)/2,b),
                Vector3.new(0.36,0.7,(b-a).Magnitude),oak,Enum.Material.Wood,true)
            for i=1,8 do
                local n=1+(i-1)*8
                masonry(ward,"Upper stair rail post",rx,12+n*0.5+0.75,-116-(n-0.5)*0.85,
                    0.32,1.5,0.32,dark)
            end
        end
        -- Deck ends at the inner parapet opening: no rail across the turn onto the wall.
        sideBox(side,"Upper ward stair bridge",42,58,-177,-170.4,43,44,trim)
        rail(side*42.25,-176.75,side*57.75,-176.75,44,"Upper landing guard")
        rail(side*42.25,-176.75,side*42.25,-170.4,44,"Upper landing guard")
        rail(side*50.3,-170.65,side*57.75,-170.65,44,"Upper landing guard")
        -- Mount lights on terrace masonry, not in stair approaches.
        for _, z in {-160,-124} do
            lantern(ward,Vector3.new(side*27.4,6.5,z),12,0.6)
        end
        -- Buttresses face the court; decoration stays outside the open road and stairs.
        for _, z in {-172,-156,-132,-116} do
            sideBox(side,"Terrace masonry buttress",26,28,z-1,z+1,-1,8,dark)
        end
    end
    -- Only decorative foliage from the existing landscape is cleared where new
    -- geometry stands. Registered resource models, quest markers and NPCs are untouched.
    local scenery=root:FindFirstChild("Living landscape")
    if scenery then
        local function overlaps(x1,x2,z1,z2)
            if z2<=-204 or z1>=-84 or x2<=-74 or x1>=74 then return false end
            return (x2>-8 and x1<8) or (z2>-200 and z1<-184) or (z2>-104 and z1<-88)
                or (x2>26 and x1<74) or (x2>-74 and x1< -26)
                or (z2>-149 and z1< -139)
        end
        for _, obj in scenery:GetDescendants() do
            if obj.Parent and obj:IsA("Model") and (obj.Name=="Silverleaf tree" or obj.Name=="Old meadow oak") then
                local cf,size=obj:GetBoundingBox()
                -- A conservative horizontal radius also covers rotated foliage.
                local r=math.sqrt(size.X^2+size.Z^2)/2
                if overlaps(cf.X-r,cf.X+r,cf.Z-r,cf.Z+r) then obj:Destroy() end
            elseif obj.Parent and obj:IsA("BasePart") and (obj.Name=="Meadow grass blade" or obj.Name=="Wildflower stem"
                or obj.Name=="Meadow blossom" or obj.Name=="Pollen heart") then
                local p=obj.Position
                if overlaps(p.X-1,p.X+1,p.Z-1,p.Z+1) then obj:Destroy() end
            end
        end
    end
    -- Sample real floors and collision volumes. This is a diagnostic, not a
    -- substitute for player testing. It never stops generation on a failed sample.
    local overlap=OverlapParams.new()
    overlap.FilterType=Enum.RaycastFilterType.Include
    overlap.FilterDescendantsInstances={root}
    local ray=RaycastParams.new()
    ray.FilterType=Enum.RaycastFilterType.Include
    ray.FilterDescendantsInstances={ward}
    ray.RespectCanCollide=true
    local terrainRay=RaycastParams.new()
    terrainRay.FilterType=Enum.RaycastFilterType.Include
    terrainRay.FilterDescendantsInstances={terrain}
    terrainRay.IgnoreWater=true
    local samples,issues=0,0
    local function sample(x,y,z,width,depth)
        samples+=1
        local hit=workspace:Raycast(Vector3.new(x,y+0.65,z),Vector3.new(0,-1.4,0),ray)
        local good=hit and math.abs(hit.Position.Y-y)<0.12
        local terrainHit=workspace:Raycast(Vector3.new(x,y+5,z),Vector3.new(0,-5.1,0),terrainRay)
        if terrainHit and terrainHit.Position.Y>y+0.05 then good=false end
        for _, obstruction in workspace:GetPartBoundsInBox(CFrame.new(x,y+3.5,z),Vector3.new(width,5.4,depth),overlap) do
            if obstruction.CanCollide then good=false break end
        end
        if not good then
            issues+=1
            if issues<=12 then warn("[Origins17.8.6] Inner ward sample obstruction",x,y,z) end
        end
    end
    for z=-202,-86,4 do sample(0,0.5,z,4,4) end
    for x=-64,64,4 do
        sample(x,44,-192,4,4)
        sample(x,44,-96,4,4)
    end
    for _, side in {-1,1} do
        for z=-192,-96,4 do sample(side*64,44,z,4,4) end
        for i=1,24 do sample(side*(8.8+(i-0.5)*0.8),i*0.5,-144,0.35,3.6) end
        for i=1,64 do sample(side*46,12+i*0.5,-116-(i-0.5)*0.85,3.6,0.35) end
        for a=46,64,2 do sample(side*a,44,-173.4,3.6,3.6) end
    end
    ward:SetAttribute("InnerWardRevision","17.8.6")
    root:SetAttribute("InnerWardSamples",samples)
    root:SetAttribute("InnerWardObstructions",issues)
    local report=string.format("[Origins17.8.6] Inner ward clearance: %d/%d samples clear",samples-issues,samples)
    if issues==0 then print(report) else warn(report) end
end

'''
DOC = '''\n\n### Update 17.8.6 — Raised inner royal ward\n\nAdds a second accessible stone curtain ring north of the church (wall axes X=±64, Z=-192/-96), without modifying the outer ramparts, gatehouses, connected moat or royal citadel. The central 16-stud royal road remains at ground level; two raised 12-stud terraces and paired lower/upper staircases reach the 44-stud inner wall walk. North and south gates remain open, with walkable bridge decks above. Corner bastions are solid platforms, not yet hollow towers. Local scenery clearance and runtime floor/headroom samples are included. The royal citadel on the northern ridge remains a separate future construction phase. Studio movement testing is required.\n'''


def transform(s):
    if MARK in s:
        raise ValueError('Update 17.8.6 already installed.')
    for anchor in ('[Origins17.8.5.1]', 'local function buildPerimeterMoat(',
                   'local function buildBentGate(', 'local function masonry(',
                   'local function lantern(', 'function Kingdom.build(world)',
                   'auditGateMoats(root, fortifications)'):
        if anchor not in s:
            raise ValueError('Missing prerequisite anchor: '+anchor)
    a='function Kingdom.build(world)'
    if s.count(a)!=1:
        raise ValueError('Unexpected Kingdom.build declaration count.')
    s=s.replace(a, BUILD+'\n'+a, 1)
    # Insert after outer structures, citadel, market and moat creation; before the
    # existing vegetation cleanup and earlier runtime audits.
    a='\tclearFortressVegetation(root)'
    if s.count(a)!=1:
        raise ValueError('Unexpected fortress vegetation call.')
    return s.replace(a, '\tbuildInnerWard(root, group)\n'+a, 1)


def geometry_test():
    # Check the new outer footprint against the known protected source bounds.
    ward=(-72,72,-200,-88)
    protected=[(-156,-80,-164,-84),(-164,-76,-220,-164),(-44,44,-76,24),
               (-172,-36,-352,-228),(40,172,-352,-224)]
    def intersects(a,b):
        return a[0]<b[1] and a[1]>b[0] and a[2]<b[3] and a[3]>b[2]
    assert all(not intersects(ward,b) for b in protected)
    assert abs(8.8+24*0.8-28)<1e-8
    assert abs(12+64*0.5-44)<1e-8
    assert abs(-116-64*0.85+170.4)<1e-8
    assert 58-42>=8 and 177-170.4>=6
    assert -177 < -173.4 < -169.8
    assert 10-8>=2
    print('PASS: inner ward footprint, road openings, stair heights and landing alignment.')


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--dry-run',action='store_true')
    args=ap.parse_args()
    root=Path.cwd(); paths=(M,D)
    if not (root/'.git').is_dir() or not all(p.is_file() for p in paths):
        sys.exit(r'Run from C:\RiftHarvest after installing 17.8.5.1.')
    geometry_test()
    try:
        changed={M:transform(M.read_text(encoding='utf-8')),D:D.read_text(encoding='utf-8')+DOC}
    except ValueError as exc:
        sys.exit(str(exc))
    for p in paths:
        print(('Would update: ' if args.dry_run else 'Prepared: ')+str(p))
    if args.dry_run: return
    def exe(name): return root/'.tools'/(name+('.exe' if sys.platform=='win32' else ''))
    fmt,compiler,linter=map(exe,('stylua','luau-compile','selene'))
    if not all(p.is_file() for p in (fmt,compiler,linter)):
        sys.exit('Missing local validation tools. No files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('inner-ward-1786-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for p in paths:
        (backup/p).parent.mkdir(parents=True,exist_ok=True)
        shutil.copy2(p,backup/p)
    try:
        for p in paths: p.write_text(changed[p],encoding='utf-8',newline='\n')
        for _ in range(2): subprocess.run([str(fmt),str(M)],cwd=root,check=True)
        subprocess.run([str(fmt),'--check',str(M)],cwd=root,check=True)
        subprocess.run([str(compiler),'--null',str(M)],cwd=root,check=True)
        subprocess.run([str(linter),'src'],cwd=root,check=True)
    except BaseException:
        for p in paths: shutil.copy2(backup/p,p)
        print('Installation failed; original files restored.',file=sys.stderr)
        raise
    print('SUCCESS: Update 17.8.6 installed; backup:',backup)
    print('Run python scripts/check.py and inspect the inner ward in Studio. No commit or push performed.')

if __name__=='__main__': main()

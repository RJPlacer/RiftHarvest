#!/usr/bin/env python3
"""Update 17.5: Blackridge Cavern and Last Light Cemetery. Run from RiftHarvest root."""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys
H='src/server/AshenHollow.luau'; W='src/server/World.luau'; P='src/server/HollowPlan.luau'; S='src/server/SiteGround.luau'; D='docs/WILDLANDS.md'
PATHS=(H,W,P,S,D); MARK='[Origins17.5]'
CEM=r'''
-- Last Light Cemetery: separate from the chapel interior and Blackridge Cavern.
local function cemetery(parent)
    local yard = group(parent, "Last Light Cemetery")
    local metal = Color3.fromRGB(48, 52, 54)
    local moss = Color3.fromRGB(77, 97, 58)
    local function at(name,x,y,z,w,h,d,tint,mat,solid,roll)
        return piece(yard,name,x,y,z,w,h,d,tint,mat,solid,0,0,roll)
    end
    local function fence(a,b)
        local len=(b-a).Magnitude
        local frame=CFrame.lookAt((a+b)/2,b)
        local function rail(name,y,w,h,tint,mat)
            Scenery.part(yard,name,Vector3.new(w,h,len),frame*CFrame.new(0,y,0),tint,mat,true)
        end
        rail("Cemetery stone boundary",0.85,1.25,1.7,slate,Enum.Material.Cobblestone)
        rail("Cemetery coping",1.8,1.6,0.25,pale,Enum.Material.Limestone)
        for _, y in {2.35,4.75} do
            rail("Wrought iron horizontal rail",y,0.19,0.24,metal,Enum.Material.Metal)
        end
        local count=math.ceil(len/1.05)
        for i=0,count do
            local pos=a:Lerp(b,i/count)
            at("Iron cemetery picket",pos.X,3.65,pos.Z,0.18,3.55,0.18,metal,Enum.Material.Metal,true)
            at("Iron spear finial",pos.X,5.48,pos.Z,0.38,0.38,0.26,metal,Enum.Material.Metal,false,math.pi/4)
        end
        local bays=math.ceil(len/12)
        for i=0,bays do
            local pos=a:Lerp(b,i/bays)
            at("Cemetery masonry pier",pos.X,2.85,pos.Z,1.65,5.7,1.65,ash,Enum.Material.Cobblestone,true)
            at("Pier cap",pos.X,5.85,pos.Z,2,0.35,2,pale,Enum.Material.Limestone,true)
        end
    end
    local function point(x,z) return Vector3.new(x,0,z) end
    fence(point(-106,5),point(-106,-48))
    fence(point(-106,-48),point(-72,-48))
    fence(point(-72,-48),point(-72,5))
    fence(point(-106,5),point(-95,5))
    fence(point(-83,5),point(-72,5))
    -- Gate faces the western arterial road, not the cavern.
    arch(yard,"Last Light cemetery arch",-89,5,5.7,7.5,2.1,1.35)
    plaque(yard,-89,13.05,6.15,"LAST LIGHT CEMETERY")
    for _, side in {-1,1} do
        local x=-89+side*5.7
        at("Gate lantern mounting bracket",x,4.9,6.1,0.3,0.22,1.35,timber,Enum.Material.Metal,false)
        lamp(yard,x,4.85,6.85,Color3.fromRGB(255,184,100),15)
        for j=0,5 do
            local z=3.7-j*0.75
            at("Open iron gate leaf",x,2.8,z,0.18,5.1,0.19,metal,Enum.Material.Metal,true)
            at("Gate spear",x,5.45,z,0.28,0.4,0.28,metal,Enum.Material.Metal,false,math.pi/4)
        end
        for _, y in {0.65,4.5} do
            at("Open gate rail",x,y,1.82,0.23,0.24,4.3,metal,Enum.Material.Metal,true)
        end
    end
    -- Rows flank a six-stud central walkway; every plot has an exposed masonry base.
    for _, side in {-1,1} do
        for row=1,4 do
            local x = if side < 0 then -98 else -78
            local z=-4-(row-1)*8
            at("Grave masonry footing",x,0.30,z,3.8,0.7,5.8,slate,Enum.Material.Cobblestone,true)
            at("Raised grave slab",x,0.89,z,3.65,0.5,4.9,ash,Enum.Material.Slate,true)
            local headZ=z-2.2
            if row%2==0 then
                at("Stone cross upright",x,2.55,headZ,0.58,3.1,0.56,pale,Enum.Material.Limestone,true)
                at("Stone cross arms",x,3.08,headZ,2.15,0.54,0.56,pale,Enum.Material.Limestone,true)
            else
                at("Weathered headstone",x,2.2,headZ,2.0,2.4,0.65,ash,Enum.Material.Slate,true)
                at("Headstone crown",x,3.43,headZ,1.45,0.4,0.65,pale,Enum.Material.Limestone,false)
                local marker=at("Grave inscription",x,2.2,headZ+0.36,1.65,0.75,0.12,slate,Enum.Material.Slate,false)
                local face=Instance.new("SurfaceGui")
                face.Face,face.SizingMode,face.PixelsPerStud=Enum.NormalId.Back,Enum.SurfaceGuiSizingMode.PixelsPerStud,45
                face.LightInfluence,face.MaxDistance,face.Parent=0.5,35,marker
                local lettering=Instance.new("TextLabel")
                lettering.Size,lettering.BackgroundTransparency,lettering.TextScaled=UDim2.fromScale(1,1),1,true
                lettering.Text,lettering.Font,lettering.TextColor3,lettering.Parent="R.I.P.",Enum.Font.Garamond,pale,face
            end
            if row%2==1 then
                at("Moss at grave foot",x+1.48,1.18,z+1.6,0.56,0.10,0.75,moss,Enum.Material.Grass,false)
            end
        end
    end
    -- Sealed memorial mausoleum; no new crypt quest or teleport interaction.
    at("Mausoleum plinth",-89,0.6,-41,13,1.2,10,slate,Enum.Material.Cobblestone,true)
    at("Mausoleum body",-89,5.3,-41.8,11,8.2,7.0,ash,Enum.Material.Limestone,true)
    at("Sealed crypt door",-89,4.25,-38.25,4.1,6.1,0.24,slate,Enum.Material.Slate,true)
    for _, side in {-1,1} do
        at("Mausoleum pilaster",-89+side*4.3,5.15,-37.95,1.1,7.9,1.05,pale,Enum.Material.Limestone,true)
    end
    for i=1,3 do
        at("Mausoleum cornice",-89,9.45+i*0.28,-41.8,12.2+i*0.35,0.3,8.4+i*0.25,pale,Enum.Material.Limestone,true)
        local h=i*0.4
        at("Crypt stair",-89,h/2,-35.9+(3-i)*0.75,5.5,h,0.82,ash,Enum.Material.Slate,true)
    end
    at("Mausoleum cross upright",-89,10.9,-37.65,0.38,2.25,0.38,pale,Enum.Material.Limestone,false)
    at("Mausoleum cross arms",-89,11.15,-37.65,1.55,0.36,0.38,pale,Enum.Material.Limestone,false)
    for _, side in {-1,1} do
        for _, z in {-9,-29} do
            local x=-89+side*4.4
            at("Memorial lamp pedestal",x,1.05,z,1.15,2.1,1.15,slate,Enum.Material.Cobblestone,true)
            lamp(yard,x,2.46,z,Color3.fromRGB(255,184,100),13)
        end
        Scenery.tree(yard,Vector3.new(-89+side*13.3,0,-34),0.62,1)
    end
    paving(yard,Vector3.new(-89,0.48,10),Vector3.new(-89,0.48,-34),6,1775)
end

'''
CAVE=r'''
local function buildCavern(root, world)
    local cave=group(root,"Blackridge Cavern")
    local x,front=-117,-94
    local rock=Color3.fromRGB(67,70,74)
    -- Low, continuous solid stone floor; all mine details are above this datum.
    piece(cave,"Blackridge packed floor",x,0.15,-119.5,32,0.60,55,earth,Enum.Material.Slate,true)
    for i=0,3 do
        local z=front-i*13
        for _, side in {-1,1} do
            local px=x+side*10.6
            piece(cave,"Mine timber post",px,5.45,z,1.15,10.0,1.15,timber,Enum.Material.Wood,true)
            piece(cave,"Timber stone footing",px,0.55,z,1.7,0.9,1.7,slate,Enum.Material.Cobblestone,true)
            seam(cave,"Timber knee brace",{Vector3.new(px,7.2,z),Vector3.new(x+side*7.8,10.2,z)},0.72,timber,Enum.Material.Wood)
            piece(cave,"Iron bolt plate",px,9.9,z+0.62,0.85,0.85,0.12,rock,Enum.Material.Metal,false)
            piece(cave,"Support lantern shelf",px-side*0.75,5.1,z+0.25,1.35,0.22,0.95,timber,Enum.Material.Wood,false)
            if i%2==0 or side==1 then
                lamp(cave,px-side*0.75,5.48,z+0.25,Color3.fromRGB(249,176,99),19)
            end
        end
        piece(cave,"Mine overhead beam",x,10.45,z,22.5,1.2,1.35,timber,Enum.Material.Wood,true)
    end
    for i=0,8 do
        piece(cave,"Entrance boardwalk plank",x,0.48,front+4-i*0.9,15,0.24,0.86,timber,Enum.Material.WoodPlanks,true)
    end
    -- Decorative rails run to the west of the clear central walking route.
    for i=0,24 do
        piece(cave,"Track sleeper",x-5,0.49,front+5-i*2.0,4.3,0.15,0.44,timber,Enum.Material.Wood,false)
    end
    for _, side in {-1,1} do
        piece(cave,"Mine rail",x-5+side*1.35,0.64,front-19,0.16,0.16,49,rock,Enum.Material.Metal,false)
    end
    local cartX,cartZ=x-5,front-12
    piece(cave,"Abandoned minecart bed",cartX,1.32,cartZ,3.3,0.35,4.3,rock,Enum.Material.Metal,true)
    for _, side in {-1,1} do
        piece(cave,"Minecart side",cartX+side*1.53,2.05,cartZ,0.24,1.45,4.3,rock,Enum.Material.Metal,true)
        piece(cave,"Minecart end",cartX,2.05,cartZ+side*2.02,3.3,1.45,0.24,rock,Enum.Material.Metal,true)
        for _, dz in {-1.35,1.35} do
            piece(cave,"Minecart wheel",cartX+side*1.58,0.93,cartZ+dz,0.32,1.12,1.12,slate,Enum.Material.Metal,false,0,0,0,Enum.PartType.Cylinder)
        end
    end
    for i=1,6 do
        piece(cave,"Decorative cart rock",cartX+(i%2-0.5)*1.25,1.85,cartZ-1.2+math.floor((i-1)/2)*1.1,1.15,0.85,1.15,rock,Enum.Material.Rock,false,0.17*i,0.24*i,0.15)
    end
    for _, side in {-1,1} do
        for i=1,3 do
            local z=front-6-i*12
            local px=x+side*11.8
            piece(cave,"Rock outcrop",px,1.5,z,4,3.1,5,rock,Enum.Material.Rock,true,0.13,side*i*0.3,side*0.19)
            for j=1,3 do
                piece(cave,"Inert violet crystal",px-side*1.8,1.0+j*0.38,z+j*0.55,0.58,1.3+j*0.45,0.58,Color3.fromRGB(160,99,220),Enum.Material.Neon,false,0.15*j,0.3*j,side*0.24)
            end
        end
    end
    for _, side in {-1,1} do
        local px=x+side*12.6
        piece(cave,"Mining supply crate",px,0.95,front+2,2.0,1.6,2.0,timber,Enum.Material.WoodPlanks,true)
        for _, angle in {-0.75,0.75} do
            piece(cave,"Crate diagonal",px,0.95,front+3.02,0.18,2.0,0.12,pale,Enum.Material.Wood,false,0,0,angle)
        end
    end
    local tablet=piece(cave,"Blackridge survey tablet",x+3.5,1.65,front-46,2.4,3.1,0.54,pale,Enum.Material.Slate)
    table.insert(world.clues,{part=tablet,text="The western survey ends here. The fault in the rock runs toward the First Fracture. We heard the stone move after sunset."})
    plaque(cave,x,11.0,front+0.75,"BLACKRIDGE CAVERN")
end

-- Generate a localized voxel rock ridge after site grading, not a rectangular Part shell.
-- The lower terrain and all other regions remain untouched.
function Hollow.finishBlackridge()
    local terrain=workspace.Terrain
    local x1,x2,z1,z2=-156,-80,-164,-84
    local top=40
    local region=Region3.new(Vector3.new(x1,0,z1),Vector3.new(x2,top,z2))
    local materials,occupancy=terrain:ReadVoxels(region,4)
    for ix=1,(x2-x1)/4 do
        local x=x1+(ix-0.5)*4
        for iz=1,(z2-z1)/4 do
            local z=z1+(iz-0.5)*4
            local dx,dz=x+117,z+125
            local radius=(dx/34)^2+(dz/40)^2
            local ridge=math.max(0,1-radius)
            local height=32*ridge^0.68+math.noise(x*0.075,z*0.075,17.5)*5*ridge
            local tunnelWidth=15+math.noise(z*0.09,13.7)*2
            local tunnelRoof=16+math.noise(z*0.08,19.3)*2
            for iy=1,top/4 do
                local y=(iy-0.5)*4
                local outer=math.clamp((height-y)/4+0.5,0,1)
                if radius>=1 then outer=0 end
                -- Carve the chamber through the south face. The middle 18 studs
                -- have a tall unobstructed ceiling and the survey tablet remains reachable.
                if z>=-148 then
                    local inner=(dx/tunnelWidth)^2+(y/tunnelRoof)^2
                    if inner<1 then outer=0 end
                end
                if outer>0 then
                    materials[ix][iy][iz]=Enum.Material.Rock
                    occupancy[ix][iy][iz]=outer
                elseif iy>1 or (z>=-148 and math.abs(dx)<15 and z<=-92) then
                    materials[ix][iy][iz]=Enum.Material.Air
                    occupancy[ix][iy][iz]=0
                end
            end
        end
    end
    terrain:WriteVoxels(region,4,materials,occupancy)
    print("[Origins17.5] Blackridge terrain ridge and independent Last Light Cemetery generated")
end

'''
def once(s,pat,repl):
    t,n=re.subn(pat,lambda m:repl,s,flags=re.M)
    if n!=1: raise ValueError(f'Expected one anchor, got {n}: {pat[:100]}')
    return t

def transform(old):
    h,w,p,s,d=(old[k] for k in PATHS)
    if MARK in h: raise ValueError('Update 17.5 already installed')
    if '[Origins17.4]' not in h or '[Origins17.4.2]' not in s: raise ValueError('Expected Update 17.4.2 and churchyard changes')
    # Keep chapel and its clue; replace ONLY its old grave loop and cavern generator.
    start=h.index('local function chapel(root, world)'); end=h.index('local function buildCavern(root, world)',start)
    chapel=h[start:end]
    chapel=once(chapel,r'^\s*for i = 1, 12 do\s*\n\s*local px = -80[\s\S]*?^\s*end\s*\n(?=\s*paving\(church,)', '\n\tcemetery(root)\n')
    cave_end=h.index('local function market(root, world)',end)
    h=h[:start]+CEM+chapel+CAVE+h[cave_end:]
    w=once(w,r'^\s*SiteGround\.build\(self, World\)\s*$', '\n\tSiteGround.build(self, World)\n\tAshenHollow.finishBlackridge()')
    p=once(p,r'^Plan\.Roads = \{', 'Plan.Roads = {\n\t{ -117, 15, -117, -89, 6 },\n\t{ -89, 15, -89, 5, 6 },')
    p=once(p,r'^function Plan\.reserved\(x, z, margin\)\s*$', 'function Plan.reserved(x, z, margin)\n\tif inRect(x,z,-106,-72,-48,5,margin) or inRect(x,z,-156,-80,-164,-84,margin) then\n\t\treturn true\n\tend')
    # Reserve compact grass-free patches only under the cemetery structures and paths.
    s=once(s,r'^\s*-- Coalesce only adjacent cells with the same surface material\.', '''
    reserve(-92,-86,-36,12)
    reserve(-100,-96,-32,0)
    reserve(-80,-76,-32,0)
    reserve(-96,-82,-48,-34)
    -- Reclassify these new reserves inside the already graded meadow, rather than excavating.
    for z=math.floor(-48/4),math.ceil(12/4)-1 do
        for x=math.floor(-104/4),math.ceil(-74/4)-1 do
            if cells[z] and cells[z][x]=="ground" then cells[z][x]="villageGround" end
        end
    end
    -- Coalesce only adjacent cells with the same surface material.''')
    d+='\n\n### Update 17.5 - Blackridge Cavern and Last Light Cemetery\n\nBlackridge now has a localized natural voxel rock ridge, supported mine entrance, decorative cart and rails, and its original survey tablet. The separate Last Light Cemetery has a complete iron-and-stone boundary, open gate, eight raised graves, a sealed mausoleum, lanterns and a central path. No new resource rewards or quest interactions are added. The church terrace and existing native grass grading are retained.\n'
    assert h.count('Blackridge survey tablet')==1 and h.count('cemetery(root)')==1 and w.count('AshenHollow.finishBlackridge()')==1
    assert 'Sanctuary.enclosure(ruins)' in h and '[Origins17.4.2]' in s
    return dict(zip(PATHS,(h,w,p,s,d)))

def main():
    ap=argparse.ArgumentParser(description=__doc__); ap.add_argument('--dry-run',action='store_true'); args=ap.parse_args()
    root=Path.cwd()
    if not (root/'.git').exists() or not all((root/k).is_file() for k in PATHS): sys.exit('Run from C:\\RiftHarvest after Update 17.4.2')
    old={k:(root/k).read_text(encoding='utf-8') for k in PATHS}
    if MARK in old[H]: print('Update 17.5 already installed; no files changed.'); return
    try: new=transform(old)
    except (ValueError,AssertionError) as exc: sys.exit(f'Patch refused: {exc}. No files changed.')
    print('PASS: expected source anchors; original survey tablet and church enclosure preserved.')
    print('PASS: separate cemetery and cave; local terrain generation runs after SiteGround.')
    for k in PATHS: print(('Would update: ' if args.dry_run else 'Prepared: ')+k)
    if args.dry_run: return
    fmt=root/'.tools'/('stylua.exe' if sys.platform=='win32' else 'stylua')
    compiler=root/'.tools'/('luau-compile.exe' if sys.platform=='win32' else 'luau-compile')
    if not fmt.is_file() or not compiler.is_file(): sys.exit('Project format/compiler tools missing. No files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('blackridge-175-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for k in PATHS:
        (backup/k).parent.mkdir(parents=True,exist_ok=True); shutil.copy2(root/k,backup/k)
    try:
        for k in PATHS: (root/k).write_text(new[k],encoding='utf-8',newline='\n')
        src=[k for k in PATHS if k.endswith('.luau')]
        for _ in range(2): subprocess.run([str(fmt),*src],cwd=root,check=True)
        subprocess.run([str(fmt),'--check',*src],cwd=root,check=True)
        for k in src: subprocess.run([str(compiler),'--null',k],cwd=root,check=True)
    except BaseException:
        for k in PATHS: shutil.copy2(backup/k,root/k)
        print('Installation failed; source files restored.',file=sys.stderr); raise
    print('SUCCESS: Update 17.5 installed. Backup:',backup)
    print('Run python scripts/check.py before opening a new build. No commit or push performed.')
if __name__=='__main__': main()

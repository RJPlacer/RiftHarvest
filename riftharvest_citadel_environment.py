"""RiftHarvest 17.12 — Citadel environmental detailing.
Requires 17.11. Run from C:\\RiftHarvest; --dry-run never writes.
"""
from pathlib import Path
from datetime import datetime
import argparse, re, shutil, subprocess, sys
M=Path('src/server/FallenKingdom.luau')
D=Path('docs/WILDLANDS.md')
MARK='[Origins17.12]'
BUILD=r'''
-- [Origins17.12] Architectural atmosphere only. Preserve every collision surface.
local function detailCitadelEnvironment(root, group)
    local castle = assert(group:FindFirstChild("Accessible royal citadel"))
    local rooms = assert(castle:FindFirstChild("Explorable royal castle"))
    local below = assert(castle:FindFirstChild("Royal dungeon and ancestral crypt"))
    local details = folder(castle, "Citadel heritage and weathering details")
    local aged = Color3.fromRGB(81, 85, 78)
    local pale = Color3.fromRGB(153, 150, 136)
    local moss = Color3.fromRGB(66, 77, 54)
    local faded = Color3.fromRGB(91, 43, 45)
    local bronze = Color3.fromRGB(153, 119, 68)
    local darkInk = Color3.fromRGB(60, 63, 58)
    local weathered, accents, banners, tombs, signs, lights = 0, 0, 0, 0, 0, 0
    local function cosmetic(name, cf, size, shade, material)
        local p = part(details, name, cf, size, shade, material, false)
        p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
        p.CastShadow = false
        return p
    end
    -- Limit color variation to walls and historic objects, not treads or floors.
    local palette = {
        ["Citadel curtain wall"] = true,
        ["Citadel guard tower outer side"] = true,
        ["Citadel guard tower outer wall"] = true,
        ["Citadel guard tower inner side"] = true,
        ["Citadel tower crown merlon"] = true,
        ["Citadel west foundation pier"] = true,
        ["Citadel east foundation pier"] = true,
        ["Citadel north foundation pier"] = true,
        ["Citadel south foundation pier"] = true,
        ["Royal hall north wall"] = true,
        ["Royal hall south wall"] = true,
        ["Royal hall entrance pier"] = true,
        ["Royal chamber partition"] = true,
        ["Dungeon crypt dividing wall"] = true,
        ["Crypt east dividing wall"] = true,
        ["Dungeon cell partition"] = true,
        ["Royal sarcophagus base"] = true,
        ["Royal sarcophagus carved lid"] = true,
        ["Ancient throne high back"] = true,
    }
    local faces = {
        ["Citadel curtain wall"] = true,
        ["Citadel guard tower outer side"] = true,
        ["Citadel guard tower outer wall"] = true,
        ["Royal hall north wall"] = true,
        ["Royal hall south wall"] = true,
        ["Dungeon crypt dividing wall"] = true,
        ["Crypt east dividing wall"] = true,
    }
    -- Snapshot descendants so newly created details are not processed twice.
    for _, obj in castle:GetDescendants() do
        if obj:IsA("BasePart") then
            if palette[obj.Name] then
                local v = obj.Position
                local n = (math.noise(v.X*0.12, v.Y*0.17, v.Z*0.12)+1)/2
                obj.Color = obj.Color:Lerp(if n < 0.5 then aged else pale, 0.12+math.abs(n-0.5)*0.35)
                weathered += 1
            end
            if faces[obj.Name] and obj.Size.Y >= 7 then
                -- Local face transforms: accents remain on actual solid wall parts,
                -- not imaginary wall runs across an opening.
                local alongX = obj.Size.X >= obj.Size.Z
                local span = if alongX then obj.Size.X else obj.Size.Z
                local thick = if alongX then obj.Size.Z else obj.Size.X
                if span >= 5 then
                    for _, side in {-1,1} do
                        local face = obj.CFrame
                        if alongX then
                            face *= CFrame.new(0,0,side*(thick/2+0.035))
                        else
                            face *= CFrame.new(side*(thick/2+0.035),0,0)*CFrame.Angles(0,math.pi/2,0)
                        end
                        local n = math.clamp(math.floor(span/9),1,5)
                        for i=1,n do
                            local x = -span/2+(i-0.5)*span/n
                            local y = -obj.Size.Y/2+2.7+(i%3)*0.55
                            cosmetic("Weathered masonry inset",face*CFrame.new(x,y,0),Vector3.new(math.min(2.4,span/n*0.6),0.45,0.06),aged,Enum.Material.Cobblestone)
                            cosmetic("Citadel moss-stained masonry",face*CFrame.new(x+0.35,y-0.65,0),Vector3.new(math.min(1.4,span/n*0.45),0.7,0.065),moss,Enum.Material.Slate)
                            accents += 2
                            -- Fine fractured seams, high on a solid face.
                            if i%2==1 then
                                cosmetic("Citadel old fracture seam",face*CFrame.new(x,0.6,0)*CFrame.Angles(0,0,0.34),Vector3.new(0.075,1.65,0.07),darkInk,Enum.Material.Slate)
                                accents += 1
                            end
                        end
                    end
                end
            elseif obj.Name == "Royal sarcophagus carved lid" then
                -- Original fractured-diamond insignia on the actual stone lid.
                local top = obj.CFrame*CFrame.new(0,obj.Size.Y/2+0.025,0)
                cosmetic("Crypt royal burial seal",top*CFrame.Angles(0,math.pi/4,0),Vector3.new(0.9,0.05,0.9),bronze,Enum.Material.Metal)
                cosmetic("Crypt burial seal inlay",top*CFrame.new(0,0.035,0)*CFrame.Angles(0,math.pi/4,0),Vector3.new(0.4,0.025,0.4),darkInk,Enum.Material.Slate)
                for _, z in {-1.5,1.5} do
                    cosmetic("Crypt carved inscription band",top*CFrame.new(0,0,z),Vector3.new(2.25,0.05,0.12),aged,Enum.Material.Slate)
                end
                tombs += 1
            end
        elseif obj:IsA("PointLight") and (obj:IsDescendantOf(rooms) or obj:IsDescendantOf(below)) then
            -- Keep existing range and never reduce brightness. No new point lights.
            obj.Color = obj.Color:Lerp(Color3.fromRGB(255,199,126),0.20)
            lights += 1
        end
    end
    -- Cloth standards are attached to the actual north/south tower exterior
    -- faces (Z=-338/-266) and hall walls; never cross an entry or stair lane.
    local function standard(x,y,z,side,width,height)
        local cf = CFrame.new(x,y,z)
        cosmetic("Citadel faded royal standard",cf,Vector3.new(width,height,0.10),faded,Enum.Material.Fabric)
        for _, edge in {-1,1} do
            cosmetic("Royal standard stitched border",cf*CFrame.new(edge*(width/2-0.12),0,side*0.065),Vector3.new(0.09,height-0.18,0.035),bronze,Enum.Material.Fabric)
        end
        cosmetic("Royal standard fractured diamond",cf*CFrame.new(0,0.15,side*0.075)*CFrame.Angles(0,0,math.pi/4),Vector3.new(width*0.34,width*0.34,0.04),bronze,Enum.Material.Metal)
        cosmetic("Royal standard diamond split",cf*CFrame.new(0,0.15,side*0.105)*CFrame.Angles(0,0,-0.25),Vector3.new(0.08,width*0.55,0.035),faded,Enum.Material.Fabric)
        cosmetic("Royal standard hanging rod",cf*CFrame.new(0,height/2+0.12,side*0.06),Vector3.new(width+0.5,0.16,0.16),oak,Enum.Material.Wood)
        banners += 1
    end
    for _, x in {-139,-61} do
        standard(x,55,-338.08,-1,3.6,6.2)
        standard(x,55,-265.92,1,3.6,6.2)
    end
    standard(-98,54,-319.39,1,3.4,5.2)
    standard(-98,54,-292.61,-1,3.4,5.2)
    -- A physical lintel relief for each underground chamber. High on the
    -- southern face, not a new gate, signpost, or colliding interaction.
    for _, x in {-122,-101} do
        local cf = CFrame.new(x,42.25,-283.94)
        cosmetic("Underground chamber carved plaque",cf,Vector3.new(2.8,0.55,0.10),aged,Enum.Material.Limestone)
        cosmetic("Underground chamber bronze mark",cf*CFrame.new(0,0,0.07)*CFrame.Angles(0,0,math.pi/4),Vector3.new(0.29,0.29,0.045),bronze,Enum.Material.Metal)
        signs += 1
    end
    -- All newly generated objects must be excluded from physical interactions
    -- and queries, including existing route audits run after this function.
    local count, unsafe = 0, 0
    for _, obj in details:GetChildren() do
        if obj:IsA("BasePart") then
            count += 1
            if obj.CanCollide or obj.CanTouch or obj.CanQuery then unsafe += 1 end
        end
    end
    details:SetAttribute("CitadelEnvironmentRevision","17.12")
    root:SetAttribute("CitadelEnvironmentalDetailParts",count)
    root:SetAttribute("CitadelEnvironmentalUnsafeParts",unsafe)
    local report = string.format("[Origins17.12] weathered=%d masonryAccents=%d banners=%d tombSeals=%d plaques=%d lanterns=%d details=%d unsafe=%d",weathered,accents,banners,tombs,signs,lights,count,unsafe)
    if unsafe==0 and weathered>0 and accents>0 and banners==6 and tombs==6 and signs==2 and lights>0 then
        print(report)
    else
        warn(report)
    end
end

'''
DOC='''\n\n### Update 17.12 — Citadel environmental detailing\n\nAdd deterministic weathered stone coloration, wall-mounted masonry accents and moss stains, six faded royal standards with fractured-diamond heraldry, six burial seals with carved inscription bands, and two underground chamber lintel reliefs. Existing interior and crypt lights retain their range and brightness with a subtly warmer color. All added decorative parts are noncolliding, non-touchable, non-queryable and non-shadow-casting. No terrain, floor, staircase, furniture collision, wall opening, gameplay, quest or loot changes. The runtime environmental audit reports decoration counts and unsafe parts; Studio visual testing remains necessary.\n'''

def transform(s):
    if MARK in s: raise ValueError('Update 17.12 already installed; no files changed.')
    for a in ('[Origins17.11]', 'local function buildCitadelUnderground(', 'local function buildCitadelInteriors(', '"Accessible royal citadel"', '"Explorable royal castle"', '"Royal dungeon and ancestral crypt"', '"Royal sarcophagus carved lid"', '"CitadelUndergroundRevision"'):
        if a not in s: raise ValueError('Missing 17.11 prerequisite: '+a)
    anchor='function Kingdom.build(world)'
    call='\tauditCitadel(root, group)'
    if s.count(anchor)!=1 or s.count(call)!=1:
        raise ValueError('Unexpected build/audit anchors; no files changed.')
    return s.replace(anchor,BUILD+'\n'+anchor,1).replace(call,'\tdetailCitadelEnvironment(root, group)\n'+call,1)

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--dry-run',action='store_true');args=p.parse_args()
    root=Path.cwd();paths=(M,D)
    if not (root/'.git').is_dir() or not all(f.is_file() for f in paths): sys.exit(r'Run from C:\RiftHarvest after 17.11.')
    try: changed={M:transform(M.read_text(encoding='utf-8')),D:D.read_text(encoding='utf-8')+DOC}
    except ValueError as exc: sys.exit(str(exc))
    print('PASS: 17.11 anchors found; noncolliding citadel details prepared.')
    for f in paths: print(('Would update: ' if args.dry_run else 'Prepared: ')+str(f))
    if args.dry_run: return
    def exe(name):return root/'.tools'/(name+('.exe' if sys.platform=='win32' else ''))
    fmt,compiler,linter=map(exe,('stylua','luau-compile','selene'))
    if not all(f.is_file() for f in (fmt,compiler,linter)):sys.exit('Missing validation tools; no files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('citadel-environment-1712-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
    for f in paths:
        (backup/f).parent.mkdir(parents=True,exist_ok=True);shutil.copy2(f,backup/f)
    try:
        for f in paths:f.write_text(changed[f],encoding='utf-8',newline='\n')
        for _ in range(2):subprocess.run([str(fmt),str(M)],cwd=root,check=True)
        subprocess.run([str(fmt),'--check',str(M)],cwd=root,check=True)
        subprocess.run([str(compiler),'--null',str(M)],cwd=root,check=True)
        subprocess.run([str(linter),'src'],cwd=root,check=True)
    except BaseException:
        for f in paths:shutil.copy2(backup/f,f)
        print('Installation failed; original files restored.',file=sys.stderr);raise
    print('SUCCESS: Update 17.12 installed; backup:',backup)
    print('Run python scripts/check.py and inspect citadel details in Studio. No commit or push performed.')

if __name__=='__main__':main()

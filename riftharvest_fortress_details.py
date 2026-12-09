"""RiftHarvest 17.8.7 — Weathered royal fortifications.
Install from C:\\RiftHarvest after 17.8.6. --dry-run is read-only.
"""
from pathlib import Path
from datetime import datetime
import argparse, shutil, subprocess, sys

M=Path('src/server/FallenKingdom.luau')
D=Path('docs/WILDLANDS.md')
MARK='[Origins17.8.7]'
BUILD=r'''
-- [Origins17.8.7] Non-colliding architectural details; never modify traversal geometry.
local function detailRoyalFortifications(root, group)
    local outer = assert(group:FindFirstChild("Fallen kingdom outer fortifications"))
    local ward = assert(group:FindFirstChild("Raised inner royal ward"))
    local moat = assert(outer:FindFirstChild("Connected perimeter moat"))
    local details = folder(group, "Weathered royal fortification details")
    local aged = Color3.fromRGB(89, 91, 83)
    local pale = Color3.fromRGB(158, 153, 137)
    local moss = Color3.fromRGB(62, 77, 52)
    local wet = Color3.fromRGB(57, 70, 66)
    local faded = Color3.fromRGB(94, 46, 42)
    local heraldry = Color3.fromRGB(167, 136, 79)
    local recolored, fixtures, banners, stains, accents = 0, 0, 0, 0, 0
    local function cosmetic(name, cf, size, tint, material)
        local p = part(details, name, cf, size, tint, material, false)
        p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
        p.CastShadow = false
        return p
    end
    -- Spatially deterministic palette: no global Random state or geometry changes.
    local function variation(p)
        local v = p.Position
        return (math.noise(v.X*0.075, v.Y*0.11, v.Z*0.075)+1)/2
    end
    local allowed = {
        ["Thick curtain wall"] = true,
        ["Battered wall foundation"] = true,
        ["Receding masonry base"] = true,
        ["Hollow bastion stone shell"] = true,
        ["Bastion entrance side"] = true,
        ["Bastion door lintel and wall"] = true,
        ["Rampart edge parapet"] = true,
        ["Lookout parapet"] = true,
        ["Weathered merlon"] = true,
        ["Bastion crown merlon"] = true,
        ["Inner curtain masonry"] = true,
        ["Inner wall merlon"] = true,
        ["Inner outer parapet"] = true,
        ["Inner courtyard parapet"] = true,
        ["Terrace masonry buttress"] = true,
        ["Gatehouse exterior side wall"] = true,
        ["Offset entry masonry"] = true,
        ["Gatehouse rear masonry"] = true,
        ["Gate arch jamb"] = true,
        ["Gate arch voussoir"] = true,
        ["Inner gate arch spandrel"] = true,
        ["Moat retaining wall"] = true,
        ["Moat stepped coping"] = true,
    }
    for _, structure in {outer, ward} do
        for _, obj in structure:GetDescendants() do
            if obj:IsA("BasePart") and allowed[obj.Name] then
                local n = variation(obj)
                obj.Color = obj.Color:Lerp(if n < 0.48 then aged else pale, 0.12+math.abs(n-0.5)*0.32)
                recolored += 1
            elseif obj:IsA("PointLight") then
                -- Keep the current number and placement of fixtures. Slightly soften
                -- the light color instead of adding more overlapping lamps.
                obj.Color = obj.Color:Lerp(Color3.fromRGB(224, 170, 112), 0.18)
                fixtures += 1
            end
        end
    end
    -- Wall-mounted, split-tail royal standards with raised heraldic insignia.
    -- Local positive Z faces out from the supporting masonry; no part touches a floor.
    local function standard(frame, width, height)
        local function p(name,x,y,z,w,h,d,c,mat)
            return cosmetic(name,frame*CFrame.new(x,y,z),Vector3.new(w,h,d),c,mat)
        end
        p("Royal standard iron rod",0,height/2+0.18,0.25,width+0.85,0.16,0.16,iron,Enum.Material.Metal)
        p("Faded royal cloth",0,0,0.19,width,height-1.0,0.12,faded,Enum.Material.Fabric)
        for _, side in {-1,1} do
            p("Frayed standard tail",side*width*0.27,-height/2+0.15,0.19,width*0.44,1.0+side*0.18,0.12,
                faded:Lerp(aged,0.08+side*0.03),Enum.Material.Fabric)
            p("Worn gold cloth edging",side*(width/2-0.19),0,0.27,0.13,height-1.1,0.035,heraldry,Enum.Material.Fabric)
            p("Royal banner rod finial",side*(width/2+0.42),height/2+0.18,0.25,0.22,0.28,0.25,heraldry,Enum.Material.Metal)
        end
        -- Original symbolic emblem: a broken diamond above a vertical gold stem.
        cosmetic("Royal fractured diamond",frame*CFrame.new(0,0.8,0.29)*CFrame.Angles(0,0,math.pi/4),
            Vector3.new(width*0.38,width*0.38,0.035),heraldry,Enum.Material.Fabric)
        cosmetic("Royal fractured diamond inset",frame*CFrame.new(0,0.8,0.32)*CFrame.Angles(0,0,math.pi/4),
            Vector3.new(width*0.22,width*0.22,0.035),faded,Enum.Material.Fabric)
        p("Royal emblem stem",0,-0.9,0.29,0.22,height*0.30,0.04,heraldry,Enum.Material.Fabric)
        banners += 1
    end
    -- Inner gate wings: actual front faces are Z=-198 and -90. The banners
    -- sit 34 studs away from the road, below the decks and above head height.
    for _, x in {-34,34} do
        standard(CFrame.new(x,30,-198.04)*CFrame.Angles(0,math.pi,0),4.4,8.4)
        standard(CFrame.new(x,30,-89.96),4.4,8.4)
    end
    -- Bent gate front wall is local Z=36; X=9 is on the broad solid right wing,
    -- well clear of the offset doorway at X=-10. No new lights or floor props.
    for _, gate in outer:GetChildren() do
        if gate:GetAttribute("GatehouseRevision") == "17.8.4" then
            local frame = gate:GetAttribute("GatehouseFrame")
            if typeof(frame) == "CFrame" then
                standard(frame*CFrame.new(9,8.9,36.04),2.7,4.8)
            end
        end
    end
    -- Irregular stone repairs and fracture scars on the outer faces of the new
    -- ward. Thin inlays only, no missing structural masonry or collision changes.
    for _, face in {-1,1} do
        local z = if face < 0 then -198.055 else -89.945
        local yaw = if face < 0 then math.pi else 0
        for _, x in {-47,-21,21,47} do
            local frame = CFrame.new(x,18+(math.abs(x)%4),z)*CFrame.Angles(0,yaw,0)
            for j=1,3 do
                local dx = (j-2)*1.35
                cosmetic("Ancient repaired stone course",frame*CFrame.new(dx,j*0.6,0.02),
                    Vector3.new(1.2+j*0.35,0.48,0.09),aged:Lerp(pale,j*0.12),Enum.Material.Cobblestone)
                accents += 1
            end
            cosmetic("Weathered fracture seam",frame*CFrame.new(0,-2,0.03)*CFrame.Angles(0,0,face*0.37),
                Vector3.new(0.12,3.4,0.08),aged,Enum.Material.Slate)
            accents += 1
        end
    end
    -- Moat details follow the actual generated retaining walls. Only the exposed
    -- wet face gets waterline staining; don't decorate the coping or the stairs.
    for _, bank in moat:GetChildren() do
        if bank:IsA("BasePart") and bank.Name == "Moat retaining wall" then
            local v,s = bank.Position,bank.Size
            local alongZ = s.Z > s.X
            local length = if alongZ then s.Z else s.X
            local thickness = if alongZ then s.X else s.Z
            local count = math.min(8,math.max(1,math.floor(length/12)))
            for _, side in {-1,1} do
                for i=1,count do
                    local along = -length/2 + (i-0.5)*length/count
                    local normal = side*(thickness/2+0.06)
                    local x = v.X + (if alongZ then normal else along)
                    local z = v.Z + (if alongZ then along else normal)
                    local testX = x + (if alongZ then side*0.8 else 0)
                    local testZ = z + (if alongZ then 0 else side*0.8)
                    if z >= -240 and moatCell(math.floor(testX/4)*4, math.floor(testZ/4)*4) then
                        local span = math.min(3.5,length/count*0.52)
                        local size = if alongZ then Vector3.new(0.12,0.75,span) else Vector3.new(span,0.75,0.12)
                        cosmetic("Moat waterline weathering",CFrame.new(x,-3.8+(i%3)*0.16,z),size,
                            wet:Lerp(moss,(i%4)*0.12),Enum.Material.Slate)
                        stains += 1
                    end
                end
            end
        end
    end
    -- Audit every new cosmetic part. Existing collision, terrain and navigation
    -- are deliberately left unchanged. Do not assert and interrupt world startup.
    local count, unsafe = 0, 0
    for _, obj in details:GetChildren() do
        if obj:IsA("BasePart") then
            count += 1
            if obj.CanCollide or obj.CanQuery or obj.CanTouch then unsafe += 1 end
        end
    end
    details:SetAttribute("RoyalDetailsRevision","17.8.7")
    root:SetAttribute("RoyalDetailParts",count)
    root:SetAttribute("RoyalDetailUnsafeParts",unsafe)
    local report=string.format("[Origins17.8.7] weathered=%d lights=%d banners=%d masonryAccents=%d waterline=%d detailParts=%d unsafe=%d",
        recolored,fixtures,banners,accents,stains,count,unsafe)
    if unsafe==0 and banners==8 and stains>0 then print(report) else warn(report) end
end

'''
DOC='''\n\n### Update 17.8.7 — Weathered royal fortifications\n\nAdds deterministic stone color variation, eight wall-mounted faded royal standards, noncolliding repaired masonry courses and fracture seams, and localized waterline weathering on existing wet moat retaining walls. Existing lamp placement and count are unchanged; only light color is softened. New details have collision, query and touch disabled. No terrain edits, movement changes, prop obstacles, gate relocation, or structural demolition. Existing fortress and ward clearance audits are retained, followed by a detail safety audit. The royal citadel, its interiors and underground spaces remain future phases. Studio visual testing is required.\n'''

def transform(s):
    if MARK in s:
        raise ValueError('Update 17.8.7 already installed; no files changed.')
    for a in ('[Origins17.8.6]', 'local function buildInnerWard(', 'local function buildPerimeterMoat(', 'local function moatCell(', 'local function part(', 'local function buildBentGate(', '"GatehouseFrame"', '"Moat retaining wall"', '"Raised inner royal ward"'):
        if a not in s: raise ValueError('Missing prerequisite: '+a)
    a='function Kingdom.build(world)'
    if s.count(a)!=1: raise ValueError('Unexpected Kingdom.build declaration count.')
    s=s.replace(a,BUILD+'\n'+a,1)
    a='\tclearFortressVegetation(root)'
    if s.count(a)!=1 or '\tbuildInnerWard(root, group)' not in s: raise ValueError('Unexpected inner ward build order.')
    # Existing audits run after all detail geometry, with CanQuery disabled.
    return s.replace(a,a+'\n\tdetailRoyalFortifications(root, group)',1)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run',action='store_true')
    args=parser.parse_args()
    root=Path.cwd(); paths=(M,D)
    if not (root/'.git').is_dir() or not all(p.is_file() for p in paths):
        sys.exit(r'Run from C:\RiftHarvest after installing 17.8.6.')
    try: changed={M:transform(M.read_text(encoding='utf-8')),D:D.read_text(encoding='utf-8')+DOC}
    except ValueError as exc: sys.exit(str(exc))
    print('PASS: inner ward, bent gatehouse and perimeter moat anchors found.')
    for p in paths: print(('Would update: ' if args.dry_run else 'Prepared: ')+str(p))
    if args.dry_run: return
    def exe(name): return root/'.tools'/(name+('.exe' if sys.platform=='win32' else ''))
    fmt,compiler,linter=map(exe,('stylua','luau-compile','selene'))
    if not all(p.is_file() for p in (fmt,compiler,linter)): sys.exit('Missing local validation tools; no files changed.')
    backup=root/'.git'/'riftharvest-patch-backups'/('fortress-details-1787-'+datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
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
    print('SUCCESS: Update 17.8.7 installed; backup:',backup)
    print('Run python scripts/check.py and inspect the details in Studio. No commit or push performed.')

if __name__=='__main__': main()

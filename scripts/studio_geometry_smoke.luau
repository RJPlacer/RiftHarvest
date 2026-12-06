task.wait(3)
local Http=game:GetService("HttpService")
local server=game:GetService("ServerScriptService"):WaitForChild("RiftServer",20)
assert(server,"RiftServer missing from place")
local World=require(server.World)
local world=World.build()
local parts,flowers,trees,ponds,houses=0,0,0,0,0
local export={}
for _,object in world.root:GetDescendants() do
    if object:IsA("BasePart") then
        parts+=1
        if object.Name=="Meadow blossom" then flowers+=1 end
        if object.Name=="Shallow pond water" then ponds+=1 end
        table.insert(export,{n=object.Name,s={object.Size.X,object.Size.Y,object.Size.Z},cf={object.CFrame:GetComponents()},c={object.Color.R,object.Color.G,object.Color.B},shape=if object:IsA("Part") then object.Shape.Name else "Block",t=object.Transparency})
    elseif object:IsA("Model") then
        if object.Name=="Silverleaf tree" or object.Name=="Old meadow oak" then trees+=1 end
        if object.Name=="Abandoned apothecary" or object.Name=="Ashen timber cottage" then houses+=1 end
    end
end
assert(parts<2600,"Scenery part budget exceeded: "..parts)
assert(flowers==240 and ponds==2 and houses==8 and trees>=72,"Scenery features missing")
assert(world.root["Vaeltharyn meadow"].Size==Vector3.new(980,2,900))
assert(#game:GetService("CollectionService"):GetTagged("RiftButterflyAnchor")==5)
assert(world.homes.Elf.X==-260 and world.homes.Dwarf.X==260)
local count=0;for _ in world.nodes do count+=1 end;assert(count==6)
print("RIFT_ENGINE_GEOMETRY_PASS",Http:JSONEncode({parts=parts,flowers=flowers,trees=trees,ponds=ponds,houses=houses,nodes=count}))
local monsters=require(server.MonsterService).new(world,function() end,function() end)
local wretch=monsters:spawn(Vector3.new(-260,3,-100),false)
local sentinel=monsters:spawn(Vector3.new(0,6,-414),true)
assert(#wretch.visual.parts>=18 and #sentinel.visual.parts>=18)
monsters:step(0.1,os.clock())
monsters:damage(wretch,18,nil)
assert(wretch.hp==47 and wretch.model:GetAttribute("Health")==47)
assert(wretch.part.Transparency==1 and not wretch.part.CanCollide)
local hit=workspace:Blockcast(CFrame.new(0,5,20),Vector3.new(2.4,3.4,2.4),Vector3.new(0,0,-30),RaycastParams.new())
assert(hit,"World Blockcast did not detect altar obstacles")
print("RIFT_ENGINE_MONSTER_AND_COLLISION_PASS")
-- Export exact generated geometry for a local art-review render, without publishing assets.
local serialized=Http:JSONEncode(export)
for i=1,#serialized,6000 do print("RIFT_SCENE_CHUNK:"..serialized:sub(i,i+5999)) end
print("RIFT_ENGINE_SMOKE_COMPLETE")

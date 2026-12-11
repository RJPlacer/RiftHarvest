-- Independent workshop only. Does not load or alter the existing RiftHarvest world.
local Lighting = game:GetService("Lighting")
local function anchored(name, size, cf, color, material, transparency)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.CFrame = cf
    part.Anchored = true
    part.Color = color
    part.Material = material
    part.Transparency = transparency or 0
    part.Parent = workspace
    return part
end
anchored("Workshop floor", Vector3.new(60, 1, 60), CFrame.new(0, -0.5, 0), Color3.fromRGB(82, 83, 78), Enum.Material.Slate)
anchored("Plinth collision proxy", Vector3.new(2.35, 0.7, 1.75), CFrame.new(0, 0.35, 0), Color3.new(), Enum.Material.SmoothPlastic, 1)
anchored("Statue collision proxy", Vector3.new(1.15, 6.65, 0.95), CFrame.new(0, 4.025, 0), Color3.new(), Enum.Material.SmoothPlastic, 1)
local spawn = Instance.new("SpawnLocation")
spawn.Name = "Workshop entrance"
spawn.Anchored = true
spawn.Size = Vector3.new(6, 0.2, 6)
spawn.CFrame = CFrame.lookAt(Vector3.new(0, 0.1, -13), Vector3.new(0, 0.1, 0))
spawn.Transparency = 1
spawn.Neutral = true
spawn.Parent = workspace
Lighting.ClockTime = 14.5
Lighting.Brightness = 2
Lighting.Ambient = Color3.fromRGB(105, 104, 99)
Lighting.OutdoorAmbient = Color3.fromRGB(135, 135, 131)
print("[ROBED GUARDIAN] Workshop ready; press Play to generate the guardian on the client.")

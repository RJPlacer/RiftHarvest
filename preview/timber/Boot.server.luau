-- B5.1 purpose-driven house prototype. Does not generate or modify the kingdom.
local Kit = require(script.Parent.TimberKit)
local Lighting = game:GetService("Lighting")
local root = Instance.new("Model")
root.Name, root.Parent = "B5.1 Wealden Interior Workshop", workspace
local base = Instance.new("Part")
base.Name = "Inspection meadow"
base.Size, base.Position = Vector3.new(112, 2, 100), Vector3.new(0, -1, 0)
base.Color, base.Material = Color3.fromRGB(103, 117, 83), Enum.Material.Grass
base.Anchored = true
base.TopSurface, base.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
base.Parent = root
local spawn = Instance.new("SpawnLocation")
spawn.Name = "House inspection arrival"
spawn.Size, spawn.Position = Vector3.new(5, 0.2, 5), Vector3.new(0, 0.1, 29)
spawn.Duration, spawn.Anchored, spawn.Neutral = 0, true, true
spawn.Transparency = 1
spawn.TopSurface, spawn.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
spawn.Parent = root
Lighting.ClockTime, Lighting.Brightness = 14, 2.6
Lighting.Ambient = Color3.fromRGB(130, 123, 113)
Lighting.OutdoorAmbient = Color3.fromRGB(166, 160, 145)
Kit.wealden(root, CFrame.identity)
root:SetAttribute("WorkshopReady", true)
print(
	"[Origins19.0-B5.1] Single-stair furnished Wealden workshop ready; native geometry, no EditableMesh allocations"
)

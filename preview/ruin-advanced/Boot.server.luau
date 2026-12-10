-- Separate comparison workshop; does not alter the live kingdom.
local Timber = require(script.Parent.TimberKit)
local Ruin = require(script.Parent.AdvancedRuinKit)
local Lighting = game:GetService("Lighting")
local root = Instance.new("Model")
root.Name, root.Parent = "B6.1 Intact and Abandoned Wealden Workshop", workspace
local base = Instance.new("Part")
base.Name = "Inspection meadow"
base.Size, base.Position = Vector3.new(150, 2, 100), Vector3.new(0, -1, 0)
base.Color, base.Material = Color3.fromRGB(103, 117, 83), Enum.Material.Grass
base.Anchored = true
base.TopSurface, base.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
base.Parent = root
local spawn = Instance.new("SpawnLocation")
spawn.Name = "Comparison arrival"
spawn.Size, spawn.Position = Vector3.new(5, 0.2, 5), Vector3.new(0, 0.1, 35)
spawn.Duration, spawn.Anchored, spawn.Neutral = 0, true, true
spawn.Transparency = 1
spawn.Parent = root
Lighting.ClockTime, Lighting.Brightness = 14, 2.6
Lighting.Ambient = Color3.fromRGB(130, 123, 113)
Lighting.OutdoorAmbient = Color3.fromRGB(166, 160, 145)
local intact = Timber.wealden(root, CFrame.new(-30, 0, 0))
intact.Name = "Intact B5.1 family residence"
local frame = CFrame.new(30, 0, 0)
local damaged = Timber.wealden(root, frame)
Ruin.abandon(damaged, frame, 190610)
root:SetAttribute("WorkshopReady", true)
print(
	"[Origins19.0-B6.1] Intact left; abandoned right. Walk both houses and inspect the roof, exposed laths, floor gaps and damaged furnishings."
)
